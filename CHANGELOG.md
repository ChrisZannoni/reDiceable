# Changelog

## 3.1.0 (reMarkable 2)

- Add per-page Blank, Ruled, Wide ruled and Graph paper, changeable after writing.
- Add a device-wide default notes paper setting for new pages and sessions; existing pages keep their own background.
- Darken paper guides and restore them after hardware erasing without baking them into saved ink.
- Fix erased writing returning after refreshing or reopening a saved session. Adopt the erased ink checkpoint before redrawing the paper; encode PNGs in the background.
- Preserve the fast native writing path without replacing strokes on ordinary pen-up. Reduce repeated work in paper-pixel processing.
- Add background, persistence, eraser-refresh-reopen and repeated navigation regression coverage. Writing, erasing, guide restoration and saved-session reopen confirmed on RM2 software 3.29.2.1. Paper Pro remains on 2.4.9 beta.36.

## 3.0.0 (reMarkable 2)

- Replace beta handwriting with native pen input and a working hardware eraser, without replacing strokes on pen-up.
- Add named, per-character notes sessions with thumbnails, explicit search, long-press rename/delete, page management and five pen thicknesses. New sessions ask for a name before creation.
- Add finger page turns and a timed add-page shortcut, a full-size writing area and background image saves. Preserve the active session when returning from other screens.
- Choose Notes (the new default), Typed notes or Native notes in one compact Settings row below screen refresh options.
- Fix native-manager ownership during navigation and pending button actions on clean notes pages. Include capture, persistence, input and return-navigation regressions.
- Bundle the notes capture worker in the compiled app and Windows installer. Paper Pro remains on 2.4.9 beta.36; this native renderer targets RM2 software 3.29.2.1.

## 2.4.9 / Paper Pro beta.36

- Send only new strokes and edited fragments from Beta in-app handwriting to the character model; remove the live conversion of every stored point after each stroke.
- Serialize and sync quiet handwriting autosaves off the UI thread, then publish only current snapshots without invalidating the writing surface. Explicit flush, switching, deletion and shutdown retain safe save ordering.
- Cache stroke paths and bounds, erase a swept region once per movement, and repaint only removed segments. Preserve raw Marker and Qt pen/eraser input and the existing saved-note format.
- Add sample-note latency and autosave-race regressions; verify pixel-identical erased-note reloads. See docs/handwriting-performance.md for measured tablet timings.

## 2.4.8 / Paper Pro beta.35

- Fit the Library controls, search result window and import/footer information on one outer page. Only the search results paginate.
- Add independent whole-item pagination regression checks for spells, inventory, combat and nested Library results in the five non-Journal styles, including a negative control for the former measured-input surface defect.

## 2.4.7 / Paper Pro beta.34

- Retain swipe input on static card/text surfaces using an invisible input area behind paginated content and Library column images. Controls retain their own taps.
- Cover spell/item titles and plain card bodies in swipe regression checks.

## 2.4.6 / Paper Pro beta.33

- Accept swipe drags delivered through child controls as mouse events as well as direct touch events. Preserve ordinary taps and cancel the underlying control when a swipe takes over.
- Check actual spell and inventory controls in all six styles with both input paths.

## 2.4.5 / Paper Pro beta.32

- Journal dialogs and the ellipsis menu use the original v2.4.3 rectangle outline. Smaller controls retain varied frames.
- The original v2.4.3 oval joins the five newer oval drawings, for six oval variations in Journal.

## 2.4.4 / Paper Pro beta 31

- Add touch swipe pagination in every style, including horizontal page turns, blank page tails, catalog result pages, Library documents/columns and typed note pages. Preserve ordinary taps and pen input.
- Move Journal Quick Dice D100 up one rule. Align character-details fields to a shared paper grid, center single-line drawn frames around their input text and give Species one extra ruled line of space.
- Bundle five original vector rectangle assets and five oval assets, with different gaps, overshoots and secondary strokes. Select a stable variation for each frame instance while retaining cached drawing behavior.
- Add real touch-event tests across all six styles, input/frame alignment checks and a ten-asset rendered uniqueness check.

## 2.4.3 / Paper Pro beta 30

- Clear ghosting after a stable layout has been presented, deferring pending refreshes when geometry changes or visible decorations, reader images and rolling feedback are still updating. Preserve refresh-frequency settings and one final clear per transition.
- Show LOADING APP STYLE before applying a theme and keep it visible while fonts, decoration loaders and pagination settle.
- Keep hidden Journal panes on their ruled geometry, retain drawn control components and reuse unchanged Canvas drawings. Avoid redundant page-table assignments and successful layout audits.
- Mask the next page from its first visible ink so overlapping padding cannot show a sliver on the previous page. Align Journal spell-card bodies to their rules.
- Add stable-frame refresh, late-layout, theme-loading, retained-drawing and warmed-navigation regression checks.

