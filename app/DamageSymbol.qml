import QtQuick
// Monochrome vector marks remain legible on both e-ink models.
Canvas {
    id:root
    property string damageType:""
    readonly property string kind:(damageType.toLowerCase().match(/\b(acid|bludgeoning|cold|fire|force|lightning|necrotic|piercing|poison|psychic|radiant|slashing|thunder)\b/)||[damageType.trim().toLowerCase()])[0]
    width:26;height:26
    onKindChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    onPaint:{
        var c=getContext("2d");c.reset();c.scale(width/28,height/28);c.strokeStyle="#111111";c.fillStyle="#111111";c.lineWidth=2;c.lineCap="round";c.lineJoin="round"
        function line(x,y,a,b){c.beginPath();c.moveTo(x,y);c.lineTo(a,b);c.stroke()}
        function circle(x,y,r){c.beginPath();c.arc(x,y,r,0,Math.PI*2);c.stroke()}
        if(kind==="cold") {for(var i=0;i<6;i++){c.save();c.translate(14,14);c.rotate(i*Math.PI/3);line(0,0,0,-11);line(0,-6,-3,-9);line(0,-6,3,-9);c.restore()}}
        else if(kind==="slashing"){line(5,23,20,4);line(11,24,25,6);line(3,17,9,22)}
        else if(kind==="piercing"){line(5,24,23,5);line(13,6,23,5);line(23,5,22,15)}
        else if(kind==="bludgeoning"){line(7,24,17,12);c.strokeRect(12,4,12,8)}
        else if(kind==="lightning"){c.beginPath();c.moveTo(17,2);c.lineTo(6,16);c.lineTo(14,16);c.lineTo(11,26);c.lineTo(23,11);c.lineTo(15,11);c.closePath();c.stroke()}
        else if(kind==="fire"){c.beginPath();c.moveTo(14,2);c.bezierCurveTo(24,14,26,23,15,25);c.bezierCurveTo(2,25,2,15,8,11);c.lineTo(10,17);c.closePath();c.stroke();line(14,24,15,16)}
        else if(kind==="acid"||kind==="poison"){c.beginPath();c.moveTo(14,2);c.bezierCurveTo(9,10,3,16,7,22);c.bezierCurveTo(12,28,24,25,22,17);c.closePath();c.stroke();if(kind==="poison"){line(10,16,18,22);line(18,16,10,22)}else line(11,19,17,19)}
        else if(kind==="radiant"){circle(14,14,5);for(var j=0;j<8;j++){var a=j*Math.PI/4;line(14+8*Math.cos(a),14+8*Math.sin(a),14+12*Math.cos(a),14+12*Math.sin(a))}}
        else if(kind==="necrotic"){circle(14,11,8);circle(11,10,1);circle(17,10,1);line(10,19,10,24);line(18,19,18,24);line(10,24,18,24)}
        else if(kind==="psychic"){c.beginPath();c.moveTo(2,14);c.bezierCurveTo(10,4,18,4,26,14);c.bezierCurveTo(18,24,10,24,2,14);c.stroke();circle(14,14,4)}
        else if(kind==="thunder"){for(var k=0;k<3;k++){c.beginPath();c.arc(4,14,6+k*6,-1.1,1.1);c.stroke()}}
        else if(kind==="force"){c.beginPath();c.moveTo(14,2);c.lineTo(25,14);c.lineTo(14,26);c.lineTo(3,14);c.closePath();c.stroke();line(8,14,20,14);line(14,8,14,20)}
        else {circle(14,14,10);line(14,8,14,15);circle(14,20,0.8)}
    }
}
