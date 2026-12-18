#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QJSValue>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#define CHECK(x) do{if(!(x)){qCritical()<<"Interaction check"<<__LINE__<<#x;return 1;}}while(0)
static QVariant plain(QVariant v){return v.metaType().id()==qMetaTypeId<QJSValue>()?v.value<QJSValue>().toVariant():v;}
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);bool baseline=app.arguments().contains("--baseline");QTemporaryDir data;qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});engine.setIncubationController(window.incubationController());QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();waitForUi(root,100);auto game=root->property("game").value<QObject*>();CHECK(game);bool ok=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString(R"({"name":"Response test","className":"Wizard","level":4,"maxHP":25})"))));CHECK(ok);
 if(app.arguments().contains("--journal")){CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("journal"))));CHECK(ok);}
 for(int page:{1,2,3,4}){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));waitForUi(root,100);}window.grabWindow();QTest::qWait(200);
 QSignalSpy changes(game,SIGNAL(changed())),cards(game,SIGNAL(charactersChanged()));QElapsedTimer timer;timer.start();CHECK(QMetaObject::invokeMethod(game,"setGuideTargetLevel",Q_ARG(int,6)));qint64 setter=timer.elapsed();QCoreApplication::processEvents();window.grabWindow();qInfo()<<"LEVEL NEXT benchmark: setter"<<setter<<"ms; rendered"<<timer.elapsed()<<"ms; broad character notifications"<<changes.count();
 if(baseline){delete root;return 0;}CHECK(changes.count()==0);CHECK(game->property("classLevelingGuide").toMap()["target"].toInt()==6);
 auto find=[&](const char*name){return root->findChild<QObject*>(name);};auto next=find("nextGuideLevel");CHECK(next);CHECK(QMetaObject::invokeMethod(next,"activated"));auto guide=find("levelGuide");CHECK(guide&&guide->property("changingLevel").toBool());QTest::qWait(300);CHECK(!guide->property("changingLevel").toBool());CHECK(game->property("classLevelingGuide").toMap()["target"].toInt()==7);QTest::qWait(450);CHECK(changes.count()==0&&cards.count()==0);QFile saved(data.path()+"/character.json");CHECK(saved.open(QIODevice::ReadOnly));CHECK(QJsonDocument::fromJson(saved.readAll()).object()["levelGuide"].toObject()["selectedLevel"].toInt()==7);CHECK(QMetaObject::invokeMethod(game,"undoLastAction"));CHECK(game->property("classLevelingGuide").toMap()["target"].toInt()==6);
 auto picker=openDeferred(root,"catalogPicker","open('spell','Wizard',4,false,'')");CHECK(picker);auto query=find("catalogQuery");CHECK(query);auto rows=plain(picker->property("results"));CHECK(!rows.toList().isEmpty());for(QString text:{"z","zz","zzzxmissing"})query->setProperty("value",text);QTest::qWait(80);CHECK(plain(picker->property("results"))==rows);CHECK(picker->property("appliedQuery").toString().isEmpty());CHECK(QMetaObject::invokeMethod(query->findChild<QObject*>("submitSearch"),"activated"));CHECK(picker->property("appliedQuery")=="zzzxmissing");CHECK(plain(picker->property("results")).toList().isEmpty());CHECK(QMetaObject::invokeMethod(picker,"close"));
 for(auto test:QList<QPair<int,QString>>{{5,"libraryQuery"},{8,"featureQuery"}}){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,test.first)));waitForUi(root,100);auto field=root->findChild<QObject*>(test.second);CHECK(field);QObject*page=field->parent();while(page&&!page->property("appliedQuery").isValid())page=page->parent();CHECK(page);field->setProperty("value","zzzxmissing");CHECK(page->property("appliedQuery").toString().isEmpty());CHECK(QMetaObject::invokeMethod(field->findChild<QObject*>("submitSearch"),"activated"));CHECK(page->property("appliedQuery")=="zzzxmissing");}
 auto rest=openDeferred(root,"restWizard","open(true)");CHECK(rest);auto search=find("restSearch");CHECK(search);search->setProperty("value","zzzxmissing");CHECK(rest->property("query").toString().isEmpty());CHECK(QMetaObject::invokeMethod(search->findChild<QObject*>("submitSearch"),"activated"));CHECK(rest->property("query")=="zzzxmissing");CHECK(QMetaObject::invokeMethod(rest,"close"));
 CHECK(!warnings);delete root;qInfo()<<"PASS: guide-only updates, deferred NEXT feedback, and explicit search submission in spell/equipment catalog, Library, Features and Rest";return 0;
}
