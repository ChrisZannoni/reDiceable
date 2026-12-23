#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QtTest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFile>
#include <QDebug>
#include <functional>
#include <cmath>
#include <QJSValue>
#include <QInputMethodEvent>
#include <QSignalSpy>
#include "UiTestWait.h"
static QString encoded(QJsonObject data){return QString::fromUtf8(QJsonDocument(data).toJson(QJsonDocument::Compact));}
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder,notebooks;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("REDICEABLE_NOTEBOOK_DIR",notebooks.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml")),stub(&engine);stub.setData("import QtQml; QtObject { property int count:0; function refresh() {count++} }",QUrl());
 QQuickWindow window;window.resize(1404,1872);QQuickItem *root=nullptr;QObject *game=nullptr;
 auto open=[&](){root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return false;}root->setParentItem(window.contentItem());root->setSize({1404,1872});root->setProperty("refreshService",QVariant::fromValue(stub.create()));game=root->property("game").value<QObject *>();if(game&&!qEnvironmentVariable("REDICEABLE_UI_THEME").isEmpty()){bool styled=false;QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,styled),Q_ARG(QString,qEnvironmentVariable("REDICEABLE_UI_THEME")));if(!styled)return false;}window.show();waitForUi(root,100);return game!=nullptr;};
 auto writeJson=[&](QString path,QJsonObject data){QFile file(path);if(!file.open(QIODevice::WriteOnly))return false;file.write(QJsonDocument(data).toJson());return true;};
 auto readJson=[&](QString path){QFile file(path);file.open(QIODevice::ReadOnly);return QJsonDocument::fromJson(file.readAll()).object();};
 if(!open())return 1;bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,encoded({{"name","Aster"},{"className","Wizard"},{"level",3},{"maxHP",22}})));if(!ok)return 2;
 QString firstId=game->property("activeCharacterId").toString();delete root;auto legacy=readJson(folder.path()+"/character.json");legacy.remove("typedNotesPages");legacy["notes"]="Legacy typed notes\nSecond line.";writeJson(folder.path()+"/character.json",legacy);
 if(!open())return 3;auto pages=game->property("typedNotesPages").toList();if(pages.size()!=1||pages[0].toMap()["text"].toString()!="Legacy typed notes\nSecond line.")return 4;
 const auto beforeEdit=game->property("character").toMap();auto edit=root->findChild<QQuickItem *>("editCharacterDetailsButton");if(!edit||edit->width()!=120||edit->height()!=34)return 5;
 QTest::mouseClick(&window,Qt::LeftButton,Qt::NoModifier,edit->mapToScene(QPointF(edit->width()/2,edit->height()/2)).toPoint());waitForUi(root,80);
 auto editor=root->findChild<QObject *>("profileEditor");if(!editor->property("visible").toBool()||editor->property("section").toString()!="identity")return 6;
 std::function<void(QQuickItem *)> setFields=[&](QQuickItem *item){if(item->objectName()=="profileEditField"){QString key=item->property("fieldKey").toString();item->setProperty("value",key=="name"?"Aster Prime":key=="classLevel"?"Wizard 4":"Elf");}for(auto child:item->childItems())setFields(child);};setFields(root);
 QMetaObject::invokeMethod(root->findChild<QObject *>("profileEditorSave"),"activated");waitForUi(root);if(editor->property("visible").toBool()||game->property("character").toMap()["name"].toString()!="Aster Prime"||game->property("character").toMap()["level"].toInt()!=4)return 7;
 if(!root->findChild<QObject *>("notebookRenameNotice")->property("visible").toBool()||root->findChild<QObject *>("renamedNotebookName")->property("text").toString()!="Aster Prime"||root->findChild<QObject *>("profileEditorViewport")->property("showControls").toBool())return 8;QMetaObject::invokeMethod(root->findChild<QObject *>("notebookRenameDone"),"activated");
 QMetaObject::invokeMethod(game,"undoLastAction");if(game->property("character").toMap()!=beforeEdit)return 8;
 QMetaObject::invokeMethod(root->findChild<QObject *>("typedNotesMenuItem"),"activated");waitForUi(root,120);if(root->property("page").toInt()!=13||(root->findChild<QObject *>("betaNotesNotice")!=nullptr))return 9;
 auto typed=root->findChild<QObject *>("typedNotesPage"),body=root->findChild<QObject *>("typedPageBody"),title=root->findChild<QObject *>("typedPageTitle");if(!typed||!body||body->property("text").toString()!="Legacy typed notes\nSecond line.")return 10;
 // Regression: input method commits and automatic text-section changes must
 // retain focus and never request the full-screen refresh that dismisses the keyboard.
 window.grabWindow();waitForUi(root,300);auto refresh=root->property("refreshService").value<QObject*>();
 auto bodyItem=qobject_cast<QQuickItem*>(body);bodyItem->forceActiveFocus();waitForUi(root,40);int refreshBefore=refresh->property("count").toInt();
 QSignalSpy notesGlobalChanges(game,SIGNAL(changed()));
 const auto original=body->property("text").toString();body->setProperty("cursorPosition",original.size());
 for(QChar ch:QString(" typing test")){QInputMethodEvent commit;commit.setCommitString(QString(ch));QGuiApplication::sendEvent(body,&commit);waitForUi(root,50);if(!body->property("activeFocus").toBool())return 27;}
 waitForUi(root,2200);if(refresh->property("count").toInt()!=refreshBefore||!body->property("activeFocus").toBool())return 28;
 if(game->property("typedNotesPages").toList()[0].toMap()["text"].toString()!=original+" typing test"||notesGlobalChanges.count()!=0)return 29;
 auto textViewport=qobject_cast<QQuickItem*>(root->findChild<QObject*>("typedTextViewport"));if(!textViewport||textViewport->height()<window.height()*.70)return 30;
 auto fullHeight=textViewport->height();
 typed->setProperty("keyboardGeometry",QRectF(0,0,1404,600));typed->setProperty("keyboardVisible",true);waitForUi(root,100);
 const auto overlayHeight=textViewport->height();if(overlayHeight>=fullHeight-500||overlayHeight<350||!body->property("activeFocus").toBool())return 31;
 typed->setProperty("keyboardGeometry",QRectF(0,1272,1404,600));waitForUi(root,60);if(qAbs(textViewport->height()-overlayHeight)>1)return 33;
 window.resize(1404,1272);root->setSize({1404,1272});waitForUi(root,120);
 if(typed->property("keyboardInset").toReal()>1||textViewport->height()<350||!body->property("activeFocus").toBool())return 34;
 window.resize(1404,1872);root->setSize({1404,1872});typed->setProperty("keyboardVisible",false);waitForUi(root,120);
 if(qAbs(textViewport->height()-fullHeight)>1)return 35;

 title->setProperty("text","Session one");body->setProperty("text","Autosaved on page one.");waitForUi(root,2200);pages=game->property("typedNotesPages").toList();if(pages[0].toMap()["text"].toString()!="Autosaved on page one.")return 11;
 QMetaObject::invokeMethod(root->findChild<QObject *>("addTypedPage"),"activated");waitForUi(root,80);if(game->property("typedNotesPages").toList().size()!=2||typed->property("pageIndex").toInt()!=1)return 12;
 body->setProperty("text","Second page must survive navigation.");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,0));waitForUi(root,50);pages=game->property("typedNotesPages").toList();if(pages[1].toMap()["text"].toString()!="Second page must survive navigation.")return 13;
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,13));waitForUi(root,80);if(root->findChild<QObject *>("typedNotesNavToggle"))return 36;QMetaObject::invokeMethod(game,"setNotesOnNav",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("typed")));waitForUi(root,50);
 root->setProperty("moreOpen",true);waitForUi(root,50);
 if(!game->property("typedNotesOnNav").toBool()||root->property("tabNames").value<QJSValue>().toVariant().toList().last().toString()!="TYPED NOTES"||root->findChild<QObject *>("typedNotesMenuItem")->property("visible").toBool()||!root->findChild<QObject *>("nativeNotesMenuItem")->property("visible").toBool())return 14;
 root->setProperty("moreOpen",false);
 body=root->findChild<QObject *>("typedPageBody");QString longText;for(int i=0;i<70;++i)longText+="Typed line "+QString::number(i)+"\n";body->setProperty("text",longText);qobject_cast<QQuickItem *>(body)->forceActiveFocus();body->setProperty("cursorPosition",longText.size());waitForUi(root,300);
 auto viewport=root->findChild<QObject *>("typedTextViewport");QMetaObject::invokeMethod(viewport,"rebuildPages");int expected=int(std::ceil(viewport->property("contentHeight").toDouble()/viewport->property("pageStep").toDouble()));
 qInfo()<<"Typed pagination"<<expected<<viewport->property("pageCount")<<viewport->property("pageNumber")<<body->property("activeFocus")<<body->property("cursorRectangle");
 if(viewport->property("pageCount").toInt()!=expected||viewport->property("pageNumber").toInt()<2||!body->property("activeFocus").toBool())return 15;
 waitForUi(root,900);refreshBefore=refresh->property("count").toInt();QInputMethodEvent nextCommit;nextCommit.setCommitString(" more");QGuiApplication::sendEvent(body,&nextCommit);waitForUi(root,900);if(refresh->property("count").toInt()!=refreshBefore||!body->property("activeFocus").toBool())return 32;
 window.grabWindow().save("/home/root/apps/diceleaf/typed-notes-preview.png");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,0));
 auto notebook=[&](QString id,QString name,bool deleted=false){writeJson(notebooks.path()+"/"+id+".metadata",{{"visibleName",name},{"deleted",deleted},{"parent","some-folder"}});writeJson(notebooks.path()+"/"+id+".content",{{"fileType","notebook"}});};
 QString doc1="11111111-1111-4111-8111-111111111111",doc2="22222222-2222-4222-8222-222222222222";notebook(doc1,"  aStEr  ");bool found=false;
 QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(!found||game->property("nativeNotebookName").toString()!="Aster")return 16;
 QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,encoded({{"name","aster"},{"className","Fighter"}})));if(!ok)return 17;QString secondId=game->property("activeCharacterId").toString(),secondName=game->property("nativeNotebookName").toString();
 if(!secondName.contains(secondId.left(8))||game->property("typedNotesPages").toList()[0].toMap()["text"].toString()!=""||!game->property("typedNotesOnNav").toBool())return 18;
 QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(found)return 19;notebook(doc2,secondName.toUpper());QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(!found)return 20;
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,firstId));if(!ok||game->property("typedNotesPages").toList().size()!=2)return 21;
 delete root;auto preferences=readJson(folder.path()+"/preferences.json");preferences["nativeNotebooks"]=QJsonObject{{firstId,doc1},{secondId,doc2}};writeJson(folder.path()+"/preferences.json",preferences);notebook(doc1,"Some new name after moving folders");
 if(!open())return 22;QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(!found||!game->property("typedNotesOnNav").toBool()||game->property("typedNotesPages").toList().size()!=2)return 23;
 QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,encoded({{"name","Beryl"},{"className","Bard"}})));notebook(doc1,"bErYl");QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(found)return 24;
 QMetaObject::invokeMethod(root,"openOldNotes");waitForUi(root,80);if(!root->findChild<QObject *>("nativeNotesPane")||(root->findChild<QObject *>("typedPageBody")&&root->findChild<QObject *>("typedPageBody")->property("visible").toBool()))return 25;
 delete root;if(warnings)return 26;qInfo()<<"PASS: legacy typed migration, Sheet Edit hit target, identity/Undo, typed autosave/pages, long-note pagination, nav preference and restart, character isolation, case-insensitive notebooks, duplicate names and notebook ID ownership";return 0;
}
