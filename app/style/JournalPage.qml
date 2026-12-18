import QtQuick
Rectangle {
    id:page
    property real journalLineSpacing:Math.max(1,48*width/1404)
    property real journalGridOrigin:-8*width/1404
    Loader {anchors.fill:parent;active:Theme.name==="journal";sourceComponent:Component {PaperBackground {edge:false;lineSpacing:page.journalLineSpacing;lineOffset:-page.journalGridOrigin}}}
}
