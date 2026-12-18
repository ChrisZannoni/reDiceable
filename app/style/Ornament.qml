import QtQuick
Item {
    id:root
    property color ink:Theme.ink
    visible:Theme.name!=="classic"&&Theme.name!=="minimal"&&height>=48
    Canvas {
        id:marks;anchors.fill:parent
        onAvailableChanged:if(available)requestPaint()
        onVisibleChanged:if(visible)requestPaint()
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:Theme;function onNameChanged(){marks.requestPaint()}}
        Connections {target:root;function onInkChanged(){marks.requestPaint()}}
        onPaint:{
            if(!available)return
            var ctx=getContext("2d"),w=width,h=height;ctx.reset();ctx.clearRect(0,0,w,h);ctx.strokeStyle=root.ink;ctx.lineWidth=1
            if(Theme.name==="medieval"){
                ctx.beginPath();ctx.moveTo(9,5);ctx.lineTo(w-9,5);ctx.moveTo(9,h-5);ctx.lineTo(w-9,h-5);ctx.stroke()
            }else if(Theme.name==="arcane"){
                ctx.beginPath();ctx.moveTo(w/2,1);ctx.lineTo(w/2+4,5);ctx.lineTo(w/2,9);ctx.lineTo(w/2-4,5);ctx.closePath();ctx.stroke()
            }else if(Theme.name==="journal"){
                ctx.beginPath();for(var x=9;x<w-9;x+=12){ctx.moveTo(x,h-5);ctx.lineTo(Math.min(w-9,x+6),h-5)}ctx.stroke()
            }
        }
    }
}
