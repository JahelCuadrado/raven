# Named styles

Vocabulary for step 2 (Direction). A named tradition gives the model something
concrete to aim at; adjectives ("clean", "modern", "bold") do not. Pick names from
the subject's own world, not from what looks good in general.

## Three layers

"Style" is three separate decisions. Each controls one layer, so one name per layer
can be combined in a single direction:

| Layer | Decides | In UI |
| --- | --- | --- |
| Layout tradition | grid, type, hierarchy, how text is placed | page structure, type scale, spacing rhythm |
| Image language | how shapes, figures and color are drawn | illustrations, empty states, hero art, icons |
| Finish | grain, inks, paper, surface | textures, shadows, color dosage, borders |

Write it as one line: `layout: Swiss; images: cut paper; finish: two-ink risograph`.
Combinations that clash on purpose are the least generic; check them against the
accessibility minimums before committing.

## Layout traditions

| Name | What it implies for UI | Fits |
| --- | --- | --- |
| Swiss / International Typographic | strict grid, grotesk sans, large type, white space, flush-left | tools, docs, data-heavy screens |
| Bauhaus | primary colors, circle/square/triangle, sans, no ornament | education, playful but ordered products |
| Constructivist | diagonals, red and black, huge type, photomontage | campaigns, events, activism |
| De Stijl | thick black rules, red/yellow/blue blocks on white | dashboards with strong sections, art |
| Contemporary editorial | very large headline, serif + sans mix, careful imagery | content, publishing, portfolios |
| Brutalist | raw blocks, heavy type, visible structure, no softening | developer tools, alternative brands |
| Wayfinding / signage | pictograms, arrows, color codes, high legibility | maps, transport, step-by-step flows |
| Mid-century modern | flat organic shapes, warm muted colors, optimism | consumer apps, home, food |
| Art Deco | geometric elegance, stepped forms, gold on dark | luxury, events, hospitality |
| Memphis | squiggles, geometric confetti, clashing colors | informal, youth, games |
| Japanese minimal | large empty space, one element, calm | wellness, premium, reading |
| New Wave typography | layered, broken grid, mixed sizes on purpose | music, culture, creative tools |
| Victorian broadside | stacked wood types, centered, many families | fairs, crafts, nostalgic brands |

## Image languages

| Name | Look |
| --- | --- |
| Cut paper (Matisse) | organic shapes in flat colored paper, no outlines |
| Botanical / scientific line | fine line drawing, labels, one accent color |
| Technical drawing / blueprint | construction lines, annotations, one ink |
| Woodcut / linocut | coarse carved lines, hard black and white |
| Ukiyo-e flat planes | outlines, flat color fields, asymmetric framing |
| Pop art halftone | dot screens, black contours, saturated flat color |
| Polish poster school | one metaphorical image that means something else |
| Child's paint + pro typography | naive paint drawing, set with professional type |
| Pixel art | visible pixels, limited palette |

## Finishes

| Name | Look | UI note |
| --- | --- | --- |
| Risograph | two or three flat inks, slight misregistration, grain | keep grain off text; static texture, small file |
| Letterpress | pressed ink, heavy paper, strong contrast | subtle inner shadow at most |
| Halftone / newsprint | visible dot screen, paper tone | for images only, never behind body text |
| Cyanotype | Prussian blue and white | check contrast of white on blue |
| Monochrome + one accent | black and white, one color for the main action | very robust for accessibility |
| Screenprint | flat overlapping inks, registration offset | offsets as a decorative layer only |

## Traps

- Styles that are themselves today's AI default: contemporary flat illustration,
  glassmorphism, aurora gradients, vaporwave statues, synthwave grids. Use only when
  the brief asks for them.
- Styles with their own lettering (Art Nouveau, psychedelic, ukiyo-e, Glasgow): do not
  force another typeface on them; keep the UI text in a readable family and let the
  style live in headings or art.
- Political traditions (Soviet propaganda, revolutionary posters) carry meaning; use
  them only when the subject earns it.
- A named style is a direction, not a costume: tokens, contrast, states and
  performance rules still apply in full.
