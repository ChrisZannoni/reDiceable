import QtQuick
import "style" as Style
Rectangle {
    id:root
    objectName:"profileDetails"
    visible:false;color:Style.Theme.paperFor("#F7F7F2")
    property real scaleUnit:1
    property string caption:""
    property string sourceText:""
    property string detail:""
    property var editFields:[]
    property string section:""
    property int featureIndex:-1
    signal editRequested(string kind,string title,var fields,int index)
    signal refreshRequested()
    function chunks(text){var out=[],paragraphs=String(text||"Not specified").split(/\n\s*\n/);for(var p=0;p<paragraphs.length;p++){var words=paragraphs[p].split(/\s+/),block="";for(var w=0;w<words.length;w++){if(block.length+words[w].length>550){out.push(block);block=""}block+=(block.length?" ":"")+words[w]}if(block.length)out.push(block)}return out}
    function show(title,body,source,kind,fields,index){caption=title;detail=body;sourceText=source||"";section=kind;editFields=fields;featureIndex=index===undefined?-1:index;visible=true;pages.contentY=0;refreshRequested()}
    Row {id:header;x:16*root.scaleUnit;y:12*root.scaleUnit;width:parent.width-32*root.scaleUnit;height:80*root.scaleUnit;spacing:16*root.scaleUnit
        UiButton {label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:{root.visible=false;root.refreshRequested()}}
        Style.RuledText {font.family:Style.Theme.headingFont;text:root.caption;width:parent.width-416*root.scaleUnit;height:parent.height;font.pixelSize:34*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight}
        UiButton {label:"EDIT";width:204*root.scaleUnit;height:parent.height;onActivated:{root.visible=false;root.editRequested(root.section,root.caption,root.editFields,root.featureIndex)}}
    }
    PagedView {id:pages;anchors{top:header.bottom;bottom:parent.bottom;left:parent.left;right:parent.right;margins:24*root.scaleUnit} contentWidth:width;contentHeight:body.implicitHeight+24*root.scaleUnit;onPageTurned:root.refreshRequested()
        Column {id:body;width:pages.width;spacing:(Style.Theme.name==="journal"?0:24)*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.bodyFont;visible:root.sourceText.length>0;text:root.sourceText;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*root.scaleUnit;color:"#555"}
            Repeater {model:root.chunks(root.detail);Style.RuledText {font.family:Style.Theme.bodyFont;width:body.width;text:modelData;wrapMode:Text.WordWrap;font.pixelSize:30*root.scaleUnit}}
        }
    }
}
