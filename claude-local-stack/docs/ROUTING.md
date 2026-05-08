# Routing: como elige CCR el modelo

## Las 5 rutas

CCR clasifica cada request entrante en una de estas categorias:

| Ruta            | Cuando se usa                                            | Modelo en este stack         |
|-----------------|----------------------------------------------------------|------------------------------|
| `default`       | Cualquier request normal                                 | `ollama,qwen3-coder-cc`      |
| `background`    | Header `priority: background` (sub-tasks, naming)        | `ollama,qwen2.5-coder:7b`    |
| `think`         | Modelo solicitado contiene "thinking" o `extended_thinking` | `ollama,qwen3:32b`        |
| `longContext`   | Tokens del prompt > `longContextThreshold` (60k)         | `ollama,qwen3-coder:30b`     |
| `webSearch`     | Tool `web_search` en uso                                 | `ollama,qwen3-coder:30b`     |

Configuracion vive en `config/claude-code-router/config.json` -> seccion `Router`.

## Como Claude Code marca cada request

- **background**: cuando dispara sub-agentes para tareas auxiliares (ej. resumir
  un commit, generar nombre de branch). Va en el header HTTP.
- **think**: cuando el usuario activa "think" / "ultrathink" o el modelo elegido
  es de la familia "thinking". Trae `extended_thinking: { ... }` en el body.
- **longContext**: detectado por CCR contando tokens del prompt antes de enviar.
- **default**: todo lo que no encaja en lo anterior.

## Override manual desde Claude Code

```
/model <provider>,<model>
```

Ejemplos:
```
/model ollama,qwen3-coder-cc            # forzar default
/model ollama,qwen-coder-fast           # forzar fast
/model ollama,qwen3-think               # forzar think
/model ollama,MFDoom/deepseek-coder-v2-tool-calling:latest   # backup
```

El override dura hasta el siguiente `/model` o reinicio.

## Custom router (avanzado)

Si quieres logica de routing personalizada (ej. usar deepseek para JS y qwen para
Python), puedes apuntar `CUSTOM_ROUTER_PATH` a un archivo JS:

```json
{
  "CUSTOM_ROUTER_PATH": "C:/ruta/absoluta/a/claude-local-stack/config/claude-code-router/custom-router.js"
}
```

Plantilla `custom-router.js`:
```js
module.exports = async (req, config) => {
  const lastUserMsg = req.body.messages.findLast(m => m.role === 'user')?.content || '';
  const text = typeof lastUserMsg === 'string' ? lastUserMsg : JSON.stringify(lastUserMsg);

  if (/\b(\.py|python|django|fastapi)\b/i.test(text)) {
    return 'ollama,qwen3-coder-cc';
  }
  if (/\b(\.go|golang)\b/i.test(text)) {
    return 'ollama,MFDoom/deepseek-coder-v2-tool-calling:latest';
  }
  return null; // null -> usa la ruta por defecto del config
};
```

## Como verificar que ruta se uso

CCR loggea cada request con la ruta elegida. Mira `logs/ccr.log`:

```
[2026-05-07 03:10:11] POST /v1/messages -> route=default -> ollama,qwen3-coder-cc (12.3k tokens)
[2026-05-07 03:10:42] POST /v1/messages -> route=background -> ollama,qwen2.5-coder:7b (1.1k tokens)
```

Tail en vivo:
```powershell
Get-Content -Wait -Tail 20 .\logs\ccr.log
```

## Tuning del threshold de longContext

Si tu workflow tiene prompts grandes pero quieres que sigan en el modelo rapido:

```jsonc
"longContextThreshold": 80000   // sube de 60k a 80k
```

Si tu RAM penaliza ya con menos contexto:
```jsonc
"longContextThreshold": 32000
```

## Que NO hace CCR

- No cachea respuestas (cada request va a Ollama). Si quieres cache, levanta
  LiteLLM en paralelo.
- No hace failover automatico entre proveedores. Si Ollama esta caido, el
  request falla; no salta a otro provider.
- No suma tokens entre usuarios. Es single-user local.
