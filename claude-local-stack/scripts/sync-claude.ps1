#Requires -Version 5.1
<#
.SYNOPSIS
  Sincroniza la configuracion source-of-truth de Claude Code (settings + skills)
  al .claude/ LOCAL del proyecto Claude_MLocal (NO al global ~/.claude/).

.DESCRIPTION
  Source-of-truth:
    claude-local-stack/config/claude/settings.json.template
    claude-local-stack/config/claude/skills/**/SKILL.md

  Destino (project-scoped):
    <Claude_MLocal>/.claude/settings.json   (template renderizado con vars de .env)
    <Claude_MLocal>/.claude/skills/         (copia de los skills)

  Claude Code busca .claude/ recursivamente desde el cwd hacia arriba, asi que
  esta configuracion aplica SOLO cuando trabajas dentro de Claude_MLocal y sus
  subcarpetas (incluyendo projects/). No afecta a otras instalaciones de Claude.

  Hace render por sustitucion ${VAR} con valores de claude-local-stack/.env.
  No reinicia Claude Code (no es un servidor): los cambios aplican en la
  proxima vez que abras `cc-coder` u otro alias dentro de Claude_MLocal.
#>

[CmdletBinding()]
param(
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot              # claude-local-stack/
$projectRoot = Split-Path -Parent $root               # Claude_MLocal/

$srcCfg = Join-Path $root 'config\claude\settings.json.template'
$srcMcp = Join-Path $root 'config\claude\mcp.json.template'
$srcSkillsDir = Join-Path $root 'config\claude\skills'
$envFile = Join-Path $root '.env'

$dstClaudeDir = Join-Path $projectRoot '.claude'
$dstCfg = Join-Path $dstClaudeDir 'settings.json'
$dstSkillsDir = Join-Path $dstClaudeDir 'skills'

# .mcp.json va en la RAIZ del proyecto (Claude_MLocal/), no dentro de .claude/.
# Es el archivo que Claude Code v2 busca recursivamente desde el cwd.
$dstMcp = Join-Path $projectRoot '.mcp.json'

if (-not (Test-Path $dstClaudeDir)) {
  New-Item -ItemType Directory -Path $dstClaudeDir | Out-Null
}

function Write-Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Write-Ok($m)   { Write-Host "  OK  $m" -ForegroundColor Green }
function Write-Warn2($m){ Write-Host "  WARN $m" -ForegroundColor Yellow }

# --- Leer .env ---
$envVars = @{}
if (Test-Path $envFile) {
  Get-Content $envFile | ForEach-Object {
    $line = $_.Trim()
    if (-not $line -or $line.StartsWith('#')) { return }
    $kv = $line -split '=', 2
    if ($kv.Count -eq 2) { $envVars[$kv[0].Trim()] = $kv[1].Trim() }
  }
  Write-Ok ("Cargadas {0} vars de .env" -f $envVars.Count)
} else {
  Write-Warn2 "No existe $envFile - settings se rendereara con placeholders"
}

# --- Renderizar settings.json ---
Write-Step "Renderizando settings.json"
if (-not (Test-Path $srcCfg)) { Write-Host "  ERR no existe $srcCfg" -ForegroundColor Red; exit 1 }
$tpl = Get-Content $srcCfg -Raw
$rendered = [regex]::Replace($tpl, '\$\{([A-Z_][A-Z_0-9]*)\}', {
  param($m)
  $name = $m.Groups[1].Value
  if ($envVars.ContainsKey($name)) { return $envVars[$name] }
  Write-Warn2 ("Variable {0} no definida en .env - se deja como placeholder" -f $name)
  return $m.Value
})

# Validar JSON antes de escribir
try { $null = $rendered | ConvertFrom-Json } catch {
  Write-Host "  ERR JSON invalido tras render. Revisa el template." -ForegroundColor Red
  Write-Host $rendered
  exit 1
}
Write-Ok "JSON valido"

# Backup + escribir
if (-not $DryRun) {
  if (Test-Path $dstCfg) {
    $bak = "$dstCfg.bak.$(Get-Date -Format yyyyMMddHHmmss)"
    Copy-Item $dstCfg $bak
    Write-Ok "Backup: $bak"
  } else {
    $dstDir = Split-Path -Parent $dstCfg
    if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir | Out-Null }
  }
  Set-Content -Path $dstCfg -Value $rendered -Encoding UTF8
  Write-Ok "Escrito $dstCfg"
} else {
  Write-Warn2 "DryRun: no se escribio settings.json"
}

