import QtQuick
import "style" as Style
Rectangle {
    id:root
    objectName: "pageEditor"
    visible:false;color:Style.Theme.paperFor("#F7F7F2")
    property real scaleUnit:1
    property var owner:null
    property alias host:editorBody
    property string title:"Edit"
    signal refreshRequested()
    signal closed()
    function open(object,caption){if(owner && owner!==object)owner.editOpen=false;owner=object;owner.editOpen=true;title=caption;visible=true;pages.contentY=0;refreshRequested()}
    function close(){Qt.inputMethod.hide();root.forceActiveFocus();if(owner)owner.editOpen=false;visible=false;refreshRequested();closed()}
    Row {id:header;x:16*root.scaleUnit;y:12*root.scaleUnit;width:parent.width-32*root.scaleUnit;height:80*root.scaleUnit;spacing:24*root.scaleUnit
        UiButton {label:"BACK";width:220*root.scaleUnit;height:parent.height;onActivated:root.close()}
        Style.RuledText {font.family:Style.Theme.headingFont;text:root.title;width:parent.width-260*root.scaleUnit;height:parent.height;font.pixelSize:34*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
    }
    PagedView {id:pages;anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:16*root.scaleUnit}
        contentWidth:width;contentHeight:editorBody.implicitHeight+20*root.scaleUnit
        onPageTurned:root.refreshRequested()
        Column {id:editorBody;width:pages.width;spacing:12*root.scaleUnit}
    }
}
