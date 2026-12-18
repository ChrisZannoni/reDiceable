#include "UiTestWait.h"
#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QResource>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QDir>
#include <QtTest>
#include <functional>
static QString json(QJsonObject o){return QString::fromUtf8(QJsonDocument(o).toJson());}
#define CHECK(x) do{if(!(x)){qCritical()<<"Capture failed at line"<<__LINE__<<#x;return __LINE__;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);
 // Public screenshots always use an isolated generated character, never an existing save.
 QTemporaryDir sample;CHECK(sample.isValid());qputenv("DICELEAF_DATA_DIR",sample.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 const QString output=argc>1?QString::fromLocal8Bit(argv[1]):"/home/root/apps/diceleaf/public-screenshots";CHECK(QDir().mkpath(output));
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 const int width=qEnvironmentVariableIntValue("REDICEABLE_WIDTH")?qEnvironmentVariableIntValue("REDICEABLE_WIDTH"):1404; const int height=qEnvironmentVariableIntValue("REDICEABLE_HEIGHT")?qEnvironmentVariableIntValue("REDICEABLE_HEIGHT"):1872;
 QQuickWindow window;window.resize(width,height);root->setParentItem(window.contentItem());root->setSize({qreal(width),qreal(height)});
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=qobject_cast<CharacterState*>(root->property("game").value<QObject*>());CHECK(game);if(argc>2)CHECK(game->setAppTheme(QString::fromLocal8Bit(argv[2])));
 CHECK(game->createCharacter(json({
  {"name","Rowan Ash"},{"className","Warlock"},{"level",5},{"species","Human"},{"background","Sage"},{"maxHP",38},{"initiative",2},{"speed",30},
  {"scores",QJsonObject{{"STR",8},{"DEX",14},{"CON",14},{"INT",12},{"WIS",12},{"CHA",18}}},
  {"saveProficiencies",QJsonArray{"WIS","CHA"}},
  {"skillRanks",QJsonObject{{"Arcana",1},{"History",1},{"Deception",1},{"Intimidation",1}}},
  {"armorTraining",QJsonObject{{"light",true}}},{"weapons","Simple weapons; bound Pact weapon"},{"languages","Common, Elvish"},
  {"features","Pact Magic\nMagical Cunning\nPact of the Blade\nAgonizing Blast\nFiend Patron"},
  {"resources","Pact slots (level 3)|2|short\nMagical Cunning|1|long"},
  {"spellcastingSettings",QJsonObject{{"ability","AUTO"},{"className","AUTO"}}}
 })));
 CHECK(game->addCatalogEntry("item:studdedleatherarmor",1));game->toggleEquip(0);
 CHECK(game->upsertEquipment(-1,json({{"name","Rapier"},{"qty",1},{"weight",2},{"category","Weapon"},{"equipSlot","weapon"},{"attackAbility","CHA"},{"proficient",true},{"attackBonus",0},{"damageDice","1d8"},{"damageAbility",true},{"damageBonus",0},{"damageType","Piercing"}})));game->toggleEquipHand(1,"main");
 CHECK(game->addCatalogEntry("magic:cloakofprotection",1));CHECK(game->saveSpellItem(2,json({{"active",true},{"attuned",true},{"custom",false}})));
 for(QString id:{"spell:eldritchblast","spell:hex","spell:magehand","spell:mistystep","spell:minorillusion","spell:mirrorimage","spell:counterspell","spell:fireball"})CHECK(game->addCatalogEntry(id,1));
 game->upsertAttack(-1,"Eldritch Blast",7,"1d10+4","Force","");
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,0));waitForUi(root,350);
 // Force the offscreen renderer to polish before measuring the first page or sending pointer events.
 window.grabWindow();waitForUi(root,80);auto initialViewport=root->findChild<QObject*>("mainViewport");CHECK(initialViewport);QMetaObject::invokeMethod(initialViewport,"rebuildPages");waitForUi(root,150);window.grabWindow();waitForUi(root,30);

 std::function<QQuickItem*(QQuickItem*,int)> findSave=[&](QQuickItem*item,int index)->QQuickItem*{if(item->objectName()=="abilitySaveButton"&&item->property("abilityIndex").toInt()==index)return item;for(auto child:item->childItems())if(auto found=findSave(child,index))return found;return nullptr;};
 for(int i=0;i<6;++i){auto button=findSave(root,i);CHECK(button&&button->isVisible());CHECK(qAbs(button->height()-(game->appTheme()=="journal"?48:34)*root->property("scaleUnit").toReal())<0.1&&button->property("fontSize").toInt()==qRound(19*root->property("scaleUnit").toReal()));CHECK(button->width()>=120);}
 auto before=game->lastAction();auto button=findSave(root,0);qInfo()<<"Save button position"<<button->mapToScene({0,0})<<"size"<<button->size()<<"window"<<window.size()<<"enabled"<<button->isEnabled();window.grabWindow().save(output+"/tap-debug.png");QTest::mouseClick(&window,Qt::LeftButton,Qt::NoModifier,button->mapToScene({button->width()/2,button->height()/2}).toPoint());waitForUi(root,80);
 auto popup=root->findChild<QObject*>("savingThrowPopup");qInfo()<<"Tap result popup"<<(popup?popup->property("visible"):QVariant())<<"last action"<<game->lastAction();CHECK(popup&&popup->property("visible").toBool()&&popup->property("abilityIndex").toInt()==0);CHECK(game->lastAction()==before);QMetaObject::invokeMethod(popup,"close");
 auto card=button->parentItem()->parentItem();QTest::mouseClick(&window,Qt::LeftButton,Qt::NoModifier,card->mapToScene({card->width()/2,65*root->property("scaleUnit").toReal()}).toPoint());waitForUi(root,80);CHECK(game->character()["lastRoll"].toMap()["modifier"].toInt()==-1);
 game->rollInitiative();if(qEnvironmentVariableIntValue("REDICEABLE_CAPTURE_UNAVAILABLE"))game->rollAttack(0);waitForUi(root,300);
 for(auto page:QList<QPair<int,QString>>{{0,"sheet"},{1,"combat"},{2,"spells"}}){
  QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page.first));waitForUi(root,300);
  auto viewport=root->findChild<QObject*>("mainViewport");CHECK(viewport);QMetaObject::invokeMethod(viewport,"rebuildPages");waitForUi(root,150);QVariant valid;QMetaObject::invokeMethod(viewport,"validatePages",Q_RETURN_ARG(QVariant,valid));CHECK(valid.toBool());if(page.first==0&&game->appTheme()!="journal")CHECK(viewport->property("pageCount").toInt()==1);
  auto frame=window.grabWindow();CHECK(frame.size()==QSize(width,height));CHECK(frame.save(output+"/"+page.second+".png"));qInfo()<<"Captured public demo"<<page.second<<"page 1 of"<<viewport->property("pageCount");
 }
 for(int page=0;page<15;++page){
  QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,220);
  auto viewport=root->findChild<QObject*>("mainViewport");CHECK(viewport);
  if(viewport->property("visible").toBool()){QMetaObject::invokeMethod(viewport,"rebuildPages");waitForUi(root,80);QVariant valid;CHECK(QMetaObject::invokeMethod(viewport,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());}
 }
 CHECK(!warnings);delete root;qInfo()<<"PASS: six compact Save buttons; pointer opens save dialog without rolling ability; Sheet/Combat/Spells captures use temporary demo data";return 0;
}