# --- Renderizar .mcp.json (project-scoped, en raiz de Claude_MLocal/) ---
Write-Step "Renderizando .mcp.json"
if (-not (Test-Path $srcMcp)) {
  Write-Warn2 "No existe $srcMcp - skip MCP"
} else {
  $tplMcp = Get-Content $srcMcp -Raw
  $renderedMcp = [regex]::Replace($tplMcp, '\$\{([A-Z_][A-Z_0-9]*)\}', {
    param($m)
    $name = $m.Groups[1].Value
    if ($envVars.ContainsKey($name)) { return $envVars[$name] }
    Write-Warn2 ("Variable {0} no definida en .env - se deja como placeholder" -f $name)
    return $m.Value
  })
  try { $null = $renderedMcp | ConvertFrom-Json } catch {
    Write-Host "  ERR JSON invalido en mcp.json.template" -ForegroundColor Red; exit 1
  }
  if (-not $DryRun) {
    if (Test-Path $dstMcp) {
      $bak = "$dstMcp.bak.$(Get-Date -Format yyyyMMddHHmmss)"
      Copy-Item $dstMcp $bak
      Write-Ok "Backup: $bak"
    }
    Set-Content -Path $dstMcp -Value $renderedMcp -Encoding UTF8
    Write-Ok "Escrito $dstMcp"
  } else {
    Write-Warn2 "DryRun: no se escribio .mcp.json"
  }
}

# --- Sincronizar skills ---
Write-Step "Sincronizando skills"
if (-not (Test-Path $srcSkillsDir)) {
  Write-Warn2 "No hay carpeta de skills en source-of-truth ($srcSkillsDir)"
} else {
  if (-not (Test-Path $dstSkillsDir)) { New-Item -ItemType Directory -Path $dstSkillsDir | Out-Null }
  $skills = Get-ChildItem -Path $srcSkillsDir -Directory
  foreach ($sk in $skills) {
    $dstSk = Join-Path $dstSkillsDir $sk.Name
    if (-not $DryRun) {
      if (Test-Path $dstSk) { Remove-Item -Recurse -Force $dstSk }
      Copy-Item -Recurse $sk.FullName $dstSk
    }
    Write-Ok ("skill: {0}" -f $sk.Name)
  }
  if ($skills.Count -eq 0) { Write-Host "  (sin skills)" -ForegroundColor DarkGray }
}

# --- Resumen ---
Write-Host ""
Write-Step "Resumen"
$rendered = Get-Content $dstCfg -Raw -ErrorAction SilentlyContinue
if ($rendered) {
  $j = $rendered | ConvertFrom-Json
  Write-Host ("  model         : {0}" -f $j.model)
  Write-Host ("  theme         : {0}" -f $j.theme)
}
if (Test-Path $dstMcp) {
  $jm = Get-Content $dstMcp -Raw | ConvertFrom-Json
  $names = ($jm.mcpServers.PSObject.Properties.Name) -join ', '
  Write-Host ("  mcpServers    : {0}" -f $names)
}
$skillCount = (Get-ChildItem -Path $dstSkillsDir -Directory -ErrorAction SilentlyContinue).Count
Write-Host ("  skills        : {0} en {1}" -f $skillCount, $dstSkillsDir)

Write-Host ""
Write-Host "Destinos (todos project-scoped a Claude_MLocal):" -ForegroundColor White
Write-Host ("  settings + skills : {0}" -f $dstClaudeDir)
Write-Host ("  .mcp.json         : {0}" -f $dstMcp)
Write-Host ""
Write-Host "Para que apliquen los cambios:" -ForegroundColor White
Write-Host "  - settings: salir y volver a entrar a Claude Code"
Write-Host "  - skills:   se cargan al iniciar cada sesion de Claude Code"
Write-Host "  - MCP:      la primera invocacion descarga el server (npx -y), tarda ~10s"
Write-Host "              Verifica con: claude mcp list (debe decir Connected)"
