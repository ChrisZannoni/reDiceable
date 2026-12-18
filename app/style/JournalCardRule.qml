import QtQuick
JournalRule {
    objectName:"journalCardSeparator"
    visible:Theme.name==="journal"
    anchors.bottom:parent.bottom
    width:parent.width
    ruleStep:48*unit
    property real unit:1
    ink:"#555555";strong:true
}
