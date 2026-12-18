import QtQuick
import "style" as Style
import "style/JournalLayout.js" as JournalLayout

Rectangle {
    id: root
    property string journalShape:"auto"
    readonly property string journalFrame:!journalWord||journalNavigation||journalShape==="word"?"":journalShape!=="auto"?journalShape:/^[?+\u2212-]$/.test(label)?"oval":selected?"oval":(dark||/^(SAVE|ADD|CREATE|NEXT|PREVIOUS|BACK|FINISH|APPLY|SEARCH|SET MY LEVEL|ROLL|HURL|END BATTLE|HP |USE|EDIT|SHORT REST|LONG REST)/.test(label))?"rectangle":""
    property bool journalAlignToRules:true
    property bool journalScribble:true
    property bool journalNavigation:false
    property real journalBaseline:-1
    readonly property bool journalWord:Style.Theme.name==="journal"
    readonly property var journalPaper:journalWord?JournalLayout.paperFor(root):null
    readonly property real wordBaseline:journalBaseline>=0?journalBaseline:!journalAlignToRules?height/2-journalInk.y-journalInk.height/2:journalPaper?JournalLayout.baseline(root,journalPaper,Math.max(0,height-journalPaper.journalLineSpacing/6)):height*0.78
    FontMetrics {id:journalMetrics;font:buttonText.font}
    readonly property rect journalInk:journalWord&&journalMetrics.height>0?journalMetrics.tightBoundingRect(buttonText.text):Qt.rect(0,0,0,0)
    readonly property bool journalShortMark:/^[?+\u2212-]$/.test(label.trim())
    readonly property real journalFrameHeight:Math.max(32,journalInk.height+20,journalShortMark?journalInk.width+20:0)
    readonly property real journalFrameWidth:journalFrame==="oval"&&journalShortMark?journalFrameHeight:width
    readonly property real journalFrameTop:wordBaseline+journalInk.y-(journalFrameHeight-journalInk.height)/2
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
    Loader {objectName:"journalUnavailableScribble";active:root.visible&&root.journalWord&&root.journalScribble&&!root.enabled;anchors.left:parent.left;anchors.right:parent.right;y:root.journalFrameTop;height:root.journalFrameHeight;sourceComponent:Component {Style.Scribble {}}}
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
        text: root.loading ? "LOADING…" : root.busy ? "ROLLING…" : root.journalWord?root.label.replace(/[\u2713\u25a1]/g,"").trim():root.label
    }
    Loader {objectName:"journalWordUnderline";active:root.visible&&root.journalWord&&!root.journalFrame.length&&buttonText.text.length>0;anchors.horizontalCenter:parent.horizontalCenter;y:root.wordBaseline-1;width:root.journalNavigation&&root.selected?parent.width-20:Math.min(buttonText.paintedWidth,parent.width-14);height:root.journalNavigation&&root.selected?12:8;sourceComponent:Component {Style.SketchLine {ink:root.enabled?"#333333":"#999999";bend:root.journalNavigation&&root.selected?3:1;strong:root.selected||root.dark;doubled:root.selected;strokeWidth:root.journalNavigation&&root.selected?4.5:(root.selected||root.dark?2:1.1)}}}
    Loader {objectName:"journalDrawnFrame";active:root.visible&&root.journalFrame.length>0;anchors.horizontalCenter:parent.horizontalCenter;width:root.journalFrameWidth;y:root.journalFrameTop;height:root.journalFrameHeight;sourceComponent:Component {Style.SketchFrame {shape:root.journalFrame;ink:root.enabled?"#111111":"#888888";strokeWidth:root.selected?3.2:2.4}}}
    Loader {objectName:"buttonOutline";anchors.fill:parent;z:-0.5;active:root.visible&&root.themedOutline;sourceComponent:Component {Style.ButtonFrame {fillColor:root.buttonFill;lineColor:root.border.color;detailColor:!root.enabled?"#999999":root.inverted?Style.Theme.inverseInk:Style.Theme.ink}}}
    MouseArea {
        id: tapArea
        onPressed: if(root.acceptsTap&&root.rollFeedback)feedbackTimer.restart()
        anchors.fill: parent
        anchors.topMargin:root.journalWord?Math.min(0,root.wordBaseline-root.fontSize*1.1,root.journalFrame.length?root.journalFrameTop:0):0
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
