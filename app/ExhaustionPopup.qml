import QtQuick
import "style" as Style
Item {
 id:root;objectName:"exhaustionPopup";visible:false
 property var game
 property real scaleUnit:1
 property int level:0
 property bool blocked:false
 signal refreshRequested()
 function open(){level=Number(game.character.exhaustion)||0;blocked=game.character.exhaustionRecoveryBlocked===true;Qt.inputMethod.hide();visible=true;refreshRequested()}
 function close(){visible=false;refreshRequested()}
 MouseArea {anchors.fill:parent;onClicked:root.close()}
 Rectangle {anchors.centerIn:parent;width:1140*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");radius:Style.Theme.radius(12)*root.scaleUnit;border.width:Style.Theme.lineWidth(3)
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
  MouseArea {anchors.fill:parent}
  Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:24*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:"EXHAUSTION · "+root.level;font.bold:true;font.pixelSize:36*root.scaleUnit}
   Row {spacing:12*root.scaleUnit
    Repeater {model:7
     UiButton {objectName:"exhaustionLevel";property int exhaustionLevel:index;label:String(index);selected:root.level===index;width:(body.width-72*root.scaleUnit)/7;height:80*root.scaleUnit;onActivated:root.level=index}
    }
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:29*root.scaleUnit;text:root.level===6?"Level 6 means death. Rest does not revive you. Resolve revival with the GM.":"D20 Tests: −"+(2*root.level)+" · Speed: −"+(5*root.level)+" ft\nThese penalties apply automatically. Damage and raw dice are unchanged."}
   UiButton {label:(root.blocked?"✓ ":"□ ")+"Cause still blocks recovery (food, water, other rule)";selected:root.blocked;width:parent.width;height:78*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.blocked=!root.blocked}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"An eligible Long Rest removes one level. Ranger 10+ Tireless also removes one after a Short Rest. At level 0 the condition ends."}
   Row {spacing:18*root.scaleUnit
    UiButton {objectName:"exhaustionSave";label:"SAVE";dark:true;width:420*root.scaleUnit;height:76*root.scaleUnit;onActivated:if(root.game.setExhaustion(root.level,root.blocked))root.close()}
    UiButton {label:"CANCEL";width:420*root.scaleUnit;height:76*root.scaleUnit;onActivated:root.close()}
   }
  }
 }
}
