import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

BackgroundPage {
    property var app:shell
game:app.game;scaleUnit:app.scaleUnit
            onEditRequested:function(kind,title,fields,index){app.overlays.profileEditor.openEditor(kind,title,fields,index)}
            onDetailsRequested:function(title,body,source,kind,fields,index){app.overlays.profileDetails.show(title,body,source,kind,fields,index)}
        }
