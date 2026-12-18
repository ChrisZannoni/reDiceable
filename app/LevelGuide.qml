import QtQuick
import "style" as Style
Column {
    id:root
    objectName:"levelGuide"
    property var game
    property real scaleUnit:1
    property bool choosingClass:false
    readonly property var guide:game.classLevelingGuide
    signal rulesRequested(int page,string title)
    signal editCountersRequested()
    width:parent.width
    spacing:18*scaleUnit
    Style.RuledText {font.family:Style.Theme.headingFont;objectName:"levelGuideTitle";text:"GUIDED LEVEL-UP · "+root.guide.className.toUpperCase();width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:34*root.scaleUnit;font.bold:true}
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Follow the checklist and make the changes in the editor below, Features & Traits, or Spells. Progress is saved separately for each character, class, subclass choice and level.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Row {width:parent.width;spacing:14*root.scaleUnit
        UiButton {label:"CLASS: "+root.guide.className.toUpperCase();width:510*root.scaleUnit;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.choosingClass=!root.choosingClass}
        UiButton {label:"CLASS RULES";width:300*root.scaleUnit;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.rulesRequested(root.guide.sourcePage,root.guide.className)}
    }
    Grid {visible:root.choosingClass;width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:10*root.scaleUnit
        Repeater {model:root.guide.classes;UiButton {label:modelData;selected:modelData===root.guide.className;width:(parent.width-24*root.scaleUnit)/3;height:64*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:{root.game.setGuideClass(modelData);root.choosingClass=false}}}
    }
    Style.RuledText {font.family:Style.Theme.headingFont;visible:root.guide.className!==root.guide.actualClass;text:"Reference preview only: your character is "+root.guide.actualClass+". Return to that class guide to finish leveling.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;font.bold:true}
    Row {visible:root.guide.srdSubclass.length>0;width:parent.width;spacing:12*root.scaleUnit
        UiButton {label:"MY SUBCLASS / MANUAL";selected:!root.guide.subclass.length;width:(parent.width-12*root.scaleUnit)/2;height:78*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideSubclass("")}
        UiButton {label:root.guide.srdSubclass.toUpperCase()+" (SRD)";selected:root.guide.subclass===root.guide.srdSubclass;width:(parent.width-12*root.scaleUnit)/2;height:78*root.scaleUnit;fontSize:23*root.scaleUnit;onActivated:root.game.setGuideSubclass(root.guide.srdSubclass)}
    }
    UiButton {visible:root.guide.subclass.length>0;label:"SUBCLASS RULES";width:400*root.scaleUnit;height:72*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.rulesRequested(root.guide.subclassPage,root.guide.subclass)}
    Row {width:parent.width;spacing:14*root.scaleUnit
        UiButton {objectName:"previousGuideLevel";label:"PREVIOUS";enabled:root.guide.target>1;width:260*root.scaleUnit;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideTargetLevel(root.guide.target-1)}
        Style.RuledText {font.family:Style.Theme.headingFont;text:"LEVEL "+root.guide.target;width:200*root.scaleUnit;height:76*root.scaleUnit;font.pixelSize:35*root.scaleUnit;font.bold:true;verticalAlignment:Text.AlignVCenter}
        UiButton {objectName:"nextGuideLevel";label:"NEXT";enabled:root.guide.target<20;width:220*root.scaleUnit;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideTargetLevel(root.guide.target+1)}
        UiButton {objectName:"myNextGuideLevel";label:"MY NEXT";width:260*root.scaleUnit;height:76*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideTargetLevel(Math.min(20,root.guide.currentLevel+1))}
    }
    Rectangle {width:parent.width;height:summary.implicitHeight+32*root.scaleUnit;color:"white";border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
        Style.RuledText {font.family:Style.Theme.bodyFont;id:summary;x:16*root.scaleUnit;y:16*root.scaleUnit;width:parent.width-32*root.scaleUnit;text:root.guide.summary;wrapMode:Text.WordWrap;font.pixelSize:27*root.scaleUnit}
    }
    UiButton {objectName:"editLevelCounters";label:"EDIT SLOT / FEATURE COUNTERS";width:620*root.scaleUnit;height:78*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.editCountersRequested()}
    Style.RuledText {font.family:Style.Theme.headingFont;text:root.guide.steps.filter(function(s){return s.done}).length+" / "+root.guide.steps.length+" STEPS COMPLETE";font.pixelSize:29*root.scaleUnit;font.bold:true}
    Repeater {model:root.guide.steps
        Rectangle {objectName:"levelGuideStep";width:root.width;height:stepBody.implicitHeight+28*root.scaleUnit;color:modelData.done?Style.Theme.tileFor("#ECECE7"):"white";border.color:"#333";border.width:Style.Theme.lineWidth(2);radius:Style.Theme.radius(8)*root.scaleUnit
            Column {id:stepBody;x:14*root.scaleUnit;y:14*root.scaleUnit;width:parent.width-28*root.scaleUnit;spacing:14*root.scaleUnit
                Style.RuledText {font.family:Style.Theme.headingFont;text:(index+1)+". "+modelData.title;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:29*root.scaleUnit;font.bold:true}
                Style.RuledText {font.family:Style.Theme.bodyFont;text:modelData.body;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
                UiButton {objectName:"markLevelStep";property string stepId:modelData.id;label:modelData.done?"✓ DONE":"MARK DONE";selected:modelData.done;width:300*root.scaleUnit;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.setGuideStepDone(root.guide.target,modelData.id,!modelData.done)}
            }
        }
    }
    Row {width:parent.width;spacing:18*root.scaleUnit
        UiButton {label:"CLEAR CHECKLIST";width:390*root.scaleUnit;height:82*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.game.resetGuideSteps(root.guide.target)}
        UiButton {objectName:"finishGuideLevel";label:"SET MY LEVEL TO "+root.guide.target;dark:true;enabled:root.guide.canFinish;width:560*root.scaleUnit;height:82*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.game.finishGuidedLevel(root.guide.target)}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Finish changes only your level number. This guide uses the SRD 5.2.1 single-class tables; other subclasses and multiclass combinations require their own rules. At level 20 you can browse the guide but cannot advance beyond 20.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:23*root.scaleUnit;color:"#555"}
}
