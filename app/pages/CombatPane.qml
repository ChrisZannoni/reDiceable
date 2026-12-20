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

            width: parent.width
            spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
            UiButton {objectName:"combatHpButton";label:"HP  "+c.hp+" / "+c.maxHP+"   ·   TEMP "+c.tempHP+"   ·   EDIT";width:parent.width;height:(Style.Theme.name==="journal"?48:78)*scaleUnit;fontSize:34*scaleUnit;onActivated:app.overlays.hpPopup.open()}
            Rectangle {
                width:parent.width
                height:(Style.Theme.name==="journal"?192:238)*scaleUnit
                color:Style.Theme.card;border.color:"#151515";border.width:Style.Theme.lineWidth(3)
                Column {
                    anchors.fill:parent;anchors.margins:15*scaleUnit;anchors.topMargin:Style.Theme.name==="journal"?0:15*scaleUnit;anchors.bottomMargin:Style.Theme.name==="journal"?0:15*scaleUnit;spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:"TURN "+app.turn().number+" · ACTION ECONOMY";font.pixelSize:31*scaleUnit;font.bold:true}
                    Style.RuledText {font.family:Style.Theme.bodyFont;objectName:"combatTurnStatus";text:"ACTION: "+(app.turn().actionUsed?"USED":"READY")+"   |   BONUS: "+(app.turn().bonusUsed?"USED":"READY")+"   |   FLAME: "+(app.turn().flameActive?"ACTIVE":"OFF");font.pixelSize:25*scaleUnit}
                    Row {spacing:15*scaleUnit
                        UiButton {label:"NEXT TURN";dark:true;width:300*scaleUnit;height:(Style.Theme.name==="journal"?48:74)*scaleUnit;onActivated:game.nextTurn()}
                        UiButton {label:"MARK BONUS USED";enabled:!app.turn().bonusUsed;width:335*scaleUnit;height:(Style.Theme.name==="journal"?48:74)*scaleUnit;onActivated:game.useBonusAction("Other Bonus Action")}
                        UiButton {objectName:"endBattleButton";label:"END BATTLE";width:290*scaleUnit;height:(Style.Theme.name==="journal"?48:74)*scaleUnit;onActivated:game.endBattle()}
                    }
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Next Turn refreshes actions. End Battle resets to Turn 1. Long-duration effects remain until ended.";font.pixelSize:20*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont; visible:app.bonusSpellEntries().length>0;text:"BONUS ACTIONS & CONTINUING MAGIC";font.bold:true;font.pixelSize:31*scaleUnit}
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*scaleUnit;
Repeater {
                model:app.bonusSpellEntries()
                Rectangle {
                    Style.Scribble {objectName:"unavailableCombatGroup";visible:Style.Theme.name==="journal"&&!app.spellStatus(modelData.spell).ready;x:bonusActionBody.x;y:bonusActionBody.y+bonusTitle.y+bonusTitle.journalTranslation+bonusTitle.baselineOffset-bonusTitle.font.pixelSize;height:bonusActionBody.y+bonusMeta.y+bonusMeta.journalTranslation+bonusMeta.baselineOffset+8*scaleUnit-y;width:bonusActionBody.width}
                    width:(parent.width-12*scaleUnit)/2;height:Style.Theme.name==="journal"?Math.ceil((bonusActionBody.implicitHeight+18*scaleUnit)/(48*scaleUnit))*48*scaleUnit:Math.max(190*scaleUnit,bonusActionBody.implicitHeight+18*scaleUnit)
                    Style.JournalCardRule {unit:scaleUnit}
                    color:Style.Theme.name==="journal"?"transparent":app.spellStatus(modelData.spell).ready?"white":"#dededb"
                    border.width:Style.Theme.lineWidth(2);border.color:"#222222"
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.spell.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.spell.name,"spell")}
                    Column {
                        id:bonusActionBody
                        width:parent.width-30*scaleUnit
                        x:15*scaleUnit;y:Style.Theme.name==="journal"?0:9*scaleUnit;spacing:(Style.Theme.name==="journal"?0:8)*scaleUnit
                        Style.RuledText {font.family:Style.Theme.headingFont;id:bonusTitle;objectName:"combatActionTitle";style:Style.Theme.name==="journal"&&!app.spellStatus(modelData.spell).ready?Text.Outline:Text.Normal;styleColor:Style.Theme.paper;text:modelData.spell.name+" · "+app.spellStatus(modelData.spell).label;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight;width:parent.width-68*scaleUnit;font.pixelSize:26*scaleUnit;font.bold:true}
                        Style.RuledText {font.family:Style.Theme.bodyFont;id:bonusMeta;style:Style.Theme.name==="journal"&&!app.spellStatus(modelData.spell).ready?Text.Outline:Text.Normal;styleColor:Style.Theme.paper;text:modelData.spell.duration+" · "+modelData.spell.source;elide:Text.ElideRight;width:parent.width;font.pixelSize:21*scaleUnit}
                        UiButton {journalScribble:false;label:modelData.spell.casting==="resource"?"FREE CAST":modelData.spell.casting==="atwill"?"CAST AT WILL":(modelData.spell.casting==="manual"?"CAST · MANUAL":"CAST · PACT");enabled:app.spellStatus(modelData.spell).primaryReady;width:330*scaleUnit;height:(Style.Theme.name==="journal"?48:65)*scaleUnit;dark:true;onActivated:game.castSpell(modelData.index,false)}
                    }
                }
            }
}
            Rectangle {
                visible:!c.genericCharacter;width:parent.width;height:Style.Theme.name==="journal"?Math.ceil(flameBody.implicitHeight/(48*scaleUnit))*48*scaleUnit:182*scaleUnit;color:Style.Theme.name==="journal"?"transparent":Style.Theme.paperFor("#F7F7F2");border.color:"#222";border.width:Style.Theme.lineWidth(2)
                Style.Scribble {objectName:"unavailableFlameGroup";visible:Style.Theme.name==="journal"&&(!app.turn().flameActive||app.turn().actionUsed||c.spellcastingBlocked);x:flameBody.x;y:flameBody.y+flameTitle.y+flameTitle.journalTranslation+flameTitle.baselineOffset-flameTitle.font.pixelSize;height:flameBody.y+flameMeta.y+flameMeta.journalTranslation+flameMeta.baselineOffset+8*scaleUnit-y;width:flameBody.width}
                Column {id:flameBody;width:parent.width-30*scaleUnit;x:15*scaleUnit;y:Style.Theme.name==="journal"?0:9*scaleUnit;spacing:(Style.Theme.name==="journal"?0:10)*scaleUnit
                    Style.RuledText {id:flameTitle;font.family:Style.Theme.headingFont;text:"PRODUCE FLAME · "+(app.turn().flameActive?"FLAME ACTIVE":"NOT ACTIVE");font.pixelSize:28*scaleUnit;font.bold:true}
                    Style.RuledText {id:flameMeta;width:parent.width;wrapMode:Text.WordWrap;font.family:Style.Theme.bodyFont;text:"Cast to create light (Bonus Action); hurl within 60 ft. using a Magic Action. Duration: up to 10 min.";font.pixelSize:21*scaleUnit}
                    Row {spacing:12*scaleUnit
                        UiButton {journalScribble:false;label:"HURL FLAME · ACTION";width:365*scaleUnit;height:(Style.Theme.name==="journal"?48:66)*scaleUnit;dark:true;enabled:app.turn().flameActive&&!app.turn().actionUsed&&!c.spellcastingBlocked;rollFeedback:true;onActivated:game.hurlProduceFlame()}
                        UiButton {journalScribble:false;label:"END FLAME";width:195*scaleUnit;height:(Style.Theme.name==="journal"?48:66)*scaleUnit;enabled:app.turn().flameActive;onActivated:game.endProduceFlame()}
                    }
                }
            }
            Row {visible:!c.genericCharacter; width:parent.width;spacing:10*scaleUnit
                UiButton {label:"PACT BLADE · CONJURE";width:(parent.width-parent.spacing*2)/3;height:(Style.Theme.name==="journal"?48:77)*scaleUnit;enabled:!app.turn().bonusUsed;onActivated:game.useBonusAction("CONJURE PACT WEAPON")}
                UiButton {label:"PACT BLADE · BOND";width:(parent.width-parent.spacing*2)/3;height:(Style.Theme.name==="journal"?48:77)*scaleUnit;enabled:!app.turn().bonusUsed;onActivated:game.useBonusAction("BOND PACT WEAPON")}
                UiButton {label:"EXPEDITIOUS DASH";width:(parent.width-parent.spacing*2)/3;height:(Style.Theme.name==="journal"?48:77)*scaleUnit;enabled:!app.turn().bonusUsed&&c.concentration==="Expeditious Retreat";onActivated:game.useBonusAction("EXPEDITIOUS DASH")}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;visible:!c.genericCharacter;text:"Pact weapon actions are logged, not automatically equipped. Extra attacks require the Attack action first. Expeditious Dash requires concentration.";font.pixelSize:22*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.headingFont; text: "ATTACKS & DAMAGE"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Style.RuledText {font.family:Style.Theme.bodyFont; width:parent.width; wrapMode:Text.WordWrap; font.pixelSize:22*scaleUnit;
                   text:(c.weaponBlocked?"EQUIPPED WEAPON BLOCKED: shield + two-handed. ":"")+
                        (c.weaponDisadvantage?"HEAVY WEAPON: DISADVANTAGE. ":"")+
                        (c.armorCheckDisadvantage?"STR/DEX attacks at disadvantage (untrained armor).":"") }

            Style.RuledText {font.family:Style.Theme.bodyFont; text: "Equipped weapons are managed in INVENTORY. Other attacks and cantrips remain below."; width:parent.width; wrapMode:Text.WordWrap; color:"#555"; font.pixelSize:22*scaleUnit }
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*scaleUnit;
Repeater {
                model: c.inventory || []
                Item {
                    id: combatGear
                    objectName:"combatPaginationCard"
                    property bool activeWeapon: modelData.equipSlot === "weapon" && modelData.equipped && modelData.qty > 0
                    width: (parent.width-12*scaleUnit)/2
                    height: activeWeapon ? (Style.Theme.name==="journal"?Math.ceil((combatWeaponBody.implicitHeight+34*scaleUnit)/(48*scaleUnit))*48*scaleUnit:Math.max(((modelData.equippedHands||[]).indexOf("off")>=0 && c.lightExtraAvailable ? 440 : 320)*scaleUnit,combatWeaponBody.implicitHeight+34*scaleUnit)) : 0
                    visible: activeWeapon
                    Rectangle {
                        anchors.fill: parent
                        Style.Scribble {objectName:"unavailableWeaponGroup";visible:Style.Theme.name==="journal"&&app.isWeaponBlocked(modelData);x:combatWeaponBody.x;y:combatWeaponBody.y+weaponTitle.y+weaponTitle.journalTranslation+weaponTitle.baselineOffset-weaponTitle.font.pixelSize;height:combatWeaponBody.y+weaponDamageBlock.y+weaponDamageBlock.height+8*scaleUnit-y;width:combatWeaponBody.width}
                        Style.JournalCardRule {unit:scaleUnit}
                        color: Style.Theme.tileFor("#eeeeeb"); border.color:"#151515"; border.width:Style.Theme.lineWidth(3)*scaleUnit; radius:Style.Theme.radius(8)
                        UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"item")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"item")}
                        Column {
                            id:combatWeaponBody
                            anchors.fill:parent; anchors.margins:17*scaleUnit;anchors.bottomMargin:(Style.Theme.name==="journal"?65:17)*scaleUnit; spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                            Style.RuledText {id:weaponTitle;font.family:Style.Theme.headingFont;objectName:"combatWeaponTitle";text:"EQUIPPED "+((modelData.equippedHands||[]).join(" + ").toUpperCase())+" · "+modelData.name+"   "+app.signed(app.hitFromWeapon(modelData))+" TO HIT"+(app.weaponDisadv(modelData)?" · DISADV.":"")+(app.isWeaponBlocked(modelData)?" · BLOCKED":"");font.pixelSize:30*scaleUnit;font.bold:true;width:parent.width-68*scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
                            Flow {id:weaponDamageBlock;width:parent.width;spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                                DamageLabel {font.family:Style.Theme.bodyFont;text:app.mainDamage(modelData)+" "+(modelData.damageType||"");font.pixelSize:26*scaleUnit;width:Math.min(implicitWidth,parent.width);wrapMode:Text.WordWrap}
                                DamageLabel {visible:!!modelData.extraDamage;font.family:Style.Theme.bodyFont;text:"+ "+(modelData.extraDamage||"")+" "+(modelData.extraType||"extra");font.pixelSize:26*scaleUnit;width:Math.min(implicitWidth,parent.width);wrapMode:Text.WordWrap}
                            }
                            Flow {width:parent.width;spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
                                UiButton {label:"ROLL ATTACK";dark:true;enabled:!app.isWeaponBlocked(modelData);width:295*scaleUnit;height:(Style.Theme.name==="journal"?48:67)*scaleUnit;fontSize:23*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentAttack(index)}
                                UiButton {label:"ALL DAMAGE";enabled:!app.isWeaponBlocked(modelData);width:280*scaleUnit;height:(Style.Theme.name==="journal"?48:67)*scaleUnit;fontSize:23*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentDamage(index,false)}
                                UiButton {visible:!!modelData.extraDamage;label:"EXTRA ONLY";width:210*scaleUnit;height:(Style.Theme.name==="journal"?48:67)*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentDamage(index,true)}
                                UiButton {label:"EDIT";width:125*scaleUnit;height:(Style.Theme.name==="journal"?48:67)*scaleUnit;fontSize:22*scaleUnit;onActivated:app.editCombatItem(index)}
                            }
                            Column {visible:(modelData.equippedHands||[]).indexOf("off")>=0 && c.lightExtraAvailable;spacing:(Style.Theme.name==="journal"?0:5)*scaleUnit
                                DamageLabel {font.family:Style.Theme.bodyFont;text:"LIGHT EXTRA · BONUS ACTION  ·  "+app.lightExtraDamage(modelData)+" "+(modelData.damageType||"")+" (ability bonus omitted unless Two-Weapon Fighting)";font.pixelSize:23*scaleUnit;width:combatGear.width-45*scaleUnit;elide:Text.ElideRight}
                                Flow {width:parent.width;spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
                                    UiButton {label:"EXTRA ATTACK";enabled:app.turn().lightTriggered&&!app.turn().bonusUsed;width:290*scaleUnit;height:(Style.Theme.name==="journal"?48:60)*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentLightAttack(index)}
                                    UiButton {label:"EXTRA DAMAGE";enabled:app.turn().lightExtraUsed;width:290*scaleUnit;height:(Style.Theme.name==="journal"?48:60)*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentLightDamage(index)}
                                }
                            }
                        }
                    }
                }
            }
}
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*scaleUnit;
Repeater {
                model: c.attacks || []
                Rectangle {
                    width: (parent.width-12*scaleUnit)/2
                    objectName:"combatPaginationCard"
                    height: !c.genericCharacter&&modelData.name==="Produce Flame"?0:(Style.Theme.name==="journal"?Math.ceil((combatAttackBody.implicitHeight+26*scaleUnit)/(48*scaleUnit))*48*scaleUnit:Math.max(350*scaleUnit,combatAttackBody.implicitHeight+26*scaleUnit))
                    Style.JournalCardRule {unit:scaleUnit}
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"spell")}
                    visible: c.genericCharacter||modelData.name!=="Produce Flame"
                    color:Style.Theme.card
                    border.color: "#222"
                    border.width:Style.Theme.lineWidth(2)
                    radius:Style.Theme.radius(9)
                    Column {
                        id:combatAttackBody
                        width:parent.width-40*scaleUnit
                        x: 20 * scaleUnit; y: 13 * scaleUnit
                        spacing:(Style.Theme.name==="journal"?0:11)*scaleUnit
                        Style.RuledText {font.family:Style.Theme.headingFont;objectName:"combatAttackTitle"; text: modelData.name + "    " + app.signed(modelData.hit) + " to hit"; font.bold: true; font.pixelSize: 34 * scaleUnit; width:parent.width-68*scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight }
                        Flow {width:parent.width;spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                            DamageLabel {font.family:Style.Theme.bodyFont;text:modelData.damage+" "+modelData.type;font.pixelSize:26*scaleUnit;width:Math.min(implicitWidth,parent.width);wrapMode:Text.WordWrap}
                            DamageLabel {visible:!!modelData.extraDamage;font.family:Style.Theme.bodyFont;text:"+ "+(modelData.extraDamage||"")+" "+(modelData.extraType||"");font.pixelSize:26*scaleUnit;width:Math.min(implicitWidth,parent.width);wrapMode:Text.WordWrap}
                        }
                        Flow {width:parent.width;
                            spacing:(Style.Theme.name==="journal"?0:15)*scaleUnit
                            UiButton { label: "ROLL ATTACK"; width: 310 * scaleUnit; height:(Style.Theme.name==="journal"?48:67)*scaleUnit; dark: true; fontSize: 24 * scaleUnit; rollFeedback:true;onActivated: game.rollAttack(index) }
                            UiButton { label: "ROLL DAMAGE"; width: 330 * scaleUnit; height:(Style.Theme.name==="journal"?48:67)*scaleUnit; fontSize: 24 * scaleUnit; rollFeedback:true;onActivated: game.rollDamage(index) }
                            UiButton { visible: !!modelData.extraDamage; label: "EXTRA"; width: 150 * scaleUnit; height:(Style.Theme.name==="journal"?48:67)*scaleUnit; fontSize: 22 * scaleUnit; rollFeedback:true;onActivated: game.rollExtraDamage(index) }
                        }
                    }
                }
            }
}
            Style.RuledText {font.family:Style.Theme.headingFont; text: "DEATH SAVES"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Row {
                spacing: 12 * scaleUnit
                Style.RuledText {font.family:Style.Theme.bodyFont; text: "Success " + c.deathSuccesses + "/3"; font.pixelSize: 31 * scaleUnit }
                UiButton { label: "−"; width: 95 * scaleUnit; height:(Style.Theme.name==="journal"?48:80)*scaleUnit; onActivated: game.changeDeathSave(true,-1) }
                UiButton { label: "+"; width: 95 * scaleUnit; height:(Style.Theme.name==="journal"?48:80)*scaleUnit; onActivated: game.changeDeathSave(true,1) }
            }
            Row {
                spacing: 12 * scaleUnit
                Style.RuledText {font.family:Style.Theme.bodyFont; text: "Failure  " + c.deathFailures + "/3"; font.pixelSize: 31 * scaleUnit }
                UiButton { label: "−"; width: 95 * scaleUnit; height:(Style.Theme.name==="journal"?48:80)*scaleUnit; onActivated: game.changeDeathSave(false,-1) }
                UiButton { label: "+"; width: 95 * scaleUnit; height:(Style.Theme.name==="journal"?48:80)*scaleUnit; onActivated: game.changeDeathSave(false,1) }
            }
            Style.RuledText {font.family:Style.Theme.bodyFont; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Rules note: damage is applied to temporary HP first. No automatic resistance, critical hit, or death-save rulings are applied." }
        }
