import QtQuick
Item {
    id:root
    property real edgeOffset:0
    property real lineOffset:0
    property real lineSpacing:48*width/1404
    Canvas {
        id:paper;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:root;function onEdgeOffsetChanged(){paper.requestPaint()} function onLineOffsetChanged(){paper.requestPaint()} function onLineSpacingChanged(){paper.requestPaint()}}
        onPaint:{
            if(!available)return
            var c=getContext("2d");c.reset();c.clearRect(0,0,width,height);c.lineWidth=1;c.strokeStyle="#D8D8D8";c.beginPath()
            for(var y=((root.lineSpacing-(root.lineOffset%root.lineSpacing))%root.lineSpacing+root.lineSpacing)%root.lineSpacing;y<height;y+=root.lineSpacing){c.moveTo(0,y+0.5);c.lineTo(width,y+0.5)}
            c.stroke();c.strokeStyle="#B8B8B8";c.beginPath();c.moveTo(19.5,0);c.lineTo(19.5,height);c.moveTo(23.5,0);c.lineTo(23.5,height);c.stroke()
            var cuts=[7,10,6,12,8,11,5,9,7,13,8,6]
            function edge(y){var k=Math.floor(y/17),t=(y%17)/17;return cuts[k%cuts.length]*(1-t)+cuts[(k+1)%cuts.length]*t}
            c.beginPath();c.moveTo(width-edge(root.edgeOffset),0)
            for(var py=1;py<=height;py+=4)c.lineTo(width-edge(root.edgeOffset+py),py)
            c.lineTo(width,height);c.lineTo(width,0);c.closePath();c.fillStyle="#E3E3DE";c.fill()
            c.beginPath();c.moveTo(width-edge(root.edgeOffset),0);for(py=1;py<=height;py+=4)c.lineTo(width-edge(root.edgeOffset+py),py);c.strokeStyle="#AAAAA3";c.lineWidth=0.8;c.stroke()
        }
    }
}
