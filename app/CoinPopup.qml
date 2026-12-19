import QtQuick
import "style" as Style
Item {
    id: root
    objectName: "coinPopup"
    visible: false
    property var game
    property real scaleUnit: 1
    property string denomination: "GP"
    signal refreshRequested()
    function open(coin) { denomination=coin; visible=true; refreshRequested() }
    function close() { visible=false; refreshRequested() }
    MouseArea { anchors.fill:parent; onClicked:root.close() }
    Rectangle {
        anchors.centerIn:parent;width:1100*root.scaleUnit;height:470*root.scaleUnit
        color:Style.Theme.paperFor("#F7F7F2");border.color:"#171717";border.width:Style.Theme.lineWidth(3)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent}
        Column {
            anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:20*root.scaleUnit
            Row {width:parent.width;spacing:12*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"COINS";width:parent.width-192*root.scaleUnit;height:64*root.scaleUnit;font.bold:true;font.pixelSize:34*root.scaleUnit;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"coinDone";label:"DONE";width:180*root.scaleUnit;height:64*root.scaleUnit;onActivated:root.close()}
            }
            Row {width:parent.width;spacing:10*root.scaleUnit
                Repeater {model:["CP","SP","EP","GP","PP"]
                    UiButton {label:modelData+"  "+(root.game.currency[modelData]||0);width:(parent.width-40*root.scaleUnit)/5;height:76*root.scaleUnit;fontSize:26*root.scaleUnit;selected:root.denomination===modelData;onActivated:{root.denomination=modelData;root.refreshRequested()}}
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:"CHANGE "+root.denomination;font.bold:true;font.pixelSize:28*root.scaleUnit}
            Grid {width:parent.width;columns:4;columnSpacing:12*root.scaleUnit;rowSpacing:12*root.scaleUnit
                Repeater {model:[-100,-10,-5,-1,100,10,5,1]
                    UiButton {objectName:"coinAdjustment";property int delta:modelData;label:(modelData>0?"+":"")+modelData;width:(parent.width-36*root.scaleUnit)/4;height:80*root.scaleUnit;fontSize:30*root.scaleUnit;onActivated:root.game.adjustCurrency(root.denomination,modelData)}
                }
            }
        }
    }
}
