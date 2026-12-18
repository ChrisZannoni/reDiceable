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
        property bool drawingDirty:true
        function requestDrawing(){drawingDirty=true;requestPaint()}
        onAvailableChanged:if(available)requestDrawing()
        onVisibleChanged:if(visible&&drawingDirty)requestPaint()
        onWidthChanged:requestDrawing()
        onHeightChanged:requestDrawing()
        Connections {target:root;function onRulesChanged(){paper.requestDrawing()} function onMarginsChanged(){paper.requestDrawing()} function onEdgeChanged(){paper.requestDrawing()} function onEdgeOffsetChanged(){paper.requestDrawing()} function onLineOffsetChanged(){paper.requestDrawing()} function onLineSpacingChanged(){paper.requestDrawing()}}
        onPaint:{
            if(!available)return
            drawingDirty=false
            var c=getContext("2d");c.reset();c.clearRect(0,0,width,height);c.lineWidth=1;c.strokeStyle="#D8D8D8";c.beginPath()
            if(root.rules)for(var y=((root.lineSpacing-(root.lineOffset%root.lineSpacing))%root.lineSpacing+root.lineSpacing)%root.lineSpacing;y<height;y+=root.lineSpacing){c.moveTo(0,y+0.5);c.lineTo(width,y+0.5)}
            c.stroke();if(root.margins){c.strokeStyle="#B8B8B8";c.beginPath();c.moveTo(19.5,0);c.lineTo(19.5,height);c.moveTo(23.5,0);c.lineTo(23.5,height);c.stroke()}
            if(!root.edge)return
            // Long irregular worn contours, occasional tears and folded paper fibres.
            // Original drawing inspired by worn paper; no stock image is embedded.
            var unit=Math.max(.5,width/1404)
            function corner(y){return Math.exp(-y/(75*unit))+Math.exp(-(height-y)/(110*unit))}
            function wear(y){var t=(y+root.edgeOffset)/unit;return unit*(9+2.2*Math.sin(t*.019)+1.8*Math.sin(t*.047)+.8*Math.sin(t*.173)+7*Math.pow(Math.max(0,Math.sin(t*.0071+.7)),18)+21*corner(y))}
            c.beginPath();c.moveTo(width-wear(0),0)
            for(var py=2;py<=height+2;py+=2)c.lineTo(width-wear(py),py)
            c.lineTo(width,height);c.lineTo(width,0);c.closePath();c.fillStyle="#D9D8D1";c.fill()
            // Exposed sheets fan out in the rounded, worn corners.
            for(var layer=4;layer>=0;layer--){
                c.beginPath();for(py=0;py<=height;py+=2){var spread=(1+corner(py)*1.5)*layer*1.65*unit,px=width-wear(py)+spread+Math.sin(py*.031+layer)*.55*unit;if(py===0)c.moveTo(px,py);else c.lineTo(px,py)}
                c.strokeStyle=layer===0?"#8C8B82":layer%2?"#AFAEA3":"#F0EFE7";c.lineWidth=layer===0?.9:.8;c.stroke()
            }
            // Small folded corners expose a different sheet beneath the top page.
            for(var end=0;end<2;end++){
                var cy=end?height:0,sign=end?-1:1,fold=unit*(end?34:23)
                c.beginPath();c.moveTo(width-wear(cy),cy);c.quadraticCurveTo(width-fold*.55,cy+sign*fold*.3,width-wear(cy+sign*fold),cy+sign*fold);c.quadraticCurveTo(width-fold*1.05,cy+sign*fold*.38,width-wear(cy),cy);c.fillStyle="#E1E0D6";c.fill();c.strokeStyle="#AAA99D";c.lineWidth=.6;c.stroke()
            }
            // Sparse short creases and small edge splits, rather than repeated teeth.
            for(var mark=57*unit;mark<height;mark+=(71+29*Math.sin(mark*.031))*unit){
                var x=width-wear(mark),length=(4+5*Math.abs(Math.sin(mark*.013)))*unit
                c.beginPath();c.moveTo(x,mark);c.bezierCurveTo(x-length*.4,mark+3*unit,x-length,mark+7*unit,x-length*.8,mark+13*unit);c.strokeStyle="#AAA99F";c.lineWidth=.6;c.stroke()
            }
        }
    }
}
