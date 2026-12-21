import QtQuick
import "style" as Style
import "file:/home/root/xovi/exthome/appload/diceleaf/native" as Native
Rectangle {
    id: ink
    property alias strokesJson: renderer.strokesJson
    property alias committedJson: renderer.committedJson
    property alias paths: renderer.paths
    property alias incrementalCommit:renderer.incrementalCommit
    signal strokeCommitted(string json)
    signal strokeAppended(string json)
    signal strokesEdited(string json)
    signal writingStarted()
    color: "white"
    border.width:Style.Theme.lineWidth(2)
    border.color: "#111"
    function inputActive(){return renderer.inputActive()}
    function flushInput(){renderer.flushInput()}
    function clearInk() { renderer.clearInk() }
    function eraseLast() { renderer.eraseLast() }
    Native.NativeInk {
        id: renderer
        objectName: "nativeInkRenderer"
        anchors.fill: parent
        anchors.margins: 5
        onWritingStarted: { ink.writingStarted(); ink.forceActiveFocus(); Qt.inputMethod.hide() }
        onStrokeCommitted: (json) => ink.strokeCommitted(json)
        onStrokeAppended:(json)=>ink.strokeAppended(json)
        onStrokesEdited:(json)=>ink.strokesEdited(json)
        TapHandler {
            acceptedDevices: PointerDevice.TouchScreen
            onTapped: { ink.forceActiveFocus(); Qt.inputMethod.hide() }
        }
    }
}
