<h1 align="center">Claude MLocal Hub</h1>

<p align="center">
  Hub de workspace para <strong>Claude Code</strong> con <strong>modelos locales</strong> (<a href="https://ollama.com">Ollama</a>), <a href="https://www.npmjs.com/package/@musistudio/claude-code-router">claude-code-router</a> (CCR) y rutas claras para varios productos en <code>projects/</code>. Sin datos sensibles en git: plantillas + sync con <code>.env</code> local.
</p>

<br />

<p align="center">
  <img src="./assets/readme-hero.png" width="96%" alt="Claude MLocal Hub — modelos locales, Claude Code y CCR" />
</p>

<br />

<p align="center">
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-0A0A0A?style=for-the-badge&labelColor=1a1a2e" alt="MIT" /></a>
  <a href="https://docs.claude.com/en/docs/claude-code/overview"><img src="https://img.shields.io/badge/Claude_Code-docs-D4A574?style=for-the-badge&labelColor=1a1a2e" alt="Claude Code docs" /></a>
  <a href="https://ollama.com"><img src="https://img.shields.io/badge/Ollama-local_models-111111?style=for-the-badge&logo=ollama&logoColor=white&labelColor=1a1a2e" alt="Ollama" /></a>
  <a href="https://nodejs.org/"><img src="https://img.shields.io/badge/Requisito-Node.js_18+-3178C6?style=for-the-badge&logo=node.js&logoColor=white&labelColor=1a1a2e" alt="Node.js" /></a>
</p>

<p align="center">
  <a href="#visión">Visión</a> ·
  <a href="#arquitectura">Arquitectura</a> ·
  <a href="#capacidades">Capacidades</a> ·
  <a href="#inicio-en-3-pasos">Inicio</a> ·
  <a href="#configuración">Configuración</a> ·
  <a href="#operación">Operación</a>
</p>

---

## Visión

Este repositorio **no es una aplicación web**: es un **hub de orquestación** para equipos o individuos que quieren **reglas, memoria, skills y MCP** versionados en un solo sitio, separados del código de cada producto bajo `projects/`.

| Principio | En la práctica |
|-----------|----------------|
| **Separación** | La raíz del hub contiene stack + `memory/` + scripts; cada SaaS o lib vive en `projects/<nombre>/`. |
| **Portabilidad** | Clonar → `claude-local-stack/.env.example` → `.env` → `pull-models` / `start` → trabajar. Nada secreto versionado. |
| **Aislamiento** | Config project-scoped: el `~/.claude/` global **no** se sobrescribe; solo aplica el hub dentro de esta carpeta. |

---

## Arquitectura

```mermaid
flowchart LR
  subgraph Hub["Raíz del hub"]
    MEM[memory/*.md]
    SYN[sync-to-claude.ps1]
    TPL[config/claude/*.template]
    SC[sync-claude.ps1]
    ENV[claude-local-stack/.env]
  end
  subgraph Runtime["Tu máquina"]
    CC[Claude Code CLI]
    CCR[CCR :3456]
    OL[Ollama :11434]
  end
  subgraph Products["Productos"]
    P1[projects/saas-a]
    P2[projects/saas-b]
  end
  MEM --> SYN
  SYN --> CC
  TPL --> SC
  ENV --> SC
  SC --> CC
  CC --> CCR
  CCR --> OL
  CC --> P1
  CC --> P2
```

---

## Capacidades

<table>
<tr>
<td width="33%" valign="top">

### Modelos locales

Variantes Ollama (`qwen3-8b-cc`, `gpt-oss-cc`, etc.) definidas en Modelfiles y routing CCR. Matriz y comandos en [`claude-local-stack/docs/MODELS.md`](./claude-local-stack/docs/MODELS.md) y [`memory/10-stack.md`](./memory/10-stack.md).

</td>
<td width="33%" valign="top">

### Automatización Windows

Scripts PowerShell: `start.ps1`, `stop.ps1`, `doctor.ps1`, `sync-config.ps1`, `sync-claude.ps1`, `pull-models.ps1`. Ver [`claude-local-stack/README.md`](./claude-local-stack/README.md).

</td>
<td width="33%" valign="top">

### Extensión controlada

Skills y MCP parten de plantillas en `claude-local-stack/config/claude/`. Tras editar, `.\scripts\sync-claude.ps1` genera `.mcp.json` y `.claude/` en la raíz del hub (archivos ignorados por git).

</td>
</tr>
</table>

---

## Inicio en 3 pasos

**1. Clonar y modelo base**

```powershell
git clone <tu-url-remota>.git
cd <nombre-del-repo>
Copy-Item claude-local-stack\.env.example claude-local-stack\.env
cd claude-local-stack
npm install -g @musistudio/claude-code-router
npm install -g @anthropic-ai/claude-code
.\scripts\install.ps1         # primera vez: enlace/sync de config de CCR
.\scripts\pull-models.ps1     # descarga Ollama + construye variantes (largo)
```

