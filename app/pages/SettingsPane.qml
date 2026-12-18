import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."
SettingsPage {
    onThemeRequested:function(theme){app.changeTheme(theme)}
    property var app:shell
    game:app.game;scaleUnit:app.scaleUnit;width:parent.width
}
