import QtQuick
Canvas {
    id:root
    property bool drawingDirty:true
    function requestDrawing(){drawingDirty=true;requestPaint()}
    property color ink:"#222222"
    property real strength:.48
    onAvailableChanged:if(available)requestDrawing()
    onVisibleChanged:if(visible&&drawingDirty)requestPaint()
    onWidthChanged:requestDrawing()
    onHeightChanged:requestDrawing()
    Connections {target:root;function onInkChanged(){root.requestDrawing()} function onStrengthChanged(){root.requestDrawing()}}
    onPaint:{
        if(!available)return
            drawingDirty=false
        var c=getContext("2d"),w=width,h=height;c.reset();c.clearRect(0,0,w,h);c.strokeStyle=ink;c.globalAlpha=strength;c.lineCap="round";c.lineJoin="round"
        c.save();c.beginPath();c.rect(4,4,Math.max(0,w-8),Math.max(0,h-8));c.clip()
        for(var x=-h;x<w+h;x+=13){var n=Math.abs(Math.floor(x/13)),top=4+(n%3)*2,bottom=h-4-(n%4)*1.5;c.lineWidth=1.6+(n%3)*.7;c.beginPath();c.moveTo(x,bottom);c.bezierCurveTo(x+h*.22,bottom-h*.25,x+h*.52,top+h*.2,x+h*.66,top);c.lineTo(x+h*.71,top+1);c.lineTo(x+6,bottom-2);c.stroke()}
        c.restore();c.globalAlpha=1
    }
}
