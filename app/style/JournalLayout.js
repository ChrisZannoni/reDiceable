.pragma library
function paperFor(item){if(!item)return null;var p=item.parent;while(p){if(typeof p.journalLineSpacing==="number")return p;p=p.parent}return null}
function logicalTop(item,paper){if(!paper||!item)return 0;var p=item,y=0;while(p&&p!==paper){y+=p.y;p=p.parent}return y+(typeof paper.contentY==="number"?paper.contentY:0)}
function baseline(item,paper,space){if(!item)return 0;if(!paper)return item.height*0.78;var top=logicalTop(item,paper),step=paper.journalLineSpacing,origin=paper.journalGridOrigin;return origin+Math.floor((top+space-origin+0.01)/step)*step-top}
