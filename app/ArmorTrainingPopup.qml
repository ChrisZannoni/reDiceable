import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"armorTrainingPopup"
    visible:false
    property var game
    property real scaleUnit:1
    signal refreshRequested()
    function open(){visible=true;refreshRequested()}
    function close(){visible=false;refreshRequested()}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {
        anchors.centerIn:parent;width:1000*root.scaleUnit;height:640*root.scaleUnit
        color:Style.Theme.paperFor("#F7F7F2");border.color:"#171717";border.width:Style.Theme.lineWidth(3)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {
            anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:18*root.scaleUnit
            Row {width:parent.width;spacing:12*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"ARMOR TRAINING";width:parent.width-192*root.scaleUnit;height:64*root.scaleUnit;font.pixelSize:34*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"armorTrainingDone";label:"DONE";width:180*root.scaleUnit;height:64*root.scaleUnit;onActivated:root.close()}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Select only the training granted by your class, feats, or DM.";font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap}
            Grid {width:parent.width;columns:2;columnSpacing:16*root.scaleUnit;rowSpacing:16*root.scaleUnit
                Repeater {model:["light","medium","heavy","shield"]
                    UiButton {
                        objectName:"armorTrainingChoice"
                        property string training:modelData
                        property bool trained:!!(root.game.character.armorTraining&&root.game.character.armorTraining[modelData])
                        label:modelData.toUpperCase()+(trained?" ✓":" —");selected:trained
                        width:(parent.width-16*root.scaleUnit)/2;height:86*root.scaleUnit;fontSize:28*root.scaleUnit
                        onActivated:{root.game.setArmorTraining(modelData,!trained);root.refreshRequested()}
                    }
                }
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Changes apply immediately. Without shield training, a shield adds no AC. Armor effects follow SRD pp. 89–92; confirm custom or magical effects with your DM.";font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap}
        }
    }
}
