#Requires -Version 5.1
<#
.SYNOPSIS
  Instala el stack completo: claude-code-router (CCR), enlaza configs, y prepara entorno.

.DESCRIPTION
  - Verifica Node.js >= 18 y Ollama corriendo
  - Instala @musistudio/claude-code-router globalmente
  - Crea symlink desde %USERPROFILE%\.claude-code-router\config.json a config/claude-code-router/config.json
  - (Opcional) Instala LiteLLM con pip
#>

[CmdletBinding()]
param(
  [switch]$WithLiteLLM,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  OK  $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "  WARN $msg" -ForegroundColor Yellow }
function Write-Err($msg)  { Write-Host "  ERR  $msg" -ForegroundColor Red }

Write-Step "Verificando dependencias del sistema"

# Node
try {
  $nodeVer = (& node --version) -replace 'v',''
  $major = [int]($nodeVer.Split('.')[0])
  if ($major -lt 18) { throw "Node $nodeVer es < 18" }
  Write-Ok "Node v$nodeVer"
} catch {
  Write-Err "Node.js >= 18 no encontrado. Instala desde https://nodejs.org"
  exit 1
}

# Ollama
try {
  $null = & ollama --version 2>$null
  Write-Ok "Ollama instalado"
} catch {
  Write-Err "Ollama no encontrado. Instala desde https://ollama.com/download"
  exit 1
}

# Claude Code
try {
  $ccVer = (& claude --version)
  Write-Ok "Claude Code: $ccVer"
} catch {
  Write-Warn2 "Claude Code no detectado. Instalalo con: npm i -g @anthropic-ai/claude-code"
}

Write-Step "Instalando claude-code-router globalmente"
& npm install -g @musistudio/claude-code-router
if ($LASTEXITCODE -ne 0) { Write-Err "Fallo npm install"; exit 1 }
Write-Ok "claude-code-router instalado"

Write-Step "Enlazando configuracion"
$ccrDir = Join-Path $env:USERPROFILE '.claude-code-router'
if (-not (Test-Path $ccrDir)) { New-Item -ItemType Directory -Path $ccrDir | Out-Null }

$target = Join-Path $ccrDir 'config.json'
$source = Join-Path $root 'config\claude-code-router\config.json'

if ((Test-Path $target) -and -not $Force) {
  $backup = "$target.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  Copy-Item $target $backup
  Write-Warn2 "Backup creado: $backup"
}

# Symlink (requiere admin) -> fallback a copy si no se puede
try {
  if (Test-Path $target) { Remove-Item $target -Force }
  New-Item -ItemType SymbolicLink -Path $target -Target $source -ErrorAction Stop | Out-Null
  Write-Ok "Symlink: $target -> $source"
} catch {
  Copy-Item $source $target -Force
  Write-Warn2 "Sin permisos de symlink. Usando copia. (Re-ejecuta con admin para symlink real, o re-corre install.ps1 tras editar)"
}

if ($WithLiteLLM) {
  Write-Step "Instalando LiteLLM (Python)"
  try {
    & pip install --upgrade 'litellm[proxy]'
    Write-Ok "LiteLLM instalado"
  } catch {
    Write-Warn2 "pip fallo. Asegurate de tener Python 3.10+ en PATH"
  }
}

Write-Step "Listo. Siguiente paso:"
Write-Host "  1. .\scripts\pull-models.ps1   # descarga modelos recomendados" -ForegroundColor White
Write-Host "  2. .\scripts\start.ps1         # arranca el router" -ForegroundColor White
Write-Host "  3. ccr code                    # abre Claude Code apuntando a local" -ForegroundColor White
