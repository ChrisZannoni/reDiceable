import QtQuick
import "style" as Style
Rectangle {
    id:root
    objectName:"rollDetails"
    visible:false;color:Style.Theme.paperFor("#F7F7F2")
    property var roll:({})
    property string message:""
    property real scaleUnit:1
    signal refreshRequested()
    function open(){visible=true;pages.contentY=0;refreshRequested()}
    Row {id:header;x:24*root.scaleUnit;y:16*root.scaleUnit;spacing:24*root.scaleUnit;height:80*root.scaleUnit
        UiButton {objectName:"rollBack";label:"BACK";width:200*root.scaleUnit;height:parent.height;onActivated:{root.visible=false;root.refreshRequested()}}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"ROLL DETAILS";font.pixelSize:36*root.scaleUnit;font.bold:true;height:parent.height;verticalAlignment:Text.AlignVCenter}
    }
    PagedView {id:pages;anchors{top:header.bottom;bottom:parent.bottom;left:parent.left;right:parent.right;margins:24*root.scaleUnit} contentWidth:width;contentHeight:body.implicitHeight+24*root.scaleUnit;onPageTurned:root.refreshRequested()
        Column {id:body;width:pages.width;spacing:24*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;text:root.roll.manual?"ROLL YOUR OWN":(root.roll.label||"TOTAL")+"  "+(root.roll.total===undefined?"":root.roll.total)+(root.roll.secondary>=0?"    DAMAGE  "+root.roll.secondary:"");font.pixelSize:56*root.scaleUnit;font.bold:true;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:root.roll.manual?"MODIFIER "+(root.roll.modifier>=0?"+":"")+root.roll.modifier+(root.roll.choice?" · "+root.roll.choice:""):root.message;font.pixelSize:32*root.scaleUnit;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.headingFont;text:"DICE  ·  CROSSED OUT = NOT KEPT";font.pixelSize:25*root.scaleUnit;font.bold:true}
            Grid {width:parent.width;columns:8;columnSpacing:20*root.scaleUnit;rowSpacing:24*root.scaleUnit
                Repeater {model:root.roll.dice||[]
                    Item {width:(root.roll.manual?135:115.2)*root.scaleUnit;height:154.8*root.scaleUnit
                        Style.RuledText {font.family:Style.Theme.headingFont;visible:!!root.roll.manual&&index>0;text:"+";width:20*root.scaleUnit;y:45*root.scaleUnit;font.pixelSize:30*root.scaleUnit;font.bold:true}
                        DiceGlyph {x:root.roll.manual?20*root.scaleUnit:0;sides:modelData.sides;value:modelData.value||0;manual:!!root.roll.manual;kept:modelData.kept;unit:1.8*root.scaleUnit}
                    }
                }
            }
        }
    }
}