## 2.4.2 / Paper Pro beta 29

- Make Journal creation fields transparent over one ruled-paper surface and compact class, skills and training choices onto consecutive lines.
- Center pagination controls independently of paper baselines and include shifted text ink when choosing page starts. Keep Library import guidance together and reduce the result viewport to make room.
- Align refresh-setting radios, interval fields and actions; frame coin and saving-throw dialogs; add drawn Sheet save ovals with another ruled row of space.
- Match selected menu underlines to main navigation and replace sawtooth paper edging with layered sheets, irregular worn contours, folded corners and small edge splits. Settle nested row layouts before measuring a destination page.

## 2.4.1 / Paper Pro beta 28

- Reuse seven catalog result controls while paging and cache owned spell names instead of repeatedly converting the character for every result. Add paging feedback and regression checks across all six styles.
- Use one outer Journal paper surface, transparent nested lists and draft/checklist cards, and one full-height torn page edge. Align result metadata on consecutive rules and separate items with drawn lines.
- Open the ends of drawn frames, increase their internal whitespace, curve the selected navigation underline, and frame only the outer ellipsis menu. Add one combined scribble over unavailable titles and descriptions.
- Align Level Up labels, inputs and actions; move completion checkboxes below instructions; center level navigation; correct Pact indicator and style-choice spacing. Paginate reserved ruled-text rows so baseline shifts cannot split neighboring controls.

## 2.4.0 / Paper Pro beta 27

- Add black hand-drawn rectangle and oval enclosures for key Journal controls and Sheet stats, while retaining underlined equipment word actions and strong selected navigation. Show disabled Journal actions and unavailable spell statuses with deterministic scribbled hatching and readable labels.
- Align primary Journal actions to 48-pixel ruled rows, reduce unnecessary section/card minimum heights, and remove extra spacing in Combat, Spells and secondary content pages.
- Put Inventory separators on the weight/cost line, reducing each entry to three ruled lines. Extend Journal screen-pagination and disabled-control checks.

## 2.3.2 / Paper Pro beta 26

- Reuse checklist rows when the next level has the same step count, and cache class-identity detection until the saved identity changes. Keep guide browsing and checklist updates on dedicated guide/action notifications instead of rebuilding every retained character screen. Coalesce guide-save writes and show LOADING before moving between guide levels.
- Add Search buttons and keyboard submission to the spell/equipment catalog, rules Library, Features and rest spell selection. Typing no longer searches or rebuilds result lists; category and class filters still apply on tap.
- Add guide-response and explicit-search regressions, including the guide NEXT loading state.

## 2.3.1 / Paper Pro beta 25

- Add darker ruled Journal dividers between Combat, spell, feature, training and background cards, and above inline section headings. Reserve space for dividers below card contents.
- Put Sheet skill checks on consecutive Journal rules and remove the extra ruled line before the skill heading.
- Make selected Journal navigation use a longer, heavier underline. Add regressions for all 18 skill baselines, heading height, selected navigation and card separators.

## 2.3.0 / Paper Pro beta 24

- Add monochrome damage-type symbols to Combat damage descriptions and matching corner badges in the roll info pane. Keep multi-die damage components together inside a frame, with separate groups for base and extra damage.
- Show damage-type names and symbols in Roll Details, with overflow access for larger rolls. Preserve damage groups in manual dice instructions, saved roll results and Undo.
- Add regression checks for mixed slashing/cold damage, group boundaries, manual dice, overflow, ordinary d20 rolls and all 13 vector symbols.

## 2.2.0 / Paper Pro beta 23

- Align Journal writing to a shared ruled-paper grid, including page turns. Present Inventory as three-line handwritten entries with bold underlined Main, Off, Edit, quantity and equipment actions.
- Replace Journal content frames with open paper and drawn section rules; keep pencil outlines for required input fields. Add a deterministic frayed right edge and darker drawn separators between inventory entries.
- Add populated multi-page Journal inventory baseline and real equip/edit interaction regressions.

## 2.1.1 / Paper Pro beta 22

- Make Minimal buttons borderless, remove Sheet stat/ability and action-pane frames, and simplify pagination controls. Use whitespace and typography for separation, preserving full tap targets and inverted selected/pressed feedback.
- Keep disabled Minimal controls white with muted labels; retain thin input-field and content-panel boundaries where needed.

