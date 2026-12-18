#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQmlExpression>
#include <QQmlContext>
#include <QQuickWindow>
#include <QResource>
#include <QDir>
#define CHECK(x) do{if(!(x)){qCritical()<<"Damage UI check"<<__LINE__<<#x;return 1;}}while(0)
static void namedItems(QQuickItem *item,const QString &name,QList<QObject*> &out){if(item->objectName()==name)out.append(item);for(auto child:item->childItems())namedItems(child,name,out);}
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine);component.setData(R"(import QtQuick
import "DamageDice.js" as DamageDice
Rectangle {width:1000;height:450;color:"white"
property var sample:({dice:[{sides:8,value:5,kept:true,damageType:"Slashing",damageGroup:0},{sides:4,value:2,kept:true,damageType:"Cold",damageGroup:1},{sides:4,value:3,kept:true,damageType:"Cold",damageGroup:1}],total:10,modifier:0,label:"DAMAGE",secondary:-1})
property var groups:DamageDice.groups(sample.dice)
LastAction {objectName:"info";width:900;height:150;roll:parent.sample}
DamageLabel {y:180;width:950;text:"1d8 Slashing + 2d4 Cold";font.pixelSize:28}
Row {y:250;spacing:15
Repeater {model:["acid","bludgeoning","cold","fire","force","lightning","necrotic","piercing","poison","psychic","radiant","slashing","thunder"]
DamageSymbol {damageType:modelData;width:48;height:48}
}}
})",QUrl("qrc:/diceleaf-appload/damage-fixture.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);
 QQuickWindow window;window.resize(1000,450);root->setParentItem(window.contentItem());window.show();waitForUi(root,300);
 auto groups=root->property("groups").toList();CHECK(groups.size()==2);CHECK(groups[0].toMap()["dice"].toList().size()==1);CHECK(groups[1].toMap()["dice"].toList().size()==2);
 auto info=root->findChild<QObject*>("info");CHECK(info&&info->property("typedDamage").toBool());
 QList<QObject*> badges;namedItems(root,"damageBadge",badges);CHECK(badges.size()==2);CHECK(badges[0]->property("damageType")=="Slashing");CHECK(badges[1]->property("damageType")=="Cold");
 QDir().mkpath("/home/root/apps/diceleaf/damage-previews");CHECK(window.grabWindow().save("/home/root/apps/diceleaf/damage-previews/mixed-damage.png"));
 QQmlExpression preview(qmlContext(root),root,"DamageDice.preview(sample.dice,100,1)");auto small=preview.evaluate().toList();CHECK(!preview.hasError());CHECK(small.size()==1&&small[0].toMap()["overflow"].toInt()==3);
 QQmlExpression distinct(qmlContext(root),root,"DamageDice.groups([{sides:4,damageType:'Cold',damageGroup:0},{sides:4,damageType:'Cold',damageGroup:1}]).length");CHECK(distinct.evaluate().toInt()==2);
 QQmlExpression mutate(qmlContext(root),root,"sample={dice:[{sides:20,value:20,kept:true}],total:20,modifier:0,secondary:-1}");mutate.evaluate();waitForUi(root,50);CHECK(!info->property("typedDamage").toBool());
 CHECK(!warnings);qInfo()<<"PASS: mixed damage grouping, corner badges, bounded overflow, ordinary d20 fallback, all 13 vector symbols without QML warnings";delete root;return 0;
}
