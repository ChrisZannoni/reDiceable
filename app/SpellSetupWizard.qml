import QtQuick
import "style" as Style
Column {
 id:root;objectName:"spellSetupWizard"
 property var creator
 property var game
 property real scaleUnit:1
 readonly property var draft:creator.draft
 readonly property string className:draft.classChoice||"Custom"
 readonly property int level:Math.max(1,Math.min(20,Number(draft.level)||1))
 readonly property var guide:game.spellCreationGuide(className,level)
 readonly property string featClass:String(draft.background||"").trim().toLowerCase()==="sage"?"Wizard":String(draft.background||"").trim().toLowerCase()==="acolyte"?"Cleric":""
 readonly property var steps:buildSteps()
 readonly property int stepIndex:Math.max(0,Math.min(steps.length-1,Number(draft.spellGuideStep)||0))
 readonly property var current:steps[stepIndex]||steps[0]||({key:"overview",kind:"overview",title:"Spell setup",body:""})
 readonly property bool atEnd:stepIndex===steps.length-1
 readonly property var selected:current.kind==="prepare"?creator.groupIds("class"):current.bucket?creator.groupIds(current.bucket):[]
 readonly property int chosenCount:current.kind==="prepare"?(draft.wizardPrepared||[]).filter(function(id){return root.creator.groupIds("class").indexOf(id)>=0}).length:eligibleIds(current).length
 signal pickRequested(string bucket,string className,int minLevel,int maxLevel,string prompt)
 signal ruleRequested(int page,string heading)
 signal refreshRequested()
 width:parent.width;spacing:18*scaleUnit
 function buildSteps(){
  var out=[{key:"overview",title:"Start with your spellcasting rules",kind:"overview",body:guide.hasClassMagic?className+" level "+level+": "+guide.cantrips+" class cantrips and "+guide.preparedSpells+" prepared leveled spells. We will choose spells first, then set up their uses. Extra grants are counted separately.":"This class has no base-class Spellcasting at this level. Continue to background, feat, species or subclass grants if you have any. Custom and multiclass spell totals must be entered manually."}]
  if(Number(guide.cantrips)>0)out.push({key:"cantrips",title:"Choose your class cantrips",kind:"pick",bucket:"cantrips",list:className,min:0,max:0,target:Number(guide.cantrips),body:"Choose "+guide.cantrips+" "+className+" cantrips. Cantrips are level 0 and do not spend spell slots. The picker shows only this class's cantrips. Background and feat cantrips come later."})
  if(Number(guide.preparedSpells)>0)out.push({key:"class",title:className==="Warlock"?"Choose your Pact Magic spells":className==="Wizard"?"Build your spellbook":"Choose your class spells",kind:"pick",bucket:"class",list:className==="Bard"&&level>=10?"":className,allowed:className==="Bard"&&level>=10?["Bard","Cleric","Druid","Wizard"]:[],min:1,max:Number(guide.maxSpellLevel),target:className==="Wizard"?6+2*(level-1):Number(guide.preparedSpells),minimum:className==="Wizard",body:className==="Wizard"?"Start with six level-1 Wizard spells in your book. Add at least two Wizard spells for every Wizard level after 1 ("+(6+2*(level-1))+" minimum total). At higher starting levels, make sure additions were available at the levels you gained them. A spell in your book is not automatically prepared.":"Choose "+guide.preparedSpells+" leveled "+className+" spells, no higher than spell level "+guide.maxSpellLevel+". This number is spells prepared, not slot uses. Always-prepared grants come later and do not count against this base total."+(className==="Bard"&&level>=10?" Magical Secrets expands your choices at Bard 10+: this picker includes Bard, Cleric, Druid and Wizard spells. Follow the feature's learning/replacement rules for your level.":"")})
  if(className==="Wizard"&&guide.hasClassMagic)out.push({key:"prepare",title:"Choose your initial prepared spells",kind:"prepare",target:Number(guide.preparedSpells),body:"Choose "+guide.preparedSpells+" leveled spells from your book as your initial prepared set. Cantrips are separate. This checklist is saved as a preparation reminder; the app keeps casting and ongoing preparation manual. Wizard rituals from the book do not need to be prepared when your Ritual Adept rules allow it."})
  if(guide.hasClassMagic)out.push({key:"slots",title:className==="Warlock"?"Set up Pact Magic uses":"Set up your spell-slot uses",kind:"counter",body:className==="Warlock"?"You have "+guide.pactSlots+" Pact Magic slot(s), all at spell level "+guide.pactLevel+". They recover on a Short or Long Rest. These are a shared pool for your Pact spells, not uses per spell. Mystic Arcanum is separate. Add the pool below.":"Add a separate slot pool for each spell level listed below. Spell slots are uses, not additional spell choices. These base-class pools recover on a Long Rest. Special recovery features and multiclass totals need separate review."})
  if(className==="Warlock")for(var i=0;i<4;i++){var unlock=[11,13,15,17][i],spellLevel=6+i;if(level>=unlock)out.push({key:"arcanum"+spellLevel,title:"Choose Mystic Arcanum · level "+spellLevel,kind:"pick",bucket:"arcanum"+spellLevel,list:"Warlock",min:spellLevel,max:spellLevel,target:1,arcanum:true,body:"Choose one level-"+spellLevel+" Warlock spell for this arcanum. It has one separate free cast per Long Rest and does not use Pact slots. After choosing it, add its named free-cast counter. Arcanum casts use that counter automatically."})}
  if(featClass.length){
   out.push({key:"featCantrips",title:"Magic Initiate · choose two cantrips",kind:"pick",bucket:"featCantrips",list:featClass,min:0,max:0,target:2,body:draft.background+" grants Magic Initiate ("+featClass+"). Choose two cantrips from the "+featClass+" list. These are extra grants, separate from your class total. A spell already listed can be linked here without creating a duplicate entry."})
   out.push({key:"featSpell",title:"Magic Initiate · choose a level-1 spell",kind:"pick",bucket:"featSpell",list:featClass,min:1,max:1,target:1,body:"Choose one level-1 spell from the same "+featClass+" list. It is always prepared. You gain one free cast per Long Rest, and may also cast it using spell slots. This is a separate grant, not another class-prepared choice."})
   out.push({key:"featAbility",title:"Magic Initiate · ability and free use",kind:"feat",body:"Choose Intelligence, Wisdom or Charisma for this feat's spells. The choice is saved as a reminder; check attack/save numbers using that ability. Add one free-use counter. Casting the spell stays manual: spend either this free-use counter or an appropriate spell slot, according to how you cast it."})
  }
  if(className==="Warlock"&&draft.guidePactTome){
   out.push({key:"tomeCantrips",title:"Pact of the Tome · three cantrips",kind:"pick",bucket:"tomeCantrips",list:"",min:0,max:0,target:3,body:"Only use this step if you selected the Pact of the Tome invocation. Choose three cantrips from any class list that you do not already have prepared. They are extra Warlock spells while your Book of Shadows is on your person; keep the book and feature restrictions in mind."})
   out.push({key:"tomeRitual",title:"Pact of the Tome · two rituals",kind:"pick",bucket:"tomeRitual",list:"",min:1,max:1,target:2,body:"Choose two level-1 spells with the Ritual tag, from any class list, that you do not already have prepared. The picker filters for rituals and excludes other selected spells. Ritual casting does not spend a slot; follow the spell's ritual casting time and Tome's book requirements. Normal casts use the usual slot rules."})
  }
  out.push({key:"extra",title:"Add other spell grants",kind:"extra",bucket:"extra",body:"Review subclass spells, species traits, feats and invocations. Add only spells your choices actually grant. Use CLASS RULES and the spell's ? button to check level, preparation, components and special uses. These extras stay separate from base-class totals. Add any additional limited-use counters in Manual Spells & Counters below."})
  out.push({key:"review",title:"Review your spell setup",kind:"review",body:"Review each count below before moving on. Missing choices can be finished later with manual entries. Class pools stay manually tracked: CAST logs a leveled spell, then spend its appropriate slot counter. Arcanum free-cast counters are spent automatically. Prepared selections are reminders; effects and eligibility are not automated."})
  return out
 }
 function eligibleIds(step){var ids=step.bucket?creator.groupIds(step.bucket):[],result=[];for(var i=0;i<ids.length;i++){var e=game.catalogEntry(ids[i]);if((!step.list||(e.classes||[]).indexOf(step.list)>=0)&&(step.min===undefined||Number(e.level)>=step.min)&&(step.max===undefined||Number(e.level)<=step.max)&&(!step.allowed||!step.allowed.length||(e.classes||[]).some(function(c){return step.allowed.indexOf(c)>=0}))&&(step.key!=="tomeRitual"||String(e.time).toLowerCase().indexOf("ritual")>=0))result.push(ids[i])}return result}
 function countersFor(step){if(step.kind==="counter")return guide.counters||"";if(step.kind==="feat")return "Magic Initiate ("+featClass+") | 1 | long";if(step.arcanum)return eligibleIds(step).map(function(id){return root.game.catalogEntry(id).name+" (free cast) | 1 | long"}).join("\n");return ""}
 function hasCounters(text){if(!text.length)return false;var existing=String(draft.resources||"").toLowerCase().split("\n").map(function(s){return s.replace(/\s/g,"")});return text.toLowerCase().split("\n").every(function(s){return existing.indexOf(s.replace(/\s/g,""))>=0})}
 function status(step){if(step.target!==undefined){var n=step.kind==="prepare"?(draft.wizardPrepared||[]).filter(function(id){return root.creator.groupIds("class").indexOf(id)>=0}).length:eligibleIds(step).length;return n+" / "+step.target+(step.minimum?" minimum":"")+" selected"+(step.arcanum?(hasCounters(countersFor(step))?" · free-cast counter recorded":" · add a free-cast counter"):"")}if(step.kind==="counter"||step.kind==="feat")return (step.kind==="feat"?(draft.magicInitiateAbility||"Choose ability")+" · ":"")+(hasCounters(countersFor(step))?"Suggested counter(s) recorded":"Counter setup needs review");return ""}
 function needsReview(step){if(step.target!==undefined){var n=step.kind==="prepare"?(draft.wizardPrepared||[]).filter(function(id){return root.creator.groupIds("class").indexOf(id)>=0}).length:eligibleIds(step).length;return (step.minimum?n<step.target:n!==step.target)||(!!step.arcanum&&!hasCounters(countersFor(step)))}if(step.kind==="feat")return !String(draft.magicInitiateAbility||"").length||!hasCounters(countersFor(step));if(step.kind==="counter"||step.arcanum)return !hasCounters(countersFor(step));return false}
 function stepKey(){return className+"|"+level+"|"+String(draft.background||"")+"|"+current.key}
 function markReviewed(){var done=Object.assign({},draft.spellGuideDone||{});done[stepKey()]=true;creator.put("spellGuideDone",done)}
 function nextStep(){markReviewed();if(!atEnd)creator.put("spellGuideStep",stepIndex+1);refreshRequested()}
 function previousStep(){if(stepIndex>0)creator.put("spellGuideStep",stepIndex-1);refreshRequested()}
 function choose(){pickRequested(current.bucket,current.list||"",Number(current.min)||0,current.max===undefined?9:Number(current.max),current.title+" · Target "+current.target+(current.minimum?" minimum":""))}
 function remove(id){creator.removeSpellGroup(id,current.bucket);refreshRequested()}
 Style.RuledText {font.family:Style.Theme.headingFont;text:"SPELL SETUP · "+(root.stepIndex+1)+" / "+root.steps.length+" · "+root.className+" "+root.level;font.pixelSize:28*root.scaleUnit;font.bold:true}
 Flow {width:parent.width;spacing:10*root.scaleUnit
  Repeater {model:root.steps;UiButton {property int guideIndex:index;label:String(index+1);selected:index===root.stepIndex;width:66*root.scaleUnit;height:58*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.creator.put("spellGuideStep",index);root.refreshRequested()}}}
 }
 Style.RuledText {font.family:Style.Theme.headingFont;objectName:"spellSetupTitle";text:root.current.title;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:34*root.scaleUnit;font.bold:true}
 Style.RuledText {font.family:Style.Theme.bodyFont;text:root.current.body;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit}
 Style.RuledText {font.family:Style.Theme.headingFont;objectName:"spellSetupProgress";visible:root.current.target!==undefined;text:root.status(root.current)+(root.needsReview(root.current)?" · choices still need review":" · complete");font.pixelSize:30*root.scaleUnit;font.bold:true;width:parent.width;wrapMode:Text.WordWrap}
 UiButton {objectName:"guidedChooseSpells";visible:root.current.kind==="pick";label:root.current.min===0?"CHOOSE CANTRIPS":root.current.arcanum?"CHOOSE ARCANUM":"CHOOSE SPELLS";width:parent.width;height:82*root.scaleUnit;onActivated:root.choose()}
 Column {width:parent.width;spacing:12*root.scaleUnit;visible:root.current.kind==="pick"||root.current.kind==="prepare"||root.current.kind==="extra"
  Repeater {model:root.selected
   Row {property string spellId:modelData;width:parent.width;spacing:14*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.bodyFont;text:root.game.catalogEntry(modelData).name;width:parent.width-450*root.scaleUnit;height:68*root.scaleUnit;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight;font.pixelSize:29*root.scaleUnit}
    UiButton {label:"?";width:70*root.scaleUnit;height:68*root.scaleUnit;onActivated:{var e=root.game.catalogEntry(parent.spellId);root.ruleRequested(Number(e.page),e.name)}}
    UiButton {objectName:"guidedSpellChoice";property string spellId:parent.spellId;label:root.current.kind==="prepare"?((root.draft.wizardPrepared||[]).indexOf(parent.spellId)>=0?"PREPARED":"PREPARE"):"REMOVE";selected:root.current.kind==="prepare"&&(root.draft.wizardPrepared||[]).indexOf(parent.spellId)>=0;width:340*root.scaleUnit;height:68*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{if(root.current.kind==="prepare")root.creator.togglePrepared(spellId);else root.remove(spellId)}}
   }
  }
 }
 Column {visible:root.current.kind==="counter"||root.current.kind==="feat"||!!root.current.arcanum;width:parent.width;spacing:16*root.scaleUnit
  Style.RuledText {font.family:Style.Theme.headingFont;text:root.countersFor(root.current)||"Choose the arcanum spell first.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;font.bold:true}
  UiButton {objectName:"guidedAddCounters";label:"ADD THESE COUNTERS";enabled:root.countersFor(root.current).length>0;width:parent.width;height:78*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:{root.creator.addCounters(root.countersFor(root.current));root.refreshRequested()}}
  Style.RuledText {font.family:Style.Theme.bodyFont;text:root.status(root.current)+". Existing counter names are preserved; review their values below.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
  ProfileField {objectName:"guidedCounterField";caption:"Slot / feature counters · Name | maximum | short or long";value:String(root.draft.resources||"");multiline:true;width:parent.width;scaleUnit:root.scaleUnit;onValueChanged:root.creator.put("resources",value)}
 }
 Flow {visible:root.current.kind==="feat";width:parent.width;spacing:14*root.scaleUnit
  Repeater {model:["INT","WIS","CHA"];UiButton {objectName:"magicInitiateAbilityButton";property string abilityKey:modelData;label:modelData;selected:root.draft.magicInitiateAbility===modelData;width:260*root.scaleUnit;height:74*root.scaleUnit;onActivated:root.creator.put("magicInitiateAbility",modelData)}}
 }
 Row {visible:root.current.kind==="extra";spacing:16*root.scaleUnit
  UiButton {objectName:"guidedExtraCantrips";label:"ADD EXTRA CANTRIPS";width:540*root.scaleUnit;height:78*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.pickRequested("extra","",0,0,"Choose cantrips granted by your feat, species, invocation or subclass.")}
  UiButton {objectName:"guidedExtraSpells";label:"ADD EXTRA SPELLS";width:540*root.scaleUnit;height:78*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.pickRequested("extra","",1,9,"Choose only leveled spells your extra feature actually grants.")}
 }
 Column {visible:root.current.kind==="review";width:parent.width;spacing:14*root.scaleUnit
  Repeater {model:root.steps.filter(function(s){return s.target!==undefined||s.kind==="counter"||s.kind==="feat"})
   Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.title+": "+root.status(modelData)+(root.needsReview(modelData)?" · REVIEW":" · OK");width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:root.needsReview(modelData)}
  }
  Style.RuledText {font.family:Style.Theme.bodyFont;text:"Extra granted spells: "+root.creator.groupIds("extra").length+". Manual entries can be added below. Prepared selections and Magic Initiate ability are saved as reminders in Spell Guide.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit}
 }
 UiButton {objectName:"guidePactTomeToggle";visible:root.className==="Warlock"&&root.current.kind==="extra";label:root.draft.guidePactTome?"REMOVE PACT OF THE TOME GUIDE":"GUIDE PACT OF THE TOME (IF CHOSEN)";selected:!!root.draft.guidePactTome;width:parent.width;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{var keys=root.steps.map(function(s){return s.key});if(root.draft.guidePactTome){root.creator.put("guidePactTome",false);var index=root.steps.map(function(s){return s.key}).indexOf("extra");root.creator.put("spellGuideStep",index)}else root.creator.put("guidePactTome",true);root.refreshRequested()}}
 UiButton {label:"CLASS / FEATURE RULES ?";width:540*root.scaleUnit;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.ruleRequested(root.current.key.indexOf("tome")===0?74:root.current.key.indexOf("feat")===0?87:Number(root.guide.page)||104,root.current.key.indexOf("feat")===0?"Magic Initiate":root.className+" spellcasting")}
 Style.RuledText {font.family:Style.Theme.bodyFont;text:root.atEnd?"Use REVIEW CHARACTER below to continue. You can return to any numbered step to finish your choices.":"Use NEXT SPELL STEP below to continue. You can return to any numbered step; unfinished choices remain visible in Review.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*root.scaleUnit;color:"#444"}
}
