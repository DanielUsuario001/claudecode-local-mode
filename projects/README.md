# projects/

Aqui van todos los repos / proyectos donde vas a trabajar con Claude Code (modelos locales).

## Como crear un proyecto nuevo

```powershell
cd projects    # dentro de la raiz del hub
Copy-Item -Recurse _template mi-nuevo-proyecto
cd mi-nuevo-proyecto

# Edita CLAUDE.md con el contexto especifico del proyecto.
# (Opcional) Inicializa git:
git init

# Claude Code desde la raiz del proyecto (alias habitual: cc-coder)
cc-coder
```

Claude Code, al arrancar dentro de la carpeta del proyecto, puede combinar hasta **varios** `CLAUDE.md` al subir carpetas desde el cwd (documentacion oficial Anthropic):

1. **Opcional usuario**: `~/.claude/CLAUDE.md` (global en tu cuenta)
2. **Hub**: `CLAUDE.md` en la raiz del clon si corres `memory/sync-to-claude.ps1` antes
3. **Este repo**: `projects/<nombre>/CLAUDE.md` solo para ese proyecto

## Estructura recomendada por proyecto

```
mi-proyecto/
├── CLAUDE.md           <- memoria del proyecto (al kickoff)
├── CLAUDE.local.md     <- memoria privada (gitignored, secrets/contexto)
├── README.md           <- README normal del proyecto
├── .gitignore
└── (codigo del proyecto)
```

## Carpetas especiales aqui

| Carpeta      | Para que sirve                                          |
|--------------|---------------------------------------------------------|
| `_template/` | Plantilla a copiar para nuevos proyectos                |
| `playground/`| Sandbox para pruebas rapidas, scripts sueltos, "scratch"|

## Reglas de oro

- **Un proyecto = una carpeta**. No mezcles repos.
- **`ccr code` se lanza desde la raiz del proyecto**, no desde mas arriba.
- **Si trabajas con varios proyectos a la vez**, abres terminales separadas; Ollama y CCR son compartidos (un solo router para todos).
- **Secretos / `.env` van en `CLAUDE.local.md`** o `.env`, jamas en `CLAUDE.md` (que probablemente commitearas).
