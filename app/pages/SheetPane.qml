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
            spacing:(Style.Theme.name==="journal"?0:8)*scaleUnit
            Row {
                width: parent.width
                spacing: 12 * scaleUnit
                Repeater {
                    model: [
                        {label:"HIT POINTS", value:c.hp + " / " + c.maxHP},
                        {label:"ARMOR", value:c.armorClass},
                        {label:"INIT", value:app.signed(Number(c.initiative||0)-Number(c.exhaustionD20Penalty||0))},
                        {label:"SPEED", value:(c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed) + " ft"}
                    ]
                    Rectangle {
                        id:statCard
                        Style.SketchFrame {anchors.fill:parent;visible:Style.Theme.name==="journal";shape:modelData.label==="ARMOR"?"oval":"rectangle"}
                        readonly property bool rolling:modelData.label==="INIT" && initiativeFeedback.running
                        Timer {id:initiativeFeedback;interval:240}
                        width: (parent.width - 36 * scaleUnit) / 4
                        height:(Style.Theme.name==="journal"?96:125)*scaleUnit
                        color:(Style.Theme.name==="medieval"||Style.Theme.name==="journal"||Style.Theme.name==="sheet")?"transparent":rolling?"#171717":"white"
                        border.width:(Style.Theme.name==="medieval"||Style.Theme.name==="journal"||Style.Theme.name==="sheet"||Style.Theme.name==="minimal")?0:Style.Theme.lineWidth(2)
                        border.color: "#1B1B1B"
                        radius:Style.Theme.radius(10)
                        Style.ButtonFrame {visible:Style.Theme.name==="medieval"||Style.Theme.name==="sheet";x:(modelData.label==="ARMOR"&&(Style.Theme.name==="medieval"||Style.Theme.name==="sheet"))?(parent.width-parent.height)/2:0;width:(modelData.label==="ARMOR"&&(Style.Theme.name==="medieval"||Style.Theme.name==="sheet"))?parent.height:parent.width;height:parent.height;frameKind:(modelData.label==="ARMOR"&&(Style.Theme.name==="medieval"||Style.Theme.name==="sheet"))?"shield":"panel";fillColor:statCard.rolling?"#171717":"white";detailColor:statCard.rolling?"white":"#171717"}
                        signal activated()
                        objectName:modelData.label==="INIT"?"initiativeButton":modelData.label==="HIT POINTS"?"sheetHpButton":"sheetStat"
                        onActivated:{if(modelData.label==="INIT"){initiativeFeedback.restart();game.rollInitiative()}else if(modelData.label==="HIT POINTS")app.overlays.hpPopup.open()}
                        MouseArea {anchors.fill:parent;enabled:modelData.label==="INIT"||modelData.label==="HIT POINTS";onPressed:if(modelData.label==="INIT")initiativeFeedback.restart();onClicked:statCard.activated()}
                        Column {
                            anchors.horizontalCenter:parent.horizontalCenter
                            y:Style.Theme.name==="journal"?0:(parent.height-height)/2
                            spacing:(Style.Theme.name==="journal"?0:9)*scaleUnit
                            Style.RuledText {font.family:Style.Theme.headingFont; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label==="INIT"?"INIT · TAP TO ROLL":modelData.label==="HIT POINTS"?"HIT POINTS · EDIT":modelData.label; font.pixelSize: 20 * scaleUnit; font.bold: true; color:statCard.rolling?"white":"#555" }
                            Style.RuledText {font.family:Style.Theme.headingFont; anchors.horizontalCenter: parent.horizontalCenter; text:statCard.rolling?"ROLLING…":modelData.value; font.pixelSize:(statCard.rolling?32:41)*scaleUnit; font.bold:true;color:statCard.rolling?"white":"#171717" }
                        }
                    }
                }
            }
            Row {width:parent.width;spacing:12*scaleUnit;height:(Style.Theme.name==="journal"?48:36)*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"EQUIPMENT EFFECTS";font.bold:true;font.pixelSize:29*scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"sheetDefenseEdit";label:"EDIT";width:120*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:app.overlays.defensePopup.open()}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont; width:parent.width; wrapMode:Text.WordWrap; font.pixelSize:24*scaleUnit;
                   text: "Stealth: " + (c.stealthDisadvantage?"DISADVANTAGE":"normal") +
                         "   |   Spellcasting: " + (c.spellcastingBlocked?"BLOCKED":"allowed") +
                         "   |   Speed: " + (c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed) + " ft" }
            Repeater { model:c.equipmentWarnings||[]
                Style.RuledText {font.family:Style.Theme.bodyFont; width:parent.width; wrapMode:Text.WordWrap; color:"#333";font.pixelSize:22*scaleUnit;
                       text:"! "+modelData }
            }
            Column {
                objectName:"sheetConditionsRow"
                width:parent.width;spacing:(Style.Theme.name==="journal"?0:6)*scaleUnit
                Row {
                    width:parent.width;height:(Style.Theme.name==="journal"?48:36)*scaleUnit;spacing:12*scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;objectName:"conditionsHeading";text:"CONDITIONS";width:implicitWidth;height:parent.height;verticalAlignment:Text.AlignVCenter;font.bold:true;font.pixelSize:29*scaleUnit}
                    UiButton {objectName:"editConditionsButton";label:"EDIT";width:120*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:app.overlays.conditionsPopup.open()}
                    UiButton {objectName:"sheetExhaustion";label:"EXHAUSTION "+Number(c.exhaustion||0);selected:Number(c.exhaustion||0)>0;width:280*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:app.overlays.exhaustionPopup.open()}
                }
                Style.RuledText {font.family:Style.Theme.bodyFont;objectName:"conditionsSummary";text:(c.activeConditions||[]).map(function(n){return n==="Exhaustion"?"Exhaustion "+c.exhaustion+(Number(c.exhaustion)===6?" (dead)":""):n}).join(", ")||"None";width:parent.width;elide:Text.ElideRight;font.pixelSize:24*scaleUnit}
            }
            Style.RuledText {font.family:Style.Theme.headingFont; text: "ABILITIES · TAP TO ROLL · TAP SAVE FOR SAVING THROW"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Grid {
                width: parent.width
                columns: 6
                columnSpacing: 14 * scaleUnit
                rowSpacing: 14 * scaleUnit
                Repeater {
                    model: c.abilities || []
                    Rectangle {
                        id:abilityCard
                        Style.SketchFrame {anchors.fill:parent;visible:Style.Theme.name==="journal";shape:"rectangle"}
                        readonly property bool rolling:abilityFeedback.running
                        Timer {id:abilityFeedback;interval:240}
                        width: (parent.width - 70 * scaleUnit) / 6
                        height:(Style.Theme.name==="journal"?192:150)*scaleUnit
                        color:(Style.Theme.name==="medieval"||Style.Theme.name==="journal"||Style.Theme.name==="sheet")?"transparent":rolling?"#171717":"white"
                        border.color: "#222"
                        border.width:(Style.Theme.name==="medieval"||Style.Theme.name==="journal"||Style.Theme.name==="sheet"||Style.Theme.name==="minimal")?0:Style.Theme.lineWidth(2)
                        radius:Style.Theme.radius(10)
                        Style.ButtonFrame {anchors.fill:parent;visible:Style.Theme.name==="medieval"||Style.Theme.name==="sheet";frameKind:"ability";fillColor:abilityCard.rolling?"#171717":"white";detailColor:abilityCard.rolling?"white":"#171717"}
                        Column {
                            z:2
                            anchors.centerIn: parent
                            spacing: (Style.Theme.name==="journal"?0:4) * scaleUnit
                            Style.RuledText {font.family:Style.Theme.headingFont; anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.pixelSize:27*scaleUnit;font.bold:true;color:abilityCard.rolling?"white":"#171717" }
                            Style.RuledText {font.family:Style.Theme.bodyFont; anchors.horizontalCenter: parent.horizontalCenter; text:abilityCard.rolling?"ROLLING…":(Style.Theme.name==="sheet"?app.signed(modelData.modifier):modelData.score+"    "+app.signed(modelData.modifier));font.pixelSize:(abilityCard.rolling?27:40)*scaleUnit;color:abilityCard.rolling?"white":"#171717" }
                            UiButton {
                                objectName:"abilitySaveButton";journalShape:"oval";property int abilityIndex:index
                                anchors.horizontalCenter:parent.horizontalCenter
                                anchors.horizontalCenterOffset:Style.Theme.name==="sheet"?26*scaleUnit:0
                                width:Style.Theme.name==="sheet"?Math.min(116*scaleUnit,abilityCard.width-80*scaleUnit):Math.min(176*scaleUnit,abilityCard.width-16*scaleUnit);height:(Style.Theme.name==="journal"?48:34)*scaleUnit;fontSize:19*scaleUnit
                                label:"SAVE "+app.signed(Number(modelData.effectiveSave===undefined?modelData.save:modelData.effectiveSave)-Number(c.exhaustionD20Penalty||0))+(c.armorCheckDisadvantage&&(modelData.name==="STR"||modelData.name==="DEX")?" DISADV":"")
                                onActivated:app.overlays.savingThrowPopup.open(index)
                            }
                        }
                        Rectangle {objectName:"abilityScoreBadge";visible:Style.Theme.name==="sheet";x:10*scaleUnit;y:parent.height-42*scaleUnit;width:50*scaleUnit;height:32*scaleUnit;radius:width/2;color:abilityCard.rolling?"#171717":"white";border.color:abilityCard.rolling?"white":"#171717";border.width:2
                            Style.RuledText {anchors.centerIn:parent;text:modelData.score;font.family:Style.Theme.systemFont;font.pixelSize:23*scaleUnit;color:abilityCard.rolling?"white":"#171717"}
                        }
                        MouseArea { anchors.fill: parent; onPressed:abilityFeedback.restart();onClicked:{abilityFeedback.restart();game.rollD20(modelData.modifier,
                            c.armorCheckDisadvantage&&(modelData.name==="STR"||modelData.name==="DEX")?-1:0)} }
                    }
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;objectName:"skillChecksHeading";journalSectionGap:false; text: "SKILL CHECKS  ·  TAP TO ROLL  ·  ? FOR RULES"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 12 * scaleUnit
                rowSpacing: (Style.Theme.name==="journal"?0:12) * scaleUnit
                Repeater {
                model: c.skills || []
                UiButton {
                    id:skillCard
                    objectName:"skillCheck"
                    property int rollBonus:modelData.bonus
                    width:(parent.width-12*scaleUnit)/2;height:(Style.Theme.name==="journal"?48:72)*scaleUnit
                    label:"";rollFeedback:true
                    onActivated:game.rollD20(modelData.bonus,
                        ((c.armorCheckDisadvantage&&(modelData.ability==="STR"||modelData.ability==="DEX")) ||
                         (modelData.name==="Stealth"&&c.stealthDisadvantage))?-1:0)
                    Row {
                        z:1;visible:!skillCard.busy;anchors.verticalCenter:parent.verticalCenter;x:12*scaleUnit;spacing:10*scaleUnit
                        Style.RuledText {objectName:"journalSkillName";font.family:Style.Theme.bodyFont;text:modelData.name+(((c.armorCheckDisadvantage&&(modelData.ability==="STR"||modelData.ability==="DEX")) || (modelData.name==="Stealth"&&c.stealthDisadvantage))?" [DISADV.]":"");width:skillCard.width-236*scaleUnit;elide:Text.ElideRight;font.pixelSize:32*scaleUnit;color:skillCard.inverted?"white":"#171717"}
                        Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.ability;width:60*scaleUnit;font.pixelSize:27*scaleUnit;color:skillCard.inverted?"white":"#555555"}
                        Style.RuledText {font.family:Style.Theme.headingFont;text:app.signed(modelData.bonus);width:50*scaleUnit;font.pixelSize:35*scaleUnit;font.bold:true;color:skillCard.inverted?"white":"#171717"}
                        UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"skill")>0;label:"?";width:54*scaleUnit;height:(Style.Theme.name==="journal"?48:60)*scaleUnit;fontSize:30*scaleUnit;onActivated:app.openRule(modelData.name,"skill")}
                    }
                }
            }
            }
            Style.RuledText {font.family:Style.Theme.headingFont; text: "REST & RECOVERY"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Row {
                spacing: 15 * scaleUnit
                UiButton { label: "SHORT REST"; width: 380 * scaleUnit; height:(Style.Theme.name==="journal"?48:90)*scaleUnit; onActivated: app.overlays.restWizard.open(false) }
                UiButton { label: "LONG REST"; width: 380 * scaleUnit; height:(Style.Theme.name==="journal"?48:90)*scaleUnit; dark: true; onActivated: app.overlays.restWizard.open(true) }
            }
            Style.RuledText {font.family:Style.Theme.bodyFont; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Rest opens a guided review for healing, Hit Dice, resources and class choices. Apply when ready; Undo reverses the whole rest." }
        }
