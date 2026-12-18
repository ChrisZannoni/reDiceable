import QtQuick
import "style" as Style
import QtQuick.Window
import "AppInfo.js" as AppInfo

Rectangle {
    id:entry
    objectName:"reDiceableStartup"
    width:Screen.width;height:Screen.height;color:"white"
    signal close()
    function unloading(){if(application.item)application.item.unloading()}
    Column {
        visible:application.status!==Loader.Ready
        anchors.centerIn:parent;width:parent.width-80;spacing:30
        Image {objectName:"startupLogo";anchors.horizontalCenter:parent.horizontalCenter;source:"icon.png";width:Math.min(420,parent.width*.44);height:width;fillMode:Image.PreserveAspectFit;smooth:true}
        Text {font.family:Style.Theme.headingFont;objectName:"startupBrand";width:parent.width;text:AppInfo.name;horizontalAlignment:Text.AlignHCenter;font.pixelSize:64;font.bold:true}
        Text {font.family:Style.Theme.headingFont;objectName:"startupLoading";width:parent.width;text:application.status===Loader.Error?"Unable to open reDiceable. Please close it and try again.":"LOADING...";horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;font.pixelSize:38;font.bold:true}
    }
    Timer {interval:80;running:true;onTriggered:application.source=Qt.resolvedUrl("Main.qml")}
    Loader {id:application;objectName:"applicationLoader";anchors.fill:parent;asynchronous:true;focus:true;visible:status===Loader.Ready}
    Connections {target:application.item;function onClose(){entry.close()}}
    Rectangle {
        visible:application.status===Loader.Error
        width:300;height:80;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:80
        color:"white";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)
        Text {font.family:Style.Theme.headingFont;anchors.centerIn:parent;text:"BACK";font.pixelSize:30;font.bold:true}
        MouseArea {anchors.fill:parent;onClicked:entry.close()}
    }
}
