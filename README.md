# reDiceable

An on-tablet, 5E-compatible character companion for **reMarkable 2**, with a compact interface designed for an e-ink screen.

**Version:** 3.1.0

**Compiled app:** [reDiceable 3.1.0 ZIP](dist/reDiceable-3.1.0.zip?raw=true) · [Install instructions](INSTALL.md) · [SHA-256](dist/SHA256SUMS)

The compiled package needs no Qt SDK. First installs render the included SRD using Python/PyMuPDF; upgrades can reuse library images. See INSTALL.md for the tested model/firmware and existing Xovi/AppLoad prerequisites.

**Easy Windows setup:** [Download setup ZIP](dist/reDiceable-Setup-Windows.zip?raw=true) · [Step-by-step instructions](installers/README.md). Choose **Install-Existing-AppLoad.ps1** if you already have Xovi + AppLoad, or **Install-With-Xovi-AppLoad.ps1** to install missing launcher components too. Both download and verify the compiled app. Supported setup: reMarkable 2, software 3.29.2.1.
**Creator:** Chris Stagg
**Co-Creator:** Codex (GPT-6.1 sol)

## Notes paper in 3.1.0

Choose Blank, Ruled, Wide ruled or Graph per notes page, and set the default for new pages in Settings/Backup. Backgrounds remain separate from ink; erasing restores the guides and stays erased after reopening a session. See the [Notes guide](docs/notes.md).

## Import from D&D Beyond

Use the [PDF-to-JSON conversion guide and LLM prompt](tools/character-import/README.md), then the validated uploader to add a new character without replacing your active save. [Download the Windows import tools ZIP](dist/reDiceable-DnDBeyond-Import-Windows.zip?raw=true). Works with reDiceable 1.7.0+ on both supported models.

## App styles

Choose Classic, Medieval, Minimal, Arcane, Adventurer's Journal or Character Sheet in **... -> Settings/Backup -> App Style**. [Preview all six styles](docs/themes.md). The choice is saved across restarts and characters.

**Paper Pro beta (2.4.9):** [ARM64 app, setup scripts and instructions](docs/paper-pro.md). Built for Paper Pro (ferrari), software 3.29.1.0 / OS 6.0.112. Verified under ARM64 emulation; physical Paper Pro testing is still needed. Choose the Paper Pro download rather than the RM2 package above. The new 3.1.0 handwriting renderer is currently verified only on RM2 software 3.29.2.1; Paper Pro stays on beta.36.

## Screenshots

Demonstration character, captured from the compiled app on reMarkable 2. Click an image for full size.

| Sheet | Combat | Spells |
|---|---|---|
| <a href="docs/screenshots/sheet.png"><img src="docs/screenshots/sheet.png" alt="Sheet" width="260"></a> | <a href="docs/screenshots/combat.png"><img src="docs/screenshots/combat.png" alt="Combat" width="260"></a> | <a href="docs/screenshots/spells.png"><img src="docs/screenshots/spells.png" alt="Spells" width="260"></a> |

[Capture details and sample data](docs/screenshots/README.md)

## Features

- Fast startup with tabs preloaded quietly in the background and retained for direct switching. Combat, Spells and Inventory warm first, before catalogs and secondary pages.

- Separate characters with guided manual creation for the twelve SRD classes and a Custom option.
- Guided level 1–20 advancement for all twelve classes, including saved checklists, class totals, spell slots, and SRD subclass references.
- Guided Short / Long Rests with staged Hit Dice healing, partial class recoveries, spell preparation, Tome choices, and one-action Undo.
- Exhaustion levels 0–6 on the Sheet, with automatic D20 / Speed penalties and eligible rest recovery.
- Automatic proficiency from total character level, with a per-character special-rules override and skill/save training controls.
- Character sheets, skill and initiative rolls, combat turns, HP, conditions, equipment, currency and carried weight.
- Automatic equipped/attuned magic-item AC and saving-throw effects, with conditional defense rules, save-roll controls and an item breakdown.
- Automatic spell attack / save DC from casting ability and proficiency, independent overrides, and supported magic-item spell bonuses with attunement/activation controls.
- Spells, manual slot/feature counters, features and traits, training, and background details.
- Automatic dice or Roll Your Own Dice instructions, roll feedback, and Undo for the last three actions in a session.
- A searchable offline SRD library with full-page and enlarged column reading.
- Fast handwritten **Notes** with native pen input and hardware eraser, named sessions, page thumbnails, pen thickness, finger page turns and background image saving. Notes is the default main-nav option; choose Typed notes or Native notes in Settings. [Notes guide and backup details](docs/notes.md).
- Separate About and Settings/Backup pages, with refresh controls, character JSON export/import and a repository QR code.

