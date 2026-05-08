# Extensiones de Claude Code: MCP servers + Skills (project-scoped)

Aparte del modelo local + CCR, hay dos puntos de extension que ya estan
configurados: **MCP servers** (tools externas) y **Skills** (protocolos
auto-cargados).

## Arquitectura: 3 archivos en la raiz de Claude_MLocal/

Claude Code v2.1.x lee estos archivos cuando arrancas dentro de Claude_MLocal/:

```
Claude_MLocal/
├── .mcp.json                       <- MCP servers (raiz, no dentro de .claude/)
├── CLAUDE.md                       <- memoria concatenada (raiz)
└── .claude/
    ├── settings.json               <- model, env, theme (NO mcpServers)
    └── skills/                     <- skills (copiadas desde config/claude/skills/)
```

**Importante: cada archivo tiene un comportamiento distinto** segun como Claude Code lo busca:

| Archivo | Busqueda | Donde lo ponemos |
|---|---|---|
| `.mcp.json` | recursiva desde cwd hacia arriba | raiz de `Claude_MLocal/` |
| `CLAUDE.md` | recursiva desde cwd hacia arriba | raiz de `Claude_MLocal/` |
| `.claude/skills/` | recursiva desde cwd hacia arriba | raiz de `Claude_MLocal/.claude/` |
| `.claude/settings.json` | SOLO en cwd directo (no sube) | raiz de `Claude_MLocal/.claude/` |

Por eso `mcpServers` NO va en `settings.json` (no funcionaria recursivo) sino
en `.mcp.json`. El global `~/.claude/` NO se toca.

## Source-of-truth (versionable)

```
claude-local-stack/
├── .env                                  <- BRAVE_API_KEY (gitignored)
├── .env.example                          <- plantilla con placeholders
├── config/claude/
│   ├── settings.json.template            <- model + env (sin secrets)
│   ├── mcp.json.template                 <- mcpServers con ${BRAVE_API_KEY}
│   └── skills/
│       └── ui-ux-pro/SKILL.md            <- skill de ejemplo; anade carpetas aqui
└── scripts/
    └── sync-claude.ps1                   <- renderiza templates + copia skills
```

`sync-claude.ps1` lee `.env`, sustituye `${VAR}` en los templates y escribe los
3 archivos de destino (`.mcp.json`, `.claude/settings.json`, `.claude/skills/`).

`memory/sync-to-claude.ps1` concatena `memory/*.md` y escribe `CLAUDE.md` **solo en la raiz del hub**.

El `.gitignore` raiz cubre los artefactos generados en esa raiz (`/CLAUDE.md`,
`.mcp.json`, `.claude/settings.json`, `.claude/skills/`). Los `projects/*/CLAUDE.md`
del repo **si** pueden versionarse. Lo que se versiona aqui son los templates y
cada `SKILL.md` fuente.

## MCP servers configurados

### `brave-search` (busqueda web)

- Paquete npm: `@modelcontextprotocol/server-brave-search` (v0.6.2 instalado).
- Se ejecuta con `npx -y` desde `.mcp.json`.
- API key en `.env` como `BRAVE_API_KEY`.
- Tools que expone:
  - `brave_web_search` - busqueda general. USA SIEMPRE ESTA.
  - `brave_local_search` - sesgo geografico.
- **NO uses `Web Search` nativo**: requiere Anthropic API y devuelve 0 resultados.
- Quota free: 2000 queries/mes.

Verificar conexion del MCP:

```powershell
# Desde la raiz del hub (donde esta la carpeta claude-local-stack/)
claude mcp list
# Esperado: brave-search: ... - OK Connected
```

Dentro de Claude Code: `/mcp` debe mostrar `brave-search connected`.

### Como agregar otros MCP servers

1. Anade el server a `config/claude/mcp.json.template` bajo `mcpServers`:
   ```json
   "mi-server": {
     "command": "npx",
     "args": ["-y", "@org/server-name"],
     "env": { "API_KEY": "${MI_API_KEY}" }
   }
   ```
2. Si necesita secreto, agregalo a `.env` y `.env.example` (con placeholder).
3. Corre `.\scripts\sync-claude.ps1`.
4. Reabre `cc-coder` para que Claude Code cargue el MCP.

## Skills activas (project-scoped)

Viven en `<hub>/.claude/skills/` (generadas por sync) desde
`config/claude/skills/<nombre>/SKILL.md`. En **este repo** viene de ejemplo:

| Skill       | Cuando se activa (frontmatter `description`)     |
|-------------|--------------------------------------------------|
| `ui-ux-pro` | UI/UX profesional Next.js/React/Tailwind         |

Para anadir mas: crea una carpeta bajo `config/claude/skills/` con `SKILL.md` y
corre `sync-claude.ps1`.

### Como agregar/editar skills

1. Cada skill es una carpeta en `config/claude/skills/<nombre>/SKILL.md` con
   frontmatter YAML:
   ```yaml
   ---
   name: mi-skill
   description: Cuando se activa esta skill (lo lee el modelo)
   ---
   ```
2. El cuerpo es markdown libre con el protocolo.
3. Mantenlo CORTO: tokens del skill se inyectan en cada sesion. Apunta a
   <250 lineas por skill.
4. Corre `.\scripts\sync-claude.ps1`.

## Comandos rapidos

```powershell
cd claude-local-stack

.\scripts\sync-claude.ps1            # aplica settings + skills + .mcp.json
.\scripts\sync-claude.ps1 -DryRun    # ver que cambiaria sin escribir

# Memoria (CLAUDE.md):
cd ..\memory
.\sync-to-claude.ps1                 # concatena memory/*.md a Claude_MLocal/CLAUDE.md
```

## Limites a recordar

- **MCP overhead en qwen3:8b**: cada tool MCP suma definiciones al prompt.
  Si el tool calling empieza a fallar, deshabilita Brave temporalmente borrando
  `Claude_MLocal/.mcp.json` (se regenera con sync-claude.ps1).
- **Rotacion de API keys**: si rotas la key de Brave, edita `.env` y vuelve
  a correr `sync-claude.ps1`. Los templates no necesitan cambios.
- **Quota Brave**: 2000 queries/mes. Monitoriza uso en https://api-dashboard.search.brave.com/
- **Global intacto**: si abres Claude Code FUERA de Claude_MLocal/, NO ves
  estos skills ni el MCP. Eso es intencional para no interferir con otras
  instalaciones.
