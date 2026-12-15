import QtQuick
Rectangle {
    id:root
    objectName:"characterCreator"
    visible:false;color:"#F7F7F2"
    property var game
    property real scaleUnit:1
    property int step:0
    property var draft:({})
    property string error:""
    readonly property var classes:game.creationClasses
    readonly property var guide:{for(var i=0;i<classes.length;i++)if(classes[i].name===draft.classChoice)return classes[i];return classes.length?classes[classes.length-1]:({})}
    readonly property var titles:["Identity & class","Origin","Ability scores & saves","Skill training","Armor, weapons & tools","Starting stats","Features & choices","Equipment & money","Spells & counters","Review & create"]
    readonly property var abilityNames:["STR","DEX","CON","INT","WIS","CHA"]
    readonly property var skillNames:["Acrobatics","Animal Handling","Arcana","Athletics","Deception","History","Insight","Intimidation","Investigation","Medicine","Nature","Perception","Performance","Persuasion","Religion","Sleight of Hand","Stealth","Survival"]
    signal refreshRequested()
    signal ruleRequested(int page,string heading)
    signal created()
    function put(key,value){if(draft[key]===value)return;var next=Object.assign({},draft);next[key]=value;draft=next}
    function nested(key,name,value){var values=Object.assign({},draft[key]||{});if(values[name]===value)return;values[name]=value;put(key,values)}
    function toggleSave(name){var a=(draft.saveProficiencies||[]).slice(),i=a.indexOf(name);if(i<0)a.push(name);else a.splice(i,1);put("saveProficiencies",a)}
    function chooseClass(name){
        put("classChoice",name);if(name!=="Custom")put("className",name);else put("className","")
        var chosen=guide;put("saveProficiencies",(chosen.saves||[]).slice());var armor={light:false,medium:false,heavy:false,shield:false};for(var i=0;i<(chosen.armor||[]).length;i++)armor[chosen.armor[i]]=true
        put("armorTraining",armor);put("weapons",chosen.weapons||"");put("tools",chosen.tools||"");put("features",chosen.features||"")
    }
    function open(){draft={name:"",className:"Fighter",classChoice:"Fighter",level:"1",species:"",background:"",originNotes:"",languages:"Common",scores:{STR:"10",DEX:"10",CON:"10",INT:"10",WIS:"10",CHA:"10"},saveProficiencies:[],skillRanks:{},armorTraining:{},weapons:"",tools:"",bonus:"2",maxHP:"10",armorClass:"10",initiative:"0",speed:"30",spellAttackBonus:"0",spellSaveDC:"0",gold:"0",features:"",gear:"",spells:"",resources:"",creationNotes:""};chooseClass("Fighter");step=0;error="";visible=true;refreshRequested()}
    function close(){Qt.inputMethod.hide();root.forceActiveFocus();visible=false;refreshRequested()}
    function modifier(name){return Math.floor((Number((draft.scores||{})[name]||10)-10)/2)}
    function suggestStats(){var level=Math.max(1,Math.min(20,Number(draft.level)||1)),hit=Number(guide.hitDie||8),con=modifier("CON"),dex=modifier("DEX"),pb=2+Math.floor((level-1)/4);put("maxHP",String(Math.max(1,hit+con)+(level-1)*Math.max(1,hit/2+1+con)));put("bonus",String(pb));put("initiative",String(dex));put("armorClass",String(10+dex+(draft.classChoice==="Barbarian"?con:draft.classChoice==="Monk"?modifier("WIS"):0)));var ab=draft.classChoice==="Wizard"?"INT":["Cleric","Druid","Ranger"].indexOf(draft.classChoice)>=0?"WIS":"CHA";put("spellAttackBonus",String(pb+modifier(ab)));put("spellSaveDC",String(8+pb+modifier(ab)))}
    function validate(){error="";if(step===0){if(!String(draft.name||"").trim())error="Enter a character name.";else if(!String(draft.className||"").trim())error="Enter a custom class name.";else if(!/^\d+$/.test(String(draft.level))||Number(draft.level)<1||Number(draft.level)>20)error="Level must be 1 to 20."}if(step===2){for(var i=0;i<abilityNames.length;i++){var v=String((draft.scores||{})[abilityNames[i]]);if(!/^\d+$/.test(v)||Number(v)<1||Number(v)>30)error="Ability scores must be whole numbers from 1 to 30."}}return !error.length}
    function next(){Qt.inputMethod.hide();root.forceActiveFocus();if(!validate())return;if(step<9){step++;refreshRequested()}else if(game.createCharacter(JSON.stringify(draft))){close();created()}else error=game.characterError}
    onStepChanged:{error="";Qt.inputMethod.hide();if(pages)pages.contentY=0;refreshRequested()}
    Row {id:header;x:20*root.scaleUnit;y:12*root.scaleUnit;width:parent.width-40*root.scaleUnit;height:76*root.scaleUnit;spacing:16*root.scaleUnit
        UiButton {objectName:"creationCancel";label:"CANCEL";width:180*root.scaleUnit;height:parent.height;fontSize:26*root.scaleUnit;onActivated:root.close()}
        Text {text:"CREATE CHARACTER  ·  "+(root.step+1)+" / 10";width:parent.width-416*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:32*root.scaleUnit;font.bold:true}
        UiButton {label:"CLASS RULES";width:204*root.scaleUnit;height:parent.height;fontSize:24*root.scaleUnit;onActivated:{Qt.inputMethod.hide();root.ruleRequested(Number(root.guide.page)||22,root.draft.className||"Character creation")}}
    }
    Text {id:stepTitle;x:24*root.scaleUnit;anchors.top:header.bottom;anchors.topMargin:14*root.scaleUnit;text:root.titles[root.step];font.pixelSize:38*root.scaleUnit;font.bold:true}
    Text {id:errorText;x:24*root.scaleUnit;anchors.top:stepTitle.bottom;width:parent.width-48*root.scaleUnit;height:root.error.length?76*root.scaleUnit:12*root.scaleUnit;text:root.error;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
    PagedView {id:pages;objectName:"creationViewport";anchors{top:errorText.bottom;bottom:footer.top;left:parent.left;right:parent.right;margins:24*root.scaleUnit} contentWidth:width;contentHeight:stepLoader.item?stepLoader.item.implicitHeight+24*root.scaleUnit:0;showControls:contentHeight>height;onPageTurned:{Qt.inputMethod.hide();root.refreshRequested()}
        Loader {id:stepLoader;width:pages.width;active:root.visible;sourceComponent:[identity,origin,scores,skills,training,stats,features,equipment,magic,review][root.step]}
    }
    Row {id:footer;x:24*root.scaleUnit;y:parent.height-height-18*root.scaleUnit;width:parent.width-48*root.scaleUnit;height:78*root.scaleUnit;spacing:20*root.scaleUnit
        UiButton {objectName:"creationBack";label:"BACK";enabled:root.step>0;width:260*root.scaleUnit;height:parent.height;onActivated:root.step--}
        Text {text:root.game.hasCharacter?"Your current character stays saved.":"No character is saved until Create & Open.";width:parent.width-600*root.scaleUnit;height:parent.height;verticalAlignment:Text.AlignVCenter;font.pixelSize:24*root.scaleUnit;wrapMode:Text.WordWrap}
        UiButton {objectName:"creationNext";label:root.step===9?"CREATE & OPEN":"NEXT SECTION";dark:true;width:300*root.scaleUnit;height:parent.height;fontSize:27*root.scaleUnit;onActivated:root.next()}
    }
    component DraftField: ProfileField {
        property string draftKey:""
        objectName:"creationField"
        width:parent.width;scaleUnit:root.scaleUnit;value:String(root.draft[draftKey]===undefined?"":root.draft[draftKey]);onValueChanged:{if(root.visible&&draftKey.length&&String(root.draft[draftKey])!==value)root.put(draftKey,value)}
    }
    component Hint: Text {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;color:"#333"}
    Component {id:identity;Column {width:parent.width;spacing:18*root.scaleUnit
        DraftField {draftKey:"name";caption:"Character name"}
        Text {text:"CHOOSE YOUR CLASS";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Grid {width:parent.width;columns:3;columnSpacing:12*root.scaleUnit;rowSpacing:10*root.scaleUnit
            Repeater {model:root.classes;UiButton {label:modelData.name;selected:root.draft.classChoice===modelData.name;width:(parent.width-24*root.scaleUnit)/3;height:64*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.chooseClass(modelData.name)}}
        }
        DraftField {visible:root.draft.classChoice==="Custom";draftKey:"className";caption:"Custom class / multiclass description"}
        DraftField {draftKey:"level";caption:"Starting level (1–20)"}
        Hint {text:"Primary ability: "+root.guide.primary+". Hit die: d"+root.guide.hitDie+". This guide uses SRD 5.2.1 level-1 class choices. For a higher starting level, use CLASS RULES and add every feature and choice up to that level."}
    }}
    Component {id:origin;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:"Choose a background and species. Record background ability increases, feat, skills and tool training; then species traits, size and Speed. Enter final scores in the next section, including any increases exactly once."}
        DraftField {draftKey:"species";caption:"Species"}
        DraftField {draftKey:"background";caption:"Background"}
        DraftField {draftKey:"languages";caption:"Languages (include your origin choices)";multiline:true}
        DraftField {draftKey:"originNotes";caption:"Background score increases / species choices";multiline:true}
        Row {spacing:16*root.scaleUnit
            UiButton {label:"BACKGROUNDS";width:330*root.scaleUnit;height:74*root.scaleUnit;onActivated:root.ruleRequested(83,"Character backgrounds")}
            UiButton {label:"SPECIES";width:260*root.scaleUnit;height:74*root.scaleUnit;onActivated:root.ruleRequested(84,"Character species")}
        }
    }}
    Component {id:scores;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:"Assign scores using your campaign's method (standard array: 15, 14, 13, 12, 10, 8; or point buy / rolls). Prioritize "+root.guide.primary+". Enter final scores after origin increases. Modifiers are calculated for you."}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:16*root.scaleUnit
            Repeater {model:root.abilityNames;ProfileField {objectName:"creationScore";property string ability:modelData;width:(parent.width-28*root.scaleUnit)/3;caption:modelData+"   MOD "+(root.modifier(modelData)>=0?"+":"")+root.modifier(modelData);scaleUnit:root.scaleUnit;value:String((root.draft.scores||{})[modelData]||"");onValueChanged:root.nested("scores",ability,value)}}
        }
        Text {text:"SAVING THROW PROFICIENCIES";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Hint {text:"The class suggestions are selected. Adjust for your character's rules. Trained saves add your proficiency bonus."}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:14*root.scaleUnit
            Repeater {model:root.abilityNames;UiButton {label:modelData;selected:(root.draft.saveProficiencies||[]).indexOf(modelData)>=0;width:(parent.width-28*root.scaleUnit)/3;height:74*root.scaleUnit;onActivated:root.toggleSave(modelData)}}
        }
    }}
    Component {id:skills;Column {width:parent.width;spacing:18*root.scaleUnit
        Hint {text:root.guide.skills+" Add background/species choices too. Tap a skill to cycle: untrained → proficient → expertise. Expertise adds twice your proficiency bonus; choose it only when granted."}
        Grid {width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:10*root.scaleUnit
            Repeater {model:root.skillNames;UiButton {property int rank:Number((root.draft.skillRanks||{})[modelData]||0);label:modelData+" · "+["—","PROF","EXPERT"][rank];selected:rank>0;width:(parent.width-12*root.scaleUnit)/2;height:72*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.nested("skillRanks",modelData,(rank+1)%3)}}
        }
    }}
    Component {id:training;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:"Class armor and weapon training is suggested below. Add any training granted by your origin, feats or class choices. "+(root.guide.tools?"Tools: "+root.guide.tools+".":"")}
        Text {text:"ARMOR TRAINING";font.pixelSize:29*root.scaleUnit;font.bold:true}
        Grid {width:parent.width;columns:2;columnSpacing:12*root.scaleUnit;rowSpacing:12*root.scaleUnit
            Repeater {model:[{key:"light",label:"LIGHT ARMOR"},{key:"medium",label:"MEDIUM ARMOR"},{key:"heavy",label:"HEAVY ARMOR"},{key:"shield",label:"SHIELDS"}];UiButton {label:modelData.label;selected:!!(root.draft.armorTraining||{})[modelData.key];width:(parent.width-12*root.scaleUnit)/2;height:76*root.scaleUnit;onActivated:root.nested("armorTraining",modelData.key,!(root.draft.armorTraining||{})[modelData.key])}}
        }
        DraftField {draftKey:"weapons";caption:"Weapon proficiencies";multiline:true}
        DraftField {draftKey:"tools";caption:"Tool proficiencies (enter your chosen tools)";multiline:true}
    }}
    Component {id:stats;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:"Enter your starting totals. At level 1, HP is your class hit die maximum + CON modifier. Initiative is usually DEX. Proficiency is +2 at levels 1–4, then increases every 4 levels. Spell attack is casting modifier + proficiency; save DC is 8 + that total."}
        UiButton {objectName:"creationSuggestStats";label:"FILL SUGGESTED STATS";width:500*root.scaleUnit;height:76*root.scaleUnit;onActivated:root.suggestStats()}
        Hint {text:"Suggested HP uses average gains after level 1. Suggested AC uses your unarmored formula; adjust for other features. Set Spell Attack / DC to 0 if unused. Equipment can change AC after creation."}
        Grid {width:parent.width;columns:3;columnSpacing:14*root.scaleUnit;rowSpacing:18*root.scaleUnit
            Repeater {model:[{key:"maxHP",label:"Maximum HP"},{key:"armorClass",label:"Starting AC"},{key:"initiative",label:"Initiative"},{key:"speed",label:"Speed (ft)"},{key:"bonus",label:"Proficiency bonus"},{key:"spellAttackBonus",label:"Spell attack"},{key:"spellSaveDC",label:"Spell save DC"}];DraftField {draftKey:modelData.key;caption:modelData.label;width:(parent.width-28*root.scaleUnit)/3}}
        }
    }}
    Component {id:features;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:root.guide.choices}
        Hint {text:"The basic level-1 feature names are entered below. Add your selected options, subclass features (if your level grants one), feats and species traits, one per line. Use CLASS RULES to review exact effects and requirements."}
        DraftField {draftKey:"features";caption:"Features, traits & selected choices (one per line)";multiline:true}
        DraftField {draftKey:"creationNotes";caption:"Other choices / reminders";multiline:true}
        Hint {text:"These feature entries are editable in Features & Traits after creation. Feature effects are tracked manually unless reDiceable already supports them."}
    }}
    Component {id:equipment;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:root.guide.equipment+" Add your background equipment or money as well. Choose a package or its gold alternative; do not take both."}
        Hint {text:"Enter one item per line: Name | quantity | weight in lb each. Example: Dagger | 2 | 1. Quantity defaults to 1 and weight to 0 when omitted. Items start unequipped; use Inventory → Edit to load standard rules, set costs and equip them."}
        DraftField {draftKey:"gear";caption:"Starting equipment";multiline:true}
        DraftField {draftKey:"gold";caption:"Starting GP (whole number)"}
        UiButton {label:"EQUIPMENT RULES";width:440*root.scaleUnit;height:76*root.scaleUnit;onActivated:root.ruleRequested(88,"Equipment")}
    }}
    Component {id:magic;Column {width:parent.width;spacing:20*root.scaleUnit
        Hint {text:root.guide.spells}
        DraftField {draftKey:"spells";caption:"Spells — one per line: Name | level (0 = cantrip)";multiline:true}
        Hint {text:"Add slot pools and limited features below: Name | maximum | short or long. Example: Level 1 slots | 2 | long. Enter each spell level separately. Warlock Pact slots use short. Other recovery rules can be adjusted manually."}
        DraftField {draftKey:"resources";caption:"Slot / feature counters (one per line)";multiline:true}
        Hint {text:"New characters use manual slot tracking: casting a leveled spell logs it; tap USE on its slot counter separately. Cantrips are at will. After creation, edit spells to set timing, range, duration and concentration. Leave both fields blank if unused."}
    }}
    Component {id:review;Column {width:parent.width;spacing:24*root.scaleUnit
        Text {text:root.draft.name||"Unnamed character";font.pixelSize:42*root.scaleUnit;font.bold:true}
        Hint {text:root.draft.className+" "+root.draft.level+" · "+(root.draft.species||"Species not specified")+" · "+(root.draft.background||"Background not specified")}
        Hint {text:"HP "+root.draft.maxHP+"   ·   AC "+root.draft.armorClass+"   ·   Initiative "+root.draft.initiative+"   ·   Speed "+root.draft.speed+" ft\nProficiency +"+root.draft.bonus+"   ·   Starting gold "+root.draft.gold+" GP"}
        Hint {text:"Scores: "+root.abilityNames.map(function(n){return n+" "+(root.draft.scores||{})[n]}).join("   ")}
        Hint {text:"Check your class and origin choices, final ability increases, trained skills and saves, starting equipment, spells and counters. Use BACK to change anything. CREATE & OPEN saves this as a separate character and opens its Sheet."}
        Hint {text:"Your existing characters stay in Characters. Native Notes uses a separate notebook named for this character. Manual class features and spell-slot counters do not apply their effects automatically."}
    }}
}
