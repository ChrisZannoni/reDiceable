#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QElapsedTimer>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonDocument>
#include <QFile>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QJsonArray abilities;for(QString name:{"STR","DEX","CON","INT","WIS","CHA"})abilities.append(QJsonObject{{"name",name},{"score",10},{"modifier",0},{"save",0}});
 QJsonObject fixture{{"characterId","01234567-89ab-4cde-8fab-0123456789ab"},{"name","Startup demo"},{"genericCharacter",true},{"className","Wizard"},{"classLevel","Wizard 3"},{"level",3},{"maxHP",20},{"hp",20},{"abilities",abilities}};
 QFile file(data.path()+"/character.json");CHECK(file.open(QIODevice::WriteOnly));file.write(QJsonDocument(fixture).toJson());file.close();
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QElapsedTimer total;total.start();QElapsedTimer timer;timer.start();QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/"+qEnvironmentVariable("REDICEABLE_ENTRY","Main.qml")));const auto compile=timer.elapsed();timer.restart();auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);const auto create=timer.elapsed();
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());auto refreshStub=stub.create();refreshStub->setParent(&engine);root->setProperty("refreshService",QVariant::fromValue(refreshStub));window.show();QElapsedTimer ready;ready.start();
 while(ready.elapsed()<15000){
  auto application=root->findChild<QObject*>("applicationLoader");auto main=application?application->property("item").value<QObject*>():root;
  if(main)main->setProperty("refreshService",QVariant::fromValue(refreshStub));
  auto screen=root->findChild<QObject*>("screenLoader");
  if((!application||application->property("status").toInt()==1)&&main&&(!screen||screen->property("status").toInt()==1)&&main->property("loadingMessage").toString().isEmpty())break;
  QTest::qWait(10);
 }
 CHECK(ready.elapsed()<15000);window.grabWindow();const auto firstFrame=total.elapsed();
 qInfo()<<"STARTUP compile_ms"<<compile<<"create_ms"<<create<<"first_content_frame_ms"<<firstFrame<<"objects"<<root->findChildren<QObject*>().size()<<"creator_present"<<(root->findChild<QObject*>("characterCreator")!=nullptr)<<"catalog_present"<<(root->findChild<QObject*>("catalogPicker")!=nullptr);
 CHECK(!warnings);delete root;return 0;
}