**2. Brave Search (opcional)** — rellena `BRAVE_API_KEY` en `claude-local-stack/.env` ([dashboard Brave Search API](https://api-dashboard.search.brave.com/app/keys)). Sin clave válida puedes trabajar igual; sincroniza para que `.mcp.json` use literal `replaceme` hasta que configures la key.

```powershell
.\scripts\sync-claude.ps1
cd ..
.\memory\sync-to-claude.ps1
```

**3. Arrancar y abrir Claude Code**

```powershell
cd claude-local-stack
.\scripts\start.ps1
cc-coder            # requiere aliases: .\scripts\install-aliases.ps1
```

| Necesitas | Comando / doc |
|-----------|----------------|
| Diagnóstico | `.\scripts\doctor.ps1` |
| Detalles de instalación | [`claude-local-stack/docs/SETUP.md`](./claude-local-stack/docs/SETUP.md) |
| Incidencias | [`claude-local-stack/docs/TROUBLESHOOTING.md`](./claude-local-stack/docs/TROUBLESHOOTING.md) |

Si PowerShell bloquea scripts: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

---

## Configuración

### Variables de entorno (stack)

Toda la plantilla documentada está en [`claude-local-stack/.env.example`](./claude-local-stack/.env.example). Resumen:

| Variable | Rol |
|----------|-----|
| `CCR_APIKEY` / `ANTHROPIC_API_KEY` | Clave “falsa” coherente con CCR (tráfico local, no es cloud Anthropic). |
| `ANTHROPIC_BASE_URL` | `http://127.0.0.1:3456` — apunta a CCR. |
| `BRAVE_API_KEY` | MCP Brave; **no** subir a git. |

El archivo **`.env` no se versiona**. Solo **`.env.example`** define el contrato para el equipo.

### Qué genera sync (ignorado por git)

| Artefacto | Origen |
|-----------|--------|
| `CLAUDE.md` | `memory/sync-to-claude.ps1` |
| `.mcp.json`, `.claude/settings.json`, `.claude/skills/` | `claude-local-stack/scripts/sync-claude.ps1` |
| `~/.claude-code-router/config.json` | `sync-config.ps1` (copia desde `config/claude-code-router/config.json`) |

### Estructura del repositorio

```
.
├── LICENSE
├── README.md
├── .gitignore
├── .env.example              <- puntero; el .env real está en claude-local-stack/
├── PROMPT.md                 <- prompt único para onboarding con otra IA (copiar/pegar)
├── assets/
│   └── readme-hero.png       <- banner referencial del README
├── memory/                   <- memoria global del hub (markdown numerado)
├── projects/                 <- productos (_template, playground, …)
├── arranque/                 <- notas rápidas opcionales
└── claude-local-stack/
    ├── .env.example
    ├── config/
    │   ├── claude/           <- templates + skills fuente
    │   ├── claude-code-router/
    │   └── ollama/           <- Modelfiles
    ├── docs/
    ├── logs/                 <- .gitkeep; *.log ignorados
    └── scripts/
```

---

## Operación

| Tema | Recomendación |
|------|----------------|
| Secretos | Nunca subas `.env`, `.mcp.json` renderizado, ni `CLAUDE.local.md` de un producto. Rota claves si estuvieron en un remoto público. |
| MCP | Regenera con `sync-claude.ps1` tras cambiar plantillas o `.env`. |
| Proyectos | Cada carpeta en `projects/` puede ser su propio repo y CI. |

### Seguridad

Si clonaste una copia antigua de este árbol con `.mcp.json` ya rellenado, **rota** la API key en el proveedor (p. ej. Brave) y vuelve a generar el archivo solo en local.

### Solución de problemas frecuentes

| Síntoma | Acción |
|---------|--------|
| Scripts no ejecutan | `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` |
| CCR no arranca | `.\scripts\doctor.ps1` y revisar `claude-local-stack/logs/` |
| Claude Code no usa Ollama | Comprueba `ANTHROPIC_BASE_URL` y que CCR escuche en `:3456` |
| Modelo no encontrado en Ollama | `.\scripts\pull-models.ps1` o `ollama list` |

---

## Subir a GitHub

```powershell
cd <raiz-del-clon>
git init
git add .
git status    # verifica que NO aparezcan .env, .mcp.json, CLAUDE.md, logs/*.log
git commit -m "chore: initial hub import"
git branch -M main
git remote add origin https://github.com/<usuario>/<repo>.git
git push -u origin main
```

Personaliza el copyright en [`LICENSE`](./LICENSE) si lo deseas (sustituye la línea de copyright por tu nombre u organización).

---

## Licencia

MIT — ver [`LICENSE`](./LICENSE).