Character creation provides class-specific prompts and original SRD page links. Final choices and values are manual. New characters log leveled spell casts; their slot counters are used separately. Class features and condition markers do not automatically apply all game effects. Higher starting levels require reviewing each intervening class/subclass choice.

## Tablet support

Developed and tested on **reMarkable 2 with software 3.29.2.1**, using an existing **Xovi + AppLoad** installation. This is a community application, not an official reMarkable application. Other tablet models, firmware versions and launcher setups have not been verified.

The repository contains source, a compiled release ZIP, and the SRD reference PDF. It does not contain a firmware image, the proprietary SDK, preinstalled launcher components, personal saves, reference photographs, private backups, or native notebook contents. First launch opens an empty **Characters** screen. No sample character is saved automatically; choose **New Character** to begin.

## Build

Build inside Linux or WSL with a compatible reMarkable 2 cross-compilation SDK providing Qt Quick/QML, Qt Test, and the SDK's `moc`/`rcc`. Python tooling is needed only to regenerate reference images or the QR code.

The following shows the SDK location used during development; adjust it for your installation:

```sh
source /opt/diceleaf-rm2-sdk/environment-setup-cortexa7hf-neon-remarkable-linux-gnueabi
cmake -S app -B build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_TOOLCHAIN_FILE=/opt/diceleaf-rm2-sdk/sysroots/x86_64-codexsdk-linux/usr/share/cmake/OEToolchainConfig.cmake
cmake --build build --parallel 2
/opt/diceleaf-rm2-sdk/sysroots/x86_64-codexsdk-linux/usr/libexec/rcc \
  --binary app/frontend.qrc -o app/resources.rcc
```

The native module is `build/native/libdiceleafnative.so`. Keep the QML resource package and native module from the same source revision together.

### Offline library images

The original SRD PDF and heading index are in `app/rules/`. Generated page images are excluded from Git.

```sh
python -m pip install -r requirements-tools.txt
python app/render-rule-pages.py
python app/render-column-pages.py
```

Install the generated `app/rules-pages/` directory at `/home/root/apps/diceleaf/rules-pages/` and `app/rules-pages-columns/` at `/home/root/apps/diceleaf/rules-pages-columns/` on the tablet. The app's existing `PageCrops.js` contains the measured crop/column metadata. `app/measure-page-crops.py` can regenerate it after original pages have been rendered.

## Install into an existing AppLoad setup

These paths retain the original `diceleaf` internal name for compatibility with saved data and existing launcher integration. The displayed app name is **reDiceable**.

1. Back up your existing character files before replacing an installed version.
2. Create `/home/root/xovi/exthome/appload/diceleaf/native/` if needed.
3. Install `app/resources.rcc`, `app/manifest.json`, and `app/icon.png` in `/home/root/xovi/exthome/appload/diceleaf/`.
4. Install `build/native/libdiceleafnative.so` and `app/qmldir` in that folder's `native/` subdirectory.
5. Install the library images described above, then reload Xovi/AppLoad using your existing launcher procedure.
6. Open **AppLoad → reDiceable**.

For an app that is already open, upload replacement resources/native modules to temporary names and rename them into place before reloading. This avoids writing over a mapped native module.

## Characters and notes

Open **… → Characters** to switch characters or start the creation flow. Characters has a standalone Return to reMarkable header and separate About and Settings/Backup buttons. Both pages are also available in the ellipsis menu. Choose the main notes view in Settings/Backup.

The compatibility data directory is `/home/root/.local/share/Diceleaf/Diceleaf/`. `character.json` is the active character and `characters/<UUID>.json` holds each saved character. Switching saves pending changes and clears the session Undo history. Character names may be duplicated; IDs identify their saves.

**Notes** opens the new handwritten sessions view; see the [Notes guide](docs/notes.md). **Native notes** opens the native reMarkable writing interface. The first-use prompt shows the active character's notebook name. Matching ignores case and surrounding spaces. Once a matching notebook is opened, its document ID is remembered on this tablet. Each character has its own notebook; duplicate character names receive a short character-ID suffix. An earlier shared **reDiceable** or **Diceleaf Notes** notebook can be opened from the setup prompt and renamed for the character it belongs to. Native notebooks are not part of the app's JSON export. Close it and reopen reDiceable from AppLoad to return to the app.

