import QtQuick
Item {
    id:root
    property color ink:"#555555"
    property real bend:1
    property bool strong:false
    property bool doubled:false
    property real strokeWidth:strong?2:1.1
    implicitHeight:8
    Canvas {id:stroke;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:root;function onBendChanged(){stroke.requestPaint()} function onInkChanged(){stroke.requestPaint()} function onStrongChanged(){stroke.requestPaint()} function onDoubledChanged(){stroke.requestPaint()} function onStrokeWidthChanged(){stroke.requestPaint()}}
        onPaint:{if(!available)return;var c=getContext("2d"),w=width,y=height/2;c.reset();c.clearRect(0,0,w,height);c.strokeStyle=root.ink;c.lineWidth=root.strokeWidth;c.beginPath();c.moveTo(1,y);c.bezierCurveTo(w*0.28,y-root.bend,w*0.7,y+root.bend,w-1,y-0.2);c.stroke();if(root.doubled){c.lineWidth=0.8;c.beginPath();c.moveTo(2,y+3);c.quadraticCurveTo(w*0.6,y+2,w-2,y+3);c.stroke()}}
    }
}
