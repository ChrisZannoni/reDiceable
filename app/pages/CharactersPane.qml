import QtQuick
import QtQuick.Window
import ".."

CharactersPage {
    property var app:shell
game:app.game;scaleUnit:app.scaleUnit;onCreateRequested:app.overlays.characterCreator.open();onAboutRequested:app.openAbout();onSettingsRequested:app.openSettings();onRefreshRequested:app.requestFullRefresh();onDeleteRequested:function(id,name){app.overlays.deleteCharacterDialog.open(id,name)}}
