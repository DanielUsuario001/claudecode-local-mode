# Modelos: que usar, por que, y como cargan

> Hardware referencia: **RTX 5060 Laptop 8 GB VRAM + 48 GB RAM**.

## TL;DR (recomendacion final)

| Rol         | Modelo                              | Comando                                |
|-------------|-------------------------------------|----------------------------------------|
| default + longContext | **qwen3-coder-cc** (30B-A3B MoE) | `ollama pull qwen3-coder:30b` + Modelfile |
| background  | **qwen-coder-fast** (qwen2.5-coder:7b) | ya lo tienes + Modelfile             |
| think       | **qwen3-think** (qwen3:32b)         | ya lo tienes + Modelfile               |

`scripts\pull-models.ps1` los baja y construye solo.

## Calculo rapido de VRAM

Regla practica para Q4_K_M:
```
VRAM_modelo ≈ params_GB * 0.55   (Q4 con KV cache para ~16k contexto)
```

| Modelo                 | Params | Tamano disco | VRAM estimada (Q4) | Cabe en 8 GB? |
|------------------------|--------|--------------|--------------------|----------------|
| qwen2.5-coder:7b       | 7B     | 4.7 GB       | ~5 GB              | SI completo    |
| qwen3:8b               | 8B     | 5.2 GB       | ~5.5 GB            | SI             |
| deepseek-coder-v2-tool | 16B    | 8.9 GB       | ~9 GB              | NO, offload    |
| qwen3-coder:30b (MoE)  | 30B/3A | ~18 GB       | ~7 GB activos      | SI con offload |
| qwen3:32b              | 32B    | 20 GB        | ~22 GB             | NO, offload    |

Notar el truco MoE: **qwen3-coder:30b** tiene 30B totales pero solo 3B activos por token,
por eso se comporta como un modelo de ~5-6 GB en VRAM aunque pese 18 GB en disco.
El resto de expertos vive en RAM y solo se mueven a VRAM cuando son consultados.

## Por que qwen3-coder:30b y no DeepSeek-V3 / GLM-4.5 / Devstral

| Modelo            | Params  | Tool calling | Velocidad en tu hw | Veredicto |
|-------------------|---------|--------------|--------------------|-----------|
| Qwen3-Coder 30B-A3B | 30B/3A | excelente  | 25-35 tok/s        | **GANADOR** |
| DeepSeek-V3 671B    | 671B/37A | excelente | no cabe (671 GB)  | descartado |
| GLM-4.5-Air 110B-A12B | 110B/12B | bueno  | ~5 tok/s          | muy lento |
| Devstral Small 24B  | 24B    | bueno        | 10-15 tok/s       | aceptable |
| DeepSeek-Coder-V2 16B | 16B  | con MFDoom variant | 15-20 tok/s | bueno backup |
| Llama-3.3 70B       | 70B    | medio        | ~3 tok/s          | descartado |

Qwen3-Coder gana por la combinacion **MoE + entrenamiento agentico + 256k context**.
DeepSeek-Coder-V2-tool-calling sirve como backup secundario para cuando el 30B esta caliente con otra tarea.

## Quantizaciones: que elegir

Ollama por defecto baja Q4_K_M de cada modelo. Es el sweet spot para coding:

- **Q4_K_M** (default): minima perdida de calidad vs FP16, mitad del tamano de Q8.
- **Q6_K**: si te sobra VRAM/RAM y quieres mas calidad. Para qwen3-coder pesa ~25 GB,
  cabe en RAM + offload pero baja velocidad.
- **Q8_0**: solo para benchmarks. No se nota en outputs reales de coding.
- **IQ3_XS / IQ2_M**: NO recomendado para tool calling. La cuantizacion agresiva
  rompe los esquemas JSON de tools.

Para forzar otra quant:
```powershell
ollama pull qwen3-coder:30b-a3b-instruct-q6_K
```

## Tool calling: por que importa para Claude Code

Claude Code es esencialmente un loop de tool calls (Read, Write, Edit, Bash, Glob,
Grep, Task...). Si el modelo no respeta el schema JSON de tools, el flujo se rompe.

Modelos que han demostrado tool calling robusto en Ollama:
- Qwen3-Coder-Instruct (todas variantes)
- Qwen3 (todas, con thinking off)
- MFDoom/deepseek-coder-v2-tool-calling (la version "vanilla" deepseek-coder-v2 falla)
- Llama 3.1/3.3 Instruct
- Mistral Small / Devstral

NO usar para tool calling con Claude Code:
- Modelos `code` puros (no instruct): code-llama, starcoder, deepseek-coder (v1)
- Cuantizaciones IQ2/IQ3
- Modelos < 7B (calidad de schema insuficiente)

## Si tienes mas hardware en el futuro

- **+16 GB VRAM (24 GB total)**: pasa a `qwen3-coder:30b-a3b-q6_K` y subes calidad.
- **GPU dedicada >= 24 GB**: prueba `glm-4.5-air` o `devstral:24b` en FP16 paralelo.
- **Mac M3 Max 64 GB**: la misma config funciona casi identica con MLX en lugar de
  Ollama; cambia solo el `api_base_url` en el config del router.

## Comandos utiles de gestion

```powershell
ollama list                            # ver modelos
ollama ps                              # ver cuales estan cargados ahora
ollama show qwen3-coder-cc             # ver Modelfile efectivo
ollama rm qwen3-coder:30b              # liberar disco
ollama cp qwen3-coder:30b mi-variante  # duplicar para experimentar
```
