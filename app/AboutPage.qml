import QtQuick
import "AppInfo.js" as AppInfo
Column {
    id:root
    objectName:"aboutPage"
    property var game
    property real scaleUnit:1
    spacing:24*scaleUnit
    Text {text:"ABOUT";font.pixelSize:38*root.scaleUnit;font.bold:true}
    Rectangle {width:parent.width;height:310*root.scaleUnit;color:"white";border.color:"#222";border.width:2;radius:10*root.scaleUnit
        Column {anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:20*root.scaleUnit
            Text {text:"reDiceable";font.pixelSize:48*root.scaleUnit;font.bold:true}
            Text {objectName:"appVersion";text:"Version "+AppInfo.version;font.pixelSize:30*root.scaleUnit}
            Text {text:"Creator: Chris Stagg";font.pixelSize:32*root.scaleUnit}
            Text {text:"Co-Creator: Codex (GPT-6.1 sol)";font.pixelSize:32*root.scaleUnit}
        }
    }
    Row {width:parent.width;spacing:30*root.scaleUnit
        Image {objectName:"githubQr";source:"github-qr.png";width:348*root.scaleUnit;height:348*root.scaleUnit;fillMode:Image.PreserveAspectFit;smooth:false}
        Column {width:parent.width-378*root.scaleUnit;spacing:20*root.scaleUnit
            Text {text:"GITHUB";font.pixelSize:34*root.scaleUnit;font.bold:true}
            Text {text:"github.com/ChrisZannoni/reDiceable";width:parent.width;wrapMode:Text.WrapAnywhere;font.pixelSize:32*root.scaleUnit}
            Text {text:"Scan the QR code to open the reDiceable repository.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
        }
    }
}
