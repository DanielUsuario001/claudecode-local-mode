#Requires -Version 5.1
<#
.SYNOPSIS
  Health-check completo del stack. Diagnostica problemas comunes.
#>

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot

function Check($label, [scriptblock]$test, $hint = '') {
  Write-Host -NoNewline ("  {0,-40}" -f $label)
  try {
    $r = & $test
    if ($r) { Write-Host "OK" -ForegroundColor Green } else { throw "false" }
  } catch {
    Write-Host "FAIL" -ForegroundColor Red
    if ($hint) { Write-Host "      hint: $hint" -ForegroundColor DarkYellow }
  }
}

Write-Host "==> Sistema" -ForegroundColor Cyan
$ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
Write-Host "  RAM total           : $ram GB"
$gpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Intel' } | Select-Object -First 1
Write-Host "  GPU                 : $($gpu.Name)"

Write-Host ""
Write-Host "==> Binarios" -ForegroundColor Cyan
Check 'node >= 18'  { $v = [int]((& node --version).TrimStart('v').Split('.')[0]); $v -ge 18 } 'Instala Node 18+ desde nodejs.org'
Check 'ollama'      { $null = & ollama --version 2>&1; $LASTEXITCODE -eq 0 } 'Instala desde ollama.com'
Check 'claude code' { $null = & claude --version 2>&1; $LASTEXITCODE -eq 0 } 'npm i -g @anthropic-ai/claude-code'
Check 'ccr (router)'{ $null = & ccr -v 2>&1; $LASTEXITCODE -eq 0 } 'npm i -g @musistudio/claude-code-router'

Write-Host ""
Write-Host "==> Servicios (puertos)" -ForegroundColor Cyan
Check 'Ollama 11434' { (Get-NetTCPConnection -LocalPort 11434 -ErrorAction SilentlyContinue) } 'ollama serve'
Check 'CCR 3456'     { (Get-NetTCPConnection -LocalPort 3456  -ErrorAction SilentlyContinue) } 'scripts\start.ps1'

Write-Host ""
Write-Host "==> Configuracion" -ForegroundColor Cyan
$cfgLocal = Join-Path $root 'config\claude-code-router\config.json'
$cfgUser  = Join-Path $env:USERPROFILE '.claude-code-router\config.json'
Check 'config local existe'    { Test-Path $cfgLocal }
Check 'config de CCR enlazada' { Test-Path $cfgUser } 'scripts\install.ps1 (con permisos elevados para symlink)'

if (Test-Path $cfgLocal) {
  try {
    $j = Get-Content $cfgLocal -Raw | ConvertFrom-Json
    Write-Host "  Default route       : $($j.Router.default)"
    Write-Host "  Background route    : $($j.Router.background)"
    Write-Host "  Think route         : $($j.Router.think)"
    Write-Host "  LongContext route   : $($j.Router.longContext)"
  } catch { Write-Host "  config invalida (JSON)" -ForegroundColor Red }
}

Write-Host ""
Write-Host "==> Modelos" -ForegroundColor Cyan
& ollama list

Write-Host ""
Write-Host "==> Test rapido del endpoint" -ForegroundColor Cyan
Write-Host "  (usando qwen3-8b-cc - modelo rapido, ~5.2GB VRAM, cold ~5s)" -ForegroundColor DarkGray

function Invoke-Ping {
  param([string]$Model, [int]$TimeoutSec = 90)
  $body = @{
    model = $Model
    messages = @(@{ role = 'user'; content = 'responde solo: pong' })
    stream = $false
    options = @{ num_predict = 8 }
  } | ConvertTo-Json -Depth 5
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $r = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/v1/chat/completions' `
       -Method POST -Body $body -ContentType 'application/json' -TimeoutSec $TimeoutSec
  $sw.Stop()
  return @{ Text = $r.choices[0].message.content.Trim(); Sec = [math]::Round($sw.Elapsed.TotalSeconds,1) }
}

# Ping qwen3 (model fast)
try {
  $p = Invoke-Ping -Model 'qwen3-8b-cc' -TimeoutSec 90
  Write-Host ("  Ollama (qwen3-8b-cc)  -> '{0}'  [{1}s]" -f $p.Text, $p.Sec) -ForegroundColor Green
} catch {
  Write-Host "  qwen3-8b-cc no respondio: $($_.Exception.Message)" -ForegroundColor Red
}

# Ping gpt-oss (model coder) solo si ya esta descargado
$modelList = (& ollama list) -join "`n"
if ($modelList -match 'gpt-oss-cc') {
  try {
    $p = Invoke-Ping -Model 'gpt-oss-cc' -TimeoutSec 120
    Write-Host ("  Ollama (gpt-oss-cc)   -> '{0}'  [{1}s]" -f $p.Text, $p.Sec) -ForegroundColor Green
  } catch {
    Write-Host "  gpt-oss-cc no respondio: $($_.Exception.Message)" -ForegroundColor Red
  }
} else {
  Write-Host "  gpt-oss-cc            -> (aun no instalado)" -ForegroundColor DarkGray
}

# Test al endpoint de CCR (esto valida que el router traduce de Anthropic a OpenAI).
Write-Host ""
Write-Host "==> Test rapido a CCR (3456) - ruta default" -ForegroundColor Cyan
Write-Host "  (ruta default -> gpt-oss-cc si esta cargado)" -ForegroundColor DarkGray
try {
  $cfg = Get-Content (Join-Path $root 'config\claude-code-router\config.json') -Raw | ConvertFrom-Json
  $apiKey = $cfg.APIKEY
  $port = $cfg.PORT
  $body = @{
    model = 'claude-3-5-sonnet-20241022'
    max_tokens = 16
    messages = @(@{ role = 'user'; content = 'responde solo: pong' })
  } | ConvertTo-Json -Depth 5
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $r = Invoke-RestMethod -Uri "http://127.0.0.1:$port/v1/messages" `
       -Method POST -Body $body -ContentType 'application/json' `
       -Headers @{ 'x-api-key' = $apiKey; 'anthropic-version' = '2023-06-01' } `
       -TimeoutSec 180
  $sw.Stop()
  $txt = ($r.content | Where-Object { $_.type -eq 'text' } | Select-Object -First 1).text
  Write-Host ("  CCR -> '{0}'  [{1}s]" -f $txt, [math]::Round($sw.Elapsed.TotalSeconds,1)) -ForegroundColor Green
} catch {
  Write-Host "  CCR no respondio: $($_.Exception.Message)" -ForegroundColor Yellow
  Write-Host "  (tip: revisa logs/ccr.err.log y logs/ollama.log)" -ForegroundColor DarkYellow
}
