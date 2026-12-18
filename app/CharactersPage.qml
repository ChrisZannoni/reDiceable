import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"charactersPage"
    property var game
    property real scaleUnit:1
    property string switchingId:""
    signal refreshRequested()
    function requestSwitch(id){if(switchingId.length)return;switchingId=id;switchDelay.restart();refreshRequested()}
    Timer {id:switchDelay;interval:180;onTriggered:{if(!root.game.switchCharacter(root.switchingId)){root.switchingId="";root.refreshRequested()}}}
    signal createRequested()
    signal resumeRequested(string draftId)
    signal deleteDraftRequested(string draftId,string draftName)
    signal aboutRequested()
    signal settingsRequested()
    signal deleteRequested(string characterId,string characterName)
    spacing:18*scaleUnit
    Row {width:parent.width;spacing:16*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.headingFont;text:"CHARACTERS";width:parent.width-888*root.scaleUnit;height:76*root.scaleUnit;font.pixelSize:36*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
        UiButton {objectName:"charactersAboutButton";enabled:!root.switchingId.length;label:"ABOUT";width:180*root.scaleUnit;height:76*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.aboutRequested()}
        UiButton {objectName:"charactersSettingsButton";enabled:!root.switchingId.length;label:"SETTINGS / BACKUP";width:320*root.scaleUnit;height:76*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.settingsRequested()}
        UiButton {objectName:"newCharacterButton";enabled:!root.switchingId.length;label:"NEW CHARACTER";dark:true;width:340*root.scaleUnit;height:76*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.createRequested()}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:root.game.characters.length?"Choose a character to continue. Each character keeps its own sheet, inventory, spells and progress.":"Tap NEW CHARACTER to begin, or resume a draft below.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.headingFont;visible:root.game.characterError.length>0;text:root.game.characterError;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
    Grid {objectName:"charactersGrid";width:parent.width;columns:2;columnSpacing:14*root.scaleUnit;rowSpacing:14*root.scaleUnit
        Repeater {model:root.game.characters
            Rectangle {width:(parent.width-14*root.scaleUnit)/2;height:246*root.scaleUnit;color:Style.Theme.name==="journal"?"transparent":modelData.active?Style.Theme.tileFor("#ECECE7"):"white";border.width:Style.Theme.lineWidth(modelData.active?3:2);border.color:"#222";radius:Style.Theme.radius(9)*root.scaleUnit
                UiButton {objectName:"deleteCharacterButton";enabled:!root.switchingId.length;property string characterId:modelData.id;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:12*root.scaleUnit;z:2;label:"DELETE";width:130*root.scaleUnit;height:38*root.scaleUnit;fontSize:20*root.scaleUnit;onActivated:root.deleteRequested(modelData.id,modelData.name)}
                Column {anchors.fill:parent;anchors.margins:16*root.scaleUnit;spacing:10*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;width:parent.width-146*root.scaleUnit;font.pixelSize:32*root.scaleUnit;font.bold:true;elide:Text.ElideRight}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.classLevel+"  ·  "+(modelData.species||"Species not set");width:parent.width;font.pixelSize:25*root.scaleUnit;elide:Text.ElideRight}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"HP "+modelData.hp+" / "+modelData.maxHP;font.pixelSize:27*root.scaleUnit}
                    UiButton {objectName:"switchCharacterButton";property string characterId:modelData.id;label:root.switchingId===modelData.id?"SWITCHING…":modelData.active?"CURRENT CHARACTER":"SWITCH TO CHARACTER";enabled:!root.switchingId.length;selected:modelData.active;width:parent.width;height:70*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.requestSwitch(modelData.id)}
                }
            }
        }
    }
    Style.RuledText {font.family:Style.Theme.headingFont;visible:root.game.creationDrafts.length>0;text:"DRAFT CHARACTERS";font.pixelSize:32*root.scaleUnit;font.bold:true}
    Grid {objectName:"creationDraftsGrid";width:parent.width;columns:2;columnSpacing:14*root.scaleUnit;rowSpacing:14*root.scaleUnit
        Repeater {model:root.game.creationDrafts
            Rectangle {width:(parent.width-14*root.scaleUnit)/2;height:238*root.scaleUnit;color:Style.Theme.card;border.width:Style.Theme.lineWidth(2);border.color:"#222";radius:Style.Theme.radius(9)*root.scaleUnit
                UiButton {objectName:"deleteDraftButton";property string draftId:modelData.id;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:12*root.scaleUnit;label:"DELETE";width:130*root.scaleUnit;height:38*root.scaleUnit;fontSize:20*root.scaleUnit;onActivated:root.deleteDraftRequested(modelData.id,modelData.name)}
                Column {anchors.fill:parent;anchors.margins:16*root.scaleUnit;spacing:10*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;width:parent.width-146*root.scaleUnit;font.pixelSize:32*root.scaleUnit;font.bold:true;elide:Text.ElideRight}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.classLevel+" · DRAFT";width:parent.width;font.pixelSize:25*root.scaleUnit;elide:Text.ElideRight}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Section "+(Number(modelData.step)+1)+" / 10";font.pixelSize:26*root.scaleUnit}
                    UiButton {objectName:"resumeCreationDraftButton";property string draftId:modelData.id;label:"RESUME CREATION";width:parent.width;height:70*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.resumeRequested(modelData.id)}
                }
            }
        }
    }

}
