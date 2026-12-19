import QtQuick
import "style" as Style
Item {
 id:root;objectName:"notebookRenameNotice";visible:false
 property real scaleUnit:1
 property string notebookName:""
 signal refreshRequested()
 function open(name){notebookName=name;Qt.inputMethod.hide();root.forceActiveFocus();visible=true;refreshRequested()}
 function close(){visible=false;refreshRequested()}
 Rectangle {anchors.fill:parent;color:Style.Theme.paperFor("#F7F7F2");opacity:0.94}
 MouseArea {anchors.fill:parent}
 Rectangle {anchors.centerIn:parent;width:1120*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.width:Style.Theme.lineWidth(3);radius:Style.Theme.radius(12)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
  Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:24*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:"CHARACTER NAME SAVED";font.pixelSize:35*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;text:"Please update this character's native notebook name to:";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
   Style.RuledText {font.family:Style.Theme.headingFont;objectName:"renamedNotebookName";text:root.notebookName;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:38*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;text:"This keeps notebook name matching working. Capitalization does not matter. A notebook already linked on this tablet can still open using its saved link.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit}
   UiButton {objectName:"notebookRenameDone";label:"GOT IT";width:parent.width;height:82*root.scaleUnit;onActivated:root.close()}
  }
 }
}