## 2.1.0 / Paper Pro beta 21

- Add a Character Sheet style with crisp double form borders, an Armor shield and oval ability-score fields, inspired by the linked official fillable sheet.
- Make Adventurer's Journal resemble writing on paper: quiet ruled backgrounds, notebook margins, bundled Kalam handwriting in regular/bold weights and stable hand-drawn button outlines instead of stitching.
- Use matching ruled Sheet cards while retaining the existing controls and text sizes.
- Recheck page boundaries after theme/font layout settles, including rows that move without changing total content height; preserve one clearing refresh.

## 2.0.2 / Paper Pro beta 20

- Give Medieval a richer fantasy-sheet frame: curved corner cutouts, double contours, faceted sides and corner flourishes on buttons and Sheet cards. Use a shield outline for Armor.
- Preserve the compact layout, text sizes, full tap targets and other theme styles.

## 2.0.1 / Paper Pro beta 19

- Give buttons complete themed outlines: chamfered double frames for Medieval, beveled rune-style corners for Arcane, stitched inset frames for Adventurer's Journal, and fine square outlines for Minimal. Keep Classic unchanged.
- Preserve full rectangular tap targets, selected/pressed feedback and disabled contrast across every outline. Add rendered-state and corner-tap coverage.

## 2.0.0 / Paper Pro beta 18

- Add persistent app styles in Settings/Backup: Classic, Medieval, Minimal, Arcane, and Adventurer's Journal. Keep Classic as the default and preserve control/text sizes; apply typography, panel framing and e-ink-friendly decoration across character screens, dialogs and creation.
- Preserve character saves, refresh preferences and native reMarkable UI when changing style. Use only fonts already available on the device.
- Publish a D&D Beyond PDF-to-JSON prompt, native-format schema/template, optional widget extraction helper and validated Windows uploader. Upload as a new character without replacing the active save; keep the private reference sheet out of public packages.

## 1.7.0 / Paper Pro beta 17

- Autosave unfinished character creation as separate draft cards; resume fields, equipment and spell choices, wizard section, page, and spell-guide step across restarts. Save & Exit keeps the active character unchanged; completion removes the draft without duplicate characters.
- Support confirmed draft deletion with a local recovery copy.
- Block touches and normal page navigation underneath character creation so taps cannot open the current character sheet.

## 1.6.4 / Paper Pro beta 16

- Keep the native scrolling clip at full viewport height and cover unused page space with an opaque rectangle, avoiding short clips retained after Settings/About.
- Add a legacy Warlock regression using actual ellipsis/Back taps without intermediate forced renders, and a short-page cover test.

## 1.6.3 / Paper Pro beta 15

- Repaint the full content background after viewport and pagination geometry settle, including returns from standalone screens. Background repaint colors survive RGB565 conversion without requesting an extra clearing flash.
- Compare rendered content before/after return paths and require a settled repaint in the regression suite.

## 1.6.2 / Paper Pro beta 14

- Use radio buttons for the three screen-refresh modes; retain the existing long-press checkbox control and interval validation.
- Rebuild pagination when the active page or usable viewport height changes, including Back from Settings/About. Test all normal character pages returning from Settings, About and Characters.

## 1.6.1

- Repaint the complete opaque page background on tab changes, including the empty area below Inventory after Combat or Spells. Preserve the selected screen-clearing policy and avoid additional clearing flashes.

## 1.6.0 / Paper Pro beta 12

- Split About and Settings / Backup into separate destinations, available from Characters and the ellipsis menu.
- Save device-wide clearing preferences: every transition, every 2–20 transitions, or never. Optional D20 long press manually clears in interval/never modes.
- Show the logo, app name and LOADING... on the initial startup screen.

## 1.5.5 / Paper Pro beta 11

- Preload and prepare the spell/equipment catalog while idle, then warm saving throws, HP, rest controls and all other dialog shells one at a time. Pause for interaction and keep hidden warmup silent and unfocused.
- Batch catalog filter resets, cache immutable query results/class guides, and retain spell/equipment result rows. Prepared normal catalog opens skip the loading delay; unfinished or new queries keep feedback.
- Keep hidden dice-details data idle between rolls, and repaint preloaded dice glyphs when shown.
- Verify background preparation leaves character data unchanged, opens no dialogs, and requests no refresh.

## 1.5.4 / Paper Pro beta 10

