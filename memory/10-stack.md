# Stack local: Claude Code + Ollama

## Cadena de procesos

```
Claude Code (CLI) -> CCR :3456 -> Ollama :11434 -> [qwen3-8b-cc | gpt-oss-cc]
```

Lanzar:

```powershell
cc-coder   # modelo coder (gpt-oss:20b) — DEFAULT para desarrollo
cc-fast    # modelo rapido (qwen3:8b)  — para preguntas y contexto
```

CCR corre en background. Si crashea: `cd claude-local-stack ; .\scripts\start.ps1`.

## Dos modelos (esquema definitivo para 8 GB VRAM)

| Variante      | Base         | Disco  | VRAM    | Velocidad    | Rol                                    |
|---------------|--------------|--------|---------|--------------|----------------------------------------|
| `qwen3-8b-cc` | qwen3:8b     | ~5.2GB | ~5-6 GB | ~40-50 tok/s | Rapido: background, webSearch, contexto|
| `gpt-oss-cc`  | gpt-oss:20b  | ~13GB  | ~7-8 GB | ~25-35 tok/s | Coder: default, think, coding agentico |

`gpt-oss:20b` es MoE con solo ~3.6B parametros activos — cabe en 8 GB VRAM y
tiene tool-calling muy confiable (SWE-Bench 53%). Es el modelo principal.

## Como elegir perfil

```powershell
cc-fast    # qwen3-8b-cc  + effort low    (preguntas rapidas, ~50 tok/s)
cc-coder   # gpt-oss-cc   + effort medium (crear/editar codigo, RECOMENDADO)
cc-think   # gpt-oss-cc   + effort high   (razonamiento profundo)
cc-auto    # routing por defecto: gpt-oss-cc en default/think, qwen3 en background
cc-stack   # diagnostico del stack
```

## Routing automatico del config

| Ruta CCR       | Modelo local   | Cuando actua                          |
|----------------|----------------|---------------------------------------|
| `default`      | gpt-oss-cc     | Requests normales de Claude Code      |
| `background`   | qwen3-8b-cc    | Tareas autonomas en segundo plano     |
| `think`        | gpt-oss-cc     | Cuando Claude Code activa razonamiento|
| `longContext`  | gpt-oss-cc     | Contexto > 20k tokens                 |
| `webSearch`    | qwen3-8b-cc    | Busqueda web via MCP brave-search     |

## Comandos administrativos del stack

```powershell
cd claude-local-stack

.\scripts\doctor.ps1                        # health-check completo
.\scripts\start.ps1                         # arrancar Ollama + CCR
.\scripts\stop.ps1                          # detener CCR
.\scripts\sync-config.ps1                   # sincronizar config a ~/.claude-code-router/
.\scripts\pull-models.ps1                   # descargar ambos modelos y construir variantes
.\scripts\pull-models.ps1 -SkipPull         # rebuild variantes tras editar Modelfiles
.\scripts\pull-models.ps1 -SkipFast         # solo gpt-oss (si qwen3 ya esta)
.\scripts\pull-models.ps1 -SkipCoder        # solo qwen3 (si gpt-oss ya esta)
.\scripts\install-aliases.ps1               # re-instalar aliases cc-fast/cc-coder/etc
```

## Consejos de uso

- `ollama ps` debe mostrar `100% GPU` para el modelo activo.
- Solo UN modelo puede estar cargado en 8 GB VRAM simultaneamente. Si cambias
  de `cc-fast` a `cc-coder`, Ollama descarga uno y carga el otro (~3-8s extra).
- `gpt-oss-cc` cold-load: ~5-15s la primera vez; despues queda en VRAM 30 min.

## Limites conocidos

- `web_search` nativo de Anthropic NO funciona con stack local. Usar `brave_web_search`.
- Vision / imagenes: ninguno de los dos modelos es multimodal en esta config.

## Bug conocido: "model does not support thinking"

CCR a veces inyecta `reasoning: {effort, enabled}` al body. Plugin `strip-thinking.js`
ya instalado en `claude-local-stack/config/claude-code-router/plugins/` lo elimina.

Si reinstalas CCR: `.\scripts\sync-config.ps1` para reinstalar el plugin.
