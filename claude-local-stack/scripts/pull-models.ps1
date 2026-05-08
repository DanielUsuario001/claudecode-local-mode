#Requires -Version 5.1
<#
.SYNOPSIS
  Descarga y construye los dos modelos del stack para 8GB VRAM + 48GB RAM.

.DESCRIPTION
  Setup de dos modelos:
    qwen3:8b    -> qwen3-8b-cc   (~5.2GB VRAM) - rapido, background, webSearch
    gpt-oss:20b -> gpt-oss-cc    (~8GB VRAM)   - coding agentico, default, think

  Si solo quieres uno, usa -SkipFast o -SkipCoder.
#>

[CmdletBinding()]
param(
  [switch]$SkipPull,   # No re-descargar bases si ya existen
  [switch]$SkipFast,   # Omitir qwen3:8b
  [switch]$SkipCoder   # Omitir gpt-oss:20b
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$mfDir = Join-Path $root 'config\ollama'

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "  WARN $m" -ForegroundColor Yellow }

function Has-Model($name) {
  $list = (& ollama list) -join "`n"
  return $list -match [regex]::Escape($name)
}

# ===== Modelos base =====
$bases = @()
if (-not $SkipFast) {
  $bases += @{ name = 'qwen3:8b';   size = '~5.2GB'; note = 'FAST - dense 8B, rapido para background/webSearch' }
}
if (-not $SkipCoder) {
  $bases += @{ name = 'gpt-oss:20b'; size = '~13GB';  note = 'CODER - MoE 20B (3.6B activos), tool-calling agentico' }
}

Write-Step "Descargando modelos base"
foreach ($m in $bases) {
  if ($SkipPull -and (Has-Model $m.name)) {
    Write-Ok "$($m.name) ya existe (skip)"
    continue
  }
  Write-Host "  -> $($m.name)  [$($m.size)]  $($m.note)" -ForegroundColor White
  & ollama pull $m.name
  if ($LASTEXITCODE -ne 0) { Write-Warn2 "Fallo pull $($m.name) - continuando" }
}

# ===== Variantes optimizadas via Modelfile =====
$variants = @()
if (-not $SkipFast) {
  $variants += @{ name = 'qwen3-8b-cc'; file = 'Modelfile.qwen3-8b-cc' }
}
if (-not $SkipCoder) {
  $variants += @{ name = 'gpt-oss-cc'; file = 'Modelfile.gpt-oss-cc' }
}

Write-Step "Construyendo variantes optimizadas (Modelfiles)"
foreach ($v in $variants) {
  $path = Join-Path $mfDir $v.file
  if (-not (Test-Path $path)) { Write-Warn2 "No existe $path, skip"; continue }
  Write-Host "  -> ollama create $($v.name) -f $($v.file)" -ForegroundColor White
  Push-Location $mfDir
  & ollama create $v.name -f $v.file
  Pop-Location
  if ($LASTEXITCODE -eq 0) { Write-Ok $v.name } else { Write-Warn2 "fallo $($v.name)" }
}

Write-Step "Modelos disponibles ahora:"
& ollama list
