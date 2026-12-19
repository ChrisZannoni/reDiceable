import QtQuick
import "style" as Style
import "PageCrops.js" as Crops
Rectangle {
    id: reader
    objectName: "fullPageReader"
    visible: false
    color: Style.Theme.paperFor("#F7F7F2")
    property real scaleUnit: 1
    property string libraryDirectory: ""
    property int documentPage: 1
    property string heading: "Rules"
    property string explanation: ""
    property real zoom: 1
    property bool columnMode:false
    readonly property var readingColumns:Crops.columns[documentPage]||[[crop[0],crop[1],crop[2],crop[3],[0,crop[3]]]]
    readonly property var crop: Crops.rectangles[documentPage] || [0,0,1058,1394,1058,1394]
    signal refreshRequested()
    property int requestedPage:1
    readonly property bool opening:openDelay.running||(columnMode?columnView.loading:pageImage.status===Image.Loading)
    Timer {id:openDelay;interval:140;onTriggered:{reader.documentPage=reader.requestedPage;viewport.contentX=0;viewport.contentY=0;columnView.reset();reader.refreshRequested()}}
    function show(page,title,message){requestedPage=Math.max(1,Math.min(364,page));heading=title;explanation=message||"";zoom=1;visible=true;openDelay.restart();refreshRequested()}
    onOpeningChanged:refreshRequested()
    onVisibleChanged:if(!visible)openDelay.stop()
    Rectangle {objectName:"readerOpeningNotice";visible:reader.opening;anchors.centerIn:parent;width:650*reader.scaleUnit;height:120*reader.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(10)*reader.scaleUnit;z:10;Style.RuledText {font.family:Style.Theme.headingFont;anchors.centerIn:parent;text:"OPENING…";font.pixelSize:38*reader.scaleUnit;font.bold:true}}

    function next(){if(columnMode)columnView.next();else if(documentPage<364)documentPage++}
    function previous(){if(columnMode)columnView.previous();else if(documentPage>1)documentPage--}
    function toggleReading(){columnMode=!columnMode;columnView.reset();refreshRequested()}
    onDocumentPageChanged: {viewport.contentX=0;viewport.contentY=0;columnView.reset();refreshRequested()}
    Column {
        id:toolbar
        objectName:"readerToolbar"
        anchors.right:parent.right;anchors.rightMargin:8*reader.scaleUnit
        y:8*reader.scaleUnit;width:116*reader.scaleUnit;spacing:12*reader.scaleUnit
        UiButton {objectName:"readerBack";label:"BACK";width:parent.width;height:78*reader.scaleUnit;fontSize:23*reader.scaleUnit;onActivated:{reader.visible=false;reader.refreshRequested()}}
        UiButton {journalAlignToRules:false;objectName:"readerPrevious";label:"▲ PREV";width:parent.width;height:78*reader.scaleUnit;fontSize:21*reader.scaleUnit;enabled:reader.documentPage>1 || (reader.columnMode&&!columnView.atStart);onActivated:reader.previous()}
        Style.RuledText {font.family:Style.Theme.bodyFont;text:reader.documentPage+" / 364"+(reader.columnMode?"\n"+columnView.position:"");width:parent.width;height:(reader.columnMode?76:40)*reader.scaleUnit;font.pixelSize:20*reader.scaleUnit;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter}
        UiButton {journalAlignToRules:false;objectName:"readerNext";label:"NEXT ▼";width:parent.width;height:78*reader.scaleUnit;fontSize:21*reader.scaleUnit;enabled:reader.documentPage<364 || (reader.columnMode&&!columnView.atEnd);onActivated:reader.next()}
        UiButton {objectName:"readerRead";label:reader.columnMode?"PAGE":"READ";selected:reader.columnMode;width:parent.width;height:78*reader.scaleUnit;fontSize:23*reader.scaleUnit;onActivated:reader.toggleReading()}
        UiButton {enabled:!reader.columnMode;label:"+";width:parent.width;height:78*reader.scaleUnit;fontSize:34*reader.scaleUnit;onActivated:{reader.zoom=Math.min(3,reader.zoom+.25);reader.refreshRequested()}}
        UiButton {enabled:!reader.columnMode;label:"−";width:parent.width;height:78*reader.scaleUnit;fontSize:34*reader.scaleUnit;onActivated:{reader.zoom=Math.max(1,reader.zoom-.25);reader.refreshRequested()}}
        UiButton {objectName:"readerFit";label:"FIT";width:parent.width;height:78*reader.scaleUnit;fontSize:23*reader.scaleUnit;onActivated:{reader.columnMode=false;reader.zoom=1;viewport.contentX=0;viewport.contentY=0;reader.refreshRequested()}}
    }
    Rectangle {
        id:info
        x:8*reader.scaleUnit;y:8*reader.scaleUnit;width:toolbar.x-x-8*reader.scaleUnit
        height:reader.explanation.length?94*reader.scaleUnit:52*reader.scaleUnit
        radius:Style.Theme.radius(10)*reader.scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.color:"#777777";border.width:Style.Theme.lineWidth(1)
        Style.RuledText {font.family:Style.Theme.bodyFont;anchors.fill:parent;anchors.margins:8*reader.scaleUnit;text:reader.heading+(reader.explanation.length?"\n"+reader.explanation:"");font.pixelSize:24*reader.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:3;elide:Text.ElideRight}
    }
    PagedView {
        id:viewport
        externalSwipePagination:reader.zoom<=1
        onSwipePageRequested:function(direction){if(direction>0&&reader.documentPage<364)reader.next();else if(direction<0&&reader.documentPage>1)reader.previous()}
        visible:!reader.columnMode&&!openDelay.running
        objectName:"libraryViewport"
        showControls:false
        anchors {left:parent.left;right:toolbar.left;top:info.bottom;bottom:parent.bottom;leftMargin:4*reader.scaleUnit;rightMargin:8*reader.scaleUnit;topMargin:4*reader.scaleUnit;bottomMargin:4*reader.scaleUnit}
        contentWidth:Math.max(width,pageImage.width)
        contentHeight:pageImage.height
        onPageTurned:reader.refreshRequested()
        Image {
            id:pageImage
            objectName:"libraryPageImage"
            width:Math.min(viewport.width,viewport.availableHeight*reader.crop[2]/reader.crop[3])*reader.zoom
            height:width*reader.crop[3]/reader.crop[2]
            sourceClipRect:Qt.rect(reader.crop[0],reader.crop[1],reader.crop[2],reader.crop[3])
            x:Math.max(0,(viewport.width-width)/2)
            source:reader.visible?"file://"+reader.libraryDirectory+"/p"+("0000"+reader.documentPage).slice(-4)+".png":""
            asynchronous:true;cache:false;fillMode:Image.PreserveAspectFit
            onStatusChanged:if(status===Image.Ready)reader.refreshRequested()
        }
    }
    ColumnReader {
        id:columnView
        visible:reader.columnMode&&!openDelay.running
        anchors.fill:viewport
        scaleUnit:reader.scaleUnit;columns:reader.readingColumns
        assetDirectory:reader.libraryDirectory+"-columns";documentPage:reader.documentPage
        source:reader.visible?"file://"+reader.libraryDirectory+"/p"+("0000"+reader.documentPage).slice(-4)+".png":""
        onRefreshRequested:reader.refreshRequested()
        onNextPageRequested:if(reader.documentPage<364)reader.documentPage++
        onPreviousPageRequested:if(reader.documentPage>1){reader.documentPage--;Qt.callLater(function(){columnView.lastSection()})}
    }
}
