import QtQuick
Rectangle {
 id:root;objectName:"catalogPicker";visible:false;color:"#F7F7F2"
 property var game
 property real scaleUnit:1
 property string kind:"item"
 property string className:""
 property int characterLevel:1
 property bool forCreation:false
 property var selectedIds:[]
 property bool onlyClass:true
 property int maxLevel:9
 property int minLevel:0
 property bool lockFilters:false
 property bool ritualOnly:false
 property var allowedClasses:[]
 property bool excludeOtherSelections:false
 property var selectionIds:null
 property string selectionPrompt:""
 property int resultPage:0
 property int quantity:1
 property string message:""
 property bool showGuide:false
 readonly property var guide:game.spellCreationGuide(className,characterLevel)
 readonly property var results:game.catalogEntries(kind,query.value,onlyClass?className:"",maxLevel).filter(function(e){return root.kind!=="spell"||(Number(e.level)>=root.minLevel&&(!root.allowedClasses.length||(e.classes||[]).some(function(c){return root.allowedClasses.indexOf(c)>=0}))&&(!root.ritualOnly||String(e.time).toLowerCase().indexOf("ritual")>=0)&&(!root.excludeOtherSelections||root.selectedIds.indexOf(e.id)<0||(root.selectionIds!==null&&root.selectionIds.indexOf(e.id)>=0)))})
 readonly property var shown:results.slice(resultPage*7,resultPage*7+7)
 readonly property string selectionSummary:{if(forCreation&&selectionIds!==null)return selectionPrompt+" · "+selectionIds.length+" selected";var list=forCreation?selectedIds:(game.character.spells||[]),cantrips=0,leveled=0;for(var i=0;i<list.length;i++){var spell=forCreation?game.catalogEntry(list[i]):list[i];if(Number(spell.level)===0)cantrips++;else leveled++}return (forCreation?"In this draft: ":"On this character: ")+cantrips+" cantrips · "+leveled+" leveled spells (including book / extra grants)."}
 signal picked(string id,int quantity)
 signal countersRequested(string text)
 signal ruleRequested(int page,string heading)
 signal refreshRequested()
 function open(type,cls,level,creation,initialQuery){minLevel=0;lockFilters=false;ritualOnly=false;allowedClasses=[];excludeOtherSelections=false;selectionIds=null;selectionPrompt="";kind=type;className=cls;characterLevel=level;forCreation=creation;onlyClass=cls.length>0&&cls!=="Custom";maxLevel=kind==="spell"?Number(guide.maxSpellLevel):9;query.value=initialQuery||"";resultPage=0;quantity=1;message="";showGuide=false;visible=true;Qt.inputMethod.hide();root.forceActiveFocus();refreshRequested()}
 function close(){Qt.inputMethod.hide();root.forceActiveFocus();visible=false;refreshRequested()}
 function already(entry){if(forCreation)return kind==="spell"&&(selectionIds===null?selectedIds:selectionIds).indexOf(entry.id)>=0;if(kind!=="spell")return false;var spells=game.character.spells||[];for(var i=0;i<spells.length;i++)if(spells[i].name.toLowerCase()===entry.name.toLowerCase())return true;return false}
 function add(entry){if(forCreation){picked(entry.id,quantity);message="Selected "+entry.name}else{message=game.addCatalogEntry(entry.id,quantity)?"Added "+entry.name:game.characterError}Qt.inputMethod.hide();root.forceActiveFocus();refreshRequested()}
 onResultsChanged:resultPage=0
 Row {id:header;x:24*root.scaleUnit;y:16*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:78*root.scaleUnit;spacing:18*root.scaleUnit
  UiButton {objectName:"catalogBack";label:"BACK";width:200*root.scaleUnit;height:parent.height;onActivated:root.close()}
  Text {text:(root.showGuide?"SPELL GUIDE":root.kind==="spell"?"ADD SPELLS FROM LIBRARY":"ADD EQUIPMENT FROM LIBRARY");width:parent.width-218*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:32*root.scaleUnit;font.bold:true}
 }
 Column {id:controls;x:24*root.scaleUnit;anchors.top:header.bottom;anchors.topMargin:20*root.scaleUnit;width:parent.width-48*root.scaleUnit;spacing:16*root.scaleUnit
  EditLine {id:query;objectName:"catalogQuery";visible:!root.showGuide;caption:root.kind==="spell"?"Search spells by name":"Search equipment by name";width:parent.width;textScale:root.scaleUnit}
  Row {visible:root.kind==="spell";spacing:12*root.scaleUnit
   UiButton {objectName:"catalogClassFilter";enabled:!root.lockFilters;label:root.allowedClasses.length?"EXPANDED BARD LIST":root.onlyClass?root.className.toUpperCase():"ALL CLASSES";selected:root.onlyClass;width:360*root.scaleUnit;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.onlyClass=!root.onlyClass;root.refreshRequested()}}
   UiButton {objectName:"catalogSpellGuide";label:root.showGuide?"SPELL LIST":"SPELL GUIDE";selected:root.showGuide;width:300*root.scaleUnit;height:72*root.scaleUnit;onActivated:{root.showGuide=!root.showGuide;root.refreshRequested()}}
   UiButton {label:"CLASS RULES ?";width:300*root.scaleUnit;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.ruleRequested(Number(root.guide.page)||104,root.className+" spellcasting")}
  }
  Row {visible:!root.showGuide;spacing:14*root.scaleUnit
   UiButton {label:"−";width:100*root.scaleUnit;height:70*root.scaleUnit;enabled:root.kind==="spell"?!root.lockFilters&&root.maxLevel>root.minLevel:root.quantity>1;onActivated:{if(root.kind==="spell")root.maxLevel--;else root.quantity--;root.refreshRequested()}}
   Text {text:root.kind==="spell"?(root.minLevel>0?(root.minLevel===root.maxLevel?"Level "+root.minLevel+" spells only":"Spell levels "+root.minLevel+"–"+root.maxLevel):root.maxLevel===9?"All spell levels":root.maxLevel===0?"Cantrips only":"Cantrips through level "+root.maxLevel):"Quantity to add: "+root.quantity;width:460*root.scaleUnit;height:70*root.scaleUnit;verticalAlignment:Text.AlignVCenter;font.pixelSize:27*root.scaleUnit}
   UiButton {label:"+";width:100*root.scaleUnit;height:70*root.scaleUnit;enabled:root.kind==="spell"?!root.lockFilters&&root.maxLevel<9:root.quantity<999;onActivated:{if(root.kind==="spell")root.maxLevel++;else root.quantity++;root.refreshRequested()}}
   UiButton {visible:root.kind==="spell";label:"ALL LEVELS";enabled:!root.lockFilters;width:250*root.scaleUnit;height:70*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:{root.maxLevel=9;root.refreshRequested()}}
  }
  Text {visible:root.kind==="spell";text:root.selectionSummary;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
  Text {objectName:"catalogMessage";text:root.message.length?root.message:root.selectionPrompt.length?root.selectionPrompt:root.kind==="spell"?"Choose class spells, then use All Classes for feats, species or subclass grants. ? opens the original rules.":"Items add unequipped. Adding equipment does not spend coins. Pack weights include contents.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;font.bold:root.message.length>0}
 }
 PagedView {id:body;objectName:"catalogViewport";anchors{top:controls.bottom;bottom:footer.top;left:parent.left;right:parent.right;margins:24*root.scaleUnit}contentWidth:width;contentHeight:bodyColumn.implicitHeight+12*root.scaleUnit;showControls:contentHeight>height;onPageTurned:root.refreshRequested()
  Column {id:bodyColumn;width:body.width;spacing:14*root.scaleUnit
   Text {visible:root.showGuide&&!root.forCreation&&!!root.game.character.spellSetup;text:{var setup=root.game.character.spellSetup||{},ids=setup.prepared||[];return "CREATION REMINDERS\nInitial prepared spells: "+(ids.length?ids.map(function(id){return root.game.catalogEntry(id).name}).join(", "):"Not recorded")+"\nMagic Initiate ability: "+(setup.featAbility||"Not recorded")+"\nThese are setup reminders; current preparation and feat attack/save numbers remain manual."}
    width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit}
   Text {visible:root.showGuide;text:root.guide.text||"";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit}
   UiButton {objectName:"creationSlotCounters";visible:root.showGuide&&root.forCreation&&!!root.guide.counters;label:"ADD SUGGESTED SLOT COUNTERS";width:parent.width;height:80*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.countersRequested(root.guide.counters);root.message="Suggested counters added; existing counters kept.";root.refreshRequested()}}
   Text {visible:!root.showGuide&&!root.results.length;text:"No matches. Change the name, class or level filter.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:30*root.scaleUnit}
   Repeater {model:root.showGuide?[]:root.shown
    Rectangle {width:bodyColumn.width;height:132*root.scaleUnit;border.width:1;color:index%2?"#eee":"white"
     Column {x:14*root.scaleUnit;y:12*root.scaleUnit;width:parent.width-330*root.scaleUnit;spacing:7*root.scaleUnit
      Text {text:modelData.name;width:parent.width;elide:Text.ElideRight;font.pixelSize:31*root.scaleUnit;font.bold:true}
      Text {text:root.kind==="spell"?(modelData.level===0?"Cantrip":"Level "+modelData.level)+" · "+modelData.time+" · "+modelData.range:modelData.category+" · "+(modelData.weightUnknown?"weight/effects: edit after adding":modelData.weight+" lb each · "+modelData.cost);width:parent.width;elide:Text.ElideRight;font.pixelSize:25*root.scaleUnit}
     }
     Row {anchors.right:parent.right;anchors.rightMargin:14*root.scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:12*root.scaleUnit
      UiButton {objectName:"catalogRuleButton";label:"?";width:80*root.scaleUnit;height:78*root.scaleUnit;onActivated:root.ruleRequested(Number(modelData.page),modelData.name)}
      UiButton {objectName:"catalogAddButton";property string entryId:modelData.id;label:root.already(modelData)?"ADDED":"+ ADD";enabled:!root.already(modelData);width:200*root.scaleUnit;height:78*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.add(modelData)}
     }
    }
   }
  }
 }
 Row {id:footer;x:24*root.scaleUnit;y:parent.height-height-18*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:78*root.scaleUnit;spacing:18*root.scaleUnit;visible:!root.showGuide
  UiButton {objectName:"catalogPrevious";label:"PREVIOUS";enabled:root.resultPage>0;width:300*root.scaleUnit;height:parent.height;onActivated:{root.resultPage--;body.contentY=0;root.refreshRequested()}}
  Text {text:root.results.length+" matches · "+(root.resultPage+1)+" / "+Math.max(1,Math.ceil(root.results.length/7));width:parent.width-636*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;horizontalAlignment:Text.AlignHCenter;font.pixelSize:26*root.scaleUnit}
  UiButton {objectName:"catalogNext";label:"NEXT";enabled:(root.resultPage+1)*7<root.results.length;width:300*root.scaleUnit;height:parent.height;onActivated:{root.resultPage++;body.contentY=0;root.refreshRequested()}}
 }
}
