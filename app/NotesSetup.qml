import QtQuick
Item {
    id:root
    objectName:"notesSetup"
    visible:false
    property var game
    property real scaleUnit:1
    property bool legacyFound:false
    property string error:""
    signal opened()
    signal refreshRequested()
    function open(){legacyFound=game.legacyNativeNotebookExists();error="";Qt.inputMethod.hide();root.forceActiveFocus();visible=true;refreshRequested()}
    function close(){visible=false;refreshRequested()}
    function launch(legacy){if(game.openNativeNotes(legacy)){close();opened()}else error=game.lastAction.message||"Please reopen the app and try again."}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {anchors.centerIn:parent;width:1160*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:"#F7F7F2";border.color:"#222";border.width:3;radius:12*root.scaleUnit
        MouseArea {anchors.fill:parent}
        Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:24*root.scaleUnit
            Text {text:"SET UP NATIVE NOTES";font.pixelSize:36*root.scaleUnit;font.bold:true}
            Text {text:"Name your notebook exactly:";font.pixelSize:29*root.scaleUnit}
            Text {objectName:"notesNotebookName";text:"reDiceable";font.pixelSize:54*root.scaleUnit;font.bold:true}
            Text {text:root.legacyFound?"Your earlier Diceleaf Notes notebook was found. Open it and rename it to reDiceable to keep using your existing pages. Then reopen the app.":"Tap CREATE NOTEBOOK, then enter reDiceable as its name in the native notebook dialog. Close the notebook and reopen the app when finished.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
            Text {text:"The app checks for this notebook each time you tap NOTES. Once it exists, it opens directly and this prompt is skipped.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit}
            Text {visible:root.error.length>0;text:root.error;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
            UiButton {objectName:"openLegacyNotebook";visible:root.legacyFound;label:"OPEN EXISTING NOTES";width:parent.width;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.launch(true)}
            Row {width:parent.width;spacing:18*root.scaleUnit
                UiButton {objectName:"notesSetupCancel";label:"CANCEL";width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.close()}
                UiButton {objectName:"createNativeNotebook";label:"CREATE NOTEBOOK";dark:true;width:(parent.width-18*root.scaleUnit)/2;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.launch(false)}
            }
        }
    }
}
