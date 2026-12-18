# Passes

Each pass: **inspect** (what to look at), **check** (concrete, answerable with a file,
selector, token or rendered evidence — never a bare "yes"), **change** (what to do
about failures). Passes work inside the established direction; replacing the
identity is a redesign and goes back to SKILL.md step 2.

Order findings by priority before editing:

- **P0** blocks use: broken task, inaccessible path, data loss, misleading state.
- **P1** missing states, contrast failures, broken responsive layout, token drift.
- **P2** hierarchy, rhythm, consistency, anti-pattern hits.
- **P3** refinement: optical alignment, micro-copy, browser-surface theming.

## critique

Review only. Never edits.

**Inspect**: `docs/design.md`, the target screens rendered at the shipped sizes,
their source, and neighboring screens for consistency.

**Check**:
- Specificity: could an unrelated product use this screen unchanged? Name what ties
  it to this product, or say nothing does.
- Anti-patterns: every hit from ANTI-PATTERNS.md, with location.
- Hierarchy (squint test): with detail blurred, are primary, secondary and groups
  still identifiable in order?
- Usability heuristics: system status visible, real-world language, undo/escape,
  consistency, error prevention, recognition over recall, clear error recovery.
- Cognitive load: decision points with more than ~4 visible options; competing
  primary actions.
- Token compliance: literal values outside the token layer.
- Accessibility and performance minimums from SKILL.md.

**Output**: a table `Priority | Location | Finding | Proposed change`, sorted P0→P3,
then two or three strengths worth keeping, then ask which items to apply.

## typeset

**Inspect**: font families and weights loaded, the type tokens, and representative
headings, body, labels, data and code.

**Check**:
- Every family has a role only it performs; at most two families (three with a
  justified outlier such as mono for code).
- Roles (display, heading, body, label, metadata, data) are distinguishable at a
  glance; adjacent steps differ clearly (ratio ~1.2–1.333 for UI, larger for display).
- Body ≥ 16px on web; prose measure 45–75ch; line height tuned to face and width
  (wider lines need more leading; serif body slightly more than sans).
- Headings use `text-wrap: balance`, prose `text-wrap: pretty` where supported.
- Light text on dark surfaces gets a touch more line height, tracking or weight.
- Tables and changing numbers use tabular numerals.
- Only used weights load; fallback is metric-matched; no invisible text or reflow on
  load.
- Long headings, localization expansion, 200% zoom and narrow containers do not break.

**Change**: collapse near-duplicate sizes into the scale, fix roles through the
tokens (not per component), drop unused weights and families, add missing font
features.

## color

**Inspect**: color tokens in both themes, every place color carries meaning
(action, selection, status, data), text on images and overlays.

**Check**:
- Every color has a role in `docs/design.md`; no literal colors in components.
- Computed contrast for every text/background pair and state, in both themes
  (4.5:1 body, 3:1 large text and non-text UI).
- The primary action is the most findable colored element; the accent is not spent
  on decoration.
- Status uses color plus text or icon; data series are distinguishable without hue
  (lightness, shape, label).
- Dark theme is composed (elevation by lighter surfaces, adjusted chroma), not
  inverted.
- Secondary text on colored surfaces is tinted from the surface, not neutral gray.
- No translucent-overlay chains whose contrast depends on what is underneath.

**Change**: remap semantic tokens rather than editing components, add missing
roles, fix failing pairs by adjusting lightness first, add non-color cues.

## layout

**Inspect**: the target at narrow, intermediate and wide sizes (and zoomed), with
real, long and empty content.

**Check**:
- Squint test passes: one clear primary, then secondary, then groups.
- Proximity groups related items; distinct groups separate. Tight inside, generous
  between; more space above a heading than below it.
- Spacing values come from the scale; rhythm alternates tight and generous instead
  of one value everywhere.
- Repeated cards or columns are genuinely equivalent content, not a framework habit.
- Density matches use frequency (dense for daily tools, airy for persuasion).
- No horizontal scroll; containers capped; gutters grow on wide screens.
- DOM, focus and screen-reader order match visual order after reflow.
- Sticky headers, safe areas and overlays never cover content or focus.

**Change**: remove containers that compensate for weak grouping, restructure at
breakpoints (reorder, collapse, reveal) rather than only shrinking, use `gap` for
sibling rhythm, move values into the spacing tokens.

## motion

**Inspect**: every transition and animation, how often the user sees each, and the
reduced-motion path.

**Check**:
- Each animation has a job: feedback, state change, spatial continuity, or one
  authored moment. "Looks nice" on a frequent action is not a job.
- Frequency rule: actions repeated many times a day (keyboard shortcuts, palette
  toggle, list navigation) are instant or near-instant.
- Durations from tokens: ~100–150ms feedback, 150–250ms small UI, 250–350ms panels,
  rarely above 500ms. Exit faster than enter.
- Easing: ease-out for entering and responding, ease-in-out for moving on screen,
  linear only for constant motion; no `ease-in` on responses, no reflexive bounce.
- Only `transform` and `opacity` (or bounded filter/clip effects); never
  `transition: all` or layout properties.
- Elements scale from their trigger, not from zero; nothing appears from `scale(0)`.
- Interruptible: reversing mid-animation does not jump.
- Reduced motion removes spatial movement but keeps meaningful feedback; content is
  visible if scripts fail.

**Change**: delete decorative animations on frequent paths, replace scattered
entrances with at most one orchestrated moment, move durations and easings to
tokens, add reduced-motion fallbacks.

## polish

Final pass before shipping. Refinement only, no concealed redesign.

**Inspect**: the complete user path, not one screen, with mouse, keyboard and touch
where they apply.

**Check**:
- Every control has default, hover, focus-visible, active, disabled, loading, error
  and success states; press feedback within ~100ms.
- Loading, empty, error, long-content and missing-content states exist and read in
  the product's voice.
- Terminology, capitalization and action names are identical across the flow
  ("Publish" button → "Published" toast).
- Alignment to the grid and spacing scale; optical alignment of icons with text.
- One icon family and weight; icon sizes from tokens.
- Images reserve space (no layout shift), have useful alt text, responsive sources.
- Browser surfaces themed: selection, caret, scrollbars, focus ring, link underline
  offset.
- No literal values, dead styles, duplicate components or debug output left behind.
- Accessibility and performance minimums from SKILL.md, re-checked after changes.

**Change**: fix in triage order (P0→P3), promote repeated values to tokens, replace
one-off implementations with the shared component, finish with a clean diff.
