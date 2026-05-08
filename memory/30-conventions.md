# Convenciones de codigo

## Naming

- **Archivos**: kebab-case (`user-profile.ts`, `auth_service.py`).
- **Carpetas**: kebab-case o snake_case (consistente dentro del repo).
- **Componentes (React/Vue)**: PascalCase (`UserProfile.tsx`).
- **Constantes**: SCREAMING_SNAKE_CASE.
- **Variables/funciones**: camelCase (JS/TS), snake_case (Python/Go con caps export).

## Commits (Conventional Commits)

```
feat(auth): add JWT refresh token rotation
fix(api): handle 429 retry-after header
docs(readme): update install instructions
refactor(db): extract query builder
chore(deps): bump zod to 3.23
test(parser): add edge cases for empty input
```

Reglas:
- Imperativo, presente, minusculas en el subject.
- 50 chars max en subject. Body en lineas <= 72 chars.
- Un commit = un cambio logico. Si no puedes resumirlo en una linea, parte el commit.

## PRs

- Titulo igual que un commit Conventional.
- Descripcion con 3 secciones: **Summary**, **Why**, **Test plan**.
- < 400 lineas de diff cuando sea posible. Si crece mas, partir.

## Tests

- Test al lado del archivo: `foo.ts` -> `foo.test.ts`.
- Naming: `describe('<modulo>')` + `it('should <comportamiento>')`.
- Cada test debe ser independiente (no orden).
- Mocks solo cuando es ineludible; preferir test integration con DB en memoria.

## Errores

- Nunca `catch` silencioso. Siempre logear o re-lanzar con contexto.
- Errores tipados/customizados para casos esperados (`NotFoundError`, `ValidationError`).
- Nunca usar `any` o `dynamic` para evadir el sistema de tipos.

## Dependencias

- Versiones exactas en lockfile (commitear `package-lock.json` / `pnpm-lock.yaml` / `uv.lock`).
- Una dependencia nueva debe justificarse en el commit message si no es trivial.
- Auditoria periodica: `pnpm audit` / `pip-audit` / `cargo audit`.
