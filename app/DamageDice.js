.pragma library
function groups(dice) {
    var result=[]
    for(var i=0;i<(dice||[]).length;i++) {
        var die=dice[i],last=result.length?result[result.length-1]:null
        if(last && die.damageType && last.type===die.damageType && last.key===die.damageGroup)last.dice.push(die)
        else result.push({type:die.damageType||"",key:die.damageGroup,dice:[die]})
    }
    return result
}

function preview(dice,width,unit) {
    var all=groups(dice),out=[],used=0
    for(var i=0;i<all.length;i++) {
        var g=all[i],space=(g.dice.length*64+12+(i?18:0))*unit
        if(used+space+(i<all.length-1?44*unit:0)>width) {
            var count=0;for(var j=i;j<all.length;j++)count+=all[j].dice.length
            out.push({overflow:count,dice:[],type:""});break
        }
        out.push(g);used+=space
    }
    return out
}
