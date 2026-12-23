#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QJSValue>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Notes preview"<<__LINE__<<#x;return 1;}}while(0)
static QQuickItem *findVisual(QQuickItem *root,const QString &name){if(root->objectName()==name)return root;for(auto child:root->childItems())if(auto found=findVisual(child,name))return found;return nullptr;}
int main(int argc,char **argv){

 QGuiApplication app(argc,argv);CHECK(argc==2);qputenv("DICELEAF_PEN_INPUT","/dev/null");
 CHECK(QResource::registerResource(QString::fromLocal8Bit(argv[1])));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& errors){warnings=true;qWarning()<<errors;});
 QQmlComponent component(&engine,QUrl("qrc:/rediceable-notes-preview/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});
 QQmlComponent stub(&engine);stub.setData("import QtQml;QtObject{function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();QTest::qWait(600);
 auto game=root->property("game").value<QObject*>();CHECK(game);CHECK(game->property("savePath").toString()=="/home/root/.local/share/reDiceablePreview/character.json");CHECK(game->property("hasCharacter").toBool());
 const auto original=game->property("notesOnNav").toString();const auto originalTheme=game->property("appTheme").toString();
 auto navigate=[&](int page){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));for(int n=0;n<100&&(root->property("page").toInt()!=page||!root->property("loadingMessage").toString().isEmpty());++n)QTest::qWait(50);CHECK(root->property("page").toInt()==page);return 0;};
 qInfo()<<"Preview settings";CHECK(navigate(14)==0);
 for(const auto &mode:{QString("typed"),QString("in-app"),QString("native")}){bool ok=false;CHECK(QMetaObject::invokeMethod(game,"setNotesOnNav",Q_RETURN_ARG(bool,ok),Q_ARG(QString,mode)));CHECK(ok);QTest::qWait(40);auto labels=root->property("tabNames").value<QJSValue>().toVariant().toList();CHECK(labels.last().toString()==(mode=="typed"?"TYPED NOTES":mode=="native"?"NATIVE NOTES":"NOTES"));}
 qInfo()<<"Preview typed";CHECK(navigate(13)==0);CHECK(!root->findChild<QObject*>("typedNotesNavToggle"));
 qInfo()<<"Preview handwritten";CHECK(navigate(7)==0);QTest::qWait(500);auto pane=root->findChild<QQuickItem*>("nativeNotesPane");CHECK(pane);auto header=findVisual(root,"characterHeader"),nav=findVisual(root,"mainNav0");CHECK(header&&header->isVisible());CHECK(nav&&nav->isVisible());CHECK(pane->width()==1404);CHECK(pane->mapToScene(QPointF(0,pane->height())).y()==1872);CHECK(pane->property("galleryVisible").toBool());
 for(const auto &theme:{QString("classic"),QString("medieval"),QString("minimal"),QString("arcane"),QString("journal"),QString("sheet")}){bool ok=false;CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,theme)));CHECK(ok);QTest::qWait(80);CHECK(pane->width()==1404);CHECK(pane->mapToScene(QPointF(0,pane->height())).y()==1872);}
 bool ok=false;QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,originalTheme));QMetaObject::invokeMethod(game,"setNotesOnNav",Q_RETURN_ARG(bool,ok),Q_ARG(QString,original));CHECK(ok);QMetaObject::invokeMethod(game,"setNotesOnNav",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("in-app")));CHECK(ok);CHECK(!warnings);delete root;
 qInfo()<<"PASS: isolated preview data, all three main-nav modes, removed typed toggle, preserved header/nav, edge-to-edge notes in six themes.";return 0;
}
