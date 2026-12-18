import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"trainingPage"
    property var game
    property real scaleUnit:1
    readonly property var character:game.character
    readonly property var proficiencies:character.proficiencies||({})
    spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
    signal editRequested(string kind,string title,var fields,int index)
    signal armorEditRequested()
    signal proficiencyRequested()
    function fields(){return [{key:"weapons",label:"Weapon proficiencies",multiline:true,value:proficiencies.weapons||""},{key:"tools",label:"Tool proficiencies",multiline:true,value:proficiencies.tools||""},{key:"languages",label:"Languages",multiline:true,value:proficiencies.languages||""}]}
    function armorText(){var t=character.armorTraining||{},out=[];if(t.light)out.push("Light Armor");if(t.medium)out.push("Medium Armor");if(t.heavy)out.push("Heavy Armor");if(t.shield)out.push("Shields");return out.join(", ")||"None"}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"PROFICIENCIES & TRAINING";font.pixelSize:36*root.scaleUnit;font.bold:true}
    Rectangle {width:parent.width;height:104*root.scaleUnit;color:Style.Theme.card;radius:Style.Theme.radius(9)*root.scaleUnit;border.color:"#222";border.width:Style.Theme.lineWidth(2)
        Row {anchors.fill:parent;anchors.margins:16*root.scaleUnit;spacing:16*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"PROFICIENCY +"+root.character.proficiencyBonus+(root.character.proficiencyOverride?" · OVERRIDE":" · AUTO");width:parent.width-216*root.scaleUnit;height:parent.height;font.pixelSize:40*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
            UiButton {objectName:"editProficiencies";label:"EDIT";width:200*root.scaleUnit;height:parent.height;onActivated:root.proficiencyRequested()}
        }
    }
    Grid {objectName:"trainingGrid";width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Repeater {model:[{name:"ARMOR",value:root.armorText(),armor:true},{name:"WEAPONS",value:root.proficiencies.weapons||"Not specified"},{name:"TOOLS",value:root.proficiencies.tools||"Not specified"},{name:"LANGUAGES",value:root.proficiencies.languages||"Not specified"}]
            Rectangle {width:(parent.width-12*root.scaleUnit)/2;height:Style.Theme.name==="journal"?Math.ceil((trainingBody.implicitHeight+28*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:230*root.scaleUnit;Style.JournalCardRule {unit:root.scaleUnit}
                color:Style.Theme.card;border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
                Column {id:trainingBody;anchors.fill:parent;anchors.margins:14*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;font.pixelSize:29*root.scaleUnit;font.bold:true}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.value;width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:94*root.scaleUnit;font.pixelSize:27*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:3;elide:Text.ElideRight}
                    UiButton {label:"EDIT";width:180*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:{if(modelData.armor)root.armorEditRequested();else root.editRequested("proficiencies","Proficiencies & Training",root.fields(),-1)}}
                }
            }
        }
    }
}
