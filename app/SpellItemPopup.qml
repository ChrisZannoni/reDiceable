import QtQuick
import "style" as Style
Rectangle {
 id:root;objectName:"spellItemPopup";visible:false;color:Style.Theme.paperFor("#F7F7F2")
 property var game
 property real scaleUnit:1
 property int itemIndex:-1
 property bool custom:false
 property bool active:false
 property bool attuned:false
 property bool needsAttunement:true
 property bool held:true
 property int baseAC:0
 property bool spellAdvantage:false
 property bool magicAdvantage:false
 property bool noArmor:false
 property bool noShield:false
 property int variant:0
 property string error:""
 readonly property var item:(game.character.inventory||[])[itemIndex]||({})
 readonly property var rules:game.spellItemRules(item.name||"")
 signal refreshRequested()
 function open(index){itemIndex=index;var s=item.spellBonus||{},r=rules;custom=s.custom===true||!r.known;active=item.equipped===true;attuned=s.attuned===true;needsAttunement=custom?s.attunementRequired!==false:r.attunementRequired===true;held=custom?s.held!==false:r.held===true;variant=Number(s.variant===undefined?r.variant:s.variant)||0;attack.value=String(custom?s.attack||0:r.attack||0);dc.value=String(custom?s.dc||0:r.dc||0);ac.value=String(custom?s.ac||0:r.ac||0);saves.value=String(custom?s.saves||0:r.saves||0);noArmor=custom?s.noArmor===true:r.noArmor===true;noShield=custom?s.noShield===true:r.noShield===true;baseAC=custom?Number(s.baseAC||0):Number(r.baseAC||0);spellAdvantage=custom?s.spellAdvantage===true:r.spellAdvantage===true;magicAdvantage=custom?s.magicAdvantage===true:r.magicAdvantage===true;classes.value=custom?s.attuneClasses||"":r.attuneClasses||"";attackClasses.value=custom?s.attackClasses||"":r.attackClasses||"";dcClasses.value=custom?s.dcClasses||"":r.dcClasses||"";error="";visible=true;pages.contentY=0;Qt.inputMethod.hide();refreshRequested()}
 function close(){Qt.inputMethod.hide();visible=false;refreshRequested()}
 function save(){if(custom&&(!/^\d+$/.test(attack.value)||!/^\d+$/.test(dc.value)||!/^\d+$/.test(ac.value)||!/^\d+$/.test(saves.value))){error="Enter whole-number item bonuses 0–20.";return}var s={custom:custom,active:active,attuned:attuned,variant:variant,attack:custom?Number(attack.value):0,dc:custom?Number(dc.value):0,ac:custom?Number(ac.value):0,saves:custom?Number(saves.value):0,noArmor:noArmor,noShield:noShield,baseAC:baseAC,spellAdvantage:spellAdvantage,magicAdvantage:magicAdvantage,attunementRequired:needsAttunement,held:held,attuneClasses:classes.value,attackClasses:attackClasses.value,dcClasses:dcClasses.value};if(game.saveSpellItem(itemIndex,JSON.stringify(s)))close();else error=game.characterError}
 MouseArea {anchors.fill:parent}
 Row {id:header;x:24*root.scaleUnit;y:20*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:76*root.scaleUnit;spacing:16*root.scaleUnit
  UiButton {label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:root.close()}
  Style.RuledText {font.family:Style.Theme.headingFont;text:"MAGIC-ITEM EFFECTS";width:parent.width-432*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:34*root.scaleUnit;font.bold:true}
  UiButton {objectName:"spellItemSave";label:"SAVE";dark:true;width:220*root.scaleUnit;height:parent.height;onActivated:root.save()}
 }
 PagedView {id:pages;objectName:"spellItemPages";anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:24*root.scaleUnit}contentTopMargin:18*root.scaleUnit;contentWidth:width;contentHeight:body.implicitHeight;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
  Column {id:body;width:pages.width;spacing:22*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:root.item.name||"";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:36*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.headingFont;text:root.error;visible:text.length>0;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
   UiButton {objectName:"spellItemActive";label:(root.active?"✓ ":"□ ")+"EQUIPPED · held / worn / orbiting as required";enabled:(root.item.equipSlot||"gear")==="gear";selected:root.active;width:parent.width;height:80*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.active=!root.active}
   UiButton {objectName:"spellItemAttuned";label:(root.attuned?"✓ ":"□ ")+"I have completed attunement to this item";selected:root.attuned;width:parent.width;height:80*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.attuned=!root.attuned}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"Attunement is confirmed manually after following the item's rules. Equipped confirms the physical use requirement; it does not assign a hand. Check free hands and other equipment. Armor, shields and weapons must also be equipped in Inventory. Quantity zero removes the bonus."}
   UiButton {visible:root.rules.known===true;label:(root.custom?"✓ ":"□ ")+"Use custom rules instead of recognized item rules";selected:root.custom;width:parent.width;height:80*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.custom=!root.custom}
   Style.RuledText {font.family:Style.Theme.bodyFont;visible:!root.custom;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;text:"Recognized rules: spell attack +"+(root.rules.variantRequired?root.variant:Number(root.rules.attack)||0)+", spell DC +"+(root.rules.variantRequired?(root.rules.family==="rod-of-the-pact-keeper"?root.variant:0):Number(root.rules.dc)||0)+". Attunement: "+(root.rules.attuneClasses||(root.rules.spellcasterRequired?"a spellcaster":"any character"))+". DC applies to: "+(root.rules.dcClasses||"all spell sources")+". AC bonus +"+Number(root.rules.ac||0)+"; all saves +"+Number(root.rules.saves||0)+(root.rules.baseAC?"; unarmored base "+root.rules.baseAC+" + DEX":"")+(root.rules.noArmor?"; requires no armor":"")+(root.rules.noShield?"; requires no shield":"")+(root.rules.spellAdvantage?"; advantage vs spells":"")+(root.rules.magicAdvantage?"; advantage vs other magic":"")+". Other item properties remain manual."}
   Row {visible:!root.custom&&root.rules.variantRequired===true;spacing:14*root.scaleUnit
    Repeater {model:3
     UiButton {objectName:"spellItemVariant";property int bonusVariant:index+1;label:"+"+(index+1);selected:root.variant===index+1;width:280*root.scaleUnit;height:76*root.scaleUnit;onActivated:root.variant=index+1}
    }
   }
   Column {visible:root.custom;width:parent.width;spacing:20*root.scaleUnit
    EditLine {id:attack;objectName:"itemSpellAttackBonus";width:parent.width;caption:"Spell attack bonus (0–20)";textScale:root.scaleUnit}
    EditLine {id:dc;objectName:"itemSpellDCBonus";width:parent.width;caption:"Spell save DC bonus (0–20)";textScale:root.scaleUnit}
    EditLine {id:ac;objectName:"itemACBonus";width:parent.width;caption:"Armor Class bonus (0–20)";textScale:root.scaleUnit}
    EditLine {id:saves;objectName:"itemSavingThrowBonus";width:parent.width;caption:"All saving throws bonus (0–20)";textScale:root.scaleUnit}
    UiButton {label:(root.noArmor?"✓ ":"□ ")+"AC bonus requires no armor";selected:root.noArmor;width:parent.width;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.noArmor=!root.noArmor}
    UiButton {label:(root.noShield?"✓ ":"□ ")+"AC bonus requires no shield";selected:root.noShield;width:parent.width;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.noShield=!root.noShield}
    UiButton {label:(root.needsAttunement?"✓ ":"□ ")+"Requires attunement";selected:root.needsAttunement;width:parent.width;height:76*root.scaleUnit;fontSize:27*root.scaleUnit;onActivated:root.needsAttunement=!root.needsAttunement}
    EditLine {id:classes;width:parent.width;caption:"Attunement classes (comma-separated; blank = any)";textScale:root.scaleUnit}
    EditLine {id:attackClasses;width:parent.width;caption:"Attack bonus spell classes (blank = all)";textScale:root.scaleUnit}
    EditLine {id:dcClasses;width:parent.width;caption:"DC bonus spell classes (blank = all)";textScale:root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;text:"Use your actual item's rules. These fields add spell attack, DC, AC and all-saving-throw bonuses. Do not repeat an armor/shield AC bonus already entered in equipment. A magic weapon's attack/damage bonus or an item's fixed spell DC belongs elsewhere. Other activation restrictions must be confirmed before enabling Active."}
   }
  }
 }
}
