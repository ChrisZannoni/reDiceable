import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"featuresPage"
    property var game
    property real scaleUnit:1
    property string appliedQuery:""
    property string category:"All"
    readonly property var entries:game.featureEntries
    spacing:(Style.Theme.name==="journal"?0:12)*scaleUnit
    signal editRequested(string kind,string title,var fields,int index)
    signal detailsRequested(string title,string body,string source,string kind,var fields,int index)
    function fields(entry){return [{key:"name",label:"Name",value:entry.name||""},{key:"category",label:"Category: Class features / Species traits / Feats / Other",value:entry.category||"Other"},{key:"description",label:"Description",multiline:true,value:entry.description||""},{key:"source",label:"Source / reference",value:entry.source||""}]}
    function results(){var result=[],q=appliedQuery.toLowerCase();for(var i=0;i<entries.length;i++){var entry=entries[i];if((category==="All"||entry.category===category)&&(!q.length||(entry.name+" "+entry.description).toLowerCase().indexOf(q)>=0))result.push(entry)}return result}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"FEATURES & TRAITS";font.pixelSize:36*root.scaleUnit;font.bold:true}
    SearchField {id:query;objectName:"featureQuery";onSubmitted:root.appliedQuery=value.trim();width:parent.width;caption:"Search features";textScale:root.scaleUnit}
    Row {width:parent.width;spacing:8*root.scaleUnit
        Repeater {model:["All","Class features","Species traits","Feats","Other"]
            UiButton {label:modelData;width:(parent.width-32*root.scaleUnit)/5;height:(Style.Theme.name==="journal"?48:64)*root.scaleUnit;fontSize:22*root.scaleUnit;selected:root.category===modelData;onActivated:root.category=modelData}
        }
    }
    Grid {objectName:"featuresGrid";width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Repeater {model:root.results()
            Rectangle {width:(parent.width-12*root.scaleUnit)/2;height:Style.Theme.name==="journal"?Math.ceil((featureBody.implicitHeight+24*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:250*root.scaleUnit;Style.JournalCardRule {unit:root.scaleUnit}
                color:Style.Theme.card;border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
                Column {id:featureBody;anchors.fill:parent;anchors.margins:12*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:6)*root.scaleUnit
                    Style.RuledText {font.family:Style.Theme.headingFont;text:modelData.name;width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:68*root.scaleUnit;font.pixelSize:28*root.scaleUnit;font.bold:true;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.category;width:parent.width;font.pixelSize:21*root.scaleUnit;color:"#555"}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.description||"Add a description with Edit.";width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(journalMeasuredHeight/(48*root.scaleUnit)))*48*root.scaleUnit:56*root.scaleUnit;font.pixelSize:23*root.scaleUnit;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight}
                    Row {width:parent.width;spacing:10*root.scaleUnit
                        UiButton {label:"VIEW";width:140*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.detailsRequested(modelData.name,modelData.description||"",modelData.source||"","feature",root.fields(modelData),modelData.index)}
                        UiButton {label:"EDIT";width:140*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.editRequested("feature",modelData.name,root.fields(modelData),modelData.index)}
                        Style.RuledText {font.family:Style.Theme.bodyFont;visible:modelData.resourceIndex!==undefined;text:modelData.remaining+"/"+modelData.maximum;width:70*root.scaleUnit;height:60*root.scaleUnit;font.pixelSize:24*root.scaleUnit;verticalAlignment:Text.AlignVCenter}
                        UiButton {visible:modelData.resourceIndex!==undefined;label:"USE";enabled:modelData.remaining>0&&(root.game.character.genericCharacter||modelData.name!=="Magical Cunning"||root.game.character.pactUsed>0);width:100*root.scaleUnit;height:(Style.Theme.name==="journal"?48:60)*root.scaleUnit;fontSize:22*root.scaleUnit;onActivated:root.game.useResource(modelData.resourceIndex)}
                    }
                }
            }
        }
    }
    UiButton {objectName:"addProfileFeature";label:"ADD FEATURE / TRAIT";width:440*root.scaleUnit;height:(Style.Theme.name==="journal"?48:78)*root.scaleUnit;onActivated:root.editRequested("feature","New feature",root.fields({}),-1)}
}
