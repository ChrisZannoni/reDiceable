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

            id: spellRoot
            objectName: "spellScreen"
            property bool editOpen: false
            property int editIndex: -1
            function selectSpell(i) {
                editIndex=i
                var s=(i>=0 && i<c.spells.length)?c.spells[i]:{name:"",level:1,time:"Action",range:"",duration:"",source:"Custom",casting:c.genericCharacter?"manual":"pact",concentration:false}
                spName.value=s.name; spLevel.value=""+s.level; spTime.value=s.time;spRange.value=s.range
                spDuration.value=s.duration;spSource.value=s.source;spCasting.value=s.casting;spConc.selected=!!s.concentration
                            app.overlays.editorOverlay.open(spellRoot, i<0?"New Spell":"Edit Spell")
            }
            width: parent.width
            spacing:(Style.Theme.name==="journal"?0:19)*scaleUnit
            Row {spacing:12*scaleUnit
                Style.RuledText {font.family:Style.Theme.bodyFont;text:"TURN "+app.turn().number+" · BONUS: "+(app.turn().bonusUsed?"USED":"READY")+" · ACTION: "+(app.turn().actionUsed?"USED":"READY");font.pixelSize:26*scaleUnit;width:780*scaleUnit}
                UiButton {label:"NEXT TURN";width:220*scaleUnit;height:(Style.Theme.name==="journal"?48:64)*scaleUnit;onActivated:game.nextTurn()}
            }
            Style.RuledText {font.family:Style.Theme.headingFont; visible:!c.genericCharacter; text: "PACT MAGIC  ·  LEVEL " + c.pactLevel; font.bold: true; font.pixelSize: 37 * scaleUnit }
            Style.RuledText {font.family:Style.Theme.bodyFont; visible:!c.genericCharacter; text: (c.pactMax-c.pactUsed) + " of " + c.pactMax + " slots remaining"; font.pixelSize: 30 * scaleUnit }
            Row {objectName:"pactIndicators";height:Style.Theme.name==="journal"?48*scaleUnit:implicitHeight;visible:!c.genericCharacter;
                spacing: 16 * scaleUnit
                Repeater {
                    model: c.pactMax || 0
                    Rectangle {
                        width:(Style.Theme.name==="journal"?48:74)*scaleUnit
                        height:(Style.Theme.name==="journal"?48:74)*scaleUnit
                        radius: width / 2
                        border.color: "#161616"
                        border.width:Style.Theme.lineWidth(4)
                        color: index < (c.pactMax-c.pactUsed) ? "#161616" : Style.Theme.name==="journal"?"transparent":"white"
                        Style.SketchFrame {visible:Style.Theme.name==="journal";anchors.fill:parent;shape:"oval"}
                    }
                }
                UiButton { label: "USE SLOT"; enabled: c.pactUsed < c.pactMax; width: 290 * scaleUnit; height:(Style.Theme.name==="journal"?48:83)*scaleUnit; onActivated: game.spendPact() }
                UiButton { label: "RESTORE"; enabled: c.pactUsed > 0; width: 280 * scaleUnit; height:(Style.Theme.name==="journal"?48:83)*scaleUnit; onActivated: game.restorePact() }
            }
            Row {width:parent.width;spacing:12*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;objectName:"spellcastingSummary";text:"SPELLCASTING · "+(c.spellcastingAbility||"NONE")+" · DC "+c.spellSaveDC+" · ATK "+app.signed(c.spellAttackBonus);width:parent.width-172*scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:30*scaleUnit;font.bold:true}
                UiButton {objectName:"editSpellcastingButton";label:"EDIT";width:160*scaleUnit;height:(Style.Theme.name==="journal"?48:60)*scaleUnit;fontSize:25*scaleUnit;onActivated:app.overlays.spellcastingPopup.open()}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;visible:!!c.genericCharacter; width:parent.width;wrapMode:Text.WordWrap;text:"Leveled spells use manual slot tracking. After casting, use the matching slot counter below.";font.pixelSize:24*scaleUnit}
            Row {
                spacing: 12 * scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont; text: "CONCENTRATION: " + (c.concentration || "None"); font.bold: true; font.pixelSize: 29 * scaleUnit; width: 775 * scaleUnit; elide: Text.ElideRight }
                UiButton { label: "END"; width: 160 * scaleUnit; height:(Style.Theme.name==="journal"?48:75)*scaleUnit; onActivated: game.clearConcentration() }
            }
            Style.RuledText {font.family:Style.Theme.headingFont; text: c.genericCharacter?"SLOT & FEATURE COUNTERS":"LIMITED FEATURES"; font.bold: true; font.pixelSize: 31 * scaleUnit }
            Grid {
                objectName:"limitedFeaturesGrid"
                width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                Repeater {
                    model:c.resources||[]
                    Rectangle {
                        width:(parent.width-12*scaleUnit)/2;id:resourceCard;height:Style.Theme.name==="journal"?resourceRow.height+48*scaleUnit:87*scaleUnit
                        Style.JournalCardRule {unit:scaleUnit}
                        color:Style.Theme.name==="journal"?"transparent":index%2===0?Style.Theme.tileFor("#EAEAE3"):Style.Theme.paperFor("#F7F7F2");border.color:"#777777";border.width:Style.Theme.lineWidth(1);radius:Style.Theme.radius(6)*scaleUnit
                        Row {
                            id:resourceRow;y:Style.Theme.name==="journal"?0:(parent.height-height)/2
                            x:12*scaleUnit;width:parent.width-24*scaleUnit;height:Style.Theme.name==="journal"?Math.max(48,Math.ceil(resourceName.implicitHeight/(48*scaleUnit))*48)*scaleUnit:65*scaleUnit;spacing:10*scaleUnit
                            Style.RuledText {font.family:Style.Theme.bodyFont;id:resourceName;text:modelData.name;width:parent.width-228*scaleUnit;height:parent.height;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter;font.pixelSize:27*scaleUnit}
                            Style.RuledText {font.family:Style.Theme.headingFont;text:(modelData.max-modelData.used)+"/"+modelData.max;width:96*scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:29*scaleUnit;font.bold:true}
                            UiButton {label:"USE";enabled:modelData.used<modelData.max&&(c.genericCharacter||modelData.name!=="Magical Cunning"||c.pactUsed>0);width:112*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:game.useResource(index)}
                        }
                    }
                }
            }
            Row {width:parent.width;spacing:12*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"SPELL LIST · AVAILABILITY";width:parent.width-356*scaleUnit;height:68*scaleUnit;verticalAlignment:Text.AlignVCenter;font.bold:true;font.pixelSize:34*scaleUnit}
                UiButton {objectName:"spellListGuideButton";label:"SPELL GUIDE";width:260*scaleUnit;height:(Style.Theme.name==="journal"?48:68)*scaleUnit;fontSize:24*scaleUnit;onActivated:{app.openCatalog("spell","",true)}}
                UiButton {objectName:"addSpellButton";label:"+";width:72*scaleUnit;height:(Style.Theme.name==="journal"?48:68)*scaleUnit;fontSize:40*scaleUnit;onActivated:app.overlays.addEntryPopup.open("spell",spellRoot)}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont; text: "READY means the spell has resources and the required action remains. Grey spells cannot be used now; Next Turn refreshes actions, not slots. Free and Pact casts are separate."; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit }
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 12 * scaleUnit
                rowSpacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
                Repeater {
                model: c.spells || []
                Rectangle {
                    Style.JournalCardRule {unit:scaleUnit}
                    id: spellCard
                    objectName:"spellPaginationCard"
                    Style.Scribble {objectName:"unavailableSpellGroup";visible:Style.Theme.name==="journal"&&!spellCard.availability.ready;x:spellCardBody.x;y:spellCardBody.y+spellTitle.y+spellTitle.journalTranslation+spellTitle.baselineOffset-spellTitle.font.pixelSize;height:spellCardBody.y+spellMeta.y+spellMeta.journalTranslation+spellMeta.baselineOffset+8*scaleUnit-y;width:spellCardBody.width}
                    property var availability: app.spellStatus(modelData)
                    property var spellNumbers:{var snapshot=app.c;return game.spellcastingForSpell(index)}
                    width: (parent.width - 12 * scaleUnit) / 2
                    height:Style.Theme.name==="journal"?Math.ceil((spellCardBody.implicitHeight+24*scaleUnit)/(48*scaleUnit))*48*scaleUnit:280*scaleUnit
                    color:Style.Theme.name==="journal"?"transparent":spellCard.availability.ready ? "#FFFFFF" : "#E1E1E1"
                    border.color: spellCard.availability.ready ? "#222222" : "#999999"
                    border.width:Style.Theme.lineWidth(2)
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"spell")}
                    Column {
                        id:spellCardBody
                        width: spellCard.width - 36 * scaleUnit
                        x: 18 * scaleUnit
                        y: (Style.Theme.name==="journal"?0:10) * scaleUnit
                        spacing:(Style.Theme.name==="journal"?0:8)*scaleUnit
                        Style.RuledText {id:spellTitle;style:Style.Theme.name==="journal"&&!spellCard.availability.ready?Text.Outline:Text.Normal;styleColor:Style.Theme.paper;font.family:Style.Theme.headingFont; width: parent.width-68*scaleUnit; height:Style.Theme.name==="journal"?Math.max(1,Math.round(journalMeasuredHeight/(48*scaleUnit)))*48*scaleUnit:76*scaleUnit; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: (modelData.level===0 ? "CANTRIP" : "LVL " + modelData.level) + "   " + modelData.name + (modelData.concentration ? "  ·  C" : ""); color:spellCard.availability.ready ? "#171717" : "#606060"; font.pixelSize: 32 * scaleUnit; font.bold: true }
                        Style.RuledText {id:spellMeta;style:Style.Theme.name==="journal"&&!spellCard.availability.ready?Text.Outline:Text.Normal;styleColor:Style.Theme.paper;font.family:Style.Theme.bodyFont; width: parent.width; elide: Text.ElideRight; text: modelData.time + "   |   " + modelData.range + "   |   " + modelData.duration; font.pixelSize: 24 * scaleUnit }
                        Rectangle {
                            width: parent.width
                            height:(Style.Theme.name==="journal"?48:42)*scaleUnit
                            color:Style.Theme.name==="journal"?"transparent":spellCard.availability.ready ? "#171717" : "#D2D2D2"
                            border.width:Style.Theme.name==="journal"?0:1
                            FontMetrics {id:statusMetrics;font:statusText.font}
                            property rect statusInk:Style.Theme.name==="journal"&&statusMetrics.height>0?statusMetrics.tightBoundingRect(statusText.text):Qt.rect(0,0,0,0)
                            property real labelFrameTop:statusText.y+statusText.journalTranslation+statusText.baselineOffset+statusInk.y-6
                            property real labelFrameHeight:Math.max(24,statusInk.height+12)
                            Style.SketchFrame {visible:Style.Theme.name==="journal";anchors.left:parent.left;anchors.right:parent.right;y:parent.labelFrameTop;height:parent.labelFrameHeight;strokeWidth:1.6}
                            border.color: spellCard.availability.ready ? "#222222" : "#888888"
                            Style.RuledText {id:statusText;horizontalAlignment:Style.Theme.name==="journal"?Text.AlignHCenter:Text.AlignLeft;font.family:Style.Theme.headingFont; style:Style.Theme.name==="journal"&&!spellCard.availability.ready?Text.Outline:Text.Normal;styleColor:Style.Theme.paper;anchors.centerIn: parent; color:Style.Theme.name==="journal"?"#171717":spellCard.availability.ready ? "white" : "#444444"; font.bold:true; font.pixelSize: 22 * scaleUnit; width:parent.width-12*scaleUnit;elide:Text.ElideRight;text: spellCard.availability.label+" · ATK "+app.signed(spellCard.spellNumbers.attack)+" · DC "+spellCard.spellNumbers.dc }
                        }
                        Row {
                            spacing: 12 * scaleUnit
                            UiButton {
                                journalScribble:false
                                label: modelData.casting==="atwill" ? "CAST AT WILL" : modelData.casting==="resource" ? "FREE "+spellCard.availability.freeRemaining+"/"+spellCard.availability.freeMax : modelData.casting==="manual"?"CAST · MANUAL":"PACT ("+spellCard.availability.pactRemaining+")"
                                enabled: spellCard.availability.primaryReady
                                dark: true
                                width: 225 * scaleUnit
                                height:(Style.Theme.name==="journal"?48:69)*scaleUnit
                                fontSize: 23 * scaleUnit
                                onActivated: game.castSpell(index,false)
                            }
                            UiButton {
                                journalScribble:false
                                visible: modelData.casting === "free-or-pact"
                                enabled: spellCard.availability.freeReady
                                label: "FREE "+spellCard.availability.freeRemaining+"/"+spellCard.availability.freeMax
                                width: 225 * scaleUnit
                                height:(Style.Theme.name==="journal"?48:69)*scaleUnit
                                fontSize: 23 * scaleUnit
                                onActivated: game.castSpell(index,true)
                            }
                            UiButton {label:"RITUAL";visible:game.canCastRitual(index);width:130*scaleUnit;height:(Style.Theme.name==="journal"?48:69)*scaleUnit;fontSize:22*scaleUnit;onActivated:game.castRitual(index)}
                            UiButton {
                                journalScribble:false
                                label: "EDIT"
                                width: 100 * scaleUnit; height:(Style.Theme.name==="journal"?48:69)*scaleUnit; fontSize: 23 * scaleUnit
                                onActivated: spellRoot.selectSpell(index)
                            }
                        }
                    }
                }
            }
            }
            Style.RuledText {font.family:Style.Theme.bodyFont; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Availability reflects recorded resources and Pact slot level only, not turn timing, conditions or components. Concentration replaces the reminder; spell effects are not automated." }
            Column {
                parent: app.overlays.editorOverlay.host
                width: app.overlays.editorOverlay.host.width
                visible: spellRoot.editOpen
                spacing:(Style.Theme.name==="journal"?0:16)*scaleUnit
            Row {width:parent.width;spacing:16*scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:spellRoot.editIndex<0?"NEW SPELL":"EDIT SPELL";width:parent.width-336*scaleUnit;height:72*scaleUnit;verticalAlignment:Text.AlignVCenter;font.bold:true;font.pixelSize:33*scaleUnit}
                UiButton {objectName:"newSpellGuideButton";label:"SPELL GUIDE";width:320*scaleUnit;height:(Style.Theme.name==="journal"?48:72)*scaleUnit;fontSize:26*scaleUnit;onActivated:{app.openCatalog("spell","",true)}}
            }

            EditLine { id:spName; objectName:"spellNameField"; width: parent.width; caption:"Spell name"; textScale:scaleUnit }
            Row { spacing: 12 * scaleUnit
                EditLine { id:spLevel; width: 185 * scaleUnit; caption:"Level (0–9)"; textScale:scaleUnit }
                EditLine { id:spTime; width: 345 * scaleUnit; caption:"Casting time"; textScale:scaleUnit }
                EditLine { id:spRange; width: 345 * scaleUnit; caption:"Range"; textScale:scaleUnit }
            }
            EditLine { id:spDuration; width: parent.width; caption:"Duration"; textScale:scaleUnit }
            EditLine { id:spSource; width: parent.width; caption:"Source"; textScale:scaleUnit }
            Row { spacing: 14 * scaleUnit
                EditLine { id:spCasting; width: 570 * scaleUnit; caption:"Casting: manual / pact / atwill / free-or-pact / resource"; textScale:scaleUnit }
                UiButton { id:spConc; property bool selectedValue:false; label:"CONCENTRATION"; selected: false; width: 315*scaleUnit; height:(Style.Theme.name==="journal"?48:78)*scaleUnit; onActivated: selected=!selected }
            }
            Row { spacing:14 * scaleUnit
                UiButton { label:"SAVE SPELL"; dark:true; width:310*scaleUnit; height:(Style.Theme.name==="journal"?48:88)*scaleUnit; onActivated:game.upsertSpell(spellRoot.editIndex,spName.value,Number(spLevel.value),spTime.value,spRange.value,spDuration.value,spSource.value,spCasting.value,spConc.selected) }
                UiButton { label:"REMOVE SELECTED"; width:360*scaleUnit; height:(Style.Theme.name==="journal"?48:88)*scaleUnit; onActivated:{if(spellRoot.editIndex>=0){game.deleteSpell(spellRoot.editIndex);spellRoot.selectSpell(-1)}} }
            }

            }
        }
