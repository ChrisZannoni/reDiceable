import QtQuick
import "FramePaths.js" as FramePaths
Item {
    id:root
    objectName:"journalSketchFrame"
    property bool legacyRectangle:false
    property int variant:FramePaths.allocate()
    readonly property int variantCount:shape==="oval"?FramePaths.ovals.length:FramePaths.rectangles.length
    readonly property int assetIndex:((variant%variantCount)+variantCount)%variantCount
    property string shape:"rectangle"
    property color ink:"#111111"
    property real strokeWidth:2.4
    Canvas {id:pen;anchors.fill:parent
        property bool drawingDirty:true
        function requestDrawing(){drawingDirty=true;requestPaint()}
        onAvailableChanged:if(available)requestDrawing()
        onVisibleChanged:if(visible&&drawingDirty)requestPaint()
        onWidthChanged:requestDrawing()
        onHeightChanged:requestDrawing()
        Connections {target:root;function onLegacyRectangleChanged(){pen.requestDrawing()} function onVariantChanged(){pen.requestDrawing()} function onShapeChanged(){pen.requestDrawing()} function onInkChanged(){pen.requestDrawing()} function onStrokeWidthChanged(){pen.requestDrawing()}}
        onPaint:{
            if(!available||width<8||height<8)return
            drawingDirty=false
            var c=getContext("2d"),w=width,h=height;c.reset();c.clearRect(0,0,w,h);c.strokeStyle=root.ink;c.lineCap="round";c.lineJoin="round";c.lineWidth=root.strokeWidth
            if(root.legacyRectangle&&root.shape!=="oval"){
                c.beginPath();c.moveTo(12,3);c.bezierCurveTo(w*.32,2,w*.72,5,w-4,3);c.lineTo(w-3,h-4);c.bezierCurveTo(w*.72,h-2,w*.3,h-5,4,h-3);c.lineTo(4,10);c.stroke()
                c.lineWidth=.9;c.beginPath();c.moveTo(16,7);c.bezierCurveTo(w*.35,4,w*.7,7,w-7,5);c.moveTo(w-6,9);c.lineTo(w-5,h-7);c.moveTo(w*.8,h-6);c.lineTo(8,h-5);c.stroke()
                return
            }
            var primary=root.shape==="oval"?FramePaths.ovals:FramePaths.rectangles
            var echo=root.shape==="oval"?FramePaths.ovalEchoes:FramePaths.rectangleEchoes
            FramePaths.path(c,primary[root.assetIndex],w,h,root.shape!=="oval")
            c.lineWidth=.9;FramePaths.path(c,echo[root.assetIndex],w,h,root.shape!=="oval")
        }
    }
}
