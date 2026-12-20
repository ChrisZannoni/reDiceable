import QtQuick
import "style" as Style
import "style/JournalLayout.js" as JournalLayout

Rectangle {
    id: root
    readonly property var enclosingJournalPaper:JournalLayout.paperFor(root)
    property bool journalSurface:enclosingJournalPaper===null
    property real journalLineSpacing:enclosingJournalPaper?enclosingJournalPaper.journalLineSpacing:Math.max(1,48*width/1404)
    property real journalGridOrigin:enclosingJournalPaper?enclosingJournalPaper.journalGridOrigin-JournalLayout.logicalTop(root,enclosingJournalPaper)+contentY:-8*width/1404
    property bool repaintPaper: false
    property bool backgroundPhase: false
    // Independent channels prevent a scroll reset from cancelling a tab repaint.
    color:Style.Theme.name==="journal"&&!journalSurface?"transparent":Qt.rgba(Style.Theme.paper.r, Math.max(0,Style.Theme.paper.g-(repaintPaper?4/255:0)), Math.max(0,Style.Theme.paper.b-(backgroundPhase?8/255:0)), 1)
    objectName: "pagedView"
    default property alias pageContents: pageContent.data
    property alias contentY: viewport.contentY
    property alias contentX: viewport.contentX
    property alias contentWidth: viewport.contentWidth
    property alias contentHeight: viewport.contentHeight
    property alias flickableDirection: viewport.flickableDirection
    property alias boundsBehavior: viewport.boundsBehavior
    signal pageTurned()
    property bool rebuildingPages:false
    property string paintedLayout:""
    property int settledPaintCount:0
    property var layoutKey: null
    onLayoutKeyChanged: {layoutTimer.restart();auditLayoutSoon();Qt.callLater(root.rebuildPages)}
    onAvailableHeightChanged: layoutTimer.restart()
    onContentYChanged: { if(contentY===0) sheetIndex=0; if(!rebuildingPages){repaintPaper=!repaintPaper;pageTurned()} }
    onContentXChanged: pageTurned()
    property bool showControls: true
    property real controlHeight: showControls ? Math.max(52, Math.min(78, width * 0.065)) : 0
    property real contentBottomMargin:0
    property real contentTopMargin:0
    readonly property real availableHeight: Math.max(1, height - controlHeight - contentBottomMargin - contentTopMargin)
    readonly property real pageStep: availableHeight
    readonly property real pageSpan: sheets.length && sheetIndex<sheets.length ? Math.min(availableHeight, Math.max(1,sheets[sheetIndex].end-sheets[sheetIndex].start)) : availableHeight
    readonly property real paintSpan:sheetIndex+1<sheets.length?Math.min(pageSpan,Math.max(1,sheets[sheetIndex+1].start-contentY)):pageSpan
    readonly property bool layoutBusy:rebuildingPages||layoutTimer.running||settledPaint.running
    signal visualLayoutChanged()
    property var sheets: [{start:0, end:1}]
    property int sheetIndex: 0
    readonly property real maxY: sheets.length ? sheets[sheets.length-1].start : 0
    readonly property real maxX: Math.max(0, contentWidth - viewport.width)
    readonly property int pageCount: sheets.length
    readonly property int pageNumber: sheetIndex + 1
    function blockInkTop(item, top) {
        if(!item.visible)return top
        if(item instanceof Text && typeof item.journalTranslation==="number")
            return Math.min(top,item.mapToItem(pageContent,0,item.baselineOffset+item.journalInkBounds.y).y)
        // A nested viewport clips its own contents; its offscreen rows do not
        // belong to the enclosing card's bounds.
        if(item.clip)return top
        for(var i=0;i<item.children.length;i++)top=blockInkTop(item.children[i],top)
        return top
    }
    function collectBlocks(item, blocks) {
        if (!item.visible || item.height <= 0) return
        var kind = String(item)
        // instanceof also recognizes Column/Grid subclasses defined in QML files.
        var container = item instanceof Column || item instanceof Grid || item instanceof Loader || item === pageContent
        var keepTogether=typeof item.paginationBlock==="boolean"&&item.paginationBlock
        if (((container&&!keepTogether) || item.height > availableHeight) && item.children.length) {
            for (var i=0; i<item.children.length; ++i) collectBlocks(item.children[i], blocks)
        } else {
            var pos = item.mapToItem(pageContent, 0, 0),inkTop=pos.y
            // Ruled text shifts its ink to a baseline inside its layout row.
            // Paginate the reserved row, not the transformed text bounds.
            if(item instanceof Text && typeof item.journalTranslation==="number") {
                inkTop=pos.y+item.baselineOffset+item.journalInkBounds.y
                pos.y-=item.journalTranslation
            }
            blocks.push({top:pos.y, bottom:pos.y+item.height, heading:item instanceof Text,inkTop:blockInkTop(item,Math.min(pos.y,inkTop))})
        }
    }
    function rebuildPages() {
        layoutTimer.stop()
        rebuildingPages=true
        var blocks = [], rows = [], result = []
        collectBlocks(pageContent, blocks)
        blocks.sort(function(a,b){return a.top-b.top})
        for (var i=0;i<blocks.length;++i) {
            var b=blocks[i], last=rows.length ? rows[rows.length-1] : null
            if (last && Math.abs(last.top-b.top)<2) {last.bottom=Math.max(last.bottom,b.bottom);last.inkTop=Math.min(last.inkTop,b.inkTop)}
            else rows.push({top:b.top,bottom:b.bottom,heading:b.heading,inkTop:b.inkTop})
        }
        var start=0, end=0
        for (i=0;i<rows.length;++i) {
            var row=rows[i], needed=row.bottom
            if (row.heading && i+1<rows.length && rows[i+1].bottom-row.top<=availableHeight) needed=rows[i+1].bottom
            if (needed-start>availableHeight && row.top>start+1) {
                result.push({start:start,end:Math.max(start+1,end)})
                start=row.inkTop
            }
            // Oversized images/text remain accessible in fixed sections.
            while(row.bottom-start>availableHeight) {
                result.push({start:start,end:start+availableHeight})
                start+=availableHeight
            }
            end=Math.max(start,row.bottom)
        }
        if (!rows.length) {
            for (start=0;start<Math.max(1,contentHeight);start+=pageStep)
                result.push({start:start,end:Math.max(start+1,Math.min(contentHeight,start+availableHeight))})
        } else result.push({start:start,end:Math.max(start+1,end)})
        if(JSON.stringify(sheets)!==JSON.stringify(result)){sheets=result;visualLayoutChanged()}
        sheetIndex=Math.min(sheetIndex,result.length-1)
        if(Math.abs(contentY-sheets[sheetIndex].start)>.01)contentY=sheets[sheetIndex].start
        // Layout can rebuild repeatedly after a tab opens. It is not a user page
        // turn and must not schedule another clearing flash. Only changed viewport
        // geometry or a different page schedules a settled background repaint.
        rebuildingPages=false
        var paintLayout=JSON.stringify([layoutKey,width,height,availableHeight,Style.Theme.name])
        if(paintLayout!==paintedLayout){paintedLayout=paintLayout;settledPaint.restart()}
    }
    function validatePages() {
        for(var sheet=0;sheet<sheets.length;sheet++)
            if(sheets[sheet].end-sheets[sheet].start>availableHeight+2)return false
        var blocks=[]
        collectBlocks(pageContent,blocks)
        for(var i=0;i<blocks.length;++i) {
            var b=blocks[i]
            if(b.bottom-b.top>availableHeight) continue
            var fits=false
            for(var j=0;j<sheets.length;++j)
                if(b.top>=sheets[j].start-2 && b.bottom<=sheets[j].end+2) {fits=true;break}
            if(!fits) return false
        }
        return true
    }
    // Paint after both pagination and its clip geometry settle. A native e-ink
    // surface can otherwise keep the shorter standalone-page clip until a turn.
    // The RGB changes survive RGB565 quantization; no clearing flash is requested.
    Timer {id:settledPaint;interval:32;onTriggered:{root.repaintPaper=!root.repaintPaper;root.settledPaintCount++;root.visualLayoutChanged()}}
    Timer { id: layoutTimer; interval: 20; onTriggered: root.rebuildPages() }
    // Font and decoration changes can move rows after the first polish without
    // changing total content height. Repair stale page boundaries without flashing.
    property int pendingLayoutChecks:0
    function auditLayoutSoon(){pendingLayoutChecks=3;layoutAudit.restart()}
    Timer {id:layoutAudit;interval:80;onTriggered:{if(root.visible&&!root.validatePages()){root.rebuildPages();if(--root.pendingLayoutChecks>0)layoutAudit.restart()}else root.pendingLayoutChecks=0}}
    Connections {target:Style.Theme;function onNameChanged(){layoutTimer.restart();auditLayoutSoon();Qt.callLater(root.rebuildPages)} function onHandwritingFontChanged(){Qt.callLater(root.rebuildPages)}}
    Component.onCompleted: {layoutTimer.restart();auditLayoutSoon()}
    onContentHeightChanged: layoutTimer.restart()
    onWidthChanged: layoutTimer.restart()
    onHeightChanged: layoutTimer.restart()
    onVisibleChanged: if(visible) layoutTimer.restart()
    function turnPage(direction) {
        viewport.cancelFlick()
        sheetIndex = Math.max(0, Math.min(sheets.length-1, sheetIndex + direction))
        contentY = sheets[sheetIndex].start
    }
    function turnColumn(direction) {
        contentX = Math.max(0, Math.min(maxX, contentX + direction * Math.max(1, viewport.width - 48)))
    }
    onMaxYChanged: if (contentY > maxY) contentY = maxY
    onMaxXChanged: if (contentX > maxX) contentX = maxX
    clip: true
    Loader {parent:root;anchors.fill:parent;visible:active;active:root.visible&&Style.Theme.name==="journal"&&root.journalSurface;sourceComponent:Component {Style.PaperBackground {edge:false;margins:root.journalSurface;lineSpacing:root.journalLineSpacing;lineOffset:root.contentY-root.journalGridOrigin}}}
    Flickable {
        id: viewport
        objectName:"pagedViewport"
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin:root.contentTopMargin }
        height: root.availableHeight
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        // Keep this input surface outside the measured page contents.
        // AppLoad retains static-card presses; controls above retain their taps.
        MouseArea {objectName:"pageSwipeSurface";width:viewport.contentWidth;height:viewport.contentHeight;z:-1;enabled:pageSwipe.enabled}
        Item {
            id: pageContent
            width: viewport.contentWidth
            height: viewport.contentHeight
        }
    }
    property bool externalSwipePagination:false
    signal swipePageRequested(int direction)
    SwipePager {
        id:pageSwipe
        parent:root
        enabled:root.externalSwipePagination||root.pageCount>1||root.maxX>0
        onSwiped:function(direction,horizontal){
            Qt.inputMethod.hide();root.forceActiveFocus()
            if(root.externalSwipePagination)root.swipePageRequested(direction)
            else if(horizontal&&root.maxX>0)root.turnColumn(direction)
            else root.turnPage(direction)
        }
    }
    // Keep the native clip at the full viewport size across page changes.
    // Cover the unused tail instead of shrinking the shared Flickable clip.
    Rectangle {
        objectName:"pageEndCover"
        x:0;y:root.contentTopMargin+root.paintSpan;width:root.width
        height:Math.max(0,root.availableHeight-root.paintSpan)
        visible:height>0;color:Style.Theme.name==="journal"?Style.Theme.paper:root.color
        Loader {anchors.fill:parent;active:parent.visible&&Style.Theme.name==="journal";sourceComponent:Component {Style.PaperBackground {edge:false;margins:root.journalSurface;lineSpacing:root.journalLineSpacing;lineOffset:root.contentY+root.contentTopMargin+root.paintSpan-root.journalGridOrigin;edgeOffset:root.contentTopMargin+root.paintSpan}}}
        MouseArea {anchors.fill:parent}
    }
    Rectangle {
        id: controls
        visible: root.showControls
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.controlHeight
        color: "white"
        border.color: "#222"
        border.width:Style.Theme.name==="minimal"?0:1
        Row {
            anchors.fill: parent
            anchors.margins: 4
            anchors.rightMargin:Style.Theme.name==="journal"?24:4
            spacing: 6
            UiButton {
                journalAlignToRules:false
                label: "PREV"
                width: (parent.width - (root.maxX > 0 ? 24 : 12)) / (root.maxX > 0 ? 5 : 3)
                height: parent.height
                fontSize: Math.max(16, root.controlHeight * 0.32)
                enabled: root.contentY > 0
                onActivated: root.turnPage(-1)
            }
            UiButton {
                journalAlignToRules:false
                visible: root.maxX > 0
                label: "LEFT"
                width: (parent.width - 24) / 5
                height: parent.height
                fontSize: Math.max(16, root.controlHeight * 0.32)
                enabled: root.contentX > 0
                onActivated: root.turnColumn(-1)
            }
            Text {font.family:Style.Theme.bodyFont;
                text: root.pageNumber + " / " + root.pageCount
                width: (parent.width - (root.maxX > 0 ? 24 : 12)) / (root.maxX > 0 ? 5 : 3)
                height: parent.height
                font.pixelSize: Math.max(16, root.controlHeight * 0.32)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            UiButton {
                journalAlignToRules:false
                visible: root.maxX > 0
                label: "RIGHT"
                width: (parent.width - 24) / 5
                height: parent.height
                fontSize: Math.max(16, root.controlHeight * 0.32)
                enabled: root.contentX < root.maxX
                onActivated: root.turnColumn(1)
            }
            UiButton {
                journalAlignToRules:false
                label: "NEXT"
                width: (parent.width - (root.maxX > 0 ? 24 : 12)) / (root.maxX > 0 ? 5 : 3)
                height: parent.height
                fontSize: Math.max(16, root.controlHeight * 0.32)
                enabled: root.contentY < root.maxY
                onActivated: root.turnPage(1)
            }
        }
    }
}
