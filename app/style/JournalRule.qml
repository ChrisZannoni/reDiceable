import QtQuick
import "JournalLayout.js" as JournalLayout
Item {
    id:rule
    property color ink:"#777777"
    property bool strong:false
    property real ruleStep:48
    readonly property var paper:JournalLayout.paperFor(rule)
    height:ruleStep
    SketchLine {x:0;y:(rule.paper?JournalLayout.baseline(rule,rule.paper,rule.height-rule.ruleStep/6):rule.height-rule.ruleStep/6)-4;width:rule.width;height:8;ink:rule.ink;strong:rule.strong}
}
