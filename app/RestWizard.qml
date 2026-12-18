import QtQuick
import "style" as Style
Rectangle {
 id:root;objectName:"restWizard";visible:false;color:Style.Theme.paperFor("#F7F7F2")
 property var game
 property real scaleUnit:1
 property int step:0
 property bool confirmed:false
 property bool allowRecovery:true
 property bool keepTemp:false
 property bool changePreparation:false
 property var prepared:[]
 property var preparedBaseline:[]
 property var recovery:({})
 property var slots:({})
 property int sorcery:0
 property bool manualRecovery:false
 property bool replaceTome:false
 property var tome:[]
 property string resistance:""
 property string notes:""
 property string query:""
 property var preview:({})
 readonly property var restData:game.restSession
 signal refreshRequested()
 signal ruleRequested(int page,string heading)
 function choices(){return JSON.stringify({confirmed:confirmed,allowExhaustionRecovery:allowRecovery,keepTempHP:keepTemp,changePreparation:changePreparation,prepared:prepared,baseline:preparedBaseline,recovery:recovery,slots:slots,sorcery:sorcery,manualRecovery:manualRecovery,replaceTome:replaceTome,tome:tome,resistance:resistance,notes:notes})}
 function open(longRest){step=0;confirmed=false;allowRecovery=!game.character.exhaustionRecoveryBlocked;keepTemp=false;changePreparation=false;prepared=[];preparedBaseline=[];recovery={};slots={};sorcery=0;manualRecovery=false;replaceTome=false;tome=[];resistance="";notes="";query="";search.value="";visible=true;game.beginRest(longRest);poolEditor.text=poolsText();maximum.value=String(restData.normalMaxHP||game.character.maxHP||1);scores.value="";refreshRequested()}
 function close(){Qt.inputMethod.hide();game.cancelRest();visible=false;refreshRequested()}
 function toggle(array,value){var a=array.slice(),i=a.indexOf(value);if(i<0)a.push(value);else a.splice(i,1);return a}
 function poolsText(){var p=restData.hitDice||[],lines=[];for(var i=0;i<p.length;i++)lines.push("d"+p[i].die+" | "+p[i].total+" | "+p[i].used);return lines.join("\n")}
 function next(){Qt.inputMethod.hide();root.forceActiveFocus();if(step===1&&restData.longRest){var result={};var lines=scores.value.split(",");for(var i=0;i<lines.length;i++){var p=lines[i].split(":");if(p.length===2)result[p[0].trim().toUpperCase()]=Number(p[1]);else if(lines[i].trim().length){localError="Use STR:12, CON:14 for restored ability scores.";return}}if(!game.stageRestVitals(Number(maximum.value),JSON.stringify(result)))return}localError="";step=Math.min(4,step+1);if(step===4)preview=game.previewRest(choices());pager.contentY=0;refreshRequested()}
 property string localError:""
 MouseArea {anchors.fill:parent}
 Column {id:header;x:28*root.scaleUnit;y:24*root.scaleUnit;width:parent.width-56*root.scaleUnit;spacing:12*root.scaleUnit
  Style.RuledText {font.family:Style.Theme.headingFont;text:(root.restData.longRest?"LONG REST":"SHORT REST")+" · "+["Confirm","Healing","Recovery","Choices","Review"][root.step];font.pixelSize:36*root.scaleUnit;font.bold:true}
  Row {spacing:12*root.scaleUnit
   UiButton {objectName:"restBack";label:"BACK";enabled:root.step>0;width:210*root.scaleUnit;height:66*root.scaleUnit;onActivated:{Qt.inputMethod.hide();root.step--;pager.contentY=0;root.refreshRequested()}}
   UiButton {objectName:"restNext";label:root.step===4?"APPLY REST":"NEXT SECTION";enabled:!!root.restData.active&&(root.step<4||root.preview.valid===true);dark:true;width:460*root.scaleUnit;height:66*root.scaleUnit;onActivated:{if(root.step<4)root.next();else if(root.game.completeRest(root.choices())){root.visible=false;root.refreshRequested()}}}
   UiButton {objectName:"restCancel";label:"CANCEL";width:240*root.scaleUnit;height:66*root.scaleUnit;onActivated:root.close()}
  }
  Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;visible:text.length>0;text:root.localError||root.game.restError;font.pixelSize:25*root.scaleUnit;wrapMode:Text.WordWrap;font.bold:true}
 }
 PagedView {id:pager;objectName:"restPages";anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:28*root.scaleUnit}contentWidth:width;contentHeight:body.implicitHeight;contentTopMargin:18*root.scaleUnit;onPageTurned:root.refreshRequested()
  Column {id:body;width:pager.width;spacing:22*root.scaleUnit
   Column {visible:root.step===0;width:parent.width;spacing:24*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;font.pixelSize:29*root.scaleUnit;wrapMode:Text.WordWrap;text:root.restData.longRest?"Normally 8 hours, including 6 hours of sleep and up to 2 hours of light activity. Follow your species' exceptions. After completing a Long Rest, wait at least 16 hours before starting another. Start with at least 1 HP.":"At least 1 hour of light activity. Start with at least 1 HP. Spend Hit Dice one at a time after the rest, and stop whenever you want."}
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;font.pixelSize:28*root.scaleUnit;wrapMode:Text.WordWrap;text:"Initiative, damage or casting a non-cantrip interrupts either rest. A Long Rest is also interrupted by 1 hour of walking or other exertion. If a Long Rest was interrupted after at least 1 hour, cancel and use Short Rest instead. Resuming a Long Rest adds 1 hour per interruption."}
    UiButton {objectName:"restEligibility";label:(root.confirmed?"✓ ":"□ ")+"This rest met its requirements";selected:root.confirmed;width:parent.width;height:88*root.scaleUnit;onActivated:root.confirmed=!root.confirmed}
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap;text:"Nothing changes until APPLY REST. Cancel discards this draft. A completed rest can be undone as one action."}
    UiButton {label:"OPEN REST RULES";width:430*root.scaleUnit;height:68*root.scaleUnit;onActivated:root.ruleRequested(root.restData.longRest?185:187,"Rest rules")}
   }
   Column {visible:root.step===1;width:parent.width;spacing:18*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;text:"HP "+(root.restData.hp||0)+" / "+(root.restData.maxHP||0);font.bold:true;font.pixelSize:36*root.scaleUnit}
    Column {width:parent.width;visible:root.restData.longRest===true;spacing:18*root.scaleUnit
     Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;font.pixelSize:28*root.scaleUnit;wrapMode:Text.WordWrap;text:"Regain all HP and all spent Hit Dice. Restore reduced maximum HP and ability scores to their normal values. Enter restored values only when something reduced them; check spell attack/DC and special derived bonuses afterward."}
     EditLine {id:maximum;objectName:"restNormalMaxHP";width:parent.width;caption:"Normal maximum HP";textScale:root.scaleUnit}
     EditLine {id:scores;width:parent.width;caption:"Restored ability scores, if needed (STR:12, CON:14)";textScale:root.scaleUnit}
     UiButton {label:(root.keepTemp?"✓ ":"□ ")+"Keep temporary HP: my feature explicitly allows this";selected:root.keepTemp;width:parent.width;height:80*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.keepTemp=!root.keepTemp}
    }
    Column {visible:root.restData.longRest===false;width:parent.width;spacing:16*root.scaleUnit
     Style.RuledText {font.family:Style.Theme.headingFont;text:"HIT DICE · d8 | total | spent (one pool per line)";font.pixelSize:27*root.scaleUnit;font.bold:true}
     Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.restData.hitDiceNeedsReview===true;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"First use: verify previously spent Hit Dice. Old saves did not track them. Multiclass characters need a separate pool for each die size."}
     Rectangle {width:parent.width;height:140*root.scaleUnit;color:"white";border.width:Style.Theme.lineWidth(2)
      TextEdit {font.family:Style.Theme.bodyFont;id:poolEditor;objectName:"restHitDiceEditor";anchors.fill:parent;anchors.margins:12*root.scaleUnit;font.pixelSize:28*root.scaleUnit;selectByMouse:true;wrapMode:TextEdit.Wrap}
     }
     UiButton {objectName:"restConfirmHitDice";label:"CONFIRM / UPDATE POOLS";width:560*root.scaleUnit;height:70*root.scaleUnit;onActivated:{Qt.inputMethod.hide();root.game.stageRestHitDice(poolEditor.text)}}
     Repeater {model:root.restData.hitDice||[]
      Row {width:body.width;spacing:14*root.scaleUnit
       Style.RuledText {font.family:Style.Theme.bodyFont;text:"d"+modelData.die+": "+(modelData.total-modelData.used)+" / "+modelData.total;width:300*root.scaleUnit;height:70*root.scaleUnit;verticalAlignment:Text.AlignVCenter;font.pixelSize:28*root.scaleUnit}
       EditLine {id:physical;width:260*root.scaleUnit;visible:root.restData.manualDice===true;caption:"Physical result";textScale:root.scaleUnit}
       UiButton {objectName:"restSpendHitDie";label:root.restData.manualDice?"USE RESULT":"ROLL + HEAL";enabled:modelData.used<modelData.total&&root.restData.hp<root.restData.maxHP&&!root.restData.hitDiceNeedsReview;width:320*root.scaleUnit;height:70*root.scaleUnit;onActivated:{Qt.inputMethod.hide();root.game.rollRestHitDie(index,Number(physical.value));poolEditor.text=root.poolsText()}}
      }
     }
     Style.RuledText {font.family:Style.Theme.headingFont;text:root.restData.rollText||"";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
    }
    UiButton {visible:root.restData.recoverExhaustion===true;label:(root.allowRecovery?"✓ ":"□ ")+"Exhaustion recovery is allowed (−1 level)";selected:root.allowRecovery;width:parent.width;height:78*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.allowRecovery=!root.allowRecovery}
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;font.pixelSize:25*root.scaleUnit;wrapMode:Text.WordWrap;text:"Leave recovery unchecked if malnutrition, dehydration or another rule still prevents it. Long Rest removes one level, not all. Ranger 10+ Tireless also removes one after a Short Rest. Other conditions remain."}
   }
   Column {visible:root.step===2;width:parent.width;spacing:16*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;text:"Review recovery before applying. Dawn is not a Long Rest. Custom counters use their declared recharge; verify subclass and item exceptions.";font.pixelSize:27*root.scaleUnit}
    UiButton {label:(root.manualRecovery?"✓ ":"□ ")+"Manual recovery overrides (feature / GM ruling)";selected:root.manualRecovery;width:parent.width;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.manualRecovery=!root.manualRecovery;if(!root.manualRecovery)root.recovery={}}}
    Repeater {model:root.restData.resources||[]
     Column {width:body.width;spacing:10*root.scaleUnit
      Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true;text:modelData.name+": "+modelData.used+" spent; regain "+modelData.recover}
      Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.reason;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*root.scaleUnit}
      Row {visible:root.manualRecovery;spacing:12*root.scaleUnit
       UiButton {label:"−";width:100*root.scaleUnit;height:60*root.scaleUnit;onActivated:{var a=Object.assign({},root.recovery);a[index]=Math.max(0,(a[index]===undefined?modelData.recover:a[index])-1);root.recovery=a}}
       Style.RuledText {font.family:Style.Theme.bodyFont;text:"Recover "+(root.recovery[index]===undefined?modelData.recover:root.recovery[index]);font.pixelSize:27*root.scaleUnit;width:240*root.scaleUnit}
       UiButton {label:"+";width:100*root.scaleUnit;height:60*root.scaleUnit;onActivated:{var a=Object.assign({},root.recovery);a[index]=Math.min(modelData.used,(a[index]===undefined?modelData.recover:a[index])+1);root.recovery=a}}
      }
      Row {visible:root.restData.slotBudget>0&&/^Level [1-5] slots$/i.test(modelData.name);spacing:12*root.scaleUnit
       Style.RuledText {font.family:Style.Theme.bodyFont;text:"Recover slots: "+(root.slots[index]||0);width:390*root.scaleUnit;font.pixelSize:26*root.scaleUnit}
       UiButton {label:"−";width:100*root.scaleUnit;height:60*root.scaleUnit;onActivated:{var a=Object.assign({},root.slots);a[index]=Math.max(0,(a[index]||0)-1);root.slots=a}}
       UiButton {label:"+";width:100*root.scaleUnit;height:60*root.scaleUnit;onActivated:{var a=Object.assign({},root.slots);a[index]=Math.min(modelData.used,(a[index]||0)+1);root.slots=a}}
      }
     }
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.restData.slotBudget>0;width:parent.width;wrapMode:Text.WordWrap;text:"Arcane / Natural Recovery: recover expended slots with combined levels up to "+root.restData.slotBudget+", none above level 5. Once per Long Rest; leave all at zero to save it.";font.pixelSize:27*root.scaleUnit}
    Row {visible:root.restData.sorceryMax>0;spacing:14*root.scaleUnit
     Style.RuledText {font.family:Style.Theme.bodyFont;text:"Sorcerous Restoration: "+root.sorcery+" / "+(root.restData.sorceryMax||0);font.pixelSize:27*root.scaleUnit;width:700*root.scaleUnit}
     UiButton {label:"−";width:100*root.scaleUnit;height:62*root.scaleUnit;onActivated:root.sorcery=Math.max(0,root.sorcery-1)}
     UiButton {label:"+";width:100*root.scaleUnit;height:62*root.scaleUnit;onActivated:root.sorcery=Math.min(root.restData.sorceryMax,root.sorcery+1)}
    }
   }
   Column {visible:root.step===3;width:parent.width;spacing:18*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;text:root.restData.guide||"";font.pixelSize:27*root.scaleUnit}
    UiButton {visible:root.restData.preparationMode!=="none"&&root.restData.active===true;label:(root.changePreparation?"✓ ":"□ ")+"Change / establish prepared class spells";selected:root.changePreparation;width:parent.width;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:{root.changePreparation=!root.changePreparation;if(root.changePreparation&&!root.prepared.length){var a=[],cs=root.restData.candidates||[];for(var i=0;i<cs.length;i++)if(cs[i].prepared===true)a.push(cs[i].key);root.prepared=a}}}
    Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.changePreparation;width:parent.width;wrapMode:Text.WordWrap;text:"Choose "+root.restData.preparedLimit+" class spells. Always-prepared grants stay separate. For a one-spell replacement, mark your CURRENT set first, save it below, then change at most one selection.";font.pixelSize:25*root.scaleUnit}
    UiButton {visible:root.changePreparation&&root.restData.preparationMode==="one";label:"USE SELECTION AS CURRENT SET";width:660*root.scaleUnit;height:64*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.preparedBaseline=root.prepared.slice()}
    SearchField {id:search;objectName:"restSearch";visible:root.changePreparation||root.replaceTome;width:parent.width;caption:"Search spells";textScale:root.scaleUnit;onSubmitted:{root.query=value.trim();root.refreshRequested()}}
    Repeater {model:root.changePreparation?(root.restData.candidates||[]):[]
     UiButton {visible:!root.query.length||modelData.name.toLowerCase().indexOf(root.query.toLowerCase())>=0;label:(root.prepared.indexOf(modelData.key)>=0?"✓ ":"□ ")+modelData.name+" · "+modelData.level;selected:root.prepared.indexOf(modelData.key)>=0;width:body.width;height:visible?64*root.scaleUnit:0;fontSize:25*root.scaleUnit;onActivated:root.prepared=root.toggle(root.prepared,modelData.key)}
    }
    UiButton {visible:root.restData.tome===true;label:(root.replaceTome?"✓ ":"□ ")+"Conjure a new Pact of the Tome book";selected:root.replaceTome;width:parent.width;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.replaceTome=!root.replaceTome}
    Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.replaceTome;width:parent.width;wrapMode:Text.WordWrap;text:"Select exactly 3 cantrips and 2 level-1 rituals. Book spells remain available only while the book is on your person. Selected: "+root.tome.length;font.pixelSize:25*root.scaleUnit}
    Repeater {model:root.replaceTome?root.game.catalogEntries("spell",root.query,"",1):[]
     UiButton {visible:modelData.level===0||(modelData.ritual===true||String(modelData.time).toLowerCase().indexOf("ritual")>=0);label:(root.tome.indexOf(modelData.id)>=0?"✓ ":"□ ")+modelData.name+(modelData.level===0?" · cantrip":" · ritual");selected:root.tome.indexOf(modelData.id)>=0;width:body.width;height:visible?64*root.scaleUnit:0;fontSize:25*root.scaleUnit;onActivated:root.tome=root.toggle(root.tome,modelData.id)}
    }
    Column {visible:root.restData.fiend===true;width:parent.width;spacing:12*root.scaleUnit
     Style.RuledText {font.family:Style.Theme.headingFont;text:"FIENDISH RESILIENCE · choose resistance";font.bold:true;font.pixelSize:27*root.scaleUnit}
     Grid {width:parent.width;columns:3;spacing:12*root.scaleUnit
      Repeater {model:["Acid","Bludgeoning","Cold","Fire","Lightning","Necrotic","Piercing","Poison","Psychic","Radiant","Slashing","Thunder"]
       UiButton {label:modelData;selected:root.resistance===modelData;width:(body.width-24*root.scaleUnit)/3;height:62*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.resistance=root.resistance===modelData?"":modelData}
      }
     }
    }
    EditLine {width:parent.width;caption:"Other rest choices / reminders (mastery, forms, subclass, etc.)";textScale:root.scaleUnit;value:root.notes;onValueChanged:root.notes=value}
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.step===4;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;text:(root.preview.valid?root.preview.summary:root.preview.error)||""}
  }
 }
}
