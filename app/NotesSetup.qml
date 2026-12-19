import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"notesSetup"
    visible:false
    property var game
    property real scaleUnit:1
    property bool legacyFound:false
    property string error:""
    readonly property string notebookName:game.nativeNotebookName
    signal opened()
    signal refreshRequested()
    function open(){legacyFound=game.legacyNativeNotebookExists();error="";Qt.inputMethod.hide();root.forceActiveFocus();visible=true;refreshRequested()}
    function close(){visible=false;refreshRequested()}
    function launch(legacy){if(game.openNativeNotes(legacy)){close();opened()}else error=game.lastAction.message||"Please reopen the app and try again."}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {anchors.centerIn:parent;width:1160*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.color:"#222";border.width:Style.Theme.lineWidth(3);radius:Style.Theme.radius(12)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:24*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"SET UP NATIVE NOTES";font.pixelSize:36*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Name this character's notebook:";font.pixelSize:29*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.headingFont;objectName:"notesNotebookName";text:root.notebookName;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:46*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:root.legacyFound?"An earlier shared notebook was found. Open it and rename it to "+root.notebookName+" if those pages belong to this character. Then reopen the app.":"Tap CREATE NOTEBOOK, then name it "+root.notebookName+" in the native dialog. Close the notebook and reopen the app when finished.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Name matching ignores upper/lower case. Each character opens its own notebook. Duplicate character names get a short ID suffix so their notebooks stay separate.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.headingFont;visible:root.error.length>0;text:root.error;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
            UiButton {objectName:"openLegacyNotebook";visible:root.legacyFound;label:"OPEN EXISTING NOTES";width:parent.width;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.launch(true)}
            Row {width:parent.width;spacing:18*root.scaleUnit
                UiButton {objectName:"notesSetupCancel";label:"CANCEL";width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.close()}
                UiButton {objectName:"createNativeNotebook";label:"CREATE NOTEBOOK";dark:true;width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.launch(false)}
            }
        }
    }
}
