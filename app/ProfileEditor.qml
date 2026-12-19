import QtQuick
import "style" as Style
Style.JournalPage {
    id:root
    objectName:"profileEditor"
    visible:false;color:Style.Theme.paperFor("#F7F7F2")
    property var game
    property real scaleUnit:1
    property string section:""
    property string caption:"Edit"
    property int featureIndex:-1
    property var fields:[]
    property string error:""
    signal refreshRequested()
    signal notebookRenameRequested(string notebookName)
    function openEditor(kind,title,list,index){section=kind;caption=title;fields=list;featureIndex=index===undefined?-1:index;error="";visible=true;pages.contentY=0;refreshRequested()}
    function close(){Qt.inputMethod.hide();root.forceActiveFocus();visible=false;fields=[];refreshRequested()}
    function values(){var data={};for(var i=0;i<fieldRepeater.count;i++)data[fields[i].key]=fieldRepeater.itemAt(i).value;return data}
    Row {id:header;x:16*root.scaleUnit;y:(Style.Theme.name==="journal"?0:12)*root.scaleUnit;width:parent.width-32*root.scaleUnit;height:(Style.Theme.name==="journal"?96:80)*root.scaleUnit;spacing:16*root.scaleUnit
        UiButton {objectName:"profileEditorBack";journalAlignToRules:false;label:"BACK";width:180*root.scaleUnit;height:parent.height;onActivated:root.close()}
        Style.RuledText {journalSnap:false;font.family:Style.Theme.headingFont;text:root.caption;width:parent.width-416*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;elide:Text.ElideRight;font.pixelSize:34*root.scaleUnit;font.bold:true}
        UiButton {objectName:"profileEditorSave";journalAlignToRules:false;label:"SAVE";dark:true;width:204*root.scaleUnit;height:parent.height;onActivated:{
            var data=root.values(),renamed=root.section==="identity"&&String(data.name||"").trim()!==String(root.game.character.name||"").trim(),ok=root.section==="feature"?root.game.saveFeatureRecord(root.featureIndex,JSON.stringify(data)):root.section==="resources"?root.game.saveLevelResources(JSON.stringify(data)):root.game.saveProfileSection(root.section,JSON.stringify(data))
            if(ok){var notebookName=root.game.nativeNotebookName;root.close();if(renamed)root.notebookRenameRequested(notebookName)}else root.error=root.game.lastAction.message||"Please check these fields."
        }}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;id:errorText;x:20*root.scaleUnit;anchors.top:header.bottom;width:parent.width-40*root.scaleUnit;height:root.error.length?64*root.scaleUnit:0;text:root.error;font.pixelSize:26*root.scaleUnit;wrapMode:Text.WordWrap}
    PagedView {id:pages;objectName:"profileEditorViewport";showControls:root.section!=="identity";anchors{top:errorText.bottom;left:parent.left;right:parent.right;bottom:parent.bottom;margins:20*root.scaleUnit;topMargin:Style.Theme.name==="journal"?0:20*root.scaleUnit}
        contentWidth:width;contentHeight:form.implicitHeight+24*root.scaleUnit;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
        Column {id:form;width:pages.width;spacing:(Style.Theme.name==="journal"?0:18)*root.scaleUnit
            Repeater {id:fieldRepeater;model:root.fields
                ProfileField {objectName:"profileEditField";property string fieldKey:modelData.key;topGap:Style.Theme.name==="journal"&&root.section==="identity"&&fieldKey==="species"?48*root.scaleUnit:0;width:form.width;caption:modelData.label;multiline:!!modelData.multiline;scaleUnit:root.scaleUnit;value:String(modelData.value===undefined?"":modelData.value)}
            }
            UiButton {objectName:"profileFeatureRemove";visible:root.section==="feature"&&root.featureIndex>=0;label:"REMOVE FEATURE";width:360*root.scaleUnit;height:76*root.scaleUnit;onActivated:{root.game.removeFeature(root.featureIndex);root.close()}}
        }
    }
}
