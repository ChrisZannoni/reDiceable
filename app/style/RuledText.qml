import QtQuick
import "JournalLayout.js" as JournalLayout
Text {
    id:root
    property bool journalSnap:true
    readonly property var journalPaper:Theme.name==="journal"?JournalLayout.paperFor(root):null
    readonly property bool ruled:Theme.name==="journal"&&journalSnap&&journalPaper!==null&&visible&&text!=="✓"
    readonly property real ruleStep:journalPaper?journalPaper.journalLineSpacing:48
    property bool journalSectionGap:false
    readonly property bool sectionHeading:ruled&&parent instanceof Column&&font.bold&&font.pixelSize>=27&&text.length>4&&text===text.toUpperCase()&&/[A-Z]/.test(text)
    readonly property bool rowSectionHeading:ruled&&parent instanceof Row&&font.bold&&font.pixelSize>=27&&text.length>4&&text===text.toUpperCase()&&/[A-Z]/.test(text)
    height:ruled?(text.length?(Math.max(1,Math.round(implicitHeight/ruleStep))+(sectionHeading&&journalSectionGap?1:0))*ruleStep:0):implicitHeight
    width:sectionHeading&&parent?parent.width:implicitWidth
    lineHeightMode:ruled?Text.FixedHeight:Text.ProportionalHeight
    lineHeight:ruled?ruleStep:1
    readonly property real journalTranslation:root.ruled?JournalLayout.baseline(root,root.journalPaper,root.ruleStep*(root.sectionHeading&&root.journalSectionGap?2:1))-root.baselineOffset:0
    transform:Translate {y:root.journalTranslation}
    Loader {active:root.visible&&(root.sectionHeading||root.rowSectionHeading);x:0;y:root.rowSectionHeading?-8:root.baselineOffset-root.ruleStep-4;width:root.rowSectionHeading?root.parent.width:root.width;height:8;sourceComponent:Component {SketchLine {ink:"#777777"}}}
}