- Show loading feedback before opening the Library spell or equipment catalog, including when the shared picker is already cached. Keep the cached picker while delaying its filter/query work until the loading indicator can paint.
- Tapping an active main-nav page preserves its position and editor focus without refreshing. Selecting the active ellipsis destination closes the menu and clears once.
- Verify Spell → Equipment → Spell openings retain the picker, display loading feedback, and apply the correct catalog type; cover active-nav and current-menu selection behavior.

## 1.5.3 / Paper Pro beta 9

- Repaint the quick-roll D20 canvas when its surface becomes available, visible or resized, so the outline appears on first open after asynchronous startup.
- Avoid extra Sheet clearing flashes by keeping pagination layout rebuilds separate from actual page turns. Cancel pending old-view/menu refreshes when opening a destination.
- Check the icon outline in the first rendered startup frame and verify one clearing refresh when returning to Sheet, using an isolated sample character.

## 1.5.2 / Paper Pro beta 8

- Ordinary dice, ability, skill, initiative and saving throws update the action pane without rebuilding all cached character screens. Combat rolls update turn-dependent controls separately; other character changes retain full updates.
- Keep fresh on-demand randomness, three-action Undo and deferred atomic saves; skip unchanged character-card updates after pure rolls. Ghost clearing listens to every action notification, including identical rerolls.
- Shorten the saving-throw feedback delay to one frame before rolling. Add isolated roll timing and notification/persistence regression checks.

## 1.5.1 / Paper Pro beta 7

- Retain main-page instances and preload the remaining tabs one at a time while idle. Ready tabs switch immediately without a loading veil; unfinished screens retain loading feedback.
- Pause background loading during typing, dialogs and beta handwriting, and reset cached pages on character switches.
- Correct README text encoding and a damaged historical changelog heading.

## 1.5.0 / Paper Pro beta 6

- Added a lightweight startup shell that displays OPENING reDiceable while the main interface loads asynchronously.
- Deferred 23 dialogs, editors, creation/catalog and reference views until first use, retaining their instances for fast reopening. Existing handwriting creation remains deferred.
- Added LOADING feedback to navigation and first-use buttons, with a loading veil, queued opening arguments, cancellation on character switches and recoverable load errors. Main panes are separate files that compile and load on demand; the existing header, navigation and typed-notes keyboard fixes are retained.


## 1.4.5 / Paper Pro beta 5

- Typed notes use a notes-only save path without recalculating character stats or emitting a global character update. Autosave waits for a two-second pause; leaving the editor still saves immediately. Undo and atomic character-file writes are retained, and write failures are reported.
- Plain-text native rendering, a steady cursor and cursor-follow updates only when changing text sections reduce editor work. Added an isolated on-device typing benchmark.


## 1.4.4 / Paper Pro beta 4

- Fixed the typed notes editor collapsing when the keyboard reports local coordinates. Keyboard overlap now uses its height and accounts for a resized app window only once. Added coverage for overlay, zero-origin and resized keyboard layouts, focus retention and restored editor size.


## 1.4.3 / Paper Pro beta 3

- Moved the main-navigation checkbox beside the Typed Notes heading, removing its separate row and giving that space to the editor.


## 1.4.2 / Paper Pro beta 2

- Typed notes no longer use page-turn refreshes for cursor movement or reflow. Input and autosave retain focus; text sections advance instantly without dismissing the keyboard.
- Compact notes controls and title, plus reduced margins, give more space to text while preserving the existing character/dice header and navigation. The editor adjusts above the on-screen keyboard.


## Paper Pro 1.4.1 beta 1

- Added a separate ARM64 ferrari-SDK build, model-specific Windows installers, checksum-pinned aarch64 launcher downloads and Developer Mode/backup instructions. Physical Paper Pro testing is still pending; package validation uses ARM64 emulation and a 1620 Ã— 2160 offscreen UI.
- The Paper Pro beta canvas uses calibrated Qt pen and eraser events instead of the RM2 evdev device/rotation mapping. Shared responsive UI and character format are retained.
- Fixed easy setup OS checks to distinguish the SDK/OS version from the version displayed in tablet Settings. Existing RM2 compiled releases are unchanged.

## Installer updates

- Added a downloadable Windows setup bundle with separate entry points for existing AppLoad installations and missing Xovi + AppLoad components.
- Setup downloads checksum-pinned releases, checks the tested tablet model/firmware, manages a local library-rendering Python environment, and preserves existing launcher installations. Includes download-only mode and installation/recovery instructions. The app remains version 1.4.1.

## 1.4.1

- Ability SAVE controls now use compact bordered buttons matching Undo, with the same saving-throw values and popup.
- Added public demonstration screenshots of the Sheet, Combat and Spells panes, plus a reproducible screenshot capture tool using temporary sample data.

