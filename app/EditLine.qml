import QtQuick
import "style" as Style
Column {
    id: root
    property alias value: entry.text
    signal accepted()
    property string caption: "Field"
    property real textScale: 1
    spacing:Style.Theme.name==="journal"?0:5
    Style.RuledText {font.family:Style.Theme.headingFont; text: root.caption; color: "#444"; font.bold: true; font.pixelSize: 23 * root.textScale }
    Rectangle {
        width: parent.width; height:(Style.Theme.name==="journal"?48:65)*root.textScale; color:Style.Theme.name==="journal"?"transparent":"white"; border.width:Style.Theme.lineWidth(2); border.color: "#282828"
        Loader {anchors.fill:parent;active:Style.Theme.name==="journal";sourceComponent:Component {Style.SketchFrame {shape:"rectangle"}}}
        TextInput {font.family:Style.Theme.bodyFont;
            id: entry
            onAccepted:root.accepted()
            anchors.fill: parent; anchors.margins:(Style.Theme.name==="journal"?2:11)*root.textScale
            color: "#151515"; font.pixelSize: 28 * root.textScale
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true; clip: true
        }
    }
}
