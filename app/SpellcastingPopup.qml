import QtQuick
import "style" as Style
Rectangle {
 id:root;objectName:"spellcastingPopup";visible:false;color:Style.Theme.paperFor("#F7F7F2")
 property var game
 property real scaleUnit:1
 property string ability:"AUTO"
 property string castingClass:"AUTO"
 property bool attackOverride:false
 property bool dcOverride:false
 property bool advanced:false
 property string error:""
 readonly property var current:game.spellcasting
 readonly property var preview:{var snapshot=current;return visible?game.previewSpellcasting(JSON.stringify(settings())):snapshot}
 signal refreshRequested()
 signal itemRequested(int index)
 function settings(){return {ability:ability,className:castingClass,attackOverride:attackOverride,dcOverride:dcOverride,attackValue:Number(attackValue.value),dcValue:Number(dcValue.value),attackAdjustment:Number(attackOther.value),dcAdjustment:Number(dcOther.value),attunementLimit:Number(attunementLimit.value)}}
 function open(){var s=current.settings||{};ability=s.ability||"AUTO";castingClass=s.className||"AUTO";attackOverride=s.attackOverride===true;dcOverride=s.dcOverride===true;advanced=s.reviewLegacy===true;attackValue.value=String(s.attackValue===undefined?current.attack:s.attackValue);dcValue.value=String(s.dcValue===undefined?current.dc:s.dcValue);attackOther.value=String(s.attackAdjustment||0);dcOther.value=String(s.dcAdjustment||0);attunementLimit.value=String(s.attunementLimit===undefined?3:s.attunementLimit);error="";visible=true;pages.contentY=0;Qt.inputMethod.hide();refreshRequested()}
 function close(){Qt.inputMethod.hide();visible=false;refreshRequested()}
 function save(){var fields=[attackOther,dcOther,attunementLimit];if(attackOverride)fields.push(attackValue);if(dcOverride)fields.push(dcValue);for(var i=0;i<fields.length;i++)if(!/^-?\d+$/.test(fields[i].value)){error="Enter whole numbers in numeric fields.";return}if(game.saveSpellcasting(JSON.stringify(settings())))close();else error=game.characterError}
 MouseArea {anchors.fill:parent}
 Row {id:header;x:24*root.scaleUnit;y:20*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:76*root.scaleUnit;spacing:16*root.scaleUnit
  UiButton {label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:root.close()}
  Style.RuledText {font.family:Style.Theme.headingFont;text:"SPELLCASTING";width:parent.width-432*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:36*root.scaleUnit;font.bold:true}
  UiButton {objectName:"spellcastingSave";label:"SAVE";dark:true;width:220*root.scaleUnit;height:parent.height;onActivated:root.save()}
 }
 PagedView {id:pages;objectName:"spellcastingPages";anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:24*root.scaleUnit}contentTopMargin:18*root.scaleUnit;contentWidth:width;contentHeight:body.implicitHeight;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
  Column {id:body;width:pages.width;spacing:20*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:root.error;visible:text.length>0;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.headingFont;text:"ATTACK "+(Number(root.preview.attack)>=0?"+":"")+Number(root.preview.attack||0)+"     SAVE DC "+Number(root.preview.dc||0);font.pixelSize:40*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;text:root.preview.enabled?"Automatic: "+(root.preview.ability||"NONE")+" "+Number(root.preview.abilityModifier||0)+" + proficiency "+Number(root.preview.proficiency||0)+" + items "+Number(root.preview.itemAttack||0)+" + other "+Number(root.preview.attackAdjustment||0)+" = attack "+Number(root.preview.automaticAttack||0)+". DC adds 8 and uses its own item/other bonuses: "+Number(root.preview.automaticDC||0)+". Exhaustion affects D20 rolls, not this base or the save DC.":"No automatic casting ability selected. Choose an ability below, or use an explicit final override."}
   Style.RuledText {font.family:Style.Theme.headingFont;text:"CASTING ABILITY";font.pixelSize:30*root.scaleUnit;font.bold:true}
   Grid {width:parent.width;columns:4;spacing:12*root.scaleUnit
    Repeater {model:["AUTO","NONE","STR","DEX","CON","INT","WIS","CHA"]
     UiButton {objectName:"castingAbilityChoice";property string abilityName:modelData;label:modelData;selected:root.ability===modelData;width:(body.width-36*root.scaleUnit)/4;height:70*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.ability=modelData}
    }
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"AUTO uses your class: Wizard INT; Cleric/Druid/Ranger WIS; Bard/Paladin/Sorcerer/Warlock CHA. Choose an ability for a subclass, feat, species or custom class. NONE disables automatic casting totals."}
   UiButton {objectName:"spellAttackOverrideToggle";label:(root.attackOverride?"✓ ":"□ ")+"Override final spell attack bonus";selected:root.attackOverride;width:parent.width;height:74*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.attackOverride=!root.attackOverride}
   EditLine {id:attackValue;objectName:"spellAttackOverrideValue";visible:root.attackOverride;width:parent.width;caption:"Final spell attack bonus (includes all bonuses)";textScale:root.scaleUnit}
   UiButton {objectName:"spellDCOverrideToggle";label:(root.dcOverride?"✓ ":"□ ")+"Override final spell save DC";selected:root.dcOverride;width:parent.width;height:74*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.dcOverride=!root.dcOverride}
   EditLine {id:dcValue;objectName:"spellDCOverrideValue";visible:root.dcOverride;width:parent.width;caption:"Final spell save DC (includes all bonuses)";textScale:root.scaleUnit}
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.attackOverride||root.dcOverride;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"A final override replaces that total; item bonuses are already included in the number you enter. The other total can stay automatic. Uncheck and Save to restore automatic."}
   Style.RuledText {font.family:Style.Theme.headingFont;visible:!!(root.current.settings||{}).reviewLegacy;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true;text:"Your earlier unexplained spell bonuses were retained as Other adjustments. Review them below; remove an old item bonus here before activating that item to avoid counting it twice."}
   UiButton {label:root.advanced?"HIDE OTHER SETTINGS":"OTHER ADJUSTMENTS / SPELL SOURCE";width:parent.width;height:72*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.advanced=!root.advanced}
   Column {visible:root.advanced;width:parent.width;spacing:18*root.scaleUnit
    EditLine {id:attackOther;width:parent.width;caption:"Other attack adjustment (features / legacy bonus)";textScale:root.scaleUnit}
    EditLine {id:dcOther;width:parent.width;caption:"Other save DC adjustment";textScale:root.scaleUnit}
    EditLine {id:attunementLimit;width:parent.width;caption:"Attunement limit (normally 3; change only with a feature)";textScale:root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"PRIMARY SPELL SOURCE";font.pixelSize:29*root.scaleUnit;font.bold:true}
    Grid {width:parent.width;columns:3;spacing:12*root.scaleUnit
     Repeater {model:["AUTO","Bard","Cleric","Druid","Paladin","Ranger","Sorcerer","Warlock","Wizard","Fighter","Rogue","Custom"]
      UiButton {label:modelData;selected:root.castingClass===modelData;width:(body.width-24*root.scaleUnit)/3;height:66*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.castingClass=modelData}
     }
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"The main totals use this source. Individual spells use a recorded class or Magic Initiate ability when available. Multiclass and custom sources require review. This does not grant class features or item eligibility."}
   }
   Style.RuledText {font.family:Style.Theme.headingFont;text:"MAGIC-ITEM EFFECTS";font.pixelSize:30*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"Add the item to inventory first. Mark attunement and confirm holding/wearing it as required. Only eligible active bonuses apply; identical item types use the highest bonus. Weapon +1/+2/+3 does not automatically improve spells. AC and saving-throw effects are listed under Equipment Effects → Edit. Item charges, other properties and free hands still need checking."}
   Repeater {model:root.preview.items||[]
    Column {width:body.width;spacing:10*root.scaleUnit
     Row {width:parent.width;spacing:12*root.scaleUnit
      Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;width:parent.width-192*root.scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
      UiButton {objectName:"spellItemEdit";property int inventoryIndex:modelData.index;label:"EDIT";width:180*root.scaleUnit;height:62*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.itemRequested(modelData.index)}
     }
     Style.RuledText {font.family:Style.Theme.bodyFont;text:"Attack +"+modelData.attack+" · DC +"+modelData.dc+" · "+modelData.reason;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    }
   }
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:!(root.preview.items||[]).length;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"No recognized spell-bonus items. For a custom item, use Inventory → Edit item → Magic effects / attunement."}
  }
 }
}
