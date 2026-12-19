import QtQuick
import "FramePaths.js" as FramePaths
Item {
    id:root
    objectName:"journalSketchFrame"
    property int variant:FramePaths.allocate()
    readonly property int assetIndex:((variant%5)+5)%5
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
        Connections {target:root;function onVariantChanged(){pen.requestDrawing()} function onShapeChanged(){pen.requestDrawing()} function onInkChanged(){pen.requestDrawing()} function onStrokeWidthChanged(){pen.requestDrawing()}}
        onPaint:{
            if(!available||width<8||height<8)return
            drawingDirty=false
            var c=getContext("2d"),w=width,h=height;c.reset();c.clearRect(0,0,w,h);c.strokeStyle=root.ink;c.lineCap="round";c.lineJoin="round";c.lineWidth=root.strokeWidth
            var primary=root.shape==="oval"?FramePaths.ovals:FramePaths.rectangles
            var echo=root.shape==="oval"?FramePaths.ovalEchoes:FramePaths.rectangleEchoes
            FramePaths.path(c,primary[root.assetIndex],w,h,root.shape!=="oval")
            c.lineWidth=.9;FramePaths.path(c,echo[root.assetIndex],w,h,root.shape!=="oval")
        }
    }
}
