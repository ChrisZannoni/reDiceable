import QtQuick
Item {
    id:root
    property string frameKind:"button"
    property color fillColor:"white"
    property color lineColor:Theme.ink
    property color detailColor:Theme.ink
    Canvas {
        id:frame;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:Theme;function onNameChanged(){frame.requestPaint()}}
        Connections {target:root;function onFrameKindChanged(){frame.requestPaint()} function onFillColorChanged(){frame.requestPaint()} function onLineColorChanged(){frame.requestPaint()} function onDetailColorChanged(){frame.requestPaint()}}
        onPaint:{
            if(!available)return
            var c=getContext("2d"),w=width,h=height,medieval=Theme.name==="medieval",arcane=Theme.name==="arcane"
            c.reset();c.clearRect(0,0,w,h)
            var line=medieval?3:arcane?2:1.5,inset=line/2,cut=Math.min(arcane?12:6,h/5,w/8)
            function bevel(x,y,r,b,k){c.beginPath();c.moveTo(x+k,y);c.lineTo(r-k,y);c.lineTo(r,y+k);c.lineTo(r,b-k);c.lineTo(r-k,b);c.lineTo(x+k,b);c.lineTo(x,b-k);c.lineTo(x,y+k);c.closePath()}
            function scroll(x,y,r,b,k){
                var mid=(y+b)/2,fold=Math.min(4,(b-y)/14)
                c.beginPath();c.moveTo(x+k,y);c.lineTo(r-k,y);c.quadraticCurveTo(r-k,y+k,r,y+k)
                c.lineTo(r-fold,mid-fold*2);c.lineTo(r,mid);c.lineTo(r-fold,mid+fold*2);c.lineTo(r,b-k)
                c.quadraticCurveTo(r-k,b-k,r-k,b);c.lineTo(x+k,b);c.quadraticCurveTo(x+k,b-k,x,b-k)
                c.lineTo(x+fold,mid+fold*2);c.lineTo(x,mid);c.lineTo(x+fold,mid-fold*2);c.lineTo(x,y+k);c.quadraticCurveTo(x+k,y+k,x+k,y);c.closePath()
            }
            function shield(x,y,r,b){var mid=(x+r)/2,shoulder=(r-x)*0.19;c.beginPath();c.moveTo(mid,y);c.lineTo(r-shoulder,y+6);c.quadraticCurveTo(r-shoulder,y+18,r,y+20);c.lineTo(r,y+(b-y)*0.43);c.quadraticCurveTo(r,b-18,mid,b);c.quadraticCurveTo(x,b-18,x,y+(b-y)*0.43);c.lineTo(x,y+20);c.quadraticCurveTo(x+shoulder,y+18,x+shoulder,y+6);c.closePath()}
            if(medieval&&root.frameKind==="shield")shield(inset,inset,w-inset,h-inset)
            else if(medieval)scroll(inset,inset,w-inset,h-inset,Math.min(12,h/5,w/8))
            else if(arcane)bevel(inset,inset,w-inset,h-inset,cut)
            else {var r=3;c.beginPath();c.moveTo(inset+r,inset);c.lineTo(w-inset-r,inset);c.quadraticCurveTo(w-inset,inset,w-inset,inset+r);c.lineTo(w-inset,h-inset-r);c.quadraticCurveTo(w-inset,h-inset,w-inset-r,h-inset);c.lineTo(inset+r,h-inset);c.quadraticCurveTo(inset,h-inset,inset,h-inset-r);c.lineTo(inset,inset+r);c.quadraticCurveTo(inset,inset,inset+r,inset);c.closePath()}
            c.fillStyle=root.fillColor;c.fill();c.strokeStyle=root.lineColor;c.lineWidth=line;c.stroke()
            if(h<48||w<64)return
            c.strokeStyle=root.detailColor;c.lineWidth=1
            if(medieval){
                if(root.frameKind==="shield")shield(6,6,w-6,h-6)
                else scroll(6,6,w-6,h-6,Math.min(8,h/7,w/12))
                c.stroke()
                if(root.frameKind!=="shield"&&h>=64){
                    var k=Math.min(12,h/5,w/8)
                    c.beginPath()
                    for(var side=0;side<2;side++)for(var end=0;end<2;end++){
                        var cx=side?w-k:k,cy=end?h-k:k,d=3
                        c.moveTo(cx,cy-d);c.lineTo(cx+d,cy);c.lineTo(cx,cy+d);c.lineTo(cx-d,cy);c.closePath()
                    }
                    c.fillStyle=root.detailColor;c.fill()
                }
            }
            else if(arcane){
                c.beginPath();c.moveTo(6,Math.min(22,h/2));c.lineTo(6,cut+3);c.lineTo(cut+3,6);c.lineTo(Math.min(26,w/3),6)
                c.moveTo(w-6,h-Math.min(22,h/2));c.lineTo(w-6,h-cut-3);c.lineTo(w-cut-3,h-6);c.lineTo(w-Math.min(26,w/3),h-6);c.stroke()
            }else{
                c.beginPath()
                for(var x=9;x<w-9;x+=12){c.moveTo(x,6);c.lineTo(Math.min(w-9,x+6),6);c.moveTo(x,h-6);c.lineTo(Math.min(w-9,x+6),h-6)}
                for(var y=12;y<h-10;y+=12){c.moveTo(6,y);c.lineTo(6,Math.min(h-10,y+6));c.moveTo(w-6,y);c.lineTo(w-6,Math.min(h-10,y+6))}
                c.stroke()
            }
        }
    }
}
