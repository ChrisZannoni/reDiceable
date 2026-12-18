import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

TypedNotes {
    property var app:shell
game:app.game;scaleUnit:app.scaleUnit;width:parent.width;viewportHeight:app.pageViewport.height-24*scaleUnit;onRefreshRequested:app.requestFullRefresh()}
