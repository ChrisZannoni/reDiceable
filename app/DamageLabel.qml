import QtQuick
import "style" as Style
Style.RuledText {
    id:root
    readonly property var damageTypes: {
        var found=text.match(/\b(acid|bludgeoning|cold|fire|force|lightning|necrotic|piercing|poison|psychic|radiant|slashing|thunder)\b/gi)||[]
        return found.filter(function(t,i,a){return a.map(function(v){return v.toLowerCase()}).indexOf(t.toLowerCase())===i})
    }
    leftPadding:damageTypes.length*(font.pixelSize+5)
    Row {anchors.left:parent.left;anchors.verticalCenter:parent.verticalCenter;spacing:5
        Repeater {model:root.damageTypes
            DamageSymbol {damageType:modelData;width:root.font.pixelSize;height:width}
        }
    }
}
