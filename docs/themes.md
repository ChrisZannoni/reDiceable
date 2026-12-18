# App styles

In reDiceable 2.0.2, open **... -> Settings/Backup -> App Style** and tap a style. The change applies immediately and is saved for all characters on this tablet. Classic is the default.

| Style | Appearance |
|---|---|
| Classic | Original rounded panels and familiar sans-serif text. |
| Medieval | Serif headings, ornate double-contour frames, curved corner cutouts, corner flourishes and a shield-shaped Armor card. |
| Minimal | White paper, square corners and thin frames. |
| Arcane | Monospaced headings, beveled button outlines with corner marks and angular panels. |
| Adventurer's Journal | Serif headings, fine panel frames and stitched inset button outlines. |

Styles keep the same text sizes, controls and page navigation. They use fonts already installed on the tablet, with system-font fallbacks. Screen-refresh settings still apply. Changing a style preserves character data and affects only reDiceable; native Notes and rendered library pages retain their own appearance.

## Previews

Fictional demonstration character captured by the compiled application's automated UI test under ARM64 emulation at 1620 x 2160. Click an image to see it at full size.

| Classic | Medieval | Minimal |
|---|---|---|
| [![Classic](themes/classic.png)](themes/classic.png) | [![Medieval](themes/medieval.png)](themes/medieval.png) | [![Minimal](themes/minimal.png)](themes/minimal.png) |

| Arcane | Adventurer's Journal |
|---|---|
| [![Arcane](themes/arcane.png)](themes/arcane.png) | [![Adventurer's Journal](themes/journal.png)](themes/journal.png) |

## Validation

The automated theme tests cover all five live selections, restart/character persistence, unchanged text/control sizes, distinct rendered output, unchanged character data, and whole-block pagination on main and standalone pages. The ARM64 regression suite also covers the Settings/About return paths, refresh policies, retained background-loaded panes, drafts, spell setup, typed notes, rolls, rests and item bonuses. Paper Pro remains an emulator-tested beta.

The 2.0.2 outline checks also verify rendered borders, selected/disabled fills and unchanged corner tap targets on physical reMarkable 2 hardware and ARM64 emulation.
