import QtQuick
import "style" as Style
Column {
    id: root
    property alias value: entry.text
    property string caption: "Field"
    property real textScale: 1
    spacing: 5
    Text {font.family:Style.Theme.headingFont; text: root.caption; color: "#444"; font.bold: true; font.pixelSize: 23 * root.textScale }
    Rectangle {
        width: parent.width; height: 65 * root.textScale; color: "white"; border.width:Style.Theme.lineWidth(2); border.color: "#282828"
        TextInput {font.family:Style.Theme.bodyFont;
            id: entry
            anchors.fill: parent; anchors.margins: 11 * root.textScale
            color: "#151515"; font.pixelSize: 28 * root.textScale
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true; clip: true
        }
    }
}
