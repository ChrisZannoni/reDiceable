import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

TrainingPage {
    property var app:shell
game:app.game;scaleUnit:app.scaleUnit
            onEditRequested:function(kind,title,fields,index){app.overlays.profileEditor.openEditor(kind,title,fields,index)}
            onArmorEditRequested:app.overlays.armorTrainingPopup.open();onProficiencyRequested:app.overlays.proficiencyPopup.open()
        }
