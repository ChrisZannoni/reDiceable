import QtQuick
import "style" as Style
Rectangle {
 id:root;objectName:"defensePopup";visible:false;color:Style.Theme.paperFor("#F7F7F2")
 property var game
 property real scaleUnit:1
 property string error:""
 readonly property var defenses:game.defenses
 signal refreshRequested()
 signal itemRequested(int index)
 function open(){other.value=String(defenses.acAdjustment||0);otherSaves.value=String(defenses.abilitySaveAdjustment||0);error="";visible=true;pages.contentY=0;Qt.inputMethod.hide();refreshRequested()}
 function close(){Qt.inputMethod.hide();visible=false;refreshRequested()}
 MouseArea {anchors.fill:parent}
 Row {id:header;x:24*root.scaleUnit;y:20*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:76*root.scaleUnit;spacing:16*root.scaleUnit
  UiButton {label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:root.close()}
  Style.RuledText {font.family:Style.Theme.headingFont;text:"EQUIPMENT DEFENSES";width:parent.width-432*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:34*root.scaleUnit;font.bold:true}
  UiButton {objectName:"defenseSave";label:"SAVE";dark:true;width:220*root.scaleUnit;height:parent.height;onActivated:{if(!/^-?\d+$/.test(other.value)||Number(other.value)<-99||Number(other.value)>99||!/^-?\d+$/.test(otherSaves.value)||Number(otherSaves.value)<-99||Number(otherSaves.value)>99){root.error="Adjustments must be whole numbers from −99 to 99.";return}if(root.game.saveDefenseAdjustments(Number(other.value),Number(otherSaves.value)))root.close()}}
 }
 PagedView {id:pages;objectName:"defensePages";anchors{left:parent.left;right:parent.right;top:header.bottom;bottom:parent.bottom;margins:24*root.scaleUnit}contentTopMargin:18*root.scaleUnit;contentWidth:width;contentHeight:body.implicitHeight;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
  Column {id:body;width:pages.width;spacing:22*root.scaleUnit
   Style.RuledText {font.family:Style.Theme.headingFont;text:root.error;visible:text.length>0;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.headingFont;text:"ARMOR CLASS "+Number(root.defenses.armorClass||0);font.pixelSize:40*root.scaleUnit;font.bold:true}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;text:"Item AC +"+Number(root.defenses.ac||0)+" · All saving throws +"+Number(root.defenses.saves||0)+(root.defenses.baseAC?" · Alternative unarmored base "+root.defenses.baseAC+" + DEX":"")}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"Only equipped items with required attunement and eligible conditions apply. Distinct item types add; duplicate types use the highest bonus. A Robe's AC formula is an alternative base, not an added +15. Bracers require no armor and no shield."}
   EditLine {id:other;objectName:"otherACAdjustment";width:parent.width;caption:"Other AC adjustment (manual / special rules)";textScale:root.scaleUnit}
   EditLine {id:otherSaves;objectName:"otherAbilitySaveAdjustment";width:parent.width;caption:"Other adjustment to six ability saves (legacy / special rules)";textScale:root.scaleUnit}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"This is a flat adjustment retained from your prior setup. If it already includes an item bonus, remove that portion before equipping the item to avoid double counting. If your base saves already included an old item bonus, offset that portion with the ability-save adjustment above. That adjustment affects the six ability saves, not death saves. Item bonuses are separate from base saves and proficiency."}
   Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;text:"Saving throws vs spells: "+(root.defenses.spellAdvantage?"item grants ADVANTAGE":"no item advantage")+". Vs other magic: "+(root.defenses.magicAdvantage?"item grants ADVANTAGE":"no item advantage")+". Tap SAVE on an ability card to choose the roll type."}
   Repeater {model:root.defenses.items||[]
    Column {width:body.width;spacing:10*root.scaleUnit
     Row {width:parent.width;spacing:12*root.scaleUnit
      Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;width:parent.width-192*root.scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:28*root.scaleUnit;font.bold:true}
      UiButton {objectName:"defenseItemEdit";property int inventoryIndex:modelData.index;label:"EDIT";width:180*root.scaleUnit;height:62*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.itemRequested(modelData.index)}
     }
     Style.RuledText {font.family:Style.Theme.bodyFont;text:"AC +"+modelData.ac+" · Saves +"+modelData.saves+(modelData.baseAC?" · Base "+modelData.baseAC+" + DEX":"")+" · "+modelData.reason;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    }
   }
  }
 }
}
