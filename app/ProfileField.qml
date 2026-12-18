import QtQuick
import "style" as Style
Column {
    id:root
    property string caption:""
    property bool multiline:false
    property real scaleUnit:1
    property alias value:entry.text
    spacing:6*scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;text:root.caption;font.pixelSize:24*root.scaleUnit;font.bold:true;color:"#444";width:parent.width;wrapMode:Text.WordWrap}
    Rectangle {
        width:parent.width;height:(root.multiline?180:70)*root.scaleUnit;color:"white";border.color:"#222";border.width:Style.Theme.lineWidth(2)
        Flickable {
            id:inputViewport;anchors.fill:parent;anchors.margins:10*root.scaleUnit;clip:true;interactive:false
            contentWidth:Math.max(width,entry.contentWidth);contentHeight:Math.max(height,entry.contentHeight)
            TextEdit {font.family:Style.Theme.bodyFont;
                id:entry;width:inputViewport.width;height:Math.max(inputViewport.height,contentHeight)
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
