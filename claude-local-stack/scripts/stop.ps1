#Requires -Version 5.1
<#
.SYNOPSIS
  Detiene CCR y descarga los modelos de VRAM (libera GPU inmediatamente).
#>

function Stop-OnPort($port, $label) {
  $procs = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue |
           Select-Object -ExpandProperty OwningProcess -Unique
  foreach ($pid_ in $procs) {
    try {
      Stop-Process -Id $pid_ -Force -ErrorAction Stop
      Write-Host "  Detenido $label (PID $pid_)" -ForegroundColor Green
    } catch {
      Write-Host "  No pude detener PID $pid_" -ForegroundColor Yellow
    }
  }
  if (-not $procs) { Write-Host "  $label no estaba corriendo" -ForegroundColor DarkGray }
}

Write-Host "==> Deteniendo servicios" -ForegroundColor Cyan
Stop-OnPort 3456 'CCR'
Stop-OnPort 4000 'LiteLLM'
Get-Process -Name 'ccr' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# Descargar modelos de VRAM (libera GPU inmediatamente)
Write-Host "==> Descargando modelos de VRAM" -ForegroundColor Cyan
$loaded = & ollama ps 2>$null
if ($loaded -match 'gpt-oss-cc') {
  & ollama stop gpt-oss-cc
  Write-Host "  Descargado: gpt-oss-cc" -ForegroundColor Green
}
if ($loaded -match 'qwen3-8b-cc') {
  & ollama stop qwen3-8b-cc
  Write-Host "  Descargado: qwen3-8b-cc" -ForegroundColor Green
}
if ($loaded -notmatch 'gpt-oss-cc|qwen3-8b-cc') {
  Write-Host "  Ningun modelo estaba cargado en VRAM" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "Listo. VRAM liberada." -ForegroundColor Green
Write-Host "(Ollama sigue corriendo como servidor, listo para la proxima sesion)" -ForegroundColor DarkGray
