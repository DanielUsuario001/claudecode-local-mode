#Requires -Version 5.1
<#
.SYNOPSIS
  Instala funciones globales de PowerShell para lanzar Claude Code con un perfil
  especifico desde CUALQUIER carpeta:
    cc-fast    -> qwen3-8b-cc  + effort low    (preguntas rapidas, ~50 tok/s)
    cc-coder   -> gpt-oss-cc   + effort medium (crear/editar codigo, ~30 tok/s)
    cc-think   -> gpt-oss-cc   + effort high   (razonamiento profundo, ~30 tok/s)
    cc-auto    -> routing por defecto del config (gpt-oss-cc en default)
    cc-stack   -> diagnostico rapido del stack

  Setup de dos modelos:
    qwen3:8b  - dense 8B, rapido para contexto, preguntas, busquedas
    gpt-oss:20b - MoE 20B (~3.6B activos), tool-calling confiable para coding

  Las funciones se agregan a tu $PROFILE de PowerShell para que esten disponibles
  en cada terminal nueva.
#>

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$useModel = (Resolve-Path (Join-Path $root 'scripts\use-model.ps1')).Path
$doctor = (Resolve-Path (Join-Path $root 'scripts\doctor.ps1')).Path

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }

if (-not (Test-Path $PROFILE)) {
  Write-Step "Creando perfil de PowerShell"
  New-Item -ItemType File -Path $PROFILE -Force | Out-Null
  Write-Ok "Creado: $PROFILE"
}

$marker = '# === claude-local-stack aliases (auto-managed) ==='
$markerEnd = '# === end claude-local-stack aliases ==='

$content = @"
$marker
function cc-fast  { & '$useModel' fast  @args }
function cc-coder { & '$useModel' coder @args }
function cc-think { & '$useModel' think @args }
function cc-auto  { & '$useModel' auto  @args }
function cc-stack { & '$doctor' }
$markerEnd
"@

# Quitar bloque viejo si existe
$current = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($current -and $current.Contains($marker)) {
  Write-Step "Quitando bloque previo"
  $pattern = [regex]::Escape($marker) + '[\s\S]*?' + [regex]::Escape($markerEnd)
  $current = [regex]::Replace($current, $pattern, '').Trim()
  Set-Content -Path $PROFILE -Value $current -Encoding UTF8
  Write-Ok "Bloque previo quitado"
}

Add-Content -Path $PROFILE -Value "`n$content`n" -Encoding UTF8
Write-Ok "Aliases agregados a: $PROFILE"

Write-Host ""
Write-Step "Cargando aliases en esta sesion (sin reabrir terminal)"
. $PROFILE
Write-Ok "Disponibles ahora: cc-fast, cc-coder, cc-think, cc-auto, cc-stack"

Write-Host ""
Write-Host "Ejemplos de uso:" -ForegroundColor White
Write-Host "  cd C:\ruta\a\mi\proyecto"
Write-Host "  cc-fast       # qwen3-8b-cc + effort low    (preguntas rapidas)"
Write-Host "  cc-coder      # gpt-oss-cc  + effort medium (crear y editar codigo)"
Write-Host "  cc-think      # gpt-oss-cc  + effort high   (razonamiento profundo)"
Write-Host "  cc-auto       # routing por defecto del config"
Write-Host "  cc-stack      # Diagnostico rapido del stack"
