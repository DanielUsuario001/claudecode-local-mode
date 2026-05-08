#Requires -Version 5.1
<#
.SYNOPSIS
  Arranca el stack: Ollama (si no esta) + claude-code-router en background.
.DESCRIPTION
  Tras esto, ejecuta:  ccr code   -> Claude Code conectado a tu modelo local.
#>

[CmdletBinding()]
param(
  [switch]$WithLiteLLM,
  [int]$CcrPort = 3456,
  [int]$LitellmPort = 4000,
  [string]$OllamaKeepAlive = '5m'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$logsDir = Join-Path $root 'logs'
if (-not (Test-Path $logsDir)) { New-Item -ItemType Directory -Path $logsDir | Out-Null }

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "  WARN $m" -ForegroundColor Yellow }
function Write-Err($m)  { Write-Host "  ERR  $m" -ForegroundColor Red }

function Test-Port($port) {
  $c = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
  return $null -ne $c
}

# Arranca un comando que en Windows puede ser .exe, .cmd, .bat o .ps1 (npm shim).
# Usa cmd.exe /c para que Windows resuelva el shim correctamente.
function Start-BackgroundCmd {
  param(
    [Parameter(Mandatory)] [string]$Name,
    [Parameter(Mandatory)] [string]$CommandLine,
    [Parameter(Mandatory)] [string]$LogBase
  )
  $stdout = "$LogBase.log"
  $stderr = "$LogBase.err.log"
  $cmd = (Get-Command 'cmd.exe').Source
  $args_ = "/c $CommandLine 1>`"$stdout`" 2>`"$stderr`""
  $p = Start-Process -FilePath $cmd -ArgumentList $args_ -WindowStyle Hidden -PassThru
  Write-Ok "$Name PID $($p.Id) - logs: $stdout"
}

# --- Variables de entorno globales para Ollama ---
# keep_alive como env var (no es PARAMETER del Modelfile).
[Environment]::SetEnvironmentVariable('OLLAMA_KEEP_ALIVE', $OllamaKeepAlive, 'Process')
# Permite cargar 2 modelos pequenos a la vez (util en routing background+default).
if (-not $env:OLLAMA_NUM_PARALLEL) { $env:OLLAMA_NUM_PARALLEL = '2' }
# Acelera atencion en GPUs modernas (RTX 5060 lo soporta).
if (-not $env:OLLAMA_FLASH_ATTENTION) { $env:OLLAMA_FLASH_ATTENTION = '1' }

# --- Ollama ---
Write-Step "Ollama (puerto 11434)  KEEP_ALIVE=$OllamaKeepAlive"
if (-not (Test-Port 11434)) {
  Start-BackgroundCmd -Name 'ollama' -CommandLine 'ollama serve' -LogBase (Join-Path $logsDir 'ollama')
  Start-Sleep 3
} else {
  Write-Ok "Ollama ya estaba corriendo (re-set keep_alive solo afectara a esta sesion PowerShell)"
}

# --- claude-code-router ---
Write-Step "claude-code-router (puerto $CcrPort)"
$ccrCmd = Get-Command 'ccr' -ErrorAction SilentlyContinue
if (-not $ccrCmd) {
  Write-Err "ccr no encontrado en PATH. Corre: npm i -g @musistudio/claude-code-router"
  exit 1
}

if (-not (Test-Port $CcrPort)) {
  Start-BackgroundCmd -Name 'ccr' -CommandLine 'ccr start' -LogBase (Join-Path $logsDir 'ccr')
  Start-Sleep 3
  if (Test-Port $CcrPort) { Write-Ok "CCR arrancado en :$CcrPort" }
  else { Write-Warn2 "CCR no escucha aun. Revisa logs/ccr.err.log" }
} else {
  Write-Ok "CCR ya estaba corriendo en :$CcrPort"
}

# --- LiteLLM (opcional) ---
if ($WithLiteLLM) {
  Write-Step "LiteLLM (puerto $LitellmPort)"
  if (-not (Test-Port $LitellmPort)) {
    $cfg = Join-Path $root 'config\litellm\config.yaml'
    Start-BackgroundCmd -Name 'litellm' `
      -CommandLine "litellm --config `"$cfg`" --port $LitellmPort" `
      -LogBase (Join-Path $logsDir 'litellm')
    Start-Sleep 2
  } else {
    Write-Ok "LiteLLM ya estaba corriendo"
  }
}

Write-Host ""
Write-Host "Listo. Para usar Claude Code con modelos locales:" -ForegroundColor Green
Write-Host "  ccr code" -ForegroundColor Yellow
Write-Host ""
Write-Host "Estado:" -ForegroundColor White
Write-Host "  Ollama : http://127.0.0.1:11434"
Write-Host "  CCR    : http://127.0.0.1:$CcrPort"
if ($WithLiteLLM) { Write-Host "  LiteLLM: http://127.0.0.1:$LitellmPort" }
