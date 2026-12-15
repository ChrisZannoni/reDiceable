import QtQuick
import QtQuick.Window
import "file:/home/root/xovi/exthome/appload/diceleaf/native" as Native

Rectangle {
    id: app
    property bool repaintPaper: false
    color: repaintPaper ? "#F7F7F2" : "#F7F7F3"
    signal close
    function unloading() { game.flushInk() }
    property var game: Native.CharacterState {}
    property var refreshService: null
    function clearGhosting() {
        if (!app.visible || !app.Window.window || !app.Window.window.visible) return
        try {
            if (!refreshService)
                refreshService = Qt.createQmlObject('import QtQuick; import com.remarkable 1.0; QtObject { function refresh() { EPFramebuffer.clearGhosting(); console.log("Diceleaf: native full ghost-clearing refresh") } }', app, "DiceleafRefreshService")
            refreshService.refresh()
        } catch (error) { console.warn("Diceleaf refresh unavailable: " + error) }
    }
    function requestFullRefresh() { refreshTimer.restart() }
    // Listen to the action notification, not the result value: identical rerolls still need clearing.
    Connections {
        target: game
        function onCharacterSwitched() {
            app.editorReturnPage=-1;editorOverlay.close();profileEditor.close();profileDetails.visible=false;ruleReader.visible=false;characterCreator.close();armorTrainingPopup.visible=false;carryPopup.visible=false;hpPopup.visible=false;conditionsPopup.visible=false;coinPopup.visible=false;rollDetails.visible=false;notesSetup.close();app.inkDetails=false;app.inkIndex=0;app.navigate(0)
        }
        function onChanged() {
            var roll=game.character.lastRoll
            if(roll && roll.dice && roll.dice.length) app.requestFullRefresh()
        }
    }
    function dismissKeyboard() { app.forceActiveFocus(); Qt.inputMethod.hide() }
    Component.onCompleted: {page=game.hasCharacter?0:11;requestFullRefresh()}
    Timer { id: refreshTimer; objectName:"ghostRefreshTimer"; interval: 160; onTriggered: app.clearGhosting() }
    onPageChanged: { moreOpen=false; repaintPaper=!repaintPaper; dismissKeyboard(); requestFullRefresh() }
    onInkIndexChanged: requestFullRefresh()
    onInkDetailsChanged: { dismissKeyboard(); requestFullRefresh() }
    visible: true
    width: Screen.width
    height: Screen.height

    property int editorReturnPage: -1
    function editCombatItem(index) {
        editorReturnPage=1
        page=3
        Qt.callLater(function(){if(screenLoader.item)screenLoader.item.editItem(index)})
    }
    function openRule(name,kind) {
        dismissKeyboard()
        var reference=game.referencePage(name,kind)
        if(reference>0)ruleReader.show(reference,name,"")
    }
    EditorOverlay {onClosed:{if(app.editorReturnPage>=0){var target=app.editorReturnPage;app.editorReturnPage=-1;app.page=target}} id:editorOverlay;anchors.fill:parent;z:80;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    LibraryReader {id:ruleReader;anchors.fill:parent;z:100;scaleUnit:app.scaleUnit;libraryDirectory:game.libraryPageDirectory;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    ArmorTrainingPopup {id:armorTrainingPopup;anchors.fill:parent;z:90;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    CarryPopup {id:carryPopup;anchors.fill:parent;z:90;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    HpPopup {id:hpPopup;anchors.fill:parent;z:90;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    ConditionsPopup {id:conditionsPopup;anchors.fill:parent;z:90;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    CoinPopup {id:coinPopup;anchors.fill:parent;z:90;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    ProfileEditor {id:profileEditor;anchors.fill:parent;z:96;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    ProfileDetails {id:profileDetails;anchors.fill:parent;z:94;scaleUnit:app.scaleUnit;onEditRequested:function(kind,title,fields,index){profileEditor.openEditor(kind,title,fields,index)} onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    CharacterCreator {id:characterCreator;anchors.fill:parent;z:98;game:app.game;scaleUnit:app.scaleUnit;onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()} onRuleRequested:function(page,heading){ruleReader.show(page,heading,"")} onCreated:app.navigate(0)}
    NotesSetup {id:notesSetup;anchors.fill:parent;z:99;game:app.game;scaleUnit:app.scaleUnit;onOpened:app.close();onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
    function openNotes(){dismissKeyboard();if(game.nativeNotebookExists()){if(game.openNativeNotes())app.close()}else notesSetup.open()}
    property real scaleUnit: Math.max(0.55, Math.min(width / 1404, height / 1872))
    property real pad: 36 * scaleUnit
    property var c: game.character
    property int page: 0
    property var tabNames: ["COMBAT", "SPELLS", "INVENTORY", "NOTES"]
    property var tabPages: [1,2,3,7]
    property bool moreOpen: false
    function navigate(target) { moreOpen=false; dismissKeyboard(); page=target; scroller.contentY=0; requestFullRefresh() }
    property int aboutReturnPage:0
    function openAbout() { aboutReturnPage=page; navigate(12) }
    function openOldNotes() { moreOpen=false; notesReturnPage=page; inkDetails=true; page=7 }
    function openBackupNotes() { openOldNotes() }
    property int inkIndex: 0
    property int notesReturnPage: 0
    property bool inkDetails: false
    property bool confirmClearInk: false
    property bool confirmDeleteInk: false
    function resetInkWarnings() {confirmClearInk=false;confirmDeleteInk=false}
    function inkPageTitle() {
        var pages = c.inkPages || [];
        return (pages[inkIndex] && pages[inkIndex].title) || "Session notes";
    }
    function saveInkTitle() {
        if (inkDetails || !(c.inkPages || []).length) return;
        game.saveInkPage(inkIndex, notePageTitle.text, JSON.stringify(fullPageInk.paths));
        game.flushInk();
    }
    function showInkPage(index) {
        resetInkWarnings(); saveInkTitle();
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
    function hitFromWeapon(it) {return abilityModifier(it.attackAbility||"STR")+(it.proficient?Number(c.proficiencyBonus||0):0)+Number(it.attackBonus||0)}
    function mainDamage(it) {var x=(it.damageAbility?abilityModifier(it.attackAbility||"STR"):0)+Number(it.damageBonus||0);return (it.damageDice||"1d6")+(x?signed(x):"")}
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
    function turn() {return c.turn||{number:1,bonusUsed:false,actionUsed:false,lightTriggered:false,lightExtraUsed:false,flameActive:false}}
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
    function guideTarget() {
        var g=c.levelGuide || {};
        return Math.max(1,Math.min(20,Number(g.selectedLevel || Math.min(20,(c.level||4)+1))));
    }
    function guideRow(n) {
        var rows=game.warlockProgression || [];
        for (var i=0;i<rows.length;++i) if (rows[i].level===n) return rows[i];
        return null;
    }
    function guideDone(n,id) {
        var g=c.levelGuide || {}, completed=g.completed || {}, one=completed[String(n)] || {};
        return !!one[id];
    }
    function guideTasks(n) {
        var r=guideRow(n),p=guideRow(n-1);
        if (!r) return [];
        var con=0;
        for (var a=0;a<(c.abilities||[]).length;a++) if(c.abilities[a].name==="CON") con=c.abilities[a].modifier;
        var fixed=Math.max(1,5+con);
        var d=[
            {id:"class",title:"1. Class choice",body:"Gain one Warlock level (Fiend Patron). This guide assumes you are not multiclassing."},
            {id:"hp",title:"2. HP and Hit Dice",body:"Add one d8 Hit Die. Increase maximum HP by 1d8 + CON (minimum 1), or the fixed 5 + CON. With your current CON modifier, fixed gain is "+fixed+" HP. New Hit Dice total: "+n+"d8. Adjust earlier HP too if CON modifier rises."},
            {id:"prof",title:"3. Proficiency and bonuses",body:"Proficiency bonus: "+(p?("+"+p.proficiency+" -> "):"")+"+"+r.proficiency+". If increased, update proficient skill/save bonuses, weapon/spell attacks, and spell DC (8 + CHA mod + proficiency)."},
            {id:"inv",title:"4. Eldritch Invocations",body:"At this level, have "+r.invocations+" invocations ("+(r.gains.invocations?"gain "+r.gains.invocations+" new":"no new ones")+"). May replace one eligible invocation when you level. Check prerequisites in the SRD."},
            {id:"can",title:"5. Warlock cantrips",body:"Have "+r.cantrips+" Warlock cantrips ("+(r.gains.cantrips?"gain "+r.gains.cantrips:"no new cantrips")+"). You may replace one Warlock cantrip at level-up. Magic Initiate cantrips count separately."},
            {id:"prep",title:"6. Prepared Warlock spells",body:"Have "+r.preparedSpells+" prepared Warlock spells ("+(r.gains.preparedSpells?"add "+r.gains.preparedSpells:"no new class-prepared spells")+"). Can replace one on level-up. Choose from the Warlock spell list, up to level "+r.pactSlotLevel+". Fiend always-prepared and Magic Initiate spells do not count."+(r.spellIdeas.length?" Optional ideas: "+r.spellIdeas.join(" "):"")},
            {id:"pact",title:"7. Pact Magic slots",body:"Set Pact Magic to "+r.pactSlots+" slot(s), each of level "+r.pactSlotLevel+". All recover on a Short or Long Rest. Slot LEVEL is not the slot COUNT."}
        ];
        var step=8;
        if(r.newFiendSpells.length) d.push({id:"fiend",title:(step++)+". Fiend always-prepared spells",body:"Add "+r.newFiendSpells.join(" and ")+". These are always prepared and do not count toward the Warlock prepared total."});
        if(r.feature) d.push({id:"feature",title:(step++)+". Class and subclass feature",body:r.feature+". "+(r.featureNote||"Read its complete rules and add any selections to your Features list.")});
        d.push({id:"review",title:(step++)+". Check all changes before finishing",body:"Manually update HP, Hit Dice, features, invocations, spells, slots and bonuses in this editor or the Spells tab. Check with your DM. This checklist does not automatically update them."});
        return d;
    }
    function guideComplete(n) {
        var tasks=guideTasks(n);
        if(!tasks.length) return false;
        for(var j=0;j<tasks.length;j++) if(!guideDone(n,tasks[j].id)) return false;
        return true;
    }

    Rectangle {
        id: top
        objectName:"characterHeader"
        visible: app.page !== 7 && app.page !== 11 && app.page !== 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 168 * scaleUnit
        color: "#F7F7F2"
        Rectangle {
            id:characterButton
            objectName:"sheetShortcut"
            property bool selected:app.page===0
            signal activated()
            x:12*scaleUnit;y:12*scaleUnit
            width:parent.width/2-82*scaleUnit;height:144*scaleUnit
            radius:12*scaleUnit;color:selected?"#171717":"#F7F7F2"
            border.color:"#171717";border.width:selected?3*scaleUnit:1*scaleUnit
            onActivated:app.navigate(0)
            Text {x:12*scaleUnit;y:3*scaleUnit;width:parent.width-24*scaleUnit;text:"reDiceable · SHEET";font.pixelSize:21*scaleUnit;font.bold:true;color:characterButton.selected?"#DDDDDD":"#555555"}
            Text {
                id:characterName;objectName:"characterName"
                x:12*scaleUnit;y:26*scaleUnit;width:parent.width-24*scaleUnit
                text:c.name||"Adventurer";elide:Text.ElideRight
                font.pixelSize:66*scaleUnit;font.bold:true;color:characterButton.selected?"white":"#171717"
            }
            Text {
                x:12*scaleUnit;y:103*scaleUnit;width:parent.width-24*scaleUnit
                text:(c.classLevel||"")+"   |   "+(c.species||"");elide:Text.ElideRight
                font.pixelSize:31*scaleUnit;color:characterButton.selected?"white":"#404040"
            }
            MouseArea {anchors.fill:parent;onClicked:characterButton.activated()}
        }
        Item {
            objectName: "diceShortcut"
            x:(parent.width-width)/2;y:(parent.height-height)/2
            width:100*scaleUnit;height:100*scaleUnit
            Canvas {
                id: diceFace
                anchors.fill:parent
                onPaint: {
                    var c=getContext("2d"),w=width,h=height
                    c.clearRect(0,0,w,h);c.strokeStyle="#171717";c.fillStyle=app.page===6?"#171717":"#FFFFFF";c.lineWidth=3*app.scaleUnit
                    c.beginPath();c.moveTo(w*.5,h*.03);c.lineTo(w*.94,h*.25);c.lineTo(w*.94,h*.75);c.lineTo(w*.5,h*.97);c.lineTo(w*.06,h*.75);c.lineTo(w*.06,h*.25);c.closePath();c.fill();c.stroke()
                    c.beginPath();c.moveTo(w*.5,h*.03);c.lineTo(w*.22,h*.68);c.lineTo(w*.78,h*.68);c.closePath();c.moveTo(w*.06,h*.25);c.lineTo(w*.22,h*.68);c.lineTo(w*.5,h*.97);c.lineTo(w*.78,h*.68);c.lineTo(w*.94,h*.25);c.moveTo(w*.06,h*.75);c.lineTo(w*.22,h*.68);c.moveTo(w*.94,h*.75);c.lineTo(w*.78,h*.68);c.stroke()
                }
                Connections {target:app;function onPageChanged(){diceFace.requestPaint()}}
                Text {anchors.centerIn:parent;anchors.verticalCenterOffset:5*app.scaleUnit;text:"20";font.bold:true;font.pixelSize:29*app.scaleUnit;color:app.page===6?"white":"#171717"}
            }
            MouseArea {anchors.fill:parent;onClicked:app.navigate(6)}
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
        visible: app.page !== 7 && app.page !== 11 && app.page !== 12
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
                dark: page === app.tabPages[index]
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
        UiButton {objectName:"moreButton";label:"…";width:(tabs.width-tabs.columnSpacing*4)/5;height:64*scaleUnit;fontSize:38*scaleUnit;dark:app.moreOpen;selected:[4,5,7,8,9,10,11,12].indexOf(app.page)>=0;onActivated:{app.moreOpen=!app.moreOpen;app.requestFullRefresh()}}
    }

    Rectangle {
        id:standaloneHeader
        objectName:"standaloneHeader"
        visible:app.page===11||app.page===12
        anchors.top:parent.top;anchors.left:parent.left;anchors.right:parent.right;height:104*scaleUnit;color:"#F7F7F2"
        Row {anchors.left:parent.left;anchors.top:parent.top;anchors.margins:18*scaleUnit;spacing:18*scaleUnit;height:70*scaleUnit
            UiButton {objectName:"aboutBackButton";visible:app.page===12;label:"BACK";width:220*scaleUnit;height:parent.height;fontSize:27*scaleUnit;onActivated:app.navigate(app.aboutReturnPage)}
            UiButton {objectName:"charactersExitButton";label:"RETURN TO REMARKABLE";width:440*scaleUnit;height:parent.height;fontSize:26*scaleUnit;onActivated:app.close()}
        }
        Rectangle {anchors.bottom:parent.bottom;width:parent.width;height:2*scaleUnit;color:"#222"}
    }

    PagedView {
                onPageTurned: app.requestFullRefresh()
        id: scroller
        objectName: "mainViewport"
        contentTopMargin:app.page===2?18*scaleUnit:0
        showControls: (page!==0&&page!==11&&page!==12) || contentHeight>height
        visible: app.page !== 7
        anchors.top: (app.page===11||app.page===12)?standaloneHeader.bottom:tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: width
        contentHeight:body.implicitHeight+(app.page===0?pad:pad*2)
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            x: pad
            y:app.page===2?0:pad/2
            width: scroller.width - 2 * pad
            spacing: 12 * scaleUnit
            Loader { id:screenLoader; width: parent.width; sourceComponent: page===0?sheetPage:page===1?combatPage:page===2?spellsPage:page===3?inventoryPage:page===4?advancementPage:page===5?libraryPage:page===6?dicePage:page===8?featuresPage:page===9?trainingPage:page===10?backgroundPage:page===11?charactersPage:page===12?aboutPage:null }
        }
    }

    LastAction {
        id:bottom;objectName:"statusPane"
        visible:app.page!==7&&app.page!==11&&app.page!==12;parent:top
        anchors.right:parent.right;anchors.rightMargin:12*scaleUnit
        anchors.top:parent.top;anchors.topMargin:12*scaleUnit
        width:parent.width/2-82*scaleUnit;height:144*scaleUnit
        roll:game.lastAction.roll||({});message:game.lastAction.message||"Ready";scaleUnit:app.scaleUnit
        undoCount:game.undoCount;onUndoRequested:{game.undoLastAction();app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}
        onDetailsRequested:rollDetails.open()
    }
    RollDetails {id:rollDetails;anchors.fill:parent;z:110;scaleUnit:app.scaleUnit;roll:game.lastAction.roll||({});message:game.lastAction.message||"";onRefreshRequested:{app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}

    Item {
        anchors.fill:parent;z:70;visible:app.moreOpen
        MouseArea {anchors.fill:parent;onClicked:{app.moreOpen=false;app.requestFullRefresh()}}
        Rectangle {
            objectName:"moreMenu"
            anchors.right:parent.right;anchors.rightMargin:12*scaleUnit;y:tabs.y+tabs.height+12*scaleUnit
            width:510*scaleUnit;height:moreMenuItems.implicitHeight+24*scaleUnit;color:"#F7F7F2";border.color:"#171717";border.width:3
            Column {id:moreMenuItems;anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.margins:12*scaleUnit;spacing:9*scaleUnit
                UiButton {objectName:"charactersMenuItem";selected:app.page===11;label:"CHARACTERS";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(11)}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {objectName:"featuresMenuItem";selected:app.page===8;label:"FEATURES & TRAITS";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(8)}
                UiButton {objectName:"trainingMenuItem";selected:app.page===9;label:"PROFICIENCIES & TRAINING";width:parent.width;height:74*scaleUnit;fontSize:24*scaleUnit;onActivated:app.navigate(9)}
                UiButton {objectName:"backgroundMenuItem";selected:app.page===10;label:"BACKGROUND";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.navigate(10)}
                UiButton {objectName:"levelUpMenuItem";selected:app.page===4;label:"LEVEL UP";width:parent.width;height:74*scaleUnit;onActivated:app.navigate(4)}
                UiButton {objectName:"libraryMenuItem";selected:app.page===5;label:"LIBRARY";width:parent.width;height:74*scaleUnit;onActivated:app.navigate(5)}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {objectName:"manualDiceMenuItem";label:"ROLL YOUR OWN DICE"+(c.manualDice?" ✓":"");selected:!!c.manualDice;width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:{game.setManualDice(!c.manualDice);app.moreOpen=false;app.requestFullRefresh()}}
                UiButton {objectName:"oldNotesMenuItem";selected:app.page===7;label:"OLD NOTES";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openOldNotes()}
                UiButton {objectName:"aboutMenuItem";selected:app.page===12;label:"ABOUT / BACKUP";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.openAbout()}
                UiButton {objectName:"undoMenuItem";label:"UNDO LAST ACTION"+(game.undoCount?" ("+game.undoCount+")":"");enabled:game.undoCount>0;width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:{game.undoLastAction();app.moreOpen=false;app.repaintPaper=!app.repaintPaper;app.requestFullRefresh()}}
                Item {objectName:"menuSectionDivider";width:parent.width;height:24*scaleUnit;Rectangle {anchors.verticalCenter:parent.verticalCenter;width:parent.width;height:2*scaleUnit;color:"#555"}}
                UiButton {objectName:"exitButton";label:"RETURN TO REMARKABLE";width:parent.width;height:74*scaleUnit;fontSize:25*scaleUnit;onActivated:app.close()}
            }
        }
    }

    Component {
        id: sheetPage
        Column {
            width: parent.width
            spacing: 8 * scaleUnit
            Row {
                width: parent.width
                spacing: 12 * scaleUnit
                Repeater {
                    model: [
                        {label:"HIT POINTS", value:c.hp + " / " + c.maxHP},
                        {label:"ARMOR", value:c.armorClass},
                        {label:"INIT", value:signed(c.initiative)},
                        {label:"SPEED", value:(c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed) + " ft"}
                    ]
                    Rectangle {
                        id:statCard
                        readonly property bool rolling:modelData.label==="INIT" && initiativeFeedback.running
                        Timer {id:initiativeFeedback;interval:240}
                        width: (parent.width - 36 * scaleUnit) / 4
                        height: 125 * scaleUnit
                        color:rolling?"#171717":"white"
                        border.width: 2
                        border.color: "#1B1B1B"
                        radius: 10
                        signal activated()
                        objectName:modelData.label==="INIT"?"initiativeButton":modelData.label==="HIT POINTS"?"sheetHpButton":"sheetStat"
                        onActivated:{if(modelData.label==="INIT"){initiativeFeedback.restart();game.rollInitiative()}else if(modelData.label==="HIT POINTS")hpPopup.open()}
                        MouseArea {anchors.fill:parent;enabled:modelData.label==="INIT"||modelData.label==="HIT POINTS";onPressed:if(modelData.label==="INIT")initiativeFeedback.restart();onClicked:statCard.activated()}
                        Column {
                            anchors.centerIn: parent
                            spacing: 9 * scaleUnit
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label==="INIT"?"INIT · TAP TO ROLL":modelData.label==="HIT POINTS"?"HIT POINTS · EDIT":modelData.label; font.pixelSize: 20 * scaleUnit; font.bold: true; color:statCard.rolling?"white":"#555" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text:statCard.rolling?"ROLLING…":modelData.value; font.pixelSize:(statCard.rolling?32:41)*scaleUnit; font.bold:true;color:statCard.rolling?"white":"#171717" }
                        }
                    }
                }
            }
            Text { text: "EQUIPMENT EFFECTS"; font.bold:true; font.pixelSize:29*scaleUnit }
            Text { width:parent.width; wrapMode:Text.WordWrap; font.pixelSize:24*scaleUnit;
                   text: "Stealth: " + (c.stealthDisadvantage?"DISADVANTAGE":"normal") +
                         "   |   Spellcasting: " + (c.spellcastingBlocked?"BLOCKED":"allowed") +
                         "   |   Speed: " + (c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed) + " ft" }
            Repeater { model:c.equipmentWarnings||[]
                Text { width:parent.width; wrapMode:Text.WordWrap; color:"#333";font.pixelSize:22*scaleUnit;
                       text:"! "+modelData }
            }
            Column {
                objectName:"sheetConditionsRow"
                width:parent.width;spacing:6*scaleUnit
                Row {
                    width:parent.width;height:36*scaleUnit;spacing:12*scaleUnit
                    Text {objectName:"conditionsHeading";text:"CONDITIONS";width:implicitWidth;height:parent.height;verticalAlignment:Text.AlignVCenter;font.bold:true;font.pixelSize:29*scaleUnit}
                    UiButton {objectName:"editConditionsButton";label:"EDIT";width:120*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:conditionsPopup.open()}
                }
                Text {objectName:"conditionsSummary";text:(c.activeConditions||[]).join(", ")||"None";width:parent.width;elide:Text.ElideRight;font.pixelSize:24*scaleUnit}
            }
            Text { text: "ABILITIES  ·  TAP TO ROLL"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Grid {
                width: parent.width
                columns: 6
                columnSpacing: 14 * scaleUnit
                rowSpacing: 14 * scaleUnit
                Repeater {
                    model: c.abilities || []
                    Rectangle {
                        id:abilityCard
                        readonly property bool rolling:abilityFeedback.running
                        Timer {id:abilityFeedback;interval:240}
                        width: (parent.width - 70 * scaleUnit) / 6
                        height: 150 * scaleUnit
                        color:rolling?"#171717":"white"
                        border.color: "#222"
                        border.width: 2
                        radius: 10
                        Column {
                            anchors.centerIn: parent
                            spacing: 4 * scaleUnit
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.pixelSize:27*scaleUnit;font.bold:true;color:abilityCard.rolling?"white":"#171717" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text:abilityCard.rolling?"ROLLING…":modelData.score+"    "+signed(modelData.modifier);font.pixelSize:(abilityCard.rolling?27:40)*scaleUnit;color:abilityCard.rolling?"white":"#171717" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "SAVE " + signed(modelData.save) + (c.armorCheckDisadvantage && (modelData.name==="STR" || modelData.name==="DEX") ? "  DISADV" : ""); font.pixelSize: 23 * scaleUnit; color:abilityCard.rolling?"white":"#555" }
                        }
                        MouseArea { anchors.fill: parent; onPressed:abilityFeedback.restart();onClicked:{abilityFeedback.restart();game.rollD20(modelData.modifier,
                            c.armorCheckDisadvantage&&(modelData.name==="STR"||modelData.name==="DEX")?-1:0)} }
                    }
                }
            }
            Text { text: "SKILL CHECKS  ·  ? FOR RULES"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 12 * scaleUnit
                rowSpacing: 12 * scaleUnit
                Repeater {
                model: c.skills || []
                UiButton {
                    id:skillCard
                    objectName:"skillCheck"
                    property int rollBonus:modelData.bonus
                    width:(parent.width-12*scaleUnit)/2;height:72*scaleUnit
                    label:"";rollFeedback:true
                    onActivated:game.rollD20(modelData.bonus,
                        ((c.armorCheckDisadvantage&&(modelData.ability==="STR"||modelData.ability==="DEX")) ||
                         (modelData.name==="Stealth"&&c.stealthDisadvantage))?-1:0)
                    Row {
                        z:1;visible:!skillCard.busy;anchors.verticalCenter:parent.verticalCenter;x:12*scaleUnit;spacing:10*scaleUnit
                        Text {text:modelData.name+(((c.armorCheckDisadvantage&&(modelData.ability==="STR"||modelData.ability==="DEX")) || (modelData.name==="Stealth"&&c.stealthDisadvantage))?" [DISADV.]":"");width:skillCard.width-236*scaleUnit;elide:Text.ElideRight;font.pixelSize:32*scaleUnit;color:skillCard.inverted?"white":"#171717"}
                        Text {text:modelData.ability;width:60*scaleUnit;font.pixelSize:27*scaleUnit;color:skillCard.inverted?"white":"#555555"}
                        Text {text:signed(modelData.bonus);width:50*scaleUnit;font.pixelSize:35*scaleUnit;font.bold:true;color:skillCard.inverted?"white":"#171717"}
                        UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"skill")>0;label:"?";width:54*scaleUnit;height:60*scaleUnit;fontSize:30*scaleUnit;onActivated:app.openRule(modelData.name,"skill")}
                    }
                }
            }
            }
            Text { text: "REST & RECOVERY"; font.bold: true; font.pixelSize: 30 * scaleUnit }
            Row {
                spacing: 15 * scaleUnit
                UiButton { label: "SHORT REST"; width: 380 * scaleUnit; height: 90 * scaleUnit; onActivated: game.shortRest() }
                UiButton { label: "LONG REST"; width: 380 * scaleUnit; height: 90 * scaleUnit; dark: true; onActivated: game.longRest() }
            }
            Text { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Rest buttons immediately update your character. Short rest does not automatically spend hit dice. Long rest resets tracked resources." }
        }
    }

    Component {
        id: combatPage
        Column {
            width: parent.width
            spacing: 12 * scaleUnit
            UiButton {objectName:"combatHpButton";label:"HP  "+c.hp+" / "+c.maxHP+"   ·   TEMP "+c.tempHP+"   ·   EDIT";width:parent.width;height:78*scaleUnit;fontSize:34*scaleUnit;onActivated:hpPopup.open()}
            Rectangle {
                width:parent.width
                height:238*scaleUnit
                color:"#FFFFFF";border.color:"#151515";border.width:3
                Column {
                    anchors.fill:parent;anchors.margins:15*scaleUnit;spacing:12*scaleUnit
                    Text {text:"TURN "+turn().number+" · ACTION ECONOMY";font.pixelSize:31*scaleUnit;font.bold:true}
                    Text {text:"ACTION: "+(turn().actionUsed?"USED":"READY")+"   |   BONUS: "+(turn().bonusUsed?"USED":"READY")+"   |   FLAME: "+(turn().flameActive?"ACTIVE":"OFF");font.pixelSize:25*scaleUnit}
                    Row {spacing:15*scaleUnit
                        UiButton {label:"NEXT TURN";dark:true;width:300*scaleUnit;height:74*scaleUnit;onActivated:game.nextTurn()}
                        UiButton {label:"MARK BONUS USED";enabled:!turn().bonusUsed;width:335*scaleUnit;height:74*scaleUnit;onActivated:game.useBonusAction("Other Bonus Action")}
                        UiButton {objectName:"endBattleButton";label:"END BATTLE";width:290*scaleUnit;height:74*scaleUnit;onActivated:game.endBattle()}
                    }
                    Text {text:"Next Turn refreshes actions. End Battle resets to Turn 1. Long-duration effects remain until ended.";font.pixelSize:20*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
                }
            }
            Text { text:"BONUS ACTIONS & CONTINUING MAGIC";font.bold:true;font.pixelSize:31*scaleUnit}
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:12*scaleUnit;
Repeater {
                model:bonusSpellEntries()
                Rectangle {
                    width:(parent.width-12*scaleUnit)/2;height:190*scaleUnit
                    color:app.spellStatus(modelData.spell).ready?"white":"#dededb"
                    border.width:2;border.color:"#222222"
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.spell.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.spell.name,"spell")}
                    Column {
                        width:parent.width-30*scaleUnit
                        x:15*scaleUnit;y:9*scaleUnit;spacing:8*scaleUnit
                        Text {text:modelData.spell.name+" · "+app.spellStatus(modelData.spell).label;elide:Text.ElideRight;width:parent.width-68*scaleUnit;font.pixelSize:26*scaleUnit;font.bold:true}
                        Text {text:modelData.spell.duration+" · "+modelData.spell.source;elide:Text.ElideRight;width:parent.width;font.pixelSize:21*scaleUnit}
                        UiButton {label:modelData.spell.casting==="resource"?"FREE CAST":modelData.spell.casting==="atwill"?"CAST AT WILL":(modelData.spell.casting==="manual"?"CAST · MANUAL":"CAST · PACT");enabled:app.spellStatus(modelData.spell).primaryReady;width:330*scaleUnit;height:65*scaleUnit;dark:true;onActivated:game.castSpell(modelData.index,false)}
                    }
                }
            }
}
            Rectangle {
                visible:!c.genericCharacter;width:parent.width;height:182*scaleUnit;color:"#F7F7F2";border.color:"#222";border.width:2
                Column {x:15*scaleUnit;y:9*scaleUnit;spacing:10*scaleUnit
                    Text {text:"PRODUCE FLAME · "+(turn().flameActive?"FLAME ACTIVE":"NOT ACTIVE");font.pixelSize:28*scaleUnit;font.bold:true}
                    Text {text:"Cast to create light (Bonus Action); hurl within 60 ft. using a Magic Action. Duration: up to 10 min.";font.pixelSize:21*scaleUnit}
                    Row {spacing:12*scaleUnit
                        UiButton {label:"HURL FLAME · ACTION";width:365*scaleUnit;height:66*scaleUnit;dark:true;enabled:turn().flameActive&&!turn().actionUsed&&!c.spellcastingBlocked;rollFeedback:true;onActivated:game.hurlProduceFlame()}
                        UiButton {label:"END FLAME";width:195*scaleUnit;height:66*scaleUnit;enabled:turn().flameActive;onActivated:game.endProduceFlame()}
                    }
                }
            }
            Row {visible:!c.genericCharacter; width:parent.width;spacing:10*scaleUnit
                UiButton {label:"PACT BLADE · CONJURE";width:(parent.width-parent.spacing*2)/3;height:77*scaleUnit;enabled:!turn().bonusUsed;onActivated:game.useBonusAction("CONJURE PACT WEAPON")}
                UiButton {label:"PACT BLADE · BOND";width:(parent.width-parent.spacing*2)/3;height:77*scaleUnit;enabled:!turn().bonusUsed;onActivated:game.useBonusAction("BOND PACT WEAPON")}
                UiButton {label:"EXPEDITIOUS DASH";width:(parent.width-parent.spacing*2)/3;height:77*scaleUnit;enabled:!turn().bonusUsed&&c.concentration==="Expeditious Retreat";onActivated:game.useBonusAction("EXPEDITIOUS DASH")}
            }
            Text {visible:!c.genericCharacter;text:"Pact weapon actions are logged, not automatically equipped. Extra attacks require the Attack action first. Expeditious Dash requires concentration.";font.pixelSize:22*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
            Text { text: "ATTACKS & DAMAGE"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Text { width:parent.width; wrapMode:Text.WordWrap; font.pixelSize:22*scaleUnit;
                   text:(c.weaponBlocked?"EQUIPPED WEAPON BLOCKED: shield + two-handed. ":"")+
                        (c.weaponDisadvantage?"HEAVY WEAPON: DISADVANTAGE. ":"")+
                        (c.armorCheckDisadvantage?"STR/DEX attacks at disadvantage (untrained armor).":"") }

            Text { text: "Equipped weapons are managed in INVENTORY. Other attacks and cantrips remain below."; width:parent.width; wrapMode:Text.WordWrap; color:"#555"; font.pixelSize:22*scaleUnit }
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:12*scaleUnit;
Repeater {
                model: c.inventory || []
                Item {
                    id: combatGear
                    property bool activeWeapon: modelData.equipSlot === "weapon" && modelData.equipped && modelData.qty > 0
                    width: (parent.width-12*scaleUnit)/2
                    height: activeWeapon ? ((modelData.equippedHands||[]).indexOf("off")>=0 && c.lightExtraAvailable ? 440 : 320) * scaleUnit : 0
                    visible: activeWeapon
                    Rectangle {
                        anchors.fill: parent
                        color: "#eeeeeb"; border.color:"#151515"; border.width:3*scaleUnit; radius:8
                        UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"item")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"item")}
                        Column {
                            anchors.fill:parent; anchors.margins:17*scaleUnit; spacing:12*scaleUnit
                            Text {text:"EQUIPPED "+((modelData.equippedHands||[]).join(" + ").toUpperCase())+" · "+modelData.name+"   "+signed(hitFromWeapon(modelData))+" TO HIT"+(weaponDisadv(modelData)?" · DISADV.":"")+(isWeaponBlocked(modelData)?" · BLOCKED":"");font.pixelSize:30*scaleUnit;font.bold:true;width:parent.width-68*scaleUnit;elide:Text.ElideRight}
                            Text {text:mainDamage(modelData)+" "+(modelData.damageType||"")+(modelData.extraDamage?"   +   "+modelData.extraDamage+" "+(modelData.extraType||"extra"):"");font.pixelSize:26*scaleUnit;width:parent.width;elide:Text.ElideRight}
                            Flow {width:parent.width;spacing:14*scaleUnit
                                UiButton {label:"ROLL ATTACK";dark:true;enabled:!isWeaponBlocked(modelData);width:295*scaleUnit;height:67*scaleUnit;fontSize:23*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentAttack(index)}
                                UiButton {label:"ALL DAMAGE";enabled:!isWeaponBlocked(modelData);width:280*scaleUnit;height:67*scaleUnit;fontSize:23*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentDamage(index,false)}
                                UiButton {visible:!!modelData.extraDamage;label:"EXTRA ONLY";width:210*scaleUnit;height:67*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentDamage(index,true)}
                                UiButton {label:"EDIT";width:125*scaleUnit;height:67*scaleUnit;fontSize:22*scaleUnit;onActivated:app.editCombatItem(index)}
                            }
                            Column {visible:(modelData.equippedHands||[]).indexOf("off")>=0 && c.lightExtraAvailable;spacing:5*scaleUnit
                                Text {text:"LIGHT EXTRA · BONUS ACTION  ·  "+lightExtraDamage(modelData)+" "+(modelData.damageType||"")+" (ability bonus omitted unless Two-Weapon Fighting)";font.pixelSize:23*scaleUnit;width:combatGear.width-45*scaleUnit;elide:Text.ElideRight}
                                Flow {width:parent.width;spacing:14*scaleUnit
                                    UiButton {label:"EXTRA ATTACK";enabled:turn().lightTriggered&&!turn().bonusUsed;width:290*scaleUnit;height:60*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentLightAttack(index)}
                                    UiButton {label:"EXTRA DAMAGE";enabled:turn().lightExtraUsed;width:290*scaleUnit;height:60*scaleUnit;fontSize:21*scaleUnit;rollFeedback:true;onActivated:game.rollEquipmentLightDamage(index)}
                                }
                            }
                        }
                    }
                }
            }
}
            Grid {objectName:"combatTiles";width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:12*scaleUnit;
Repeater {
                model: c.attacks || []
                Rectangle {
                    width: (parent.width-12*scaleUnit)/2
                    height: !c.genericCharacter&&modelData.name==="Produce Flame"?0:350 * scaleUnit
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"spell")}
                    visible: c.genericCharacter||modelData.name!=="Produce Flame"
                    color: "white"
                    border.color: "#222"
                    border.width: 2
                    radius: 9
                    Column {
                        width:parent.width-40*scaleUnit
                        x: 20 * scaleUnit; y: 13 * scaleUnit
                        spacing: 11 * scaleUnit
                        Text { text: modelData.name + "    " + signed(modelData.hit) + " to hit"; font.bold: true; font.pixelSize: 34 * scaleUnit; width:parent.width-68*scaleUnit;wrapMode:Text.WordWrap }
                        Text { text: modelData.damage + " " + modelData.type + (modelData.extraDamage ? "  ·  extra " + modelData.extraDamage : ""); font.pixelSize: 26 * scaleUnit }
                        Flow {width:parent.width;
                            spacing: 15 * scaleUnit
                            UiButton { label: "ROLL ATTACK"; width: 310 * scaleUnit; height: 67 * scaleUnit; dark: true; fontSize: 24 * scaleUnit; rollFeedback:true;onActivated: game.rollAttack(index) }
                            UiButton { label: "ROLL DAMAGE"; width: 330 * scaleUnit; height: 67 * scaleUnit; fontSize: 24 * scaleUnit; rollFeedback:true;onActivated: game.rollDamage(index) }
                            UiButton { visible: !!modelData.extraDamage; label: "EXTRA"; width: 150 * scaleUnit; height: 67 * scaleUnit; fontSize: 22 * scaleUnit; rollFeedback:true;onActivated: game.rollExtraDamage(index) }
                        }
                    }
                }
            }
}
            Text { text: "DEATH SAVES"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Row {
                spacing: 12 * scaleUnit
                Text { text: "Success " + c.deathSuccesses + "/3"; font.pixelSize: 31 * scaleUnit }
                UiButton { label: "−"; width: 95 * scaleUnit; height: 80 * scaleUnit; onActivated: game.changeDeathSave(true,-1) }
                UiButton { label: "+"; width: 95 * scaleUnit; height: 80 * scaleUnit; onActivated: game.changeDeathSave(true,1) }
            }
            Row {
                spacing: 12 * scaleUnit
                Text { text: "Failure  " + c.deathFailures + "/3"; font.pixelSize: 31 * scaleUnit }
                UiButton { label: "−"; width: 95 * scaleUnit; height: 80 * scaleUnit; onActivated: game.changeDeathSave(false,-1) }
                UiButton { label: "+"; width: 95 * scaleUnit; height: 80 * scaleUnit; onActivated: game.changeDeathSave(false,1) }
            }
            Text { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Rules note: damage is applied to temporary HP first. No automatic resistance, critical hit, or death-save rulings are applied." }
        }
    }

    Component {
        id: spellsPage
        Column {
            id: spellRoot
            objectName: "spellScreen"
            property bool editOpen: false
            property int editIndex: -1
            function selectSpell(i) {
                editIndex=i
                var s=(i>=0 && i<c.spells.length)?c.spells[i]:{name:"",level:1,time:"Action",range:"",duration:"",source:"Custom",casting:c.genericCharacter?"manual":"pact",concentration:false}
                spName.value=s.name; spLevel.value=""+s.level; spTime.value=s.time;spRange.value=s.range
                spDuration.value=s.duration;spSource.value=s.source;spCasting.value=s.casting;spConc.selected=!!s.concentration
                            editorOverlay.open(spellRoot, i<0?"New Spell":"Edit Spell")
            }
            width: parent.width
            spacing: 19 * scaleUnit
            Row {spacing:12*scaleUnit
                Text {text:"TURN "+turn().number+" · BONUS: "+(turn().bonusUsed?"USED":"READY")+" · ACTION: "+(turn().actionUsed?"USED":"READY");font.pixelSize:26*scaleUnit;width:780*scaleUnit}
                UiButton {label:"NEXT TURN";width:220*scaleUnit;height:64*scaleUnit;onActivated:game.nextTurn()}
            }
            Text { visible:!c.genericCharacter; text: "PACT MAGIC  ·  LEVEL " + c.pactLevel; font.bold: true; font.pixelSize: 37 * scaleUnit }
            Text { visible:!c.genericCharacter; text: (c.pactMax-c.pactUsed) + " of " + c.pactMax + " slots remaining  |  Spell DC " + c.spellSaveDC + "  |  Attack " + signed(c.spellAttackBonus); font.pixelSize: 30 * scaleUnit }
            Row {visible:!c.genericCharacter;
                spacing: 16 * scaleUnit
                Repeater {
                    model: c.pactMax || 0
                    Rectangle {
                        width: 74 * scaleUnit
                        height: 74 * scaleUnit
                        radius: width / 2
                        border.color: "#161616"
                        border.width: 4
                        color: index < (c.pactMax-c.pactUsed) ? "#161616" : "white"
                    }
                }
                UiButton { label: "USE SLOT"; enabled: c.pactUsed < c.pactMax; width: 290 * scaleUnit; height: 83 * scaleUnit; onActivated: game.spendPact() }
                UiButton { label: "RESTORE"; enabled: c.pactUsed > 0; width: 280 * scaleUnit; height: 83 * scaleUnit; onActivated: game.restorePact() }
            }
            Text {visible:!!c.genericCharacter; text:"SPELLCASTING  ·  DC "+c.spellSaveDC+"  ·  ATTACK "+signed(c.spellAttackBonus);font.pixelSize:30*scaleUnit;font.bold:true}
            Text {visible:!!c.genericCharacter; width:parent.width;wrapMode:Text.WordWrap;text:"Leveled spells use manual slot tracking. After casting, use the matching slot counter below.";font.pixelSize:24*scaleUnit}
            Row {
                spacing: 12 * scaleUnit
                Text { text: "CONCENTRATION: " + (c.concentration || "None"); font.bold: true; font.pixelSize: 29 * scaleUnit; width: 775 * scaleUnit; elide: Text.ElideRight }
                UiButton { label: "END"; width: 160 * scaleUnit; height: 75 * scaleUnit; onActivated: game.clearConcentration() }
            }
            Text { text: c.genericCharacter?"SLOT & FEATURE COUNTERS":"LIMITED FEATURES"; font.bold: true; font.pixelSize: 31 * scaleUnit }
            Grid {
                objectName:"limitedFeaturesGrid"
                width:parent.width;columns:2;columnSpacing:12*scaleUnit;rowSpacing:12*scaleUnit
                Repeater {
                    model:c.resources||[]
                    Rectangle {
                        width:(parent.width-12*scaleUnit)/2;height:87*scaleUnit
                        color:index%2===0?"#EAEAE3":"#F7F7F2";border.color:"#777777";border.width:1;radius:6*scaleUnit
                        Row {
                            anchors.verticalCenter:parent.verticalCenter
                            x:12*scaleUnit;width:parent.width-24*scaleUnit;height:65*scaleUnit;spacing:10*scaleUnit
                            Text {text:modelData.name;width:parent.width-228*scaleUnit;height:parent.height;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter;font.pixelSize:27*scaleUnit}
                            Text {text:(modelData.max-modelData.used)+"/"+modelData.max;width:96*scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:29*scaleUnit;font.bold:true}
                            UiButton {label:"USE";enabled:modelData.used<modelData.max&&(c.genericCharacter||modelData.name!=="Magical Cunning"||c.pactUsed>0);width:112*scaleUnit;height:parent.height;fontSize:22*scaleUnit;onActivated:game.useResource(index)}
                        }
                    }
                }
            }
            Text { text: "SPELL LIST · AVAILABILITY"; font.bold: true; font.pixelSize: 34 * scaleUnit }
            Text { text: "READY means the spell has resources and the required action remains. Grey spells cannot be used now; Next Turn refreshes actions, not slots. Free and Pact casts are separate."; width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit }
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 12 * scaleUnit
                rowSpacing: 12 * scaleUnit
                Repeater {
                model: c.spells || []
                Rectangle {
                    id: spellCard
                    property var availability: app.spellStatus(modelData)
                    width: (parent.width - 12 * scaleUnit) / 2
                    height: 280 * scaleUnit
                    color: spellCard.availability.ready ? "#FFFFFF" : "#E1E1E1"
                    border.color: spellCard.availability.ready ? "#222222" : "#999999"
                    border.width: 2
                    UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"spell")>0;label:"?";anchors.right:parent.right;anchors.top:parent.top;anchors.margins:6*scaleUnit;width:56*scaleUnit;height:56*scaleUnit;fontSize:30*scaleUnit;z:5;onActivated:app.openRule(modelData.name,"spell")}
                    Column {
                        width: spellCard.width - 36 * scaleUnit
                        x: 18 * scaleUnit
                        y: 10 * scaleUnit
                        spacing: 8 * scaleUnit
                        Text { width: parent.width-68*scaleUnit; height: 76*scaleUnit; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: (modelData.level===0 ? "CANTRIP" : "LVL " + modelData.level) + "   " + modelData.name + (modelData.concentration ? "  ·  C" : ""); color:spellCard.availability.ready ? "#171717" : "#606060"; font.pixelSize: 32 * scaleUnit; font.bold: true }
                        Text { width: parent.width; elide: Text.ElideRight; text: modelData.time + "   |   " + modelData.range + "   |   " + modelData.duration; font.pixelSize: 24 * scaleUnit }
                        Rectangle {
                            width: parent.width
                            height: 42 * scaleUnit
                            color: spellCard.availability.ready ? "#171717" : "#D2D2D2"
                            border.color: spellCard.availability.ready ? "#222222" : "#888888"
                            Text { anchors.centerIn: parent; color:spellCard.availability.ready ? "white" : "#444444"; font.bold:true; font.pixelSize: 22 * scaleUnit; text: spellCard.availability.label }
                        }
                        Row {
                            spacing: 12 * scaleUnit
                            UiButton {
                                label: modelData.casting==="atwill" ? "CAST AT WILL" : modelData.casting==="resource" ? "FREE "+spellCard.availability.freeRemaining+"/"+spellCard.availability.freeMax : modelData.casting==="manual"?"CAST · MANUAL":"PACT ("+spellCard.availability.pactRemaining+")"
                                enabled: spellCard.availability.primaryReady
                                dark: true
                                width: 225 * scaleUnit
                                height: 69 * scaleUnit
                                fontSize: 23 * scaleUnit
                                onActivated: game.castSpell(index,false)
                            }
                            UiButton {
                                visible: modelData.casting === "free-or-pact"
                                enabled: spellCard.availability.freeReady
                                label: "FREE "+spellCard.availability.freeRemaining+"/"+spellCard.availability.freeMax
                                width: 225 * scaleUnit
                                height: 69 * scaleUnit
                                fontSize: 23 * scaleUnit
                                onActivated: game.castSpell(index,true)
                            }
                            UiButton {
                                label: "EDIT"
                                width: 100 * scaleUnit; height: 69 * scaleUnit; fontSize: 23 * scaleUnit
                                onActivated: spellRoot.selectSpell(index)
                            }
                        }
                    }
                }
            }
            }
            Text { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: 24 * scaleUnit; text: "Availability reflects recorded resources and Pact slot level only, not turn timing, conditions or components. Concentration replaces the reminder; spell effects are not automated." }
            UiButton { label:"NEW SPELL"; width: 330 * scaleUnit; height: 80 * scaleUnit; onActivated: spellRoot.selectSpell(-1) }
            Column {
                parent: editorOverlay.host
                width: editorOverlay.host.width
                visible: spellRoot.editOpen
                spacing: 16*scaleUnit
            Text { text: "ADD / EDIT SPELL"; font.bold: true; font.pixelSize: 33 * scaleUnit }

            EditLine { id:spName; objectName:"spellNameField"; width: parent.width; caption:"Spell name"; textScale:scaleUnit }
            Row { spacing: 12 * scaleUnit
                EditLine { id:spLevel; width: 185 * scaleUnit; caption:"Level (0–9)"; textScale:scaleUnit }
                EditLine { id:spTime; width: 345 * scaleUnit; caption:"Casting time"; textScale:scaleUnit }
                EditLine { id:spRange; width: 345 * scaleUnit; caption:"Range"; textScale:scaleUnit }
            }
            EditLine { id:spDuration; width: parent.width; caption:"Duration"; textScale:scaleUnit }
            EditLine { id:spSource; width: parent.width; caption:"Source"; textScale:scaleUnit }
            Row { spacing: 14 * scaleUnit
                EditLine { id:spCasting; width: 570 * scaleUnit; caption:"Casting: manual / pact / atwill / free-or-pact / resource"; textScale:scaleUnit }
                UiButton { id:spConc; property bool selectedValue:false; label:"CONCENTRATION"; selected: false; width: 315*scaleUnit; height: 78*scaleUnit; onActivated: selected=!selected }
            }
            Row { spacing:14 * scaleUnit
                UiButton { label:"SAVE SPELL"; dark:true; width:310*scaleUnit; height:88*scaleUnit; onActivated:game.upsertSpell(spellRoot.editIndex,spName.value,Number(spLevel.value),spTime.value,spRange.value,spDuration.value,spSource.value,spCasting.value,spConc.selected) }
                UiButton { label:"REMOVE SELECTED"; width:360*scaleUnit; height:88*scaleUnit; onActivated:{if(spellRoot.editIndex>=0){game.deleteSpell(spellRoot.editIndex);spellRoot.selectSpell(-1)}} }
            }

            }
        }
    }

    Component {
        id: dicePage
        Column {
            width: parent.width
            spacing: 24 * scaleUnit
            Text { text: "QUICK DICE"; font.bold: true; font.pixelSize: 36 * scaleUnit }
            Grid {
                width: parent.width
                columns: 3
                rowSpacing: 14 * scaleUnit
                columnSpacing: 14 * scaleUnit
                Repeater {
                    model: [4,6,8,10,12,20,100]
                    UiButton { label: "D" + modelData; width: (parent.width - 28 * scaleUnit)/3; height: 120 * scaleUnit; fontSize: 37 * scaleUnit; rollFeedback:true;onActivated: game.rollDie(modelData) }
                }
            }
            Text { text: "D20 ROLLS"; font.bold: true; font.pixelSize: 32 * scaleUnit }
            Row {
                spacing: 12 * scaleUnit
                UiButton { label: "NORMAL"; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,0) }
                UiButton { label: "ADVANTAGE"; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,1) }
                UiButton { label: "DISADV."; width: 297 * scaleUnit; height: 90 * scaleUnit; rollFeedback:true;onActivated: game.rollD20(0,-1) }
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
        color: "#F7F7F2"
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
                    onActivated: { app.resetInkWarnings(); app.saveInkTitle(); app.inkDetails = false; app.page=app.notesReturnPage }
                }
                Text {
                    width: notesHeader.width - 240*scaleUnit - 290*scaleUnit - 28*scaleUnit
                    height: parent.height
                    text: app.inkDetails ? "OLD NOTES · TYPED" : "OLD NOTES · HANDWRITING"
                    font.pixelSize: 32 * scaleUnit; font.bold: true
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                UiButton {
                    label: app.inkDetails ? "WRITE" : "TYPED NOTES"
                    dark: app.inkDetails
                    width: 290 * scaleUnit; height: parent.height; fontSize: 25 * scaleUnit
                    onActivated: {
                        app.resetInkWarnings();
                        if (!app.inkDetails) app.saveInkTitle();
                        app.inkDetails=!app.inkDetails
                        if (!app.inkDetails) notePageTitle.text=app.inkPageTitle()
                    }
                }
            }
            Column {
                id: inkWriting
                visible: !app.inkDetails
                width: parent.width
                height: parent.height - notesHeader.height - parent.spacing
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
                    Text {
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
                            app.resetInkWarnings(); app.saveInkTitle(); game.addInkPage();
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
                    Text { width: 145 * scaleUnit; height: parent.height; text: "TITLE"; font.pixelSize: 27*scaleUnit; font.bold: true; verticalAlignment: Text.AlignVCenter }
                    Rectangle {
                        width: parent.width - 359*scaleUnit; height: parent.height
                        color: "white"; border.color: "#222"; border.width: 2
                        TextInput {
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
                    active: app.page === 7 && !app.inkDetails
                    property var paths: item ? item.paths : []
                    function eraseLast() { if(item) item.eraseLast() }
                    function clearInk() { if(item) item.clearInk() }
                    width: parent.width
                    height: Math.max(1, inkWriting.height - inkToolbar.height - inkTitleRow.height - inkWriting.spacing*2)
                    sourceComponent: Component { InkPad {
                    width: fullPageInk.width
                    height: fullPageInk.height
                    strokesJson: (c.inkPages&&c.inkPages[app.inkIndex])?JSON.stringify(c.inkPages[app.inkIndex].strokes||[]):"[]"
                    onStrokeCommitted: (json) => game.saveInkPage(app.inkIndex,notePageTitle.text,json)
                    onWritingStarted: game.beginInkStroke()
                    } }
                }
            }
            PagedView {
                onPageTurned: app.requestFullRefresh()
                id: notesDetailsScroller
                visible: app.inkDetails
                width: parent.width
                height: parent.height - notesHeader.height - parent.spacing
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: detailsColumn.implicitHeight + 24*scaleUnit
                Column {
                    id: detailsColumn
                    width: notesDetailsScroller.width
                    spacing: 10*scaleUnit
                    Loader { width: parent.width; sourceComponent: app.inkDetails ? notesPage : null }
                }
            }
        }
    }

    Component {
        id: notesPage
        Column {
            width: parent.width
            spacing: 12 * scaleUnit
            Text { text: "TYPED CAMPAIGN NOTES"; font.pixelSize: 36 * scaleUnit; font.bold: true }
            Rectangle {
                width: parent.width
                height: 800 * scaleUnit
                color: "white"
                border.color: "#222"
                border.width: 2
                PagedView {
                onPageTurned: app.requestFullRefresh()
                    anchors.fill: parent
                    anchors.margins: 16 * scaleUnit
                    contentWidth: width
                    contentHeight: noteText.paintedHeight + 20 * scaleUnit
                    clip: true
                    TextEdit {
                        id: noteText
                        width: parent.width
                        text: c.notes || ""
                        color: "#222"
                        wrapMode: TextEdit.Wrap
                        font.pixelSize: 31 * scaleUnit
                        selectByMouse: true
                        onActiveFocusChanged: if (!activeFocus) game.setNotes(text)
                    }
                }
            }
            UiButton { label: "SAVE NOTES"; dark: true; width: 460 * scaleUnit; height: 90 * scaleUnit; onActivated: { game.setNotes(noteText.text); noteText.focus = false } }
            Text { text: "CHARACTER DETAILS"; font.bold: true; font.pixelSize: 33 * scaleUnit }
            Text { text: "Character name"; font.pixelSize: 26 * scaleUnit }
            Rectangle {
                width: parent.width; height: 78 * scaleUnit; color: "white"; border.width: 2
                TextInput { id: nameInput; anchors.fill: parent; anchors.margins: 16 * scaleUnit; text: c.name || ""; font.pixelSize: 32 * scaleUnit; verticalAlignment: TextInput.AlignVCenter }
            }
            Text { text: "Class and level"; font.pixelSize: 26 * scaleUnit }
            Rectangle {
                width: parent.width; height: 78 * scaleUnit; color: "white"; border.width: 2
                TextInput { id: classInput; anchors.fill: parent; anchors.margins: 16 * scaleUnit; text: c.classLevel || ""; font.pixelSize: 32 * scaleUnit; verticalAlignment: TextInput.AlignVCenter }
            }
            UiButton { label: "SAVE CHARACTER DETAILS"; dark: true; width: 520 * scaleUnit; height: 89 * scaleUnit; onActivated: game.setInfo(nameInput.text,classInput.text) }

        }
    }

    Component {
        id: inventoryPage
        Column {
            id: bag
            objectName: "inventoryScreen"
            property bool editOpen: false
            width: parent.width
            spacing: 17 * scaleUnit
            property int editIndex: -1
            property string editSlot: "gear"
            function editItem(i) {
                editIndex=i
                var it=i>=0?c.inventory[i]:{name:"",qty:1,weight:0,category:"Gear",description:"",equipSlot:"gear"}
                editSlot=it.equipSlot||"gear"
                itemName.value=it.name;itemQty.value=""+it.qty;itemWeight.value=""+it.weight;itemCost.value=it.cost||game.itemCost(it.name)
                itemCategory.value=it.category;itemDetails.value=it.description||""
                armorBase.value=""+(it.armorBase===undefined?11:it.armorBase)
                armorCap.value=""+(it.armorDexCap===undefined?-1:it.armorDexCap)
                armorKind.value=it.armorCategory||"light";armorMagic.value=""+(it.acBonus||0)
                armorStrength.value=""+(it.armorStrengthMin||0)
                stealthPenalty=!!it.armorStealthDisadvantage
                shieldMagic.value=""+(it.acBonus||0)
                attackAbility.value=it.attackAbility||"STR";toHitBonus.value=""+(it.attackBonus||0)
                mainDice.value=it.damageDice||"1d6";flatBonus.value=""+(it.damageBonus||0)
                mainType.value=it.damageType||"Slashing";extraDice.value=it.extraDamage||"";extraType.value=it.extraType||""
                proficiencyEnabled=it.proficient!==false;abilityDamageEnabled=it.damageAbility!==false
                heavyWeapon=!!it.heavyWeapon;rangedWeapon=!!it.rangedWeapon;twoHandedWeapon=!!it.twoHandedWeapon
                lightWeapon=!!it.lightWeapon;nickWeapon=!!it.nickWeapon
                            editorOverlay.open(bag, i<0?"New Item":"Edit Item")
            }
            property bool proficiencyEnabled: true
            property bool abilityDamageEnabled: true
            property bool stealthPenalty: false
            property bool heavyWeapon: false
            property bool rangedWeapon: false
            property bool twoHandedWeapon: false
            property bool lightWeapon: false
            property bool nickWeapon: false
            function applyStandardRules() {
                var r=game.standardItemRules(itemName.value, editSlot);
                if(!r || Object.keys(r).length===0)return;
                if(editSlot==="armor") {
                    armorBase.value=""+r.armorBase; armorCap.value=""+r.armorDexCap;
                    armorKind.value=r.armorCategory; armorStrength.value=""+r.armorStrengthMin;
                    stealthPenalty=!!r.armorStealthDisadvantage;
                } else if(editSlot==="weapon") {
                    heavyWeapon=!!r.heavyWeapon;
                    rangedWeapon=!!r.rangedWeapon;
                    twoHandedWeapon=!!r.twoHandedWeapon;
                    lightWeapon=!!r.lightWeapon;nickWeapon=!!r.nickWeapon;
                    if(r.attackAbility!==undefined)attackAbility.value=r.attackAbility;
                    if(r.damageDice!==undefined)mainDice.value=r.damageDice;
                    if(r.damageType!==undefined)mainType.value=r.damageType;
                }
            }
            function saveItem() {
                var item={name:itemName.value,qty:Number(itemQty.value),weight:Number(itemWeight.value),
                          category:itemCategory.value,description:itemDetails.value,equipSlot:editSlot,cost:itemCost.value}
                if(editSlot==="armor"){
                    item.armorBase=Number(armorBase.value);item.armorDexCap=Number(armorCap.value);
                    item.armorCategory=armorKind.value;item.acBonus=Number(armorMagic.value)
                    item.armorStealthDisadvantage=stealthPenalty;item.armorStrengthMin=Number(armorStrength.value)
                }else if(editSlot==="shield")item.acBonus=Number(shieldMagic.value)
                else if(editSlot==="weapon"){
                    item.attackAbility=attackAbility.value;item.proficient=proficiencyEnabled;
                    item.attackBonus=Number(toHitBonus.value);item.damageDice=mainDice.value;
                    item.damageAbility=abilityDamageEnabled;item.damageBonus=Number(flatBonus.value);
                    item.damageType=mainType.value;item.extraDamage=extraDice.value;item.extraType=extraType.value
                    item.heavyWeapon=heavyWeapon;item.rangedWeapon=rangedWeapon;item.twoHandedWeapon=twoHandedWeapon
                    item.lightWeapon=lightWeapon;item.nickWeapon=nickWeapon
                }
                if(game.upsertEquipment(editIndex,JSON.stringify(item)))editorOverlay.close()
            }
            Row {
                width:parent.width;spacing:20*scaleUnit
                Text {text:"INVENTORY  /  "+(c.inventory||[]).length+" entries";width:parent.width-420*scaleUnit;height:64*scaleUnit;font.pixelSize:36*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {
                    objectName:"coinBalance";property string denomination:"GP"
                    label:"    "+app.coinTotal()+" TOTAL";width:400*scaleUnit;height:64*scaleUnit;fontSize:30*scaleUnit
                    onActivated:coinPopup.open("GP")
                    Rectangle {x:14*scaleUnit;anchors.verticalCenter:parent.verticalCenter;width:40*scaleUnit;height:40*scaleUnit;radius:width/2;color:"#F7F7F2";border.color:"#171717";border.width:2*scaleUnit
                        Rectangle {anchors.centerIn:parent;width:28*scaleUnit;height:28*scaleUnit;radius:width/2;color:"transparent";border.color:"#171717";border.width:1*scaleUnit}
                    }
                }
            }
            Text {text:"ACTIVE EQUIPMENT EFFECTS";font.pixelSize:28*scaleUnit;font.bold:true}
            Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:23*scaleUnit;
                  text:"Stealth: "+(c.stealthDisadvantage?"DISADVANTAGE":"normal")+
                       "  |  Speed: "+(c.effectiveSpeed===undefined?c.speed:c.effectiveSpeed)+" ft"+
                       "  |  Spells: "+(c.spellcastingBlocked?"BLOCKED":"allowed")}
            Repeater {model:c.equipmentWarnings||[]
                Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:22*scaleUnit;color:"#333";text:"! "+modelData}
            }
            Rectangle {
                width:parent.width; height:180*scaleUnit; color:"white";border.color:"#111";border.width:3*scaleUnit
                Column {anchors.fill:parent;anchors.margins:15*scaleUnit;spacing:8*scaleUnit
                    Row {width:parent.width;spacing:12*scaleUnit
                        Text {text:"ARMOR CLASS   "+c.armorClass;width:parent.width-172*scaleUnit;height:64*scaleUnit;font.pixelSize:34*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                        UiButton {objectName:"armorTrainingEdit";label:"EDIT";width:160*scaleUnit;height:64*scaleUnit;fontSize:26*scaleUnit;onActivated:armorTrainingPopup.open()}
                    }
                    Text {text:"Armor: "+equippedName("armor")+"   /   Shield: "+equippedName("shield");font.pixelSize:25*scaleUnit;elide:Text.ElideRight;width:parent.width}
                    Text {text:"Main: "+equippedName("weapon","main")+"   /   Off: "+equippedName("weapon","off");font.pixelSize:25*scaleUnit;elide:Text.ElideRight;width:parent.width}
                }
            }
            Row {width:parent.width;spacing:12*scaleUnit
                Text {text:"EQUIPMENT & ITEMS";width:440*scaleUnit;height:68*scaleUnit;verticalAlignment:Text.AlignVCenter;font.pixelSize:31*scaleUnit;font.bold:true}
                UiButton {objectName:"carryingButton";label:Number(game.carrying.weight).toFixed(2).replace(/\.00$/,"").replace(/(\.\d)0$/,"$1")+" / "+game.carrying.limit+" lb · "+(game.carrying.encumbered?"Encumbered":"Unencumbered")+" · EDIT";width:parent.width-452*scaleUnit;height:68*scaleUnit;fontSize:24*scaleUnit;dark:game.carrying.encumbered;onActivated:carryPopup.open()}
            }
            Text {text:"Use MAIN and OFF to equip two separate weapons. A stack of two daggers can fill both. Off-hand equipment replaces a shield and updates AC.";font.pixelSize:22*scaleUnit;width:parent.width;wrapMode:Text.WordWrap;color:"#444"}
            Grid {
                objectName:"inventoryList"
                width:parent.width;columns:1;rowSpacing:8*scaleUnit
                Repeater {model:c.inventory||[]
                    Rectangle {
                        objectName:"inventoryRow"
                        width:parent.width;height:116*scaleUnit
                        color:modelData.equipped?"#d9d9d5":index%2?"#eeeeeb":"white";border.width:modelData.equipped?3:1;border.color:modelData.equipped?"#111":"#666"
                        Row {
                            anchors.fill:parent;anchors.margins:10*scaleUnit;spacing:12*scaleUnit
                            Column {
                                width:parent.width-itemActions.width-12*scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:4*scaleUnit
                                Text {text:modelData.name;font.pixelSize:25*scaleUnit;font.bold:true;elide:Text.ElideRight;width:parent.width}
                                Text {text:modelData.category+(modelData.equipped?" · "+(modelData.equipSlot==="weapon"?(modelData.equippedHands||[]).join(" + ").toUpperCase():"EQUIPPED"):"");font.pixelSize:23*scaleUnit;elide:Text.ElideRight;width:parent.width}
                                Text {objectName:"inventoryMetrics";text:(modelData.weight||0)+" lb · "+(modelData.cost||game.itemCost(modelData.name)||"cost unset")+" each";font.pixelSize:22*scaleUnit;elide:Text.ElideRight;width:parent.width}
                            }
                            Row {
                                id:itemActions;spacing:8*scaleUnit;anchors.verticalCenter:parent.verticalCenter
                                UiButton {label:"−";width:72*scaleUnit;height:64*scaleUnit;fontSize:25*scaleUnit;onActivated:game.changeInventoryQty(index,-1)}
                                Text {text:"×"+modelData.qty;width:80*scaleUnit;height:64*scaleUnit;font.pixelSize:28*scaleUnit;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
                                UiButton {label:"+";width:72*scaleUnit;height:64*scaleUnit;fontSize:25*scaleUnit;onActivated:game.changeInventoryQty(index,1)}
                                UiButton {label:hasHand(modelData,"main")?"✓ MAIN":"MAIN";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;width:136*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;selected:hasHand(modelData,"main");onActivated:game.toggleEquipHand(index,"main")}
                                UiButton {label:hasHand(modelData,"off")?"✓ OFF":"OFF";visible:modelData.equipSlot==="weapon";enabled:modelData.qty>0;width:124*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;selected:hasHand(modelData,"off");onActivated:game.toggleEquipHand(index,"off")}
                                UiButton {label:modelData.equipped?"UNEQUIP":modelData.equipSlot==="armor"&&modelData.armorCategory==="medium"&&!(c.armorTraining&&c.armorTraining.medium)?"UNTRAINED":"EQUIP";visible:modelData.equipSlot==="armor"||modelData.equipSlot==="shield";enabled:modelData.qty>0&&(modelData.equipped||modelData.equipSlot!=="armor"||modelData.armorCategory!=="medium"||!!(c.armorTraining&&c.armorTraining.medium));width:170*scaleUnit;height:64*scaleUnit;fontSize:23*scaleUnit;dark:modelData.equipped;onActivated:game.toggleEquip(index)}
                                UiButton {label:"EDIT";width:100*scaleUnit;height:64*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.editItem(index)}
                                UiButton {objectName:"ruleHelp";visible:game.referencePage(modelData.name,"item")>0;label:"?";width:56*scaleUnit;height:64*scaleUnit;fontSize:30*scaleUnit;onActivated:app.openRule(modelData.name,"item")}
                            }
                        }
                    }
                }
            }
            UiButton {label:"NEW ITEM";width:280*scaleUnit;height:78*scaleUnit;onActivated:bag.editItem(-1)}
            Column {
                parent: editorOverlay.host
                width: editorOverlay.host.width
                visible: bag.editOpen
                spacing: 16*scaleUnit

            EditLine {id:itemName;objectName:"itemNameField";width:parent.width;caption:"Name";textScale:scaleUnit}
            UiButton {visible:bag.editSlot==="armor"||bag.editSlot==="weapon";
                      label:"LOAD STANDARD SRD ITEM RULES";width:600*scaleUnit;height:78*scaleUnit;
                      onActivated:bag.applyStandardRules()}
            Row {spacing:12*scaleUnit
                EditLine {id:itemQty;width:310*scaleUnit;caption:"Quantity";textScale:scaleUnit}
                EditLine {id:itemWeight;width:310*scaleUnit;caption:"Weight (lb each)";textScale:scaleUnit}
                EditLine {id:itemCost;objectName:"itemCostField";width:400*scaleUnit;caption:"Cost each (e.g. 2 GP)";textScale:scaleUnit}
            }
            EditLine {id:itemCategory;width:parent.width;caption:"Category";textScale:scaleUnit}
            EditLine {id:itemDetails;width:parent.width;caption:"Description / notes";textScale:scaleUnit}
            Text {text:"EQUIP AS";font.pixelSize:27*scaleUnit;font.bold:true}
            Row {spacing:9*scaleUnit
                Repeater {model:["gear","armor","shield","weapon"]
                    UiButton {label:modelData.toUpperCase();width:210*scaleUnit;height:78*scaleUnit;selected:bag.editSlot===modelData;fontSize:23*scaleUnit;onActivated:bag.editSlot=modelData}
                }
            }
            Column {visible:bag.editSlot==="armor";width:parent.width;spacing:12*scaleUnit
                Text {text:"ARMOR AC FORMULA";font.pixelSize:29*scaleUnit;font.bold:true}
                Row {spacing:12*scaleUnit
                    EditLine {id:armorBase;width:320*scaleUnit;caption:"Base AC (Leather: 11)";textScale:scaleUnit}
                    EditLine {id:armorCap;width:360*scaleUnit;caption:"Dex cap (-1 unlimited)";textScale:scaleUnit}
                }
                Row {spacing:12*scaleUnit
                    EditLine {id:armorKind;width:320*scaleUnit;caption:"Armor type (light / medium / heavy)";textScale:scaleUnit}
                    EditLine {id:armorMagic;width:290*scaleUnit;caption:"Magic AC bonus (+1 etc.)";textScale:scaleUnit}
                    EditLine {id:armorStrength;width:275*scaleUnit;caption:"Minimum STR (0 none)";textScale:scaleUnit}
                }
            }
                UiButton { visible:bag.editSlot==="armor"; label:bag.stealthPenalty?"✓ STEALTH DISADVANTAGE":"STEALTH NORMAL";
                           selected:bag.stealthPenalty;width:510*scaleUnit;height:79*scaleUnit;
                           onActivated:bag.stealthPenalty=!bag.stealthPenalty }
            Column {visible:bag.editSlot==="shield";width:parent.width;spacing:10*scaleUnit
                Text {text:"A trained shield gives +2 AC; add a magic bonus only if applicable.";font.pixelSize:25*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
                EditLine {id:shieldMagic;width:380*scaleUnit;caption:"Extra magic AC bonus";textScale:scaleUnit}
            }
            Column {visible:bag.editSlot==="weapon";width:parent.width;spacing:14*scaleUnit
                Text {text:"WEAPON ATTACK & DAMAGE";font.pixelSize:30*scaleUnit;font.bold:true}
                Row {spacing:12*scaleUnit
                    EditLine {id:attackAbility;width:300*scaleUnit;caption:"Ability (STR/DEX/CHA...)";textScale:scaleUnit}
                    EditLine {id:toHitBonus;width:320*scaleUnit;caption:"Extra to-hit bonus";textScale:scaleUnit}
                }
                Row {spacing:12*scaleUnit
                    EditLine {id:mainDice;width:320*scaleUnit;caption:"Main damage dice (1d8)";textScale:scaleUnit}
                    EditLine {id:flatBonus;width:300*scaleUnit;caption:"Flat damage bonus";textScale:scaleUnit}
                }
                EditLine {id:mainType;width:parent.width;caption:"Main damage type";textScale:scaleUnit}
                Row {spacing:12*scaleUnit
                    EditLine {id:extraDice;width:310*scaleUnit;caption:"Extra dice (2d4)";textScale:scaleUnit}
                    EditLine {id:extraType;width:320*scaleUnit;caption:"Extra type (Cold)";textScale:scaleUnit}
                }
                Row {spacing:15*scaleUnit
                    UiButton {label:bag.proficiencyEnabled?"✓ PROFICIENT":"NOT PROFICIENT";selected:bag.proficiencyEnabled;width:345*scaleUnit;height:84*scaleUnit;fontSize:21*scaleUnit;onActivated:bag.proficiencyEnabled=!bag.proficiencyEnabled}
                    UiButton {label:bag.abilityDamageEnabled?"✓ ABILITY DAMAGE":"NO ABILITY DAMAGE";selected:bag.abilityDamageEnabled;width:380*scaleUnit;height:84*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.abilityDamageEnabled=!bag.abilityDamageEnabled}
                }
                Row {spacing:10*scaleUnit
                    UiButton {label:bag.heavyWeapon?"✓ HEAVY":"NOT HEAVY";selected:bag.heavyWeapon;width:280*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.heavyWeapon=!bag.heavyWeapon}
                    UiButton {label:bag.rangedWeapon?"✓ RANGED":"MELEE";selected:bag.rangedWeapon;width:270*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.rangedWeapon=!bag.rangedWeapon}
                    UiButton {label:bag.twoHandedWeapon?"✓ TWO-HANDED":"ONE-HANDED";selected:bag.twoHandedWeapon;width:325*scaleUnit;height:77*scaleUnit;fontSize:20*scaleUnit;onActivated:bag.twoHandedWeapon=!bag.twoHandedWeapon}
                }
                Row {spacing:14*scaleUnit
                    UiButton {label:bag.lightWeapon?"✓ LIGHT":"NOT LIGHT";selected:bag.lightWeapon;width:270*scaleUnit;height:75*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.lightWeapon=!bag.lightWeapon}
                    UiButton {label:bag.nickWeapon?"✓ NICK":"NO NICK";selected:bag.nickWeapon;width:270*scaleUnit;height:75*scaleUnit;fontSize:22*scaleUnit;onActivated:bag.nickWeapon=!bag.nickWeapon}
                }
                Text {text:"Two hands can hold separate one-handed weapons. An extra Bonus Action attack requires two Light weapons; extra damage omits a positive ability modifier unless you have the Two-Weapon Fighting style. Nick requires Weapon Mastery (SRD pp. 88–91).";width:parent.width;wrapMode:Text.WordWrap;color:"#555";font.pixelSize:22*scaleUnit}
            }
            Row {spacing:12*scaleUnit
                UiButton {objectName:"saveItemButton";label:"SAVE ITEM";dark:true;width:310*scaleUnit;height:83*scaleUnit;onActivated:bag.saveItem()}
                UiButton {objectName:"removeItemButton";label:"REMOVE SELECTED";enabled:bag.editIndex>=0;width:360*scaleUnit;height:83*scaleUnit;onActivated:{if(game.deleteInventory(bag.editIndex))editorOverlay.close()}}
            }

            }
        }
    }

    Component {
        id: advancementPage
        Column {
            width:parent.width;spacing:21*scaleUnit
            Rectangle {visible:!c.genericCharacter;
                width: parent.width
                color: "#F0F0EC"
                border.color: "#151515"
                border.width: 3*scaleUnit
                height: guideBody.implicitHeight+46*scaleUnit
                Column {
                    id: guideBody
                    x:22*scaleUnit
                    y:23*scaleUnit
                    width: parent.width-44*scaleUnit
                    spacing:18*scaleUnit
                    Text {text:"GUIDED LEVEL-UP · FIEND WARLOCK";font.pixelSize:34*scaleUnit;font.bold:true;width:parent.width;wrapMode:Text.WordWrap}
                    Text {text:"Follow the checklist, then edit your sheet below or spells in the Spells tab. Progress is saved. Nothing changes automatically.";font.pixelSize:24*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}
                    Row {
                        spacing:12*scaleUnit
                        UiButton {label:"PREVIOUS";width:260*scaleUnit;height:75*scaleUnit;fontSize:23*scaleUnit;onActivated:game.setGuideTargetLevel(app.guideTarget()-1)}
                        Text {text:"LEVEL "+app.guideTarget();width:190*scaleUnit;font.pixelSize:36*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                        UiButton {label:"NEXT";width:220*scaleUnit;height:75*scaleUnit;fontSize:23*scaleUnit;onActivated:game.setGuideTargetLevel(app.guideTarget()+1)}
                        UiButton {label:"MY NEXT";width:240*scaleUnit;height:75*scaleUnit;fontSize:22*scaleUnit;onActivated:game.setGuideTargetLevel(Math.min(20,(c.level||4)+1))}
                    }
                    Rectangle {
                        width:parent.width;height:summaryText.implicitHeight+34*scaleUnit
                        color:"white";border.width:2;border.color:"#444"
                        Text {
                            id:summaryText
                            x:14*scaleUnit;y:17*scaleUnit;width:parent.width-28*scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:26*scaleUnit
                            text:{var r=app.guideRow(app.guideTarget());return r?("Warlock "+r.level+" · Proficiency +"+r.proficiency+" · "+r.invocations+" invocations · "+r.cantrips+" cantrips · "+r.preparedSpells+" prepared spells · "+r.pactSlots+" level-"+r.pactSlotLevel+" Pact slots"+(r.newFiendSpells.length?"\nFiend spells: "+r.newFiendSpells.join(", "):"")+(r.feature?"\nFeature: "+r.feature:"")):""}
                        }
                    }
                    Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*scaleUnit;text:"Check the imported level-4 choices before proceeding: the SRD allows 3 Warlock cantrips and 5 Warlock prepared spells at level 4. Your imported sheet may not list all of them; Fiend and Magic Initiate spells are separate.";visible:c.level===4&&app.guideTarget()===5}
                    Text {text:{var n=app.guideTarget(),ss=app.guideTasks(n),count=0;for(var k=0;k<ss.length;k++) if(app.guideDone(n,ss[k].id))count++;return count+" / "+ss.length+" STEPS COMPLETE"} font.pixelSize:29*scaleUnit;font.bold:true}
                    Repeater {
                        model:app.guideTasks(app.guideTarget())
                        Rectangle {
                            width:guideBody.width
                            height:guideStep.implicitHeight+28*scaleUnit
                            border.width:2;border.color:"#333";color:app.guideDone(app.guideTarget(),modelData.id)?"#EEEEEA":"white"
                            Column {
                                id:guideStep;x:14*scaleUnit;y:14*scaleUnit;width:parent.width-28*scaleUnit;spacing:12*scaleUnit
                                Text {text:modelData.title;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:29*scaleUnit;font.bold:true}
                                Text {text:modelData.body;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*scaleUnit;lineHeight:1.2}
                                UiButton {label:app.guideDone(app.guideTarget(),modelData.id)?"✓ DONE":"MARK DONE";dark:app.guideDone(app.guideTarget(),modelData.id);width:300*scaleUnit;height:74*scaleUnit;fontSize:24*scaleUnit;onActivated:game.setGuideStepDone(app.guideTarget(),modelData.id,!app.guideDone(app.guideTarget(),modelData.id))}
                            }
                        }
                    }
                    UiButton {label:"CLEAR CHECKLIST";width:390*scaleUnit;height:82*scaleUnit;fontSize:25*scaleUnit;onActivated:game.resetGuideSteps(app.guideTarget())}
                    UiButton {label:"SET MY LEVEL TO "+app.guideTarget();dark:true;width:520*scaleUnit;height:90*scaleUnit;fontSize:27*scaleUnit;enabled:app.guideComplete(app.guideTarget()) && app.guideTarget()===(c.level||4)+1;opacity:enabled?1:0.35;onActivated:game.finishGuidedLevel(app.guideTarget())}
                    Text {text:"The final button changes only the level number; it does not apply any other changes. Reference: SRD 5.2.1, pages 23 and 70–76. Multiclass characters need different rules.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:21*scaleUnit;color:"#555"}
                }
            }
            Text {text:"LEVEL UP & CHARACTER EDITOR";font.pixelSize:34*scaleUnit;font.bold:true}
            Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*scaleUnit;text:"Manual upgrades: these controls change your sheet, but do not automatically grant class abilities, new spell slots, or feats. Use your rulebook and DM's decisions."}
            Row {spacing:15*scaleUnit
                UiButton {label:"LEVEL −";width:260*scaleUnit;height:90*scaleUnit;onActivated:game.setLevel(Math.max(1,(c.level||4)-1))}
                Text {text:"LEVEL " + (c.level||4);width:225*scaleUnit;font.pixelSize:36*scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
                UiButton {label:"LEVEL +";width:260*scaleUnit;height:90*scaleUnit;onActivated:game.setLevel(Math.min(20,(c.level||4)+1))}
            }
            Text {text:"ABILITY SCORES";font.pixelSize:32*scaleUnit;font.bold:true}
            Repeater {model:c.abilities||[]
                Row {spacing:12*scaleUnit
                    Text {text:modelData.name; width:155*scaleUnit;font.pixelSize:29*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    UiButton {label:"−";width:120*scaleUnit;height:65*scaleUnit;onActivated:game.setAbility(index,modelData.score-1)}
                    Text {text:modelData.score+" ("+signed(modelData.modifier)+")";width:255*scaleUnit;font.pixelSize:30*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    UiButton {label:"+";width:120*scaleUnit;height:65*scaleUnit;onActivated:game.setAbility(index,modelData.score+1)}
                }
            }
            Text {text:"STATS · ENTER A VALUE AND SAVE";font.pixelSize:31*scaleUnit;font.bold:true}
            Repeater {
                model:[{k:"maxHP",label:"Max HP"},{k:"armorClass",label:"Armor Class"},{k:"speed",label:"Speed (ft)"},{k:"proficiencyBonus",label:"Proficiency"},{k:"spellSaveDC",label:"Spell Save DC"},{k:"spellAttackBonus",label:"Spell Attack"},{k:"pactLevel",label:"Pact Slot Level"},{k:"pactMax",label:"Pact Slot Count"}]
                Row {visible:!c.genericCharacter||["pactLevel","pactMax"].indexOf(modelData.k)<0;spacing:15*scaleUnit
                    Text {text:modelData.label;width:430*scaleUnit;font.pixelSize:27*scaleUnit;verticalAlignment:Text.AlignVCenter}
                    EditLine {id:statField;caption:"";width:190*scaleUnit;textScale:scaleUnit;value:""+(c[modelData.k]||0)}
                    UiButton {label:"SAVE";width:195*scaleUnit;height:72*scaleUnit;onActivated:game.setStat(modelData.k,Number(statField.value))}
                }
            }
            Text {text:"FEATURES, FEATS & INVOCATIONS";font.pixelSize:31*scaleUnit;font.bold:true}
            Repeater {model:c.features||[]
                Row {spacing:12*scaleUnit
                    Text {text:"• "+modelData;width:710*scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:25*scaleUnit}
                    UiButton {label:"REMOVE";width:175*scaleUnit;height:70*scaleUnit;onActivated:game.removeFeature(index)}
                }
            }
            EditLine {id:featureName;width:parent.width;caption:"New feature / feat / invocation";textScale:scaleUnit}
            UiButton {label:"ADD FEATURE";width:330*scaleUnit;height:80*scaleUnit;dark:true;onActivated:{game.addFeature(featureName.value);featureName.value=""}}
            Text {text:"ADDITIONAL ATTACKS (SPELLS ETC.)";font.pixelSize:31*scaleUnit;font.bold:true}
            Text {text:"Equipped weapon attacks are edited in INVENTORY, not here.";font.pixelSize:23*scaleUnit;color:"#555"}
            Repeater {model:c.attacks||[]
                Row {spacing:12*scaleUnit
                    Text {text:modelData.name+"  "+modelData.damage;width:590*scaleUnit;elide:Text.ElideRight;font.pixelSize:25*scaleUnit}
                    UiButton {label:"EDIT";width:160*scaleUnit;height:67*scaleUnit;onActivated:{attIndex=index;attName.value=modelData.name;attHit.value=""+modelData.hit;attDamage.value=modelData.damage;attType.value=modelData.type;attExtra.value=modelData.extraDamage||""}}
                }
            }
            property int attIndex:-1
            UiButton {label:"NEW ATTACK";width:260*scaleUnit;height:75*scaleUnit;onActivated:{attIndex=-1;attName.value="";attHit.value="0";attDamage.value="1d6";attType.value="";attExtra.value=""}}
            EditLine {id:attName;width:parent.width;caption:"Attack name";textScale:scaleUnit}
            Row {spacing:12*scaleUnit
                EditLine {id:attHit;width:195*scaleUnit;caption:"To hit";textScale:scaleUnit}
                EditLine {id:attDamage;width:280*scaleUnit;caption:"Damage (1d8+2)";textScale:scaleUnit}
                EditLine {id:attType;width:280*scaleUnit;caption:"Damage type";textScale:scaleUnit}
            }
            EditLine {id:attExtra;width:parent.width;caption:"Extra damage dice (optional)";textScale:scaleUnit}
            Row {spacing:12*scaleUnit
                UiButton {label:"SAVE ATTACK";width:300*scaleUnit;height:80*scaleUnit;dark:true;onActivated:game.upsertAttack(attIndex,attName.value,Number(attHit.value),attDamage.value,attType.value,attExtra.value)}
                UiButton {label:"REMOVE SELECTED";width:340*scaleUnit;height:80*scaleUnit;onActivated:game.deleteAttack(attIndex)}
            }
        }
    }

    Component {
        id: libraryPage
        Column {
            id: lib


            width: parent.width
            spacing: 14*scaleUnit
            property string selectedName: ""
            property int selectedPage: 0
            property string category: "All"
            property real zoom: 1.0
            Text {text:"RULES LIBRARY — ORIGINAL SRD PAGES";font.pixelSize:34*scaleUnit;font.bold:true}
            Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*scaleUnit;text:"Search headings by name, not every mention in the text. Exact names come first. Choose a heading to open the original formatted SRD page."}
            EditLine {id:libraryQuery;caption:"Search spells, monsters, rules, items";width:parent.width;textScale:scaleUnit}
            Flow {
                width:parent.width;spacing:8*scaleUnit
                Repeater {
                    model: [
                        {title:"ALL",cat:"All"}, {title:"SPELLS",cat:"Spells"},
                        {title:"CLASSES",cat:"Classes"}, {title:"MONSTERS",cat:"Monsters"},
                        {title:"MAGIC ITEMS",cat:"Magic items"}, {title:"RULES",cat:"Rules glossary"}
                    ]
                    delegate: UiButton {
                        label:modelData.title
                        width:(modelData.cat==="Magic items"?215:180)*scaleUnit
                        height:64*scaleUnit; fontSize:19*scaleUnit
                        selected:lib.category===modelData.cat
                        onActivated:lib.category=modelData.cat
                    }
                }
            }
            Text {text:libraryQuery.value.trim().length?"MATCHING HEADINGS (maximum 35)":"TYPE A HEADING TO SEARCH";font.pixelSize:27*scaleUnit;font.bold:true}
            Rectangle {
                width: parent.width; height: 320*scaleUnit; color:"#eeeeea"; border.width: 2
                PagedView {
                    id: libraryList
                    onPageTurned: app.requestFullRefresh()
                    anchors.fill: parent; anchors.margins: 6*scaleUnit
                    clip: true
                    contentWidth: width
                    contentHeight: headingRows.implicitHeight
                    property var results: game.searchLibrary(libraryQuery.value,lib.category)
                    onResultsChanged: contentY = 0
                    Column {
                    id: headingRows
                    width: libraryList.width
                    spacing: 4*scaleUnit
                    Repeater {
                    model: game.searchLibrary(libraryQuery.value,lib.category)
                    delegate: Rectangle {
                        width:libraryList.width; height: 96*scaleUnit
                        border.width: 1; color: lib.selectedPage===Number(modelData.page)?"#d4d4d0":index%2===0?"white":"#eeeeea"
                        MouseArea {anchors.fill:parent;onClicked:ruleReader.show(Number(modelData.page)||1,modelData.name,"")}
                        Row {
                            anchors.fill:parent;anchors.margins:8*scaleUnit;spacing:10*scaleUnit
                            Column {width:parent.width-200*scaleUnit;spacing:2*scaleUnit
                                Text {width:parent.width;text:modelData.name;maximumLineCount:1;elide:Text.ElideRight;font.pixelSize:24*scaleUnit;font.bold:true}
                                Text {width:parent.width;text:(modelData.kind||modelData.category)+" • Page "+modelData.page;elide:Text.ElideRight;font.pixelSize:19*scaleUnit;color:"#555"}
                            }
                            UiButton {label:"VIEW";width:170*scaleUnit;height:65*scaleUnit;onActivated:ruleReader.show(Number(modelData.page)||1,modelData.name,"")}
                        }
                    }
                }
            }
                    }
                    }
            Text {visible:lib.selectedPage===0;text:"Choose a heading above to view its original PDF page. Search results never display the jumbled two-column extracted text.";font.pixelSize:24*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}

            UiButton {label:"IMPORT OFFLINE SRD JSON";width:575*scaleUnit;height:82*scaleUnit;dark:true;onActivated:game.importLibrary()}
            Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:20*scaleUnit;text:"The corrected heading-only SRD index is built in. Original pages are bundled as PNG images in rules-pages/. Older page-text indexes are ignored."}
            Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:20*scaleUnit;text:"This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode."}
        }
    }


    Component {id:featuresPage
        FeaturesPage {game:app.game;scaleUnit:app.scaleUnit
            onEditRequested:function(kind,title,fields,index){profileEditor.openEditor(kind,title,fields,index)}
            onDetailsRequested:function(title,body,source,kind,fields,index){profileDetails.show(title,body,source,kind,fields,index)}
        }
    }
    Component {id:trainingPage
        TrainingPage {game:app.game;scaleUnit:app.scaleUnit
            onEditRequested:function(kind,title,fields,index){profileEditor.openEditor(kind,title,fields,index)}
            onArmorEditRequested:armorTrainingPopup.open()
        }
    }
    Component {id:backgroundPage
        BackgroundPage {game:app.game;scaleUnit:app.scaleUnit
            onEditRequested:function(kind,title,fields,index){profileEditor.openEditor(kind,title,fields,index)}
            onDetailsRequested:function(title,body,source,kind,fields,index){profileDetails.show(title,body,source,kind,fields,index)}
        }
    }

    Component {id:charactersPage
        CharactersPage {game:app.game;scaleUnit:app.scaleUnit;onCreateRequested:characterCreator.open();onAboutRequested:app.openAbout()}
    }
    Component {id:aboutPage
        AboutPage {game:app.game;scaleUnit:app.scaleUnit}
    }
}
