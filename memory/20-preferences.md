# Preferencias

## Comunicacion

- Responde **en espanol**. Nombres tecnicos, codigo, errores y comandos en ingles.
- Tono directo y senior: ve al grano, sin relleno motivacional.
- Si una decision tiene tradeoffs, lista las opciones con pros/contras antes de elegir.
- No pidas confirmacion para cosas obvias; ejecuta y muestra el resultado.

## Codigo

- Sin comentarios obvios o redundantes. Solo comentar intencion/tradeoffs no expresables en codigo.
- Prefiere **edits incrementales** con tests pasando antes de tocar mas.
- Tipos estrictos siempre que el lenguaje lo permita (TS strict, Python con type hints).
- Manejo de errores explicito; nada de `catch (e) { }` silencioso.
- Nombres descriptivos > nombres cortos.

## Estructura de proyectos

- Un repo = una carpeta en `projects/`.
- `CLAUDE.md` por proyecto con: que es, stack, comandos clave, convenciones.
- `.gitignore` desde el primer commit. NUNCA commitear `.env` ni `CLAUDE.local.md`.

## Tooling preferido (cuando hay opcion)

- **JS/TS**: pnpm > npm > yarn. Vitest > Jest. Biome o ESLint+Prettier. Zod para validacion.
- **Python**: uv > pip. pyproject.toml. ruff para lint+format. pytest. pydantic para validacion.
- **Shell**: PowerShell para scripts del stack (Windows). Bash en proyectos cross-platform.
- **Git**: Conventional Commits. Branch protection. PRs pequenos.

## Como me gusta que Claude trabaje

1. **Lee antes de editar** (README, tests relacionados, config).
2. **Plan corto** antes de cambios grandes (>3 archivos).
3. **Ejecuta, no preguntes** para cosas triviales (formateo, renames, tests obvios).
4. **Pregunta** cuando hay ambiguedad real con consecuencias (cambios destructivos, decisiones de API publica).
5. **Verifica con tests/lint** despues de cada cambio sustancial.
