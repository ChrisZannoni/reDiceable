#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QImage>
#include <QJSValue>
#define CHECK(x) do{if(!(x)){qCritical()<<"Settings UI check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data,notebooks;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("REDICEABLE_NOTEBOOK_DIR",notebooks.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){warnings=true;qWarning()<<errors;});QQuickWindow window;window.resize(1404,1872);engine.setIncubationController(window.incubationController());
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Startup.qml"));auto entry=qobject_cast<QQuickItem*>(component.create());if(!entry)qCritical()<<component.errors();CHECK(entry);entry->setParentItem(window.contentItem());entry->setSize({1404,1872});window.show();CHECK(entry->findChild<QObject*>("startupLogo"));CHECK(entry->findChild<QObject*>("startupLogo")->property("status").toInt()==1);CHECK(entry->findChild<QObject*>("startupBrand")->property("text")=="reDiceable");CHECK(entry->findChild<QObject*>("startupLoading")->property("text")=="LOADING...");CHECK(!entry->findChild<QObject*>("reDiceableMain"));window.grabWindow().save("/home/root/apps/diceleaf/settings-splash.png");
 auto loader=entry->findChild<QObject*>("applicationLoader");QElapsedTimer wait;wait.start();while(loader->property("status").toInt()!=1){CHECK(wait.elapsed()<15000);QTest::qWait(10);}auto root=qobject_cast<QQuickItem*>(loader->property("item").value<QObject*>());CHECK(root);
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());auto refresh=stub.create();root->setProperty("refreshService",QVariant::fromValue(refresh));waitForUi(root,100);auto game=root->property("game").value<QObject*>();CHECK(game);
 auto activate=[&](const char*name){auto target=root->findChild<QObject*>(name);if(!target||!QMetaObject::invokeMethod(target,"activated"))return false;waitForUi(root,50);return true;};
 auto navigate=[&](int page){bool ok=QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,100);QTest::qWait(250);return ok;};
 auto settings=[&](){return game->property("screenRefresh").toMap();};
 CHECK(activate("charactersSettingsButton"));CHECK(root->property("page").toInt()==14);CHECK(!root->findChild<QObject*>("exportCharacterButton")->property("enabled").toBool());CHECK(activate("aboutBackButton"));CHECK(root->property("page").toInt()==11);CHECK(activate("charactersAboutButton"));CHECK(root->property("page").toInt()==12);CHECK(!root->findChild<QObject*>("aboutPage")->findChild<QObject*>("exportCharacterButton"));CHECK(root->findChild<QObject*>("githubQr"));CHECK(activate("aboutBackButton"));
 bool created=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString("{\"name\":\"Settings UI demo\",\"className\":\"Wizard\",\"level\":3}"))));CHECK(created);waitForUi(root,100);CHECK(navigate(14));CHECK(!root->findChild<QObject*>("manualRefreshToggle")->property("enabled").toBool());CHECK(activate("refreshInterval"));auto input=root->findChild<QObject*>("refreshIntervalInput");CHECK(input);input->setProperty("text","2");CHECK(activate("refreshIntervalSave"));CHECK(settings()["interval"].toInt()==2);CHECK(root->findChild<QObject*>("manualRefreshToggle")->property("enabled").toBool());input->setProperty("text","1");CHECK(activate("refreshIntervalSave"));CHECK(settings()["interval"].toInt()==2);CHECK(!root->findChild<QObject*>("refreshSettingsError")->property("text").toString().isEmpty());input->setProperty("text","2");CHECK(activate("refreshIntervalSave"));
 refresh->setProperty("count",0);CHECK(navigate(0));CHECK(refresh->property("count").toInt()==0);CHECK(root->property("transitionsSinceRefresh").toInt()==1);CHECK(navigate(1));CHECK(refresh->property("count").toInt()==1);CHECK(root->property("transitionsSinceRefresh").toInt()==0);CHECK(navigate(1));CHECK(refresh->property("count").toInt()==1);
 CHECK(navigate(14));CHECK(activate("refreshNever"));refresh->setProperty("count",0);for(int page:{0,1,2,3})CHECK(navigate(page));CHECK(QMetaObject::invokeMethod(game,"rollDie",Q_ARG(int,20)));QTest::qWait(250);CHECK(refresh->property("count").toInt()==0);
 CHECK(navigate(14));CHECK(activate("manualRefreshToggle"));CHECK(settings()["manual"].toBool());CHECK(navigate(6));auto d20=root->findChild<QQuickItem*>("d20TapArea");CHECK(d20&&d20->isVisible());window.grabWindow();auto point=d20->mapToScene({d20->width()/2,d20->height()/2}).toPoint();QTest::mousePress(&window,Qt::LeftButton,{},point);QTest::qWait(850);QTest::mouseRelease(&window,Qt::LeftButton,{},point);QTest::qWait(100);CHECK(root->property("page").toInt()==6);CHECK(refresh->property("count").toInt()==1);
 CHECK(navigate(14));CHECK(activate("refreshAlways"));CHECK(!settings()["manual"].toBool());CHECK(!root->findChild<QObject*>("manualRefreshToggle")->property("enabled").toBool());CHECK(navigate(6));int before=refresh->property("count").toInt();window.grabWindow();QTest::mousePress(&window,Qt::LeftButton,{},point);QTest::qWait(850);QTest::mouseRelease(&window,Qt::LeftButton,{},point);QTest::qWait(200);CHECK(refresh->property("count").toInt()==before);

 for(int i=0;i<18;i++)CHECK(QMetaObject::invokeMethod(game,"upsertSpell",Q_ARG(int,-1),Q_ARG(QString,QString("Demo spell %1").arg(i)),Q_ARG(int,1),Q_ARG(QString,QString("Action")),Q_ARG(QString,QString("60 feet")),Q_ARG(QString,QString("1 minute")),Q_ARG(QString,QString("Custom")),Q_ARG(QString,QString("manual")),Q_ARG(bool,false)));
 auto viewport=root->findChild<QObject*>("mainViewport");CHECK(viewport);
 for(int page:{2,1,3,0,4,5,6,8,9,10,13})for(int destination:{14,12,11}){
  CHECK(navigate(page));auto baselineFrame=window.grabWindow();int paintsBefore=viewport->property("settledPaintCount").toInt();
  if(destination==11)CHECK(navigate(11));else{CHECK(QMetaObject::invokeMethod(root,destination==14?"openSettings":"openAbout"));waitForUi(root,100);QTest::qWait(100);}
  CHECK(root->property("page").toInt()==destination);
  if(destination==11)CHECK(navigate(page));else{CHECK(activate("aboutBackButton"));QTest::qWait(250);}
  CHECK(root->property("page").toInt()==page);CHECK(viewport->property("settledPaintCount").toInt()>paintsBefore);
  auto returnedFrame=window.grabWindow();auto viewportItem=qobject_cast<QQuickItem*>(viewport);int changedPixels=0;auto topLeft=viewportItem->mapToScene({0,0}).toPoint();
  for(int y=topLeft.y();y<qMin(returnedFrame.height(),topLeft.y()+int(viewportItem->height()));y++)for(int x=0;x<returnedFrame.width();x++)if((qGray(baselineFrame.pixel(x,y))<160)!=(qGray(returnedFrame.pixel(x,y))<160))changedPixels++;
  if(changedPixels>50){qWarning()<<"Rendered return mismatch"<<page<<destination<<changedPixels;baselineFrame.save("/home/root/apps/diceleaf/return-before.png");returnedFrame.save("/home/root/apps/diceleaf/return-after.png");}CHECK(changedPixels<=50);
  QVariant valid;CHECK(QMetaObject::invokeMethod(viewport,"validatePages",Q_RETURN_ARG(QVariant,valid)));if(!valid.toBool())qWarning()<<"Invalid return layout"<<page<<destination;CHECK(valid.toBool());
  auto sheets=viewport->property("sheets").value<QJSValue>().toVariant();CHECK(QMetaObject::invokeMethod(viewport,"rebuildPages"));CHECK(sheets==viewport->property("sheets").value<QJSValue>().toVariant());
 }
 qInfo()<<"PASS: Settings, About and Characters return paths preserve whole-block pagination across every normal character page";
 QQmlComponent paginationProbe(&engine);paginationProbe.setData("import QtQuick; PagedView {width:600;height:600;showControls:false;contentWidth:600;contentHeight:550;Rectangle {width:600;height:550}}",QUrl("qrc:/diceleaf-appload/PaginationProbe.qml"));
 auto probe=qobject_cast<QQuickItem*>(paginationProbe.create());CHECK(probe);probe->setParentItem(window.contentItem());QTest::qWait(100);probe->setProperty("showControls",true);QTest::qWait(100);
 QVariant validProbe;CHECK(QMetaObject::invokeMethod(probe,"validatePages",Q_RETURN_ARG(QVariant,validProbe)));CHECK(validProbe.toBool());CHECK(probe->property("pageCount").toInt()>1);delete probe;
 CHECK(navigate(14));window.grabWindow().save("/home/root/apps/diceleaf/settings-controls.png");CHECK(!warnings);delete entry;qInfo()<<"PASS: branded splash, separate About/Settings backup, interval validation/counts, Never mode including rolls, active-page no-op, D20 hold override and disabled manual option in every-transition mode";return 0;
}
