#include "UiTestWait.h"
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
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());auto refreshStub=stub.create();refreshStub->setParent(&engine);root->setProperty("refreshService",QVariant::fromValue(refreshStub));window.show();QElapsedTimer ready;ready.start();
 while(ready.elapsed()<15000){
  auto application=root->findChild<QObject*>("applicationLoader");auto main=application?application->property("item").value<QObject*>():root;
  if(main)main->setProperty("refreshService",QVariant::fromValue(refreshStub));
  auto screen=root->findChild<QObject*>("screenLoader");
  if((!application||application->property("status").toInt()==1)&&main&&(!screen||screen->property("status").toInt()==1)&&main->property("loadingMessage").toString().isEmpty())break;
  QTest::qWait(10);
 }
 CHECK(ready.elapsed()<15000);auto frame=window.grabWindow();const auto firstFrame=total.elapsed();const auto firstObjects=root->findChildren<QObject*>().size();const bool firstCreator=root->findChild<QObject*>("characterCreator")!=nullptr,firstCatalog=root->findChild<QObject*>("catalogPicker")!=nullptr;
 auto icon=root->findChild<QQuickItem*>("diceShortcut");CHECK(icon&&icon->isVisible());auto origin=icon->mapToScene({0,0});int outlinePixels=0;
 for(int y=0;y<int(icon->height());y++)for(int x=0;x<int(icon->width());x++){
  if(x>icon->width()*.30&&x<icon->width()*.70&&y>icon->height()*.20&&y<icon->height()*.80)continue;
  if(qGray(frame.pixel(qBound(0,int(origin.x())+x,frame.width()-1),qBound(0,int(origin.y())+y,frame.height()-1)))<80)outlinePixels++;
 }
 CHECK(outlinePixels>150);qInfo()<<"D20 first-frame outline pixels"<<outlinePixels;
 auto screenshot=qEnvironmentVariable("REDICEABLE_STARTUP_SCREENSHOT");if(!screenshot.isEmpty())CHECK(frame.save(screenshot));
 auto application=root->findChild<QObject*>("applicationLoader");auto main=qobject_cast<QQuickItem*>(application?application->property("item").value<QObject*>():root);CHECK(main);
 CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,1)));waitForUi(main,100);QTest::qWait(300);waitForRefresh(main);refreshStub->setProperty("count",0);
 CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,0)));waitForUi(main,100);QTest::qWait(300);waitForRefresh(main);CHECK(refreshStub->property("count").toInt()==1);
 auto viewport=main->findChild<QObject*>("mainViewport");CHECK(viewport);
 for(int i=0;i<2;i++){CHECK(QMetaObject::invokeMethod(viewport,"rebuildPages"));QTest::qWait(220);}
 waitForRefresh(main);CHECK(refreshStub->property("count").toInt()==1);qInfo()<<"PASS: Sheet opens with one clearing refresh; later layout rebuilds do not repeat it";
 for(int source:{1,2}){
  CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,source)));waitForUi(main,100);QTest::qWait(250);
  viewport->setProperty("contentY",viewport->property("maxY"));QTest::qWait(250);
  auto oldColor=viewport->property("color");waitForRefresh(main);refreshStub->setProperty("count",0);
  CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,3)));waitForUi(main,100);QTest::qWait(250);
  CHECK(viewport->property("color")!=oldColor);waitForRefresh(main);CHECK(refreshStub->property("count").toInt()==1);
  auto inventory=main->findChild<QQuickItem*>("inventoryScreen");CHECK(inventory&&inventory->isVisible());
 }
 qInfo()<<"PASS: Combat/Spells to Inventory repaint the opaque viewport with one clearing refresh";
 CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,0)));waitForUi(main,100);QTest::qWait(250);auto sheetBefore=window.grabWindow();
 CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,6)));waitForUi(main,100);QTest::qWait(250);int paintsBefore=viewport->property("settledPaintCount").toInt();waitForRefresh(main);refreshStub->setProperty("count",0);
 CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,0)));waitForUi(main,100);QTest::qWait(250);auto sheetAfter=window.grabWindow();CHECK(viewport->property("settledPaintCount").toInt()>paintsBefore);waitForRefresh(main);CHECK(refreshStub->property("count").toInt()==1);
 auto viewItem=qobject_cast<QQuickItem*>(viewport);auto viewTop=viewItem->mapToScene({0,0}).toPoint();int changed=0;
 for(int y=viewTop.y();y<sheetAfter.height();y++)for(int x=0;x<sheetAfter.width();x++)if((qGray(sheetBefore.pixel(x,y))<160)!=(qGray(sheetAfter.pixel(x,y))<160))changed++;
 CHECK(changed<=50);qInfo()<<"PASS: Quick Dice to Sheet settles a full viewport repaint and preserves all rendered content with one clearing refresh";
 const QList<QPair<int,QString>> destinations={{8,"featuresMenuItem"},{9,"trainingMenuItem"},{10,"backgroundMenuItem"},{4,"levelUpMenuItem"},{5,"libraryMenuItem"},{13,"typedNotesMenuItem"},{11,"charactersMenuItem"},{12,"aboutMenuItem"},{14,"settingsMenuItem"},{7,"oldNotesMenuItem"}};
 for(const auto&destination:destinations){
  CHECK(QMetaObject::invokeMethod(main,"navigate",Q_ARG(QVariant,0)));waitForUi(main,100);QTest::qWait(250);waitForRefresh(main);refreshStub->setProperty("count",0);
  CHECK(QMetaObject::invokeMethod(main->findChild<QObject*>("moreButton"),"activated"));
  CHECK(QMetaObject::invokeMethod(main->findChild<QObject*>(destination.second),"activated"));waitForUi(main,100);QTest::qWait(300);
  CHECK(main->property("page").toInt()==destination.first);if(refreshStub->property("count").toInt()!=1)qWarning()<<"Menu refresh count"<<destination.second<<refreshStub->property("count");waitForRefresh(main);CHECK(refreshStub->property("count").toInt()==1);
 }
 qInfo()<<"PASS: ten ellipsis destinations have one clearing refresh, without a separate menu-close clear";
 qInfo()<<"STARTUP compile_ms"<<compile<<"create_ms"<<create<<"first_content_frame_ms"<<firstFrame<<"objects"<<firstObjects<<"creator_present"<<firstCreator<<"catalog_present"<<firstCatalog;
 CHECK(!warnings);delete root;return 0;
}
