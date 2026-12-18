import QtQuick
import "style" as Style

Rectangle {
    id: root
    property string label: "Button"
    property bool dark: false
    property bool selected: false
    property real fontSize: 29
    property bool rollFeedback: false
    property bool loading:false
    property bool acceptsTap:true
    readonly property bool busy: rollFeedback && feedbackTimer.running
    readonly property bool pressedFeedback: root.acceptsTap && (tapArea.pressed || busy)
    readonly property bool inverted: (dark || selected) !== pressedFeedback
    Timer { id: feedbackTimer; interval: 240 }
    signal activated()
    implicitWidth: 200
    implicitHeight: 75
    color: !root.enabled ? "#D5D5D5" : root.inverted ? "#171717" : "#FFFFFF"
    border.color: root.enabled ? "#222222" : "#999999"
    border.width:Style.Theme.lineWidth(2)
    radius:Style.Theme.radius(9)
    Text {font.family:Style.Theme.buttonFont;
        anchors.centerIn: parent
        width: parent.width - 14
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: !root.enabled ? "#666666" : root.inverted ? "#FFFFFF" : "#171717"
        font.pixelSize: root.fontSize
        font.bold: true
        text: root.loading ? "LOADING…" : root.busy ? "ROLLING…" : root.label
    }
    Loader {anchors.fill:parent;active:root.visible&&height>=48&&Style.Theme.name!=="classic"&&Style.Theme.name!=="minimal";sourceComponent:Component {Style.Ornament {ink:root.inverted?Style.Theme.inverseInk:Style.Theme.ink}}}
    MouseArea {
        id: tapArea
        onPressed: if(root.acceptsTap&&root.rollFeedback)feedbackTimer.restart()
        anchors.fill: parent
        enabled: root.enabled&&!root.loading
        onClicked: {
            if(!root.acceptsTap)return
            var owner=root.parent
            while(owner&&typeof owner.beginButtonAction!=="function")owner=owner.parent
            if(owner)owner.beginButtonAction(root)
            if(root.rollFeedback)feedbackTimer.restart()
            root.forceActiveFocus();Qt.inputMethod.hide();root.activated()
            if(owner)owner.endButtonAction(root)
        }
    }
}
