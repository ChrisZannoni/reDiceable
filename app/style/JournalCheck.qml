import QtQuick
Item {
 id:root
 property bool checked:false
 width:32;height:32
 SketchFrame {anchors.fill:parent;strokeWidth:2}
 Canvas {id:mark;anchors.fill:parent;onAvailableChanged:if(available)requestPaint();onVisibleChanged:if(visible)requestPaint();onWidthChanged:requestPaint();onHeightChanged:requestPaint()
  Connections {target:root;function onCheckedChanged(){mark.requestPaint()}}
  onPaint:{if(!available)return;var c=getContext("2d");c.reset();c.clearRect(0,0,width,height);if(!root.checked)return;c.strokeStyle="#111111";c.lineWidth=2.6;c.lineCap="round";c.beginPath();c.moveTo(width*.2,height*.53);c.lineTo(width*.43,height*.75);c.lineTo(width*.84,height*.22);c.stroke()}
 }
}