Settings/Backup exports the active character to `/home/root/diceleaf-export.json`. To import, place a complete character file at `/home/root/diceleaf-import.json`, then use Import Character. Import replaces the active character while retaining its ID. To back up all app characters, separately copy the compatibility data directory. Native notebooks should be backed up using your normal reMarkable workflow.

## Validation

The build provides:

- `diceleaf-navigation-tests`: all thirteen UI pages and whole-block pagination.
- `diceleaf-typed-notes-tests`: legacy text migration, Sheet Edit, autosave, titled pages, long-note pagination, navigation preferences, character isolation, case-insensitive notebook matching and notebook ID ownership.
- `diceleaf-character-tests`: empty first-run startup, notebook setup/detection, creation validation and class guidance, character switching, independent data and Undo, restart persistence, standalone Characters header, About navigation, and separate notes destinations.
- `diceleaf-input-tests`: legacy pen input and paginated navigation checks.
- `rediceable-lazy-loading-tests`: startup shell, first-use loading labels, all dialogs/panes, cancellation, cached reopen and error recovery.
- `rediceable-startup-benchmark`: isolated first-frame timing; see [startup measurements](docs/startup-performance.md).
- `rediceable-catalog-benchmark`: isolated catalog opening and silent background-preload checks; see [catalog performance](docs/catalog-performance.md).
- `rediceable-roll-tests`: targeted dice updates, modifiers, Undo and persistence.
- `rediceable-roll-benchmark`: isolated warmed-tab roll and first-frame timing; see [roll performance](docs/roll-performance.md).
- `rediceable-ink-latency-tests` and `rediceable-ink-autosave-tests`: repeated-line input, eraser edits, quiet autosave, stale-snapshot rejection, switch/delete/close safety and persistence with sample notes.
- `rediceable-typed-notes-benchmark`: isolated input/render/save timings with sample notes; see [measured typing performance](docs/typing-performance.md).
- `rediceable-native-notes-store-tests`, `rediceable-native-notes-ui-tests` and `rediceable-framebuffer-reader-tests`: image persistence, named sessions, cancellation, pixel masks, bounded capture and full-app return navigation with native ownership/garbage-collection checks.
- `diceleaf-appload-probe`: a load check against the installed app and current active character.

The UI test programs expect the app resource/native plugin to be installed at the paths above. The first two use temporary character directories; the probe reads the active character. Run with `QT_QUICK_BACKEND=software ... -platform offscreen` for headless checks. Physical e-ink refresh and pen feel still require tablet testing.

## Reference material and licensing

See [NOTICE.md](NOTICE.md) for SRD attribution and licensing. No general open-source license has been selected for the application code in this initial upload. Publishing the repository does not change the separate license of the included SRD material.

The ellipsis menu is grouped with dividers: Characters; character features/training/background/level/library; Roll Your Own Dice/Notes/Typed Notes/Native Notes/About/Settings/Undo; Return to reMarkable.

## Class leveling guides

Open **… → Level Up**. The app detects the character's class and shows its level-by-level reference. Use **Class** to preview another class, **My Next** to return to the next character level, and **Class Rules** to read the original SRD. Choose the named SRD subclass for detailed subclass milestones, or **My Subclass / Manual** for subclasses outside the bundled reference. Each class has one SRD subclass reference; the guide does not claim to cover every published subclass.

The checklist covers HP/Hit Dice, proficiency, features and selections, class-specific scaling, cantrips/prepared spells, spell slots, subclass additions and review. Mark steps after applying the changes manually. **Set My Level** unlocks only for the character's next level, in its matching class guide, with every required step complete. It changes the level number only; it does not automatically apply class benefits. Class/subclass/level checklists are isolated and saved per character. Multiclass combinations require their own rules and manual handling.

**Edit Slot / Feature Counters** accepts one line per counter: `Name | maximum | short or long | used`. The final field is the number already spent; omitted values preserve an existing counter's used count. This also permits manual partial recovery. Limits, duplicate names and recovery types are checked before saving. Some class Short Rests recover only one use, so do not configure those counters to reset fully on every Short Rest. Prepared-spell and feature-known totals are not use counters.

