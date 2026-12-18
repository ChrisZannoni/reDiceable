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

            width:parent.width;spacing:(Style.Theme.name==="journal"?0:21)*scaleUnit
            LevelGuide {onLayoutRequested:{app.settlePageLayout();app.requestFullRefresh("action")}
                game:app.game;scaleUnit:app.scaleUnit;width:parent.width
                onRulesRequested:function(page,title){app.overlays.ruleReader.show(page,title,"")}
                onEditCountersRequested:app.overlays.profileEditor.openEditor("resources","Slot & Feature Counters",[{key:"counters",label:"Name | maximum | short or long | used",multiline:true,value:(c.resources||[]).map(function(r){return r.name+" | "+r.max+" | "+r.recharge+" | "+r.used}).join("\n")}],-1)
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:"LEVEL UP & CHARACTER EDITOR";font.pixelSize:34*scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*scaleUnit;text:"Manual upgrades: these controls change your sheet, but do not automatically grant class abilities, new spell slots, or feats. Use your rulebook and DM's decisions."}
            Row {spacing:15*scaleUnit
                UiButton {label:"LEVEL −";width:260*scaleUnit;height:(Style.Theme.name==="journal"?48:90)*scaleUnit;onActivated:game.setLevel(Math.max(1,(c.level||4)-1))}
                Style.RuledText {font.family:Style.Theme.headingFont;text:"LEVEL " + (c.level||4);width:225*scaleUnit;font.pixelSize:36*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {label:"LEVEL +";width:260*scaleUnit;height:(Style.Theme.name==="journal"?48:90)*scaleUnit;onActivated:game.setLevel(Math.min(20,(c.level||4)+1))}
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:"ABILITY SCORES";font.pixelSize:32*scaleUnit;font.bold:true}
            Repeater {model:c.abilities||[]
                Row {spacing:12*scaleUnit
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.name; width:155*scaleUnit;font.pixelSize:29*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    UiButton {label:"−";width:120*scaleUnit;height:(Style.Theme.name==="journal"?48:65)*scaleUnit;onActivated:game.setAbility(index,modelData.score-1)}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.score+" ("+app.signed(modelData.modifier)+")";width:255*scaleUnit;font.pixelSize:30*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    UiButton {label:"+";width:120*scaleUnit;height:(Style.Theme.name==="journal"?48:65)*scaleUnit;onActivated:game.setAbility(index,modelData.score+1)}
                }
            }
            UiButton {objectName:"levelProficiencyButton";label:"PROFICIENCY +"+Number(c.proficiencyBonus||0)+(c.proficiencyOverride?" · OVERRIDE":" · AUTOMATIC")+" · EDIT";width:parent.width;height:(Style.Theme.name==="journal"?48:72)*scaleUnit;fontSize:27*scaleUnit;onActivated:app.overlays.proficiencyPopup.open()}
            UiButton {objectName:"levelSpellcastingButton";label:"SPELLCASTING · ATK "+app.signed(c.spellAttackBonus)+" · DC "+c.spellSaveDC+" · EDIT";width:parent.width;height:(Style.Theme.name==="journal"?48:72)*scaleUnit;fontSize:27*scaleUnit;onActivated:app.overlays.spellcastingPopup.open()}
            Style.RuledText {font.family:Style.Theme.headingFont;text:"STATS · ENTER A VALUE AND SAVE";font.pixelSize:31*scaleUnit;font.bold:true}
            Repeater {
                model:[{k:"maxHP",label:"Max HP"},{k:"armorClass",label:"Armor Class"},{k:"speed",label:"Speed (ft)"},{k:"pactLevel",label:"Pact Slot Level"},{k:"pactMax",label:"Pact Slot Count"}]
                Row {visible:!c.genericCharacter||["pactLevel","pactMax"].indexOf(modelData.k)<0;spacing:15*scaleUnit
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.label;width:430*scaleUnit;font.pixelSize:27*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    EditLine {id:statField;caption:"";width:190*scaleUnit;textScale:scaleUnit;value:""+(c[modelData.k]||0)}
                    UiButton {label:"SAVE";width:195*scaleUnit;height:(Style.Theme.name==="journal"?48:72)*scaleUnit;onActivated:game.setStat(modelData.k,Number(statField.value))}
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:"FEATURES, FEATS & INVOCATIONS";font.pixelSize:31*scaleUnit;font.bold:true}
            Repeater {model:c.features||[]
                Row {spacing:12*scaleUnit
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"• "+modelData;width:710*scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:25*scaleUnit}
                    UiButton {label:"REMOVE";width:175*scaleUnit;height:(Style.Theme.name==="journal"?48:70)*scaleUnit;onActivated:game.removeFeature(index)}
                }
            }
            EditLine {id:featureName;width:parent.width;caption:"New feature / feat / invocation";textScale:scaleUnit}
            UiButton {label:"ADD FEATURE";width:330*scaleUnit;height:(Style.Theme.name==="journal"?48:80)*scaleUnit;dark:true;onActivated:{game.addFeature(featureName.value);featureName.value=""}}
            Style.RuledText {font.family:Style.Theme.headingFont;text:"ADDITIONAL ATTACKS (SPELLS ETC.)";font.pixelSize:31*scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Equipped weapon attacks are edited in INVENTORY, not here.";font.pixelSize:23*scaleUnit;color:"#555"}
            Repeater {model:c.attacks||[]
                Row {spacing:12*scaleUnit
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.name+"  "+modelData.damage;width:590*scaleUnit;elide:Text.ElideRight;font.pixelSize:25*scaleUnit}
                    UiButton {label:"EDIT";width:160*scaleUnit;height:(Style.Theme.name==="journal"?48:67)*scaleUnit;onActivated:{attIndex=index;attName.value=modelData.name;attHit.value=""+modelData.hit;attDamage.value=modelData.damage;attType.value=modelData.type;attExtra.value=modelData.extraDamage||"";attExtraType.value=modelData.extraType||""}}
                }
            }
            property int attIndex:-1
            UiButton {label:"NEW ATTACK";width:260*scaleUnit;height:(Style.Theme.name==="journal"?48:75)*scaleUnit;onActivated:{attIndex=-1;attName.value="";attHit.value="0";attDamage.value="1d6";attType.value="";attExtra.value="";attExtraType.value=""}}
            EditLine {id:attName;width:parent.width;caption:"Attack name";textScale:scaleUnit}
            Row {spacing:12*scaleUnit
                EditLine {id:attHit;width:195*scaleUnit;caption:"To hit";textScale:scaleUnit}
                EditLine {id:attDamage;width:280*scaleUnit;caption:"Damage (1d8+2)";textScale:scaleUnit}
                EditLine {id:attType;width:280*scaleUnit;caption:"Damage type";textScale:scaleUnit}
            }
            EditLine {id:attExtra;width:parent.width;caption:"Extra damage dice (optional)";textScale:scaleUnit}
            EditLine {id:attExtraType;width:parent.width;caption:"Extra damage type (optional, e.g. Cold)";textScale:scaleUnit}
            Row {spacing:12*scaleUnit
                UiButton {label:"SAVE ATTACK";width:300*scaleUnit;height:(Style.Theme.name==="journal"?48:80)*scaleUnit;dark:true;onActivated:game.upsertAttack(attIndex,attName.value,Number(attHit.value),attDamage.value,attType.value,attExtra.value,attExtraType.value)}
                UiButton {label:"REMOVE SELECTED";width:340*scaleUnit;height:(Style.Theme.name==="journal"?48:80)*scaleUnit;onActivated:game.deleteAttack(attIndex)}
            }
        }
