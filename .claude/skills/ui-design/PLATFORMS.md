# Platform notes

The workflow, contract and passes are the same everywhere. These notes adjust the
checks to each platform. Platform conventions win over web habits: a native app that
ignores its platform feels broken, however distinctive it looks.

## Web

- Mobile-first breakpoints; viewport meta set; zoom never disabled.
- `overflow-x: clip` on `html`/`body` rather than `hidden`; never size with `100vw`.
- Grid tracks holding images use `minmax(0, 1fr)`; long words wrap
  (`overflow-wrap: anywhere` on user content).
- Prefer container queries for components reused in different widths.
- Theme via CSS custom properties; respect `prefers-color-scheme`,
  `prefers-reduced-motion` and `prefers-contrast`.
- Content is visible with scripting off; animations start from a visible state.

## Mobile (iOS, Android, cross-platform)

- Follow the platform's guidelines (Apple Human Interface Guidelines, Material 3)
  for navigation, back behavior, gestures, sheets and system controls. Cross-platform
  stacks still use each platform's navigation and back conventions.
- Respect safe areas for fixed headers, tab bars and bottom actions; scroll content
  has insets so nothing hides behind fixed bars.
- Hit targets 44×44 pt (iOS) / 48×48 dp (Android), with ≥ 8 pt/dp between targets.
- Support Dynamic Type / font scale without truncating or overlapping.
- Pressed feedback (opacity, ripple, highlight) without changing layout bounds.
- One primary gesture per region; every gesture has a visible button alternative.
- Bottom navigation: at most five destinations.
- Tokens map to the native theme (SwiftUI environment / asset catalog colors,
  Compose `MaterialTheme`, Flutter `ThemeData`, React Native theme object). No
  per-screen literal colors.
- Test the smallest supported phone, a large phone and a tablet, both orientations,
  both themes.

## Desktop (native, Electron, Tauri, web apps used all day)

- Density is a feature: daily tools favor compact, scannable layouts over airy
  marketing spacing.
- Keyboard first: every action reachable by keyboard, standard shortcuts honored
  (copy, undo, find, preferences), shortcuts shown in menus and tooltips.
- Native menus, window controls and title bar behavior per OS; do not redraw them
  unless the product truly needs it.
- Layout survives window resize down to the minimum supported size.
- Frequent actions are instant: no open/close animation on palettes, menus or panes
  the user toggles all day.
- Hover is available, but nothing essential lives only in hover.

## Game UI and HUD

- Legibility over busy, moving backgrounds: text and icons need a backing plate,
  outline or shadow tuned to stay ≥ 4.5:1 in the worst scene.
- Keep critical HUD and text inside the safe zone (TVs crop edges; reserve roughly
  5–10% margin) and away from where the action happens on screen.
- UI scales with resolution and offers a user UI-scale and text-size setting;
  design at a reference resolution and test the smallest target (handheld) and a TV
  viewed from the couch.
- Full controller and keyboard navigation: a visible focus state on every menu
  element, predictable focus movement, back always on the same button.
- Input prompts match the active device (gamepad family, keyboard, touch) and switch
  when the player switches.
- Never rely on color alone: offer colorblind-safe palettes or pair color with shape
  and icon (enemy vs ally, rarity, health).
- Diegetic and HUD motion follows the same rules: purposeful, short, skippable, with
  a reduced-motion / reduced screen-shake option.
- Tokens live in the engine's style assets (theme resources, style sheets, data
  assets), not hardcoded per widget.
- Performance: atlas UI sprites, avoid per-frame layout rebuilds and overdraw from
  stacked translucent panels.
