#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QRandomGenerator>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSignalSpy>
#include <functional>
#include <algorithm>
#define CHECK(x) do{if(!(x)){qCritical()<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;QQuickWindow window;window.resize(1404,1872);engine.setIncubationController(window.incubationController());
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));root->setParentItem(window.contentItem());root->setSize({1404,1872});window.show();waitForUi(root);
 auto game=root->property("game").value<QObject*>();CHECK(game);QString gear,spells,counters;
 for(int i=0;i<20;i++){gear+=QString("Sample gear %1 | 1 | 1\n").arg(i);spells+=QString("Sample spell %1 | 1\n").arg(i);if(i<8)counters+=QString("Sample feature %1 | 3 | long\n").arg(i);}
 QJsonObject draft{{"name","Roll performance demo"},{"className","Wizard"},{"level",5},{"maxHP",30},{"gear",gear},{"spells",spells},{"resources",counters}};
 bool created=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString::fromUtf8(QJsonDocument(draft).toJson()))));CHECK(created);waitForUi(root);
 CHECK(QMetaObject::invokeMethod(game,"upsertAttack",Q_ARG(int,0),Q_ARG(QString,QString("Benchmark attack")),Q_ARG(int,3),Q_ARG(QString,QString("1d8+2")),Q_ARG(QString,QString("Piercing")),Q_ARG(QString,QString(""))));
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,6));waitForUi(root);window.grabWindow();
 QElapsedTimer warm;warm.start();bool ready=false;while(!ready){ready=true;for(int i=0;i<15;i++){if(i==7)continue;auto pane=root->findChild<QObject*>("cachedScreen"+QString::number(i));if(!pane||pane->property("status").toInt()!=1)ready=false;}if(ready&&qEnvironmentVariableIntValue("REDICEABLE_WARM_DIALOGS")){for(const auto&name:{"editorOverlay","ruleReader","armorTrainingPopup","carryPopup","hpPopup","defensePopup","savingThrowPopup","spellcastingPopup","spellItemPopup","proficiencyPopup","restWizard","exhaustionPopup","conditionsPopup","coinPopup","profileEditor","profileDetails","notebookRenameNotice","deleteCharacterDialog","addEntryPopup","catalogPicker","characterCreator","notesSetup","rollDetails"}){auto view=root->findChild<QObject*>(QString(name)+"Loader");if(!view||!view->property("ready").toBool())ready=false;}}CHECK(warm.elapsed()<60000);if(!ready)QTest::qWait(20);}
 QElapsedTimer timer;timer.start();volatile quint32 sum=0;for(int i=0;i<100000;i++)sum+=QRandomGenerator::global()->bounded(20)+1;qInfo()<<"RNG average_us"<<timer.nsecsElapsed()/1e8<<"checksum"<<sum;
 auto report=[](QString name,QVector<double> values){std::sort(values.begin(),values.end());qInfo().noquote()<<name<<"median_ms"<<values[values.size()/2]<<"max_ms"<<values.last();};
 struct Case{QString name;int page;std::function<bool()> roll;std::function<void()> prepare;};
 const QList<Case> cases={
  {"quick_d20",6,[&](){return QMetaObject::invokeMethod(game,"rollDie",Q_ARG(int,20));}},
  {"sheet_ability",0,[&](){return QMetaObject::invokeMethod(game,"rollD20",Q_ARG(int,3),Q_ARG(int,0));}},
  {"advantage",0,[&](){return QMetaObject::invokeMethod(game,"rollD20",Q_ARG(int,3),Q_ARG(int,1));}},
  {"initiative",1,[&](){return QMetaObject::invokeMethod(game,"rollInitiative");}},
  {"combat_attack",1,[&](){return QMetaObject::invokeMethod(game,"rollAttack",Q_ARG(int,0));},[&](){QMetaObject::invokeMethod(game,"nextTurn");QTest::qWait(200);window.grabWindow();}}
 };
 for(const auto&test:cases){
  QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,test.page));waitForUi(root,200);window.grabWindow();QSignalSpy updates(game,SIGNAL(changed())),actions(game,SIGNAL(actionChanged()));QVector<double> invoke,frames;int rollUpdates=0,rollActions=0;
  for(int i=0;i<12;i++){if(test.prepare)test.prepare();int beforeUpdates=updates.count(),beforeActions=actions.count();timer.restart();CHECK(test.roll());rollUpdates+=updates.count()-beforeUpdates;rollActions+=actions.count()-beforeActions;invoke.append(timer.nsecsElapsed()/1e6);QCoreApplication::processEvents();window.grabWindow();frames.append(timer.nsecsElapsed()/1e6);CHECK(root->findChild<QObject*>("rollTotal")->property("text").toString()==game->property("lastAction").toMap()["roll"].toMap()["total"].toString());if(test.name=="combat_attack")CHECK(root->findChild<QObject*>("combatTurnStatus")->property("text").toString().contains("ACTION: USED"));QTest::qWait(450);}
  report(test.name+"_invoke",invoke);report(test.name+"_first_frame",frames);qInfo()<<"notifications"<<test.name<<"character"<<rollUpdates<<"action"<<rollActions;
 }
 delete root;return 0;
}
