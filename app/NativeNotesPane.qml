import QtQuick
import QtQuick.Window
import "style" as Style
import "file:/home/root/xovi/exthome/appload/diceleaf/native" as Native

Rectangle {
    id:root;objectName:"nativeNotesPane";color:"white"
    property var game:null
    property var shell:null
    property real scaleUnit:1
    property string captureProgram:"/home/root/xovi/exthome/appload/diceleaf/native/note-capture"
    property bool galleryVisible:true
    property bool menuOpen:false
    property bool addPagePrompt:false
    property bool nativeReady:false
    property bool unloadingNow:false
    property bool entering:false
    property bool viewEntered:false
    property var handler:null
    property var surface:null
    property string loadedKey:""
    property string baseImageUrl:""
    property string localError:""
    property var pendingAction:null
    property bool checkpointOnly:false
    property bool erasurePending:false
    property bool erasureCheckpointReady:false
    property bool erasureCaptureLock:false
    property var selectedIds:[]
    property string dialogMode:""
    property string renameId:""
    property int galleryPage:0
    property int saveRetries:0
    property string contextId:""
    readonly property bool editing:visible&&(!shell||shell.page===7)&&!galleryVisible&&notes.hasSession
    readonly property bool inputBlocked:!editing||!ink.foreground||menuOpen||dialogMode.length>0||unloadingNow||erasureCaptureLock||(!!pendingAction&&!ink.penDown)||(shell&&(shell.moreOpen||shell.loadingMessage.length>0||shell.notesOverlayVisible()))
    readonly property bool saving:notes.busy||saveDelay.running
    readonly property string statusMessage:localError||notes.error||ink.error||(saving?"Saving notes…":editing&&!nativeReady?"Opening native ink…":notes.hasSession?notes.currentName+" · Page "+(notes.pageIndex+1)+" of "+notes.pageCount:"Choose or create a notes session")
    readonly property bool writingActive:editing&&nativeReady&&!inputBlocked
    readonly property bool penDown:ink.penDown
    readonly property string refreshSignature:notes.currentSessionId+":"+notes.currentPageId+":"+galleryVisible+":"+menuOpen+":"+dialogMode
    readonly property alias controller:notes
    signal refreshRequested()
    signal departureFailed()

    Native.NotesStore {
        id:notes;objectName:"nativeNotesStore"
        captureProgram:root.captureProgram
        defaultBackground:root.game&&typeof root.game.defaultNotesPaper==="string"?root.game.defaultNotesPaper:"blank"
        onCurrentChanged:if(!root.entering&&root.editing&&root.loadedKey!==currentSessionId+":"+currentPageId)root.loadPage()
        onThicknessChanged:if(root.handler)ink.configure(root.handler,penThickness)
        onCheckpointFinished:function(ok){
            if(root.unloadingNow)return
            if(!ok){root.erasureCaptureLock=false;root.erasureCheckpointReady=false;eraseSaveDelay.stop();eraseCommitDelay.stop();root.pendingAction=null;root.departureFailed();if(root.editing&&!root.nativeReady)initializeDelay.restart();if(root.editing&&root.saveRetries<2){root.saveRetries++;autosave.restart()}return}
            root.saveRetries=0
            root.erasureCheckpointReady=root.erasurePending&&!dirty
            root.completeCheckpoint()

        }
        onSaveFinished:function(ok){if(!ok&&!root.unloadingNow&&root.editing&&root.saveRetries<2){root.saveRetries++;autosave.restart()}}

    }
    Native.InkBridge {
        id:ink;objectName:"nativeInkBridge"
        onForegroundChanged:{if(!foreground&&notes.busy&&!root.unloadingNow)notes.cancelSave();else if(foreground&&root.editing){if(!root.nativeReady)initializeDelay.restart();if(root.erasurePending)eraseSaveDelay.restart();else if(notes.dirty)autosave.restart()}}
        onPenDownChanged:{
            if(penDown)autosave.stop()
            else if(root.pendingAction)saveDelay.restart()
            else if(notes.dirty)autosave.restart()
        }
    }
    function stopInk(){
        initializeDelay.stop();nativeReady=false
        var previousSurface=surface,previousHandler=handler
        if(previousSurface){previousSurface.enabled=false;previousSurface.visible=false;if(previousSurface.manager)previousSurface.manager.updateRegions()}
        // A hidden native surface can lose its backing resources. Retire the
        // surface/handler together and create a fresh pair on the next entry.
        surface=null;handler=null
        if(previousSurface)previousSurface.destroy()
        if(previousHandler)previousHandler.destroy()
        ink.restoreFrame()
    }
    function enter(){
        if(!visible||(shell&&shell.page!==7)||!game||!game.activeCharacterId)return
        if(viewEntered&&!galleryVisible&&contextId===game.activeCharacterId&&loadedKey===notes.currentSessionId+":"+notes.currentPageId)return
        root.forceActiveFocus()
        if(notes.busy)return
        if(notes.dirty){if(contextId===game.activeCharacterId){galleryVisible=false;initializeDelay.restart()}return}
        notes.rootDirectory=game.savePath.replace(/\/[^/]*$/,"")+"/native-notes"
        stopInk();entering=true;var opened=notes.openCharacter(game.activeCharacterId);entering=false;if(!opened)return
        if(contextId!==game.activeCharacterId){searchInput.text="";notes.search("")}
        viewEntered=true;contextId=game.activeCharacterId;selectedIds=[];menuOpen=false;dialogMode="";addPagePrompt=false;galleryVisible=!notes.hasSession
        if(!galleryVisible)loadPage()
    }
    function loadPage(){
        if(!editing)return
        resetErasureState();stopInk();addPagePrompt=false
        loadedKey=notes.currentSessionId+":"+notes.currentPageId;baseImageUrl="";baseImageUrl=notes.imageUrl;localError="";initializeDelay.restart();refreshRequested()
    }
    function resetErasureState(){eraseSaveDelay.stop();eraseCommitDelay.stop();erasurePending=false;erasureCheckpointReady=false;erasureCaptureLock=false;paperPattern.resetErasure()}
    function completeCheckpoint(){
        if(notes.busy)return
        if(notes.dirty){if(erasurePending)eraseSaveDelay.restart();else if(pendingAction)saveDelay.restart();else autosave.restart();return}
        if(erasurePending){
            if(!erasureCheckpointReady){eraseSaveDelay.restart();return}
            if(ink.penDown||!checkpointForPanel()){eraseCommitDelay.restart();return}
            erasurePending=false;erasureCheckpointReady=false;eraseSaveDelay.stop();eraseCommitDelay.stop();notes.persistPending()
        }
        if(pendingAction){var action=pendingAction;pendingAction=null;action()}
        autosave.restart()
    }
    function checkpointForPanel(){
        if(notes.dirty||notes.busy||ink.penDown)return false
        // Adopt the captured, erased image before a redraw can expose old ink.
        var image=notes.imageUrl
        if(baseImageUrl!==image){baseImageUrl="";baseImageUrl=image}
        if(image.length&&base.status===Image.Loading)return false
        if(image.length&&base.status===Image.Error){
            erasureCaptureLock=false;paperPattern.resetErasure();notes.persistPending()
            localError="The erased page is saved. Reopen the session to reload its image."
            return true
        }
        erasureCaptureLock=false
        if(surface&&nativeReady&&surface.visible&&surface.enabled)surface.clearFramebuffer()
        paperPattern.snapshotApplied()
        return true
    }
    function requestErasureCheckpoint(){
        erasurePending=true
        if(!notes.busy)eraseSaveDelay.restart()
    }
    function initializeInk(){
        if(!editing||inputBlocked)return
        if(baseImageUrl.length&&base.status===Image.Loading){initializeDelay.restart();return}
        if(baseImageUrl.length&&base.status===Image.Error){localError="This notes page could not be read. Your saved image has been kept.";return}
        try{
            var manager=ink.findManager(root)
            if(!manager)return
            if(!handler){handler=Qt.createQmlObject('import QtQuick;import com.remarkable 1.0;PenInputLineHandler {}',paper,"reDiceableNativeHandler");var activeHandler=handler;handler.stroke.connect(function(line){if(root.handler!==activeHandler||!root.editing)return;paperPattern.finishStroke();notes.markDirty();root.saveRetries=0;if(root.erasurePending){root.erasureCheckpointReady=false;eraseSaveDelay.restart()}else if(root.pendingAction)saveDelay.restart();else autosave.restart()})}
            if(!ink.configure(handler,notes.penThickness))return
            if(!surface){var factory=Qt.createComponent(Qt.resolvedUrl("NativeNoteSurface.qml"),Component.PreferSynchronous);if(factory.status!==Component.Ready)throw new Error(factory.errorString());surface=factory.createObject(paper,{handler:handler,manager:manager});if(!surface)throw new Error(factory.errorString());manager.registerInput(surface)}
            surface.visible=true;surface.enabled=true
            nativeReady=ink.activate(surface,shell||root)
            if(!nativeReady)surface.enabled=false
            else if(notes.dirty)autosave.restart()
        }catch(error){localError="Native ink could not start: "+error}
    }
    function updateInput(){
        if(!surface){if(editing&&!inputBlocked)initializeDelay.restart();return}
        surface.enabled=nativeReady&&!inputBlocked
        if(surface.manager)surface.manager.updateRegions()
        if(editing&&!inputBlocked&&!nativeReady)initializeDelay.restart()
    }
    onInputBlockedChanged:updateInput()
    function leaveView(){resetErasureState();viewEntered=false;pendingAction=null;checkpointOnly=false;autosave.stop();plainPageDelay.stop();saveDelay.stop();if(!unloadingNow&&notes.busy)notes.cancelSave();stopInk();if(!notes.dirty)loadedKey=""}
    onVisibleChanged:{if(visible)enter();else leaveView()}
    onGameChanged:if(visible)enter()
    Connections {target:root.game;function onCharacterSwitched(){if(root.visible)root.enter()}}
    function controlRect(item){return item.visible?item.mapToItem(null,0,0,item.width,item.height):Qt.rect(0,0,0,0)}
    function saveCurrent(){
        if(!editing||unloadingNow||notes.busy)return
        // Pen contact can queue an action without producing a completed stroke.
        // Drain that action on pen-up even when no image needs saving.
        if(ink.penDown){if(pendingAction)saveDelay.restart();return}
        if(!notes.dirty){
            if(erasurePending){if(erasureCheckpointReady)completeCheckpoint();else eraseSaveDelay.restart();return}
            if(pendingAction){var action=pendingAction;pendingAction=null;if(!checkpointOnly)notes.persistPending();action()}
            return
        }
        if(!ink.foreground){root.forceActiveFocus();if(pendingAction)saveDelay.restart();return}
        // Menus and dialogs are never part of a notes snapshot. Their underlay
        // was checkpointed before opening, and control taps never dirty ink.
        if(menuOpen||(shell&&shell.moreOpen)){
            if(pendingAction){menuOpen=false;if(shell)shell.moreOpen=false;refreshRequested();plainPageDelay.restart()}
            return
        }
        if(dialogMode.length||(shell&&(shell.loadingMessage.length||shell.notesOverlayVisible()))){if(pendingAction){localError="Finish or cancel the open dialog before leaving notes.";pendingAction=null;departureFailed()}return}
        if(ink.penDown){saveDelay.restart();return}
        if(erasurePending)erasureCaptureLock=true
        var ok=(erasurePending||(checkpointOnly&&pendingAction))?notes.checkpoint(ink.sceneRect(surface),controlRect(menuButton),controlRect(addPromptButton)):notes.save(ink.sceneRect(surface),controlRect(menuButton),controlRect(addPromptButton))
        if(!ok){erasureCaptureLock=false;pendingAction=null;departureFailed()}
    }
    function withCheckpoint(action,persist){
        if(pendingAction)return
        if(!notes.dirty&&!notes.busy&&!ink.penDown&&!erasurePending){if(persist)notes.persistPending();action();return}
        pendingAction=action;checkpointOnly=!persist
        if(!notes.busy)saveDelay.restart()
    }
    function withSaved(action){withCheckpoint(action,true)}
    function openQuickMenu(){
        if(menuOpen){menuOpen=false;refreshRequested();return}
        withCheckpoint(function(){root.checkpointForPanel();root.menuOpen=true;root.refreshRequested()},false)
    }

    function prepareLeave(action){
        if(!notes.dirty&&!notes.busy&&!pendingAction&&!erasurePending){notes.persistPending();stopInk();return true}
        withSaved(action);return false
    }
    function flushOnUnload(){
        unloadingNow=true;autosave.stop();saveDelay.stop();eraseSaveDelay.stop();eraseCommitDelay.stop();notes.persistPending()
        if(notes.busy||notes.saving)notes.waitForSave()
        if(notes.dirty&&surface&&ink.foreground){notes.save(ink.sceneRect(surface),controlRect(menuButton),controlRect(addPromptButton));notes.waitForSave()}
        stopInk()
    }
    function showGrid(){withSaved(function(){root.stopInk();root.galleryVisible=true;root.menuOpen=false;root.selectedIds=[];root.refreshRequested()})}
    function openSession(id){if(notes.selectSession(id)){galleryVisible=false;selectedIds=[];loadPage()}}
    function newSession(){renameInput.text="";dialogMode="new";menuOpen=false;refreshRequested();renameInput.forceActiveFocus()}
    function createNamedSession(){
        var name=renameInput.text.trim()
        if(!name.length)return false
        if(!notes.createSession(name).length)return false
        finishDialog();galleryVisible=false;selectedIds=[];loadPage();return true
    }
    function turnPage(direction){
        if(!editing||dialogMode.length||pendingAction)return
        if(direction<0&&notes.pageIndex===0)return
        if(direction>0&&notes.pageIndex+1>=notes.pageCount){withSaved(function(){root.addPagePrompt=true;addPromptTimeout.restart()});return}
        withSaved(function(){root.menuOpen=false;notes.selectPage(notes.pageIndex+direction)})
    }
    function changeBackground(mode){withSaved(function(){if(notes.setPageBackground(mode)){root.menuOpen=false;root.refreshRequested()}})}
    function addPage(){withSaved(function(){root.addPagePrompt=false;root.menuOpen=false;notes.addPage()})}
    function toggleSelected(id){var ids=selectedIds.slice(),index=ids.indexOf(id);if(index>=0)ids.splice(index,1);else ids.push(id);selectedIds=ids}
    function requestRename(id){renameId=id;renameInput.text=id===notes.currentSessionId?notes.currentName:"";if(!renameInput.text.length){var rows=notes.sessions;for(var i=0;i<rows.length;i++)if(rows[i].id===id)renameInput.text=rows[i].name}dialogMode="rename";menuOpen=false;refreshRequested()}
    function confirmDelete(mode){dialogMode=mode;menuOpen=false;refreshRequested()}
    function finishDialog(){dialogMode="";Qt.inputMethod.hide();root.forceActiveFocus();refreshRequested()}
    Timer {id:eraseSaveDelay;interval:30;onTriggered:{if(!root.erasurePending||!root.editing||root.unloadingNow)return;if(ink.penDown||notes.busy||!notes.dirty){restart();return}root.saveCurrent()}}
    Timer {id:eraseCommitDelay;interval:30;onTriggered:if(root.erasurePending&&root.editing)root.completeCheckpoint()}
    Timer {id:initializeDelay;interval:100;onTriggered:root.initializeInk()}
    Timer {id:autosave;interval:2000;onTriggered:{if(!root.editing||ink.penDown)return;if(!notes.dirty)notes.persistPending();else if(!root.menuOpen&&!root.dialogMode.length)root.saveCurrent()}}
    Timer {id:plainPageDelay;interval:120;onTriggered:root.saveCurrent()}
    Timer {id:saveDelay;interval:40;onTriggered:root.saveCurrent()}
    Timer {id:addPromptTimeout;interval:3000;onTriggered:root.addPagePrompt=false}

    Rectangle {
        id:paper;objectName:"nativeNotesPaper";anchors.fill:parent;color:"white";visible:!root.galleryVisible;clip:true
        Image {id:base;objectName:"nativeNotesBaseImage";anchors.fill:parent;asynchronous:false;source:root.baseImageUrl.length?"image://rediceable-notes/"+encodeURIComponent(root.baseImageUrl):"";cache:false;smooth:false;fillMode:Image.PreserveAspectFit}
        Native.NotesPaper {id:paperPattern;objectName:"notesPageBackground";inputActive:root.writingActive;checkpointRequired:root.baseImageUrl.length>0;anchors.fill:parent;pattern:notes.pageBackground;z:1;enabled:false
            onEraserStarted:{root.erasurePending=true;root.erasureCheckpointReady=false;notes.markDirty()}
            onEraserCheckpointRequested:root.requestErasureCheckpoint()
        }
        MultiPointTouchArea {
            id:pageSwipe;objectName:"nativeNotesSwipe";anchors.fill:parent;z:5
            mouseEnabled:false;minimumTouchPoints:1;maximumTouchPoints:1
            enabled:root.editing&&!root.menuOpen&&!root.dialogMode.length&&!ink.penDown
            containmentMask:QtObject {function contains(point: point): bool {var inMenu=point.x>=menuButton.x&&point.x<menuButton.x+menuButton.width&&point.y>=menuButton.y&&point.y<menuButton.y+menuButton.height;var inAdd=addPromptButton.visible&&point.x>=addPromptButton.x&&point.x<addPromptButton.x+addPromptButton.width&&point.y>=addPromptButton.y&&point.y<addPromptButton.y+addPromptButton.height;return !inMenu&&!inAdd}}
            property real startX:0;property real startY:0
            onPressed:function(points){if(points.length){startX=points[0].x;startY=points[0].y}}
            onGestureStarted:function(gesture){var dx=gesture.touchPoints[0].x-startX,dy=gesture.touchPoints[0].y-startY;if(Math.abs(dx)>40*root.scaleUnit&&Math.abs(dx)>Math.abs(dy)*1.25)gesture.grab()}
            onReleased:function(points){if(!points.length)return;var dx=points[0].x-startX,dy=points[0].y-startY;if(Math.abs(dx)>=90*root.scaleUnit&&Math.abs(dx)>Math.abs(dy)*1.25)root.turnPage(dx<0?1:-1)}
        }

        Rectangle {
            id:menuButton;objectName:"nativeNotesMenuButton";x:12*root.scaleUnit;y:12*root.scaleUnit;width:132*root.scaleUnit;height:64*root.scaleUnit;z:20;color:menuTap.pressed?"#dddddd":"white";border.color:"#171717";border.width:2;radius:8*root.scaleUnit;clip:true
            Repeater {model:3;Rectangle {x:14*root.scaleUnit;y:(18+12*index)*root.scaleUnit;width:25*root.scaleUnit;height:3*root.scaleUnit;color:"#171717"}}
            Text {font.family:Style.Theme.bodyFont;x:47*root.scaleUnit;width:parent.width-x-5*root.scaleUnit;height:parent.height;text:(notes.pageIndex+1)+"/"+notes.pageCount;font.pixelSize:25*root.scaleUnit;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter}
            TapHandler {id:menuTap;objectName:"nativeNotesMenuHitArea";gesturePolicy:TapHandler.ReleaseWithinBounds;enabled:!root.unloadingNow;onTapped:root.openQuickMenu()}
        }
        UiButton {id:addPromptButton;objectName:"swipeAddNotesPage";clip:true;visible:root.addPagePrompt;x:parent.width-width-18*root.scaleUnit;y:(parent.height-height)/2;width:220*root.scaleUnit;height:96*root.scaleUnit;z:10;label:"+ PAGE";enabled:!notes.busy;onActivated:root.addPage()}
    }
    Item {
        id:gallery;objectName:"notesSessionGallery";anchors.fill:parent;anchors.margins:18*root.scaleUnit;visible:root.galleryVisible
        readonly property int columns:Math.max(1,Math.floor(width/(400*root.scaleUnit)))
        readonly property real tileHeight:310*root.scaleUnit
        readonly property int rows:Math.max(1,Math.floor((height-250*root.scaleUnit)/tileHeight))
        readonly property int perPage:columns*rows
        readonly property int pageCount:Math.max(1,Math.ceil(notes.sessions.length/perPage))
        Column {id:galleryHeader;width:parent.width;spacing:10*root.scaleUnit
            Row {width:parent.width;spacing:12*root.scaleUnit
                Text {font.family:Style.Theme.headingFont;text:"NOTE SESSIONS";font.pixelSize:32*root.scaleUnit;font.bold:true;width:parent.width-230*root.scaleUnit;height:62*root.scaleUnit;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"newNotesSession";label:"+ SESSION";width:218*root.scaleUnit;height:62*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.newSession()}
            }
            Row {width:parent.width;spacing:12*root.scaleUnit
                Rectangle {width:parent.width-180*root.scaleUnit;height:62*root.scaleUnit;color:"white";border.width:2;border.color:"#222";TextInput {id:searchInput;objectName:"notesSessionSearch";anchors.fill:parent;anchors.margins:12*root.scaleUnit;font.family:Style.Theme.bodyFont;font.pixelSize:27*root.scaleUnit;clip:true;onAccepted:searchButton.activated()}}
                UiButton {id:searchButton;objectName:"notesSessionSearchButton";label:"SEARCH";width:168*root.scaleUnit;height:62*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{notes.search(searchInput.text);root.galleryPage=0;Qt.inputMethod.hide();root.forceActiveFocus();root.refreshRequested()}}
            }
            Row {visible:root.selectedIds.length>0;width:parent.width;spacing:12*root.scaleUnit;height:visible?62*root.scaleUnit:0
                Text {text:root.selectedIds.length+" selected";font.family:Style.Theme.bodyFont;font.pixelSize:26*root.scaleUnit;width:240*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter}
                UiButton {objectName:"renameSelectedNotesSession";visible:root.selectedIds.length===1;label:"RENAME";width:220*root.scaleUnit;height:62*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.requestRename(root.selectedIds[0])}
                UiButton {objectName:"deleteSelectedNotesSessions";label:"DELETE";width:200*root.scaleUnit;height:62*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.confirmDelete("sessions")}
                UiButton {label:"CANCEL";width:200*root.scaleUnit;height:62*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.selectedIds=[]}
            }
        }
        Grid {id:sessionGrid;objectName:"notesSessionGrid";anchors.top:galleryHeader.bottom;anchors.topMargin:14*root.scaleUnit;width:parent.width;columns:gallery.columns;columnSpacing:12*root.scaleUnit;rowSpacing:12*root.scaleUnit
            Repeater {model:root.galleryVisible?notes.sessions.slice(root.galleryPage*gallery.perPage,(root.galleryPage+1)*gallery.perPage):[]
                Rectangle {objectName:"notesSessionCard";property string sessionId:modelData.id;width:(sessionGrid.width-(gallery.columns-1)*sessionGrid.columnSpacing)/gallery.columns;height:gallery.tileHeight-12*root.scaleUnit;color:"white";border.color:"#171717";border.width:root.selectedIds.indexOf(sessionId)>=0?5:1
                    Image {anchors.top:parent.top;anchors.topMargin:12*root.scaleUnit;anchors.horizontalCenter:parent.horizontalCenter;width:parent.width-24*root.scaleUnit;height:parent.height-112*root.scaleUnit;source:modelData.thumbnail.length?"image://rediceable-notes/"+encodeURIComponent(modelData.thumbnail)+"?paper="+modelData.paper:"";sourceSize:Qt.size(360,440);cache:false;fillMode:Image.PreserveAspectFit}
                    Text {anchors.bottom:pageCountLabel.top;anchors.left:parent.left;anchors.right:parent.right;anchors.margins:12*root.scaleUnit;height:40*root.scaleUnit;text:modelData.name;font.family:Style.Theme.bodyFont;font.pixelSize:27*root.scaleUnit;font.bold:true;elide:Text.ElideRight}
                    Text {id:pageCountLabel;anchors.bottom:parent.bottom;anchors.left:parent.left;anchors.margins:12*root.scaleUnit;text:modelData.pageCount+" page"+(modelData.pageCount===1?"":"s");font.family:Style.Theme.bodyFont;font.pixelSize:23*root.scaleUnit}
                    MouseArea {anchors.fill:parent;pressAndHoldInterval:650;property bool held:false;onPressed:held=false;onPressAndHold:{held=true;root.toggleSelected(parent.sessionId);root.refreshRequested()}onClicked:{if(held)return;if(root.selectedIds.length)root.toggleSelected(parent.sessionId);else root.openSession(parent.sessionId)}}
                }
            }
        }
        Text {visible:notes.sessions.length===0;anchors.centerIn:parent;width:parent.width;text:searchInput.text.length?"No matching sessions. Try another search.":"Create a session to start handwritten notes.";horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;font.family:Style.Theme.bodyFont;font.pixelSize:30*root.scaleUnit}
        Row {visible:gallery.pageCount>1;anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter;spacing:28*root.scaleUnit
            UiButton {label:"PREV";width:220*root.scaleUnit;height:62*root.scaleUnit;enabled:root.galleryPage>0;onActivated:{root.galleryPage--;root.refreshRequested()}}
            Text {text:(root.galleryPage+1)+" / "+gallery.pageCount;font.family:Style.Theme.bodyFont;font.pixelSize:28*root.scaleUnit;height:62*root.scaleUnit;verticalAlignment:Text.AlignVCenter}
            UiButton {label:"NEXT";width:220*root.scaleUnit;height:62*root.scaleUnit;enabled:root.galleryPage+1<gallery.pageCount;onActivated:{root.galleryPage++;root.refreshRequested()}}
        }
    }
    Rectangle {
        id:notesMenu;objectName:"nativeNotesMenu";visible:root.menuOpen;x:12*root.scaleUnit;y:88*root.scaleUnit;z:30;width:Math.min(parent.width-24*root.scaleUnit,850*root.scaleUnit);height:menuItems.implicitHeight+28*root.scaleUnit;color:"white";border.width:2;border.color:"#171717";radius:8*root.scaleUnit
        Column {id:menuItems;x:14*root.scaleUnit;y:14*root.scaleUnit;width:parent.width-28*root.scaleUnit;spacing:12*root.scaleUnit
            Text {width:parent.width;text:notes.currentName;font.family:Style.Theme.headingFont;font.pixelSize:31*root.scaleUnit;font.bold:true;elide:Text.ElideRight}
            UiButton {objectName:"notesBackToSessions";label:"← BACK TO SESSIONS";width:parent.width;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.showGrid()}
            Row {width:parent.width;spacing:12*root.scaleUnit
                UiButton {objectName:"notesPreviousPage";label:"← PREV";width:(parent.width-12*root.scaleUnit)/2;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;enabled:notes.pageIndex>0;onActivated:root.turnPage(-1)}
                UiButton {objectName:"notesNextPage";label:"NEXT →";width:(parent.width-12*root.scaleUnit)/2;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;enabled:notes.pageIndex+1<notes.pageCount;onActivated:root.turnPage(1)}
            }
            UiButton {objectName:"renameCurrentNotesSession";label:"RENAME SESSION";width:parent.width;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.requestRename(notes.currentSessionId)}
            Text {text:"PEN THICKNESS";font.family:Style.Theme.headingFont;font.pixelSize:27*root.scaleUnit;font.bold:true}
            Row {width:parent.width;spacing:10*root.scaleUnit
                Repeater {model:[1,2,3,5,8];UiButton {objectName:"notesPenThickness";property real thickness:modelData;label:String(modelData);selected:notes.penThickness===modelData;width:(menuItems.width-40*root.scaleUnit)/5;height:64*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:notes.setPenThickness(modelData)}}
            }
            Text {text:"PAGE BACKGROUND";font.family:Style.Theme.headingFont;font.pixelSize:27*root.scaleUnit;font.bold:true}
            Row {width:parent.width;spacing:8*root.scaleUnit
                Repeater {model:[{mode:"blank",title:"BLANK"},{mode:"ruled",title:"RULED"},{mode:"wide-ruled",title:"WIDE RULED"},{mode:"graph",title:"GRAPH"}]
                    UiButton {objectName:"notesBackgroundChoice";property string backgroundMode:modelData.mode;label:modelData.title;selected:notes.pageBackground===backgroundMode;width:(menuItems.width-24*root.scaleUnit)/4;height:64*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.changeBackground(backgroundMode)}
                }
            }
            UiButton {objectName:"addNativeNotesPage";label:"+ ADD PAGE";width:parent.width;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.addPage()}
            UiButton {objectName:"deleteNativeNotesPage";label:"DELETE CURRENT PAGE";width:parent.width;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.confirmDelete("page")}
            UiButton {label:"CLOSE MENU";width:parent.width;height:68*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.menuOpen=false;root.refreshRequested()}}
        }
    }
    Rectangle {
        objectName:"notesConfirmation";visible:root.dialogMode.length>0;anchors.fill:parent;z:50;color:"white"
        MouseArea {anchors.fill:parent}
        Column {anchors.centerIn:parent;width:parent.width-80*root.scaleUnit;spacing:24*root.scaleUnit
            Text {width:parent.width;text:root.dialogMode==="new"?"Name your session":root.dialogMode==="rename"?"Rename session":root.dialogMode==="page"?"Are you sure you want to delete this page?":"Are you sure you want to delete "+root.selectedIds.length+" session"+(root.selectedIds.length===1?"":"s")+"?";wrapMode:Text.WordWrap;font.family:Style.Theme.headingFont;font.pixelSize:32*root.scaleUnit;font.bold:true}
            Rectangle {visible:root.dialogMode==="rename"||root.dialogMode==="new";width:parent.width;height:visible?78*root.scaleUnit:0;border.width:2;border.color:"#222";color:"white";TextInput {id:renameInput;objectName:"notesRenameInput";anchors.fill:parent;anchors.margins:14*root.scaleUnit;font.family:Style.Theme.bodyFont;font.pixelSize:30*root.scaleUnit;maximumLength:120;clip:true}}
            Row {spacing:20*root.scaleUnit
                UiButton {objectName:"notesConfirmDeleteOrRename";label:root.dialogMode==="new"?"CREATE":root.dialogMode==="rename"?"RENAME":"DELETE";enabled:(root.dialogMode!=="new"&&root.dialogMode!=="rename")||renameInput.text.trim().length>0;width:260*root.scaleUnit;height:76*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{if(root.dialogMode==="new"){root.createNamedSession();return}var ok=false;if(root.dialogMode==="rename")ok=notes.renameSession(root.renameId,renameInput.text);else if(root.dialogMode==="sessions"){ok=notes.deleteSessions(root.selectedIds);if(ok){root.selectedIds=[];root.galleryPage=0}}else if(root.dialogMode==="page")ok=notes.deletePage();if(ok)root.finishDialog()}}
                UiButton {objectName:"notesCancelDelete";label:"CANCEL";width:260*root.scaleUnit;height:76*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:root.finishDialog()}
            }
            Text {visible:notes.error.length>0;text:notes.error;width:parent.width;wrapMode:Text.WordWrap;font.family:Style.Theme.bodyFont;font.pixelSize:27*root.scaleUnit}
        }
    }
    Component.onCompleted:enter()
}
