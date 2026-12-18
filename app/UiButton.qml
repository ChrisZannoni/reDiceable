import QtQuick
import "style" as Style
import "style/JournalLayout.js" as JournalLayout

Rectangle {
    id: root
    property bool journalNavigation:false
    property real journalBaseline:-1
    readonly property bool journalWord:Style.Theme.name==="journal"
    readonly property var journalPaper:journalWord?JournalLayout.paperFor(root):null
    readonly property real wordBaseline:journalBaseline>=0?journalBaseline:journalPaper?JournalLayout.baseline(root,journalPaper,Math.max(0,height-journalPaper.journalLineSpacing/6)):height*0.78
    property string label: "Button"
    property bool dark: false
    property bool selected: false
    property real fontSize: 29
    property bool rollFeedback: false
    property bool loading:false
    property bool acceptsTap:true
    readonly property bool busy: rollFeedback && feedbackTimer.running
    readonly property bool pressedFeedback: root.acceptsTap && (tapArea.pressed || busy)
    readonly property bool inverted: Style.Theme.name==="journal"?false:(dark || selected) !== pressedFeedback
    Timer { id: feedbackTimer; interval: 240 }
    signal activated()
    implicitWidth: 200
    implicitHeight: 75
    readonly property bool themedOutline:Style.Theme.name!=="classic"&&Style.Theme.name!=="minimal"&&Style.Theme.name!=="journal"
    readonly property color buttonFill: journalWord?(pressedFeedback?"#E4E4DF":"transparent"):!root.enabled ? (Style.Theme.name==="minimal"?"white":"#D5D5D5") : root.inverted ? "#171717" : "#FFFFFF"
    color:themedOutline?"transparent":buttonFill
    border.color: root.enabled ? "#222222" : "#999999"
    border.width:themedOutline||Style.Theme.name==="minimal"||journalWord?0:Style.Theme.lineWidth(2)
    radius:Style.Theme.radius(9)
    Text {objectName:"buttonLabel";font.family:Style.Theme.buttonFont;
        id:buttonText
        anchors.horizontalCenter: parent.horizontalCenter
        y:root.journalWord?root.wordBaseline-baselineOffset:(parent.height-height)/2
        width: parent.width - 14
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: !root.enabled ? "#777777" : root.journalWord?"#171717":root.inverted ? "#FFFFFF" : "#171717"
        font.pixelSize: root.fontSize
        font.bold: true
        text: root.loading ? "LOADING…" : root.busy ? "ROLLING…" : root.label
    }
    Loader {objectName:"journalWordUnderline";active:root.visible&&root.journalWord&&buttonText.text.length>0;anchors.horizontalCenter:parent.horizontalCenter;y:root.wordBaseline-1;width:root.journalNavigation&&root.selected?parent.width-20:Math.min(buttonText.paintedWidth,parent.width-14);height:8;sourceComponent:Component {Style.SketchLine {ink:root.enabled?"#333333":"#999999";strong:root.selected||root.dark;doubled:root.selected;strokeWidth:root.journalNavigation&&root.selected?4.5:(root.selected||root.dark?2:1.1)}}}
    Loader {objectName:"buttonOutline";anchors.fill:parent;z:-0.5;active:root.visible&&root.themedOutline;sourceComponent:Component {Style.ButtonFrame {fillColor:root.buttonFill;lineColor:root.border.color;detailColor:!root.enabled?"#999999":root.inverted?Style.Theme.inverseInk:Style.Theme.ink}}}
    MouseArea {
        id: tapArea
        onPressed: if(root.acceptsTap&&root.rollFeedback)feedbackTimer.restart()
        anchors.fill: parent
        anchors.topMargin:root.journalWord?Math.min(0,root.wordBaseline-root.fontSize*1.1):0
        enabled: root.enabled&&!root.loading
        onClicked: {
            if(!root.acceptsTap)return
            var owner=root.parent
            while(owner&&typeof owner.beginButtonAction!=="function")owner=owner.parent
            if(owner)owner.beginButtonAction(root)
            if(root.rollFeedback)feedbackTimer.restart()
            root.forceActiveFocus();Qt.inputMethod.hide();root.activated()
            if(owner)owner.endButtonAction(root)
        }
    }
}
