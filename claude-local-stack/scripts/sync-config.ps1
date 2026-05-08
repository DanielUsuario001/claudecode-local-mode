#Requires -Version 5.1
<#
.SYNOPSIS
  Sincroniza nuestro config de CCR (claude-local-stack/config/...) al que CCR realmente lee
  (~/.claude-code-router/config.json), reinicia CCR y verifica.

.DESCRIPTION
  Necesario porque install.ps1 sin permisos de admin hace COPIA en lugar de symlink:
  los cambios en nuestro source-of-truth no se reflejan automaticamente.
#>

[CmdletBinding()]
param(
  [switch]$NoRestart,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'config\claude-code-router\config.json'
$dst = Join-Path $env:USERPROFILE '.claude-code-router\config.json'
$srcPluginsDir = Join-Path $root 'config\claude-code-router\plugins'
$dstPluginsDir = Join-Path $env:USERPROFILE '.claude-code-router\plugins'

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "  WARN $m" -ForegroundColor Yellow }

Write-Step "Sincronizando config de CCR"
Write-Host "  src: $src"
Write-Host "  dst: $dst"

if (-not (Test-Path $src)) { Write-Host "  ERR  no existe $src" -ForegroundColor Red; exit 1 }

# Detectar si ya estan iguales
if (Test-Path $dst) {
  $h1 = (Get-FileHash $src -Algorithm MD5).Hash
  $h2 = (Get-FileHash $dst -Algorithm MD5).Hash
  if ($h1 -eq $h2 -and -not $Force) {
    Write-Ok "Ya estan sincronizados (hash igual). Usa -Force para reescribir igual."
  } else {
    $bak = "$dst.bak.$(Get-Date -Format yyyyMMddHHmmss)"
    Copy-Item $dst $bak
    Write-Ok "Backup: $bak"
    Copy-Item -Force $src $dst
    Write-Ok "Copiado"
  }
} else {
  $dstDir = Split-Path -Parent $dst
  if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir | Out-Null }
  Copy-Item $src $dst
  Write-Ok "Creado por primera vez"
}

# Sincronizar plugins (si existen en source-of-truth)
if (Test-Path $srcPluginsDir) {
  Write-Host ""
  Write-Step "Sincronizando plugins"
  if (-not (Test-Path $dstPluginsDir)) { New-Item -ItemType Directory -Path $dstPluginsDir | Out-Null }
  $plugins = Get-ChildItem -Path $srcPluginsDir -Filter '*.js' -File
  foreach ($p in $plugins) {
    Copy-Item -Force $p.FullName (Join-Path $dstPluginsDir $p.Name)
    Write-Ok ("plugin: {0}" -f $p.Name)
  }
  if ($plugins.Count -eq 0) { Write-Host "  (sin plugins .js)" -ForegroundColor DarkGray }
}

# Mostrar router efectivo
Write-Host ""
Write-Step "Router efectivo despues del sync:"
(Get-Content $dst -Raw | ConvertFrom-Json).Router | Format-List | Out-String | ForEach-Object { Write-Host $_ -ForegroundColor White }

if ($NoRestart) {
  Write-Warn2 "Saltando restart de CCR (-NoRestart). Aplicara en la siguiente vez que arranque CCR."
  exit 0
}

Write-Step "Reiniciando CCR para que recargue el config"

# Detener cualquier CCR previo (port 3456) sin colgarnos en `ccr stop`
$existing = Get-NetTCPConnection -LocalPort 3456 -State Listen -ErrorAction SilentlyContinue
if ($existing) {
  Stop-Process -Id $existing.OwningProcess -Force -ErrorAction SilentlyContinue
  Start-Sleep 2
}

# Arrancar CCR en BACKGROUND via cmd.exe (sin esto, `ccr start` bloquea en foreground en Windows)
$logsDir = Join-Path $root 'logs'
if (-not (Test-Path $logsDir)) { New-Item -ItemType Directory -Path $logsDir | Out-Null }
$logFile = Join-Path $logsDir 'ccr.log'
$errFile = Join-Path $logsDir 'ccr.err.log'
Start-Process -FilePath 'cmd.exe' -ArgumentList "/c ccr start 1>`"$logFile`" 2>`"$errFile`"" -WindowStyle Hidden
Start-Sleep 4

$listening = Get-NetTCPConnection -LocalPort 3456 -State Listen -ErrorAction SilentlyContinue
if ($listening) {
  Write-Ok ("CCR escuchando en :3456 con el nuevo config (PID {0})" -f $listening.OwningProcess)
} else {
  Write-Warn2 "CCR no parece estar escuchando. Mira logs/ccr.err.log"
}
