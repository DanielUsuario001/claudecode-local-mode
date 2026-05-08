# Contexto del usuario

## Hardware

- **Laptop con Windows 11** (build 26200), PowerShell 5.1+
- **GPU**: NVIDIA RTX 5060 Laptop (8 GB VRAM)
- **CPU/RAM**: 48 GB RAM total
- **Disco**: SSD rapida

## Como trabajo

- Uso **Claude Code** (CLI Anthropic) con **modelos locales via Ollama**
- Conexion router: **claude-code-router (CCR)** en puerto 3456
- Todos los modelos corren offline, gratis
- Idioma de comunicacion preferido: **espanol** (codigo y nombres tecnicos en ingles)

## Limitaciones importantes del stack local

- La tool nativa `Web Search` de Claude Code **NO funciona** (requiere Anthropic API).
  Para buscar en internet usar SIEMPRE `brave_web_search` del MCP de Brave.
- Vision/imagenes: el modelo actual (qwen3:8b) no es multimodal.

## Donde vivo en disco

Estructura esperada en la **raiz del clon** (donde abres Claude Code para el hub):

```
<raiz-del-hub>/
├── claude-local-stack/       <- router, configs, scripts
├── projects/                 <- repos de producto (opcionalmente cada uno con su git)
│   ├── _template/
│   └── playground/
└── memory/                   <- source-of-truth de la memoria global (sync a CLAUDE.md)
```
