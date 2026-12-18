import QtQuick
import "style" as Style
Row {
    id:root
    property alias value:field.value
    property alias caption:field.caption
    property real textScale:1
    signal submitted()
    function submit(){root.forceActiveFocus();Qt.inputMethod.hide();root.submitted()}
    spacing:12*textScale
    EditLine {id:field;width:Math.max(1,root.width-searchButton.width-root.spacing);textScale:root.textScale;onAccepted:root.submit()}
    UiButton {id:searchButton;objectName:"submitSearch";label:"SEARCH";width:180*root.textScale;height:(Style.Theme.name==="journal"?48:65)*root.textScale;y:field.height-height;fontSize:25*root.textScale;onActivated:root.submit()}
}
