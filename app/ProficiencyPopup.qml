import QtQuick
import "style" as Style
Rectangle {
 id:root;objectName:"proficiencyPopup";visible:false;color:Style.Theme.paperFor("#F7F7F2")
 property var game
 property real scaleUnit:1
 property bool manual:false
 property bool trainingOpen:false
 property string error:""
 readonly property var character:game.character
 signal refreshRequested()
 function open(){manual=character.proficiencyOverride===true;amount.value=String(character.proficiencyOverride?character.proficiencyOverrideValue:character.proficiencyBonus);trainingOpen=false;error="";visible=true;pages.contentY=0;Qt.inputMethod.hide();refreshRequested()}
 function close(){Qt.inputMethod.hide();visible=false;refreshRequested()}
 MouseArea {anchors.fill:parent}
 Row {id:header;x:24*root.scaleUnit;y:20*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:76*root.scaleUnit;spacing:16*root.scaleUnit
  UiButton {label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:root.close()}
  Style.RuledText {font.family:Style.Theme.headingFont;text:"PROFICIENCY BONUS";width:parent.width-432*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:36*root.scaleUnit;font.bold:true}
  UiButton {objectName:"proficiencySave";label:"SAVE";dark:true;width:220*root.scaleUnit;height:parent.height;onActivated:{if(root.manual&&(!/^\d+$/.test(amount.value)||Number(amount.value)>20)){root.error="Enter a whole number from 0 to 20.";return}if(root.game.setProficiencyOverride(root.manual,root.manual?Number(amount.value):Number(root.character.proficiencyAutomaticBonus))){root.close()}}}
 }
 PagedView {id:pages;objectName:"proficiencyPages";anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:24*root.scaleUnit}contentTopMargin:18*root.scaleUnit;contentWidth:width;contentHeight:body.implicitHeight;onPageTurned:root.refreshRequested()
  Column {id:body;width:pages.width;spacing:22*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:root.error;width:parent.width;visible:text.length>0;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.headingFont;text:"LEVEL "+Number(root.character.level||1)+" → +"+Number(root.character.proficiencyAutomaticBonus||2);font.pixelSize:40*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;text:"Uses total character level, including all classes: 1–4: +2 · 5–8: +3 · 9–12: +4 · 13–16: +5 · 17–20: +6. It updates when your saved character level changes."}
   UiButton {objectName:"proficiencyOverrideToggle";label:(root.manual?"✓ ":"□ ")+"Override for special rules";selected:root.manual;width:parent.width;height:84*root.scaleUnit;onActivated:root.manual=!root.manual}
   EditLine {id:amount;objectName:"proficiencyOverrideValue";visible:root.manual;width:parent.width;caption:"Override bonus (0–20)";textScale:root.scaleUnit}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;text:root.manual?"This fixed bonus stays active through level changes. Uncheck override and Save to return to automatic.":"Automatic mode. Trained skills, Expertise, proficient saves, equipment attacks and recorded spellcasting totals follow proficiency changes. Other manually entered adjustments are retained. Custom attack totals remain manual."}
   Style.RuledText {font.family:Style.Theme.headingFont;visible:root.character.proficiencyTrainingNeedsReview===true;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true;text:"Some older skill/save totals do not identify their training. Review marked entries below. Their totals have been preserved."}
   UiButton {objectName:"proficiencyTrainingToggle";label:root.trainingOpen?"HIDE SKILL & SAVE TRAINING":"REVIEW SKILL & SAVE TRAINING";width:parent.width;height:76*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:{root.trainingOpen=!root.trainingOpen;root.refreshRequested()}}
   Column {visible:root.trainingOpen;width:parent.width;spacing:16*root.scaleUnit
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"Training buttons apply immediately and support Undo. Only select training your character has. Marked legacy entries keep their current total when confirmed; future proficiency changes then use that training."}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"SAVING THROWS";font.pixelSize:30*root.scaleUnit;font.bold:true}
    Grid {width:parent.width;columns:3;spacing:12*root.scaleUnit
     Repeater {model:root.character.abilities||[]
      UiButton {objectName:"saveTrainingChoice";property int abilityIndex:index;label:modelData.name+(modelData.saveProficient?" · PROF":" · —")+(modelData.trainingNeedsReview?" · REVIEW":"");selected:modelData.saveProficient===true;width:(body.width-24*root.scaleUnit)/3;height:74*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setSaveTraining(index,modelData.trainingNeedsReview?modelData.saveProficient===true:!modelData.saveProficient)}
     }
    }
    Style.RuledText {font.family:Style.Theme.headingFont;text:"SKILLS · TAP TO CYCLE TRAINING";font.pixelSize:30*root.scaleUnit;font.bold:true}
    Grid {width:parent.width;columns:2;spacing:12*root.scaleUnit
     Repeater {model:root.character.skills||[]
      UiButton {objectName:"skillTrainingChoice";property int skillIndex:index;label:modelData.name+" · "+["—","PROF","EXPERT"][Number(modelData.proficiencyRank)||0]+(modelData.trainingNeedsReview?" · REVIEW":"");selected:Number(modelData.proficiencyRank)>0;width:(body.width-12*root.scaleUnit)/2;height:76*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.game.setSkillTraining(index,(Number(modelData.proficiencyRank)+1)%3)}
     }
    }
   }
  }
 }
}
