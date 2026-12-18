# Generated imagery

For illustrations, hero art, posters, empty-state art or any image the product gets
from an image model. The output of this skill is the prompt and its record; the
image is generated with whatever tool the project uses.

## The prompt pattern

Always the same seven lines, in the same order. Only the bracketed parts change.

```text
Format: [aspect ratio and size, e.g. 16:9 at 1600×900, 4:5 vertical]
Purpose: [what the image is and where it appears, e.g. empty state of the inbox]
Content: [the subject and the exact facts it shows]
Style: [layout tradition], [image language], [finish] (see STYLES.md)
Text: none (or: "[exact text]" and no other text)
Palette: [2–3 colors taken from the design tokens]
Avoid: [subject clichés]. Distressed texture, dry brush strokes, speed lines,
sparkle rays around objects, brush-stroke underlines, glossy 3D render look,
glowing purple-blue gradients, lens flare
```

- **Text: none by default.** Text in a UI belongs in the UI (selectable, translatable,
  accessible), not baked into pixels. Allow image text only for standalone artifacts
  (posters, social cards), always with the exact strings and "and no other text".
- **Palette from tokens.** Two or three colors pulled from `docs/design.md` keep the
  image inside the product's system and away from the default gradient.
- **Avoid line**: subject clichés first, then the fixed part. Removing a cliché
  without naming a replacement in Style lets the model put another cliché in.

## Finding the clichés

1. Generate the image once with no style, and list what it repeats (for a fitness
   app: smiling runners, finish lines, slanted sporty type).
2. When a result has something you cannot name, ask the model what it is called.
   What has a name can be removed or requested.
3. Add those names to the Avoid line and record them.

## Working rules

- **Fresh session per style.** Iterating "now in style X" in the same session keeps
  leftovers from the previous image. Paste the full pattern into a new session and
  change only the Style line. Stay in one session only to retouch an image you keep.
- **Regional edits** repeat what must not change, because selections leak.
- **Record it.** The chosen Style, Palette and Avoid lines go in `docs/design.md`
  (Imagery section) so every later image matches.
- Images still follow the SKILL.md rules: alt text that says what the image shows
  (empty `alt` if purely decorative), modern formats, reserved dimensions, no
  invented people, logos or facts presented as real.