## 1.4.0

- Automatic equipped/attuned AC and all-saving-throw bonuses for protection cloaks/rings, Staff of Power, Bracers of Defense and Ioun Stone of Protection; the Robe's alternative unarmored AC and spell/magic save advantage are also handled.
- Recognized magic accessories now support EQUIP / UNEQUIP. Prior held/worn confirmations migrate once, and attunement remains shared with spell bonuses.
- Item save bonuses are derived separately from base saves/proficiency, preventing repeated additions. An Equipment Effects editor shows the breakdown and preserves reviewable manual AC/ability-save adjustments.
- Tap SAVE on a Sheet ability to roll a saving throw with item bonuses, exhaustion and applicable armor/item advantage rules. HP controls offer death-save rolls with flat item bonuses; outcome markers/HP remain manual.
- Custom magic-item AC/save bonuses and no-armor/no-shield restrictions; highest-only duplicate bonuses, item removal/Undo and existing spell-bonus behavior are retained.

## 1.3.0

- Automatic spell attack and save DC from casting ability, proficiency, eligible item bonuses and other adjustments; independent final overrides and a calculation breakdown.
- Casting ability and overrides in character creation; shared controls in Spells and Level Up. Spell cards use recorded class/feat sources where available, and Produce Flame uses its source-specific spell attack.
- Recognized spell-bonus rules for Wand of the War Mage, Rod of the Pact Keeper, Staff of Power, Staff of the Magi and Robe of the Archmagi; explicit variant, active-use and attunement controls, class restrictions, highest-only duplicate bonuses, and custom item settings.
- Existing unexplained spell bonuses are retained as reviewable Other adjustments. Inventory edits preserve spell-item metadata; changed item weights clear unknown-weight status.
- Item charges, fixed item DCs, ability-score items and non-spell properties remain manual. See SPELLCASTING.md for activation, legacy-bonus review and supported scope.

## 1.2.1

- Proficiency bonus now follows total character level automatically, including direct and guided leveling, creation, import and character switching.
- Added an explicit special-rules override in Proficiencies & Training and the Level Up editor, with a return to automatic mode. Overrides persist per character and support Undo.
- Proficient skills, Expertise, trained saves, equipment attacks and recorded spell attack/DC totals follow proficiency changes while retaining other entered adjustments. Unlinked custom attack totals stay manual.
- Added skill/save training controls and review markers for ambiguous legacy totals; character creation uses automatic proficiency unless an override is explicitly selected.

## 1.2.0

- Guided Short / Long Rest review: confirm eligibility, stage healing, review counters, make class choices, then apply as one undoable action. Cancel leaves the character unchanged.
- Track single-class or custom multiclass Hit Dice pools. Short Rest healing supports automatic or physical dice and the 2024 minimum of 1 HP; Long Rest restores all spent Hit Dice.
- Correct one-use Short Rest recoveries for Rage, Second Wind, Channel Divinity and Wild Shape; Bard level-5 Font recovery; daily Arcane / Natural Recovery and Sorcerous Restoration choices. Dawn/manual counters stay unchanged.
- Rest preparation choices for full-list casters and Wizards, one-spell swaps for Paladins/Rangers and Wizard Memorize Spell, optional Tome replacement and Fiendish Resilience selection. Record other class/subclass choices as reminders.
- Exhaustion level editor beside Sheet Conditions. Apply âˆ’2 per level to D20 Tests and âˆ’5 ft per level to Speed; eligible Long Rest removes one, as does Ranger 10+ Tireless on Short Rest. A recovery-blocked cause must be resolved; level 6 cannot be revived by resting.
- Restore reduced maximum HP / ability scores explicitly; preserve other conditions. Prepared status survives spell editing, and eligible rituals can be cast without consuming a slot.

## 1.1.0 — 2026-12-15

- Guided, class-aware spell setup with cantrip/spell counts, Pact slots, Wizard books/preparation, Magic Initiate, optional Tome rituals and Mystic Arcanum.
- Starting equipment packages and spell/inventory library pickers, with compact list + menus.
- Character deletion with typed confirmation and a local recovery copy.
- Character creation Back/Next controls at the top; character switching and library opening feedback.
- Native notebook rename guidance after character-name edits; no unnecessary character-details pagination.
- Two-line combat action names, a +10 HP shortcut and clearer skill-roll instructions.
- Compiled ARM app ZIP, checksum manifest and Windows/manual installation instructions. Tested on reMarkable 2 software 3.29.2.1 / Qt 6.10.3.
