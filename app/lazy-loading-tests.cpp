#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QImage>
#include <functional>
#define CHECK(x) do{if(!(x)){qCritical()<<"Lazy UI check"<<__LINE__<<#x;return 1;}}while(0)
static bool await(const std::function<bool()>&condition){QElapsedTimer timer;timer.start();while(!condition()){if(timer.elapsed()>15000)return false;QTest::qWait(10);}return true;}
static QQuickItem*button(QQuickItem*item,const QString&label){if(item->isVisible()&&item->property("label").toString()==label)return item;for(auto child:item->childItems())if(auto found=button(child,label))return found;return nullptr;}
static bool perform(QObject*proxy,const QString&method,const QVariantList&args={}){return proxy&&QMetaObject::invokeMethod(proxy,"perform",Q_ARG(QVariant,method),Q_ARG(QVariant,args),Q_ARG(QVariant,QVariant()));}
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data,notebooks,rules;CHECK(data.isValid()&&notebooks.isValid()&&rules.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("REDICEABLE_NOTEBOOK_DIR",notebooks.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QImage image(1058,1394,QImage::Format_RGB32);image.fill(Qt::white);CHECK(image.save(rules.path()+"/p0001.png"));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){for(const auto&error:errors){if(error.toString().contains("MissingTestOverlay.qml"))continue;warnings=true;qWarning()<<error;}});
 QQuickWindow window;window.resize(1404,1872);engine.setIncubationController(window.incubationController());
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Startup.qml"));auto entry=qobject_cast<QQuickItem*>(component.create());if(!entry)qCritical()<<component.errors();CHECK(entry);CHECK(!entry->findChild<QObject*>("reDiceableMain"));CHECK(entry->findChildren<QObject*>().size()<25);
 entry->setParentItem(window.contentItem());entry->setSize({1404,1872});window.show();auto application=entry->findChild<QObject*>("applicationLoader");CHECK(application);CHECK(await([&](){return application->property("status").toInt()==1;}));
 auto root=qobject_cast<QQuickItem*>(application->property("item").value<QObject*>());CHECK(root);QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));waitForUi(root,40);window.grabWindow();
 CHECK(root->property("page").toInt()==11);CHECK(!root->findChild<QObject*>("characterCreator"));CHECK(!root->findChild<QObject*>("catalogPicker"));CHECK(!root->findChild<QObject*>("nativeInkRenderer"));
 auto proxy=[&](const char*name){return root->findChild<QObject*>(QString(name)+"Loader");};
 const QList<QByteArray> names={"editorOverlay","ruleReader","armorTrainingPopup","carryPopup","hpPopup","defensePopup","savingThrowPopup","spellcastingPopup","spellItemPopup","proficiencyPopup","restWizard","exhaustionPopup","conditionsPopup","coinPopup","profileEditor","profileDetails","notebookRenameNotice","deleteCharacterDialog","addEntryPopup","catalogPicker","characterCreator","notesSetup","rollDetails"};
 for(const auto&name:names){CHECK(proxy(name));CHECK(!proxy(name)->property("item").value<QObject*>());}
 // Prioritize the three main play tabs before any catalog or secondary pane.
 auto coordinator=root->findChild<QObject*>("screenLoader");auto preloadTimer=root->findChild<QObject*>("backgroundPreloadTimer");CHECK(coordinator&&preloadTimer);
 for(int expected:{1,2,3}){
  CHECK(QMetaObject::invokeMethod(preloadTimer,"stop"));root->setProperty("lastActivity",0);
  CHECK(QMetaObject::invokeMethod(coordinator,"preloadNext"));
  CHECK(await([&](){auto pane=root->findChild<QObject*>("cachedScreen"+QString::number(expected));return pane&&pane->property("status").toInt()==1;}));
  CHECK(QMetaObject::invokeMethod(preloadTimer,"stop"));
  CHECK(!proxy("catalogPicker")->property("item").value<QObject*>());
  for(int later=expected+1;later<=3;later++)CHECK(!root->findChild<QObject*>("cachedScreen"+QString::number(later)));
  CHECK(!root->findChild<QObject*>("cachedScreen6"));CHECK(!root->findChild<QObject*>("cachedScreen14"));
 }
 CHECK(QMetaObject::invokeMethod(root,"pauseBackground"));
 qInfo()<<"PASS: background preload priority is Combat, Spells, Inventory before catalog and secondary pages";
 auto createButton=root->findChild<QQuickItem*>("newCharacterButton");if(!createButton){for(int i=0;i<15;i++){auto pane=root->findChild<QObject*>("cachedScreen"+QString::number(i));qInfo()<<"pane"<<i<<pane<<(pane?pane->property("status"):QVariant())<<(pane?pane->property("item"):QVariant());}qInfo()<<"page state"<<root->property("page")<<root->property("navigationBusy")<<root->property("loadingMessage");}CHECK(createButton);QTest::mouseClick(&window,Qt::LeftButton,{},createButton->mapToScene({createButton->width()/2,createButton->height()/2}).toPoint());CHECK(createButton->property("loading").toBool());CHECK(root->property("loadingMessage").toString().contains("CHARACTER CREATION"));waitForUi(root);
 auto creator=proxy("characterCreator")->property("item").value<QObject*>();CHECK(creator&&creator->property("visible").toBool());CHECK(!createButton->property("loading").toBool());
 QQmlExpression choose(qmlContext(creator),creator,"chooseClass('Wizard')");choose.evaluate();CHECK(!choose.hasError());
 CHECK(QMetaObject::invokeMethod(creator,"guidedSpellsRequested",Q_ARG(QString,"cantrips"),Q_ARG(QString,"Wizard"),Q_ARG(int,0),Q_ARG(int,0),Q_ARG(QString,"Choose a cantrip")));waitForUi(root);
 auto catalog=proxy("catalogPicker")->property("item").value<QObject*>();CHECK(catalog&&catalog->property("maxLevel").toInt()==0&&catalog->property("lockFilters").toBool());CHECK(catalog->property("selectionPrompt").toString()=="Choose a cantrip");
 QMetaObject::invokeMethod(proxy("catalogPicker"),"close");QMetaObject::invokeMethod(proxy("characterCreator"),"close");
 CHECK(perform(proxy("characterCreator"),"open"));CHECK(proxy("characterCreator")->property("item").value<QObject*>()==creator);CHECK(root->property("loadingMessage").toString().isEmpty());QMetaObject::invokeMethod(proxy("characterCreator"),"close");
 auto game=root->property("game").value<QObject*>();CHECK(game);bool ok=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Lazy demo\",\"className\":\"Wizard\",\"level\":3}"))));CHECK(ok);waitForUi(root);CHECK(root->property("page").toInt()==0);
 for(const auto&label:{QString("COMBAT"),QString("SPELLS"),QString("INVENTORY")}){
  const int pageIndex=label=="COMBAT"?1:label=="SPELLS"?2:3;auto cachedBefore=root->findChild<QObject*>("cachedScreen"+QString::number(pageIndex));const bool readyBefore=cachedBefore&&cachedBefore->property("status").toInt()==1;window.grabWindow();auto target=button(root,label);CHECK(target);QTest::mouseClick(&window,Qt::LeftButton,{},target->mapToScene({target->width()/2,target->height()/2}).toPoint());CHECK(target->property("loading").toBool()==!readyBefore);if(!readyBefore)CHECK(root->property("loadingMessage").toString().contains(label));waitForUi(root);CHECK(!target->property("loading").toBool());
 }
 // An editor's visual host must remain valid before the overlay is created.
 auto inventory=root->findChild<QObject*>("inventoryScreen");CHECK(inventory);CHECK(QMetaObject::invokeMethod(inventory,"editItem",Q_ARG(QVariant,-1)));waitForUi(root);CHECK(proxy("editorOverlay")->property("item").value<QObject*>());QMetaObject::invokeMethod(proxy("editorOverlay"),"close");
 // Cancelling a pending first load must not instantiate it later.
 CHECK(perform(proxy("hpPopup"),"open"));CHECK(proxy("hpPopup")->property("loading").toBool());QMetaObject::invokeMethod(proxy("hpPopup"),"close");QTest::qWait(220);CHECK(!proxy("hpPopup")->property("item").value<QObject*>());CHECK(root->property("loadingMessage").toString().isEmpty());
 CHECK(perform(proxy("hpPopup"),"open"));CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Second demo\",\"className\":\"Fighter\",\"level\":2}"))));CHECK(ok);waitForUi(root);CHECK(!proxy("hpPopup")->property("item").value<QObject*>());
 CHECK(QMetaObject::invokeMethod(root,"openNotes"));CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Third demo\",\"className\":\"Bard\",\"level\":2}"))));CHECK(ok);waitForUi(root,220);CHECK(root->property("loadingMessage").toString().isEmpty());CHECK(!proxy("notesSetup")->property("item").value<QObject*>());
 CHECK(QMetaObject::invokeMethod(game,"addCatalogEntry",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("magic:cloakofprotection")),Q_ARG(int,1)));CHECK(ok);
 proxy("ruleReader")->setProperty("viewProperties",QVariantMap{{"scaleUnit",1},{"libraryDirectory",rules.path()}});
 for(const auto&name:names){
  const QString key=QString::fromUtf8(name);QString method="open";QVariantList args;
  if(key=="editorOverlay"||key=="characterCreator")continue;
  if(key=="ruleReader"){method="show";args={1,"Demo page",""};}
  else if(key=="savingThrowPopup"||key=="spellItemPopup")args={0};
  else if(key=="restWizard")args={false};
  else if(key=="coinPopup")args={"GP"};
  else if(key=="profileEditor"){method="openEditor";args={"identity","Character details",QVariantList{},-1};}
  else if(key=="profileDetails"){method="show";args={"Demo","Example details","SRD","identity",QVariantList{},-1};}
  else if(key=="notebookRenameNotice")args={"Lazy demo"};
  else if(key=="deleteCharacterDialog")args={game->property("activeCharacterId"),"Lazy demo"};
  else if(key=="addEntryPopup")args={"item",QVariant()};
  else if(key=="catalogPicker")args={"spell","Wizard",3,false,""};
  CHECK(perform(proxy(name),method,args));waitForUi(root);auto item=proxy(name)->property("item").value<QObject*>();CHECK(item);CHECK(item->property("visible").toBool());if(key=="savingThrowPopup")CHECK(item->property("abilityIndex").toInt()==0);QMetaObject::invokeMethod(proxy(name),"close");
 }
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,1));QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,2));waitForUi(root);CHECK(root->property("page").toInt()==2);
 // Unprepared queries show feedback; prepared normal queries open immediately.
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,5)));waitForUi(root);window.grabWindow();
 auto retainedCatalog=proxy("catalogPicker")->property("item").value<QObject*>();CHECK(retainedCatalog);
 for(const auto&label:{QString("ADD SPELLS"),QString("ADD EQUIPMENT"),QString("ADD SPELLS")}){
  const QString kind=label=="ADD SPELLS"?"spell":"item";QQmlExpression prepared(qmlContext(root),root,"overlays.catalogPicker.item.canRunImmediately('open',['"+kind+"',catalogClass(),Number(c.level)||1,false,''])");const bool immediate=prepared.evaluate().toBool();CHECK(!prepared.hasError());
  auto target=button(root,label);CHECK(target);window.grabWindow();QTest::mouseClick(&window,Qt::LeftButton,{},target->mapToScene({target->width()/2,target->height()/2}).toPoint());
  CHECK(target->property("loading").toBool()==!immediate);CHECK(root->property("loadingMessage").toString().isEmpty()==immediate);waitForUi(root);
  CHECK(!target->property("loading").toBool());CHECK(proxy("catalogPicker")->property("item").value<QObject*>()==retainedCatalog);CHECK(retainedCatalog->property("visible").toBool());CHECK(retainedCatalog->property("kind").toString()==(label=="ADD SPELLS"?"spell":"item"));
  CHECK(QMetaObject::invokeMethod(proxy("catalogPicker"),"close"));
 }
 // Leaving one screen idle must warm every normal pane without a loading veil.
 QElapsedTimer warming;warming.start();
 auto allReady=[&](){for(int i=0;i<15;i++){if(i==7)continue;auto pane=root->findChild<QObject*>("cachedScreen"+QString::number(i));if(!pane||pane->property("status").toInt()!=1)return false;}for(const auto&name:names)if(!proxy(name)->property("ready").toBool())return false;return true;};
 while(!allReady()){CHECK(root->property("loadingMessage").toString().isEmpty());CHECK(warming.elapsed()<60000);QTest::qWait(40);}
 CHECK(!root->findChild<QObject*>("nativeInkRenderer"));
 QSignalSpy loadingMessages(root,SIGNAL(loadingMessageChanged()));
 for(int page:{0,1,2,3,6,13,8,9,10,4,5,11,12,0}){
  auto pane=root->findChild<QObject*>("cachedScreen"+QString::number(page));auto retained=pane->property("item").value<QObject*>();CHECK(retained);
  CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));CHECK(root->property("page").toInt()==page);CHECK(root->property("loadingMessage").toString().isEmpty());CHECK(pane->property("item").value<QObject*>()==retained);
  QTest::qWait(30);
 }
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,5)));waitForUi(root);window.grabWindow();
 for(const auto&label:{QString("ADD SPELLS"),QString("ADD EQUIPMENT"),QString("ADD SPELLS")}){
  auto target=button(root,label);CHECK(target);window.grabWindow();QTest::mouseClick(&window,Qt::LeftButton,{},target->mapToScene({target->width()/2,target->height()/2}).toPoint());CHECK(!target->property("loading").toBool());CHECK(root->property("loadingMessage").toString().isEmpty());CHECK(QMetaObject::invokeMethod(proxy("catalogPicker"),"close"));
 }
 CHECK(loadingMessages.count()==0);
 // Active navigation must preserve position/focus and schedule no clearing flash.
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,3)));waitForUi(root,100);QTest::qWait(250);
 auto viewport=root->findChild<QObject*>("mainViewport");auto refresh=root->property("refreshService").value<QObject*>();CHECK(viewport&&refresh);viewport->setProperty("contentY",23);QTest::qWait(250);const auto position=viewport->property("contentY");refresh->setProperty("count",0);
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,3)));auto activeInventory=button(root,"INVENTORY");CHECK(activeInventory&&!activeInventory->property("acceptsTap").toBool());window.grabWindow();QTest::mouseClick(&window,Qt::LeftButton,{},activeInventory->mapToScene({activeInventory->width()/2,activeInventory->height()/2}).toPoint());QTest::qWait(250);CHECK(viewport->property("contentY")==position);CHECK(refresh->property("count").toInt()==0);
 CHECK(QMetaObject::invokeMethod(game,"setTypedNotesOnNav",Q_RETURN_ARG(bool,ok),Q_ARG(bool,true)));CHECK(ok);CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,13)));waitForUi(root,100);auto body=root->findChild<QQuickItem*>("typedPageBody");CHECK(body);body->forceActiveFocus();QTest::qWait(250);refresh->setProperty("count",0);auto activeNotes=button(root,"TYPED NOTES");CHECK(activeNotes&&!activeNotes->property("acceptsTap").toBool());window.grabWindow();QTest::mouseClick(&window,Qt::LeftButton,{},activeNotes->mapToScene({activeNotes->width()/2,activeNotes->height()/2}).toPoint());QTest::qWait(250);CHECK(body->hasActiveFocus());CHECK(refresh->property("count").toInt()==0);
 // Selecting the current ellipsis destination closes only the menu and clears once.
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,8)));waitForUi(root,100);QTest::qWait(250);viewport->setProperty("contentY",23);QTest::qWait(250);const auto menuPosition=viewport->property("contentY");CHECK(QMetaObject::invokeMethod(root->findChild<QObject*>("moreButton"),"activated"));QTest::qWait(220);refresh->setProperty("count",0);CHECK(QMetaObject::invokeMethod(root->findChild<QObject*>("featuresMenuItem"),"activated"));QTest::qWait(250);CHECK(!root->property("moreOpen").toBool());CHECK(root->property("page").toInt()==8);CHECK(viewport->property("contentY")==menuPosition);CHECK(refresh->property("count").toInt()==1);
 // Every main pane has loading feedback and completes without binding warnings.
 for(int page=0;page<15;++page){QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,25);CHECK(root->property("page").toInt()==page);CHECK(!root->property("loadingError").toBool());}
 // A missing optional screen is recoverable, without trapping the app under a loading veil.
 QQmlComponent failureComponent(&engine);failureComponent.setData("import QtQuick; import \"qrc:/diceleaf-appload\"; DeferredOverlay {viewSource: \"qrc:/diceleaf-appload/MissingTestOverlay.qml\";loadingTitle: \"test\"}",QUrl());auto failure=qobject_cast<QQuickItem*>(failureComponent.create());CHECK(failure);failure->setParentItem(root);failure->setSize(root->size());failure->setProperty("coordinator",QVariant::fromValue(root));CHECK(perform(failure,"open"));CHECK(await([&](){return root->property("loadingError").toBool();}));CHECK(!failure->property("loading").toBool());root->setProperty("loadingMessage","");root->setProperty("loadingError",false);
 failure->setProperty("viewSource",QUrl("qrc:/diceleaf-appload/CoinPopup.qml"));failure->setProperty("viewProperties",QVariantMap{{"scaleUnit",1},{"game",QVariant::fromValue(game)}});CHECK(perform(failure,"open",{"GP"}));waitForUi(root);CHECK(failure->property("item").value<QObject*>());QMetaObject::invokeMethod(failure,"close");delete failure;
 QSignalSpy closed(entry,SIGNAL(close()));CHECK(QMetaObject::invokeMethod(root,"close"));CHECK(closed.count()==1);CHECK(QMetaObject::invokeMethod(entry,"unloading"));CHECK(!warnings);delete entry;
 qInfo()<<"PASS: minimal startup shell, no eager dialogs/catalog/ink, first-click labels, all 23 overlay APIs, cached reopen, guided catalog setup, valid editor host, cancellation, all panes, idle background warmup, retained tab instances without loading messages, background prepared Library spell/equipment fast opens and all-dialog preloading, active-nav no-op and menu-close exception, load-error recovery, close forwarding";return 0;
}
