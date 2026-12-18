import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

Column {
    property var app:shell
    property var game:app.game
    property var c:app.c
    property real scaleUnit:app.scaleUnit
    property real pad:app.pad

            id: bag
            objectName: "inventoryScreen"
            property bool editOpen: false
            width: parent.width
            spacing: Style.Theme.name==="journal"?0:17 * scaleUnit
            property int editIndex: -1
            property string editSlot: "gear"
            function editItem(i) {
                editIndex=i
                var it=i>=0?c.inventory[i]:{name:"",qty:1,weight:0,category:"Gear",description:"",equipSlot:"gear"}
                editSlot=it.equipSlot||"gear"
                itemName.value=it.name;itemQty.value=""+it.qty;itemWeight.value=""+it.weight;itemCost.value=it.cost||game.itemCost(it.name)
                itemCategory.value=it.category;itemDetails.value=it.description||""
                armorBase.value=""+(it.armorBase===undefined?11:it.armorBase)
                armorCap.value=""+(it.armorDexCap===undefined?-1:it.armorDexCap)
                armorKind.value=it.armorCategory||"light";armorMagic.value=""+(it.acBonus||0)
                armorStrength.value=""+(it.armorStrengthMin||0)
                stealthPenalty=!!it.armorStealthDisadvantage
                shieldMagic.value=""+(it.acBonus||0)
                attackAbility.value=it.attackAbility||"STR";toHitBonus.value=""+(it.attackBonus||0)
                mainDice.value=it.damageDice||"1d6";flatBonus.value=""+(it.damageBonus||0)
                mainType.value=it.damageType||"Slashing";extraDice.value=it.extraDamage||"";extraType.value=it.extraType||""
                proficiencyEnabled=it.proficient!==false;abilityDamageEnabled=it.damageAbility!==false
                heavyWeapon=!!it.heavyWeapon;rangedWeapon=!!it.rangedWeapon;twoHandedWeapon=!!it.twoHandedWeapon
                lightWeapon=!!it.lightWeapon;nickWeapon=!!it.nickWeapon
                            app.overlays.editorOverlay.open(bag, i<0?"New Item":"Edit Item")
            }
            property bool proficiencyEnabled: true
            property bool abilityDamageEnabled: true
            property bool stealthPenalty: false
            property bool heavyWeapon: false
            property bool rangedWeapon: false
            property bool twoHandedWeapon: false
            property bool lightWeapon: false
            property bool nickWeapon: false
            function applyStandardRules() {
                var r=game.standardItemRules(itemName.value, editSlot);
                if(!r || Object.keys(r).length===0)return;
                if(editSlot==="armor") {
                    armorBase.value=""+r.armorBase; armorCap.value=""+r.armorDexCap;
                    armorKind.value=r.armorCategory; armorStrength.value=""+r.armorStrengthMin;
                    stealthPenalty=!!r.armorStealthDisadvantage;
                } else if(editSlot==="weapon") {
                    heavyWeapon=!!r.heavyWeapon;
                    rangedWeapon=!!r.rangedWeapon;
                    twoHandedWeapon=!!r.twoHandedWeapon;
                    lightWeapon=!!r.lightWeapon;nickWeapon=!!r.nickWeapon;
                    if(r.attackAbility!==undefined)attackAbility.value=r.attackAbility;
                    if(r.damageDice!==undefined)mainDice.value=r.damageDice;
                    if(r.damageType!==undefined)mainType.value=r.damageType;
                }
            }
            function saveItem() {
                var item={name:itemName.value,qty:Number(itemQty.value),weight:Number(itemWeight.value),
                          category:itemCategory.value,description:itemDetails.value,equipSlot:editSlot,cost:itemCost.value}
                if(editSlot==="armor"){
                    item.armorBase=Number(armorBase.value);item.armorDexCap=Number(armorCap.value);
                    item.armorCategory=armorKind.value;item.acBonus=Number(armorMagic.value)
                    item.armorStealthDisadvantage=stealthPenalty;item.armorStrengthMin=Number(armorStrength.value)
                }else if(editSlot==="shield")item.acBonus=Number(shieldMagic.value)
                else if(editSlot==="weapon"){
                    item.attackAbility=attackAbility.value;item.proficient=proficiencyEnabled;
                    item.attackBonus=Number(toHitBonus.value);item.damageDice=mainDice.value;
                    item.damageAbility=abilityDamageEnabled;item.damageBonus=Number(flatBonus.value);
                    item.damageType=mainType.value;item.extraDamage=extraDice.value;item.extraType=extraType.value
                    item.heavyWeapon=heavyWeapon;item.rangedWeapon=rangedWeapon;item.twoHandedWeapon=twoHandedWeapon
                    item.lightWeapon=lightWeapon;item.nickWeapon=nickWeapon
                }
                if(game.upsertEquipment(editIndex,JSON.stringify(item)))app.overlays.editorOverlay.close()
            }
            JournalInventory {visible:Style.Theme.name==="journal";app:bag.app;onEditRequested:(index)=>bag.editItem(index);onAddRequested:bag.app.overlays.addEntryPopup.open("item",bag)}
            Column {visible:Style.Theme.name!=="journal";width:parent.width;spacing:17*scaleUnit
            Row {
                width:parent.width;spacing:20*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"INVENTORY  /  "+(c.inventory||[]).length+" entries";width:parent.width-420*scaleUnit;height:64*scaleUnit;font.pixelSize:36*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {
                    objectName:"coinBalance";property string denomination:"GP"
                    label:"    "+app.coinTotal()+" TOTAL";width:400*scaleUnit;height:64*scaleUnit;fontSize:30*scaleUnit
                    onActivated:app.overlays.coinPopup.open("GP")
                    Rectangle {x:14*scaleUnit;anchors.verticalCenter:parent.verticalCenter;width:40*scaleUnit;height:40*scaleUnit;radius:width/2;color:Style.Theme.paperFor("#F7F7F2");border.color:"#171717";border.width:Style.Theme.lineWidth(2)*scaleUnit
                        Rectangle {anchors.centerIn:parent;width:28*scaleUnit;height:28*scaleUnit;radius:width/2;color:"transparent";border.color:"#171717";border.width:Style.Theme.lineWidth(1)*scaleUnit}
                    }
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:"ACTIVE EQUIPMENT EFFECTS";font.pixelSize:28*scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:23*scaleUnit;
                  text:"Stealth: "+(c.stealthDisadvantage?"DISADVANTAGE":"normal")+
                       "  |  Speed: "+(c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed)+" ft"+
                       "  |  Spells: "+(c.spellcastingBlocked?"BLOCKED":"allowed")}
            Repeater {model:c.equipmentWarnings||[]
                Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:22*scaleUnit;color:"#333";text:"! "+modelData}
            }
            Rectangle {
                width:parent.width; height:180*scaleUnit; color:"white";border.color:"#111";border.width:Style.Theme.lineWidth(3)*scaleUnit
                Column {anchors.fill:parent;anchors.margins:15*scaleUnit;spacing:8*scaleUnit
                    Row {width:parent.width;spacing:12*scaleUnit
                        Style.RuledText {font.family:Style.Theme.headingFont;text:"ARMOR CLASS   "+c.armorClass;width:parent.width-172*scaleUnit;height:64*scaleUnit;font.pixelSize:34*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                        UiButton {objectName:"armorTrainingEdit";label:"EDIT";width:160*scaleUnit;height:64*scaleUnit;fontSize:26*scaleUnit;onActivated:app.overlays.armorTrainingPopup.open()}
                    }
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Armor: "+app.equippedName("armor")+"   /   Shield: "+app.equippedName("shield");font.pixelSize:25*scaleUnit;elide:Text.ElideRight;width:parent.width}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Main: "+app.equippedName("weapon","main")+"   /   Off: "+app.equippedName("weapon","off");font.pixelSize:25*scaleUnit;elide:Text.ElideRight;width:parent.width}
                }
            }
            Row {width:parent.width;spacing:12*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"EQUIPMENT & ITEMS";width:400*scaleUnit;height:68*scaleUnit;verticalAlignment:Text.AlignVCenter;font.pixelSize:31*scaleUnit;font.bold:true}
                UiButton {objectName:"carryingButton";label:Number(game.carrying.weight).toFixed(2).replace(/\.00$/,"").replace(/(\.\d)0$/,"$1")+" / "+game.carrying.limit+" lb · "+(game.carrying.encumbered?"Encumbered":"Unencumbered")+" · EDIT";width:parent.width-496*scaleUnit;height:68*scaleUnit;fontSize:24*scaleUnit;dark:game.carrying.encumbered;onActivated:app.overlays.carryPopup.open()}
                UiButton {objectName:"addInventoryButton";label:"+";width:72*scaleUnit;height:68*scaleUnit;fontSize:40*scaleUnit;onActivated:app.overlays.addEntryPopup.open("item",bag)}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Use MAIN and OFF to equip two separate weapons. A stack of two daggers can fill both. Off-hand equipment replaces a shield and updates AC.";font.pixelSize:22*scaleUnit;width:parent.width;wrapMode:Text.WordWrap;color:"#444"}
            Grid {
                objectName:"inventoryList"
                width:parent.width;columns:1;rowSpacing:8*scaleUnit
                Repeater {model:c.inventory||[]
                    Rectangle {
                        objectName:"inventoryRow"
                        width:parent.width;height:116*scaleUnit
                        color:modelData.equipped?Style.Theme.tileFor("#d9d9d5"):index%2?Style.Theme.tileFor("#eeeeeb"):"white";border.width:Style.Theme.lineWidth(modelData.equipped?3:1);border.color:modelData.equipped?"#111":"#666"
                        Row {
                            anchors.fill:parent;anchors.margins:10*scaleUnit;spacing:12*scaleUnit
                            Column {
                                width:parent.width-itemActions.width-12*scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:4*scaleUnit
                                Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;font.pixelSize:25*scaleUnit;font.bold:true;elide:Text.ElideRight;width:parent.width}
                                Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.category+(modelData.equipped?" · "+(modelData.equipSlot==="weapon"?(modelData.equippedHands||[]).join(" + ").toUpperCase():"EQUIPPED"):"")+(app.itemNeedsAttunement(modelData)?((modelData.spellBonus||{}).attuned?" · ATTUNED":" · NOT ATTUNED"):"");font.pixelSize:23*scaleUnit;elide:Text.ElideRight;width:parent.width}
                                Style.RuledText {font.family:Style.Theme.bodyFont;objectName:"inventoryMetrics";text:(modelData.weight||0)+" lb · "+(modelData.cost||game.itemCost(modelData.name)||"cost unset")+" each";font.pixelSize:22*scaleUnit;elide:Text.ElideRight;width:parent.width}
                            }
                            Row {
                                id:itemActions;spacing:8*scaleUnit;anchors.verticalCenter:parent.verticalCenter
                                UiButton {label:"−";width:72*scaleUnit;height:64*scaleUnit;fontSize:25*scaleUnit;onActivated:game.changeInventoryQty(index,-1)}
                                Style.RuledText {font.family:Style.Theme.bodyFont;text:"×"+modelData.qty;width:80*scaleUnit;height:64*scaleUnit;font.pixelSize:28*scaleUnit;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
                                UiButton {label:"+";width:72*scaleUnit;height:64*scaleUnit;fontSize:25*scaleUnit;onActivated:game.changeInventoryQty(index,1)}
                                UiButton {label:app.hasHand(modelData,"main")?"✓ MAIN":"MAIN";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;width:136*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;selected:app.hasHand(modelData,"main");onActivated:game.toggleEquipHand(index,"main")}
                                UiButton {label:app.hasHand(modelData,"off")?"✓ OFF":"OFF";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;width:124*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;selected:app.hasHand(modelData,"off");onActivated:game.toggleEquipHand(index,"off")}
                                UiButton {label:modelData.equipped?"UNEQUIP":modelData.equipSlot==="armor"&&modelData.armorCategory==="medium"&&!(c.armorTraining&&c.armorTraining.medium)?"UNTRAINED":"EQUIP";visible:modelData.equipSlot==="armor"||modelData.equipSlot==="shield"||(modelData.equipSlot==="gear"&&modelData.magicEquippable===true);enabled:modelData.qty>0&&(modelData.equipped||modelData.equipSlot!=="armor"||modelData.armorCategory!=="medium"||!!(c.armorTraining&&c.armorTraining.medium));width:170*scaleUnit;height:64*scaleUnit;fontSize:23*scaleUnit;dark:modelData.equipped;onActivated:game.toggleEquip(index)}
                                UiButton {label:"EDIT";width:100*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.editItem(index)}
                                UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"item")>0;label:"?";width:56*scaleUnit;height:64*scaleUnit;fontSize:30*scaleUnit;onActivated:app.openRule(modelData.name,"item")}
                            }
                        }
                    }
                }
            }
            }
            Column {
                parent: app.overlays.editorOverlay.host
                width: app.overlays.editorOverlay.host.width
                visible: bag.editOpen
                spacing: 16*scaleUnit

            UiButton {objectName:"itemSpellSettingsButton";visible:bag.editIndex>=0;label:"MAGIC EFFECTS / ATTUNEMENT";width:parent.width;height:74*scaleUnit;fontSize:27*scaleUnit;onActivated:app.overlays.spellItemPopup.open(bag.editIndex)}
            EditLine {id:itemName;objectName:"itemNameField";width:parent.width;caption:"Name";textScale:scaleUnit}
            UiButton {visible:bag.editSlot==="armor"||bag.editSlot==="weapon";
                      label:"LOAD STANDARD SRD ITEM RULES";width:600*scaleUnit;height:78*scaleUnit;
                      onActivated:bag.applyStandardRules()}
            Row {spacing:12*scaleUnit
                EditLine {id:itemQty;width:310*scaleUnit;caption:"Quantity";textScale:scaleUnit}
                EditLine {id:itemWeight;width:310*scaleUnit;caption:"Weight (lb each)";textScale:scaleUnit}
                EditLine {id:itemCost;objectName:"itemCostField";width:400*scaleUnit;caption:"Cost each (e.g. 2 GP)";textScale:scaleUnit}
            }
            EditLine {id:itemCategory;width:parent.width;caption:"Category";textScale:scaleUnit}
            EditLine {id:itemDetails;width:parent.width;caption:"Description / notes";textScale:scaleUnit}
            Style.RuledText {font.family:Style.Theme.headingFont;text:"EQUIP AS";font.pixelSize:27*scaleUnit;font.bold:true}
            Row {spacing:9*scaleUnit
                Repeater {model:["gear","armor","shield","weapon"]
                    UiButton {label:modelData.toUpperCase();width:210*scaleUnit;height:78*scaleUnit;selected:bag.editSlot===modelData;fontSize:23*scaleUnit;onActivated:bag.editSlot=modelData}
                }
            }
            Column {visible:bag.editSlot==="armor";width:parent.width;spacing:12*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"ARMOR AC FORMULA";font.pixelSize:29*scaleUnit;font.bold:true}
                Row {spacing:12*scaleUnit
                    EditLine {id:armorBase;width:320*scaleUnit;caption:"Base AC (Leather: 11)";textScale:scaleUnit}
                    EditLine {id:armorCap;width:360*scaleUnit;caption:"Dex cap (-1 unlimited)";textScale:scaleUnit}
                }
                Row {spacing:12*scaleUnit
                    EditLine {id:armorKind;width:320*scaleUnit;caption:"Armor type (light / medium / heavy)";textScale:scaleUnit}
                    EditLine {id:armorMagic;width:290*scaleUnit;caption:"Magic AC bonus (+1 etc.)";textScale:scaleUnit}
                    EditLine {id:armorStrength;width:275*scaleUnit;caption:"Minimum STR (0 none)";textScale:scaleUnit}
                }
            }
                UiButton { visible:bag.editSlot==="armor"; label:bag.stealthPenalty?"✓ STEALTH DISADVANTAGE":"STEALTH NORMAL";
                           selected:bag.stealthPenalty;width:510*scaleUnit;height:79*scaleUnit;
                           onActivated:bag.stealthPenalty=!bag.stealthPenalty }
            Column {visible:bag.editSlot==="shield";width:parent.width;spacing:10*scaleUnit
                Style.RuledText {font.family:Style.Theme.bodyFont;text:"A trained shield gives +2 AC; add a magic bonus only if applicable.";font.pixelSize:25*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
                EditLine {id:shieldMagic;width:380*scaleUnit;caption:"Extra magic AC bonus";textScale:scaleUnit}
            }
            Column {visible:bag.editSlot==="weapon";width:parent.width;spacing:14*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"WEAPON ATTACK & DAMAGE";font.pixelSize:30*scaleUnit;font.bold:true}
                Row {spacing:12*scaleUnit
                    EditLine {id:attackAbility;width:300*scaleUnit;caption:"Ability (STR/DEX/CHA...)";textScale:scaleUnit}
                    EditLine {id:toHitBonus;width:320*scaleUnit;caption:"Extra to-hit bonus";textScale:scaleUnit}
                }
                Row {spacing:12*scaleUnit
                    EditLine {id:mainDice;width:320*scaleUnit;caption:"Main damage dice (1d8)";textScale:scaleUnit}
                    EditLine {id:flatBonus;width:300*scaleUnit;caption:"Flat damage bonus";textScale:scaleUnit}
                }
                EditLine {id:mainType;width:parent.width;caption:"Main damage type";textScale:scaleUnit}
                Row {spacing:12*scaleUnit
                    EditLine {id:extraDice;width:310*scaleUnit;caption:"Extra dice (2d4)";textScale:scaleUnit}
                    EditLine {id:extraType;width:320*scaleUnit;caption:"Extra type (Cold)";textScale:scaleUnit}
                }
                Row {spacing:15*scaleUnit
                    UiButton {label:bag.proficiencyEnabled?"✓ PROFICIENT":"NOT PROFICIENT";selected:bag.proficiencyEnabled;width:345*scaleUnit;height:84*scaleUnit;fontSize:21*scaleUnit;onActivated:bag.proficiencyEnabled=!bag.proficiencyEnabled}
                    UiButton {label:bag.abilityDamageEnabled?"✓ ABILITY DAMAGE":"NO ABILITY DAMAGE";selected:bag.abilityDamageEnabled;width:380*scaleUnit;height:84*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.abilityDamageEnabled=!bag.abilityDamageEnabled}
                }
                Row {spacing:10*scaleUnit
                    UiButton {label:bag.heavyWeapon?"✓ HEAVY":"NOT HEAVY";selected:bag.heavyWeapon;width:280*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.heavyWeapon=!bag.heavyWeapon}
                    UiButton {label:bag.rangedWeapon?"✓ RANGED":"MELEE";selected:bag.rangedWeapon;width:270*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.rangedWeapon=!bag.rangedWeapon}
                    UiButton {label:bag.twoHandedWeapon?"✓ TWO-HANDED":"ONE-HANDED";selected:bag.twoHandedWeapon;width:325*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.twoHandedWeapon=!bag.twoHandedWeapon}
                }
                Row {spacing:14*scaleUnit
                    UiButton {label:bag.lightWeapon?"✓ LIGHT":"NOT LIGHT";selected:bag.lightWeapon;width:270*scaleUnit;height:75*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.lightWeapon=!bag.lightWeapon}
                    UiButton {label:bag.nickWeapon?"✓ NICK":"NO NICK";selected:bag.nickWeapon;width:270*scaleUnit;height:75*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.nickWeapon=!bag.nickWeapon}
                }
                Style.RuledText {font.family:Style.Theme.bodyFont;text:"Two hands can hold separate one-handed weapons. An extra Bonus Action attack requires two Light weapons; extra damage omits a positive ability modifier unless you have the Two-Weapon Fighting style. Nick requires Weapon Mastery (SRD pp. 88–91).";width:parent.width;wrapMode:Text.WordWrap;color:"#555";font.pixelSize:22*scaleUnit}
            }
            Row {spacing:12*scaleUnit
                UiButton {objectName:"saveItemButton";label:"SAVE ITEM";dark:true;width:310*scaleUnit;height:83*scaleUnit;onActivated:bag.saveItem()}
                UiButton {objectName:"removeItemButton";label:"REMOVE SELECTED";enabled:bag.editIndex>=0;width:360*scaleUnit;height:83*scaleUnit;onActivated:{if(game.deleteInventory(bag.editIndex))app.overlays.editorOverlay.close()}}
            }

            }
        }
