#include "UiTestWait.h"
#include <QDir>
#include <functional>
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QFile>
#include <QJSValue>
#define CHECK(x) do{if(!(x)){qCritical()<<"Warlock viewport check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QJsonArray spells;for(int i=0;i<14;i++)spells.append(QJsonObject{{"name",QString("Demo spell %1").arg(i)},{"level",i<4?0:1},{"time","Action"},{"range","60 feet"},{"duration","1 minute"},{"source","Custom"},{"casting",i<4?"atwill":"pact"}});
 QJsonArray resources;for(int i=0;i<4;i++)resources.append(QJsonObject{{"name",QString("Demo feature %1").arg(i)},{"max",1},{"used",0},{"reset","long"}});
 QJsonArray abilities;for(QString name:{"STR","DEX","CON","INT","WIS","CHA"})abilities.append(QJsonObject{{"name",name},{"score",12},{"modifier",1},{"save",1}});
 QJsonObject fixture{{"characterId","01234567-89ab-4cde-8fab-0123456789ab"},{"name","Viewport demo"},{"genericCharacter",false},{"className","Warlock"},{"classLevel","Warlock 4"},{"level",4},{"maxHP",25},{"hp",25},{"pactMax",2},{"pactLevel",2},{"pactUsed",0},{"abilities",abilities},{"spells",spells},{"resources",resources}};
 QFile file(data.path()+"/character.json");CHECK(file.open(QIODevice::WriteOnly));file.write(QJsonDocument(fixture).toJson());file.close();
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){warnings=true;qWarning()<<errors;});QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});engine.setIncubationController(window.incubationController());QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());auto refresh=stub.create();root->setProperty("refreshService",QVariant::fromValue(refresh));window.show();waitForUi(root,200);if(!qEnvironmentVariable("REDICEABLE_UI_THEME").isEmpty()){bool styled=false;auto game=root->property("game").value<QObject*>();CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,styled),Q_ARG(QString,qEnvironmentVariable("REDICEABLE_UI_THEME"))));CHECK(styled);QTest::qWait(200);}
 auto navigate=[&](int page){bool ok=QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,200);QTest::qWait(250);waitForRefresh(root);return ok;};
 auto click=[&](const char*name){auto item=root->findChild<QQuickItem*>(name);if(!item||!item->isVisible())return false;QTest::mouseClick(&window,Qt::LeftButton,{},item->mapToScene({item->width()/2,item->height()/2}).toPoint());waitForUi(root,200);QTest::qWait(250);waitForRefresh(root);return true;};
 auto view=root->findChild<QQuickItem*>("mainViewport");auto clip=root->findChild<QQuickItem*>("pagedViewport");CHECK(view&&clip);CHECK(navigate(2));CHECK(view->property("pageCount").toInt()>1);if(qEnvironmentVariable("REDICEABLE_UI_THEME")=="journal"){auto pips=root->findChild<QQuickItem*>("pactIndicators"),label=root->findChild<QQuickItem*>("spellcastingSummary");CHECK(pips&&label);CHECK(pips->mapToItem(view,{0,pips->height()}).y()<label->mapToItem(view,{0,label->property("baselineOffset").toDouble()}).y()-label->property("font").value<QFont>().pixelSize()+2);}
 // No grabWindow calls until all transitions finish: grabbing can force a full
 // render and conceal the native stale-clip defect being tested.
 for(int destination:{14,12,14}){
  CHECK(click("moreButton"));CHECK(click(destination==14?"settingsMenuItem":"aboutMenuItem"));CHECK(root->property("page").toInt()==destination);
  CHECK(qAbs(clip->height()-view->property("availableHeight").toDouble())<1);
  refresh->setProperty("count",0);CHECK(click("aboutBackButton"));CHECK(root->property("page").toInt()==2);CHECK(refresh->property("count").toInt()==1);
  CHECK(qAbs(clip->height()-view->property("availableHeight").toDouble())<1);QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());
  auto sheets=view->property("sheets").value<QJSValue>().toVariant();CHECK(QMetaObject::invokeMethod(view,"turnPage",Q_ARG(QVariant,1)));QTest::qWait(200);CHECK(QMetaObject::invokeMethod(view,"turnPage",Q_ARG(QVariant,-1)));QTest::qWait(200);CHECK(sheets==view->property("sheets").value<QJSValue>().toVariant());
 }
 window.grabWindow().save("/home/root/apps/diceleaf/warlock-viewport-return.png");
 if(qEnvironmentVariable("REDICEABLE_UI_THEME")=="journal"){
  auto folder=qEnvironmentVariable("REDICEABLE_SPELL_CAPTURE_DIR");if(!folder.isEmpty())CHECK(QDir().mkpath(folder));
  for(int sheet=0;sheet<view->property("pageCount").toInt();sheet++){
   QTest::qWait(120);window.grabWindow();auto spans=view->property("sheets").value<QJSValue>().toVariant().toList();if(sheet+1<spans.size())CHECK(view->property("contentY").toDouble()+view->property("paintSpan").toDouble()<=spans[sheet+1].toMap()["start"].toDouble()+.1);std::function<bool(QQuickItem*)> inkVisible=[&](QQuickItem*item){if(!item->isVisible())return true;if(item->property("journalTranslation").isValid()&&!item->property("text").toString().isEmpty()){
    double layoutTop=item->mapToItem(clip,{0,0}).y()-item->property("journalTranslation").toDouble();auto ink=item->property("journalInkBounds").toRectF();double glyphTop=item->mapToItem(clip,{0,item->property("baselineOffset").toDouble()+ink.y()}).y();if(layoutTop>=-1&&layoutTop<view->property("pageSpan").toDouble()&&glyphTop<-.8){qWarning()<<"Clipped page-start text"<<item->property("text")<<layoutTop<<glyphTop;return false;}}
    for(auto child:item->childItems())if(!inkVisible(child))return false;return true;};CHECK(inkVisible(clip));if(!folder.isEmpty())CHECK(window.grabWindow().save(folder+"/spells-"+QString::number(sheet+1)+".png"));CHECK(QMetaObject::invokeMethod(view,"turnPage",Q_ARG(QVariant,1)));
  }
 }
 CHECK(!warnings);delete root;qInfo()<<"PASS: legacy Warlock with four features and fourteen spells, actual ellipsis/Back taps, full-height native clip through Settings/About, no intermediate forced renders, one clearing refresh and stable page-turn bounds";return 0;
}
