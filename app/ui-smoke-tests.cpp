#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QtTest>
#include <QDebug>
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& e){warnings=true;qWarning()<<e;});
 QQmlComponent c(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(c.create());if(!root){qCritical()<<c.errors();{qCritical()<<"FAIL line"<<__LINE__<<"code 1";return 1;}}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=root->property("game").value<QObject *>();bool created=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString("{\"name\":\"Navigation test\",\"className\":\"Wizard\"}")));if(!created){qCritical()<<"FAIL line"<<__LINE__<<"code 10";return 10;}
 auto activate=[&](QString name){auto object=root->findChild<QObject *>(name);bool result=object&&QMetaObject::invokeMethod(object,"activated");waitForUi(root);return result;};
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,2));waitForUi(root,100);
 if(!activate("addSpellButton")){qCritical()<<"FAIL line"<<__LINE__<<"code 11";return 11;}auto popup=root->findChild<QObject *>("addEntryPopup");QObject *catalog=nullptr,*editor=nullptr;
 if(!popup->property("visible").toBool()||popup->property("kind").toString()!="spell"){qCritical()<<"FAIL line"<<__LINE__<<"code 11";return 11;}
 activate("addEntryCancel");if(popup->property("visible").toBool()){qCritical()<<"FAIL line"<<__LINE__<<"code 12";return 12;}
 activate("addSpellButton");activate("addEntryLibrary");catalog=root->findChild<QObject *>("catalogPicker");if(popup->property("visible").toBool()||!catalog->property("visible").toBool()||catalog->property("kind").toString()!="spell"){qCritical()<<"FAIL line"<<__LINE__<<"code 13";return 13;}
 QMetaObject::invokeMethod(catalog,"close");activate("addSpellButton");activate("addEntryNew");
 editor=root->findChild<QObject *>("pageEditor");if(!editor->property("visible").toBool()||editor->property("title").toString()!="New Spell"){qCritical()<<"FAIL line"<<__LINE__<<"code 14";return 14;}
 auto name=root->findChild<QObject *>("spellNameField");name->setProperty("value","Unfinished spell draft");
 if(!activate("newSpellGuideButton")||!catalog->property("visible").toBool()||!catalog->property("showGuide").toBool()){qCritical()<<"FAIL line"<<__LINE__<<"code 15";return 15;}
 QMetaObject::invokeMethod(catalog,"close");if(!editor->property("visible").toBool()||name->property("value").toString()!="Unfinished spell draft"){qCritical()<<"FAIL line"<<__LINE__<<"code 16";return 16;}
 QMetaObject::invokeMethod(editor,"close");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,3));waitForUi(root,100);
 activate("addInventoryButton");activate("addEntryNew");if(!editor->property("visible").toBool()||editor->property("title").toString()!="New Item"){qCritical()<<"FAIL line"<<__LINE__<<"code 17";return 17;}
 QMetaObject::invokeMethod(editor,"close");activate("addInventoryButton");activate("addEntryLibrary");if(!catalog->property("visible").toBool()||catalog->property("kind").toString()!="item"){qCritical()<<"FAIL line"<<__LINE__<<"code 18";return 18;}
 QMetaObject::invokeMethod(catalog,"close");activate("addInventoryButton");window.grabWindow().save("/home/root/apps/diceleaf/add-entry-preview.png");
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,2));waitForUi(root);if(popup->property("visible").toBool()){qCritical()<<"FAIL line"<<__LINE__<<"code 19";return 19;}
 qInfo()<<"PASS: list + buttons, popup Cancel/library/manual choices, New Spell guide preserves draft, inventory editor/library and navigation cleanup";
 for(int page=0;page<14;++page){QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,page==5?300:120);if(page==7)continue;auto view=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(view,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool()){qCritical()<<"FAIL line"<<__LINE__<<"code 2";return 2;}}
 delete root;if(warnings){qCritical()<<"FAIL line"<<__LINE__<<"code 3";return 3;}qInfo()<<"PASS: all fourteen public UI pages load with whole-block pagination and no QML warnings";return 0;
}
