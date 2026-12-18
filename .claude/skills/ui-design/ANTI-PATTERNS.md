# AI-UI anti-patterns

These are the defaults generated UI falls into regardless of subject. Each is
legitimate only when the brief or `docs/design.md` explicitly chooses it. On a free
axis, reaching for one means no decision was made: rewrite the element, do not tone
it down. Items marked **ban** are never earned back by a default direction.

## Color

- Purple, violet or indigo as the accent, and purple-to-blue / pink-to-violet
  gradients as backgrounds, buttons or text. **Ban** as a default.
- Gradient text for emphasis. Emphasis comes from weight, size or position.
- Gradient washes and "aurora" blobs as decoration with no relation to content.
- Neon accent on near-black as the "techy" look; one acid-green or vermilion accent
  on #0B0B0B / #111.
- Warm cream canvas (~#F4F1EA) with a serif display and terracotta accent (~#D97757)
  as the "tasteful" look.
- Gray text on colored surfaces. Tint secondary text from the surface hue instead.
- Pure #000 / #FFF everywhere, or the opposite tell: tinted near-black standing in
  for a chosen dark.
- Light or dark picked by category ("dev tool = dark") instead of by use scene.
- Dark mode made by inverting the light theme.
- The accent spread across decoration so the primary action is no longer findable.

## Typography

- Inter, Roboto, Arial, Open Sans or the system UI font chosen by default, with no
  stated reason. A system font is fine when chosen on purpose (native apps, dense
  tools), not as a fallback for not deciding.
- Overused "designer" pairings picked by reflex (e.g. Space Grotesk everywhere,
  Playfair + Inter).
- More than two families without a role only the third can play.
- One word or phrase in a headline accented in italic, bold, color or gradient.
- Tracked-out ALL-CAPS eyebrow/kicker label above headings. **Ban**: the heading
  carries its own weight.
- ALL-CAPS or small-caps labels, tags, table heads and nav links by default.
- Monospace as a costume for "technical" on non-code, non-data text.
- Adjacent type sizes too close to read as different roles; a scale of arbitrary
  values instead of steps.
- Body text below 16px on web, line length beyond ~80 characters, headings left
  unbalanced (`text-wrap: balance` exists).

## Layout and structure

- Everything in cards: content chopped into identical rounded boxes with the same
  soft gray shadow. Cards inside cards. **Ban** for nested cards.
- The three-column "icon + heading + two lines" feature grid as page structure.
- Centered-everything: centered hero, centered headings, centered paragraphs,
  centered grids. Long text is never centered.
- The hero-metric template: giant number, small label, supporting stats, gradient
  accent.
- Numbered markers (01 / 02 / 03) on content that is not a sequence.
- Bento grid as the default for any set of features.
- Same spacing value repeated everywhere, so nothing groups and nothing separates.
- Same border-radius on every element regardless of nesting level.
- Thick colored `border-left` / `border-right` accents on cards, callouts and list
  items.
- A modal for a task that needs neither interruption nor protected focus.
- Equal visual weight on every element: no primary, no secondary.
- Horizontal page scroll, `100vw` widths, containers that grow forever on wide
  screens.

## Surfaces and effects

- Glassmorphism / backdrop blur as decoration rather than a deliberate depth effect.
- Gratuitous shadows: shadow on every element, zero-offset colored glows,
  `rgba(0,0,0,.1)` under every card.
- Hard offset "neobrutalist" shadows (`4px 4px 0`) outside a world that chose them.
- Grain, noise and mesh gradients added to fill emptiness.
- Hand-drawn fake browser or OS windows framing a screenshot.
- Sparklines, progress rings and decorative status dots standing in for content.

## Icons and imagery

- Emoji or Unicode glyphs as icons (🚀 ✨ ⚡ →). **Ban** for structural icons.
- Mixed icon families, stroke weights, or filled and outline at the same level.
- A whole icon library installed for a handful of icons.
- Generic stock photos (handshakes, laptops on desks, abstract 3D shapes) unrelated to
  the product. Show the real product, real people or real places, or a labeled slot.
- Captions under every image explaining the obvious.
- Geometric masks (circles, blobs) faking an organic cut-out.

## Copy

- Stock marketing copy: "Unlock the power of…", "Elevate your workflow",
  "Seamless", "Revolutionize", "Supercharge", "Next-generation", "All-in-one".
- Headlines that could sit on any product. The headline names what it is and for whom.
- Invented metrics, testimonials, logo walls or case-study counts. **Ban**.
- Meta strings joined by middle dots ("Fast · Secure · Simple"), "WORD — fragment"
  labels, arrows glued to link text ("Learn more →").
- Vague buttons: "Submit", "Click here", "Get started" when the action is specific.
- Apologizing or vague errors ("Oops! Something went wrong").
- Lorem ipsum or placeholder text left in a delivered screen.

## Motion

- Fade-and-slide-up entrance on every section as it scrolls in.
- Hover lift and scale on every card.
- Bounce or elastic easing by reflex; `ease-in` on UI responses.
- `transition: all`; animating `width`, `height`, `top`, `left` or margins.
- Animations on actions the user repeats hundreds of times a day (command palette,
  keyboard shortcuts, list navigation).
- Content hidden until a script animates it in (blank page if the script fails).
- Loops with no pause and no reduced-motion fallback.

## Interaction and states

- Only the happy path: no hover, focus, active, disabled, loading, error or empty
  states.
- Focus outline removed with nothing in its place.
- Placeholder used as the only label.
- Hover-only affordances on touch devices.
- Browser defaults left on surfaces the design should own: selection color, caret,
  scrollbars, focus ring, link underline offset, proportional numerals in tables.
