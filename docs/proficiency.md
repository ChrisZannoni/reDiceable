# Automatic proficiency

Proficiency is calculated from the saved total character level: +2 at 1–4, +3 at 5–8, +4 at 9–12, +5 at 13–16, +6 at 17–20. Direct changes, finishing guided advancement, creation, imports and switching all use the same calculation. When editing a class description containing multiple standard classes with levels (for example Fighter 3 / Rogue 2), those levels are totaled. Custom multiclass descriptions still need their total character level entered in Level Up.

Open **… → Proficiencies & Training → Edit** beside the bonus, or the **Proficiency** button in Level Up. Check **Override for special rules**, enter a fixed bonus (0–20), and Save. The override persists through level changes. Uncheck and Save to return to automatic. Creation also offers this explicit override.

Changes adjust proficient skill totals once, Expertise twice, trained saves once, and recorded spell attack / nonzero spell DC totals once. Existing other adjustments are retained. Equipment attacks already calculate proficiency dynamically. Unlinked custom attack totals remain manual; they are not assumed to use proficiency. Ability modifiers and damage do not gain proficiency merely because the character levels up.

Older skill/save records with no training metadata are inferred only when their totals match a simple proficiency contribution or have an explicit training flag. Ambiguous totals are retained and marked REVIEW. Training controls let you establish their future scaling while keeping the entered total. Other training changes apply immediately and support Undo; the bonus override itself applies on Save. Save the override before reviewing training if you want the new bonus to apply during those edits.

The normal D&D progression is based on total character level, not ability scores or the number of skills/weapons trained. See the bundled SRD 5.2.1 Proficiency rules.
