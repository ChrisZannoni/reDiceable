import QtQuick
import "style" as Style
Item {
    id:root;objectName:"addEntryPopup";visible:false
    property real scaleUnit:1
    property string kind:"spell"
    property var owner:null
    signal libraryRequested(string kind)
    signal newRequested(string kind,var owner)
    signal refreshRequested()
    function open(type,target){kind=type;owner=target;visible=true;root.forceActiveFocus();Qt.inputMethod.hide();refreshRequested()}
    function close(){if(!visible){owner=null;return}visible=false;owner=null;Qt.inputMethod.hide();root.forceActiveFocus();refreshRequested()}
    Rectangle {anchors.fill:parent;color:Style.Theme.paperFor("#F7F7F2");opacity:0.94}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {anchors.centerIn:parent;width:820*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.width:Style.Theme.lineWidth(3);border.color:"#222";radius:Style.Theme.radius(12)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:20*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:root.kind==="spell"?"ADD SPELL":"ADD INVENTORY ITEM";font.pixelSize:35*root.scaleUnit;font.bold:true}
            UiButton {objectName:"addEntryLibrary";label:"ADD FROM LIBRARY";width:parent.width;height:88*root.scaleUnit;onActivated:{var type=root.kind;root.close();root.libraryRequested(type)}}
            UiButton {objectName:"addEntryNew";label:root.kind==="spell"?"NEW SPELL":"NEW ITEM";width:parent.width;height:88*root.scaleUnit;onActivated:{var type=root.kind,target=root.owner;root.close();root.newRequested(type,target)}}
            UiButton {objectName:"addEntryCancel";label:"CANCEL";width:parent.width;height:76*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.close()}
        }
    }
}
