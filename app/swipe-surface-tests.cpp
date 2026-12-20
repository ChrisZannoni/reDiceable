#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QSignalSpy>
#define CHECK(x) do{if(!(x)){qCritical()<<"Swipe surface"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine);component.setData(R"(import QtQuick;import "style" as Style;PagedView {id:page;width:600;height:600;contentWidth:600;contentHeight:1440;property int taps:0;Column {width:600;Repeater {model:3;Rectangle {width:600;height:480;color:"white";Text {x:20;y:20;width:560;height:120;text:"SPELL CARD TITLE\nAction | 60 feet | 1 minute";font.pixelSize:24}UiButton {x:20;y:160;width:280;height:100;label:"CAST";onActivated:page.taps++}}}}})",QUrl("qrc:/diceleaf-appload/SwipeSurfaceProbe.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);QQuickWindow window;window.resize(600,600);root->setParentItem(window.contentItem());window.show();QTest::qWait(200);window.grabWindow();QTest::qWait(100);CHECK(QMetaObject::invokeMethod(root,"rebuildPages"));qInfo()<<"PAGE BOUNDS"<<root->property("pageCount")<<root->property("availableHeight")<<QQmlExpression(qmlContext(root),root,"JSON.stringify(sheets)").evaluate();CHECK(root->property("pageCount").toInt()==3);QVariant valid;CHECK(QMetaObject::invokeMethod(root,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());auto device=QTest::createTouchDevice();
 for(bool mouse:{true,false})for(QPoint from:{QPoint(450,60),QPoint(450,330),QPoint(250,200),QPoint(450,520)}){
  root->setProperty("contentY",0);QTest::qWait(50);QPoint to=from-QPoint(220,0);QSignalSpy turns(root,SIGNAL(pageTurned()));int taps=root->property("taps").toInt();
  if(mouse)QTest::mousePress(&window,Qt::LeftButton,{},from);else QTest::touchEvent(&window,device).press(0,from,&window);
  for(int n=1;n<=6;n++){QPoint at=from+(to-from)*n/6;if(mouse)QTest::mouseMove(&window,at);else QTest::touchEvent(&window,device).move(0,at,&window);QTest::qWait(20);}
  if(mouse)QTest::mouseRelease(&window,Qt::LeftButton,{},to);else QTest::touchEvent(&window,device).release(0,to,&window);QTest::qWait(100);
  qInfo()<<"SURFACE"<<(mouse?"mouse":"touch")<<from<<"page"<<root->property("pageNumber");CHECK(root->property("pageNumber").toInt()==2);CHECK(turns.count()==1);CHECK(root->property("taps").toInt()==taps);
 }
 CHECK(!warnings);delete root;qInfo()<<"PASS: text, card body, controls and page tail turn once without activation for touch and mouse";return 0;
}
