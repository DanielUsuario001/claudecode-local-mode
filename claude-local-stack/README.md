# claude-local-stack

Stack ordenado y reproducible para usar **Claude Code** con **modelos locales** (Ollama) en
una laptop con **8 GB VRAM + 48 GB RAM** (RTX 5060 / Windows 11 / PowerShell).

> Idea central: Claude Code habla protocolo Anthropic. Ollama habla OpenAI-compatible.
> Entre medio metemos un *router* que traduce y elige el mejor modelo por tipo de tarea.

```
Claude Code  ──>  claude-code-router  ──>  Ollama  ──>  qwen3-coder / qwen3 / qwen2.5-coder
   (CLI)         (traduce + enruta)       (motor)        (modelos)
```

## Quickstart

```powershell
cd claude-local-stack

# 1. Instalar router + enlazar config
.\scripts\install.ps1

# 2. Descargar modelos recomendados (tarda; pesa ~25 GB)
.\scripts\pull-models.ps1

# 3. Arrancar servicios
.\scripts\start.ps1

# 4. Diagnosticar (opcional pero recomendado primera vez)
.\scripts\doctor.ps1

# 5. Lanzar Claude Code apuntando a tu router local
ccr code
```

A partir de aqui Claude Code funciona normal pero *gratis*, *offline*, y con *tu hardware*.

## Estructura

```
claude-local-stack/
├── config/
│   ├── claude-code-router/config.json   # routing por rol
│   ├── ollama/                          # Modelfiles optimizados
│   │   ├── Modelfile.qwen3-coder-cc     # principal (default + longContext)
│   │   ├── Modelfile.qwen-coder-fast    # background (rapido)
│   │   └── Modelfile.qwen3-think        # think mode
│   └── litellm/config.yaml              # alternativa opcional
├── scripts/
│   ├── install.ps1
│   ├── pull-models.ps1
│   ├── start.ps1
│   ├── stop.ps1
│   ├── doctor.ps1
│   └── benchmark.ps1
├── docs/
│   ├── ARCHITECTURE.md
│   ├── MODELS.md
│   ├── ROUTING.md
│   ├── SETUP.md
│   └── TROUBLESHOOTING.md
└── logs/                                # gitignored
```

## Modelos (resumen)

| Rol            | Modelo                  | VRAM ocupada | Velocidad esperada | Para que sirve                   |
|----------------|-------------------------|--------------|--------------------|----------------------------------|
| `default`      | qwen3-coder-cc (30B-A3B MoE) | ~7 GB GPU + ~12 GB RAM | 25-35 tok/s | Todas las tareas agenticas       |
| `background`   | qwen-coder-fast (7B)    | ~5 GB GPU    | 70-100 tok/s       | Resumir, nombrar, tasks rapidas  |
| `think`        | qwen3-think (32B)       | ~7 GB GPU + RAM       | 8-15 tok/s | Razonamiento profundo            |
| `longContext`  | qwen3-coder-cc          | igual        | igual              | Contextos > 60k tokens (256k max)|

Detalles, alternativas y por que en `docs/MODELS.md`.

## Comandos clave del dia a dia

```powershell
ccr code                       # iniciar sesion Claude Code (usa modelo default)
ccr code "explica este bug"    # one-shot
.\scripts\doctor.ps1           # health check
.\scripts\benchmark.ps1        # medir tok/s
.\scripts\stop.ps1             # apagar router (ollama queda)
```

Dentro de Claude Code, cambia de ruta sobre la marcha:

```
/model ollama,qwen3-coder-cc      # forzar default
/model ollama,qwen-coder-fast     # forzar fast (background)
/model ollama,qwen3-think         # forzar think
```

## Por que este stack y no otro

- **claude-code-router**: especifico para Claude Code, soporta routing por rol (background/think/longContext) que las alternativas genericas no traducen bien.
- **Ollama**: ya lo tienes y maneja offload GPU+CPU automatico, critico con 8 GB VRAM.
- **Qwen3-Coder-30B-A3B**: MoE -> solo 3B params activos por token, calidad de modelo grande, velocidad de modelo chico. Estado del arte 2025-2026 para coding agentico.
- **LiteLLM opcional**: si en algun momento quieres conectar otra IDE/agente que solo habla OpenAI o Anthropic, lo levantas en paralelo con `start.ps1 -WithLiteLLM`.

Mas teoria en `docs/ARCHITECTURE.md`.
