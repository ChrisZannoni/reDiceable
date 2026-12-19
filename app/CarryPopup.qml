import QtQuick
import "style" as Style
Item {
    id:root
    objectName:"carryPopup"
    visible:false
    property var game
    property real scaleUnit:1
    property bool custom:false
    property bool coins:true
    property string error:""
    signal refreshRequested()
    function open(){var c=game.carrying;multiplier.value=""+c.multiplier;extra.value=""+c.extraWeight;limit.value=""+c.customLimit;custom=c.useCustomLimit;coins=c.includeCoins;error="";visible=true;refreshRequested()}
    function close(){Qt.inputMethod.hide();root.forceActiveFocus();visible=false;refreshRequested()}
    MouseArea {anchors.fill:parent;onClicked:root.close()}
    Rectangle {
        anchors.centerIn:parent;width:1100*root.scaleUnit;height:1040*root.scaleUnit
        color:Style.Theme.paperFor("#F7F7F2");radius:Style.Theme.radius(12)*root.scaleUnit;border.color:"#171717";border.width:Style.Theme.lineWidth(3)*root.scaleUnit
        Style.SketchFrame {objectName:"journalDialogFrame";legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
        MouseArea {anchors.fill:parent;onClicked:{Qt.inputMethod.hide();root.forceActiveFocus()}}
        Column {anchors.fill:parent;anchors.margins:24*root.scaleUnit;spacing:22*root.scaleUnit
            Row {width:parent.width;spacing:16*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:"CARRYING CAPACITY";width:parent.width-196*root.scaleUnit;height:70*root.scaleUnit;font.pixelSize:36*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"carryBack";label:"BACK";width:180*root.scaleUnit;height:70*root.scaleUnit;onActivated:root.close()}
            }
            Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;text:"Carried: "+Number(root.game.carrying.weight).toFixed(2)+" lb · "+(root.game.carrying.encumbered?"Encumbered":"Unencumbered");font.pixelSize:32*root.scaleUnit;font.bold:true;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Items: "+Number(root.game.carrying.gearWeight).toFixed(2)+" lb · Coins: "+Number(root.game.carrying.coinWeight).toFixed(2)+" lb · Extra: "+root.game.carrying.extraWeight+" lb";font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Strength "+root.game.carrying.strength+" × multiplier = carrying limit. Small/Medium normally uses 15 lb per Strength point (SRD p. 178). Adjust for size or set your own limit.";font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap}
            Row {width:parent.width;spacing:18*root.scaleUnit
                EditLine {id:multiplier;objectName:"carryMultiplier";width:(parent.width-36*root.scaleUnit)/3;caption:"lb per STR";textScale:root.scaleUnit}
                EditLine {id:limit;objectName:"carryLimit";width:(parent.width-36*root.scaleUnit)/3;caption:"Custom limit (lb)";textScale:root.scaleUnit}
                EditLine {id:extra;objectName:"carryExtra";width:(parent.width-36*root.scaleUnit)/3;caption:"Extra load (lb)";textScale:root.scaleUnit}
            }
            UiButton {label:root.custom?"CUSTOM LIMIT: ON":"USE STRENGTH × MULTIPLIER";selected:root.custom;width:parent.width;height:78*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.custom=!root.custom}
            UiButton {label:root.coins?"INCLUDE COIN WEIGHT: ON":"INCLUDE COIN WEIGHT: OFF";selected:root.coins;width:parent.width;height:78*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.coins=!root.coins}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:"Limit: "+(root.custom?Number(limit.value):root.game.carrying.strength*Number(multiplier.value))+" lb. Extra load covers things outside your inventory. Coins use 50 coins per pound.";font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;text:root.error;font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap}
            UiButton {objectName:"carrySave";label:"SAVE & DONE";width:parent.width;height:82*root.scaleUnit;dark:true;onActivated:{
                var m=Number(multiplier.value),e=Number(extra.value),l=Number(limit.value)
                if(!isFinite(m)||!isFinite(e)||!isFinite(l)||m<0||e<0||l<0){root.error="Enter non-negative weights and limits.";return}
                root.game.setCarryingSettings(m,e,root.custom,l,root.coins);root.close()
            }}
        }
    }
}
