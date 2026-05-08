# 0001 - Stack local con CCR + Ollama + Qwen3-Coder

- **Estado**: Aceptado
- **Fecha**: 2026-05-07

## Contexto

Quiero usar Claude Code en local con una laptop de 8 GB VRAM + 48 GB RAM. Las
opciones eran:

1. Llamar a Ollama directo desde Claude Code via env var `ANTHROPIC_BASE_URL`.
2. Usar **claude-code-router (CCR)** entre medio.
3. Usar LiteLLM como proxy.

## Decision

Elegimos **CCR + Ollama + variantes Modelfile de Qwen3-Coder/Qwen3/Qwen2.5-Coder**.

## Razones

- Claude Code y Ollama hablan protocolos distintos (Anthropic vs OpenAI). CCR es
  el unico router maduro que ademas hace **routing por rol** (default / background
  / think / longContext) que aprovecha modelos diferentes para cada tipo de tarea.
- Ollama maneja offload GPU+CPU automatico, critico con solo 8 GB VRAM.
- Qwen3-Coder-30B-A3B (MoE, solo 3B activos por token) da calidad de modelo grande
  con velocidad de modelo chico. Es el sweet spot 2025-2026 para coding agentico
  en hardware modesto.

## Alternativas descartadas

- **DeepSeek-V3 671B**: no cabe (671 GB).
- **GLM-4.5-Air 110B-A12B**: muy lento en este hardware (~5 tok/s).
- **Devstral 24B**: aceptable pero peor que Qwen3-Coder en tool calling agentico.
- **LiteLLM solo**: routing semantico mas pobre que CCR para flujos Claude Code.

## Consecuencias

- Plus: setup gratis, offline, privado, ~25-35 tok/s en default.
- Minus: tool calling open-source es ~90% tan robusto como Sonnet (no 100%).
- Minus: web search no funciona out-of-the-box (requiere MCP server adicional).

## Referencias

- `claude-local-stack/docs/ARCHITECTURE.md`
- `claude-local-stack/docs/MODELS.md`
