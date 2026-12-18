#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QJSValue>
#include <QDir>
#include <QImage>
#include <QFontMetricsF>
#include <cmath>
#include <algorithm>
#include <functional>
#define CHECK(x) do{if(!(x)){qCritical()<<"Journal ledger check"<<__LINE__<<#x;return 1;}}while(0)
static QVariant plain(QVariant value){return value.metaType().id()==qMetaTypeId<QJSValue>()?value.value<QJSValue>().toVariant():value;}
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){warnings=true;qWarning()<<errors;});QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 int width=qEnvironmentVariableIntValue("REDICEABLE_WIDTH"),height=qEnvironmentVariableIntValue("REDICEABLE_HEIGHT");if(!width)width=1404;if(!height)height=1872;QQuickWindow window;window.resize(width,height);root->setParentItem(window.contentItem());root->setSize({qreal(width),qreal(height)});engine.setIncubationController(window.incubationController());QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();waitForUi(root,100);auto game=root->property("game").value<QObject*>();CHECK(game);bool ok=false;
 CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Nera Penn\",\"className\":\"Fighter\",\"level\":4,\"maxHP\":32,\"scores\":{\"STR\":12,\"DEX\":14},\"armorTraining\":{\"light\":true}}"))));CHECK(ok);
 auto add=[&](QJsonObject item){bool result=false;return QMetaObject::invokeMethod(game,"upsertEquipment",Q_RETURN_ARG(bool,result),Q_ARG(int,-1),Q_ARG(QString,QString::fromUtf8(QJsonDocument(item).toJson(QJsonDocument::Compact))))&&result;};
 CHECK(add({{"name","Dagger"},{"qty",2},{"weight",1},{"cost","2 GP"},{"category","Weapon"},{"equipSlot","weapon"},{"attackAbility","DEX"},{"proficient",true},{"damageDice","1d4"},{"damageAbility",true},{"damageType","Piercing"},{"lightWeapon",true}}));
 CHECK(add({{"name","Leather Armor"},{"qty",1},{"weight",10},{"cost","10 GP"},{"category","Armor"},{"equipSlot","armor"},{"armorBase",11},{"armorDexCap",-1},{"armorCategory","light"}}));
 for(int i=0;i<18;i++)CHECK(add({{"name",QString("Notebook kit %1").arg(i+1,2,10,QChar('0'))},{"qty",1},{"weight",0.5},{"cost","1 GP"},{"category","Gear"},{"equipSlot","gear"}}));
 CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("journal"))));CHECK(ok);CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,3)));waitForUi(root,200);QTest::qWait(200);window.grabWindow();QTest::qWait(80);
 std::function<QQuickItem*(QQuickItem*,QString)> find=[&](QQuickItem*item,QString name)->QQuickItem*{if(item->objectName()==name&&item->isVisible())return item;for(auto child:item->childItems())if(auto hit=find(child,name))return hit;return nullptr;};
 auto view=qobject_cast<QQuickItem*>(root->findChild<QObject*>("mainViewport"));CHECK(view);CHECK(find(root,"journalInventory"));CHECK(!find(root,"inventoryRow"));CHECK(view->property("pageCount").toInt()>1);double step=view->property("journalLineSpacing").toDouble(),origin=view->property("journalGridOrigin").toDouble();int checked=0;
 std::function<bool(QQuickItem*)> aligned=[&](QQuickItem*item){if(!item->isVisible())return true;auto name=item->objectName();if(name=="journalItemName"||name=="journalItemDetails"||name=="journalItemMetrics"||name=="journalQuantity"){
  double baseline=item->mapToItem(view,{0,item->property("baselineOffset").toDouble()}).y()+view->property("contentY").toDouble()-origin;
  if(std::abs(std::remainder(baseline,step))>0.8){qWarning()<<"Off rule"<<name<<baseline<<step;return false;}checked++;
 }for(auto child:item->childItems())if(!aligned(child))return false;return true;};CHECK(aligned(root));CHECK(checked>=60);CHECK(find(root,"journalItemSeparator"));
 auto main=find(root,"journalMain"),off=find(root,"journalOff"),edit=find(root,"journalEdit");CHECK(main&&off&&edit);
 for(auto word:{main,off,edit}){auto text=word->findChild<QQuickItem*>("buttonLabel");CHECK(text);double baseline=text->mapToItem(view,{0,text->property("baselineOffset").toDouble()}).y()+view->property("contentY").toDouble()-origin;CHECK(std::abs(std::remainder(baseline,step))<0.8);CHECK(find(word,"journalWordUnderline"));CHECK(word->property("border").isValid());}
 auto tap=[&](QQuickItem*item){QTest::mouseClick(&window,Qt::LeftButton,{},item->mapToScene({item->width()/2,item->height()/2}).toPoint());waitForUi(root,100);window.grabWindow();};
 tap(main);CHECK(find(root,"journalMain")->property("selected").toBool());tap(find(root,"journalOff"));CHECK(find(root,"journalOff")->property("selected").toBool());
 tap(find(root,"journalEdit"));auto editor=root->findChild<QObject*>("pageEditor");CHECK(editor&&editor->property("visible").toBool());CHECK(QMetaObject::invokeMethod(editor,"close"));waitForUi(root,80);
 QString output=qEnvironmentVariable("REDICEABLE_JOURNAL_CAPTURE_DIR","/home/root/apps/diceleaf/journal-ledger-previews");CHECK(QDir().mkpath(output));CHECK(window.grabWindow().save(output+"/inventory-1.png"));
 for(int n=0;n<view->property("pageCount").toInt();n++){QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());CHECK(aligned(root));if(n+1<view->property("pageCount").toInt()){CHECK(QMetaObject::invokeMethod(view,"turnPage",Q_ARG(QVariant,1)));QTest::qWait(100);window.grabWindow();}}
 QVariant sheetValue=view->property("sheets");auto sheetList=plain(sheetValue).toList();int entriesChecked=0;std::function<bool(QQuickItem*)> wholeEntries=[&](QQuickItem*item){if(item->objectName()=="journalInventoryEntry"&&item->isVisible()){double top=item->mapToItem(view,{0,0}).y()+view->property("contentY").toDouble(),bottom=top+item->height();bool fits=false;for(const auto&value:sheetList){auto sheet=value.toMap();if(top>=sheet["start"].toDouble()-1&&bottom<=sheet["end"].toDouble()+1)fits=true;}if(!fits||std::abs(item->height()-3*step)>0.8)return false;entriesChecked++;}for(auto child:item->childItems())if(!wholeEntries(child))return false;return true;};CHECK(wholeEntries(root));CHECK(entriesChecked==20);
 CHECK(window.grabWindow().save(output+"/inventory-last.png"));
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,0)));waitForUi(root,150);QTest::qWait(150);window.grabWindow();
 auto heading=find(root,"skillChecksHeading");CHECK(heading&&std::abs(heading->height()-step)<0.8);
 QList<double> rows;int skills=0;std::function<bool(QQuickItem*)> skillRows=[&](QQuickItem*item){if(item->objectName()=="journalSkillName"&&item->isVisible()){double baseline=item->mapToItem(view,{0,item->property("baselineOffset").toDouble()}).y()+view->property("contentY").toDouble()-origin;if(std::abs(std::remainder(baseline,step))>0.8)return false;rows.append(baseline);skills++;}for(auto child:item->childItems())if(!skillRows(child))return false;return true;};CHECK(skillRows(root));CHECK(skills==18);std::sort(rows.begin(),rows.end());int distinct=1;for(int i=1;i<rows.size();i++){double gap=rows[i]-rows[i-1];if(gap>0.8){CHECK(std::abs(gap-step)<0.8);distinct++;}}CHECK(distinct==9);CHECK(window.grabWindow().save(output+"/sheet-skills.png"));
 CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,1)));waitForUi(root,150);window.grabWindow();auto combat=find(root,"mainNav0"),spells=find(root,"mainNav1");CHECK(combat&&spells&&combat->property("selected").toBool()&&!spells->property("selected").toBool());auto underline=find(combat,"journalWordUnderline");CHECK(underline&&std::abs(underline->width()-(combat->width()-20))<0.8);auto stroke=qobject_cast<QQuickItem*>(underline->property("item").value<QObject*>());CHECK(stroke&&stroke->property("strokeWidth").toDouble()==4.5);CHECK(find(root,"journalCardSeparator"));CHECK(window.grabWindow().save(output+"/combat-separators.png"));
 int centeredFrames=0;std::function<bool(QQuickItem*)> centered=[&](QQuickItem*item){if(item->objectName()=="journalDrawnFrame"&&item->isVisible()&&item->property("active").toBool()){auto label=item->parentItem()->findChild<QQuickItem*>("buttonLabel");if(!label)return false;auto ink=QFontMetricsF(label->property("font").value<QFont>()).tightBoundingRect(label->property("text").toString());auto baseline=label->mapToItem(item,{0,label->property("baselineOffset").toDouble()});if(std::abs(baseline.y()+ink.center().y()-item->height()/2)>1.1){qWarning()<<"Off-center frame"<<label->property("text")<<baseline<<ink<<item->height();return false;}centeredFrames++;}for(auto child:item->childItems())if(!centered(child))return false;return true;};CHECK(centered(root));
 for(int page:{2,4,5,6,8,9,10,11,12,13,14}){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));waitForUi(root,120);QTest::qWait(100);window.grabWindow();QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());CHECK(centered(root));CHECK(window.grabWindow().save(output+"/page-"+QString::number(page)+".png"));}
 CHECK(centeredFrames>10);CHECK(!warnings);delete root;qInfo()<<"PASS: ruled Inventory names/details/metrics/quantity and word-control baselines, multi-page grid continuity, Main/Off equip taps and Edit overlay, consecutive ruled skill rows, compact heading, strong selected navigation, card separators, three-line inventory entries with inline metrics rules, all secondary screen pagination, no legacy boxes, no QML warnings";return 0;
}
