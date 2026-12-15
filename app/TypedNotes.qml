import QtQuick
Column {
    id:root
    objectName:"typedNotesPage"
    property var game
    property real scaleUnit:1
    property real viewportHeight:1400
    readonly property var pages:game.typedNotesPages
    property int pageIndex:0
    property string loadedId:""
    property bool loading:true
    property bool dirty:false
    property string error:""
    signal refreshRequested()
    width:parent.width;spacing:18*scaleUnit
    function findPage(id){for(var i=0;i<pages.length;i++)if(pages[i].id===id)return i;return Math.min(pageIndex,Math.max(0,pages.length-1))}
    function loadPage(index){autosave.stop();loading=true;pageIndex=Math.max(0,Math.min(pages.length-1,index));var p=pages[pageIndex]||({id:"",title:"",text:""});loadedId=p.id;titleInput.text=p.title||"";bodyInput.text=p.text||"";dirty=false;loading=false;error="";editorPages.contentY=0}
    function saveDraft(){autosave.stop();if(!dirty||!loadedId.length)return true;var ok=game.saveTypedPage(loadedId,titleInput.text,bodyInput.text);if(ok){dirty=false;error=""}else error=game.lastAction.message||"Could not save this page.";return ok}
    function ensureCursorVisible(){if(loading||!bodyInput.activeFocus)return;editorPages.rebuildPages();var y=bodyInput.cursorRectangle.y;for(var i=0;i<editorPages.sheets.length;i++){if(y>=editorPages.sheets[i].start&&y<editorPages.sheets[i].end){if(editorPages.sheetIndex!==i)editorPages.turnPage(i-editorPages.sheetIndex);break}}}
    function editChanged(){if(loading)return;dirty=true;autosave.restart()}
    function turnPage(delta){if(!saveDraft())return;Qt.inputMethod.hide();root.forceActiveFocus();loadPage(pageIndex+delta);refreshRequested()}
    function addPage(){if(!saveDraft())return;loading=true;var id=game.addTypedPage();loading=false;if(id.length){loadPage(findPage(id));refreshRequested()}}
    Timer {id:autosave;interval:700;onTriggered:root.saveDraft()}
    Connections {target:root.game;function onTypedNotesChanged(){if(!root.loading&&!root.dirty)root.loadPage(root.findPage(root.loadedId))}}
    Component.onCompleted:loadPage(0)
    Row {width:parent.width;spacing:16*root.scaleUnit
        Text {text:"TYPED NOTES";width:parent.width-236*root.scaleUnit;height:72*root.scaleUnit;font.pixelSize:36*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
        UiButton {objectName:"saveTypedNotes";label:"SAVE";width:220*root.scaleUnit;height:72*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:{root.saveDraft();Qt.inputMethod.hide();root.forceActiveFocus()}}
    }
    UiButton {id:navToggle;objectName:"typedNotesNavToggle";label:"";width:700*root.scaleUnit;height:70*root.scaleUnit;onActivated:{if(root.game.setTypedNotesOnNav(!root.game.typedNotesOnNav))root.error="";else root.error=root.game.characterError;root.refreshRequested()}
        Row {x:14*root.scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:16*root.scaleUnit
            Rectangle {width:32*root.scaleUnit;height:32*root.scaleUnit;border.width:2;border.color:"#222";color:root.game.typedNotesOnNav?"#171717":"white";Text {visible:root.game.typedNotesOnNav;text:"✓";anchors.centerIn:parent;color:"white";font.bold:true;font.pixelSize:27*root.scaleUnit}}
            Text {text:"Show this on the main nav";font.pixelSize:28*root.scaleUnit;color:navToggle.inverted?"white":"#171717"}
        }
    }
    Row {width:parent.width;spacing:14*root.scaleUnit
        UiButton {objectName:"previousTypedPage";label:"PREVIOUS PAGE";enabled:root.pageIndex>0;width:300*root.scaleUnit;height:74*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.turnPage(-1)}
        Text {objectName:"typedPageNumber";text:(root.pageIndex+1)+" / "+root.pages.length;width:150*root.scaleUnit;height:74*root.scaleUnit;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter;font.pixelSize:32*root.scaleUnit;font.bold:true}
        UiButton {objectName:"nextTypedPage";label:"NEXT PAGE";enabled:root.pageIndex+1<root.pages.length;width:280*root.scaleUnit;height:74*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.turnPage(1)}
        UiButton {objectName:"addTypedPage";label:"+ PAGE";width:240*root.scaleUnit;height:74*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.addPage()}
    }
    Text {text:"PAGE TITLE";font.pixelSize:24*root.scaleUnit;font.bold:true}
    Rectangle {width:parent.width;height:70*root.scaleUnit;color:"white";border.width:2;border.color:"#222"
        TextInput {id:titleInput;objectName:"typedPageTitle";anchors.fill:parent;anchors.margins:12*root.scaleUnit;font.pixelSize:29*root.scaleUnit;clip:true;selectByMouse:true;onTextChanged:root.editChanged();onEditingFinished:if(!root.loading)root.saveDraft()}
    }
    Rectangle {width:parent.width;height:Math.max(450*root.scaleUnit,root.viewportHeight-600*root.scaleUnit);color:"white";border.width:2;border.color:"#222"
        PagedView {id:editorPages;objectName:"typedTextViewport";anchors.fill:parent;anchors.margins:16*root.scaleUnit;contentWidth:width;contentHeight:bodyInput.paintedHeight+24*root.scaleUnit;showControls:contentHeight>height;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
            function collectBlocks(item,blocks){blocks.push({top:0,bottom:editorPages.contentHeight,heading:false})}
            TextEdit {id:bodyInput;objectName:"typedPageBody";width:editorPages.width;wrapMode:TextEdit.Wrap;selectByMouse:true;color:"#171717";font.pixelSize:31*root.scaleUnit;onTextChanged:root.editChanged();onCursorRectangleChanged:Qt.callLater(root.ensureCursorVisible);onActiveFocusChanged:if(!activeFocus&&!root.loading)root.saveDraft()}
        }
    }
    Text {text:root.error.length?root.error:root.dirty?"Unsaved changes…":"Pages save automatically after a short pause and when you leave.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*root.scaleUnit;font.bold:root.error.length>0;color:"#444"}
}
