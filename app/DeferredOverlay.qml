import QtQuick

Item {
    id:root
    property url viewSource
    property string loadingTitle:"screen"
    property var viewProperties:({})
    property var coordinator:null
    property var operations:[]
    property bool loading:false
    property bool deferReadyOperations:false
    readonly property var item:loader.item
    readonly property var host:item&&item.host!==undefined?item.host:parkedHost
    readonly property var draft:item&&item.draft!==undefined?item.draft:({})
    readonly property bool ready:loader.status===Loader.Ready
    function perform(method,args,after){
        visible=true
        if(ready&&!deferReadyOperations){var result=item[method].apply(item,args);if(after)after(item);return result}
        operations=operations.concat([{method:method,args:args,after:after}])
        if(!loading){loading=true;if(coordinator)coordinator.beginLoading(root,loadingTitle);paintDelay.restart()}
    }
    function applyPending(){
        var pending=operations;operations=[]
        for(var i=0;i<pending.length;i++){
            var operation=pending[i]
            item[operation.method].apply(item,operation.args)
            if(operation.after)operation.after(item)
        }
        settleDelay.restart()
    }
    function open(){return perform("open",Array.prototype.slice.call(arguments),null)}
    function show(){return perform("show",Array.prototype.slice.call(arguments),null)}
    function openEditor(){return perform("openEditor",Array.prototype.slice.call(arguments),null)}
    function addCatalog(){return perform("addCatalog",Array.prototype.slice.call(arguments),null)}
    function addCounters(){return perform("addCounters",Array.prototype.slice.call(arguments),null)}
    function assignSpellGroup(){return perform("assignSpellGroup",Array.prototype.slice.call(arguments),null)}
    function groupIds(bucket){return item?item.groupIds(bucket):[]}
    function close(){
        paintDelay.stop();settleDelay.stop();operations=[]
        if(loading){if(!ready)loader.active=false;loading=false;if(coordinator)coordinator.finishLoading(root)}
        if(item){if(typeof item.close==="function")item.close();else item.visible=false}
    }
    onVisibleChanged:if(!visible)close()
    Item {id:parkedHost;visible:false;width:root.width}
    Timer {id:paintDelay;interval:160;onTriggered:{if(root.coordinator&&root.coordinator.navigationBusy){restart();return}if(root.ready){root.applyPending();return}loader.setSource(root.viewSource,root.viewProperties);loader.active=true}}
    Timer {id:settleDelay;interval:24;onTriggered:{root.loading=false;if(root.coordinator)root.coordinator.finishLoading(root)}}
    Loader {
        id:loader;objectName:root.objectName+"Content";anchors.fill:parent;active:false;asynchronous:true;focus:true
        onLoaded:root.applyPending()
        onStatusChanged:if(status===Loader.Error){
            root.operations=[];root.loading=false
            if(root.coordinator)root.coordinator.loadingFailed(root,"Unable to open "+root.loadingTitle+". Please try again.")
            active=false
        }
    }
}
