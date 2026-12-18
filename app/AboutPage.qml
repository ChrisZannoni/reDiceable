import QtQuick
import "style" as Style
import "AppInfo.js" as AppInfo
Column {
    id:root
    objectName:"aboutPage"
    property var game
    property real scaleUnit:1
    spacing:(Style.Theme.name==="journal"?0:24)*scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;text:"ABOUT";font.pixelSize:38*root.scaleUnit;font.bold:true}
    Rectangle {width:parent.width;height:Style.Theme.name==="journal"?Math.ceil((aboutBody.implicitHeight+48*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:310*root.scaleUnit;color:Style.Theme.card;border.color:"#222";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(10)*root.scaleUnit
        Column {id:aboutBody;anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"reDiceable";height:Style.Theme.name==="journal"?48*root.scaleUnit:implicitHeight;font.pixelSize:48*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;objectName:"appVersion";text:"Version "+AppInfo.version;font.pixelSize:30*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Creator: Chris Stagg";font.pixelSize:32*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Co-Creator: Codex (GPT-6.1 sol)";font.pixelSize:32*root.scaleUnit}
        }
    }
    Row {width:parent.width;spacing:30*root.scaleUnit
        Image {objectName:"githubQr";source:"github-qr.png";width:348*root.scaleUnit;height:348*root.scaleUnit;fillMode:Image.PreserveAspectFit;smooth:false}
        Column {width:parent.width-378*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"GITHUB";font.pixelSize:34*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"github.com/ChrisZannoni/reDiceable";width:parent.width;wrapMode:Text.WrapAnywhere;font.pixelSize:32*root.scaleUnit}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Scan the QR code to open the reDiceable repository.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
        }
    }
}
