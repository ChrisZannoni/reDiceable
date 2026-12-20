import QtQuick
import "../style" as Style
import QtQuick.Window
import ".."

Item {
    property var app:shell
    property var game:app.game
    property var c:app.c
    property real scaleUnit:app.scaleUnit
    property real pad:app.pad

            id: lib
            objectName:"libraryScreen"
            height:Math.max(1,app.libraryPageHeight)
            implicitHeight:height


            width: parent.width
            property string appliedQuery:""
            property string selectedName: ""
            property int selectedPage: 0
            property string category: "All"
            property real zoom: 1.0
            Column {id:libraryControls;width:parent.width;anchors.top:parent.top;spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
            Row {spacing:14*scaleUnit;UiButton {label:"ADD SPELLS";width:400*scaleUnit;height:(Style.Theme.name==="journal"?48:76)*scaleUnit;onActivated:app.openCatalog("spell","")} UiButton {label:"ADD EQUIPMENT";width:440*scaleUnit;height:(Style.Theme.name==="journal"?48:76)*scaleUnit;onActivated:app.openCatalog("item","")}}
            Style.RuledText {font.family:Style.Theme.headingFont;text:"RULES LIBRARY — ORIGINAL SRD PAGES";font.pixelSize:34*scaleUnit;font.bold:true}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:24*scaleUnit;text:"Search headings by name, not every mention in the text. Exact names come first. Choose a heading to open the original formatted SRD page."}
            SearchField {id:libraryQuery;objectName:"libraryQuery";onSubmitted:{lib.appliedQuery=value.trim();app.requestFullRefresh()}
                caption:"Search spells, monsters, rules, items";width:parent.width;textScale:scaleUnit}
            Flow {
                width:parent.width;spacing:Style.Theme.name==="journal"?0:8*scaleUnit
                Repeater {
                    model: [
                        {title:"ALL",cat:"All"}, {title:"SPELLS",cat:"Spells"},
                        {title:"CLASSES",cat:"Classes"}, {title:"MONSTERS",cat:"Monsters"},
                        {title:"MAGIC ITEMS",cat:"Magic items"}, {title:"RULES",cat:"Rules glossary"}
                    ]
                    delegate: UiButton {
                        label:modelData.title
                        width:(modelData.cat==="Magic items"?215:180)*scaleUnit
                        height:(Style.Theme.name==="journal"?48:64)*scaleUnit; fontSize:19*scaleUnit
                        selected:lib.category===modelData.cat
                        onActivated:lib.category=modelData.cat
                    }
                }
            }
            Style.RuledText {font.family:Style.Theme.headingFont;text:lib.appliedQuery.length?"MATCHING HEADINGS (maximum 35)":"TYPE A HEADING TO SEARCH";font.pixelSize:27*scaleUnit;font.bold:true}
            }
            Rectangle {
                objectName:"libraryResultsPanel";anchors {left:parent.left;right:parent.right;top:libraryControls.bottom;bottom:libraryFooter.top;topMargin:14*scaleUnit;bottomMargin:14*scaleUnit}
                color:Style.Theme.name==="journal"?"transparent":Style.Theme.tileFor("#eeeeea"); border.width:Style.Theme.lineWidth(2)
                PagedView {
                    id: libraryList;objectName:"libraryResultsViewport"
                    onPageTurned: app.requestFullRefresh()
                    anchors.fill: parent; anchors.margins:Style.Theme.name==="journal"?0:6*scaleUnit
                    clip: true
                    showControls:contentHeight>height
                    contentWidth: width
                    contentHeight: headingRows.implicitHeight
                    property var results: game.searchLibrary(lib.appliedQuery,lib.category)
                    onResultsChanged: contentY = 0
                    Column {
                    id: headingRows
                    width: libraryList.width
                    spacing:(Style.Theme.name==="journal"?0:4)*scaleUnit
                    Repeater {
                    model: libraryList.results
                    delegate: Rectangle {
                        objectName:"libraryPaginationRow"
                        width:libraryList.width; height: 96*scaleUnit
                        border.width:Style.Theme.lineWidth(1); color:Style.Theme.name==="journal"?"transparent":lib.selectedPage===Number(modelData.page)?Style.Theme.tileFor("#d4d4d0"):index%2===0?"white":Style.Theme.tileFor("#eeeeea")
                        MouseArea {anchors.fill:parent;onClicked:app.overlays.ruleReader.show(Number(modelData.page)||1,modelData.name,"")}
                        Style.SketchLine {visible:Style.Theme.name==="journal";x:libraryMeta.paintedWidth+16*scaleUnit;y:libraryMeta.parent.parent.y+libraryMeta.y+libraryMeta.journalTranslation+libraryMeta.baselineOffset-4;width:Math.max(0,parent.width-x);height:8;ink:"#555555";strong:true}
                        Row {
                            anchors.fill:parent;anchors.margins:Style.Theme.name==="journal"?0:8*scaleUnit;spacing:10*scaleUnit
                            Column {width:parent.width-390*scaleUnit;spacing:(Style.Theme.name==="journal"?0:2)*scaleUnit
                                Style.RuledText {font.family:Style.Theme.headingFont;width:parent.width;text:modelData.name;maximumLineCount:1;elide:Text.ElideRight;font.pixelSize:24*scaleUnit;font.bold:true}
                                Style.RuledText {id:libraryMeta;font.family:Style.Theme.bodyFont;width:parent.width;text:(modelData.kind||modelData.category)+" • Page "+modelData.page;elide:Text.ElideRight;font.pixelSize:19*scaleUnit;color:"#555"}
                            }
                            UiButton {visible:modelData.kind==="Spell"||modelData.category==="Equipment"||modelData.kind==="Magic item";label:"+ ADD";width:170*scaleUnit;height:(Style.Theme.name==="journal"?48:65)*scaleUnit;onActivated:app.openCatalog(modelData.kind==="Spell"?"spell":"item",modelData.name)}
                            UiButton {label:"VIEW";width:170*scaleUnit;height:(Style.Theme.name==="journal"?48:65)*scaleUnit;onActivated:app.overlays.ruleReader.show(Number(modelData.page)||1,modelData.name,"")}
                        }
                    }
                }
            }
                    }
                    }
            Column {id:libraryFooter;objectName:"libraryFooter";width:parent.width;anchors.bottom:parent.bottom;spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
            Style.RuledText {font.family:Style.Theme.bodyFont;visible:lib.selectedPage===0;text:"Choose a heading above to view its original PDF page. Search results never display the jumbled two-column extracted text.";font.pixelSize:24*scaleUnit;width:parent.width;wrapMode:Text.WordWrap}

            Column {objectName:"libraryImportSection";property bool paginationBlock:true;width:parent.width;spacing:(Style.Theme.name==="journal"?0:14)*scaleUnit
            UiButton {label:"IMPORT OFFLINE SRD JSON";width:575*scaleUnit;height:(Style.Theme.name==="journal"?48:82)*scaleUnit;dark:true;onActivated:game.importLibrary()}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:20*scaleUnit;text:"The corrected heading-only SRD index is built in. Original pages are bundled as PNG images in rules-pages/. Older page-text indexes are ignored."}
            Style.RuledText {font.family:Style.Theme.bodyFont;width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:20*scaleUnit;text:"This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode."}
            }
            }
        }
