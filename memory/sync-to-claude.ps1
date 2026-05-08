#Requires -Version 5.1
<#
.SYNOPSIS
  Concatena memory\*.md (raiz, en orden alfabetico) y escribe Claude_MLocal\CLAUDE.md.

.DESCRIPTION
  - Destino LOCAL al proyecto: <Claude_MLocal>/CLAUDE.md (NO el global ~/.claude/CLAUDE.md).
  - Claude Code busca CLAUDE.md recursivamente desde el cwd, asi que esta memoria
    aplica SOLO cuando trabajas dentro de Claude_MLocal/ y sus subcarpetas.
  - Genera un header con timestamp y warning de "no editar a mano".
  - Backup automatico del CLAUDE.md previo (con timestamp).
  - Cuenta tokens aproximados (4 chars ~ 1 token) y avisa si > 4000.
  - -DryRun: muestra el resultado sin escribir.
  - -NoBackup: omite el backup (no recomendado).
#>

[CmdletBinding()]
param(
  [switch]$DryRun,
  [switch]$NoBackup
)

$ErrorActionPreference = 'Stop'
$srcDir = $PSScriptRoot                              # memory/
$projectRoot = Split-Path -Parent $srcDir            # Claude_MLocal/
$dest = Join-Path $projectRoot 'CLAUDE.md'           # Claude_MLocal/CLAUDE.md (project-scoped)

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "  WARN $m" -ForegroundColor Yellow }

# Recoge solo *.md de la raiz de memory/ (excluye README.md y subcarpetas)
$files = Get-ChildItem -Path $srcDir -Filter '*.md' -File |
         Where-Object { $_.Name -ne 'README.md' } |
         Sort-Object Name

if (-not $files -or $files.Count -eq 0) {
  Write-Warn2 "No hay archivos .md para sincronizar (busca memory\*.md sin README.md)"
  exit 1
}

Write-Step "Archivos a concatenar (en orden):"
foreach ($f in $files) { Write-Host "  - $($f.Name)" -ForegroundColor White }

# Construye el contenido
$now = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$header = @"
<!--
  ARCHIVO AUTO-GENERADO. NO EDITAR A MANO.
  Source-of-truth: <Claude_MLocal>\memory\*.md
  Regenerar:       cd memory ; .\sync-to-claude.ps1
  Scope:           SOLO aplica cuando Claude Code trabaja dentro de Claude_MLocal/.
                   El global ~/.claude/CLAUDE.md NO se toca.
  Ultima sync:     $now
-->

"@

$bodyParts = foreach ($f in $files) {
  $content = Get-Content -Path $f.FullName -Raw -Encoding UTF8
  "<!-- ===== $($f.Name) ===== -->`n$content`n"
}

$final = $header + ($bodyParts -join "`n")

# Estimar tokens (regla: ~4 chars por token)
$chars = $final.Length
$approxTokens = [math]::Round($chars / 4)
Write-Host ""
Write-Host ("  Caracteres : {0}" -f $chars)
Write-Host ("  Tokens (~) : {0}" -f $approxTokens)

if ($approxTokens -gt 4000) {
  Write-Warn2 "La memoria global supera 4000 tokens. Considera podarla."
} elseif ($approxTokens -gt 2500) {
  Write-Host "  (sano, pero acercandose al limite recomendado)" -ForegroundColor DarkYellow
} else {
  Write-Ok "Tamano sano"
}

if ($DryRun) {
  Write-Host ""
  Write-Host "==> DryRun: no se escribira ningun archivo" -ForegroundColor Cyan
  Write-Host "Preview (primeras 30 lineas):" -ForegroundColor DarkGray
  $final -split "`n" | Select-Object -First 30 | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
  exit 0
}

# Backup
if ((Test-Path $dest) -and -not $NoBackup) {
  $bak = "$dest.bak.$(Get-Date -Format yyyyMMddHHmmss)"
  Copy-Item -Path $dest -Destination $bak
  Write-Ok "Backup: $bak"
}

# Escribir
Set-Content -Path $dest -Value $final -Encoding UTF8 -NoNewline
Write-Ok "Escrito: $dest"

# Validar lectura
if (Test-Path $dest) {
  $written = (Get-Item $dest).Length
  Write-Host ("  Bytes escritos : {0}" -f $written) -ForegroundColor Green
  Write-Host ""
  Write-Host ("Destino: {0}" -f $dest) -ForegroundColor White
  Write-Host "Aplica SOLO dentro de Claude_MLocal/. El global ~/.claude/CLAUDE.md NO se toco." -ForegroundColor DarkGray
}
