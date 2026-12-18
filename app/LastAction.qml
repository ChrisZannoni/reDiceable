import QtQuick
import "style" as Style
import "DamageDice.js" as DamageDice
Rectangle {
    id:root
    property var roll:({})
    property string message:"Ready"
    property real scaleUnit:1
    readonly property bool rolled:!!(roll.dice && roll.dice.length)
    property int undoCount:0
    signal undoRequested()
    signal detailsRequested()
    radius:Style.Theme.radius(12)*scaleUnit
    color:Style.Theme.paperFor("#F7F7F2");border.color:rolled?"#171717":"#777777";border.width:Style.Theme.name==="minimal"?0:Style.Theme.lineWidth(rolled?3*scaleUnit:1)
    Text {font.family:Style.Theme.buttonFont;
        x:140*root.scaleUnit;y:5*root.scaleUnit;width:root.rolled?summary.x-148*root.scaleUnit:parent.width-148*root.scaleUnit;height:29*root.scaleUnit
        text:!root.rolled?"LATEST ACTION":root.roll.manual?"ROLL YOUR OWN":root.roll.natural===20?"NATURAL 20!":root.roll.natural===1?"NATURAL 1":root.roll.selection?"D20 · KEPT DIE HIGHLIGHTED":"DICE ROLL"
        font.pixelSize:23*root.scaleUnit;font.bold:true;color:"#404040";elide:Text.ElideRight
    }
    Text {font.family:Style.Theme.buttonFont;visible:!root.rolled;x:6*root.scaleUnit;y:44*root.scaleUnit;width:parent.width-12*root.scaleUnit;height:94*root.scaleUnit;text:root.message;lineHeightMode:Style.Theme.name==="journal"?Text.FixedHeight:Text.ProportionalHeight;lineHeight:Style.Theme.name==="journal"?36*root.scaleUnit:1;wrapMode:Text.WordWrap;maximumLineCount:3;elide:Text.ElideRight;color:"#171717";font.pixelSize:30*root.scaleUnit}
    readonly property real separatorWidth:18*scaleUnit
    readonly property real diceAreaWidth:summary.x-16*scaleUnit
    readonly property int diceCapacity:Math.max(1,Math.floor((diceAreaWidth+separatorWidth)/(64*scaleUnit+separatorWidth)))
    readonly property int shownDice:rolled?Math.min(roll.dice.length,roll.dice.length>diceCapacity?Math.max(1,diceCapacity-1):diceCapacity):0
    readonly property var damageGroups: DamageDice.groups(roll.dice)
    readonly property bool typedDamage:damageGroups.some(function(g){return !!g.type})
    Row {
        visible:root.rolled&&root.typedDamage;x:8*root.scaleUnit;y:44*root.scaleUnit;spacing:0
        Repeater {model:DamageDice.preview(root.roll.dice,root.diceAreaWidth,root.scaleUnit)
            Item {
                width:modelData.overflow?44*root.scaleUnit:groupView.width+(index?18*root.scaleUnit:0);height:90*root.scaleUnit
                Text {visible:index>0&&!modelData.overflow;text:"+";font.pixelSize:24*root.scaleUnit;y:20*root.scaleUnit}
                DamageDiceGroup {id:groupView;x:index?18*root.scaleUnit:0;visible:!modelData.overflow;group:modelData;manual:!!root.roll.manual;unit:root.scaleUnit}
                Text {visible:!!modelData.overflow;text:"+"+modelData.overflow;font.pixelSize:24*root.scaleUnit;y:20*root.scaleUnit}
            }
        }
    }
    Row {
        objectName:"rollDiceRow"
        visible:root.rolled&&!root.typedDamage;x:8*root.scaleUnit;y:44*root.scaleUnit;spacing:0
        Repeater {model:root.shownDice
            Item {width:64*root.scaleUnit+(index>0?root.separatorWidth:0);height:86*root.scaleUnit
                Text {font.family:Style.Theme.buttonFont;visible:index>0;x:0;y:20*root.scaleUnit;width:root.separatorWidth;text:root.roll.selection||root.roll.choice?"/":"+";font.pixelSize:25*root.scaleUnit;font.bold:true;horizontalAlignment:Text.AlignHCenter}
                DiceGlyph {x:index>0?root.separatorWidth:0;sides:root.roll.dice[index].sides;value:root.roll.dice[index].value||0;manual:!!root.roll.manual;kept:root.roll.dice[index].kept;unit:root.scaleUnit}
            }
        }
        Text {font.family:Style.Theme.buttonFont;visible:root.rolled&&root.roll.dice.length>root.shownDice;width:56*root.scaleUnit;height:86*root.scaleUnit;text:"+"+(root.rolled?root.roll.dice.length-root.shownDice:0);font.pixelSize:25*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter}
    }
    Rectangle {visible:root.rolled;x:summary.x-8*root.scaleUnit;y:38*root.scaleUnit;width:1*root.scaleUnit;height:98*root.scaleUnit;color:"#555555"}
    Column {
        id:summary
        objectName:"rollSummary"
        visible:root.rolled;x:root.width-width-8*root.scaleUnit;y:6*root.scaleUnit;width:120*root.scaleUnit;spacing:0
        Text {font.family:Style.Theme.buttonFont;objectName:"rollModifier";width:parent.width;height:36*root.scaleUnit;text:(Number(root.roll.modifier||0)>=0?"+":"")+Number(root.roll.modifier||0)+" MOD";font.pixelSize:30*root.scaleUnit;font.bold:true;fontSizeMode:Text.Fit;minimumPixelSize:20*root.scaleUnit;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
        Text {font.family:Style.Theme.buttonFont;objectName:"rollTotal";visible:!root.roll.manual;width:parent.width;height:(root.roll.secondary>=0?52:64)*root.scaleUnit;text:root.roll.total===undefined?"":root.roll.total;font.pixelSize:52*root.scaleUnit;font.bold:true;fontSizeMode:Text.Fit;minimumPixelSize:28*root.scaleUnit;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
        Text {font.family:Style.Theme.buttonFont;visible:!root.roll.manual;width:parent.width;height:20*root.scaleUnit;text:root.roll.label||"TOTAL";font.pixelSize:18*root.scaleUnit;font.bold:true;horizontalAlignment:Text.AlignHCenter}
        Text {font.family:Style.Theme.buttonFont;visible:!root.roll.manual&&root.roll.secondary>=0;width:parent.width;height:20*root.scaleUnit;text:"DMG "+root.roll.secondary;font.pixelSize:18*root.scaleUnit;font.bold:true;horizontalAlignment:Text.AlignHCenter}
        Text {font.family:Style.Theme.buttonFont;visible:!!root.roll.manual;width:parent.width;height:76*root.scaleUnit;text:root.roll.choice||"YOUR\nDICE";font.pixelSize:22*root.scaleUnit;font.bold:true;wrapMode:Text.WordWrap;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
    }
    UiButton {objectName:"undoActionButton";z:5;x:8*root.scaleUnit;y:4*root.scaleUnit;width:120*root.scaleUnit;height:34*root.scaleUnit;fontSize:19*root.scaleUnit;label:"UNDO"+(root.undoCount?" "+root.undoCount:"");enabled:root.undoCount>0;onActivated:root.undoRequested()}
    MouseArea {anchors.fill:parent;enabled:root.rolled;onClicked:function(mouse){if(mouse.x>132*root.scaleUnit||mouse.y>40*root.scaleUnit)root.detailsRequested()}}
}
