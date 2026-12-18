import QtQuick
import "style" as Style
Item {
    id:die
    property int sides:20
    property int value:1
    property bool kept:true
    property bool manual:false
    readonly property bool naturalExtreme:!manual && sides===20 && (value===1 || value===20)
    property real unit:1
    width:64*unit;height:86*unit
    Canvas {
        id:face
        function repaintWhenReady(){if(available&&visible&&width>0&&height>0)requestPaint()}
        onAvailableChanged:repaintWhenReady()
        onVisibleChanged:repaintWhenReady()
        onWidthChanged:repaintWhenReady()
        onHeightChanged:repaintWhenReady()
        Component.onCompleted:Qt.callLater(repaintWhenReady)
        opacity:die.kept?1:0.35
        width:64*die.unit;height:64*die.unit;anchors.horizontalCenter:parent.horizontalCenter
        onPaint:{
            var c=getContext("2d"),w=width,h=height
            c.clearRect(0,0,w,h);c.strokeStyle="#171717";c.fillStyle=die.naturalExtreme?"#171717":"#FFFFFF";c.lineWidth=2*die.unit
            c.beginPath()
            if(die.sides===6){c.rect(w*.08,h*.08,w*.84,h*.84)}
            else if(die.sides===4){c.moveTo(w*.5,h*.04);c.lineTo(w*.96,h*.92);c.lineTo(w*.04,h*.92);c.closePath()}
            else if(die.sides===8||die.sides===10){c.moveTo(w*.5,h*.02);c.lineTo(w*.96,h*.5);c.lineTo(w*.5,h*.98);c.lineTo(w*.04,h*.5);c.closePath()}
            else {c.moveTo(w*.5,h*.02);c.lineTo(w*.94,h*.25);c.lineTo(w*.94,h*.75);c.lineTo(w*.5,h*.98);c.lineTo(w*.06,h*.75);c.lineTo(w*.06,h*.25);c.closePath()}
            c.fill();c.stroke()
            if(die.sides>=12){c.strokeStyle=die.naturalExtreme?"#FFFFFF":"#171717";c.lineWidth=1*die.unit;c.beginPath();c.moveTo(w*.5,h*.02);c.lineTo(w*.18,h*.78);c.lineTo(w*.82,h*.78);c.closePath();c.stroke()}
        }
        Text {font.family:Style.Theme.buttonFont;anchors.centerIn:parent;anchors.verticalCenterOffset:die.sides===4?8*die.unit:0;text:die.manual?"?":die.value;font.pixelSize:29*die.unit;font.bold:true;color:die.naturalExtreme?"white":"#171717";style:Text.Outline;styleColor:die.naturalExtreme?"#171717":"white"}
        Rectangle {visible:!die.kept;anchors.centerIn:parent;width:parent.width;height:2*die.unit;rotation:-35;color:die.naturalExtreme?"white":"#171717"}
        Connections {target:die;function onSidesChanged(){face.requestPaint()} function onNaturalExtremeChanged(){face.requestPaint()}}
    }
    Text {font.family:Style.Theme.buttonFont;anchors.bottom:parent.bottom;width:parent.width;text:"d"+die.sides;font.pixelSize:18*die.unit;font.bold:true;horizontalAlignment:Text.AlignHCenter;color:"#000000"}
}
