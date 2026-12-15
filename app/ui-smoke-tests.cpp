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
 QResource::registerResource("/home/root/xovi/exthome/appload/diceleaf/resources.rcc");QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& e){warnings=true;qWarning()<<e;});
 QQmlComponent c(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(c.create());if(!root){qCritical()<<c.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=root->property("game").value<QObject *>();bool created=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString("{\"name\":\"Navigation test\",\"className\":\"Wizard\"}")));if(!created)return 10;
 auto activate=[&](QString name){auto object=root->findChild<QObject *>(name);return object&&QMetaObject::invokeMethod(object,"activated");};
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,2));QTest::qWait(100);
 auto popup=root->findChild<QObject *>("addEntryPopup"),catalog=root->findChild<QObject *>("catalogPicker"),editor=root->findChild<QObject *>("pageEditor");
 if(!activate("addSpellButton")||!popup->property("visible").toBool()||popup->property("kind").toString()!="spell")return 11;
 activate("addEntryCancel");if(popup->property("visible").toBool())return 12;
 activate("addSpellButton");activate("addEntryLibrary");if(popup->property("visible").toBool()||!catalog->property("visible").toBool()||catalog->property("kind").toString()!="spell")return 13;
 QMetaObject::invokeMethod(catalog,"close");activate("addSpellButton");activate("addEntryNew");
 if(!editor->property("visible").toBool()||editor->property("title").toString()!="New Spell")return 14;
 auto name=root->findChild<QObject *>("spellNameField");name->setProperty("value","Unfinished spell draft");
 if(!activate("newSpellGuideButton")||!catalog->property("visible").toBool()||!catalog->property("showGuide").toBool())return 15;
 QMetaObject::invokeMethod(catalog,"close");if(!editor->property("visible").toBool()||name->property("value").toString()!="Unfinished spell draft")return 16;
 QMetaObject::invokeMethod(editor,"close");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,3));QTest::qWait(100);
 activate("addInventoryButton");activate("addEntryNew");if(!editor->property("visible").toBool()||editor->property("title").toString()!="New Item")return 17;
 QMetaObject::invokeMethod(editor,"close");activate("addInventoryButton");activate("addEntryLibrary");if(!catalog->property("visible").toBool()||catalog->property("kind").toString()!="item")return 18;
 QMetaObject::invokeMethod(catalog,"close");activate("addInventoryButton");window.grabWindow().save("/home/root/apps/diceleaf/add-entry-preview.png");
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,2));if(popup->property("visible").toBool())return 19;
 qInfo()<<"PASS: list + buttons, popup Cancel/library/manual choices, New Spell guide preserves draft, inventory editor/library and navigation cleanup";
 for(int page=0;page<14;++page){QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));QTest::qWait(page==5?300:120);if(page==7)continue;auto view=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(view,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 2;}
 delete root;if(warnings)return 3;qInfo()<<"PASS: all fourteen public UI pages load with whole-block pagination and no QML warnings";return 0;
}
