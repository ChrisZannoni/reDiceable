.pragma library
function sections(height, limit, breaks) {
    var result=[], start=0
    limit=Math.max(1,limit)
    while(start<height-0.5) {
        var end=Math.min(height,start+limit)
        if(end<height) {
            var safe=start
            for(var i=0;i<breaks.length;i++)if(breaks[i]>start+limit*.55 && breaks[i]<=end)safe=breaks[i]
            if(safe>start)end=safe
        }
        result.push({start:start,height:end-start})
        start=end
    }
    return result.length?result:[{start:0,height:height}]
}
