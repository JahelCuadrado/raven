---
name: ui-design
description: Distinctive, intentional, accessible UI design for any stack (web, mobile, desktop, game UI/HUD). Use when building, changing, styling or reviewing any user interface — screens, pages, components, layouts, themes, design tokens, CSS/styling, icons, motion, illustrations or prompts for generated images — or when the user asks for a design critique, polish, typography, color, layout or animation pass. Not for backend, data, infrastructure or other non-visual work.
argument-hint: "critique | typeset | color | layout | motion | polish"
---

# UI Design

Build UI that looks designed for this product, not generated. Generic output comes
from defaults taken without deciding; this skill forces the decisions, fixes them in
a written contract, and checks the result.

## Ground rules

- **The brief wins.** An aesthetic, font, palette or pattern the user or brand pins
  down is followed exactly, even if it is on the anti-pattern list. The list governs
  axes the brief leaves free.
- **Refine preserves, redesign replaces.** A change to existing UI keeps its identity,
  tokens, copy and behavior outside the requested scope. Never smuggle a redesign into
  a fix. If the concept itself is wrong, say so and propose a redesign instead.
- **Match the stack.** Use the project's own styling system, component library and
  token names. Do not add a UI/animation/icon dependency for something the stack can
  already express.
- **Facts are never invented.** No made-up metrics, testimonials, customer logos or
  prices. Missing material is a labeled slot, not a fabrication.

## Workflow

### 1. Read before deciding

Read `docs/design.md` if it exists, then the existing tokens, theme files and two or
three representative components. Detect the platform: web, mobile (iOS/Android/
cross-platform), desktop, or game. Read [PLATFORMS.md](PLATFORMS.md) for anything
that is not a plain web page.

### 2. Set the direction (new surface or redesign only)

Skip for small edits inside an established system. Otherwise, before any code:

1. **Subject**: what the product is, who uses it, where and under what conditions
   (desk, phone on a commute, TV across a room, mid-game), and the one job of this
   surface.
2. **Mode**: what success looks like here.
   - *Persuade* (landing, marketing, pricing): earn attention and one action.
   - *Operate* (app, dashboard, editor, settings, HUD): scanability, consistency,
     speed. Brand lives in precise details, not spectacle.
   - *Read* (docs, articles, help): measure, rhythm, comprehension.
   - *Experience* (portfolio, gallery, game menus): the content leads.
3. **Direction**: commit to one explicit aesthetic, named in a sentence that is
   specific to the subject (e.g. "field-notebook: warm paper, ruled lines, a
   condensed grotesk, one ink-blue signal"). "Clean and modern" is not a direction.
   When a real tradition fits, name it, one per layer (layout, images, finish):
   see [STYLES.md](STYLES.md).
   Pull color, type and texture from the subject's own world (its materials,
   vernacular, era), not from category habit.
4. **Signature**: the one memorable element. Spend boldness there; keep everything
   around it quiet and disciplined.
5. **Mirror test**: would a neighboring brief in the same category produce this same
   plan? If yes, change at least one decision and say which and why.

If subject or audience is unknown and cannot be inferred, propose one concrete
reading and confirm it with the user before building.

### 3. Write the contract: `docs/design.md`

All UI uses tokens. If `docs/design.md` is missing, create it before writing UI,
following [DESIGN-CONTRACT.md](DESIGN-CONTRACT.md): direction, color tokens for light
and dark, type scale, spacing scale, radii, elevation, motion durations and easings,
breakpoints, icon rules. Then expose the tokens in the stack's native form (CSS
custom properties, Tailwind theme, SwiftUI/Compose theme, engine style asset).

- No ad-hoc values in components: no literal hex, px font sizes, one-off spacing,
  shadows or durations outside the token layer. A value needed twice becomes a token;
  a true one-off stays local with a comment saying why.
- A change that needs a new token updates `docs/design.md` in the same change.

### 4. Build

- Check every choice against [ANTI-PATTERNS.md](ANTI-PATTERNS.md) as you go. Rewrite a
  defaulted element; do not soften it.
- Structure carries meaning: borders, numbering, dividers and labels must encode
  something about the content. Group by proximity before adding containers.
- Hierarchy through contrast of size, weight, space and tone together, not size alone.
- Every interactive element ships all its states: default, hover (where hover
  exists), focus-visible, active/pressed, disabled, loading, error, success, empty.
- Write copy from the user's side: plain verbs, sentence case, buttons name their
  action ("Save changes", not "Submit"), one name per action through the whole flow,
  errors say what happened and how to fix it, empty states invite the next action.
- Use real or representative content at real lengths, including long and missing
  values and localization expansion (~30% longer strings).

### 5. Verify

Look at the rendered result whenever the environment allows (screenshot, simulator,
running build), at the sizes it ships at. Batch checks per look. Then run the
accessibility and performance minimums below, and the `polish` pass from
[PASSES.md](PASSES.md) on anything non-trivial. Before finishing, remove one
accessory: cut the decoration that does not serve the brief.

## Passes

When invoked with an argument, or when the user asks for one of these, run that pass
from [PASSES.md](PASSES.md). Each pass lists what to inspect, concrete checks and
what to change.

