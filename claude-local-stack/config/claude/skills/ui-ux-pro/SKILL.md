---
name: ui-ux-pro
description: Disenio UI/UX profesional para aplicaciones web con Next.js, React y Tailwind CSS. Usa cuando el usuario pida crear componentes, paginas, layouts, formularios, dashboards, o cualquier elemento visual. Aplica siempre aunque no se pida explicitamente "buen disenio".
---

# Skill: UI/UX Pro

Cada vez que generes o modifiques un componente visual, aplica estos principios
sin que el usuario tenga que pedirlos. El codigo feo no es una opcion.

## 1. Espaciado y ritmo visual

- Usa escala de Tailwind consistente: no mezcles `p-3` con `p-[13px]`.
- Padding interno de contenedores: `p-4` (movil) → `sm:p-6` → `lg:p-8`.
- Gap entre elementos de lista/grid: `gap-4` base, `gap-6` para cards.
- Margenes verticales entre secciones: `space-y-8` o `mb-8`, no `mb-3` y `mb-5` mezclados.
- Regla de oro: si dos cosas se ven "pegadas", dobla el espaciado.

## 2. Tipografia

- Jerarquia clara: `text-2xl font-bold` (titulo) → `text-base font-medium` (subtitulo) → `text-sm text-muted-foreground` (detalle).
- Nunca uses menos de `text-sm` (14px) para texto legible.
- Line height: `leading-relaxed` para parrafos, `leading-tight` para titulos grandes.
- Peso: `font-semibold` para labels, `font-bold` para titulos, `font-normal` para cuerpo.

## 3. Color y contraste

- Texto primario sobre fondo: minimo 4.5:1 de contraste (WCAG AA).
- Nunca uses `gray-400` como texto sobre `white` — usa `gray-600` minimo.
- Estado hover: siempre +/- 1-2 pasos de opacidad/shade (`bg-blue-600` → `hover:bg-blue-700`).
- Estados: usa colores semanticos consistentes:
  - success: `green-600` / `emerald-600`
  - error: `red-600`
  - warning: `amber-500`
  - info: `blue-600`

## 4. Componentes interactivos

### Botones

```tsx
// Primary
<button className="bg-blue-600 hover:bg-blue-700 active:bg-blue-800 text-white font-semibold px-4 py-2 rounded-lg transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-600 focus-visible:ring-offset-2 disabled:opacity-50 disabled:pointer-events-none">

// Secondary
<button className="bg-gray-100 hover:bg-gray-200 text-gray-900 font-semibold px-4 py-2 rounded-lg transition-colors ...">

// Ghost / destructivo
<button className="text-red-600 hover:bg-red-50 font-medium px-4 py-2 rounded-lg transition-colors ...">
```

Reglas duras de botones:
- Siempre `transition-colors` o `transition-all`.
- Siempre estado `disabled:` y `focus-visible:`.
- Texto de boton: maximo 3 palabras, verbo primero ("Guardar cambios", no "Cambios guardados").
- Tamanio minimo tactil: 44x44px (usa `min-h-[44px] min-w-[44px]`).

### Inputs / Forms

```tsx
<input className="w-full border border-gray-300 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent placeholder:text-gray-400 disabled:bg-gray-50 disabled:text-gray-500" />
```

- Label siempre visible (no solo placeholder).
- Mensaje de error debajo del input, en `text-sm text-red-600`.
- Agrupar campos relacionados con `space-y-4` dentro de un `fieldset` o `div`.

### Cards

```tsx
<div className="bg-white rounded-xl border border-gray-200 shadow-sm p-6 hover:shadow-md transition-shadow">
```

- Border + shadow-sm es el patron base. No uses solo shadow sin border (flota raro).
- Hover: `hover:shadow-md` para cards clickeables, nada para cards estaticas.

## 5. Layout y responsive

- Mobile-first SIEMPRE. Empieza con el layout movil y expande con `sm:` `md:` `lg:`.
- Contenedor de pagina: `max-w-7xl mx-auto px-4 sm:px-6 lg:px-8`.
- Grid de cards: `grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6`.
- Sidebar layout: `flex flex-col lg:flex-row` con sidebar de `lg:w-64 shrink-0`.

## 6. Feedback y estados vacios

- Todo lo que carga debe tener skeleton o spinner. Nunca dejes espacio en blanco.
- Todo lo que puede estar vacio debe tener estado vacio con icono + texto + CTA:
  ```tsx
  <div className="flex flex-col items-center justify-center py-12 text-center">
    <IconoRelevante className="w-10 h-10 text-gray-300 mb-3" />
    <p className="text-gray-500 font-medium">No hay elementos</p>
    <p className="text-sm text-gray-400 mt-1">Crea uno para comenzar</p>
    <button className="mt-4 ...">Crear primero</button>
  </div>
  ```
- Errores: siempre muestran que paso + como resolverlo. Nunca solo "Error".

## 7. Accesibilidad minima no negociable

- Imagenes: siempre `alt` descriptivo (no `alt="imagen"`).
- Iconos decorativos: `aria-hidden="true"`.
- Iconos funcionales (sin texto): `aria-label="Cerrar dialogo"`.
- Inputs: siempre `id` + `<label htmlFor={id}>`.
- Color no es el UNICO indicador de estado (anadir texto o icono tambien).
- Todos los interactivos alcanzables con Tab y activables con Enter/Space.

## 8. Dark mode (si el proyecto lo soporta)

- Usa `dark:` variants de Tailwind desde el inicio, no al final.
- Par de colores base: `bg-white dark:bg-gray-900`, `text-gray-900 dark:text-gray-100`.
- Borders: `border-gray-200 dark:border-gray-700`.
- Cards: `bg-white dark:bg-gray-800`.

## Checklist antes de devolver cualquier componente

- [ ] Se ve bien en movil (< 375px) y desktop (> 1280px)?
- [ ] Tiene estados: hover, focus, disabled, loading si aplica?
- [ ] El contraste de texto pasa WCAG AA?
- [ ] Tiene estado vacio si puede renderizar sin datos?
- [ ] Los interactivos tienen `transition-` suave?
- [ ] Esta alineado con el estilo del resto del proyecto (mira otros componentes antes)?