Active data lives in `app/data/leveling/{class}.json`, with one file for each class. `app/data/warlock_leveling.json` remains for the older progression API; the new shared guide uses the twelve-class files. Regenerate and validate the new data with:

```sh
python app/tools/build-leveling-data.py
python app/tools/test-leveling-data.py
```

`diceleaf-leveling-tests` checks all twelve classes and 240 selectable reference levels, incomplete/complete advancement, cross-class and subclass progress isolation, manual-only changes, counter validation, persistence and UI pagination using temporary characters.

Level Up uses the same top content inset as Spells on every paginated screen.

## Typed notes and navigation

Typed Notes and handwritten Notes are separate views. Typed Notes supports titled pages, Previous/Next Page, Add Page and autosave after a short pause. Existing single-text notes are migrated into the first typed page; the first page also remains mirrored in the legacy `notes` field for compatibility. Pages belong to their character and save before page changes, navigation and app exit.

In **Settings/Backup**, the horizontal notes radio buttons below the screen refresh options select Notes, Typed notes or Native notes for the main nav. The other choices remain in the ellipsis menu. Notes is the new default; explicit preferences are preserved. This is a device-wide preference saved in `preferences.json`, alongside local native-notebook ID bindings; that settings file is not part of character JSON exports.

The small **Edit** button at the top-right of the Sheet/name header edits character name, class/level and species. Character details are edited on the Sheet rather than a notes page. Metadata changes do not automatically apply class mechanics or equipment changes.

## Starting equipment and spell library

Character creation offers the SRD 5.2.1 equipment packages for all twelve classes and the four SRD backgrounds (Acolyte, Criminal, Sage and Soldier). Select a class package and a background package separately, or choose their gold alternatives. Required instruments, tools, gaming sets and holy symbols are explicit choices. Package gold is added once to Extra GP, and changing a choice replaces that package rather than stacking it. Other backgrounds and campaign-specific equipment remain manual. Higher-level starting treasure is not granted automatically.

**Add from Library** is available during creation and on Spells, Inventory and Library. The catalog contains 339 spells, 181 standard equipment entries and 258 magic-item references from the bundled SRD. Search, filter spells by class and maximum level, and use `?` for the original rules page. Spell records include their level, casting time, range, components, duration and concentration. Duplicate spell names are rejected; repeated catalog equipment additions increase that stack's quantity. Additions are undoable and do not spend coins. Equipment starts unequipped. Pack weights include their contents, so do not add those contents again unless you remove the pack entry. Magic-item weights, attunement and effects require manual review; their initial zero weight is explicitly flagged in their description.

**Spell Guide** shows base-class cantrip/prepared totals and slot counts for the selected level. It explains Wizard spellbooks, Warlock Pact slots and manual preparation. During creation, **Add Suggested Slot Counters** adds the suggested counters while preserving existing counter names. Class lists can be broadened for feat, species and subclass spells. The guide does not automatically enforce eligibility, prepared selections, subclass grants, multiclass slots or free-cast resources. Leveled catalog spells use manual slot tracking; cast the spell and spend the matching counter separately.

Rebuild the catalog with `python app/tools/build-catalog.py` and validate it with `python app/tools/test-catalog-data.py`. The tablet executable `diceleaf-catalog-tests` checks every class/background package, mandatory choices and gold, filters, spell metadata, duplicate prevention, quantities and Undo, and creation picker/slot-counter behavior using temporary data.

## Deleting a character

Each card on Characters has a small Delete button. The dialog names the selected character and enables Delete Character only after typing lowercase `delete`; Cancel clears the confirmation. Deleting the active character returns to Characters without automatically opening another character. Pending saves and Undo cannot bring it back. Native notebooks are kept. A private recovery copy is moved to `deleted-characters/<character-id>.json` beside the app's data directory; these copies are excluded from the character list.

`diceleaf-deletion-tests` uses temporary saves to verify the card's hit target, confirmation and Cancel, inactive/active/last deletion, preservation of other characters, recovery copies, pending-save behavior and restart persistence.

The Spells and Equipment & Items list headings have a top-right **+** button. Its popup offers **Add from Library** or **New Spell / New Item**. Spell Guide is available beside the spell-list heading and inside the New/Edit Spell screen; opening and closing the guide preserves the editor draft.

## Guided spell setup during creation

