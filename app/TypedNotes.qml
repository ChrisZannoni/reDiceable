import QtQuick
import "style" as Style
import QtQuick.Window
Item {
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
    // Some tablet keyboards report a local rectangle at y=0. Use its height,
    // anchored to the original window bottom, and count window resizing once.
    property bool keyboardVisible:Qt.inputMethod.visible
    property rect keyboardGeometry:Qt.inputMethod.keyboardRectangle
    readonly property real windowHeight:root.Window.window?root.Window.window.height:root.height
    property real fullWindowHeight:0
    function rememberWindowHeight(){if(!keyboardVisible)fullWindowHeight=Math.max(fullWindowHeight,windowHeight)}
    onWindowHeightChanged:rememberWindowHeight()
    onKeyboardVisibleChanged:if(!keyboardVisible)rememberWindowHeight()
    readonly property real visibleWindowBottom:Math.min(windowHeight,
        Math.max(0,(fullWindowHeight||windowHeight)-(keyboardVisible?Math.max(0,keyboardGeometry.height):0)))
    readonly property real keyboardInset:keyboardVisible
        ? Math.max(0,root.mapToItem(null,0,root.height).y-visibleWindowBottom):0
    signal refreshRequested()
    width:parent.width;height:viewportHeight;implicitHeight:height
    function findPage(id){for(var i=0;i<pages.length;i++)if(pages[i].id===id)return i;return Math.min(pageIndex,Math.max(0,pages.length-1))}
    function loadPage(index){autosave.stop();loading=true;pageIndex=Math.max(0,Math.min(pages.length-1,index));var p=pages[pageIndex]||({id:"",title:"",text:""});loadedId=p.id;titleInput.text=p.title||"";bodyInput.text=p.text||"";dirty=false;loading=false;error="";editorPages.contentY=0}
    function saveDraft(){autosave.stop();if(!dirty||!loadedId.length)return true;var ok=game.saveTypedPage(loadedId,titleInput.text,bodyInput.text);if(ok){dirty=false;error=""}else error=game.characterError||game.lastAction.message||"Could not save this page.";return ok}
    function ensureCursorVisible(){if(loading||!bodyInput.activeFocus)return;var y=bodyInput.cursorRectangle.y;var next=Math.floor(y/editorPages.pageStep)*editorPages.pageStep;if(Math.abs(editorPages.contentY-next)>0.5)editorPages.contentY=next}
    function editChanged(){if(loading)return;dirty=true;autosave.restart()}
    function turnPage(delta){if(!saveDraft())return;Qt.inputMethod.hide();root.forceActiveFocus();loadPage(pageIndex+delta);refreshRequested()}
    function addPage(){if(!saveDraft())return;loading=true;var id=game.addTypedPage();loading=false;if(id.length){loadPage(findPage(id));refreshRequested()}}
    Timer {id:autosave;interval:2000;onTriggered:root.saveDraft()}
    Connections {target:root.game;function onTypedNotesChanged(){if(!root.loading&&!root.dirty&&!bodyInput.activeFocus&&!titleInput.activeFocus)root.loadPage(root.findPage(root.loadedId))}}
    Component.onCompleted:{rememberWindowHeight();loadPage(0)}
    Column {
        id:toolbar;width:parent.width;spacing:8*root.scaleUnit
        Row {width:parent.width;spacing:8*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"TYPED NOTES";width:parent.width-954*root.scaleUnit;height:48*root.scaleUnit;font.pixelSize:30*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
            UiButton {id:navToggle;objectName:"typedNotesNavToggle";label:"";width:470*root.scaleUnit;height:42*root.scaleUnit;onActivated:{if(root.game.setTypedNotesOnNav(!root.game.typedNotesOnNav))root.error="";else root.error=root.game.characterError;root.refreshRequested()}
            Row {x:10*root.scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:12*root.scaleUnit
                Rectangle {width:26*root.scaleUnit;height:26*root.scaleUnit;border.width:Style.Theme.lineWidth(2);border.color:"#222";color:root.game.typedNotesOnNav?"#171717":"white";Loader {anchors.fill:parent;active:Style.Theme.name==="journal";sourceComponent:Component {Style.ButtonFrame {frameKind:"field";fillColor:root.game.typedNotesOnNav?"#171717":"white";detailColor:root.game.typedNotesOnNav?"white":"#171717"}}}Style.RuledText {font.family:Style.Theme.headingFont;visible:root.game.typedNotesOnNav;text:"✓";anchors.centerIn:parent;color:"white";font.bold:true;font.pixelSize:23*root.scaleUnit}}
                Style.RuledText {font.family:Style.Theme.bodyFont;text:"Show this on the main nav";font.pixelSize:25*root.scaleUnit;color:navToggle.inverted?"white":"#171717"}
            }
        }
            UiButton {journalAlignToRules:false;objectName:"previousTypedPage";label:"PREV";enabled:root.pageIndex>0;width:100*root.scaleUnit;height:48*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.turnPage(-1)}
            Style.RuledText {font.family:Style.Theme.headingFont;objectName:"typedPageNumber";text:(root.pageIndex+1)+" / "+root.pages.length;width:92*root.scaleUnit;height:48*root.scaleUnit;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter;font.pixelSize:25*root.scaleUnit;font.bold:true}
            UiButton {journalAlignToRules:false;objectName:"nextTypedPage";label:"NEXT";enabled:root.pageIndex+1<root.pages.length;width:100*root.scaleUnit;height:48*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.turnPage(1)}
            UiButton {objectName:"addTypedPage";label:"+ PAGE";width:120*root.scaleUnit;height:48*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.addPage()}
        }
        Row {width:parent.width;spacing:10*root.scaleUnit
            Rectangle {width:parent.width-130*root.scaleUnit;height:56*root.scaleUnit;color:"white";border.width:Style.Theme.lineWidth(2);border.color:"#222";radius:Style.Theme.radius(6)*root.scaleUnit
                Loader {anchors.fill:parent;active:Style.Theme.name==="journal";sourceComponent:Component {Style.ButtonFrame {frameKind:"field"}}}
                TextInput {font.family:Style.Theme.bodyFont;id:titleInput;renderType:Text.NativeRendering;objectName:"typedPageTitle";anchors.fill:parent;anchors.margins:10*root.scaleUnit;font.pixelSize:29*root.scaleUnit;clip:true;selectByMouse:true;onTextChanged:root.editChanged();onEditingFinished:if(!root.loading)root.saveDraft()}
            }
            UiButton {objectName:"saveTypedNotes";label:"SAVE";width:120*root.scaleUnit;height:56*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:{root.saveDraft();Qt.inputMethod.hide();root.forceActiveFocus()}}
        }

    }
    Rectangle {
        anchors.top:toolbar.bottom;anchors.topMargin:10*root.scaleUnit;width:parent.width
        height:Math.max(120*root.scaleUnit,root.height-toolbar.height-48*root.scaleUnit-root.keyboardInset)
        color:"white";border.width:Style.Theme.lineWidth(2);border.color:"#222"
        Loader {anchors.fill:parent;active:Style.Theme.name==="journal";sourceComponent:Component {Style.ButtonFrame {frameKind:"field"}}}
        Item {
            id:editorPages;objectName:"typedTextViewport";anchors.fill:parent;anchors.margins:12*root.scaleUnit
            property alias contentY:viewport.contentY
            readonly property real contentHeight:bodyInput.contentHeight+24*root.scaleUnit
            readonly property real availableHeight:viewport.height
            readonly property real lineHeight:Math.max(1,bodyInput.cursorRectangle.height)
            readonly property real pageStep:Math.max(lineHeight,Math.floor(availableHeight/lineHeight)*lineHeight)
            readonly property bool needsControls:contentHeight>Math.floor(height/lineHeight)*lineHeight
            readonly property int pageCount:Math.max(1,Math.ceil(contentHeight/pageStep))
            readonly property int pageNumber:Math.floor(contentY/pageStep)+1
            function rebuildPages(){root.ensureCursorVisible()}
            function turnPage(delta){contentY=Math.max(0,Math.min(pageCount-1,pageNumber-1+delta))*pageStep;root.refreshRequested()}
            onPageStepChanged:Qt.callLater(root.ensureCursorVisible)
            Flickable {
                id:viewport;anchors.top:parent.top;anchors.left:parent.left;anchors.right:parent.right
                height:parent.height-(editorPages.needsControls?52*root.scaleUnit:0)
                clip:true;interactive:false;boundsBehavior:Flickable.StopAtBounds
                contentWidth:width;contentHeight:Math.max(height,editorPages.contentHeight)
                TextEdit {font.family:Style.Theme.bodyFont;id:bodyInput;textFormat:TextEdit.PlainText;renderType:TextEdit.NativeRendering;objectName:"typedPageBody";width:viewport.width;wrapMode:TextEdit.Wrap;selectByMouse:true;color:"#171717";font.pixelSize:31*root.scaleUnit;cursorDelegate:Rectangle {width:2*root.scaleUnit;height:bodyInput.cursorRectangle.height;color:"#171717"}onTextChanged:root.editChanged();onCursorRectangleChanged:Qt.callLater(root.ensureCursorVisible);onActiveFocusChanged:if(!activeFocus&&!root.loading)root.saveDraft()}
            }
            SwipePager {enabled:root.pages.length>1||editorPages.needsControls;onSwiped:function(direction,horizontal){
                if(!horizontal&&editorPages.needsControls){
                    if(editorPages.pageNumber+direction>=1&&editorPages.pageNumber+direction<=editorPages.pageCount){Qt.inputMethod.hide();root.forceActiveFocus();editorPages.turnPage(direction)}
                }else if(root.pageIndex+direction>=0&&root.pageIndex+direction<root.pages.length)root.turnPage(direction)
            }}
            Row {visible:editorPages.needsControls;anchors.bottom:parent.bottom;width:parent.width;spacing:12*root.scaleUnit
                UiButton {journalAlignToRules:false;label:"PREV TEXT";width:(parent.width-180*root.scaleUnit)/2;height:48*root.scaleUnit;fontSize:23*root.scaleUnit;enabled:editorPages.pageNumber>1;onActivated:editorPages.turnPage(-1)}
                Style.RuledText {font.family:Style.Theme.bodyFont;text:editorPages.pageNumber+" / "+editorPages.pageCount;width:156*root.scaleUnit;height:48*root.scaleUnit;font.pixelSize:25*root.scaleUnit;horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter}
                UiButton {journalAlignToRules:false;label:"NEXT TEXT";width:(parent.width-180*root.scaleUnit)/2;height:48*root.scaleUnit;fontSize:23*root.scaleUnit;enabled:editorPages.pageNumber<editorPages.pageCount;onActivated:editorPages.turnPage(1)}
            }
        }
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;anchors.bottom:parent.bottom;anchors.bottomMargin:root.keyboardInset;width:parent.width;height:28*root.scaleUnit;text:root.error.length?root.error:root.dirty?"Unsaved changes…":"Saved automatically";elide:Text.ElideRight;font.pixelSize:23*root.scaleUnit;font.bold:root.error.length>0;color:"#444"}
}
