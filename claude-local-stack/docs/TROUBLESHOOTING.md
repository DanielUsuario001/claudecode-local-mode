# Troubleshooting

## "ccr: command not found"

`@musistudio/claude-code-router` no quedo en el PATH global.
```powershell
npm root -g                              # ver donde npm pone los binarios
npm install -g @musistudio/claude-code-router
```
Reinicia la terminal.

## Claude Code se queda esperando para siempre

Causa #1: Ollama esta cargando el modelo por primera vez (qwen3-coder:30b puede
tardar 30-60s la primera vez). Espera o ve el log:
```powershell
Get-Content -Wait -Tail 30 .\logs\ollama.log
```

Causa #2: VRAM insuficiente y Ollama esta swapeando. Verifica:
```powershell
ollama ps
```
Si ves > 1 modelo cargado simultaneamente, descarga uno:
```powershell
# Descargar todos:
$env:OLLAMA_KEEP_ALIVE='0'; ollama ps | ForEach-Object { ollama stop $_ }
```

## "Error: model 'qwen3-coder:30b' not found"

No esta descargado:
```powershell
ollama pull qwen3-coder:30b
.\scripts\pull-models.ps1   # o usa nuestro script que ademas crea las variantes
```

## Tool calling falla / Claude Code dice "invalid tool_use"

El modelo no respeto el JSON schema. Causas:
1. Modelo no entrenado para tools -> usa `qwen3-coder-cc` o `MFDoom/deepseek-coder-v2-tool-calling`.
2. Cuantizacion muy agresiva -> usa Q4_K_M minimo, evita IQ2/IQ3.
3. Temperatura muy alta -> los Modelfiles ya bajan a 0.2; si editaste el config, restaura.

## Velocidad muy lenta (< 5 tok/s) con qwen3-coder

Probablemente tu GPU no esta siendo usada. Verifica:
```powershell
ollama ps                                      # debe decir GPU 100%
nvidia-smi                                     # debe mostrar consumo
```

Si la GPU esta a 0%:
- Reinicia Ollama: `Stop-Process -Name ollama -Force; Start-Process ollama serve`
- Asegurate de que el driver NVIDIA esta actualizado (>= 555 para CUDA 12.5)
- Aumenta `num_gpu` en `Modelfile.qwen3-coder-cc` (mas capas a GPU)

## VRAM se llena y crashea

Pasos:
1. Reduce `num_gpu` en el Modelfile (de 22 a 18 por ejemplo).
2. Reduce `num_ctx` (de 65536 a 32768).
3. Reconstruye:
   ```powershell
   ollama create qwen3-coder-cc -f config/ollama/Modelfile.qwen3-coder-cc
   ```

## Claude Code no detecta `ANTHROPIC_BASE_URL`

Versiones recientes de Claude Code respetan `ANTHROPIC_BASE_URL`. Si tienes una
version vieja, actualiza:
```powershell
npm i -g @anthropic-ai/claude-code@latest
claude --version
```

Tambien valida que `ccr code` esta seteando las env vars correctamente:
```powershell
$env:DEBUG='ccr:*'
ccr code
```

## Web search no funciona

Es esperado: Anthropic web_search es server-side. Para reemplazarlo localmente
puedes usar un MCP server tipo `searxng`:
```jsonc
// en .claude/settings.json
{
  "mcpServers": {
    "search": {
      "command": "npx",
      "args": ["-y", "mcp-searxng"],
      "env": { "SEARXNG_URL": "https://searx.be" }
    }
  }
}
```

## El symlink no se creo

Sintoma en `doctor.ps1`: "config de CCR enlazada: FAIL".
Solucion: ejecuta PowerShell como Administrador y re-corre:
```powershell
.\scripts\install.ps1 -Force
```
O activa el "Modo desarrollador" de Windows (Ajustes -> Privacidad -> Para desarrolladores).

## "longContextThreshold no parece aplicarse"

CCR cuenta tokens con tiktoken (gpt-4 encoder), que es aproximado para Qwen.
Para ser conservador, baja el threshold un 20% del valor real que quieres
(ej. si quieres ~80k de Qwen tokens, pon 64000 en el config).

## Como reportar un bug del stack

```powershell
.\scripts\doctor.ps1 > diagnose.txt
Get-Content .\logs\ccr.err.log -Tail 100 >> diagnose.txt
Get-Content .\logs\ollama.err.log -Tail 100 >> diagnose.txt
```
Ese `diagnose.txt` tiene todo lo necesario para depurar.
