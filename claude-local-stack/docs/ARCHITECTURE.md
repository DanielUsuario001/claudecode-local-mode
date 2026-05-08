# Arquitectura

## Diagrama de capas

```
+-----------------------------+
|  Claude Code CLI (v2.1+)    |   habla protocolo Anthropic Messages API
+--------------+--------------+
               |
               v  HTTP localhost:3456
+-----------------------------+
|  claude-code-router (CCR)   |   traduce Anthropic <-> OpenAI
|  - lee config.json          |   enruta por tipo de tarea:
|  - reescribe payloads       |     default / background / think /
|  - mide tokens / streaming  |     longContext / webSearch
+--------------+--------------+
               |
               v  HTTP localhost:11434/v1/chat/completions
+-----------------------------+
|  Ollama                     |   gestiona modelos GGUF
|  - GPU offload (cuBLAS)     |   keep_alive, num_ctx, num_gpu
|  - cola de requests         |
+--------------+--------------+
               |
               v
+-----------------------------+
|  Qwen3-Coder 30B-A3B (MoE)  |   3B params activos por token
|  Qwen2.5-Coder 7B           |   cabe en VRAM completo
|  Qwen3 32B (thinking)       |   offload pesado a RAM
+-----------------------------+
```

## Por que un *router* y no llamar Ollama directo

Claude Code asume el endpoint de Anthropic. Sus mensajes de `tool_use` / `tool_result`
no son OpenAI-compatible: tienen un schema distinto, y los streaming events tampoco.
El router hace tres cosas que no son triviales:

1. **Traduccion de mensajes**: convierte `tool_use` Anthropic <-> `tool_calls` OpenAI.
2. **Routing semantico**: el header `x-anthropic-priority` y el tamano del contexto
   indican si la peticion es "background" (rapida y barata), "think" (razonar) o
   "longContext" (>60k tokens). Mandar todo al mismo modelo es desperdicio.
3. **Streaming bridging**: une SSE de OpenAI con el formato de eventos Anthropic
   (`message_start`, `content_block_delta`, etc.).

## Por que Qwen3-Coder-30B-A3B es la mejor eleccion para este hardware

- **MoE = Mixture of Experts**: 30B parametros totales, pero solo 3B activos por
  token. Esto significa **velocidad de un 3B con calidad cercana a un 30B denso**.
- Solo entran ~22 capas en 8 GB VRAM (Q4_K_M); el resto vive en RAM. Con 48 GB tienes
  margen sobrado y la latencia de offload es baja porque los expertos activos son chicos.
- Entrenado *especificamente* para flujos agenticos con tool calling: es lo que
  Claude Code hace todo el dia.
- Soporta 256k tokens de contexto nativos -> ideal para `longContext`.

Alternativas y trade-offs detallados en `MODELS.md`.

## Por que routing por rol y no un solo modelo

Tu hardware es bueno pero finito. Cargar el 30B para preguntar "como llamo este
archivo?" es absurdo: tarda 800 ms en responder algo que el 7B resuelve en 100 ms
y, peor, mantiene el modelo grande caliente bloqueando VRAM.

| Tarea          | Frecuencia | Latencia importa? | Calidad importa? | Modelo ideal |
|----------------|-----------|--------------------|------------------|--------------|
| Edicion de codigo | alta   | media              | alta             | 30B coder    |
| Naming, resumen   | alta   | alta               | media            | 7B fast      |
| Plan / arquitectura | baja | baja               | muy alta         | 32B think    |
| Lectura de repo grande | media | baja          | alta             | 30B coder    |

CCR mira `x-anthropic-priority`, tamano del prompt y modelo solicitado original
para mandar cada request al modelo adecuado de forma transparente.

## Persistencia y caches

- **Ollama** mantiene los modelos en VRAM/RAM segun `keep_alive`. Los Modelfiles
  fijan 30 min (default), 15 min (fast) y 10 min (think) para no llenar VRAM.
- **CCR** no cachea por defecto. Si activas LiteLLM, su cache local te ahorra
  reprocesar prompts identicos (raro en flujos agenticos pero ayuda en tests).

## Flujo de datos en una llamada tipica

```
1. Usuario:  "refactoriza esta funcion"
2. CC manda POST /v1/messages   -> CCR (3456)
3. CCR detecta:
   - tamano contexto: 12k -> NO es longContext
   - priority: default        -> ruta = ollama,qwen3-coder-cc
4. CCR traduce mensajes Anthropic -> OpenAI chat/completions
5. CCR forwarda a Ollama (11434) con stream=true
6. Ollama ejecuta qwen3-coder-cc (carga si no esta caliente)
7. Ollama devuelve SSE en formato OpenAI
8. CCR convierte cada chunk a eventos Anthropic
9. CC pinta el stream y emite tool_use cuando toca
10. CC ejecuta la tool localmente (Read/Write/Bash)
11. Resultado regresa por la misma cadena
```

## Limites conocidos

- Tool calling de algunos modelos open-source es menos robusto que Sonnet. El
  remedio principal es usar Qwen3-Coder o DeepSeek-Coder-V2-tool-calling, que
  estan entrenados con esquemas de tools.
- El `web_search` nativo de Anthropic NO funciona offline. Si lo necesitas, hay
  que conectar una tool propia (ej. SearXNG) via MCP -> ver TROUBLESHOOTING.md.
- Vision / imagenes: ningun Qwen-Coder local las soporta bien todavia. Para eso
  conectar Qwen2.5-VL o LLaVA por separado.
