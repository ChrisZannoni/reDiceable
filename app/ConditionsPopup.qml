import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"conditionsPopup"
    visible:false
    property var game
    property real scaleUnit:1
    readonly property var conditionState:visible?game.character:({conditions:[],activeConditions:[]})
    signal refreshRequested()
    signal exhaustionRequested()
    function open(){Qt.inputMethod.hide();root.forceActiveFocus();visible=true;refreshRequested()}
    function close(){visible=false;refreshRequested()}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {
        anchors.centerIn:parent;width:1100*root.scaleUnit;height:conditionsBody.implicitHeight+48*root.scaleUnit
        color:Style.Theme.paperFor("#F7F7F2");radius:Style.Theme.radius(12)*root.scaleUnit;border.color:"#171717";border.width:Style.Theme.lineWidth(3)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {id:conditionsBody;x:24*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:20*root.scaleUnit
            Row {width:parent.width;spacing:16*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"CONDITIONS";width:parent.width-392*root.scaleUnit;height:64*root.scaleUnit;font.pixelSize:34*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {label:"UNDO"+(root.game.undoCount?" "+root.game.undoCount:"");enabled:root.game.undoCount>0;width:180*root.scaleUnit;height:64*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.game.undoLastAction();root.refreshRequested()}}
                UiButton {objectName:"conditionsDone";label:"DONE";width:180*root.scaleUnit;height:64*root.scaleUnit;onActivated:root.close()}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Active: "+((root.conditionState.activeConditions||[]).join(", ")||"None");font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:3;elide:Text.ElideRight}
            Grid {objectName:"conditionsGrid";width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:12*root.scaleUnit
                Repeater {model:root.conditionState.conditions||[]
                    UiButton {objectName:"conditionChoice";label:modelData;selected:(root.conditionState.activeConditions||[]).indexOf(modelData)>=0;width:(parent.width-24*root.scaleUnit)/3;height:78*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{if(modelData==="Exhaustion")root.exhaustionRequested();else root.game.toggleCondition(modelData)}}
                }
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Tap to toggle. Changes apply immediately. Exhaustion has a level and applies D20 / Speed penalties automatically. Other markers are reminders; apply their effects manually.";font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap}
        }
    }
}
