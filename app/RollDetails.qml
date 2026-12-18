import QtQuick
import "style" as Style
import "DamageDice.js" as DamageDice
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
            Column {width:parent.width;spacing:20*root.scaleUnit
                Repeater {model:DamageDice.groups(root.roll.dice)
                    Column {width:body.width;spacing:10*root.scaleUnit
                        Row {spacing:12*root.scaleUnit
                            DamageSymbol {visible:!!modelData.type;damageType:modelData.type;width:32*root.scaleUnit;height:width}
                            Style.RuledText {text:modelData.type||"Dice";font.pixelSize:28*root.scaleUnit}
                        }
                        Flow {width:parent.width;spacing:12*root.scaleUnit
                            Repeater {model:modelData.dice
                                DiceGlyph {sides:modelData.sides;value:modelData.value||0;manual:!!root.roll.manual;kept:modelData.kept;unit:1.8*root.scaleUnit}
                            }
                        }
                    }
                }
            }
        }
    }
}