The Spells & Counters section now has its own numbered walkthrough. Next Spell Step and Back move through class-specific choices while preserving the draft. Cantrips and leveled spells have separate class/level-filtered pickers and selected/required counts. Spell slots are a separate step from spell choices. Warlocks get Pact Magic pools and level-appropriate Mystic Arcanum choices; Wizards get spellbook minimums and an initial prepared checklist. Sage/Acolyte backgrounds add Magic Initiate cantrip, level-1 spell, ability and free-use steps. Warlocks can enable the optional Pact of the Tome guide if that invocation was chosen; its ritual picker filters for level-1 rituals not already selected elsewhere. Bard 10+ class choices include the Magical Secrets lists.

Other feat/species/subclass/invocation grants use the Extra Grants step. A spell can be linked to multiple grants without creating duplicate spell records. Review lists incomplete counts/counters but allows manual or campaign-specific completion. Manual Spells & Counters remains available. Changing class keeps selected spells as extras; changing background moves its previous feat selections to extras.

Class slot/Pact counters and Magic Initiate uses remain manually tracked. Mystic Arcanum records use the existing resource-cast mode and spend their named Long Rest counter automatically. Initial Wizard preparation and Magic Initiate ability are saved in `spellSetup` and shown as reminders in the normal Spell Guide; current preparation, feat attack/save modifiers and spell effects remain manual. Full rules remain linked from the relevant step and each spell.

`diceleaf-spell-setup-tests` checks guided navigation, class/level/ritual filters, separate grant counts, Pact and Magic Initiate counters, spellbook preparation, duplicate linking, all Arcanum levels, draft isolation and step pagination across classes and starting levels.

## Version 3.1.0 interface and distribution

Adventurer's Journal uses black hand-drawn ovals and rectangles for key controls and stats, readable scribbles for unavailable actions, and compact ruled rows. The outlines center on the visible text and can sit between paper rules. Inventory separators share the weight/cost line.

Search fields apply their text when you tap **SEARCH** or submit from the keyboard. Typing no longer filters the lists. Clear the field and tap SEARCH to show the full list again. Guided level browsing shows LOADING while updating the checklist and automatically saves progress.

Damage rolls now carry damage-type symbols. A single die gets a corner badge; several dice belonging to the same component share a frame and badge (for example, a slashing d8 plus two cold d4s). Tap the roll pane for the complete dice and named damage types. Damage descriptions keep their type names alongside the symbols. See the [damage-symbol guide](docs/damage-types.md).

Character creation keeps Back/Next at the top, above the keyboard. Character cards show Switching before the saved character opens. Library navigation/pages show Opening while loading. Saving a changed character name displays the expected native notebook name; existing document-ID bindings continue to work. Character identity editing has no unnecessary Prev/Next controls. Combat names wrap to two lines, the HP dialog includes +10 HP, and the skill heading says Tap to Roll.

The compiled release and installation guide are linked at the top of this document. Rebuild the allowlisted archive after compiling resources/native code with `python packaging/build-release.py`. It includes no saves, notebooks, SDK, OS or launcher binaries. The Windows installer validates file hashes, keeps private tablet-side rollback backups, and stages replacements before reloading. `diceleaf-release-tests` verifies the new UI behavior and version; release ZIP hashes and both library renderers are checked separately. See [CHANGELOG.md](CHANGELOG.md).

Screen clearing can be configured in **Settings/Backup**: every page transition, every 2–20 transitions, or Never. Page, dialog and menu changes count; tapping the active destination does not. These preferences apply to all characters on the tablet. Interval and Never modes also offer a checkbox to enable a long press on the top D20 button for a manual clearing refresh. A manual refresh resets the interval counter. Normal screen drawing continues in every mode.

`rediceable-settings-ui-tests` covers refresh radio selections, interval validation and manual clearing, plus returning from Settings, About and Characters to every normal character page. It checks whole-block pagination against a fresh layout and exercises usable-height changes.

`rediceable-warlock-viewport-tests` exercises legacy Warlock spell pagination through actual ellipsis-menu and Back taps without taking intermediate screenshots that could force a redraw. It asserts that the native viewport stays full height through Settings/About transitions.

Character creation autosaves separate drafts. **Save & Exit** returns to Characters, where **Resume Creation** reopens the same section, page, and spell-guide step. Drafts retain entered fields and equipment/spell choices across app restarts, and do not change the active character. Completing creation removes its draft; deleting a draft requires typing `delete` and keeps a local recovery copy. Character JSON export covers completed characters; full app-data backups also include creation drafts.
