import QtQuick
import "style" as Style
import "ReadingOrder.js" as Order
Rectangle {
    id:root
    objectName:"columnReader"
    color:Style.Theme.paperFor("#F7F7F2");clip:true
    property real scaleUnit:1
    property var columns:[]
    property string source:""
    property string assetDirectory:""
    property int documentPage:1
    readonly property real sourceScale:assetDirectory.length?1280/Math.max(1,column[2]):1
    property int columnIndex:0
    property int partIndex:0
    readonly property var column:columns.length?columns[Math.min(columnIndex,columns.length-1)]:[0,0,1,1,[0,1]]
    readonly property real desiredScale:width/Math.max(1,column[2])
    readonly property int screenCount:Math.max(1,Math.ceil(column[3]*desiredScale/Math.max(1,height)-.1))
    readonly property real factor:Math.min(desiredScale,Math.max(1,height)*screenCount/(column[3]+screenCount*24))
    readonly property var parts:Order.sections(column[3],height/Math.max(.01,factor),column[4])
    readonly property var part:parts[Math.min(partIndex,parts.length-1)]
    readonly property bool atStart:columnIndex===0 && partIndex===0
    readonly property bool atEnd:columnIndex===columns.length-1 && partIndex===parts.length-1
    readonly property string position:(columns.length===2?(columnIndex===0?"LEFT":"RIGHT"):"COL "+(columnIndex+1))+" · "+(partIndex+1)+"/"+parts.length
    signal nextPageRequested()
    signal previousPageRequested()
    signal refreshRequested()
    function reset(){columnIndex=0;partIndex=0;refreshRequested()}
    function lastSection(){columnIndex=Math.max(0,columns.length-1);partIndex=parts.length-1;refreshRequested()}
    function next(){
        if(partIndex+1<parts.length)partIndex++
        else if(columnIndex+1<columns.length){columnIndex++;partIndex=0}
        else nextPageRequested()
        refreshRequested()
    }
    function previous(){
        if(partIndex>0)partIndex--
        else if(columnIndex>0){columnIndex--;partIndex=parts.length-1}
        else previousPageRequested()
        refreshRequested()
    }
    onColumnsChanged:reset()
    onHeightChanged:partIndex=0
    onWidthChanged:partIndex=0
    readonly property bool loading:columnImage.status===Image.Loading
    Image {
        id:columnImage
        objectName:"columnPageImage"
        x:Math.max(0,(root.width-width)/2);y:0
        width:root.column[2]*root.factor;height:root.part.height*root.factor
        source:root.visible?(root.assetDirectory.length?"file://"+root.assetDirectory+"/p"+("0000"+root.documentPage).slice(-4)+"-c"+(root.columnIndex+1)+".png":root.source):""
        sourceClipRect:Qt.rect(root.assetDirectory.length?0:root.column[0],(root.assetDirectory.length?0:root.column[1])+root.part.start*root.sourceScale,root.column[2]*root.sourceScale,root.part.height*root.sourceScale)
        asynchronous:true;cache:false;fillMode:Image.PreserveAspectFit
        onStatusChanged:if(status===Image.Ready)root.refreshRequested()
    }
    MouseArea {
        anchors.fill:parent
        property real downX:0
        property real downY:0
        onPressed:function(mouse){downX=mouse.x;downY=mouse.y}
        onReleased:function(mouse){
            var dx=mouse.x-downX,dy=mouse.y-downY
            if(Math.max(Math.abs(dx),Math.abs(dy))>70*root.scaleUnit){
                if(Math.abs(dy)>=Math.abs(dx)?dy<0:dx<0)root.next();else root.previous()
            }
        }
    }
}
