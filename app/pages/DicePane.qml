import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

Column {
    property var app:shell
    property var game:app.game
    property var c:app.c
    property real scaleUnit:app.scaleUnit
    property real pad:app.pad

            width: parent.width
            spacing: 24 * scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont; text: "QUICK DICE"; font.bold: true; font.pixelSize: 36 * scaleUnit }
            Grid {
                width: parent.width
                columns: 3
                rowSpacing: 14 * scaleUnit
                columnSpacing: 14 * scaleUnit
                Repeater {
                    model: [4,6,8,10,12,20,100]
                    UiButton {objectName:"quickDie";property int sides:modelData; label: "D" + modelData; width: (parent.width - 28 * scaleUnit)/3; height: (Style.Theme.name==="journal"&&modelData===100?72:120) * scaleUnit; fontSize: 37 * scaleUnit; rollFeedback:true;onActivated: game.rollDie(modelData) }
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont; text: "D20 ROLLS"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Row {
                spacing: 12 * scaleUnit
                UiButton { label: "NORMAL"; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,0) }
                UiButton { label: "ADVANTAGE"; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,1) }
                UiButton { label: "DISADV."; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,-1) }
            }

        }
