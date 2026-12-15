# Automatic spellcasting and magic items

Open **Spells → Edit** beside SPELLCASTING, or **Level Up → Spellcasting → Edit**. Attack is casting ability modifier + proficiency + eligible item bonuses + other adjustments. Save DC adds 8 and uses its own item/other bonuses. Ability-score changes, total level, proficiency overrides, inventory changes and Undo recalculate the totals.

AUTO uses INT for Wizard; WIS for Cleric, Druid and Ranger; CHA for Bard, Paladin, Sorcerer and Warlock. A noncaster can use a recorded Magic Initiate ability. Otherwise choose an ability for your subclass, species, feat or custom class. NONE disables automatic totals. The primary spell-source class can be selected under Other Settings. Individual spell cards use a recorded class or Magic Initiate ability when available. Unknown/multiclass/feature sources require review; this does not grant spellcasting or class features. Produce Flame's built-in attack uses the spell's source totals.

Spell attack and save DC have separate **final override** switches. Each override replaces that complete total, including item bonuses, and stays fixed until disabled. The other total can remain automatic. Other adjustments are additive for a feature or house rule. Exhaustion is applied to actual D20 Tests, not to the displayed base attack bonus or save DC.

Older unexplained spell bonuses are retained as Other adjustments and marked for review. If an old adjustment already represents a magic item, remove that adjustment before activating the item to avoid double counting. New character creation offers automatic casting ability and explicit overrides. Existing legacy API drafts that enter totals retain their extra adjustments.

## Magic items

Add the item to inventory, then use **Inventory → Edit item → Spell bonuses / attunement**. Recognized items also appear in the Spellcasting editor. Confirm that you completed attunement and are holding/wearing the item as its rules require. Items are inactive by default. Confirming Active does not allocate a hand; check free hands and other equipment. Items stored as armor, shield or weapon also need to be equipped. Quantity zero, removal, deactivation, unmet class requirements or missing required attunement prevent the bonus.

Recognized spell-bonus rules:

| Item | Attack | Save DC |
|---|---:|---:|
| Wand of the War Mage +1/+2/+3 | stated bonus | 0 |
| Rod of the Pact Keeper +1/+2/+3 | stated bonus | stated bonus for Warlock spells |
| Staff of Power | +2 | 0 |
| Staff of the Magi | +2 | 0 |
| Robe of the Archmagi | +2 | +2 |

Generic library entries listing all three variants require choosing the actual variant. Staff/Robe attunement requires Sorcerer, Warlock or Wizard; the Rod requires Warlock; the Wand requires spellcasting. Distinct eligible items add; copies/variants of the same item family use the highest bonus, and quantity never multiplies it. Attunement defaults to three configured items; a feature allowing more can change that limit in Other Settings.

For an unrecognized or house-rule item, enter explicit custom spell attack/DC bonuses, attunement requirements and spell-class restrictions. A weapon's +1/+2/+3 does not grant a spell bonus. Item spells with fixed DCs, ability-score-changing items, charges, AC/saving-throw bonuses and other magical properties remain manual. This feature automates the supported spell bonuses, not every magic-item property.

Rules references: [Spellcasting](https://www.dndbeyond.com/sources/dnd/br-2024/spells), [SRD magic items](https://www.dndbeyond.com/sources/dnd/br-2024/magic-items-a-z), [Rod of the Pact Keeper](https://www.aidedd.org/magic-item/rod-of-the-pact-keeper). The public bundled library remains the SRD 5.2.1; items outside it can be entered manually.
