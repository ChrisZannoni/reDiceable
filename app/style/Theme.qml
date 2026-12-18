pragma Singleton
import QtQuick
QtObject {
    id:root
    property string name:"classic"
    readonly property var families:Qt.fontFamilies()
    readonly property string bodyFont:Qt.application.font.family
    readonly property string serifFont:families.indexOf("EB Garamond")>=0?"EB Garamond":families.indexOf("DejaVu Serif")>=0?"DejaVu Serif":bodyFont
    readonly property string monoFont:families.indexOf("Noto Sans Mono")>=0?"Noto Sans Mono":families.indexOf("DejaVu Sans Mono")>=0?"DejaVu Sans Mono":bodyFont
    readonly property string headingFont:name==="medieval"||name==="journal"?serifFont:name==="arcane"?monoFont:bodyFont
    readonly property string buttonFont:bodyFont
    readonly property color ink:"#171717"
    readonly property color inverseInk:"white"
    readonly property color card:"white"
    readonly property color paper:name==="minimal"?"white":name==="medieval"?"#F3F3F3":name==="arcane"?"#F7F7F7":name==="journal"?"#FCFCFC":"#F7F7F2"
    function paperFor(original){return name==="classic"?original:paper}
    function tileFor(original){return name==="classic"?original:name==="minimal"||name==="journal"?"white":name==="arcane"?"#ECECEC":"#E9E9E9"}
    function radius(original){return name==="classic"?original:name==="medieval"?Math.min(original,2):name==="minimal"||name==="journal"?0:Math.min(original,4)}
    function lineWidth(original){return name==="minimal"||name==="journal"?Math.min(original,1):name==="medieval"?Math.max(original,3):original}
}
