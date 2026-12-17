import QtQuick
import QtQuick.Window

Rectangle {
    id:entry
    objectName:"reDiceableStartup"
    width:Screen.width;height:Screen.height;color:"#F7F7F2"
    signal close()
    function unloading(){if(application.item)application.item.unloading()}
    Text {
        visible:application.status!==Loader.Ready
        anchors.centerIn:parent;width:parent.width-80
        text:application.status===Loader.Error?"Unable to open reDiceable. Please close it and try again.":"OPENING reDiceable…"
        horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;font.pixelSize:38;font.bold:true
    }
    Timer {interval:80;running:true;onTriggered:application.source=Qt.resolvedUrl("Main.qml")}
    Loader {id:application;objectName:"applicationLoader";anchors.fill:parent;asynchronous:true;focus:true;visible:status===Loader.Ready}
    Connections {target:application.item;function onClose(){entry.close()}}
    Rectangle {
        visible:application.status===Loader.Error
        width:300;height:80;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:80
        color:"white";border.width:2;radius:8
        Text {anchors.centerIn:parent;text:"BACK";font.pixelSize:30;font.bold:true}
        MouseArea {anchors.fill:parent;onClicked:entry.close()}
    }
}
