import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"hpPopup"
    visible:false
    property var game
    property real scaleUnit:1
    readonly property var health:visible?game.character:({hp:0,maxHP:0,tempHP:0})
    signal refreshRequested()
    signal deathSaveRequested()
    function open(){Qt.inputMethod.hide();root.forceActiveFocus();visible=true;refreshRequested()}
    function close(){visible=false;refreshRequested()}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {
        anchors.centerIn:parent;width:1100*root.scaleUnit;height:610*root.scaleUnit
        color:Style.Theme.paperFor("#F7F7F2");radius:Style.Theme.radius(12)*root.scaleUnit;border.color:"#171717";border.width:Style.Theme.lineWidth(3)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:24*root.scaleUnit
            Row {width:parent.width;spacing:16*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"HIT POINTS";width:parent.width-196*root.scaleUnit;height:64*root.scaleUnit;font.pixelSize:36*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"hpDone";label:"DONE";width:180*root.scaleUnit;height:64*root.scaleUnit;onActivated:root.close()}
            }
            Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;text:root.health.hp+" / "+root.health.maxHP+" HP   ·   TEMP "+root.health.tempHP;font.pixelSize:42*root.scaleUnit;font.bold:true}
            Row {width:parent.width;spacing:12*root.scaleUnit
                Repeater {model:[{t:"−1 HP",v:1},{t:"−5 HP",v:5},{t:"−10 HP",v:10},{t:"+1 HP",v:-1},{t:"+5 HP",v:-5},{t:"+10 HP",v:-10}]
                    UiButton {objectName:"hpAdjustment";property int delta:modelData.v;label:modelData.t;width:(parent.width-60*root.scaleUnit)/6;height:86*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:{if(modelData.v>0)root.game.damage(modelData.v);else root.game.heal(-modelData.v)}}
                }
            }
            Row {width:parent.width;spacing:12*root.scaleUnit
                UiButton {label:"TEMP −1";width:(parent.width-36*root.scaleUnit)/4;height:78*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.changeTempHp(-1)}
                UiButton {label:"TEMP +1";width:(parent.width-36*root.scaleUnit)/4;height:78*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.changeTempHp(1)}
                UiButton {visible:!root.health.genericCharacter||(root.health.features||[]).indexOf("Dark One's Blessing")>=0;label:"BLESSING +5";width:(parent.width-36*root.scaleUnit)/4;height:78*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.game.applyBlessing()}
                UiButton {label:"UNDO"+(root.game.undoCount?" "+root.game.undoCount:"");enabled:root.game.undoCount>0;width:(parent.width-36*root.scaleUnit)/4;height:78*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.game.undoLastAction();root.refreshRequested()}}
            }
            UiButton {objectName:"hpDeathSave";label:"ROLL DEATH SAVING THROW";enabled:root.health.hp===0;width:parent.width;height:70*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.close();root.deathSaveRequested()}}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Changes apply immediately.";font.pixelSize:24*root.scaleUnit;color:"#444444"}
        }
    }
}
