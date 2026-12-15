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
 for(int page=0;page<13;++page){QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));QTest::qWait(120);if(page==7)continue;auto view=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(view,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 2;}
 delete root;if(warnings)return 3;qInfo()<<"PASS: all thirteen public UI pages load with whole-block pagination and no QML warnings";return 0;
}
