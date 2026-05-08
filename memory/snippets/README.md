# snippets/

Prompts y snippets reutilizables. NO se sincronizan automaticamente a la
memoria global - son referencia. Si quieres que algo entre a la memoria,
copia su contenido a uno de los archivos numerados de `..\` (00, 10, 20, 30).

## Como organizar

Un archivo por snippet. Nombre descriptivo en kebab-case.

```
snippets/
├── refactor-large-component.md
├── add-zod-validation.md
├── debug-perf-react.md
├── code-review-checklist.md
└── readme-from-package-json.md
```

## Convenciones de cada snippet

```markdown
# <titulo>

**Cuando usar**: <descripcion breve>

**Modelo recomendado**: qwen3-coder-cc / qwen-coder-fast / qwen3-think

## Prompt

```
<el prompt copy-paste listo>
```

## Notas
- <tips, edge cases, etc>
```
