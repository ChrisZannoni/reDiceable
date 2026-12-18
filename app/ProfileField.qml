import QtQuick
import "style" as Style
import "style/JournalLayout.js" as JournalLayout
Column {
    id:root
    property string caption:""
    property bool multiline:false
    property real scaleUnit:1
    property alias value:entry.text
    spacing:(Style.Theme.name==="journal"?0:6)*scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;text:root.caption;font.pixelSize:24*root.scaleUnit;font.bold:true;color:"#444";width:parent.width;wrapMode:Text.WordWrap}
    Rectangle {
        id:fieldPaper;readonly property var journalPaper:JournalLayout.paperFor(fieldPaper);objectName:"profileFieldPaper";width:parent.width;height:(Style.Theme.name==="journal"?(root.multiline?192:48):(root.multiline?180:70))*root.scaleUnit;color:Style.Theme.name==="journal"?"transparent":"white";border.color:"#222";border.width:Style.Theme.lineWidth(2)
        Style.SketchFrame {visible:Style.Theme.name==="journal";anchors.fill:parent}
        Flickable {
            id:inputViewport;anchors.fill:parent;anchors.margins:(Style.Theme.name==="journal"?0:10)*root.scaleUnit;anchors.leftMargin:10*root.scaleUnit;anchors.rightMargin:10*root.scaleUnit;clip:true;interactive:false
            contentWidth:Math.max(width,entry.contentWidth);contentHeight:Math.max(height,entry.contentHeight)
            TextEdit {font.family:Style.Theme.bodyFont;
                id:entry;objectName:"profileFieldEntry";
                transform:Translate {y:Style.Theme.name==="journal"?JournalLayout.baseline(fieldPaper,fieldPaper.journalPaper,40*root.scaleUnit)-inputViewport.y-entry.baselineOffset:0}
                width:inputViewport.width;height:Math.max(inputViewport.height,contentHeight)
                font.pixelSize:28*root.scaleUnit;color:"#171717";wrapMode:root.multiline?TextEdit.WordWrap:TextEdit.NoWrap;selectByMouse:true
                onCursorRectangleChanged:{
                    if(cursorRectangle.y<inputViewport.contentY)inputViewport.contentY=cursorRectangle.y
                    else if(cursorRectangle.y+cursorRectangle.height>inputViewport.contentY+inputViewport.height)inputViewport.contentY=cursorRectangle.y+cursorRectangle.height-inputViewport.height
                    if(cursorRectangle.x<inputViewport.contentX)inputViewport.contentX=cursorRectangle.x
                    else if(cursorRectangle.x>inputViewport.contentX+inputViewport.width-8)inputViewport.contentX=cursorRectangle.x-inputViewport.width+8
                }
            }
        }
    }
}
