import QtQuick
import "style" as Style
Item {
 id:root;objectName:"savingThrowPopup";visible:false
 property var game
 property real scaleUnit:1
 property int abilityIndex:0
 property int kind:0
 property int mode:0
 readonly property var ability:(game.character.abilities||[])[abilityIndex]||({})
 readonly property bool death:abilityIndex<0
 readonly property int bonus:(death?0:Number(ability.save||0)+Number(game.character.abilitySaveAdjustment||0))+Number(game.character.itemSaveBonus||0)-Number(game.character.exhaustionD20Penalty||0)
 signal refreshRequested()
 function open(index){abilityIndex=index;kind=0;mode=0;visible=true;Qt.inputMethod.hide();refreshRequested()}
 function close(){rollDelay.stop();visible=false;refreshRequested()}
 Timer {id:rollDelay;interval:32;onTriggered:{if(root.death)root.game.rollDeathSavingThrow(root.mode);else root.game.rollSavingThrow(root.abilityIndex,root.mode,root.kind);root.close()}}
 MouseArea {anchors.fill:parent;onClicked:root.close()}
 Rectangle {anchors.centerIn:parent;width:1140*root.scaleUnit;height:body.implicitHeight+48*root.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");radius:Style.Theme.radius(12)*root.scaleUnit;border.width:Style.Theme.lineWidth(3)
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
  MouseArea {anchors.fill:parent}
  Column {id:body;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:24*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:(root.death?"DEATH":root.ability.name||"")+" SAVING THROW · "+(root.bonus>=0?"+":"")+root.bonus;font.pixelSize:36*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;text:"Base "+(root.death?0:Number(root.ability.save||0))+" + other "+(root.death?0:Number(root.game.character.abilitySaveAdjustment||0))+" + items "+Number(root.game.character.itemSaveBonus||0)+" − exhaustion "+Number(root.game.character.exhaustionD20Penalty||0)}
   Row {visible:!root.death;spacing:12*root.scaleUnit
    Repeater {model:["NORMAL","VS SPELL","VS OTHER MAGIC"]
     UiButton {objectName:"saveKindChoice";property int saveKind:index;label:modelData;selected:root.kind===index;width:(body.width-24*root.scaleUnit)/3;height:76*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.kind=index}
    }
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:!root.death;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"Applicable item advantage is automatic for the selected type. Armor penalties and any selected advantage/disadvantage combine; having both cancels them."}
   Row {spacing:12*root.scaleUnit
    Repeater {model:["STANDARD","ADVANTAGE","DISADVANTAGE"]
     UiButton {label:modelData;selected:root.mode===(index===1?1:index===2?-1:0);width:(body.width-24*root.scaleUnit)/3;height:72*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.mode=index===1?1:index===2?-1:0}
    }
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.death;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"The roll includes flat item saving-throw bonuses. Record the outcome using HP / death-save controls. A natural 1 counts as two failures; a natural 20 restores 1 HP."}
   Row {spacing:16*root.scaleUnit
    UiButton {objectName:"savingThrowRoll";label:rollDelay.running?"ROLLING…":"ROLL SAVING THROW";enabled:!rollDelay.running;dark:true;width:680*root.scaleUnit;height:82*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:rollDelay.restart()}
    UiButton {label:"CANCEL";width:360*root.scaleUnit;height:82*root.scaleUnit;onActivated:root.close()}
   }
  }
 }
}
