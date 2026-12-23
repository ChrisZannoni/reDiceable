import QtQuick
import "style" as Style
import "style/JournalLayout.js" as JournalLayout
Column {
    id:root;objectName:"settingsPage"
    signal themeRequested(string theme)
    property var game
    property real scaleUnit:1
    readonly property var settings:game.screenRefresh
    property string error:""
    property string backupMessage:""
    spacing:(Style.Theme.name==="journal"?0:22)*scaleUnit
    function save(mode,interval,manual){if(game.setScreenRefresh(mode,interval,manual)){error="";return true}error=game.characterError;return false}
    function choose(mode){save(mode,Number(settings.interval),!!settings.manual)}
    function saveInterval(){var text=intervalInput.text.trim();if(!/^\d{1,2}$/.test(text)||Number(text)<2||Number(text)>20){error="Enter a whole number from 2 to 20.";return false}return save(settings.mode,Number(text),!!settings.manual)}
    component RefreshRadio: Item {
        id:radio
        property string label
        property bool selected:false
        property real unit:1
        signal activated()
        height:(Style.Theme.name==="journal"?48:72)*unit
        Rectangle {
            objectName:"refreshRadioCircle";x:8*radio.unit;y:Style.Theme.name==="journal"?radioLabel.y+radioLabel.journalTranslation+radioLabel.baselineOffset-height:(parent.height-height)/2
            width:34*radio.unit;height:width;radius:width/2;color:"white";border.width:Style.Theme.name==="journal"?1.5:Style.Theme.lineWidth(2);border.color:"#222"
            Rectangle {anchors.centerIn:parent;width:20*radio.unit;height:width;radius:width/2;color:"#171717";visible:radio.selected}
        }
        Style.RuledText {id:radioLabel;objectName:"refreshRadioLabel";font.family:Style.Theme.bodyFont;x:58*radio.unit;height:parent.height;width:parent.width-x;text:radio.label;verticalAlignment:Text.AlignVCenter;font.pixelSize:28*radio.unit;color:"#171717"}
        MouseArea {anchors.fill:parent;onClicked:{radio.forceActiveFocus();Qt.inputMethod.hide();radio.activated()}}
    }
    Connections {target:root.game;function onRefreshSettingsChanged(){if(!intervalInput.activeFocus)intervalInput.text=String(root.settings.interval)}}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"SETTINGS / BACKUP";font.pixelSize:38*root.scaleUnit;font.bold:true}
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Settings apply to all characters on this tablet.";font.pixelSize:25*root.scaleUnit}
    Style.RuledText {text:"APP STYLE";font.family:Style.Theme.headingFont;font.pixelSize:32*root.scaleUnit;font.bold:true}
    Style.RuledText {text:"Choose a look for all characters. Text sizes and controls stay the same.";font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Grid {objectName:"themeChoices";width:parent.width;columns:2;columnSpacing:14*root.scaleUnit;rowSpacing:(Style.Theme.name==="journal"?0:12)*root.scaleUnit
        Repeater {model:[{id:"classic",name:"CLASSIC"},{id:"medieval",name:"MEDIEVAL"},{id:"minimal",name:"MINIMAL"},{id:"arcane",name:"ARCANE"},{id:"journal",name:"ADVENTURER'S JOURNAL"},{id:"sheet",name:"CHARACTER SHEET"}]
            UiButton {objectName:"themeChoice";property string themeId:modelData.id;label:modelData.name;selected:root.game.appTheme===modelData.id;width:(parent.width-14*root.scaleUnit)/2;height:(Style.Theme.name==="journal"?48:70)*root.scaleUnit;fontSize:26*root.scaleUnit;onActivated:root.themeRequested(modelData.id)}
        }
    }
    Rectangle {
        width:parent.width;height:options.implicitHeight+(Style.Theme.name==="journal"?0:40)*root.scaleUnit;color:Style.Theme.card;border.width:Style.Theme.lineWidth(2);border.color:"#222";radius:Style.Theme.radius(10)*root.scaleUnit
        Column {id:options;x:20*root.scaleUnit;y:(Style.Theme.name==="journal"?0:20)*root.scaleUnit;width:parent.width-40*root.scaleUnit;spacing:(Style.Theme.name==="journal"?0:14)*root.scaleUnit
            Style.RuledText {font.family:Style.Theme.headingFont;text:"Refresh the screen:";font.pixelSize:32*root.scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;text:"Choose how often to clear ghost images. Page, dialog and menu changes count as transitions.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*root.scaleUnit}
            RefreshRadio {objectName:"refreshAlways";label:"Every Page Transition";selected:root.settings.mode==="always";unit:root.scaleUnit;width:parent.width;onActivated:root.choose("always")}
            Row {width:parent.width;spacing:14*root.scaleUnit
                RefreshRadio {objectName:"refreshInterval";label:"Every";selected:root.settings.mode==="interval";unit:root.scaleUnit;width:160*root.scaleUnit;onActivated:root.choose("interval")}
                Rectangle {id:intervalField;readonly property var journalPaper:JournalLayout.paperFor(intervalField);width:110*root.scaleUnit;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;border.width:Style.Theme.lineWidth(2);border.color:intervalInput.acceptableInput?"#222":"#777";color:Style.Theme.name==="journal"?"transparent":root.settings.mode==="interval"?"white":"#ddd"
                    Style.SketchFrame {visible:Style.Theme.name==="journal";anchors.fill:parent}
                    TextInput {font.family:Style.Theme.bodyFont;id:intervalInput;
                        transform:Translate {y:Style.Theme.name==="journal"?JournalLayout.baseline(intervalField,intervalField.journalPaper,intervalField.height-8*root.scaleUnit)-intervalInput.y-intervalInput.baselineOffset:0}
objectName:"refreshIntervalInput";anchors.fill:parent;anchors.margins:(Style.Theme.name==="journal"?0:10)*root.scaleUnit;text:String(root.settings.interval);enabled:root.settings.mode==="interval";validator:IntValidator {bottom:2;top:20} inputMethodHints:Qt.ImhDigitsOnly;horizontalAlignment:TextInput.AlignHCenter;verticalAlignment:TextInput.AlignVCenter;font.pixelSize:31*root.scaleUnit;selectByMouse:true;onEditingFinished:root.saveInterval()}
                }
                Style.RuledText {objectName:"refreshTransitionsLabel";font.family:Style.Theme.bodyFont;text:"PAGE TRANSITIONS";height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;verticalAlignment:Text.AlignVCenter;font.pixelSize:27*root.scaleUnit}
                UiButton {objectName:"refreshIntervalSave";label:"SAVE";enabled:root.settings.mode==="interval";width:130*root.scaleUnit;height:(Style.Theme.name==="journal"?48:72)*root.scaleUnit;fontSize:25*root.scaleUnit;onActivated:root.saveInterval()}
            }
            RefreshRadio {objectName:"refreshNever";label:"Never";selected:root.settings.mode==="never";unit:root.scaleUnit;width:parent.width;onActivated:root.choose("never")}
            UiButton {objectName:"manualRefreshToggle";label:"";enabled:root.settings.mode!=="always";width:parent.width;height:90*root.scaleUnit;onActivated:root.save(root.settings.mode,Number(root.settings.interval),!root.settings.manual)
                Row {x:14*root.scaleUnit;anchors.verticalCenter:parent.verticalCenter;spacing:14*root.scaleUnit
                    Rectangle {width:30*root.scaleUnit;height:30*root.scaleUnit;border.width:Style.Theme.lineWidth(2);border.color:"#222";color:root.settings.manual?"#171717":Style.Theme.name==="journal"?"transparent":"white";Style.SketchFrame {visible:Style.Theme.name==="journal";anchors.fill:parent} Style.RuledText {font.family:Style.Theme.headingFont;anchors.centerIn:parent;visible:!!root.settings.manual;text:"✓";color:"white";font.pixelSize:25*root.scaleUnit;font.bold:true}}
                    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Long press the d20 button to manually refresh the screen";width:root.width-124*root.scaleUnit;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;color:root.settings.mode==="always"?"#666":"#171717"}
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;objectName:"refreshSettingsError";visible:root.error.length>0;text:root.error;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit;font.bold:true}
        }
    }
    Style.RuledText {font.family:Style.Theme.headingFont;text:"NOTES ON THE MAIN NAV";font.pixelSize:32*root.scaleUnit;font.bold:true}
    Row {objectName:"notesNavChoices";width:parent.width;spacing:14*root.scaleUnit
        RefreshRadio {objectName:"notesNavTyped";label:"Typed notes";selected:root.game.notesOnNav==="typed";unit:root.scaleUnit;width:(parent.width-28*root.scaleUnit)/3;onActivated:if(!root.game.setNotesOnNav("typed"))root.error=root.game.characterError}
        RefreshRadio {objectName:"notesNavInApp";label:"Notes";selected:root.game.notesOnNav==="in-app";unit:root.scaleUnit;width:(parent.width-28*root.scaleUnit)/3;onActivated:if(!root.game.setNotesOnNav("in-app"))root.error=root.game.characterError}
        RefreshRadio {objectName:"notesNavNative";label:"Native notes";selected:root.game.notesOnNav==="native";unit:root.scaleUnit;width:(parent.width-28*root.scaleUnit)/3;onActivated:if(!root.game.setNotesOnNav("native"))root.error=root.game.characterError}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"The other notes options remain in the ellipsis menu.";font.pixelSize:25*root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"DEFAULT NOTES PAPER";font.pixelSize:32*root.scaleUnit;font.bold:true}
    Row {objectName:"defaultNotesPaperChoices";width:parent.width;spacing:14*root.scaleUnit
        RefreshRadio {objectName:"defaultNotesPaperBlank";label:"Blank";selected:root.game.defaultNotesPaper==="blank";unit:root.scaleUnit;width:(parent.width-42*root.scaleUnit)/4;onActivated:if(!root.game.setDefaultNotesPaper("blank"))root.error=root.game.characterError}
        RefreshRadio {objectName:"defaultNotesPaperRuled";label:"Ruled";selected:root.game.defaultNotesPaper==="ruled";unit:root.scaleUnit;width:(parent.width-42*root.scaleUnit)/4;onActivated:if(!root.game.setDefaultNotesPaper("ruled"))root.error=root.game.characterError}
        RefreshRadio {objectName:"defaultNotesPaperWide";label:"Wide ruled";selected:root.game.defaultNotesPaper==="wide-ruled";unit:root.scaleUnit;width:(parent.width-42*root.scaleUnit)/4;onActivated:if(!root.game.setDefaultNotesPaper("wide-ruled"))root.error=root.game.characterError}
        RefreshRadio {objectName:"defaultNotesPaperGraph";label:"Graph";selected:root.game.defaultNotesPaper==="graph";unit:root.scaleUnit;width:(parent.width-42*root.scaleUnit)/4;onActivated:if(!root.game.setDefaultNotesPaper("graph"))root.error=root.game.characterError}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Used for new notes pages and sessions. Existing pages keep their own backgrounds.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.headingFont;text:"BACKUP & IMPORT";font.pixelSize:33*root.scaleUnit;font.bold:true}
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Active character: "+(root.game.hasCharacter?root.game.character.name:"None yet");width:parent.width;elide:Text.ElideRight;font.pixelSize:29*root.scaleUnit}
    Row {width:parent.width;spacing:18*root.scaleUnit
        UiButton {objectName:"exportCharacterButton";enabled:root.game.hasCharacter;label:"EXPORT CHARACTER";width:(parent.width-18*root.scaleUnit)/2;height:86*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{root.game.exportToFile();root.backupMessage=root.game.lastAction.message||""}}
        UiButton {objectName:"importCharacterButton";label:"IMPORT CHARACTER";width:(parent.width-18*root.scaleUnit)/2;height:86*root.scaleUnit;fontSize:28*root.scaleUnit;onActivated:{root.game.importFromFile();root.backupMessage=root.game.lastAction.message||""}}
    }
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Export saves the active character to /home/root/diceleaf-export.json. To import, place a reDiceable character file at /home/root/diceleaf-import.json. Import replaces the active character; Undo can restore the previous state.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.bodyFont;text:"Characters save automatically. Handwritten Notes images are stored separately; character JSON export does not include them or native reMarkable notebooks.";width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:25*root.scaleUnit}
    Style.RuledText {font.family:Style.Theme.headingFont;objectName:"backupActionMessage";visible:root.backupMessage.length>0;text:root.backupMessage;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:26*root.scaleUnit;font.bold:true}
}

