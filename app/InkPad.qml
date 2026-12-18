import QtQuick
import "style" as Style
import "file:/home/root/xovi/exthome/appload/diceleaf/native" as Native
Rectangle {
    id: ink
    property alias strokesJson: renderer.strokesJson
    property alias committedJson: renderer.committedJson
    property alias paths: renderer.paths
    signal strokeCommitted(string json)
    signal writingStarted()
    color: "white"
    border.width:Style.Theme.lineWidth(2)
    border.color: "#111"
    function clearInk() { renderer.clearInk() }
    function eraseLast() { renderer.eraseLast() }
    Native.NativeInk {
        id: renderer
        objectName: "nativeInkRenderer"
        anchors.fill: parent
        anchors.margins: 5
        onWritingStarted: { ink.writingStarted(); ink.forceActiveFocus(); Qt.inputMethod.hide() }
        onStrokeCommitted: (json) => ink.strokeCommitted(json)
        TapHandler {
            acceptedDevices: PointerDevice.TouchScreen
            onTapped: { ink.forceActiveFocus(); Qt.inputMethod.hide() }
        }
    }
}
