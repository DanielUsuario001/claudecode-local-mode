# memory/

Source-of-truth de la **memoria de proyecto** para Claude Code (no global).

## Como funciona

```
memory/*.md   ─(sync-to-claude.ps1)─>   <Claude_MLocal>/CLAUDE.md
                                         ^
                                         +--- Claude Code lee esto cuando trabaja
                                              dentro de Claude_MLocal/ y subcarpetas
```

Editas los archivos aqui. Corres el sync. Claude Code los recoge en la siguiente
sesion que arranque dentro de `Claude_MLocal/` (incluyendo `projects/...`).

**El global `~/.claude/CLAUDE.md` NO se toca** — esto evita interferir con otras
instalaciones o instancias de Claude Code en otras carpetas de tu disco.

## Archivos

| Archivo               | Para que                                                |
|-----------------------|---------------------------------------------------------|
| `00-overview.md`      | Quien eres, hardware, contexto general                  |
| `10-stack.md`         | Tu stack local (paths, comandos, modelos)               |
| `20-preferences.md`   | Preferencias de codigo y comunicacion                   |
| `30-conventions.md`   | Convenciones (idioma, naming, commits)                  |
| `40-extensions.md`    | MCP servers + skills configurados (project-scoped)      |
| `snippets/`           | Prompts/snippets reutilizables (NO se concatenan)       |
| `decisions/`          | ADRs - decisiones arquitectonicas (NO se concatenan)    |

El sync **concatena** todos los `.md` raiz en orden alfabetico (por eso el
prefijo numerico). `snippets/` y `decisions/` NO se concatenan automaticamente
- son referencia. Si quieres que algun snippet entre a la memoria, copia su
contenido a uno de los archivos numerados.

## Comandos

```powershell
# Sincronizar (sobrescribe Claude_MLocal/CLAUDE.md)
.\sync-to-claude.ps1

# Ver que va a sincronizarse SIN escribir
.\sync-to-claude.ps1 -DryRun

# Backup automatico antes de sobrescribir (default ON)
.\sync-to-claude.ps1                # crea Claude_MLocal/CLAUDE.md.bak.<timestamp>
```

## Edicion en vivo (sin sync)

Si quieres editar la memoria del proyecto directamente sin pasar por sync:

```
notepad ..\CLAUDE.md   # desde la carpeta memory/
```

Pero cualquier cambio ahi se **pierde** la proxima vez que corras el sync.
Por eso es mas seguro editar aqui en `memory/*.md`.

## Que NO meter aqui

- Secretos, tokens, passwords (la memoria viaja con cada request al modelo).
- Cosas especificas de UN sub-proyecto: esas van en el `CLAUDE.md` de ese
  proyecto (ej. `projects/mi-app/CLAUDE.md`).
- Documentos largos que no son contexto util (la memoria de proyecto se manda
  en cada llamada y consume tokens).

## Tamano recomendado

Apunta a < 4000 tokens en total. Mas que eso desperdicia contexto y degrada
respuestas. El sync te avisa si te pasas.
