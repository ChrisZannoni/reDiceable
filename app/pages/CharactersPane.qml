import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

CharactersPage {
    property var app:shell
game:app.game;scaleUnit:app.scaleUnit;onCreateRequested:app.overlays.characterCreator.open();onResumeRequested:function(id){app.overlays.characterCreator.perform("resume",[id],null)};onDeleteDraftRequested:function(id,name){app.overlays.deleteCharacterDialog.open(id,name,true)};onAboutRequested:app.openAbout();onSettingsRequested:app.openSettings();onRefreshRequested:app.requestFullRefresh();onDeleteRequested:function(id,name){app.overlays.deleteCharacterDialog.open(id,name)}}
