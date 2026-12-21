# App styles

In reDiceable 2.4.9, open **... -> Settings/Backup -> App Style** and tap a style. The change applies immediately and is saved for all characters on this tablet. Classic is the default.

| Style | Appearance |
|---|---|
| Classic | Original rounded panels and familiar sans-serif text. |
| Medieval | Serif headings, ornate double-contour frames, curved corner cutouts, corner flourishes and a shield-shaped Armor card. |
| Minimal | White space, borderless buttons, unboxed Sheet statistics and minimal separators. Selected and pressed controls stay clearly highlighted. |
| Arcane | Monospaced headings, beveled button outlines with corner marks and angular panels. |
| Character Sheet | White form-style paper, double outlined fields, an Armor shield and oval ability-score badges. |
| Adventurer's Journal | Shared ruled-paper baselines, Kalam handwriting, black sketched rectangles/ovals for key controls, underlined word actions, scribbled unavailable states and a frayed page edge. |

Styles keep the app features and page navigation. Journal uses compact ruled rows with optically centered drawn button outlines, while equipment actions remain underlined words. Inventory entries use three lines, with their divider continuing after the weight/cost text. Disabled actions use rough diagonal scribbles with readable labels. Journal bundles Kalam Regular and Bold under the SIL Open Font License 1.1 and loads them when first selected. Other styles use fonts already installed on the tablet, with system-font fallbacks. Screen-refresh settings still apply. Changing a style preserves character data and affects only reDiceable; native Notes and rendered library pages retain their own appearance.

## Previews

Fictional demonstration characters captured by the compiled application's automated UI tests. Journal previews come from reMarkable 2; the other style previews use ARM64 emulation at 1620 x 2160. Click an image to see it at full size.

| Classic | Medieval | Minimal |
|---|---|---|
| [![Classic](themes/classic.png)](themes/classic.png) | [![Medieval](themes/medieval.png)](themes/medieval.png) | [![Minimal](themes/minimal.png)](themes/minimal.png) |

| Arcane | Adventurer's Journal |
|---|---|
| [![Arcane](themes/arcane.png)](themes/arcane.png) | [![Adventurer's Journal](themes/journal.png)](themes/journal.png) |

## Validation

The automated theme tests cover all six live selections, restart/character persistence, text sizing, complete tap targets, optical centering in Journal frames, distinct rendered output, unchanged character data, and whole-block pagination on main and standalone pages. The ARM64 regression suite also covers the Settings/About return paths, refresh policies, retained background-loaded panes, drafts, spell setup, typed notes, rolls, rests and item bonuses. Paper Pro remains an emulator-tested beta.

The 2.2.0 outline checks also verify rendered borders, selected/disabled fills and unchanged corner tap targets on physical reMarkable 2 hardware and ARM64 emulation.

Character Sheet draws its own interface frames, inspired by the [official fillable sheet](https://media.wizards.com/2016/dnd/downloads/5E_CharacterSheet_Fillable.pdf).

[![Character Sheet](themes/sheet.png)](themes/sheet.png)

Journal Inventory uses complete three-line entries with functional Main/Off/Edit word controls and a darker hand-drawn separator on the weight/cost line. Writing and paper rules keep the same phase when turning pages. [Inventory preview](themes/journal-inventory.png).

Journal also uses darker drawn dividers between cards and inline sections. Sheet skills occupy consecutive ruled lines, and the selected navigation tab has a longer, heavier underline. Additional fictional-character captures from reMarkable 2: [Sheet skills](themes/journal-sheet.png) and [Combat separators and active navigation](themes/journal-combat.png), and [Spells separators](themes/journal-spells.png).

Journal 2.4.1 uses open-ended drawn frames, a curved active-tab underline, transparent nested lists and draft/checklist cards, and one torn outer page edge. Unavailable titles and descriptions share one scribble. Level Up completion checkboxes sit below their instructions. Catalog Previous/Next reuses seven result rows in every style; on reMarkable 2 the tap handler measured about 1 ms and the rendered frame about 100 ms.

Additional v2.4.1 tablet captures: [transparent catalog and whole-page rules](themes/journal-catalog.png), [Level Up checklist and drawn checkboxes](themes/journal-level-up.png).

Journal 2.4.2 keeps creation fields transparent and places class and skill choices on consecutive rules. Pagination labels center inside their controls, while refresh-setting labels, values and radio circles share a ruled baseline. Sheet saving throws use drawn ovals with an extra row of space. The outside page edge shows layered sheets and worn, folded corners.

Updated reMarkable 2 captures: [Creation](themes/journal-creation.png), [compact skill choices](themes/journal-creation-skills.png), [Settings alignment and layered corners](themes/journal-settings.png), [Library import notes on one page](themes/journal-library.png), and [Spells page 2](themes/journal-spells-page-2.png).

Version 2.4.3 shows a loading notice before changing styles, retains Journal pane geometry and drawings, and waits for a stable presented frame before clearing ghosting. Pagination masks any overlap at the next page's first visible ink. The new regression test also applies a late layout change while a refresh is pending.

The 2.4.3 pagination captures show [Spells page 1](themes/journal-spells-page-1.png) and [page 2](themes/journal-spells-page-2.png) without overlapping page content.

Version 2.4.4 adds touch swipes in every style: swipe left or up for the next pagination page, right or down for the previous page. Zoomed original library pages retain section/column panning; column reading follows reading order. Journal uses five stable vector variations each for rectangles and ovals, with different gaps and overlapping pen strokes. Quick Dice D100 sits one rule higher, and character details have a centered class field and an extra ruled line before Species.

Tablet previews: [Quick Dice](themes/journal-quick-dice.png), [character details](themes/journal-character-details.png), and [ten drawn frame variations](themes/journal-frame-variants.png).

Version 2.4.5 uses the original v2.4.3 rectangle drawing for Journal dialogs and the ellipsis menu. Smaller controls retain the five frame variations.

The original v2.4.3 oval joins the five newer oval drawings, for six oval variations in Journal.

[Five rectangles and six ovals](themes/journal-six-ovals.png), captured in ARM64 emulation.

Version 2.4.6 handles swipe drags over controls through both direct touch and mouse-event delivery. Ordinary taps remain active; a swipe cancels the control underneath.

Version 2.4.7 retains pointer input over static cards and text, as well as controls and blank areas, using a shared invisible input surface behind page content.

A physical reMarkable 2 check confirmed finger swipes beginning on spell titles/descriptions inside AppLoad.

The whole-item pagination regression checks spell/combat cards, inventory rows and nested Library search results in Classic, Medieval, Minimal, Arcane and Character Sheet. It measures actual card and text bounds, verifies complete coverage within visible page boundaries, and recreates the former measured-input-area defect as a negative control. Journal retains its separate ruled-layout and pagination suite.

Version 2.4.8 keeps the Library shell on one page in every style, with pagination only inside the result window. Its result area uses the remaining space between the search controls and the import/footer information.

Native reMarkable 2 examples: [Classic Library](themes/library-classic.png) and [Journal Library](themes/journal-library.png), captured with fictional sample data.
