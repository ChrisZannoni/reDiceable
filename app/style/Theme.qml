pragma Singleton
import QtQuick
QtObject {
    id:root
    property string name:"classic"
    property bool journalFontsRequested:false
    onNameChanged:if(name==="journal")journalFontsRequested=true
    readonly property FontLoader journalRegular:FontLoader {source:root.journalFontsRequested?Qt.resolvedUrl("../fonts/kalam/Kalam-Regular.ttf"):""}
    readonly property FontLoader journalBold:FontLoader {source:root.journalFontsRequested?Qt.resolvedUrl("../fonts/kalam/Kalam-Bold.ttf"):""}
    readonly property string handwritingFont:journalRegular.status===FontLoader.Ready&&journalBold.status===FontLoader.Ready?journalRegular.name:serifFont
    readonly property var families:Qt.fontFamilies()
    readonly property string systemFont:Qt.application.font.family
    readonly property string bodyFont:name==="journal"?handwritingFont:systemFont
    readonly property string serifFont:families.indexOf("EB Garamond")>=0?"EB Garamond":families.indexOf("DejaVu Serif")>=0?"DejaVu Serif":systemFont
    readonly property string monoFont:families.indexOf("Noto Sans Mono")>=0?"Noto Sans Mono":families.indexOf("DejaVu Sans Mono")>=0?"DejaVu Sans Mono":systemFont
    readonly property string headingFont:name==="journal"?handwritingFont:name==="medieval"?serifFont:name==="arcane"?monoFont:bodyFont
    readonly property string buttonFont:name==="journal"?handwritingFont:systemFont
    readonly property color ink:"#171717"
    readonly property color inverseInk:"white"
    readonly property color card:name==="journal"?"transparent":"white"
    readonly property color paper:name==="minimal"||name==="sheet"?"white":name==="medieval"?"#F3F3F3":name==="arcane"?"#F7F7F7":name==="journal"?"#FCFCF6":"#F7F7F2"
    function paperFor(original){return name==="classic"?original:paper}
    function tileFor(original){return name==="classic"?original:name==="journal"?"transparent":name==="minimal"?"white":name==="arcane"?"#ECECEC":"#E9E9E9"}
    function radius(original){return name==="classic"?original:name==="medieval"||name==="sheet"?Math.min(original,2):name==="minimal"||name==="journal"?0:Math.min(original,4)}
    function lineWidth(original){return name==="journal"?0:name==="minimal"?Math.min(original,1):name==="medieval"?Math.max(original,3):original}
}
