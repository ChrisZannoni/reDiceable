import QtQuick
Item {
    id:rule
    property color ink:"#777777"
    property bool strong:false
    property real ruleStep:48
    height:ruleStep
    SketchLine {x:0;y:rule.height-rule.ruleStep/6-4;width:rule.width;height:8;ink:rule.ink;strong:rule.strong}
}
