import QtQuick
import "AppInfo.js" as AppInfo
Column {
    id:root
    objectName:"aboutPage"
    property var game
    property real scaleUnit:1
    property string backupMessage:""
    spacing:24*scaleUnit
    Text {text:"ABOUT / BACKUP";font.pixelSize:38*root.scaleUnit;font.bold:true}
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
    Text {text:"BACKUP & IMPORT";font.pixelSize:33*root.scaleUnit;font.bold:true}
    Text {text:"Active character: "+(root.game.hasCharacter?root.game.character.name:"None yet");width:parent.width;elide:Text.ElideRight;font.pixelSize:29*root.scaleUnit}
    Row {width:parent.width;spacing:18*root.scaleUnit
        UiButton {objectName:"exportCharacterButton";enabled:root.game.hasCharacter;label:"EXPORT CHARACTER";width:(parent.width-18*root.scaleUnit)/2;height:86*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{root.game.exportToFile();root.backupMessage=root.game.lastAction.message||""}}
        UiButton {objectName:"importCharacterButton";label:"IMPORT CHARACTER";width:(parent.width-18*root.scaleUnit)/2;height:86*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{root.game.importFromFile();root.backupMessage=root.game.lastAction.message||""}}
    }
    Text {text:"Export saves the active character to /home/root/diceleaf-export.json. To import, place a reDiceable character file at /home/root/diceleaf-import.json. Import replaces the active character; Undo can restore the previous state.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Text {text:"Characters save automatically on the tablet. Native reMarkable notebooks are managed by reMarkable and are not included in this character export.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Text {objectName:"aboutActionMessage";visible:root.backupMessage.length>0;text:root.backupMessage;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
}
