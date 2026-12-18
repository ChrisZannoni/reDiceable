import QtQuick
Item {
    id:root
    objectName:"damageDiceGroup"
    property var group:({dice:[],type:""})
    property bool manual:false
    property real unit:1
    width:group.dice.length*64*unit+12*unit;height:90*unit
    Rectangle {visible:!!root.group.type&&root.group.dice.length>1;x:0;y:0;width:parent.width;height:86*root.unit;color:"transparent";border.color:"#333333";border.width:root.unit;radius:4*root.unit}
    Row {x:6*root.unit;y:2*root.unit
        Repeater {model:root.group.dice
            DiceGlyph {sides:modelData.sides;value:modelData.value||0;kept:modelData.kept;manual:root.manual;unit:root.unit}
        }
    }
    Rectangle {visible:!!root.group.type;anchors.right:parent.right;y:-8*root.unit;width:27*root.unit;height:27*root.unit;color:"white"
        DamageSymbol {objectName:"damageBadge";anchors.fill:parent;damageType:root.group.type}
    }
}
