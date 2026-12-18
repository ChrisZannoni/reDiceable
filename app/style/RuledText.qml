import QtQuick
import "JournalLayout.js" as JournalLayout
Text {
    id:root
    readonly property var journalPaper:Theme.name==="journal"?JournalLayout.paperFor(root):null
    readonly property bool ruled:Theme.name==="journal"&&journalPaper!==null&&visible&&text!=="✓"
    readonly property real ruleStep:journalPaper?journalPaper.journalLineSpacing:48
    readonly property bool sectionHeading:ruled&&parent instanceof Column&&font.bold&&font.pixelSize>=27&&text.length>4&&text===text.toUpperCase()&&/[A-Z]/.test(text)
    height:ruled?(Math.max(1,Math.round(implicitHeight/ruleStep))+(sectionHeading?1:0))*ruleStep:implicitHeight
    width:sectionHeading&&parent?parent.width:implicitWidth
    lineHeightMode:ruled?Text.FixedHeight:Text.ProportionalHeight
    lineHeight:ruled?ruleStep:1
    transform:Translate {y:root.ruled?JournalLayout.baseline(root,root.journalPaper,root.ruleStep*(root.sectionHeading?2:1))-root.baselineOffset:0}
    Loader {active:root.visible&&root.sectionHeading;x:0;y:root.baselineOffset-root.ruleStep-4;width:root.width;height:8;sourceComponent:Component {SketchLine {ink:"#777777"}}}
}
