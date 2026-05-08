# Setup paso a paso

## Pre-requisitos

- Windows 10/11 con PowerShell 5.1+
- Node.js >= 18 (`node --version`)
- Ollama instalado y en PATH (`ollama --version`)
- Claude Code instalado: `npm i -g @anthropic-ai/claude-code` -> `claude --version`
- ~30 GB libres en disco para los modelos

## Paso 1: Clonar / colocar este repo

Asume que estas dentro de `claude-local-stack/`.

## Paso 2: Instalar el router

```powershell
.\scripts\install.ps1
```

Esto:
1. Verifica Node, Ollama y Claude Code.
2. Instala `@musistudio/claude-code-router` global con npm.
3. Crea (o symlinkea) `%USERPROFILE%\.claude-code-router\config.json` apuntando a
   nuestro `config/claude-code-router/config.json`.

> **Nota**: para que el symlink funcione debes ejecutar PowerShell como
> administrador, o tener "Modo desarrollador" activo en Windows. Si no, hace una
> copia y deberas re-ejecutar tras editar el config.

Si quieres tambien LiteLLM:
```powershell
.\scripts\install.ps1 -WithLiteLLM
```

## Paso 3: Bajar y construir modelos

```powershell
.\scripts\pull-models.ps1
```

Esto baja ~25 GB. Tiempo: 10-30 min dependiendo de tu internet.
Tras los pulls, construye 3 variantes optimizadas:
- `qwen3-coder-cc` (default)
- `qwen-coder-fast` (background)
- `qwen3-think` (think)

Si solo quieres el principal y postergar el resto:
```powershell
.\scripts\pull-models.ps1 -OnlyRecommended
```

## Paso 4: Arrancar servicios

```powershell
.\scripts\start.ps1
```

Levanta:
- Ollama en `127.0.0.1:11434` (si no estaba)
- CCR en `127.0.0.1:3456`

Logs en `logs/`. Para apagar: `.\scripts\stop.ps1`.

## Paso 5: Diagnosticar

```powershell
.\scripts\doctor.ps1
```

Verifica binarios, puertos, config y manda un ping al modelo. Si todo en verde,
estas listo.

## Paso 6: Usar Claude Code con local

```powershell
ccr code
```

`ccr` es un wrapper que arranca Claude Code con las variables de entorno correctas
(`ANTHROPIC_BASE_URL=http://127.0.0.1:3456`, `ANTHROPIC_API_KEY=local-dev-key`).

Dentro de la sesion puedes:
```
/model ollama,qwen3-coder-cc      # cambiar de modelo en caliente
/cost                              # ver tokens (gratis pero util como metrica)
/clear                             # limpiar contexto
```

## Re-aplicar cambios al config

Si editas `config/claude-code-router/config.json`:

- Si tienes **symlink** (instalacion con admin): los cambios se ven al reiniciar CCR.
- Si tienes **copia**: re-ejecuta `.\scripts\install.ps1 -Force` para actualizarla.

Reiniciar CCR:
```powershell
.\scripts\stop.ps1
.\scripts\start.ps1
```

## Variables de entorno opcionales

Si quieres saltarte el wrapper `ccr code` y usar `claude` directo:

```powershell
$env:ANTHROPIC_BASE_URL = 'http://127.0.0.1:3456'
$env:ANTHROPIC_API_KEY  = 'local-dev-key'
claude
```

Para hacerlo permanente (perfil de PowerShell):
```powershell
notepad $PROFILE
# agrega:
#   $env:ANTHROPIC_BASE_URL = 'http://127.0.0.1:3456'
#   $env:ANTHROPIC_API_KEY  = 'local-dev-key'
```

## Desinstalar

```powershell
.\scripts\stop.ps1
npm uninstall -g @musistudio/claude-code-router
Remove-Item -Recurse "$env:USERPROFILE\.claude-code-router"
# y opcionalmente borrar modelos:
ollama rm qwen3-coder-cc qwen-coder-fast qwen3-think
```
