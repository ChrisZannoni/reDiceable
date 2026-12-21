import QtQuick
import "style" as Style
import QtQuick.Window
import "file:/home/root/xovi/exthome/appload/diceleaf/native" as Native

Rectangle {
    id: app
    objectName:"reDiceableMain"
    property bool repaintPaper: false
    color: repaintPaper ? Style.Theme.paperFor("#F7F7F2") : Style.Theme.paperFor("#F7F7F3")
    signal close
    function unloading() { if(characterCreator.item&&characterCreator.item.visible)characterCreator.item.saveDraft();flushTypedDraft();if(page===7)finishInkPage();game.flushInk() }
    property var settledPaneStamps:({})
    property int geometryRevision:0
    readonly property real libraryPageHeight:scroller.height-pad*2
    property var game: Native.CharacterState {}
    Binding {target:Style.Theme;property:"name";value:app.game.appTheme}
    property var refreshService: null
    readonly property var refreshSettings:game.screenRefresh
    readonly property bool manualD20Enabled:refreshSettings.mode!=="always"&&!!refreshSettings.manual
    property string lastRefreshContext:""
    property int transitionsSinceRefresh:0
    property bool actionRefreshPending:false
    function collectPagePositions(item,out){
        if(!item||!item.visible)return
        var names=["pageNumber","pageIndex","step","stepIndex","documentPage","resultPage","columnIndex","partIndex","columnMode"],state=[]
        for(var i=0;i<names.length;i++){var value=item[names[i]];if(typeof value==="number"||typeof value==="boolean")state.push(names[i]+":"+value)}
        if(state.length)out.push((item.objectName||"")+"="+state.join(","))
        var children=item.children||[];for(var j=0;j<children.length;j++)collectPagePositions(children[j],out)
    }
    function refreshContext(){
        var positions=[];collectPagePositions(screenLoader.item,positions)
        var dialogs=[];for(var name in overlays){var view=overlays[name];if(view.item&&view.item.visible){dialogs.push(name);collectPagePositions(view.item,positions)}}
        return JSON.stringify([game.activeCharacterId,page,scroller.pageNumber,moreOpen,dialogs,positions])
    }
    function automaticRefreshDue(){
        var key=refreshContext(),initial=!lastRefreshContext.length,transition=!initial&&key!==lastRefreshContext
        lastRefreshContext=key
        if(transition)transitionsSinceRefresh++
        var action=actionRefreshPending;actionRefreshPending=false
        if(refreshSettings.mode==="never")return false
        if(refreshSettings.mode==="always"){transitionsSinceRefresh=0;return initial||transition||action}
        if(transition&&transitionsSinceRefresh>=Number(refreshSettings.interval)){transitionsSinceRefresh=0;return true}
        return false
    }
    function manualRefresh(){
        if(!manualD20Enabled)return false
        pauseBackground();refreshTimer.stop();refreshCommit.stop();refreshPending=false;awaitingRefreshFrame=false;actionRefreshPending=false;transitionsSinceRefresh=0;lastRefreshContext=refreshContext();clearGhosting(true);return true
    }
    function clearGhosting(force) {
        if (!app.visible || !app.Window.window || !app.Window.window.visible) return
        if (app.loadingMessage.length) return
        if (!force && app.page===13 && Qt.inputMethod.visible) return
        if (!force && !automaticRefreshDue()) return
        try {
            if (!refreshService)
                refreshService = Qt.createQmlObject('import QtQuick; import com.remarkable 1.0; QtObject { function refresh() { EPFramebuffer.clearGhosting(); console.log("Diceleaf: native full ghost-clearing refresh") } }', app, "DiceleafRefreshService")
            refreshService.refresh()
        } catch (error) { console.warn("Diceleaf refresh unavailable: " + error) }
    }
    property bool refreshPending:false
    property bool awaitingRefreshFrame:false
    property int visualRevision:0
    property int refreshFrameRevision:-1
    property int presentedRevision:-1
    function requestFullRefresh(reason) {
        if(reason==="action")actionRefreshPending=true
        refreshPending=true;awaitingRefreshFrame=false;refreshCommit.stop()
        if(!app.loadingMessage.length)refreshTimer.restart()
    }
    function visualLayoutChanged(){
        visualRevision++
        if(refreshPending){awaitingRefreshFrame=false;refreshCommit.stop();if(!loadingMessage.length)refreshTimer.restart()}
    }
    function waitForRefreshFrame(){
        if(!refreshPending)return
        if(navigationBusy||loadingMessage.length||scroller.layoutBusy||styleFontsPending()||visualWorkPending(app)){refreshTimer.restart();return}
        awaitingRefreshFrame=true;refreshFrameRevision=visualRevision
        if(app.Window.window)app.Window.window.update()
    }
    Connections {target:app.Window.window;function onFrameSwapped(){
        app.presentedRevision=app.visualRevision
        if(app.awaitingRefreshFrame){app.awaitingRefreshFrame=false;refreshCommit.restart()}
    }}
    Timer {id:refreshCommit;interval:24;onTriggered:{
        if(app.refreshFrameRevision!==app.visualRevision||app.navigationBusy||app.loadingMessage.length||scroller.layoutBusy||styleFontsPending()||visualWorkPending(app)){refreshTimer.restart();return}
        app.refreshPending=false;app.clearGhosting(false)
    }}
    // Listen to the action notification, not the result value: identical rerolls still need clearing.
    Connections {
        target: game
        function onChanged(){app.geometryRevision++;app.settledPaneStamps=({})}
        function onGuideChanged(){app.geometryRevision++;app.settledPaneStamps=({})}
        function onTurnChanged(){app.geometryRevision++;app.settledPaneStamps=({})}
        function onAppThemeChanged(){Qt.callLater(app.settlePageLayout);app.repaintPaper=!app.repaintPaper;app.requestFullRefresh("action")}
        function onRefreshSettingsChanged(){refreshTimer.stop();refreshCommit.stop();refreshPending=false;awaitingRefreshFrame=false;actionRefreshPending=false;transitionsSinceRefresh=0;lastRefreshContext=refreshContext()}
        function onCharacterSwitched() {
            nativeNotesDelay.stop();navigationDelay.stop();pageSettleDelay.stop();backgroundPreload.stop();requestedPage=-1
            screenLoader.resetCache()
            clearLoadingButton();loadingOwner=null;loadingMessage="";loadingError=false
            defensePopup.close();savingThrowPopup.close();spellcastingPopup.close();spellItemPopup.close();proficiencyPopup.close();restWizard.close();exhaustionPopup.close();app.pendingInventoryEdit=-1;app.editorReturnPage=-1;editorOverlay.close();profileEditor.close();profileDetails.visible=false;ruleReader.visible=false;characterCreator.close();armorTrainingPopup.visible=false;carryPopup.visible=false;hpPopup.visible=false;conditionsPopup.visible=false;coinPopup.visible=false;rollDetails.visible=false;notesSetup.close();catalogPicker.close();addEntryPopup.close();app.inkIndex=0;app.navigate(game.hasCharacter?0:11)
        }
        function onActionChanged() {
            app.pauseBackground()
            var roll=game.lastAction.roll
            if(roll && roll.dice && roll.dice.length) app.requestFullRefresh("action")
        }
    }
    function dismissKeyboard() { app.forceActiveFocus(); Qt.inputMethod.hide() }
    Component.onCompleted: {page=game.hasCharacter?0:11;screenLoader.ensure(page,false);requestFullRefresh()}
    Timer { id: refreshTimer; objectName:"ghostRefreshTimer"; interval: 160; onTriggered: app.waitForRefreshFrame() }
    onPageChanged: { addEntryPopup.close();moreOpen=false; repaintPaper=!repaintPaper; dismissKeyboard(); requestFullRefresh() }
    onInkIndexChanged: requestFullRefresh()
    visible: true
    width: Screen.width
    height: Screen.height

    readonly property alias pageViewport:scroller
    readonly property var overlays:({editorOverlay:editorOverlay,ruleReader:ruleReader,armorTrainingPopup:armorTrainingPopup,carryPopup:carryPopup,hpPopup:hpPopup,defensePopup:defensePopup,savingThrowPopup:savingThrowPopup,spellcastingPopup:spellcastingPopup,spellItemPopup:spellItemPopup,proficiencyPopup:proficiencyPopup,restWizard:restWizard,exhaustionPopup:exhaustionPopup,conditionsPopup:conditionsPopup,coinPopup:coinPopup,profileEditor:profileEditor,profileDetails:profileDetails,notebookRenameNotice:notebookRenameNotice,deleteCharacterDialog:deleteCharacterDialog,addEntryPopup:addEntryPopup,catalogPicker:catalogPicker,characterCreator:characterCreator,notesSetup:notesSetup,rollDetails:rollDetails})
    property int pendingInventoryEdit:-1
    property int editorReturnPage: -1
    function editCombatItem(index) {
        editorReturnPage=1
        pendingInventoryEdit=index;app.navigate(3)
    }
    function openRule(name,kind) {
        dismissKeyboard()
        var reference=game.referencePage(name,kind)
        if(reference>0)ruleReader.show(reference,name,"")
    }
    DeferredOverlay {
        id:editorOverlay;objectName:"editorOverlayLoader";anchors.fill:parent;z:80;coordinator:app
        viewSource:Qt.resolvedUrl("EditorOverlay.qml");loadingTitle:"editor"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit})})
        Connections {target:editorOverlay.item
            function onClosed(){if(app.editorReturnPage>=0){var target=app.editorReturnPage;app.editorReturnPage=-1;app.page=target}}
            function onRefreshRequested(){if(!editorOverlay.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:ruleReader;objectName:"ruleReaderLoader";anchors.fill:parent;z:100;coordinator:app
        viewSource:Qt.resolvedUrl("LibraryReader.qml");loadingTitle:"library page"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),libraryDirectory:game.libraryPageDirectory})
        Connections {target:ruleReader.item
            function onRefreshRequested(){if(!ruleReader.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:armorTrainingPopup;objectName:"armorTrainingPopupLoader";anchors.fill:parent;z:90;coordinator:app
        viewSource:Qt.resolvedUrl("ArmorTrainingPopup.qml");loadingTitle:"armor training"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:armorTrainingPopup.item
            function onRefreshRequested(){if(!armorTrainingPopup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:carryPopup;objectName:"carryPopupLoader";anchors.fill:parent;z:90;coordinator:app
        viewSource:Qt.resolvedUrl("CarryPopup.qml");loadingTitle:"carry"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:carryPopup.item
            function onRefreshRequested(){if(!carryPopup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:hpPopup;objectName:"hpPopupLoader";anchors.fill:parent;z:90;coordinator:app
        viewSource:Qt.resolvedUrl("HpPopup.qml");loadingTitle:"hp"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:hpPopup.item
            function onDeathSaveRequested(){savingThrowPopup.open(-1)}
            function onRefreshRequested(){if(!hpPopup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:defensePopup;objectName:"defensePopupLoader";anchors.fill:parent;z:97;coordinator:app
        viewSource:Qt.resolvedUrl("DefensePopup.qml");loadingTitle:"defense"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:defensePopup.item
            function onItemRequested(index){spellItemPopup.open(index)}
            function onRefreshRequested(){if(!defensePopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:savingThrowPopup;objectName:"savingThrowPopupLoader";anchors.fill:parent;z:98;coordinator:app
        viewSource:Qt.resolvedUrl("SavingThrowPopup.qml");loadingTitle:"saving throw"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:savingThrowPopup.item
            function onRefreshRequested(){if(!savingThrowPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:spellcastingPopup;objectName:"spellcastingPopupLoader";anchors.fill:parent;z:97;coordinator:app
        viewSource:Qt.resolvedUrl("SpellcastingPopup.qml");loadingTitle:"spellcasting"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:spellcastingPopup.item
            function onItemRequested(index){spellItemPopup.open(index)}
            function onRefreshRequested(){if(!spellcastingPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:spellItemPopup;objectName:"spellItemPopupLoader";anchors.fill:parent;z:99;coordinator:app
        viewSource:Qt.resolvedUrl("SpellItemPopup.qml");loadingTitle:"spell item"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:spellItemPopup.item
            function onRefreshRequested(){if(!spellItemPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:proficiencyPopup;objectName:"proficiencyPopupLoader";anchors.fill:parent;z:97;coordinator:app
        viewSource:Qt.resolvedUrl("ProficiencyPopup.qml");loadingTitle:"proficiency"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:proficiencyPopup.item
            function onRefreshRequested(){if(!proficiencyPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:restWizard;objectName:"restWizardLoader";anchors.fill:parent;z:97;coordinator:app
        viewSource:Qt.resolvedUrl("RestWizard.qml");loadingTitle:"rest guide"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:restWizard.item
            function onRefreshRequested(){if(!restWizard.shouldRefresh())return;app.requestFullRefresh()}
            function onRuleRequested(page,heading){ruleReader.show(page,heading,"")}
        }
    }
    DeferredOverlay {
        id:exhaustionPopup;objectName:"exhaustionPopupLoader";anchors.fill:parent;z:95;coordinator:app
        viewSource:Qt.resolvedUrl("ExhaustionPopup.qml");loadingTitle:"exhaustion"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:exhaustionPopup.item
            function onRefreshRequested(){if(!exhaustionPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:conditionsPopup;objectName:"conditionsPopupLoader";anchors.fill:parent;z:90;coordinator:app
        viewSource:Qt.resolvedUrl("ConditionsPopup.qml");loadingTitle:"conditions"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:conditionsPopup.item
            function onExhaustionRequested(){exhaustionPopup.open()}
            function onRefreshRequested(){if(!conditionsPopup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:coinPopup;objectName:"coinPopupLoader";anchors.fill:parent;z:90;coordinator:app
        viewSource:Qt.resolvedUrl("CoinPopup.qml");loadingTitle:"coin"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:coinPopup.item
            function onRefreshRequested(){if(!coinPopup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:profileEditor;objectName:"profileEditorLoader";anchors.fill:parent;z:96;coordinator:app
        viewSource:Qt.resolvedUrl("ProfileEditor.qml");loadingTitle:"character editor"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:profileEditor.item
            function onNotebookRenameRequested(name){notebookRenameNotice.open(name)}
            function onRefreshRequested(){if(!profileEditor.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:profileDetails;objectName:"profileDetailsLoader";anchors.fill:parent;z:94;coordinator:app
        viewSource:Qt.resolvedUrl("ProfileDetails.qml");loadingTitle:"details"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit})})
        Connections {target:profileDetails.item
            function onEditRequested(kind,title,fields,index){profileEditor.openEditor(kind,title,fields,index)}
            function onRefreshRequested(){if(!profileDetails.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:notebookRenameNotice;objectName:"notebookRenameNoticeLoader";anchors.fill:parent;z:107;coordinator:app
        viewSource:Qt.resolvedUrl("NotebookRenameNotice.qml");loadingTitle:"notebook rename notice"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit})})
        Connections {target:notebookRenameNotice.item
            function onRefreshRequested(){if(!notebookRenameNotice.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:deleteCharacterDialog;objectName:"deleteCharacterDialogLoader";anchors.fill:parent;z:105;coordinator:app
        viewSource:Qt.resolvedUrl("DeleteCharacterDialog.qml");loadingTitle:"delete character dialog"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:deleteCharacterDialog.item
            function onRefreshRequested(){if(!deleteCharacterDialog.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:addEntryPopup;objectName:"addEntryPopupLoader";anchors.fill:parent;z:102;coordinator:app
        viewSource:Qt.resolvedUrl("AddEntryPopup.qml");loadingTitle:"add entry"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit})})
        Connections {target:addEntryPopup.item
            function onLibraryRequested(kind){app.openCatalog(kind,"")}
            function onNewRequested(kind,owner){if(!owner)return;if(kind==="spell")owner.selectSpell(-1);else owner.editItem(-1)}
            function onRefreshRequested(){if(!addEntryPopup.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    property var catalogClassMemo:({names:null})
    function catalogClass(){
        if(!catalogClassMemo.names){var names=[],classes=game.creationClasses;for(var j=0;j<classes.length;j++)names.push(classes[j].name);catalogClassMemo.names=names}
        var name=c.className||c.classLevel||"Custom"
        for(var i=0;i<catalogClassMemo.names.length;i++)if(name===catalogClassMemo.names[i]||name.indexOf(catalogClassMemo.names[i]+" ")===0)return catalogClassMemo.names[i]
        return "Custom"
    }
    function openCatalog(kind,query,guide){guidedSpellBucket="";catalogPicker.perform("open",[kind,catalogClass(),Number(c.level)||1,false,query||""],function(picker){if(guide)picker.showGuide=true})}
    property string guidedSpellBucket:""
    DeferredOverlay {
        id:catalogPicker;objectName:"catalogPickerLoader";anchors.fill:parent;z:99;coordinator:app
        deferReadyOperations:true
        viewSource:Qt.resolvedUrl("CatalogPicker.qml");loadingTitle:"library catalog"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game,kind:"spell",className:Qt.binding(function(){return app.catalogClass()}),characterLevel:Qt.binding(function(){return Number(app.c.level)||1}),maxLevel:Qt.binding(function(){return Number(game.spellCreationGuide(app.catalogClass(),Number(app.c.level)||1).maxSpellLevel)}),selectedIds:Qt.binding(function(){return characterCreator.draft.catalogSpells||[]})})
        Connections {target:catalogPicker.item
            function onPicked(id,quantity){if(guidedSpellBucket.length)characterCreator.assignSpellGroup(id,guidedSpellBucket);characterCreator.addCatalog(id,quantity)}
            function onCountersRequested(text){characterCreator.addCounters(text)}
            function onRuleRequested(page,heading){ruleReader.show(page,heading,"")}
            function onRefreshRequested(){if(!catalogPicker.shouldRefresh())return;app.requestFullRefresh()}
        }
    }
    DeferredOverlay {
        id:characterCreator;objectName:"characterCreatorLoader";anchors.fill:parent;z:98;coordinator:app
        viewSource:Qt.resolvedUrl("CharacterCreator.qml");loadingTitle:"character creation"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:characterCreator.item
            function onRefreshRequested(){if(!characterCreator.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
            function onRuleRequested(page,heading){ruleReader.show(page,heading,"")}
            function onDraftSaved(){if(!characterCreator.item.finishing)app.navigate(11)}
            function onCreated(){app.navigate(0)}
            function onGuidedSpellsRequested(bucket,cls,minLevel,maxLevel,prompt){
                guidedSpellBucket=bucket
                catalogPicker.perform("open",["spell",cls,Number(characterCreator.draft.level)||1,true,""],function(picker){
                    picker.minLevel=minLevel;picker.maxLevel=maxLevel;picker.lockFilters=true;picker.ritualOnly=bucket==="tomeRitual"
                    if(bucket==="class"&&characterCreator.draft.classChoice==="Bard"&&Number(characterCreator.draft.level)>=10)picker.allowedClasses=["Bard","Cleric","Druid","Wizard"]
                    picker.excludeOtherSelections=bucket.indexOf("tome")===0
                    picker.selectionIds=Qt.binding(function(){return characterCreator.groupIds(guidedSpellBucket)})
                    picker.selectionPrompt=prompt
                })
            }
            function onCatalogRequested(kind,guideOnly){guidedSpellBucket="";catalogPicker.perform("open",[kind,characterCreator.draft.classChoice,Number(characterCreator.draft.level)||1,true,""],function(picker){picker.showGuide=guideOnly})}
        }
    }
    DeferredOverlay {
        id:notesSetup;objectName:"notesSetupLoader";anchors.fill:parent;z:99;coordinator:app
        viewSource:Qt.resolvedUrl("NotesSetup.qml");loadingTitle:"native notes setup"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),game:app.game})
        Connections {target:notesSetup.item
            function onOpened(){app.exitApp()}
            function onRefreshRequested(){if(!notesSetup.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }
    function exitApp(){if(characterCreator.item&&characterCreator.item.visible&&!characterCreator.item.saveDraft())return;if(flushTypedDraft())app.close()}
    function editCharacterDetails(){if(!flushTypedDraft())return;dismissKeyboard();profileEditor.openEditor("identity","Character details",[{key:"name",label:"Character name",value:c.name||""},{key:"classLevel",label:"Class and level (e.g., Wizard 3)",value:c.classLevel||""},{key:"species",label:"Species",value:c.species||""}],-1)}
    function openNotes(){if(!flushTypedDraft())return;moreOpen=false;dismissKeyboard();beginLoading(nativeNotesDelay,"native notes");nativeNotesDelay.restart()}
    Timer {id:nativeNotesDelay;interval:160;onTriggered:{if(game.nativeNotebookExists()){var opened=game.openNativeNotes();app.finishLoading(nativeNotesDelay);if(opened)app.exitApp()}else{notesSetup.open();app.finishLoading(nativeNotesDelay)}}}
    property real scaleUnit: Math.max(0.55, Math.min(width / 1404, height / 1872))
    property real pad: 36 * scaleUnit
    property var c: game.character
    property int page: game.hasCharacter?0:11
    property var tabNames: ["COMBAT", "SPELLS", "INVENTORY", game.typedNotesOnNav?"TYPED NOTES":"NOTES"]
    property var tabPages: [1,2,3,game.typedNotesOnNav?13:7]
    property bool moreOpen: false
    function flushTypedDraft(){return app.page!==13||!screenLoader.item||!screenLoader.item.saveDraft||screenLoader.item.saveDraft()}
    property var actionButton:null
    property var loadingButton:null
    property var loadingOwner:null
    property string loadingMessage:""
    property bool loadingError:false
    property int requestedPage:-1
    property var visitedPages:({})
    readonly property bool openingLibrary:requestedPage===5
    readonly property bool navigationBusy:requestedPage>=0||(page!==7&&screenLoader.status!==Loader.Ready)
    property double lastActivity:Date.now()
    function pauseBackground(){lastActivity=Date.now();backgroundPreload.interval=800;backgroundPreload.restart()}
    function continueBackground(){backgroundPreload.interval=160;backgroundPreload.restart()}
    function beginButtonAction(button){actionButton=button;pauseBackground()}
    function endButtonAction(button){if(actionButton===button)actionButton=null}
    function clearLoadingButton(){try{if(loadingButton)loadingButton.loading=false}catch(error){}loadingButton=null}
    function beginLoading(owner,title){
        refreshTimer.stop()
        var origin=actionButton||loadingButton
        clearLoadingButton();loadingOwner=owner;loadingMessage="LOADING "+title.toUpperCase()+"…";loadingError=false
        if(origin){loadingButton=origin;try{loadingButton.loading=true}catch(error){loadingButton=null}}
    }
    function finishLoading(owner){if(loadingOwner!==owner)return;clearLoadingButton();loadingOwner=null;loadingMessage="";loadingError=false;requestFullRefresh()}
    function loadingFailed(owner,message){if(loadingOwner!==owner)return;clearLoadingButton();loadingOwner=null;loadingMessage=message;loadingError=true;requestedPage=-1}
    function pageSource(number){var sources=["pages/SheetPane.qml", "pages/CombatPane.qml", "pages/SpellsPane.qml", "pages/InventoryPane.qml", "pages/AdvancementPane.qml", "pages/LibraryPane.qml", "pages/DicePane.qml", "", "pages/FeaturesPane.qml", "pages/TrainingPane.qml", "pages/BackgroundPane.qml", "pages/CharactersPane.qml", "pages/AboutPane.qml", "pages/TypedNotesPane.qml", "pages/SettingsPane.qml"];return sources[number]?Qt.resolvedUrl(sources[number]):""}
    function pageTitle(number){return ["Sheet","Combat","Spells","Inventory","Level Up","Library","Dice","Beta Notes","Features","Proficiencies","Background","Characters","About","Typed Notes","Settings / Backup"][number]||"screen"}
    Timer {id:navigationDelay;interval:160;onTriggered:{var target=app.requestedPage;screenLoader.ensure(target,true);app.page=target;scroller.contentY=0;if(screenLoader.status===Loader.Ready||app.page===7)pageSettleDelay.restart()}}
    Timer {id:pageSettleDelay;interval:24;onTriggered:app.pageReady()}
    property bool changingTheme:false
    property string pendingTheme:""
    property string themeLayoutSignature:""
    property int themeStablePasses:0
    function changeTheme(theme){
        if(changingTheme||theme===game.appTheme)return
        changingTheme=true;pendingTheme=theme;themeStablePasses=0;themeLayoutSignature=""
        beginLoading(themeChangeDelay,"APP STYLE");themeChangeDelay.start()
    }
    function styleFontsPending(){return Style.Theme.name==="journal"&&(Style.Theme.journalRegular.status===FontLoader.Loading||Style.Theme.journalBold.status===FontLoader.Loading)}
    function visualWorkPending(item){
        if(!item||!item.visible)return false
        if(item.busy===true||item.rolling===true||item.opening===true||item.layoutBusy===true)return true
        if(item instanceof Loader&&item.active&&item.status===Loader.Loading)return true
        for(var i=0;i<item.children.length;i++)if(visualWorkPending(item.children[i]))return true
        return false
    }
    Timer {id:themeChangeDelay;interval:80;onTriggered:{
        if(!game.setAppTheme(app.pendingTheme)){app.changingTheme=false;app.loadingFailed(themeChangeDelay,game.characterError);return}
        app.settlePageLayout();themeLayoutDelay.restart()
    }}
    Timer {id:themeLayoutDelay;interval:80;onTriggered:{
        var signature=JSON.stringify([scroller.contentHeight,scroller.sheets,Style.Theme.handwritingFont])
        if(signature===app.themeLayoutSignature&&!scroller.layoutBusy&&!app.styleFontsPending()&&!app.visualWorkPending(screenLoader.item))app.themeStablePasses++
        else{app.themeLayoutSignature=signature;app.themeStablePasses=0}
        if(app.themeStablePasses<2){themeLayoutDelay.restart();return}
        app.changingTheme=false;app.finishLoading(themeChangeDelay)
    }}
    function settlePositioners(item){
        if(!item||!item.visible)return
        for(var i=0;i<item.children.length;i++)settlePositioners(item.children[i])
        if(item instanceof Column||item instanceof Row||item instanceof Grid||item instanceof Flow)item.forceLayout()
    }
    function settlePageLayout(){
        var pane=screenLoader.item
        var stamp=JSON.stringify([geometryRevision,Style.Theme.name,Style.Theme.handwritingFont,body.width,pane?pane.implicitHeight:0])
        if(settledPaneStamps[page]!==stamp){
            settlePositioners(pane)
            var stamps=Object.assign({},settledPaneStamps)
            stamps[page]=JSON.stringify([geometryRevision,Style.Theme.name,Style.Theme.handwritingFont,body.width,pane?pane.implicitHeight:0]);settledPaneStamps=stamps
        }
        body.forceLayout();scroller.rebuildPages()
    }
    function pageReady(){
        if(requestedPage>=0&&page!==requestedPage)return
        if(page!==7&&screenLoader.status!==Loader.Ready)return
        navigationDelay.stop()
        if(page===3&&pendingInventoryEdit>=0&&screenLoader.item){var index=pendingInventoryEdit;pendingInventoryEdit=-1;screenLoader.item.editItem(index)}
        settlePageLayout()
        var visited=Object.assign({},visitedPages);visited[page]=true;visitedPages=visited;requestedPage=-1;finishLoading(screenLoader);pauseBackground()
    }
    Rectangle {objectName:"openingLibraryNotice";visible:app.loadingMessage.length>0;anchors.fill:parent;z:200;color:Style.Theme.paperFor("#F7F7F2")
        Text {font.family:Style.Theme.headingFont;anchors.centerIn:parent;width:parent.width-80*app.scaleUnit;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;text:app.loadingMessage;font.pixelSize:38*app.scaleUnit;font.bold:true}
        MouseArea {anchors.fill:parent}
        UiButton {visible:app.loadingError;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:60*app.scaleUnit;label:"BACK";onActivated:{app.loadingMessage="";app.loadingError=false;app.requestFullRefresh()}}
    }
    function navigate(target){
        if(characterCreator.item&&characterCreator.item.visible&&!characterCreator.item.finishing)return
        if(page===target&&requestedPage<0&&screenLoader.isReady(target)){
            if(moreOpen){moreOpen=false;requestFullRefresh()}
            return
        }
        if(!flushTypedDraft())return
        pauseBackground()
        // A pending menu-opening refresh belongs to the old view, not the destination.
        refreshTimer.stop()
        if(loadingOwner&&loadingOwner!==screenLoader&&typeof loadingOwner.close==="function")loadingOwner.close()
        moreOpen=false;dismissKeyboard()
        if(screenLoader.isReady(target)){
            navigationDelay.stop();pageSettleDelay.stop();requestedPage=-1
            if(loadingOwner===screenLoader)finishLoading(screenLoader)
            page=target;scroller.contentY=0;pageReady();requestFullRefresh();return
        }
        navigationDelay.stop();pageSettleDelay.stop();requestedPage=target;beginLoading(screenLoader,pageTitle(target))
        navigationDelay.interval=visitedPages[target]?0:160;navigationDelay.restart()
    }
    // Retain page instances. Only the foreground page participates in layout/input.
    QtObject {
        id:screenLoader;objectName:"screenLoader"
        property var panes:[]
        readonly property var current:panes[app.page]||null
        readonly property var item:current?current.item:null
        readonly property int status:current?current.status:Loader.Null
        function isReady(number){var pane=panes[number];return number===7||!!(pane&&pane.status===Loader.Ready)}
        function ensure(number,retry){
            if(number===7)return
            var pane=panes[number]
            if(!pane){pane=cachedPaneFactory.createObject(body,{paneIndex:number});var updated=panes.slice();updated[number]=pane;panes=updated}
            if(retry&&pane.status===Loader.Error)pane.active=false
            pane.active=true
        }
        function resetCache(){var old=panes;panes=[];for(var i=0;i<old.length;i++){var pane=old[i];if(pane){pane.active=false;pane.destroy()}}}
        function preloadNext(){
            if(Date.now()-app.lastActivity<800||app.navigationBusy||app.loadingMessage.length||Qt.inputMethod.visible||app.moreOpen||app.page===7){backgroundPreload.restart();return}
            var focus=app.Window.window?app.Window.window.activeFocusItem:null
            if(focus&&typeof focus.cursorPosition!=="undefined"){backgroundPreload.restart();return}
            var dialogs=app.overlays;for(var key in dialogs){var dialog=dialogs[key];if(dialog.item&&dialog.item.visible){backgroundPreload.restart();return}}
            for(var dialogKey in dialogs){if(dialogs[dialogKey].preloading)return}
            for(var i=0;i<15;i++){var pending=panes[i];if(pending&&pending.status===Loader.Loading)return}
            for(var early=1;early<=3;early++){if(!panes[early]){ensure(early,false);return}}
            if(catalogPicker.preloading)return
            if(!catalogPicker.ready&&!catalogPicker.preloadFailed){catalogPicker.preload();return}
            if(catalogPicker.ready&&!catalogPicker.item.preparedFor(app.catalogClass(),Number(app.c.level)||1)){
                catalogPicker.item.prepareBackground(app.catalogClass(),Number(app.c.level)||1);app.continueBackground();return
            }
            var order=[[6,savingThrowPopup],[13,hpPopup],[8,defensePopup],[9,spellcastingPopup],[10,conditionsPopup],[4,restWizard],[5,coinPopup],[11,armorTrainingPopup],[12,exhaustionPopup],[14,proficiencyPopup],[0,spellItemPopup]]
            for(var j=0;j<order.length;j++){
                if(!panes[order[j][0]]){ensure(order[j][0],false);return}
                var popup=order[j][1]
                if(!popup.ready&&!popup.preloadFailed){popup.preload();return}
            }
            for(var remaining in dialogs){var view=dialogs[remaining];if(!view.ready&&!view.preloadFailed){view.preload();return}}
        }
    }
    Timer {id:backgroundPreload;objectName:"backgroundPreloadTimer";interval:800;onTriggered:screenLoader.preloadNext()}
    property int settingsReturnPage:0
    function openSettings(){if(page===14&&requestedPage<0){navigate(14);return}settingsReturnPage=page;navigate(14)}
    property int aboutReturnPage:0
    function openAbout() {if(page===12&&requestedPage<0){navigate(12);return}aboutReturnPage=page;navigate(12)}
    function openOldNotes() {if(page===7&&requestedPage<0){navigate(7);return}if(!flushTypedDraft())return;notesReturnPage=page;navigate(7)}
    function openBackupNotes() { openOldNotes() }
    property int inkIndex: 0
    property int notesReturnPage: 0
    property bool confirmClearInk: false
    property bool confirmDeleteInk: false
    function resetInkWarnings() {confirmClearInk=false;confirmDeleteInk=false}
    function inkPageTitle() {
        var pages = c.inkPages || [];
        return (pages[inkIndex] && pages[inkIndex].title) || "Session notes";
    }
    function saveInkTitle() {
        if (!(c.inkPages || []).length) return;
        game.setInkPageTitle(inkIndex,notePageTitle.text);
        if(!fullPageInk.inputActive())game.flushInk();
    }
    function finishInkPage(){fullPageInk.flushInput();saveInkTitle();game.flushInk()}
    function showInkPage(index) {
        resetInkWarnings(); finishInkPage();
        inkIndex = Math.max(0, Math.min((c.inkPages||[]).length-1, index));
        notePageTitle.text = inkPageTitle();
    }
    function coinTotal() {
        var money=game.currency
        var copper=Number(money.CP||0)+10*Number(money.SP||0)+50*Number(money.EP||0)+100*Number(money.GP||0)+1000*Number(money.PP||0)
        return (copper/100).toFixed(2).replace(/\.00$/, "").replace(/(\.\d)0$/, "$1")+" GP"
    }
    function signed(v) { return v >= 0 ? "+" + v : "" + v }
    function abilityModifier(ab) {var a=c.abilities||[];for(var i=0;i<a.length;i++)if(a[i].name===ab)return Number(a[i].modifier||0);return 0}
    function hitFromWeapon(it) {return abilityModifier(it.attackAbility||"STR")+(it.proficient?Number(c.proficiencyBonus||0):0)+Number(it.attackBonus||0)-Number(c.exhaustionD20Penalty||0)}
    function mainDamage(it) {var x=(it.damageAbility?abilityModifier(it.attackAbility||"STR"):0)+Number(it.damageBonus||0);return (it.damageDice||"1d6")+(x?signed(x):"")}
    function itemNeedsAttunement(item){var settings=item.spellBonus||{},rules=game.spellItemRules(item.name||"");return settings.custom?settings.attunementRequired===true:rules.attunementRequired===true}
    function hasHand(item, hand) {return (item.equippedHands||[]).indexOf(hand)>=0}
    function equippedName(slot, hand) {var items=c.inventory||[];for(var i=0;i<items.length;i++)if(items[i].equipSlot===slot&&items[i].equipped&&items[i].qty>0&&(slot!=="weapon"||hasHand(items[i],hand||"main")))return items[i].name;return "None"}
    function isWeaponBlocked(it) {return !!it.twoHandedWeapon&&(equippedName("shield")!=="None"||equippedName("weapon","off")!=="None")}
    function weaponDisadv(it) {
        if(!it.heavyWeapon)return false
        var req=it.rangedWeapon?"DEX":"STR", score=10
        for(var i=0;i<(c.abilities||[]).length;i++)if(c.abilities[i].name===req)score=Number(c.abilities[i].score)
        return score<13
    }
    function lightExtraDamage(it) {var x=(it.damageAbility?(c.twoWeaponFightingStyle?abilityModifier(it.attackAbility||"STR"):Math.min(0,abilityModifier(it.attackAbility||"STR"))):0)+Number(it.damageBonus||0);return (it.damageDice||"1d6")+(x?signed(x):"")}


    function isBonusSpell(s) {return (String(s.time||"").toLowerCase().indexOf("bonus")>=0 || String(s.time||"").toLowerCase()==="1ba" || String(s.time||"").toLowerCase()==="ba")}
    function spellTiming(s) {var t=String(s.time||"").toLowerCase();return (t.indexOf("bonus")>=0||t==="1ba"||t==="ba")?"bonus":t.indexOf("reaction")>=0?"reaction":t.indexOf("action")>=0?"action":"other"}
    function bonusSpellEntries(){var out=[],sp=c.spells||[];for(var i=0;i<sp.length;i++)if(isBonusSpell(sp[i]))out.push({spell:sp[i],index:i});return out}
    function turn() {var state=game.turn;return state&&state.number!==undefined?state:{number:1,bonusUsed:false,actionUsed:false,lightTriggered:false,lightExtraUsed:false,flameActive:false}}
    function inConditions(n) { return c.activeConditions && c.activeConditions.indexOf(n) >= 0 }
    function freeSpellResource(s) {
        var mode = s.casting || "pact";
        if (mode !== "resource" && mode !== "free-or-pact") return null;
        var key = s.resourceName || (mode === "resource" && s.name === "Misty Step" ? "Fey Step (Misty Step)" : s.name + " (free cast)");
        var list = c.resources || [];
        for (var i = 0; i < list.length; ++i) if (list[i].name === key) return list[i];
        return null;
    }
    function spellStatus(s) {
        if(s.prepared===false)return {ready:false,primaryReady:false,freeReady:false,label:"NOT PREPARED"};
        var mode = s.casting || "pact", res = freeSpellResource(s);
        var freeRemaining = res ? Math.max(0, Number(res.max)-Number(res.used)) : 0;
        var freeMax = res ? Number(res.max) : 0;
        var freeReady = (mode === "resource" || mode === "free-or-pact") && freeRemaining > 0;
        var pactRemaining = Math.max(0,Number(c.pactMax)-Number(c.pactUsed));
        var slotLevelOK = Number(s.level||0) <= Number(c.pactLevel||0);
        var pactReady = (mode === "pact" || mode === "free-or-pact") && pactRemaining > 0 && slotLevelOK;
        var atWill = mode === "atwill";
        var blocked = !!c.spellcastingBlocked;
        var timing=spellTiming(s), now=turn();
        var turnBlocked=(timing==="bonus"&&now.bonusUsed)||(timing==="action"&&now.actionUsed);
        var ready = !blocked && !turnBlocked && (atWill || mode==="manual" || freeReady || pactReady);
        var label = mode==="manual" ? "READY · MANUAL SLOT TRACKING" : atWill ? "READY · AT WILL" : freeReady && pactReady ? "READY · FREE + PACT" : freeReady ? "READY · FREE CAST" : pactReady ? "READY · PACT SLOT" : "UNAVAILABLE · REST / RESOURCE REQUIRED";
        if (!ready && (mode === "pact" || mode === "free-or-pact") && !slotLevelOK) label = "UNAVAILABLE · SLOT LEVEL TOO LOW";
        if (blocked) label = "UNAVAILABLE · UNTRAINED ARMOR";
        else if (turnBlocked) label = timing==="bonus"?"UNAVAILABLE · BONUS ACTION USED":"UNAVAILABLE · ACTION USED";
        return {ready:ready,freeReady:freeReady&&!blocked&&!turnBlocked,pactReady:pactReady&&!blocked&&!turnBlocked,primaryReady:!blocked&&!turnBlocked&&(atWill||mode==="manual"||(mode==="resource"?freeReady:pactReady)),freeRemaining:freeRemaining,freeMax:freeMax,pactRemaining:pactRemaining,atWill:atWill&&!blocked&&!turnBlocked,label:label};
    }

    Rectangle {
        id: top
        objectName:"characterHeader"
        visible: app.page !== 7 && app.page !== 11 && app.page !== 12 && app.page !== 14
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 168 * scaleUnit
        color: Style.Theme.paperFor("#F7F7F2")
        Rectangle {
            id:characterButton
            objectName:"sheetShortcut"
            property bool selected:app.page===0
            signal activated()
            x:12*scaleUnit;y:12*scaleUnit
            width:parent.width/2-82*scaleUnit;height:144*scaleUnit
            radius:Style.Theme.radius(12)*scaleUnit;color:Style.Theme.name==="journal"?"transparent":selected?"#171717":Style.Theme.paperFor("#F7F7F2")
            border.color:"#171717";border.width:Style.Theme.name==="minimal"?0:Style.Theme.lineWidth(selected?3*scaleUnit:1*scaleUnit)
            onActivated:app.navigate(0)
            Text {font.family:Style.Theme.headingFont;x:12*scaleUnit;y:3*scaleUnit;width:parent.width-148*scaleUnit;text:"reDiceable · SHEET";font.pixelSize:21*scaleUnit;font.bold:true;color:Style.Theme.name==="journal"?"#555555":characterButton.selected?"#DDDDDD":"#555555"}
            Text {font.family:Style.Theme.bodyFont;
                id:characterName;objectName:"characterName"
                x:12*scaleUnit;y:26*scaleUnit;width:parent.width-24*scaleUnit
                text:app.requestedPage===0?"LOADING…":c.name||"Adventurer";elide:Text.ElideRight
                font.pixelSize:66*scaleUnit;font.bold:true;font.underline:Style.Theme.name==="journal"&&characterButton.selected;color:Style.Theme.name==="journal"?"#171717":characterButton.selected?"white":"#171717"
            }
            Text {font.family:Style.Theme.bodyFont;
                x:12*scaleUnit;y:103*scaleUnit;width:parent.width-24*scaleUnit
                text:(c.classLevel||"")+"   |   "+(c.species||"");elide:Text.ElideRight
                font.pixelSize:31*scaleUnit;color:Style.Theme.name==="journal"?"#404040":characterButton.selected?"white":"#404040"
            }
            MouseArea {anchors.fill:parent;onClicked:characterButton.activated()}
            UiButton {objectName:"editCharacterDetailsButton";z:2;anchors.right:parent.right;anchors.rightMargin:8*scaleUnit;anchors.top:parent.top;anchors.topMargin:4*scaleUnit;label:"EDIT";width:120*scaleUnit;height:34*scaleUnit;fontSize:19*scaleUnit;onActivated:app.editCharacterDetails()}
        }
        Item {
            objectName: "diceShortcut"
            x:(parent.width-width)/2;y:(parent.height-height)/2
            width:100*scaleUnit;height:100*scaleUnit
            Canvas {
                id: diceFace
                anchors.fill:parent
                // Async startup can create this canvas before it has a visible surface.
                function repaintWhenReady(){if(available&&visible&&width>0&&height>0)requestPaint()}
                onAvailableChanged:repaintWhenReady()
                onVisibleChanged:repaintWhenReady()
                onWidthChanged:repaintWhenReady()
                onHeightChanged:repaintWhenReady()
                Component.onCompleted:Qt.callLater(repaintWhenReady)
                onPaint: {
                    var c=getContext("2d"),w=width,h=height
                    c.clearRect(0,0,w,h);c.strokeStyle="#171717";c.fillStyle=app.page===6?"#171717":"#FFFFFF";c.lineWidth=3*app.scaleUnit
                    c.beginPath();c.moveTo(w*.5,h*.03);c.lineTo(w*.94,h*.25);c.lineTo(w*.94,h*.75);c.lineTo(w*.5,h*.97);c.lineTo(w*.06,h*.75);c.lineTo(w*.06,h*.25);c.closePath();c.fill();c.stroke()
                    c.beginPath();c.moveTo(w*.5,h*.03);c.lineTo(w*.22,h*.68);c.lineTo(w*.78,h*.68);c.closePath();c.moveTo(w*.06,h*.25);c.lineTo(w*.22,h*.68);c.lineTo(w*.5,h*.97);c.lineTo(w*.78,h*.68);c.lineTo(w*.94,h*.25);c.moveTo(w*.06,h*.75);c.lineTo(w*.22,h*.68);c.moveTo(w*.94,h*.75);c.lineTo(w*.78,h*.68);c.stroke()
                }
                Connections {target:app;function onPageChanged(){diceFace.requestPaint()}}
                Text {font.family:Style.Theme.headingFont;anchors.centerIn:parent;anchors.verticalCenterOffset:5*app.scaleUnit;text:app.requestedPage===6?"LOADING":"20";font.bold:true;font.pixelSize:(app.requestedPage===6?15:29)*app.scaleUnit;color:app.page===6?"white":"#171717"}
            }
            MouseArea {objectName:"d20TapArea";anchors.fill:parent;property bool held:false;pressAndHoldInterval:700
                onPressed:held=false
                onPressAndHold:function(mouse){if(app.manualD20Enabled){held=true;app.manualRefresh()}else mouse.accepted=false}
                onClicked:if(!held)app.navigate(6)
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 3 * scaleUnit
            color: "#1A1A1A"
        }
    }

    Grid {
        id: tabs
        objectName:"mainTabs"
        visible: app.page !== 7 && app.page !== 11 && app.page !== 12 && app.page !== 14
        anchors.top: top.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12 * scaleUnit
        columns: 5
        columnSpacing: 6 * scaleUnit
        rowSpacing: 6 * scaleUnit
        height: 64 * scaleUnit
        Repeater {
            model: tabNames
            UiButton {
                label: modelData
                objectName:"mainNav"+index
                journalNavigation:true
                selected:page === app.tabPages[index]
                dark: page === app.tabPages[index]
                acceptsTap:app.page!==app.tabPages[index]||app.requestedPage>=0
                width: (tabs.width - tabs.columnSpacing*4) / 5
                height: 64 * scaleUnit
                fontSize: 22 * scaleUnit
                onActivated: {
                    if (app.tabPages[index] === 7) {
                        app.openNotes()
                        return
                    }
                    app.navigate(app.tabPages[index])
                }
            }
        }
        UiButton {objectName:"moreButton";journalNavigation:true;label:"…";width:(tabs.width-tabs.columnSpacing*4)/5;height:64*scaleUnit;fontSize:38*scaleUnit;dark:app.moreOpen;selected:[4,5,7,8,9,10,11,12,14].indexOf(app.page)>=0||(app.page===13&&!game.typedNotesOnNav);onActivated:{app.moreOpen=!app.moreOpen;app.requestFullRefresh()}}
    }

    Rectangle {
        id:standaloneHeader
        objectName:"standaloneHeader"
        visible:app.page===11||app.page===12||app.page===14
        anchors.top:parent.top;anchors.left:parent.left;anchors.right:parent.right;height:104*scaleUnit;color:Style.Theme.paperFor("#F7F7F2")
        Row {anchors.left:parent.left;anchors.top:parent.top;anchors.margins:18*scaleUnit;spacing:18*scaleUnit;height:70*scaleUnit
            UiButton {objectName:"aboutBackButton";visible:app.page===12||app.page===14;label:"BACK";width:220*scaleUnit;height:parent.height;fontSize:27*scaleUnit;onActivated:app.navigate(app.page===14?app.settingsReturnPage:app.aboutReturnPage)}
            UiButton {objectName:"charactersExitButton";label:"RETURN TO REMARKABLE";width:440*scaleUnit;height:parent.height;fontSize:26*scaleUnit;onActivated:app.exitApp()}
        }
        Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:2*scaleUnit;color:"#222"}
    }

    PagedView {
                onPageTurned: if(app.page!==13) app.requestFullRefresh()
        id: scroller
        onVisualLayoutChanged:app.visualLayoutChanged()
        journalLineSpacing:48*app.scaleUnit
        journalGridOrigin:body.y+scroller.contentTopMargin-8*app.scaleUnit
        backgroundPhase: app.repaintPaper
        layoutKey: app.page
        objectName: "mainViewport"
        contentTopMargin:(app.page===2||app.page===4)?18*scaleUnit:0
        showControls: page!==5&&page!==13&&((page!==0&&page!==11&&page!==12&&page!==14) || contentHeight>height)
        visible: app.page !== 7
        anchors.top: (app.page===11||app.page===12||app.page===14)?standaloneHeader.bottom:tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: width
        contentHeight:app.page===13?height:body.implicitHeight+(app.page===0?pad:pad*2)
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            x: app.page===13?12*scaleUnit:pad
            y:app.page===13?12*scaleUnit:(app.page===2||app.page===4)?0:pad/2
            width: scroller.width - 2 * (app.page===13?12*scaleUnit:pad)
            spacing: 12 * scaleUnit

        }
    }

    Component {
        id:cachedPaneFactory
        Loader {
                    property int paneIndex:0
                    property var shell:app
                    objectName:"cachedScreen"+paneIndex
                    width:body.width
                    visible:app.page===paneIndex&&status===Loader.Ready
                    active:false;asynchronous:true;focus:visible
                    source:app.pageSource(paneIndex)
                    onStatusChanged:{
                        if(app.page===paneIndex){
                            if(status===Loader.Loading){pageSettleDelay.stop();if(!app.loadingOwner)app.beginLoading(screenLoader,app.pageTitle(paneIndex))}
                            else if(status===Loader.Ready)pageSettleDelay.restart()
                            else if(status===Loader.Error)app.loadingFailed(screenLoader,"Unable to open this screen. Please try another screen.")
                        }
                        if(status===Loader.Ready||status===Loader.Error)app.continueBackground()
                    }
                }
            }

    LastAction {
        id:bottom;objectName:"statusPane"
        visible:app.page!==7&&app.page!==11&&app.page!==12&&app.page!==14;parent:top
        anchors.right:parent.right;anchors.rightMargin:12*scaleUnit
        anchors.top:parent.top;anchors.topMargin:12*scaleUnit
        width:parent.width/2-82*scaleUnit;height:144*scaleUnit
        roll:game.lastAction.roll||({});message:game.lastAction.message||"Ready";scaleUnit:app.scaleUnit
        undoCount:game.undoCount;onUndoRequested:{game.undoLastAction();app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        onDetailsRequested:rollDetails.open()
    }
    DeferredOverlay {
        id:rollDetails;objectName:"rollDetailsLoader";anchors.fill:parent;z:110;coordinator:app
        viewSource:Qt.resolvedUrl("RollDetails.qml");loadingTitle:"roll details"
        viewProperties:({scaleUnit:Qt.binding(function(){return app.scaleUnit}),roll:Qt.binding(function(){return rollDetails.item&&rollDetails.item.visible?(game.lastAction.roll||({})):({})}),message:Qt.binding(function(){return rollDetails.item&&rollDetails.item.visible?(game.lastAction.message||""):""})})
        Connections {target:rollDetails.item
            function onRefreshRequested(){if(!rollDetails.shouldRefresh())return;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        }
    }

    Loader {objectName:"journalOuterPageEdge";anchors.fill:parent;z:10000;active:Style.Theme.name==="journal";sourceComponent:Component {Style.PaperBackground {rules:false;margins:false;edge:true}}}
    Item {
        anchors.fill:parent;z:70;visible:app.moreOpen
        MouseArea {anchors.fill:parent;onClicked:{app.moreOpen=false;app.requestFullRefresh()}}
        Rectangle {
            objectName:"moreMenu"
            Style.SketchFrame {legacyRectangle:true;visible:Style.Theme.name==="journal";anchors.fill:parent}
            anchors.right:parent.right;anchors.rightMargin:(Style.Theme.name==="journal"?28:12)*scaleUnit;y:tabs.y+tabs.height+12*scaleUnit
            width:510*scaleUnit;height:moreMenuItems.implicitHeight+24*scaleUnit;color:Style.Theme.paperFor("#F7F7F2");border.color:"#171717";border.width:Style.Theme.lineWidth(3)
            Column {id:moreMenuItems;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:12*scaleUnit;spacing:9*scaleUnit
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"charactersMenuItem";selected:app.page===11;label:"CHARACTERS";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(11)}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"featuresMenuItem";selected:app.page===8;label:"FEATURES & TRAITS";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(8)}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"trainingMenuItem";selected:app.page===9;label:"PROFICIENCIES & TRAINING";width:parent.width;height:74*scaleUnit;fontSize:24*scaleUnit;onActivated:app.navigate(9)}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"backgroundMenuItem";selected:app.page===10;label:"BACKGROUND";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(10)}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"levelUpMenuItem";selected:app.page===4;label:"LEVEL UP";width:parent.width;height:74*scaleUnit;onActivated:app.navigate(4)}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"libraryMenuItem";selected:app.page===5;label:"LIBRARY";width:parent.width;height:74*scaleUnit;onActivated:app.navigate(5)}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"manualDiceMenuItem";label:"ROLL YOUR OWN DICE"+(c.manualDice?" ✓":"");selected:!!c.manualDice;width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:{game.setManualDice(!c.manualDice);app.moreOpen=false;app.requestFullRefresh()}}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"typedNotesMenuItem";visible:!game.typedNotesOnNav;selected:app.page===13;label:"TYPED NOTES";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(13)}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"nativeNotesMenuItem";visible:game.typedNotesOnNav;label:"NATIVE NOTES";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openNotes()}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"oldNotesMenuItem";selected:app.page===7;label:"BETA IN-APP NOTES";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openOldNotes()}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"aboutMenuItem";selected:app.page===12;label:"ABOUT";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openAbout()}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"settingsMenuItem";selected:app.page===14;label:"SETTINGS / BACKUP";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openSettings()}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"undoMenuItem";label:"UNDO LAST ACTION"+(game.undoCount?" ("+game.undoCount+")":"");enabled:game.undoCount>0;width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:{game.undoLastAction();app.moreOpen=false;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {journalShape:"word";journalNavigation:true;journalAlignToRules:false;objectName:"exitButton";label:"RETURN TO REMARKABLE";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.exitApp()}
            }
        }
    }









    // Full screen notes area: no persistent navigation, footer or scrolling while writing.
    // InkPad stores normalized vector strokes in the same character JSON as v0.6.
    Rectangle {
        id: notesWorkspace
        anchors.fill: parent
        visible: app.page === 7
        z: 20
        color: Style.Theme.paperFor("#F7F7F2")
        Column {
            anchors.fill: parent
            anchors.margins: 12 * scaleUnit
            spacing: 10 * scaleUnit
            Row {
                id: notesHeader
                width: parent.width
                height: 76 * scaleUnit
                spacing: 14 * scaleUnit
                UiButton {
                    label: "← BACK"; width: 240 * scaleUnit; height: parent.height; fontSize: 27 * scaleUnit
                    onActivated: { app.resetInkWarnings(); app.finishInkPage(); app.page=app.notesReturnPage }
                }
                Text {font.family:Style.Theme.headingFont;
                    width: notesHeader.width - 254*scaleUnit
                    height: parent.height
                    text: "BETA IN-APP HANDWRITTEN NOTES"
                    font.pixelSize: 32 * scaleUnit; font.bold: true
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }

            }
            Text {font.family:Style.Theme.headingFont;
                id:betaNotesNotice
                objectName:"betaNotesNotice"
                width:parent.width
                text:"BETA: In-app handwriting is experimental and does not work very well yet. Use native Notes for smoother handwriting."
                wrapMode:Text.WordWrap;font.pixelSize:26*scaleUnit;font.bold:true;color:"#333333"
            }
            Column {
                id: inkWriting
                visible: true
                width: parent.width
                height: parent.height - notesHeader.height - betaNotesNotice.height - parent.spacing*2
                spacing: 9 * scaleUnit
                Row {
                    id: inkToolbar
                    width: parent.width
                    height: 72 * scaleUnit
                    spacing: 12 * scaleUnit
                    UiButton {
                        label: "◀"; width: 125 * scaleUnit; height: parent.height; fontSize: 27*scaleUnit
                        enabled: app.inkIndex > 0
                        onActivated: app.showInkPage(app.inkIndex-1)
                    }
                    Text {font.family:Style.Theme.headingFont;
                        width: 135 * scaleUnit; height: parent.height
                        text: (app.inkIndex+1) + " / " + ((c.inkPages||[]).length)
                        font.pixelSize: 28*scaleUnit; font.bold: true
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    }
                    UiButton {
                        label: "▶"; width: 125*scaleUnit; height: parent.height; fontSize: 27*scaleUnit
                        enabled: app.inkIndex < (c.inkPages||[]).length-1
                        onActivated: app.showInkPage(app.inkIndex+1)
                    }
                    UiButton {
                        label: "+ PAGE"; width: 180*scaleUnit; height: parent.height; fontSize: 26*scaleUnit
                        onActivated: {
                            app.resetInkWarnings(); app.finishInkPage(); game.addInkPage();
                            app.inkIndex=(c.inkPages||[]).length-1;
                            notePageTitle.text=app.inkPageTitle()
                        }
                    }
                    UiButton {
                        label: "UNDO"; width: 180*scaleUnit; height: parent.height; fontSize: 26*scaleUnit
                        onActivated: {app.resetInkWarnings(); fullPageInk.eraseLast()}
                    }
                    UiButton {
                        label: app.confirmClearInk ? "CONFIRM CLEAR" : "CLEAR"
                        width: 180*scaleUnit; height: parent.height; fontSize: 22*scaleUnit
                        onActivated: {
                            if(app.confirmClearInk){fullPageInk.clearInk();app.resetInkWarnings()}
                            else{app.confirmClearInk=true;app.confirmDeleteInk=false}
                        }
                    }
                    UiButton {
                        label: app.confirmDeleteInk ? "CONFIRM DELETE" : "DELETE"
                        width: 180*scaleUnit; height: parent.height; fontSize: 21*scaleUnit
                        enabled: (c.inkPages||[]).length > 1
                        onActivated: {
                            if(app.confirmDeleteInk){
                                game.deleteInkPage(app.inkIndex)
                                app.inkIndex=Math.min(app.inkIndex,(c.inkPages||[]).length-1)
                                notePageTitle.text=app.inkPageTitle()
                                app.resetInkWarnings()
                            }else{app.confirmDeleteInk=true;app.confirmClearInk=false}
                        }
                    }
                }
                Row {
                    id: inkTitleRow
                    width: parent.width; height: 75 * scaleUnit; spacing: 12*scaleUnit
                    Text {font.family:Style.Theme.headingFont; width: 145 * scaleUnit; height: parent.height; text: "TITLE"; font.pixelSize: 27*scaleUnit; font.bold: true; verticalAlignment: Text.AlignVCenter }
                    Rectangle {
                        width: parent.width - 359*scaleUnit; height: parent.height
                        color: "white"; border.color: "#222"; border.width:Style.Theme.lineWidth(2)
                        TextInput {font.family:Style.Theme.bodyFont;
                            id: notePageTitle
                            anchors.fill: parent; anchors.margins: 11*scaleUnit
                            text: app.inkPageTitle()
                            font.pixelSize: 29*scaleUnit; color: "#111"
                            verticalAlignment: TextInput.AlignVCenter
                            onEditingFinished: app.saveInkTitle()
                            onAccepted: { app.saveInkTitle(); app.dismissKeyboard() }
                        }
                    }
                    UiButton {
                        label: "DONE"
                        width: 190*scaleUnit; height: parent.height; fontSize: 26*scaleUnit
                        onActivated: { app.saveInkTitle(); app.dismissKeyboard() }
                    }
                }
                Loader {
                    id: fullPageInk
                    asynchronous:true
                    onStatusChanged:{if(status===Loader.Loading)app.beginLoading(fullPageInk,"beta notes");else if(status===Loader.Ready)app.finishLoading(fullPageInk);else if(status===Loader.Error)app.loadingFailed(fullPageInk,"Unable to open beta notes.")}
                    active: app.page === 7
                    function inputActive(){return item?item.inputActive():false}
                    function flushInput(){if(item)item.flushInput()}
                    function eraseLast() { if(item) item.eraseLast() }
                    function clearInk() { if(item) item.clearInk() }
                    width: parent.width
                    height: Math.max(1, inkWriting.height - inkToolbar.height - inkTitleRow.height - inkWriting.spacing*2)
                    sourceComponent: Component { InkPad {
                    width: fullPageInk.width
                    height: fullPageInk.height
                    incrementalCommit:true
                    strokesJson:{var pages=c.inkPages;return pages&&pages[app.inkIndex]?game.inkPageStrokes(app.inkIndex):"[]"}
                    onStrokeCommitted: (json) => game.saveInkPage(app.inkIndex,notePageTitle.text,json)
                    onStrokeAppended:(json)=>game.appendInkStroke(app.inkIndex,notePageTitle.text,json)
                    onStrokesEdited:(json)=>game.applyInkEdits(app.inkIndex,notePageTitle.text,json)
                    onWritingStarted: game.beginInkStroke()
                    } }
                }
            }
        }
    }
















}
