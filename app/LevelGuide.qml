import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"levelGuide"
    property var game
    property real scaleUnit:1
    property bool choosingClass:false
    property bool changingLevel:false
    property int pendingLevel:1
    property string pendingControl:""
    signal layoutRequested()
    onGuideChanged:Qt.callLater(function(){if(root.visible)root.layoutRequested()})
    function changeLevel(level,control){
        if(changingLevel||level===guide.target)return
        pendingLevel=level;pendingControl=control;changingLevel=true;levelDelay.start()
    }
    Timer {id:levelDelay;interval:60;onTriggered:{root.game.setGuideTargetLevel(root.pendingLevel);Qt.callLater(function(){root.changingLevel=false})}}

    readonly property var guide:game.classLevelingGuide
    signal rulesRequested(int page,string title)
    signal editCountersRequested()
    width:parent.width
    spacing:(Style.Theme.name==="journal"?0:18)*scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;objectName:"levelGuideTitle";text:"GUIDED LEVEL-UP · "+root.guide.className.toUpperCase();width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:34*root.scaleUnit;font.bold:true}
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Follow the checklist and make the changes in the editor below, Features & Traits, or Spells. Progress is saved separately for each character, class, subclass choice and level.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Row {width:parent.width;spacing:14*root.scaleUnit
        UiButton {label:"CLASS: "+root.guide.className.toUpperCase();width:510*root.scaleUnit;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.choosingClass=!root.choosingClass}
        UiButton {label:"CLASS RULES";width:300*root.scaleUnit;height:(Style.Theme.name==="journal"?48:76)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.rulesRequested(root.guide.sourcePage,root.guide.className)}
    }
    Grid {visible:root.choosingClass;width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:10)*root.scaleUnit
        Repeater {model:root.guide.classes;UiButton {label:modelData;selected:modelData===root.guide.className;width:(parent.width-24*root.scaleUnit)/3;height:(Style.Theme.name==="journal"?48:64)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.game.setGuideClass(modelData);root.choosingClass=false}}}
    }
    Style.RuledText {font.family:Style.Theme.headingFont;visible:root.guide.className!==root.guide.actualClass;text:"Reference preview only: your character is "+root.guide.actualClass+". Return to that class guide to finish leveling.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;font.bold:true}
    Row {visible:root.guide.srdSubclass.length>0;width:parent.width;spacing:12*root.scaleUnit
        UiButton {label:"MY SUBCLASS / MANUAL";selected:!root.guide.subclass.length;width:(parent.width-12*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:78)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideSubclass("")}
        UiButton {label:root.guide.srdSubclass.toUpperCase()+" (SRD)";selected:root.guide.subclass===root.guide.srdSubclass;width:(parent.width-12*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:78)*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.game.setGuideSubclass(root.guide.srdSubclass)}
    }
    UiButton {visible:root.guide.subclass.length>0;label:"SUBCLASS RULES";width:400*root.scaleUnit;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.rulesRequested(root.guide.subclassPage,root.guide.subclass)}
    Item {width:parent.width;height:(Style.Theme.name==="journal"?96:76)*root.scaleUnit
        Rectangle {anchors.fill:parent;visible:Style.Theme.name==="journal";color:Style.Theme.paper}
        Row {width:Style.Theme.name==="journal"?implicitWidth:parent.width;height:parent.height;anchors.horizontalCenter:Style.Theme.name==="journal"?parent.horizontalCenter:undefined;spacing:14*root.scaleUnit
        UiButton {journalAlignToRules:false;objectName:"previousGuideLevel";label:"PREVIOUS";loading:root.changingLevel&&root.pendingControl==="previous";enabled:!root.changingLevel&&root.guide.target>1;width:260*root.scaleUnit;height:parent.height;fontSize:25*root.scaleUnit;onActivated:root.changeLevel(root.guide.target-1,"previous")}
        Style.RuledText {journalSnap:false;font.family:Style.Theme.headingFont;text:"LEVEL "+root.guide.target;width:200*root.scaleUnit;height:parent.height;font.pixelSize:35*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
        UiButton {journalAlignToRules:false;objectName:"nextGuideLevel";label:"NEXT";loading:root.changingLevel&&root.pendingControl==="next";enabled:!root.changingLevel&&root.guide.target<20;width:220*root.scaleUnit;height:parent.height;fontSize:25*root.scaleUnit;onActivated:root.changeLevel(root.guide.target+1,"next")}
        UiButton {journalAlignToRules:false;objectName:"myNextGuideLevel";loading:root.changingLevel&&root.pendingControl==="mine";enabled:!root.changingLevel;label:"MY NEXT";width:260*root.scaleUnit;height:parent.height;fontSize:25*root.scaleUnit;onActivated:root.changeLevel(Math.min(20,root.guide.currentLevel+1),"mine")}
    }
        }
    Rectangle {width:parent.width;height:Style.Theme.name==="journal"?Math.max(1,Math.ceil(summary.implicitHeight/(48*root.scaleUnit)))*48*root.scaleUnit:summary.implicitHeight+32*root.scaleUnit;color:Style.Theme.card;border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.bodyFont;id:summary;x:16*root.scaleUnit;y:16*root.scaleUnit;width:parent.width-32*root.scaleUnit;text:root.guide.summary;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit}
    }
    UiButton {objectName:"editLevelCounters";label:"EDIT SLOT / FEATURE COUNTERS";width:620*root.scaleUnit;height:(Style.Theme.name==="journal"?48:78)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.editCountersRequested()}
    Style.RuledText {font.family:Style.Theme.headingFont;text:root.guide.steps.filter(function(s){return s.done}).length+" / "+root.guide.steps.length+" STEPS COMPLETE";font.pixelSize:29*root.scaleUnit;font.bold:true}
    Repeater {model:root.guide.steps.length
        Rectangle {property var stepData:root.guide.steps[index]||({});objectName:"levelGuideStep";Style.JournalCardRule {unit:root.scaleUnit}
            width:root.width;height:Style.Theme.name==="journal"?Math.ceil((stepBody.implicitHeight+28*root.scaleUnit)/(48*root.scaleUnit))*48*root.scaleUnit:stepBody.implicitHeight+28*root.scaleUnit;color:Style.Theme.name==="journal"?"transparent":stepData.done?Style.Theme.tileFor("#ECECE7"):"white";border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
            Column {id:stepBody;x:14*root.scaleUnit;y:Style.Theme.name==="journal"?0:14*root.scaleUnit;width:parent.width-28*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:14)*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:(index+1)+". "+(stepData.title||"");width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:29*root.scaleUnit;font.bold:true}
                Style.RuledText {font.family:Style.Theme.bodyFont;objectName:"levelStepInstructions";text:stepData.body||"";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
                UiButton {objectName:"markLevelStep";journalShape:"word";property string stepId:stepData.id||"";label:stepData.done?(Style.Theme.name==="journal"?"DONE":"✓ DONE"):"MARK DONE";selected:stepData.done;width:300*root.scaleUnit;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideStepDone(root.guide.target,stepData.id,!stepData.done)
                    Style.JournalCheck {objectName:"levelStepCheckbox";visible:Style.Theme.name==="journal";checked:stepData.done||false;width:32*root.scaleUnit;height:width;x:(parent.width-parent.journalInk.width)/2-width-12*root.scaleUnit;y:parent.wordBaseline+parent.journalInk.y+parent.journalInk.height/2-height/2}
                }
            }
        }
    }
    Row {width:parent.width;spacing:18*root.scaleUnit
        UiButton {label:"CLEAR CHECKLIST";width:390*root.scaleUnit;height:(Style.Theme.name==="journal"?48:82)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.resetGuideSteps(root.guide.target)}
        UiButton {objectName:"finishGuideLevel";label:"SET MY LEVEL TO "+root.guide.target;dark:true;enabled:root.guide.canFinish;width:560*root.scaleUnit;height:(Style.Theme.name==="journal"?48:82)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.game.finishGuidedLevel(root.guide.target)}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Finish changes only your level number. This guide uses the SRD 5.2.1 single-class tables; other subclasses and multiclass combinations require their own rules. At level 20 you can browse the guide but cannot advance beyond 20.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:23*root.scaleUnit;color:"#555"}
}
