# Automatic magic-item defenses

Recognized magic accessories now have an EQUIP / UNEQUIP button in Inventory. Use **Edit item → Magic effects / attunement** to confirm attunement and any required physical use. Armor, shields and weapons continue to use their existing equipment/hand controls. Unequipping keeps attunement but removes effects. Quantity zero, deletion, missing attunement, class restrictions and conditional requirements remove the applicable bonus. A private copy of prior app files and character data is kept on the tablet before installation.

Supported defenses:

| Item | AC | Saving throws |
|---|---|---|
| Cloak of Protection | +1 | +1 to all |
| Ring of Protection | +1 | +1 to all |
| Staff of Power | +2 while held | +2 to all while held |
| Bracers of Defense | +2 only without armor or shield | — |
| Ioun Stone of Protection | +1 while in use | — |
| Robe of the Archmagi | Alternative unarmored base 15 + DEX | Advantage vs spells and other magic |
| Staff of the Magi | — | Advantage vs spells |

All listed items require attunement. Staff/Robe class requirements still apply. Distinct item families add; duplicates/variants use the highest applicable bonus, not the quantity of copies. Existing 1.3.0 held/worn confirmations migrate to Equipped once. Later UNEQUIP actions remain off through saves, restarts and character switches.

The Robe's formula replaces the normal unarmored base when better; it is not a flat +15 and does not add to an armor formula. Armor prevents that alternative base, while the Robe's other eligible effects continue. Any equipped shield blocks Bracers, including an untrained shield. Ordinary armor/shield base AC and their existing entered bonuses keep their existing calculation.

## Review and special adjustments

Open **Sheet → Equipment Effects → Edit** for an AC/item/save breakdown. Other AC adjustment is an explicit flat adjustment after the base AC formula; old manually entered AC is preserved there. If it already represents an item or another base-AC formula, review/remove that portion before relying on automatic item effects. If old base saves already included an item bonus, the ability-save adjustment can offset that legacy contribution. That adjustment affects the six ability saves; it does not alter death saves.

Custom item rules support flat AC and all-saving-throw bonuses, optional no-armor/no-shield restrictions on AC, and attunement/class requirements. Do not re-enter an armor/shield bonus already recorded in its equipment fields. Charges, resistances, weapon properties, conditional effects not listed above and other item powers remain manual.

## Rolling saves

Tap SAVE on an ability card. The displayed and rolled bonus includes the stored base save, proficiency/training, ability-save adjustment, eligible flat item bonuses and exhaustion. NORMAL, VS SPELL and VS OTHER MAGIC choose applicable item advantage. Manual advantage/disadvantage and armor penalties combine; advantage plus disadvantage cancels.

Flat all-saving-throw bonuses also apply to death saves. At 0 HP, **HP → Roll Death Saving Throw** rolls with the item bonus and exhaustion. Apply natural 1/20 special rules and update successes/failures under **Combat → Death Saves**, and HP through HP controls. The roll does not automatically decide death/stability or alter HP. Conditional spell/magic advantage is not applied to death saves automatically.

Base saves remain separate from item bonuses. Ability/proficiency changes, repeated recalculation, Undo, rest recovery and character switching do not add the same item bonus twice. Existing manual bonuses cannot be identified with certainty, so review those explicit adjustments when enabling an item that was previously counted manually.

Rules: bundled SRD 5.2.1 and [2024 magic-item rules](https://www.dndbeyond.com/sources/dnd/br-2024/magic-items-a-z).
