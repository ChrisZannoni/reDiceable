import QtQuick
import "style" as Style
Style.JournalPage {
    id:root
    objectName:"characterCreator"
    visible:false;color:Style.Theme.paperFor("#F7F7F2")
    property var game
    property real scaleUnit:1
    property int step:0
    property var draft:({})
    property string error:""
    property string draftId:""
    property bool restoring:false
    property bool finishing:false
    property int resumePage:0
    signal draftSaved()
    MouseArea {anchors.fill:parent;onClicked:{root.forceActiveFocus();Qt.inputMethod.hide()}}
    Timer {id:draftSave;interval:900;onTriggered:root.saveDraft()}
    Timer {id:restorePosition;interval:100;onTriggered:{pages.rebuildPages();pages.turnPage(root.resumePage-pages.sheetIndex)}}
    function scheduleDraftSave(){if(visible&&!restoring&&!finishing&&!draftSave.running)draftSave.start()}
    onDraftChanged:scheduleDraftSave()
    readonly property var classes:game.creationClasses
    readonly property var guide:{for(var i=0;i<classes.length;i++)if(classes[i].name===draft.classChoice)return classes[i];return classes.length?classes[classes.length-1]:({})}
    readonly property var titles:["Identity & class","Origin","Ability scores & saves","Skill training","Armor, weapons & tools","Starting stats","Features & choices","Equipment & money","Spells & counters","Review & create"]
    readonly property var abilityNames:["STR","DEX","CON","INT","WIS","CHA"]
    readonly property var skillNames:["Acrobatics","Animal Handling","Arcana","Athletics","Deception","History","Insight","Intimidation","Investigation","Medicine","Nature","Perception","Performance","Persuasion","Religion","Sleight of Hand","Stealth","Survival"]
    signal refreshRequested()
    signal ruleRequested(int page,string heading)
    signal catalogRequested(string kind,bool guideOnly)
    signal guidedSpellsRequested(string bucket,string className,int minLevel,int maxLevel,string prompt)
    signal created()
    readonly property var packageData:game.startingPackages()
    readonly property var spellGuide:game.spellCreationGuide(draft.classChoice||"Custom",Number(draft.level)||1)
    function addCatalog(id,qty){if(id.indexOf("spell:")===0){var spells=(draft.catalogSpells||[]).slice();if(spells.indexOf(id)<0)spells.push(id);put("catalogSpells",spells)}else{var items=(draft.catalogItems||[]).slice(),found=false;for(var i=0;i<items.length;i++)if(items[i].id===id){items[i]={id:id,qty:items[i].qty+qty};found=true}if(!found)items.push({id:id,qty:qty});put("catalogItems",items)}}
    function spellGroupsFor(id){if(draft.spellGroups&&draft.spellGroups[id]!==undefined)return draft.spellGroups[id];if((draft.catalogSpells||[]).indexOf(id)<0)return [];var spell=game.catalogEntry(id);return (spell.classes||[]).indexOf(draft.classChoice)>=0?[Number(spell.level)===0?"cantrips":"class"]:["extra"]}
    function groupIds(bucket){var list=draft.catalogSpells||[],out=[];for(var i=0;i<list.length;i++)if(spellGroupsFor(list[i]).indexOf(bucket)>=0)out.push(list[i]);return out}
    function assignSpellGroup(id,bucket){var map=Object.assign({},draft.spellGroups||{}),groups=spellGroupsFor(id).slice();if(groups.indexOf(bucket)<0)groups.push(bucket);map[id]=groups;put("spellGroups",map)}
    function removeSpellGroup(id,bucket){if(bucket==="class")put("wizardPrepared",(draft.wizardPrepared||[]).filter(function(s){return s!==id}));var map=Object.assign({},draft.spellGroups||{}),groups=spellGroupsFor(id).filter(function(g){return g!==bucket});if(groups.length){map[id]=groups;put("spellGroups",map)}else{var list=(draft.catalogSpells||[]).slice();removeCatalog("catalogSpells",list.indexOf(id))}}
    function removeCatalog(key,index){var a=(draft[key]||[]).slice();if(index<0||index>=a.length)return;var id=a[index];a.splice(index,1);if(key==="catalogSpells"){var groups=Object.assign({},draft.spellGroups||{});delete groups[id];put("spellGroups",groups);put("wizardPrepared",(draft.wizardPrepared||[]).filter(function(s){return s!==id}))}put(key,a)}
    function togglePrepared(id){var ids=(draft.wizardPrepared||[]).slice(),index=ids.indexOf(id);if(index<0)ids.push(id);else ids.splice(index,1);put("wizardPrepared",ids)}

    function addCounters(text){var current=String(draft.resources||""),rows=current.split("\n"),extra=text.split("\n");for(var i=0;i<extra.length;i++){var name=extra[i].split("|")[0].trim().toLowerCase(),found=false;for(var j=0;j<rows.length;j++)if(rows[j].split("|")[0].trim().toLowerCase()===name)found=true;if(!found)rows.push(extra[i])}put("resources",rows.filter(function(s){return s.trim().length}).join("\n"))}
    function packageOption(kind){var list=(packageData[kind==="class"?"classes":"backgrounds"]||{})[draft[kind==="class"?"classChoice":"background"]]||[];for(var i=0;i<list.length;i++)if(list[i].id===draft[kind+"Package"])return list[i];return ({})}
    function packageTotal(){return Number(packageOption("class").gold||0)+Number(packageOption("background").gold||0)+Number(draft.gold||0)}
    function packageText(option){var a=[];for(var i=0;i<(option.items||[]).length;i++){var r=option.items[i];a.push(r.qty+" × "+game.catalogEntry(r.id).name)}if(option.choice)a.push("Choose "+(option.choice==="holy"?"a holy symbol":option.choice==="gaming"?"a gaming set":option.choice==="instrument"?"a musical instrument":"an Artisan's Tool or musical instrument"));a.push(option.gold+" GP");return a.join(" · ")}

    function put(key,value){if(draft[key]===value)return;var next=Object.assign({},draft);if(key==="background"||key==="level"){next.spellGuideStep=0;next.spellGuideDone={};var groups=Object.assign({},draft.spellGroups||{});for(var id in groups){var extra=false;groups[id]=groups[id].filter(function(g){var remove=key==="background"?g.indexOf("feat")===0:g.indexOf("arcanum")===0&&Number(value)<11+2*(Number(g.substring(7))-6);if(remove)extra=true;return !remove});if(extra&&groups[id].indexOf("extra")<0)groups[id].push("extra")}next.spellGroups=groups;if(key==="background")next.magicInitiateAbility=""}next[key]=value;draft=next}
    function nested(key,name,value){var values=Object.assign({},draft[key]||{});if(values[name]===value)return;values[name]=value;put(key,values)}
    function toggleSave(name){var a=(draft.saveProficiencies||[]).slice(),i=a.indexOf(name);if(i<0)a.push(name);else a.splice(i,1);put("saveProficiencies",a)}
    function chooseClass(name){
        if(draft.classChoice&&draft.classChoice!==name){var groups={};for(var i=0;i<(draft.catalogSpells||[]).length;i++)groups[draft.catalogSpells[i]]=["extra"];put("spellGroups",groups);put("wizardPrepared",[])}
        put("spellGuideStep",0);put("spellGuideDone",{});put("classPackage","");put("classPackageChoice","");put("classChoice",name);if(name!=="Custom")put("className",name);else put("className","")
        var chosen=guide;put("saveProficiencies",(chosen.saves||[]).slice());var armor={light:false,medium:false,heavy:false,shield:false};for(var i=0;i<(chosen.armor||[]).length;i++)armor[chosen.armor[i]]=true
        put("armorTraining",armor);put("weapons",chosen.weapons||"");put("tools",chosen.tools||"");put("features",chosen.features||"")
    }
    function open(){openDraft("")}
    function resume(id){openDraft(id)}
    function openDraft(id){
        if(visible&&!saveDraft())return
        restoring=true;visible=false;draftId=id||"";resumePage=0
        if(draftId.length){var saved=game.creationDraft(draftId);if(!saved.id){restoring=false;error="This creation draft could not be found.";return}draft=saved.data;step=Number(saved.step)||0;resumePage=Number(saved.pageIndex)||0}
        else{draft={name:"",className:"Fighter",classChoice:"Fighter",level:"1",species:"",background:"",originNotes:"",languages:"Common",scores:{STR:"10",DEX:"10",CON:"10",INT:"10",WIS:"10",CHA:"10"},saveProficiencies:[],skillRanks:{},armorTraining:{},weapons:"",tools:"",bonus:"2",proficiencyOverride:false,maxHP:"10",armorClass:"10",initiative:"0",speed:"30",spellAttackBonus:"0",spellSaveDC:"0",spellcastingAbility:"AUTO",spellAttackOverride:false,spellDCOverride:false,gold:"0",features:"",gear:"",spells:"",resources:"",creationNotes:"",catalogItems:[],catalogSpells:[],spellGroups:{},wizardPrepared:[],spellGuideStep:0,spellGuideDone:{},magicInitiateAbility:"",classPackage:"",backgroundPackage:"",classPackageChoice:"",backgroundPackageChoice:""};chooseClass("Fighter");step=0}
        error="";visible=true;restoring=false;restorePosition.restart();scheduleDraftSave();refreshRequested()
    }
    function saveDraft(){
        draftSave.stop();if(!visible||restoring||finishing)return true
        var savedId=game.saveCreationDraft(draftId,JSON.stringify(draft),step,pages.sheetIndex)
        if(!savedId.length){error=game.characterError;return false}draftId=savedId;return true
    }
    function close(){if(!visible)return true;if(!saveDraft())return false;draftSave.stop();restorePosition.stop();Qt.inputMethod.hide();root.forceActiveFocus();visible=false;draftSaved();refreshRequested();return true}
    function modifier(name){return Math.floor((Number((draft.scores||{})[name]||10)-10)/2)}
    function suggestStats(){var level=Math.max(1,Math.min(20,Number(draft.level)||1)),hit=Number(guide.hitDie||8),con=modifier("CON"),dex=modifier("DEX"),pb=draft.proficiencyOverride?Number(draft.bonus):2+Math.floor((level-1)/4);put("maxHP",String(Math.max(1,hit+con)+(level-1)*Math.max(1,hit/2+1+con)));put("bonus",String(pb));put("initiative",String(dex));put("armorClass",String(10+dex+(draft.classChoice==="Barbarian"?con:draft.classChoice==="Monk"?modifier("WIS"):0)));var ab=draft.classChoice==="Wizard"?"INT":["Cleric","Druid","Ranger"].indexOf(draft.classChoice)>=0?"WIS":"CHA";put("spellAttackBonus",String(pb+modifier(ab)));put("spellSaveDC",String(8+pb+modifier(ab)))}
    function validate(){error="";if(step===0){if(!String(draft.name||"").trim())error="Enter a character name.";else if(!String(draft.className||"").trim())error="Enter a custom class name.";else if(!/^\d+$/.test(String(draft.level))||Number(draft.level)<1||Number(draft.level)>20)error="Level must be 1 to 20."}if(step===7){for(var kind of ["class","background"]){var option=packageOption(kind);if(option.choice&&!(draft[kind+"PackageChoice"]||"").length)error="Choose the tool, instrument or holy symbol for the "+kind+" package."}}if(step===2){for(var i=0;i<abilityNames.length;i++){var v=String((draft.scores||{})[abilityNames[i]]);if(!/^\d+$/.test(v)||Number(v)<1||Number(v)>30)error="Ability scores must be whole numbers from 1 to 30."}}return !error.length}
    function creationDraft(){var data=Object.assign({},draft);data._creationDraftId=draftId;data.spellcastingSettings={ability:draft.spellcastingAbility||"AUTO",className:"AUTO",attackOverride:!!draft.spellAttackOverride,dcOverride:!!draft.spellDCOverride,attackValue:Number(draft.spellAttackBonus)||0,dcValue:Number(draft.spellSaveDC)||0};return data}
    function next(){Qt.inputMethod.hide();root.forceActiveFocus();if(!validate())return;if(step===8&&stepLoader.item&&stepLoader.item.advanceMagic&&stepLoader.item.advanceMagic())return;if(step<9){step++;refreshRequested()}else{if(!saveDraft())return;finishing=true;if(game.createCharacter(JSON.stringify(creationDraft()))){draftId="";close();finishing=false;created()}else{finishing=false;error=game.characterError}}}
    onStepChanged:{scheduleDraftSave();error="";Qt.inputMethod.hide();if(pages)pages.contentY=0;refreshRequested()}
    Row {id:header;x:20*root.scaleUnit;y:(Style.Theme.name==="journal"?0:12)*root.scaleUnit;width:parent.width-40*root.scaleUnit;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;spacing:16*root.scaleUnit
        UiButton {objectName:"creationCancel";label:"SAVE & EXIT";width:240*root.scaleUnit;height:parent.height;fontSize:26*root.scaleUnit;onActivated:root.close()}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"CREATE CHARACTER  ·  "+(root.step+1)+" / 10";width:parent.width-476*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:32*root.scaleUnit;font.bold:true}
        UiButton {label:"CLASS RULES";width:204*root.scaleUnit;height:parent.height;fontSize:24*root.scaleUnit;onActivated:{Qt.inputMethod.hide();root.ruleRequested(Number(root.guide.page)||22,root.draft.className||"Character creation")}}
    }
    Row {id:creationNav;objectName:"creationNavigation";x:24*root.scaleUnit;anchors.top:header.bottom;anchors.topMargin:(Style.Theme.name==="journal"?0:12)*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:(Style.Theme.name==="journal"?48:78)*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        UiButton {objectName:"creationBack";journalAlignToRules:false;label:"BACK";enabled:root.step>0;width:260*root.scaleUnit;height:parent.height;onActivated:{if(root.step===8&&stepLoader.item&&stepLoader.item.backMagic&&stepLoader.item.backMagic())return;root.step--}}
        Style.RuledText {font.family:Style.Theme.bodyFont;text:"Progress saves as a draft. Resume it from Characters.";width:parent.width-600*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap}
        UiButton {objectName:"creationNext";journalAlignToRules:false;label:root.step===9?"CREATE & OPEN":root.step===8?(stepLoader.item&&stepLoader.item.magicLast?"REVIEW CHARACTER":"NEXT SPELL STEP"):"NEXT SECTION";dark:true;width:300*root.scaleUnit;height:parent.height;fontSize:27*root.scaleUnit;onActivated:root.next()}
    }
    Style.RuledText {font.family:Style.Theme.headingFont;id:stepTitle;x:24*root.scaleUnit;anchors.top:creationNav.bottom;anchors.topMargin:(Style.Theme.name==="journal"?0:14)*root.scaleUnit;text:root.titles[root.step];font.pixelSize:38*root.scaleUnit;font.bold:true}
    Style.RuledText {font.family:Style.Theme.headingFont;id:errorText;x:24*root.scaleUnit;anchors.top:stepTitle.bottom;width:parent.width-48*root.scaleUnit;height:root.error.length?96*root.scaleUnit:Style.Theme.name==="journal"?0:12*root.scaleUnit;text:root.error;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
    PagedView {id:pages;objectName:"creationViewport";layoutKey:root.step+":"+Number(root.draft.spellGuideStep||0);anchors{top:errorText.bottom;bottom:parent.bottom;left:parent.left;right:parent.right;margins:24*root.scaleUnit;topMargin:Style.Theme.name==="journal"?0:24*root.scaleUnit;bottomMargin:Style.Theme.name==="journal"?0:24*root.scaleUnit} contentWidth:width;contentHeight:stepLoader.item?stepLoader.item.implicitHeight+24*root.scaleUnit:0;showControls:contentHeight>height;onPageTurned:{root.scheduleDraftSave();Qt.inputMethod.hide();root.refreshRequested()}
        Loader {id:stepLoader;width:pages.width;active:root.visible;sourceComponent:[identity,origin,scores,skills,training,stats,features,equipment,magic,review][root.step]}
    }
    component DraftField: ProfileField {
        property string draftKey:""
        objectName:"creationField"
        width:parent.width;scaleUnit:root.scaleUnit;value:String(root.draft[draftKey]===undefined?"":root.draft[draftKey]);onValueChanged:{if(root.visible&&draftKey.length&&String(root.draft[draftKey])!==value)root.put(draftKey,value)}
    }
    component Hint: Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;color:"#333"}
    component CatalogSelections: Column {
        property string selectionKey
        width:parent.width;spacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
        Repeater {model:root.draft[parent.selectionKey]||[]
            Row {property var selectedEntry:modelData;property int selectedIndex:index;width:parent.width;spacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.bodyFont;text:(typeof modelData==="string"?"":modelData.qty+" × ")+root.game.catalogEntry(typeof modelData==="string"?modelData:modelData.id).name;width:parent.width-150*root.scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
                UiButton {label:"REMOVE";width:138*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:22*root.scaleUnit;onActivated:root.removeCatalog(parent.parent.selectionKey,parent.selectedIndex)}
            }
        }
    }
    component PackageOptions: Column {
        id:packRoot
        property string packageKind
        readonly property var options:(root.packageData[packageKind==="class"?"classes":"backgrounds"]||{})[root.draft[packageKind==="class"?"classChoice":"background"]]||[]
        readonly property var option:root.packageOption(packageKind)
        width:parent.width;spacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.headingFont;visible:packRoot.packageKind==="class";text:"CLASS EQUIPMENT · "+root.draft.className;font.pixelSize:30*root.scaleUnit;font.bold:true}
        UiButton {label:"MANUAL / SKIP PACKAGE";selected:!root.draft[packRoot.packageKind+"Package"];width:parent.width;height:(Style.Theme.name==="journal"?48:66)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.put(packRoot.packageKind+"Package","");root.put(packRoot.packageKind+"PackageChoice","")}}
        Repeater {model:packRoot.options
            Column {width:packRoot.width;spacing:(Style.Theme.name==="journal"?0:8)*root.scaleUnit
                UiButton {objectName:"startingPackageOption";property string optionId:modelData.id;property string packageKind:packRoot.packageKind;label:modelData.label+" · "+modelData.gold+" GP";selected:root.draft[packRoot.packageKind+"Package"]===modelData.id;width:parent.width;height:(Style.Theme.name==="journal"?48:70)*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{root.put(packRoot.packageKind+"Package",modelData.id);root.put(packRoot.packageKind+"PackageChoice","")}}
                Hint {text:root.packageText(modelData)}
            }
        }
        Style.RuledText {font.family:Style.Theme.headingFont;visible:!!packRoot.option.choice;text:"CHOOSE THE INCLUDED ITEM";font.pixelSize:27*root.scaleUnit;font.bold:true}
        Flow {width:parent.width;spacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
            Repeater {model:(root.packageData.choices||{})[packRoot.option.choice]||[]
                UiButton {property string choiceId:modelData;label:root.game.catalogEntry(modelData).name;selected:root.draft[packRoot.packageKind+"PackageChoice"]===modelData;width:(packRoot.width-10*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.put(packRoot.packageKind+"PackageChoice",modelData)}
            }
        }
    }
    Component {id:identity;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:18)*root.scaleUnit
        DraftField {draftKey:"name";caption:"Character name"}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"CHOOSE YOUR CLASS";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Grid {width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
            Repeater {model:root.classes;UiButton {label:modelData.name;selected:root.draft.classChoice===modelData.name;width:(parent.width-24*root.scaleUnit)/3;height:(Style.Theme.name==="journal"?48:64)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.chooseClass(modelData.name)}}
        }
        DraftField {visible:root.draft.classChoice==="Custom";draftKey:"className";caption:"Custom class / multiclass description"}
        DraftField {draftKey:"level";caption:"Starting level (1–20)"}
        Hint {text:"Primary ability: "+root.guide.primary+". Hit die: d"+root.guide.hitDie+". This guide uses SRD 5.2.1 level-1 class choices. For a higher starting level, use CLASS RULES and add every feature and choice up to that level."}
    }}
    Component {id:origin;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:"Choose a background and species. Record background ability increases, feat, skills and tool training; then species traits, size and Speed. Enter final scores in the next section, including any increases exactly once."}
        DraftField {draftKey:"species";caption:"Species"}
        DraftField {draftKey:"background";caption:"Background"}
        DraftField {draftKey:"languages";caption:"Languages (include your origin choices)";multiline:true}
        DraftField {draftKey:"originNotes";caption:"Background score increases / species choices";multiline:true}
        Row {spacing:16*root.scaleUnit
            UiButton {label:"BACKGROUNDS";width:330*root.scaleUnit;height:(Style.Theme.name==="journal"?48:74)*root.scaleUnit;onActivated:root.ruleRequested(83,"Character backgrounds")}
            UiButton {label:"SPECIES";width:260*root.scaleUnit;height:(Style.Theme.name==="journal"?48:74)*root.scaleUnit;onActivated:root.ruleRequested(84,"Character species")}
        }
    }}
    Component {id:scores;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:"Assign scores using your campaign's method (standard array: 15, 14, 13, 12, 10, 8; or point buy / rolls). Prioritize "+root.guide.primary+". Enter final scores after origin increases. Modifiers are calculated for you."}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:16)*root.scaleUnit
            Repeater {model:root.abilityNames;ProfileField {objectName:"creationScore";property string ability:modelData;width:(parent.width-28*root.scaleUnit)/3;caption:modelData+"   MOD "+(root.modifier(modelData)>=0?"+":"")+root.modifier(modelData);scaleUnit:root.scaleUnit;value:String((root.draft.scores||{})[modelData]||"");onValueChanged:if(root.visible)root.nested("scores",ability,value)}}
        }
        Style.RuledText {font.family:Style.Theme.headingFont;text:"SAVING THROW PROFICIENCIES";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Hint {text:"The class suggestions are selected. Adjust for your character's rules. Trained saves add your proficiency bonus."}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:14)*root.scaleUnit
            Repeater {model:root.abilityNames;UiButton {label:modelData;selected:(root.draft.saveProficiencies||[]).indexOf(modelData)>=0;width:(parent.width-28*root.scaleUnit)/3;height:(Style.Theme.name==="journal"?48:74)*root.scaleUnit;onActivated:root.toggleSave(modelData)}}
        }
    }}
    Component {id:skills;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:18)*root.scaleUnit
        Hint {text:root.guide.skills+" Add background/species choices too. Tap a skill to cycle: untrained → proficient → expertise. Expertise adds twice your proficiency bonus; choose it only when granted."}
        Grid {width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
            Repeater {model:root.skillNames;UiButton {property int rank:Number((root.draft.skillRanks||{})[modelData]||0);label:modelData+" · "+["—","PROF","EXPERT"][rank];selected:rank>0;width:(parent.width-12*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.nested("skillRanks",modelData,(rank+1)%3)}}
        }
    }}
    Component {id:training;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:"Class armor and weapon training is suggested below. Add any training granted by your origin, feats or class choices. "+(root.guide.tools?"Tools: "+root.guide.tools+".":"")}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"ARMOR TRAINING";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Grid {width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
            Repeater {model:[{key:"light",label:"LIGHT ARMOR"},{key:"medium",label:"MEDIUM ARMOR"},{key:"heavy",label:"HEAVY ARMOR"},{key:"shield",label:"SHIELDS"}];UiButton {label:modelData.label;selected:!!(root.draft.armorTraining||{})[modelData.key];width:(parent.width-12*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;onActivated:root.nested("armorTraining",modelData.key,!(root.draft.armorTraining||{})[modelData.key])}}
        }
        DraftField {draftKey:"weapons";caption:"Weapon proficiencies";multiline:true}
        DraftField {draftKey:"tools";caption:"Tool proficiencies (enter your chosen tools)";multiline:true}
    }}
    Component {id:stats;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:"Enter your starting totals. At level 1, HP is your class hit die maximum + CON modifier. Initiative is usually DEX. Proficiency is +2 at levels 1–4, then increases every 4 levels. Spell attack is casting modifier + proficiency; save DC is 8 + that total."}
        UiButton {objectName:"creationSuggestStats";label:"FILL SUGGESTED STATS";width:500*root.scaleUnit;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;onActivated:root.suggestStats()}
        Hint {text:"Suggested HP uses average gains after level 1. Suggested AC uses your unarmored formula; adjust for other features. Choose NONE for spellcasting if unused. Spell attack and DC follow your casting ability and proficiency. Equipment can change AC after creation."}
        Hint {text:"Proficiency +"+(root.draft.proficiencyOverride?Number(root.draft.bonus):2+Math.floor((Number(root.draft.level||1)-1)/4))+(root.draft.proficiencyOverride?" · OVERRIDE":" · automatic from total level")}
        UiButton {label:(root.draft.proficiencyOverride?"✓ ":"□ ")+"Override proficiency for special rules";selected:root.draft.proficiencyOverride===true;width:parent.width;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.put("proficiencyOverride",!root.draft.proficiencyOverride)}
        DraftField {visible:root.draft.proficiencyOverride===true;draftKey:"bonus";caption:"Proficiency override (0–20)";width:parent.width}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:18*root.scaleUnit
            Repeater {model:[{key:"maxHP",label:"Maximum HP"},{key:"armorClass",label:"Starting AC"},{key:"initiative",label:"Initiative"},{key:"speed",label:"Speed (ft)"}];DraftField {draftKey:modelData.key;caption:modelData.label;width:(parent.width-28*root.scaleUnit)/3}}
        }
        Style.RuledText {font.family:Style.Theme.headingFont;text:"SPELLCASTING ABILITY";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Grid {width:parent.width;columns:4;spacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
            Repeater {model:["AUTO","NONE","STR","DEX","CON","INT","WIS","CHA"];UiButton {label:modelData;selected:root.draft.spellcastingAbility===modelData;width:(parent.width-36*root.scaleUnit)/4;height:(Style.Theme.name==="journal"?48:68)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.put("spellcastingAbility",modelData)}}
        }
        Hint {text:"AUTO uses the class's casting ability. Choose an ability for a subclass, feat or custom class. You can change this later in Spells → Edit."}
        UiButton {label:(root.draft.spellAttackOverride?"✓ ":"□ ")+"Override final spell attack bonus";selected:root.draft.spellAttackOverride===true;width:parent.width;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.put("spellAttackOverride",!root.draft.spellAttackOverride)}
        DraftField {visible:root.draft.spellAttackOverride===true;draftKey:"spellAttackBonus";caption:"Final spell attack bonus";width:parent.width}
        UiButton {label:(root.draft.spellDCOverride?"✓ ":"□ ")+"Override final spell save DC";selected:root.draft.spellDCOverride===true;width:parent.width;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.put("spellDCOverride",!root.draft.spellDCOverride)}
        DraftField {visible:root.draft.spellDCOverride===true;draftKey:"spellSaveDC";caption:"Final spell save DC";width:parent.width}
    }}
    Component {id:features;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:root.guide.choices}
        Hint {text:"The basic level-1 feature names are entered below. Add your selected options, subclass features (if your level grants one), feats and species traits, one per line. Use CLASS RULES to review exact effects and requirements."}
        DraftField {draftKey:"features";caption:"Features, traits & selected choices (one per line)";multiline:true}
        DraftField {draftKey:"creationNotes";caption:"Other choices / reminders";multiline:true}
        Hint {text:"These feature entries are editable in Features & Traits after creation. Feature effects are tracked manually unless reDiceable already supports them."}
    }}
    Component {id:equipment;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Hint {text:"Choose class and background equipment separately. Each selection includes its listed gold. Switching packages replaces that choice. Added library items and manual gear are extra; gold-only choices do not buy equipment automatically."}
        PackageOptions {packageKind:"class"}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"BACKGROUND EQUIPMENT";font.pixelSize:30*root.scaleUnit;font.bold:true}
        Hint {text:"SRD backgrounds below have equipment choices. Other backgrounds can use manual gear and money."}
        Flow {width:parent.width;spacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit;Repeater {model:["Acolyte","Criminal","Sage","Soldier"];UiButton {label:modelData;selected:root.draft.background===modelData;width:270*root.scaleUnit;height:(Style.Theme.name==="journal"?48:70)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.put("background",modelData);root.put("backgroundPackage","");root.put("backgroundPackageChoice","")}}}}
        PackageOptions {packageKind:"background"}
        UiButton {objectName:"creationEquipmentLibrary";label:"ADD EQUIPMENT FROM LIBRARY";width:parent.width;height:(Style.Theme.name==="journal"?48:80)*root.scaleUnit;onActivated:root.catalogRequested("item",false)}
        CatalogSelections {selectionKey:"catalogItems"}
        Hint {text:"Enter one item per line: Name | quantity | weight in lb each. Example: Dagger | 2 | 1. Quantity defaults to 1 and weight to 0 when omitted. Items start unequipped; use Inventory → Edit to load standard rules, set costs and equip them."}
        DraftField {draftKey:"gear";caption:"Extra manual gear (in addition to packages / library items)";multiline:true}
        DraftField {draftKey:"gold";caption:"Extra GP (not package gold; whole number)"}
        UiButton {label:"EQUIPMENT RULES";width:440*root.scaleUnit;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;onActivated:root.ruleRequested(88,"Equipment")}
    }}
    Component {id:magic;Column {width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        readonly property bool magicLast:spellWizard.atEnd
        function advanceMagic(){if(spellWizard.atEnd){spellWizard.markReviewed();return false}spellWizard.nextStep();return true}
        function backMagic(){if(spellWizard.stepIndex<=0)return false;spellWizard.previousStep();return true}
        SpellSetupWizard {id:spellWizard;creator:root;game:root.game;scaleUnit:root.scaleUnit;width:parent.width;onRefreshRequested:{pages.contentY=0;root.refreshRequested()} onPickRequested:function(bucket,cls,minLevel,maxLevel,prompt){root.guidedSpellsRequested(bucket,cls,minLevel,maxLevel,prompt)};onRuleRequested:function(page,heading){root.ruleRequested(page,heading)}}
        UiButton {objectName:"advancedSpellSetupToggle";label:root.draft.showAdvancedMagic?"HIDE MANUAL SPELLS & COUNTERS":"MANUAL SPELLS & COUNTERS";width:parent.width;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.put("showAdvancedMagic",!root.draft.showAdvancedMagic)}
        Column {visible:!!root.draft.showAdvancedMagic;width:parent.width;spacing:(Style.Theme.name==="journal"?0:20)*root.scaleUnit
        Row {spacing:16*root.scaleUnit
            UiButton {objectName:"creationSpellGuide";label:"FULL CLASS GUIDE";width:350*root.scaleUnit;height:(Style.Theme.name==="journal"?48:80)*root.scaleUnit;onActivated:root.catalogRequested("spell",true)}
            UiButton {objectName:"creationSpellLibrary";label:"OPEN SPELL LIBRARY";width:720*root.scaleUnit;height:(Style.Theme.name==="journal"?48:80)*root.scaleUnit;onActivated:root.catalogRequested("spell",false)}
        }
        CatalogSelections {selectionKey:"catalogSpells"}
        DraftField {draftKey:"spells";caption:"Spells — one per line: Name | level (0 = cantrip)";multiline:true}
        Hint {text:"Add slot pools and limited features below: Name | maximum | short or long. Example: Level 1 slots | 2 | long. Enter each spell level separately. Warlock Pact slots use short. Other recovery rules can be adjusted manually."}
        DraftField {draftKey:"resources";caption:"Slot / feature counters (one per line)";multiline:true}
        Hint {text:"New characters use manual slot tracking: casting a leveled spell logs it; tap USE on its slot counter separately. Cantrips are at will. After creation, edit spells to set timing, range, duration and concentration. Leave both fields blank if unused."}
            }
    }}
    Component {id:review;Column {width:parent.width;spacing:24*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.headingFont;text:root.draft.name||"Unnamed character";font.pixelSize:42*root.scaleUnit;font.bold:true}
        Hint {text:root.draft.className+" "+root.draft.level+" · "+(root.draft.species||"Species not specified")+" · "+(root.draft.background||"Background not specified")}
        Hint {text:"HP "+root.draft.maxHP+"   ·   AC "+root.draft.armorClass+"   ·   Initiative "+root.draft.initiative+"   ·   Speed "+root.draft.speed+" ft\nProficiency +"+(root.draft.proficiencyOverride?Number(root.draft.bonus):2+Math.floor((Number(root.draft.level||1)-1)/4))+"   ·   Starting gold "+root.packageTotal()+" GP"}
        Hint {text:"Scores: "+root.abilityNames.map(function(n){return n+" "+(root.draft.scores||{})[n]}).join("   ")}
        Hint {text:"Selected class package: "+(root.draft.classPackage||"Manual")+" · Background package: "+(root.draft.backgroundPackage||"Manual")+" · Extra library equipment: "+(root.draft.catalogItems||[]).length+" · Library spells: "+(root.draft.catalogSpells||[]).length}
        Hint {text:"Check your class and origin choices, final ability increases, trained skills and saves, starting equipment, spells and counters. Use BACK to change anything. CREATE & OPEN saves this as a separate character and opens its Sheet."}
        Hint {text:"Your existing characters stay in Characters. Native Notes uses a separate notebook named for this character. Manual class features and spell-slot counters do not apply their effects automatically."}
    }}
}
