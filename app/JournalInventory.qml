import QtQuick
import "style" as Style
Column {
    id:root;objectName:"journalInventory"
    property var app
    property var game:app.game
    property var c:app.c
    property real scaleUnit:app.scaleUnit
    readonly property real ruleStep:48*scaleUnit
    signal editRequested(int index)
    signal addRequested()
    width:parent.width;spacing:0
    component Line:Style.RuledText {font.family:Style.Theme.bodyFont;font.pixelSize:24*root.scaleUnit;width:parent.width;elide:Text.ElideRight}
    component Word:UiButton {journalShape:"word";height:root.ruleStep;fontSize:22*root.scaleUnit;journalBaseline:root.ruleStep-8*root.scaleUnit}
    Row {width:parent.width;height:root.ruleStep
        Line {text:"INVENTORY / "+(root.c.inventory||[]).length+" entries";font.bold:true;font.pixelSize:30*root.scaleUnit;width:parent.width-400*root.scaleUnit}
        Word {objectName:"journalCoins";journalShape:"oval";label:root.app.coinTotal()+" COINS";width:400*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.app.overlays.coinPopup.open("GP")}
    }
    Style.JournalRule {width:parent.width;ruleStep:root.ruleStep}
    Line {text:"Active equipment effects";font.bold:true;font.pixelSize:28*root.scaleUnit}
    Line {text:"Stealth: "+(root.c.stealthDisadvantage?"disadvantage":"normal")+"   /   Speed: "+(root.c.effectiveSpeed===undefined?root.c.speed:root.c.effectiveSpeed)+" ft   /   Spells: "+(root.c.spellcastingBlocked?"blocked":"allowed");wrapMode:Text.WordWrap;elide:Text.ElideNone}
    Repeater {model:root.c.equipmentWarnings||[];Line {text:"! "+modelData;wrapMode:Text.WordWrap;elide:Text.ElideNone}}
    Row {width:parent.width;height:root.ruleStep
        Line {text:"Armor class: "+root.c.armorClass;font.bold:true;width:parent.width-180*root.scaleUnit}
        Word {label:"EDIT";width:180*root.scaleUnit;onActivated:root.app.overlays.armorTrainingPopup.open()}
    }
    Line {text:"Armor: "+root.app.equippedName("armor")+"   /   Shield: "+root.app.equippedName("shield")}
    Line {text:"Main: "+root.app.equippedName("weapon","main")+"   /   Off: "+root.app.equippedName("weapon","off")}
    Style.JournalRule {width:parent.width;ruleStep:root.ruleStep}
    Row {width:parent.width;height:root.ruleStep
        Line {text:"Equipment & items";font.bold:true;font.pixelSize:28*root.scaleUnit;width:370*root.scaleUnit}
        Word {objectName:"journalCarrying";label:Number(root.game.carrying.weight).toFixed(2).replace(/\.00$/,"")+" / "+root.game.carrying.limit+" lb · "+(root.game.carrying.encumbered?"Encumbered":"Unencumbered");width:parent.width-458*root.scaleUnit;fontSize:23*root.scaleUnit;selected:root.game.carrying.encumbered;onActivated:root.app.overlays.carryPopup.open()}
        Word {objectName:"journalAddItem";journalShape:"oval";label:"+";width:88*root.scaleUnit;fontSize:34*root.scaleUnit;onActivated:root.addRequested()}
    }
    Line {text:"MAIN and OFF equip separate weapons; off-hand equipment replaces a shield.";font.pixelSize:22*root.scaleUnit;wrapMode:Text.WordWrap;elide:Text.ElideNone}
    Repeater {model:root.c.inventory||[]
        Column {id:entry;objectName:"journalInventoryEntry";property bool paginationBlock:true;property int itemIndex:index;width:root.width;spacing:0
            Row {width:parent.width;height:root.ruleStep
                Line {objectName:"journalItemName";text:modelData.name;font.bold:true;font.pixelSize:25*root.scaleUnit;width:parent.width-actions.width}
                Row {id:actions;height:root.ruleStep;spacing:4*root.scaleUnit
                    Word {label:"−";width:44*root.scaleUnit;onActivated:root.game.changeInventoryQty(entry.itemIndex,-1)}
                    Line {objectName:"journalQuantity";text:"×"+modelData.qty;width:58*root.scaleUnit;font.pixelSize:23*root.scaleUnit}
                    Word {label:"+";width:44*root.scaleUnit;onActivated:root.game.changeInventoryQty(entry.itemIndex,1)}
                    Word {objectName:"journalMain";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;label:root.app.hasHand(modelData,"main")?"✓ MAIN":"MAIN";selected:root.app.hasHand(modelData,"main");width:116*root.scaleUnit;onActivated:root.game.toggleEquipHand(entry.itemIndex,"main")}
                    Word {objectName:"journalOff";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;label:root.app.hasHand(modelData,"off")?"✓ OFF":"OFF";selected:root.app.hasHand(modelData,"off");width:104*root.scaleUnit;onActivated:root.game.toggleEquipHand(entry.itemIndex,"off")}
                    Word {objectName:"journalEquip";visible:modelData.equipSlot==="armor"||modelData.equipSlot==="shield"||(modelData.equipSlot==="gear"&&modelData.magicEquippable===true);enabled:modelData.qty>0&&(modelData.equipped||modelData.equipSlot!=="armor"||modelData.armorCategory!=="medium"||!!(root.c.armorTraining&&root.c.armorTraining.medium));label:modelData.equipped?"UNEQUIP":!enabled?"UNTRAINED":"EQUIP";selected:modelData.equipped;width:170*root.scaleUnit;onActivated:root.game.toggleEquip(entry.itemIndex)}
                    Word {objectName:"journalEdit";label:"EDIT";width:88*root.scaleUnit;onActivated:root.editRequested(entry.itemIndex)}
                    Word {objectName:"journalItemHelp";visible:root.game.referencePage(modelData.name,"item")>0;label:"?";width:48*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.app.openRule(modelData.name,"item")}
                }
            }
            Line {objectName:"journalItemDetails";text:modelData.category+(modelData.equipped?" · "+(modelData.equipSlot==="weapon"?(modelData.equippedHands||[]).join(" + ").toUpperCase():"EQUIPPED"):"")+(root.app.itemNeedsAttunement(modelData)?((modelData.spellBonus||{}).attuned?" · ATTUNED":" · NOT ATTUNED"):"");font.pixelSize:23*root.scaleUnit}
            Line {id:metrics;objectName:"journalItemMetrics";text:(modelData.weight||0)+" lb · "+(modelData.cost||root.game.itemCost(modelData.name)||"cost unset")+" each";font.pixelSize:22*root.scaleUnit
                Style.SketchLine {objectName:"journalItemSeparator";visible:entry.itemIndex<(root.c.inventory||[]).length-1;x:Math.min(parent.width,parent.paintedWidth+20*root.scaleUnit);y:parent.baselineOffset-4*root.scaleUnit;width:Math.max(0,parent.width-x);height:8*root.scaleUnit;ink:"#333333";strong:true}
            }

        }
    }
}
