import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"backgroundPage"
    property var game
    property real scaleUnit:1
    readonly property var character:game.character
    readonly property var info:character.backgroundDetails||({})
    spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
    signal editRequested(string kind,string title,var fields,int index)
    signal detailsRequested(string title,string body,string source,string kind,var fields,int index)
    function field(key,label,multi){return {key:key,label:label,value:info[key]||"",multiline:!!multi}}
    function backgroundFields(){return [field("background","Background name"),field("abilityScoreNotes","Ability score choices / background notes",true)]}
    function characteristicFields(){return [field("alignment","Alignment"),field("gender","Gender"),field("eyes","Eyes"),field("size","Size"),field("height","Height"),field("faith","Faith"),field("hair","Hair"),field("skin","Skin"),field("age","Age"),field("weight","Body weight")]}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"BACKGROUND";font.pixelSize:36*root.scaleUnit;font.bold:true}
    Rectangle {width:parent.width;height:Style.Theme.name==="journal"?Math.ceil((backgroundBody.implicitHeight+28*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:166*root.scaleUnit
        Style.JournalCardRule {unit:root.scaleUnit}
                color:Style.Theme.card;radius:Style.Theme.radius(8)*root.scaleUnit;border.color:"#333";border.width:Style.Theme.lineWidth(2)
        Column {id:backgroundBody;anchors.fill:parent;anchors.margins:14*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:8)*root.scaleUnit
            Row {width:parent.width;spacing:16*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:root.info.background||root.character.background||"Not specified";width:parent.width-196*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;font.pixelSize:34*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
                UiButton {objectName:"editBackground";label:"EDIT";width:180*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:24*root.scaleUnit;onActivated:root.editRequested("background","Background",root.backgroundFields(),-1)}
            }
            Style.RuledText {font.family:Style.Theme.bodyFont;text:root.info.abilityScoreNotes||"No background notes entered.";width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:68*root.scaleUnit;font.pixelSize:25*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
        }
    }
    Row {width:parent.width;spacing:12*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.headingFont;text:"CHARACTERISTICS";width:parent.width-192*root.scaleUnit;height:52*root.scaleUnit;font.pixelSize:31*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
        UiButton {label:"EDIT";width:180*root.scaleUnit;height:52*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.editRequested("background","Characteristics",root.characteristicFields(),-1)}
    }
    Grid {objectName:"characteristicsGrid";width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Repeater {model:root.characteristicFields()
            Rectangle {width:(parent.width-24*root.scaleUnit)/3;height:Style.Theme.name==="journal"?Math.ceil((characteristicBody.implicitHeight+20*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:112*root.scaleUnit;Style.JournalCardRule {unit:root.scaleUnit}
                color:Style.Theme.tileFor("#ECECE7");radius:Style.Theme.radius(6)*root.scaleUnit
                Column {id:characteristicBody;anchors.fill:parent;anchors.margins:10*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:6)*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.label.toUpperCase();font.pixelSize:21*root.scaleUnit;font.bold:true;color:"#555"}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.value||"Not specified";width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:64*root.scaleUnit;font.pixelSize:27*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
                }
            }
        }
    }
    Style.RuledText {font.family:Style.Theme.headingFont;text:"PERSONALITY & APPEARANCE";font.pixelSize:30*root.scaleUnit;font.bold:true}
    Grid {width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Repeater {model:[{key:"personalityTraits",name:"Personality Traits"},{key:"ideals",name:"Ideals"},{key:"bonds",name:"Bonds"},{key:"flaws",name:"Flaws"},{key:"appearance",name:"Appearance"}]
            Rectangle {width:(parent.width-12*root.scaleUnit)/2;height:Style.Theme.name==="journal"?Math.ceil((personalityBody.implicitHeight+24*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:180*root.scaleUnit
                Style.JournalCardRule {unit:root.scaleUnit}
                color:Style.Theme.card;border.color:"#555";border.width:Style.Theme.lineWidth(1);radius:Style.Theme.radius(6)*root.scaleUnit
                Column {id:personalityBody;anchors.fill:parent;anchors.margins:12*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:8)*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;font.pixelSize:26*root.scaleUnit;font.bold:true}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:root.info[modelData.key]||"Not specified";width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:56*root.scaleUnit;font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
                    Row {spacing:12*root.scaleUnit
                        UiButton {label:"VIEW";width:150*root.scaleUnit;height:(Style.Theme.name==="journal"?48:56)*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.detailsRequested(modelData.name,root.info[modelData.key]||"","","background",[root.field(modelData.key,modelData.name,true)],-1)}
                        UiButton {label:"EDIT";width:150*root.scaleUnit;height:(Style.Theme.name==="journal"?48:56)*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.editRequested("background",modelData.name,[root.field(modelData.key,modelData.name,true)],-1)}
                    }
                }
            }
        }
    }
}