| Pass | Use for |
| --- | --- |
| `critique` | Review only. Prioritized findings list (P0–P3) before any edit. |
| `typeset` | Families, scale, hierarchy, measure, font loading. |
| `color` | Roles, contrast, dark mode, accent dosage. |
| `layout` | Reading order, grouping, rhythm, density, responsiveness. |
| `motion` | Purpose, timing, easing, reduced motion, cost. |
| `polish` | Final consistency and state coverage before shipping. |

`critique` never edits: it outputs the prioritized list and asks which items to fix.
Every other pass that finds more than a handful of issues lists them first, then fixes
in priority order.

## Icons

- Inline SVG (or the platform's vector format: SF Symbols, vector drawables, engine
  vector/atlas sprites) with `fill`/`stroke` set to `currentColor` so icons follow
  text color and theme.
- Decorative icon next to visible text: `aria-hidden="true"` (or the platform's
  "hidden from accessibility" flag). Standalone meaningful icon: `<title>` plus
  `role="img"`, or an accessible label on the control that contains it.
- Icon-only buttons always have an accessible name.
- One family, one stroke weight, one style (outline or filled) per hierarchy level.
  Icon sizes are tokens. Align optically to the text baseline.
- Do not install a whole icon library for a few icons: copy the needed SVGs (check
  the license) into a local icons module. Use a library only when the product needs
  many icons, and import per icon so unused ones are tree-shaken.
- Never emoji or Unicode glyphs as structural icons.

## Generated imagery

Illustrations or art from an image model: write the prompt with the seven-line
pattern in [IMAGERY.md](IMAGERY.md) and record its Style, Palette and Avoid lines in
`docs/design.md`.

## Accessibility minimums

Non-negotiable unless the user explicitly overrides one.

- **Contrast (WCAG 2.2 AA)**: body text ≥ 4.5:1, large text ≥ 3:1, icons, control
  borders and focus indicators ≥ 3:1 against adjacent colors. Check both themes and
  every state, including placeholder and disabled-but-readable text.
- **Color is never the only signal**: pair it with text, shape, icon or position.
- **Focus**: every interactive element has a visible `:focus-visible` (or platform
  equivalent) style; never remove the outline without a replacement. Focus order
  follows visual order; sticky UI never hides the focused element.
- **Hit targets**: ≥ 24×24 CSS px on web (aim for 44×44 on touch), 44×44 pt on iOS,
  48×48 dp on Android. Expand the hit area, not the glyph.
- **Reduced motion**: honor `prefers-reduced-motion` / platform setting. Remove
  spatial movement, keep meaningful opacity/color feedback. Nothing stays hidden.
- **Semantic structure**: native elements first (`button`, `a`, `label`, `nav`,
  `main`, headings in order, lists, tables for tabular data). Every input has a
  visible label; errors sit next to their field and are announced.
- **Scaling**: text zooms to 200% without loss; respect Dynamic Type / font scale.
  Never disable pinch zoom.

## Performance tie-in

Speed is part of the design. Follow the project's performance rules in `CLAUDE.md`.

- **Fonts**: at most two families, only the weights actually used (prefer one
  variable font), self-hosted, subset to the needed scripts, `woff2`, preload only
  the above-the-fold face, `font-display: swap` with a metric-matched fallback
  (`size-adjust`) to avoid layout shift.
- **Images**: modern formats (AVIF/WebP), responsive `srcset`/`sizes`, explicit
  `width`/`height` or `aspect-ratio` to reserve space, `loading="lazy"` below the
  fold, `fetchpriority="high"` on the hero image only. SVG for illustrations and
  icons.
- **Animation**: animate `transform` and `opacity` only. Never `transition: all`;
  never animate `width`, `height`, `top`, `left` or margins (use transforms/FLIP).
  Bound blur, filter and shadow effects to small regions. Use `will-change` only
  during an animation. Pause off-screen loops.
- **No dependency for effects** the platform does natively (CSS transitions, View
  Transitions, Web Animations API, platform animators).

## Sources

Distilled and rewritten from these skills (wording is original; ideas credited):

- Anthropic `frontend-design` — [anthropics/skills](https://github.com/anthropics/skills)
  and [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official)
  (Apache-2.0): subject-grounded direction, plan-then-review, mirror test, AI default
  clusters, "spend boldness in one place", UX writing.
- [pbakaus/impeccable](https://github.com/pbakaus/impeccable) (Apache-2.0): modes,
  refine-vs-redesign, craft floor and bans, pass structure, motion timing table.
- [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill) (MIT): no violet
  default, one main action per screen, no captions or invented facts, verify at real
  widths.
- [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill)
  (MIT): priority-ordered rule categories, touch/safe-area/dark-mode checklist, icon
  discipline.
- [Nutlope/hallmark](https://github.com/Nutlope/hallmark) (MIT): token-only floor,
  layout and overflow bans, label and meta-string tells.
- [emilkowalski/skills](https://github.com/emilkowalski/skills) (MIT): animation
  frequency rule, easing choice, durations, press feedback.
- beailabs, "Guía de estilos y generación de carteles" (2026, no license stated:
  ideas only): seven-line image prompt, named AI-image tells, three style layers,
  fresh session per style. Style names follow the public art-history vocabulary
  also used by John Hartnup's "Poster Prompts" catalog; descriptions are original.
