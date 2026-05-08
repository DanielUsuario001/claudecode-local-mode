#Requires -Version 5.1
<#
.SYNOPSIS
  Lanza Claude Code forzando un perfil local especifico para esta sesion.

.DESCRIPTION
  Setup de dos modelos:
    cc-fast    -> qwen3-8b-cc  + effort low    (~50 tok/s, preguntas rapidas)
    cc-coder   -> gpt-oss-cc   + effort medium (~30 tok/s, crear/editar codigo)
    cc-think   -> gpt-oss-cc   + effort high   (~30 tok/s, razonamiento profundo)
    cc-auto    -> routing por defecto del config (gpt-oss-cc en default)

  gpt-oss:20b es MoE con 3.6B parametros activos — cabe en 8GB VRAM y tiene
  tool-calling confiable (SWE-Bench 53%). Ideal para tareas agenticas.
#>

[CmdletBinding()]
param(
  [Parameter(Position=0)]
  [ValidateSet('fast','coder','think','auto')]
  [string]$Mode = 'auto',

  [Parameter(Position=1, ValueFromRemainingArguments=$true)]
  [string[]]$Args_
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$cfgPath = Join-Path $env:USERPROFILE '.claude-code-router\config.json'
$srcCfgPath = Join-Path $root 'config\claude-code-router\config.json'

# Mapa: alias -> { local model, anthropic alias para que Claude use effort correcto }
$profiles = @{
  'fast'  = @{ local='ollama,qwen3-8b-cc'; anthropic='haiku';  effort='low'    }
  'coder' = @{ local='ollama,gpt-oss-cc';  anthropic='sonnet'; effort='medium' }
  'think' = @{ local='ollama,gpt-oss-cc';  anthropic='opus';   effort='high'   }
}

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }

# --- Construir el config a usar ---
if ($Mode -eq 'auto') {
  Write-Step "Modo AUTO: routing por defecto (gpt-oss-cc para default/think, qwen3-8b-cc para background/webSearch)"
  Copy-Item -Force $srcCfgPath $cfgPath
  $extraArgs = @()
} else {
  $p = $profiles[$Mode]
  Write-Step ("Modo {0}: default=>{1}  /  --model {2} --effort {3}" -f $Mode, $p.local, $p.anthropic, $p.effort)

  $cfg = Get-Content $srcCfgPath -Raw | ConvertFrom-Json
  foreach ($k in 'default','background','think','longContext','webSearch') {
    $cfg.Router.$k = $p.local
  }
  $cfg | ConvertTo-Json -Depth 10 | Set-Content -Path $cfgPath -Encoding UTF8
  Write-Ok "Config temporal escrito"

  $extraArgs = @('--model', $p.anthropic, '--effort', $p.effort)
}

# --- Reiniciar CCR (no bloqueante) ---
Write-Step "Reiniciando CCR para aplicar"
$existing = Get-NetTCPConnection -LocalPort 3456 -State Listen -ErrorAction SilentlyContinue
if ($existing) {
  Stop-Process -Id $existing.OwningProcess -Force -ErrorAction SilentlyContinue
  Start-Sleep 2
}

$logFile = Join-Path $root 'logs\ccr.log'
$errFile = Join-Path $root 'logs\ccr.err.log'
Start-Process -FilePath 'cmd.exe' -ArgumentList "/c ccr start 1>`"$logFile`" 2>`"$errFile`"" -WindowStyle Hidden
Start-Sleep 4

if (-not (Get-NetTCPConnection -LocalPort 3456 -State Listen -ErrorAction SilentlyContinue)) {
  Write-Host "ERR CCR no pudo arrancar. Mira logs/ccr.err.log" -ForegroundColor Red
  exit 1
}
Write-Ok "CCR escuchando en :3456"

# --- Lanzar Claude Code via CCR ---
Write-Host ""
Write-Step "Lanzando Claude Code"
if ($extraArgs) { Write-Host ("  flags: {0}" -f ($extraArgs -join ' ')) -ForegroundColor DarkGray }
Write-Host ""

try {
  $allArgs = @('code') + $extraArgs
  if ($Args_) { $allArgs += $Args_ }
  & ccr @allArgs
} finally {
  Write-Host ""
  Write-Step "Restaurando config con routing por defecto"
  Copy-Item -Force $srcCfgPath $cfgPath
  Write-Ok "Listo. Proximo `ccr code` usa el config base."
}
