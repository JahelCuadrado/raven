# `docs/design.md` contract

The project's single source of truth for visual decisions. Create it before the first
UI is written; update it in the same change whenever a token is added or changed.
Components consume tokens only (see SKILL.md, step 3).

Rules for filling it in:

- Name tokens by role, not value: `color-text-muted`, not `gray-500`;
  `space-section`, not `space-96`. Primitives (raw ramps) may exist underneath, but
  components use semantic tokens.
- Every value has a reason tied to the direction. Delete sections the platform does
  not need; do not leave placeholders behind.
- Prefer OKLCH for new web palettes (predictable lightness and chroma). Reduce chroma
  near white and black.
- Dark mode is composed, not inverted: surfaces get lighter as they rise, accents
  usually lose some chroma, and contrast is re-checked.
- Keep it short. A table per section is enough.

## Template

Copy the block below into `docs/design.md` and fill it.

```markdown
# Design

## Direction

- Product / audience / use scene: <who, where, conditions>
- Mode: <persuade | operate | read | experience>
- Aesthetic direction: <one specific sentence>
- Signature element: <the one memorable thing>
- Avoid: <defaults explicitly rejected for this product>

## Color

| Token | Light | Dark | Role |
| --- | --- | --- | --- |
| color-canvas | | | page / app background |
| color-surface | | | raised panels |
| color-surface-raised | | | menus, popovers, dialogs |
| color-text | | | primary text (≥ 4.5:1 on canvas and surface) |
| color-text-muted | | | secondary text (≥ 4.5:1) |
| color-border | | | separators, control outlines (≥ 3:1 for controls) |
| color-accent | | | primary action, selection |
| color-accent-text | | | text on accent (≥ 4.5:1) |
| color-focus | | | focus ring (≥ 3:1 against both neighbors) |
| color-success / warning / danger / info | | | status, always paired with text or icon |

Theme switching: <prefers-color-scheme | in-app setting | both>.

## Typography

- Families: <display>, <body>, <mono if code/data needs it>. Why each.
- Loading: <self-hosted woff2, subset, weights used, fallback with size-adjust>.

| Token | Size | Line height | Weight | Tracking | Use |
| --- | --- | --- | --- | --- | --- |
| text-display | | | | | |
| text-heading-1 | | | | | |
| text-heading-2 | | | | | |
| text-body | ≥ 16px | | | | |
| text-small | | | | | |
| text-label | | | | | |

Measure: body 45–75 characters. Numerals: tabular in tables and data.

## Spacing

Base unit: <4 | 8>. Scale: <e.g. 4, 8, 12, 16, 24, 32, 48, 64, 96>.
Roles: space-inline, space-stack, space-group, space-section. Container max width
and gutters per breakpoint.

## Radii

| Token | Value | Use |
| --- | --- | --- |
| radius-control | | inputs, buttons |
| radius-container | | cards, panels, dialogs |
| radius-pill | | chips, tags (only if the direction uses them) |

One radius per nesting level; an inner radius is the outer radius minus the padding.

## Elevation

| Token | Shadow / treatment | Use |
| --- | --- | --- |
| elevation-0 | none | flat content |
| elevation-1 | | raised surface |
| elevation-2 | | menus, popovers |
| elevation-3 | | dialogs |

Shadows have an offset and a soft blur and use a tint of the canvas, not pure black.
In dark mode elevation is mostly expressed with lighter surfaces.

## Motion

| Token | Value | Use |
| --- | --- | --- |
| duration-instant | 100–150ms | press feedback, toggles |
| duration-fast | 150–250ms | hovers, small popovers, dropdowns |
| duration-base | 250–350ms | panels, drawers, view changes |
| duration-slow | 400–600ms | one authored entrance, if the direction earns it |
| ease-out | e.g. cubic-bezier(0.16, 1, 0.3, 1) | entering, responding |
| ease-in-out | e.g. cubic-bezier(0.65, 0, 0.35, 1) | moving on screen |
| ease-exit | e.g. cubic-bezier(0.4, 0, 1, 1) | leaving (shorter than entering) |

Reduced motion: <what replaces spatial movement>.

## Breakpoints / size classes

<Web: widths. Native: size classes. Game: reference resolution, safe-zone %.>

## Icons

Source: <inline SVG module | SF Symbols | Material Symbols | atlas>. Style:
<outline | filled>, stroke <width>. Sizes: icon-small, icon-medium, icon-large.

## Imagery

<Only if the product uses generated images (see IMAGERY.md).> Style: <layout,
image language, finish>. Palette: <2–3 tokens>. Avoid: <subject clichés + fixed part>.
```
