import QtQuick
Item {
    id:root
    property bool rules:true
    property bool margins:true
    property bool edge:true
    property real edgeOffset:0
    property real lineOffset:0
    property real lineSpacing:48*width/1404
    Canvas {
        id:paper;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:root;function onRulesChanged(){paper.requestPaint()} function onMarginsChanged(){paper.requestPaint()} function onEdgeChanged(){paper.requestPaint()} function onEdgeOffsetChanged(){paper.requestPaint()} function onLineOffsetChanged(){paper.requestPaint()} function onLineSpacingChanged(){paper.requestPaint()}}
        onPaint:{
            if(!available)return
            var c=getContext("2d");c.reset();c.clearRect(0,0,width,height);c.lineWidth=1;c.strokeStyle="#D8D8D8";c.beginPath()
            if(root.rules)for(var y=((root.lineSpacing-(root.lineOffset%root.lineSpacing))%root.lineSpacing+root.lineSpacing)%root.lineSpacing;y<height;y+=root.lineSpacing){c.moveTo(0,y+0.5);c.lineTo(width,y+0.5)}
            c.stroke();if(root.margins){c.strokeStyle="#B8B8B8";c.beginPath();c.moveTo(19.5,0);c.lineTo(19.5,height);c.moveTo(23.5,0);c.lineTo(23.5,height);c.stroke()}
            if(!root.edge)return
            var cuts=[4,15,7,19,5,12,3,17,8,20,6,14,4,11,18,5]
            function edge(y){var k=Math.floor(y/9),t=(y%9)/9;return cuts[k%cuts.length]*(1-t)+cuts[(k+1)%cuts.length]*t}
            c.beginPath();c.moveTo(width-edge(root.edgeOffset),0)
            for(var py=1;py<=height;py+=2)c.lineTo(width-edge(root.edgeOffset+py),py)
            c.lineTo(width,height);c.lineTo(width,0);c.closePath();c.fillStyle="#E3E3DE";c.fill()
            c.beginPath();c.moveTo(width-edge(root.edgeOffset),0);for(py=1;py<=height;py+=2)c.lineTo(width-edge(root.edgeOffset+py),py);c.strokeStyle="#AAAAA3";c.lineWidth=0.8;c.stroke()
        }
    }
}
