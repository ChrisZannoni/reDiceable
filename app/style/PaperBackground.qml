import QtQuick
Item {
    id:root
    property real lineOffset:0
    property real lineSpacing:Math.max(28,width*0.027)
    Canvas {
        id:paper;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:root;function onLineOffsetChanged(){paper.requestPaint()} function onLineSpacingChanged(){paper.requestPaint()}}
        onPaint:{
            if(!available)return
            var c=getContext("2d");c.reset();c.clearRect(0,0,width,height);c.lineWidth=1;c.strokeStyle="#D8D8D8";c.beginPath()
            for(var y=root.lineSpacing-(root.lineOffset%root.lineSpacing);y<height;y+=root.lineSpacing){c.moveTo(0,y+0.5);c.lineTo(width,y+0.5)}
            c.stroke();c.strokeStyle="#B8B8B8";c.beginPath();c.moveTo(19.5,0);c.lineTo(19.5,height);c.moveTo(23.5,0);c.lineTo(23.5,height);c.stroke()
        }
    }
}
