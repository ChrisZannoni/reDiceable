#include "UiTestWait.h"
#include <QImage>
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJSValue>
#include <QtTest>
#include <functional>
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder,rules;QImage demoPage(1058,1394,QImage::Format_RGB32);demoPage.fill(Qt::white);demoPage.save(rules.path()+"/p0001.png");demoPage.save(rules.path()+"/p0107.png");qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=root->property("game").value<QObject *>();std::function<QQuickItem *(QQuickItem *,QString,QString)> find=[&](QQuickItem *item,QString name,QString id)->QQuickItem *{if(item->objectName()==name&&(id.isEmpty()||item->property("characterId").toString()==id||item->property("delta").toString()==id||item->property("fieldKey").toString()==id))return item;for(auto child:item->childItems())if(auto found=find(child,name,id))return found;return nullptr;};
 auto create=[&](QString name){bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString::fromUtf8(QJsonDocument(QJsonObject{{"name",name},{"className","Fighter"},{"maxHP",30}}).toJson())));return ok;};
 auto activate=[&](QString name){auto o=root->findChild<QObject *>(name);bool result=o&&QMetaObject::invokeMethod(o,"activated");waitForUi(root);return result;};auto data=[&](){return game->property("character").toMap();};
 if(!create("First"))return 2;QString first=game->property("activeCharacterId").toString();if(!create("Second"))return 3;QString second=game->property("activeCharacterId").toString();
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,11));waitForUi(root,100);auto button=find(root,"switchCharacterButton",first);if(!button)return 4;QMetaObject::invokeMethod(button,"activated");if(!button->property("label").toString().contains("SWITCHING")||game->property("activeCharacterId").toString()!=second)return 5;waitForUi(root,400);if(game->property("activeCharacterId").toString()!=first||root->property("page").toInt()!=0)return 6;
 auto creator=openDeferred(root,"characterCreator","open()");waitForUi(root,80);auto next=root->findChild<QQuickItem *>("creationNext"),back=root->findChild<QQuickItem *>("creationBack");if(!next||!back||next->mapToScene({0,0}).y()>230||back->mapToScene({0,0}).y()>230)return 7;QMetaObject::invokeMethod(creator,"close");
 activate("editCharacterDetailsButton");waitForUi(root,70);if(root->findChild<QObject *>("profileEditorViewport")->property("showControls").toBool())return 8;
 auto name=find(root,"profileEditField","name");if(!name)return 9;name->setProperty("value","First renamed");activate("profileEditorSave");if(!root->findChild<QObject *>("notebookRenameNotice")->property("visible").toBool()||root->findChild<QObject *>("renamedNotebookName")->property("text").toString()!="First renamed")return 10;activate("notebookRenameDone");
 if(!root->findChild<QObject *>("skillChecksHeading")->property("text").toString().contains("TAP TO ROLL"))return 11;
 QMetaObject::invokeMethod(game,"damage",Q_ARG(int,15));openDeferred(root,"hpPopup","open()");auto heal=find(root,"hpAdjustment","-10");if(!heal)return 12;QMetaObject::invokeMethod(heal,"activated");if(data()["hp"].toInt()!=25)return 13;QMetaObject::invokeMethod(heal,"activated");if(data()["hp"].toInt()!=30)return 14;QMetaObject::invokeMethod(root->findChild<QObject *>("hpPopup"),"close");
 QMetaObject::invokeMethod(game,"upsertSpell",Q_ARG(int,-1),Q_ARG(QString,QString("A particularly long bonus action spell name that wraps cleanly")),Q_ARG(int,1),Q_ARG(QString,QString("Bonus Action")),Q_ARG(QString,QString("Self")),Q_ARG(QString,QString("1 minute")),Q_ARG(QString,QString("Custom")),Q_ARG(QString,QString("manual")),Q_ARG(bool,false));
 QMetaObject::invokeMethod(game,"upsertAttack",Q_ARG(int,-1),Q_ARG(QString,QString("A particularly long combat attack name that wraps onto two lines")),Q_ARG(int,3),Q_ARG(QString,QString("1d6")),Q_ARG(QString,QString("Piercing")),Q_ARG(QString,QString("")));
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,1));waitForUi(root,120);for(auto key:{QString("combatActionTitle"),QString("combatAttackTitle")}){auto item=find(root,key,"");if(!item||item->property("maximumLineCount").toInt()!=2||item->property("wrapMode").toInt()==0||item->property("lineCount").toInt()!=2)return 15;}
 auto viewport=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(viewport,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(viewport,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 16;window.grabWindow().save("/home/root/apps/diceleaf/release-combat-preview.png");
 auto cachedLibrary=root->findChild<QObject*>("cachedScreen5");bool libraryWasReady=cachedLibrary&&cachedLibrary->property("status").toInt()==1;QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,5));if(!libraryWasReady&&(!root->property("openingLibrary").toBool()||root->property("page").toInt()==5))return 17;waitForUi(root,350);if(root->property("openingLibrary").toBool()||root->property("page").toInt()!=5)return 18;
 root->findChild<QObject*>("ruleReaderLoader")->setProperty("viewProperties",QVariantMap{{"scaleUnit",1},{"libraryDirectory",rules.path()}});auto reader=openDeferred(root,"ruleReader","show(107,'Acid Arrow','')");if(!reader)return 19;for(int i=0;i<40&&reader->property("opening").toBool();++i)waitForUi(root,100);if(reader->property("opening").toBool()||reader->property("documentPage").toInt()!=107)return 20;
 activate("readerBack");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,12));waitForUi(root,80);if(root->findChild<QObject *>("appVersion")->property("text").toString()!="Version 2.4.2")return 21;
 delete root;if(warnings)return 22;qInfo()<<"PASS: top creation navigation, Switching feedback, rename notice and no identity pagination, +10 HP/cap, skill hint, two-line combat names, library Opening states and version 2.4.2";return 0;
}
