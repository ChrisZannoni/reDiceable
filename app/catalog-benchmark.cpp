#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <algorithm>
#define CHECK(x) do{if(!(x)){qCritical()<<"Catalog benchmark"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;QQuickWindow window;window.resize(1404,1872);engine.setIncubationController(window.incubationController());QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));root->setParentItem(window.contentItem());root->setSize({1404,1872});window.show();waitForUi(root);
 auto game=root->property("game").value<QObject*>();CHECK(game);bool ok=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Catalog demo\",\"className\":\"Wizard\",\"level\":5}"))));CHECK(ok);if(!qEnvironmentVariable("REDICEABLE_UI_THEME").isEmpty()){bool styled=false;CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,styled),Q_ARG(QString,qEnvironmentVariable("REDICEABLE_UI_THEME"))));CHECK(styled);}waitForUi(root);
 auto picker=root->findChild<QObject*>("catalogPickerLoader");CHECK(picker);QElapsedTimer timer;
 if(qEnvironmentVariableIntValue("REDICEABLE_CATALOG_PRELOAD")){
  QTest::qWait(300);auto refresh=root->property("refreshService").value<QObject*>();CHECK(refresh);refresh->setProperty("count",0);auto before=game->property("character");
  timer.start();while(timer.elapsed()<60000){auto item=picker->property("item").value<QObject*>();bool ready=item&&item->property("preparedClass").toString()=="Wizard"&&item->property("preparedLevel").toInt()==5;
   if(qEnvironmentVariableIntValue("REDICEABLE_PRELOAD_ALL")){for(const auto&name:{"editorOverlay","ruleReader","armorTrainingPopup","carryPopup","hpPopup","defensePopup","savingThrowPopup","spellcastingPopup","spellItemPopup","proficiencyPopup","restWizard","exhaustionPopup","conditionsPopup","coinPopup","profileEditor","profileDetails","notebookRenameNotice","deleteCharacterDialog","addEntryPopup","catalogPicker","characterCreator","notesSetup","rollDetails"}){auto view=root->findChild<QObject*>(QString(name)+"Loader");if(!view||!view->property("ready").toBool())ready=false;else CHECK(!view->property("item").value<QObject*>()->property("visible").toBool());}}
   CHECK(root->property("loadingMessage").toString().isEmpty());if(ready)break;QTest::qWait(20);}
  qInfo()<<"BACKGROUND ready"<<(picker->property("item").value<QObject*>()!=nullptr)<<"wait_ms"<<timer.elapsed();CHECK(timer.elapsed()<60000);CHECK(game->property("character")==before);CHECK(refresh->property("count").toInt()==0);
 }
 auto background=root->findChild<QObject*>("backgroundPreloadTimer");CHECK(background);QMetaObject::invokeMethod(background,"stop");QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,5));waitForUi(root,100);QMetaObject::invokeMethod(background,"stop");
 for(QString kind:{"spell","spell","item","spell"}){
  timer.restart();CHECK(QMetaObject::invokeMethod(root,"openCatalog",Q_ARG(QVariant,kind),Q_ARG(QVariant,QString()),Q_ARG(QVariant,false)));auto call=timer.elapsed();const bool loading=!root->property("loadingMessage").toString().isEmpty();waitForUi(root);window.grabWindow();auto elapsed=timer.elapsed();auto item=picker->property("item").value<QObject*>();CHECK(item&&item->property("kind").toString()==kind);
  if(!qEnvironmentVariable("REDICEABLE_CATALOG_CAPTURE_DIR").isEmpty()){auto folder=qEnvironmentVariable("REDICEABLE_CATALOG_CAPTURE_DIR");CHECK(QDir().mkpath(folder));CHECK(window.grabWindow().save(folder+"/catalog-"+kind+".png"));}
  qInfo()<<"CATALOG"<<kind<<"call_ms"<<call<<"first_frame_ms"<<elapsed<<"loading"<<loading;auto next=root->findChild<QObject*>("catalogNext");CHECK(next);timer.restart();CHECK(QMetaObject::invokeMethod(next,"activated"));auto pageCall=timer.elapsed();QTest::qWait(32);window.grabWindow();qInfo()<<"PAGING"<<kind<<"call_ms"<<pageCall<<"frame_ms"<<timer.elapsed();CHECK(QMetaObject::invokeMethod(root->findChild<QObject*>("catalogPrevious"),"activated"));QTest::qWait(40);
  CHECK(QMetaObject::invokeMethod(picker,"close"));QTest::qWait(250);QMetaObject::invokeMethod(background,"stop");
 }
 QVector<double> native;
 for(int i=0;i<10;i++){QVariantList entries;timer.restart();CHECK(QMetaObject::invokeMethod(game,"catalogEntries",Q_RETURN_ARG(QVariantList,entries),Q_ARG(QString,QString("spell")),Q_ARG(QString,QString()),Q_ARG(QString,QString("Wizard")),Q_ARG(int,3)));native.append(timer.nsecsElapsed()/1e6);CHECK(!entries.isEmpty());}
 std::sort(native.begin(),native.end());qInfo()<<"Native query median_ms"<<native[native.size()/2];delete root;return 0;
}
