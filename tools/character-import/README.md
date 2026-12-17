# Import a D&D Beyond character

This workflow works with reDiceable 1.7.0 or later on reMarkable 2 and Paper Pro. It uses an LLM to convert your own exported sheet, validates the JSON locally, then uploads a **new character**. It does not replace the selected character, native notebooks, drafts, or other saves. No LLM API key, subscription integration, or app update is required.

## 1. Export and convert

In D&D Beyond, open your character, select **Manage**, then **Export to PDF**. See the [official export instructions](https://dndbeyond-support.wizards.com/hc/en-us/articles/7747238449556-Export-Sheet).

Upload the PDF, [character-template.json](character-template.json) and [character.schema.json](character.schema.json) to your preferred LLM. Paste [CONVERSION-PROMPT.md](CONVERSION-PROMPT.md). Ask for a downloadable `my-character.json`. The supplied template is fictional, not a real player's character; replace all its values.

Some D&D Beyond exports store values in page widgets even when ordinary text extraction and the canonical field list show only empty labels. The LLM should read all rendered pages, including equipment/feature continuation pages and spells. If it cannot see the populated sheet, optionally extract the widget data locally:

```powershell
python -m pip install pymupdf
python .\Extract-Pdf-Fields.py .\my-sheet.pdf --output .\my-sheet-fields.json
```

Attach that JSON to the LLM alongside the PDF. The helper reads every page's widgets and preserves duplicate field names by page; it never modifies or flattens the PDF. Its output can contain your character/player details, so keep your PDF and converted files local rather than putting them in GitHub issues.

## 2. Validate and review

Extract the import-tools ZIP into one folder. Open PowerShell in that folder:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Upload-Character.ps1 -File .\my-character.json -ValidateOnly
```

Windows PowerShell 5.1 or PowerShell 7 is supported. Validation is offline and makes no tablet changes. If it reports an error, give the exact message back to the LLM with the schema. Review the result against the PDF: scores and training, HP/AC, coins, item quantities and per-unit weight, prepared spells, slots, features, equipment/attunement and all `conversionReview` notes. Schema validity does not verify transcription or game rules.

Important conversion details:

- Current HP and used resources may be blank. Resolve them or retain an explicit review note; do not assume the sheet records the live session state.
- Coin denominations must be whole-number CP/SP/EP/GP/PP. A GP-equivalent total is not the GP coin count.
- Custom items and some feat/species effects need manual review. The PDF may omit equipped/attuned state and rules for a custom item.
- Saving-throw `save` excludes item bonuses; supported equipped/attuned items add those again. Spell attack/DC should use automatic calculations only when explained by source scores, proficiency and items; otherwise flag an absolute override.
- The app may infer an other-AC adjustment to preserve the printed AC. Review **Sheet -> Equipment Effects -> Edit** before changing equipment, especially if the source's equipped state is unknown.
- Converted characters use the app's manual class tracking. Review rest recovery, multiclass pools, free feat/species casts, conditional advantages and feature automation. A printed attack row is a fixed recorded attack, not a complete scaling rules engine.

To inspect the exact native file without connecting to the tablet:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Upload-Character.ps1 -File .\my-character.json -PrepareOnly -OutputFile .\prepared-character.json
```

Use a new output filename. This assigns a fresh ID, resets turn bookkeeping and appends review notes to typed notes. It never overwrites an existing output file.

## 3. Upload as a new character

Install reDiceable, open it at least once, then close it. Connect the tablet by USB and enable its USB web interface. The uploader uses the same SSH access as the app installer; if SSH asks for credentials, enter the tablet's developer-mode password.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Upload-Character.ps1 -File .\my-character.json
```

For a different reachable tablet address:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Upload-Character.ps1 -File .\my-character.json -Tablet 192.168.1.20
```

Windows needs the OpenSSH Client (`ssh` and `scp`). Both tablet models use this same script. It checks the device architecture and installed app, uploads an unseen temporary file, verifies SHA-256 and atomically adds a fresh UUID entry in the character archive. It never writes `character.json` or uses the in-app replace-import operation. Uploading the same source again creates another character; it does not synchronize changes back to D&D Beyond.

Close and reopen reDiceable, then **... -> Characters** and select the imported character. Finish the source comparison before using it in a session. Review notes are also available in **Typed Notes**. The native Notes notebook is created through the app's normal per-character Notes flow.

Do **not** use Settings/Backup -> Import Character for this workflow: that older backup-restore command replaces the active character. The uploader already adds the new character directly.

## Files and limitations

- `CONVERSION-PROMPT.md`: instructions to give an LLM with your PDF.
- `character-template.json`: complete fictional native-format starting point.
- `character.schema.json`: machine-readable schema plus documented semantic checks in the uploader.
- `Upload-Character.ps1`: offline validation/preparation and SSH upload.
- `Extract-Pdf-Fields.py`: optional local extraction for exports with orphan page widgets; Python is not needed for normal validation/upload.

This is a file import, not a D&D Beyond account connection or live synchronization. Portraits and the PDF page layout are not imported. The original source, player notes, and private character example used during development are not distributed with these tools.
