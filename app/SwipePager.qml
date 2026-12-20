import QtQuick
DragHandler {
    id:gesture
    target:null
    // Child MouseAreas can receive a finger drag as synthesized mouse events.
    property bool mouseEnabled:true
    acceptedDevices:PointerDevice.TouchScreen|PointerDevice.TouchPad|(mouseEnabled?PointerDevice.Mouse:0)
    grabPermissions:PointerHandler.CanTakeOverFromItems|PointerHandler.CanTakeOverFromHandlersOfDifferentType|PointerHandler.ApprovesTakeOverByAnything
    dragThreshold:40
    property real minimumDistance:65
    property real distanceX:0
    property real distanceY:0
    signal swiped(int direction,bool horizontal)
    onActiveChanged:{
        if(active){distanceX=0;distanceY=0}
        else if(Math.max(Math.abs(distanceX),Math.abs(distanceY))>=minimumDistance){
            var horizontal=Math.abs(distanceX)>Math.abs(distanceY)
            swiped((horizontal?distanceX:distanceY)<0?1:-1,horizontal)
        }
    }
    onActiveTranslationChanged:if(active){distanceX=activeTranslation.x;distanceY=activeTranslation.y}
}
