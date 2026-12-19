import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"deleteCharacterDialog"
    visible:false
    property var game
    property real scaleUnit:1
    property string characterId:""
    property string characterName:""
    property string error:""
    property bool deletingDraft:false
    signal refreshRequested()
    function open(id,name,isDraft){deletingDraft=!!isDraft;characterId=id;characterName=name;confirmation.value="";error="";visible=true;root.forceActiveFocus();Qt.inputMethod.hide();refreshRequested()}
    function close(){Qt.inputMethod.hide();root.forceActiveFocus();visible=false;confirmation.value="";characterId="";error="";refreshRequested()}
    function confirm(){if(confirmation.value.trim()!=="delete")return;if(deletingDraft?game.deleteCreationDraft(characterId,confirmation.value):game.deleteCharacter(characterId,confirmation.value)){close()}else{error=game.characterError;refreshRequested()}}
    Rectangle {anchors.fill:parent;color:Style.Theme.paperFor("#F7F7F2");opacity:0.94}
    MouseArea {anchors.fill:parent}
    Rectangle {anchors.centerIn:parent;width:1120*root.scaleUnit;height:body.implicitHeight+56*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.width:Style.Theme.lineWidth(3);border.color:"#222";radius:Style.Theme.radius(12)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        Column {id:body;x:28*root.scaleUnit;y:28*root.scaleUnit;width:parent.width-56*root.scaleUnit;spacing:24*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:root.deletingDraft?"DELETE DRAFT?":"DELETE CHARACTER?";font.pixelSize:36*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.headingFont;objectName:"deleteCharacterName";text:root.characterName;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:38*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:root.deletingDraft?"Remove this unfinished creation draft. A local recovery copy is kept.":"Remove this character and its app progress from the character list. A local recovery copy is kept. Native reMarkable notebooks are kept.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
            EditLine {id:confirmation;objectName:"deleteCharacterConfirmation";caption:"Type delete to confirm";width:parent.width;textScale:root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.headingFont;visible:root.error.length>0;text:root.error;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
            Row {width:parent.width;spacing:18*root.scaleUnit
                UiButton {objectName:"cancelCharacterDeletion";label:"CANCEL";width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;onActivated:root.close()}
                UiButton {objectName:"confirmCharacterDeletion";label:root.deletingDraft?"DELETE DRAFT":"DELETE CHARACTER";dark:true;enabled:confirmation.value.trim()==="delete";width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.confirm()}
            }
        }
    }
}
