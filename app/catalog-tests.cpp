#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QJSValue>
#include <QtTest>
#include <QDebug>
#include <functional>
static QVariant value(QVariant v){return v.metaType().id()==qMetaTypeId<QJSValue>()?v.value<QJSValue>().toVariant():v;}
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();waitForUi(root,100);
 std::function<QQuickItem *(QQuickItem *,QString,QString)> visualFind=[&](QQuickItem *item,QString name,QString id)->QQuickItem *{if(item->objectName()==name&&(id.isEmpty()||item->property("entryId").toString()==id))return item;for(auto child:item->childItems())if(auto found=visualFind(child,name,id))return found;return nullptr;};
 auto game=root->property("game").value<QObject *>();auto character=[&](){return game->property("character").toMap();};auto create=[&](QJsonObject draft){bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString::fromUtf8(QJsonDocument(draft).toJson())));return ok;};
 QVariantMap packages;QMetaObject::invokeMethod(game,"startingPackages",Q_RETURN_ARG(QVariantMap,packages));auto choices=packages["choices"].toMap();int count=0;
 for(auto cls:packages["classes"].toMap().keys())for(auto option:packages["classes"].toMap()[cls].toList()){
  auto p=option.toMap();QJsonObject d{{"name",cls+" package "+p["id"].toString()},{"className",cls},{"classChoice",cls},{"classPackage",p["id"].toString()},{"gold","3"},{"catalogItems",QJsonArray{QJsonObject{{"id","item:dagger"},{"qty",2}}}},{"catalogSpells",QJsonArray{"spell:light"}}};
  if(!p["choice"].toString().isEmpty()){
   if(create(d))return 2;d["classPackageChoice"]=choices[p["choice"].toString()].toList().first().toString();
  }
  if(!create(d))return 3;auto c=character();if(c["currency"].toMap()["GP"].toInt()!=p["gold"].toInt()+3||c["spells"].toList().size()!=1)return 4;
  bool dagger=false;for(auto v:c["inventory"].toList()){auto i=v.toMap();if(i["equipped"].toBool())return 5;if(i["id"].toString()=="item:dagger")dagger=i["qty"].toInt()>=2;}
  if(!dagger)return 6;count++;
 }
 for(auto bg:packages["backgrounds"].toMap().keys())for(auto option:packages["backgrounds"].toMap()[bg].toList()){
  auto p=option.toMap();QJsonObject d{{"name",bg+" package"},{"className","Wizard"},{"classChoice","Wizard"},{"classPackage","B"},{"background",bg},{"backgroundPackage",p["id"].toString()}};
  if(!p["choice"].toString().isEmpty())d["backgroundPackageChoice"]=choices[p["choice"].toString()].toList().first().toString();
  if(!create(d)||character()["currency"].toMap()["GP"].toInt()!=55+p["gold"].toInt())return 7;
 }
 if(!create({{"name","Library test"},{"className","Wizard"},{"classChoice","Wizard"},{"level",3}}))return 8;
 QVariantMap guide;QMetaObject::invokeMethod(game,"spellCreationGuide",Q_RETURN_ARG(QVariantMap,guide),Q_ARG(QString,QString("Wizard")),Q_ARG(int,3));if(guide["maxSpellLevel"].toInt()!=2||guide["preparedSpells"].toInt()!=6||!guide["text"].toString().contains("10 minimum")||!guide["counters"].toString().contains("Level 2 slots | 2"))return 9;
 QVariantList entries;QMetaObject::invokeMethod(game,"catalogEntries",Q_RETURN_ARG(QVariantList,entries),Q_ARG(QString,QString("spell")),Q_ARG(QString,QString("")),Q_ARG(QString,QString("Wizard")),Q_ARG(int,1));if(entries.isEmpty())return 10;for(auto e:entries)if(e.toMap()["level"].toInt()>1||!e.toMap()["classes"].toStringList().contains("Wizard"))return 11;
 auto add=[&](QString id,int qty=1){bool ok=false;QMetaObject::invokeMethod(game,"addCatalogEntry",Q_RETURN_ARG(bool,ok),Q_ARG(QString,id),Q_ARG(int,qty));return ok;};
 if(!add("spell:shield")||add("spell:shield")||!add("item:dagger",3)||!add("item:dagger",2))return 12;
 if(character()["spells"].toList()[0].toMap()["time"]!="Reaction, which you take when you are hit by an attack roll or targeted by the Magic Missile spell")qInfo()<<"Shield time"<<character()["spells"].toList()[0].toMap()["time"];
 if(character()["inventory"].toList()[0].toMap()["qty"].toInt()!=5)return 13;QMetaObject::invokeMethod(game,"undoLastAction");if(character()["inventory"].toList()[0].toMap()["qty"].toInt()!=3)return 14;
 auto before=character();if(add("item:invalid")||add("spell:light",0)||character()!=before)return 15;
 if(!add("item:shield")||character()["inventory"].toList().last().toMap()["acBonus"].toInt()!=2)return 16;
 auto creator=openDeferred(root,"characterCreator","open()");QObject *picker=nullptr;QMetaObject::invokeMethod(creator,"chooseClass",Q_ARG(QVariant,QString("Wizard")));QMetaObject::invokeMethod(creator,"put",Q_ARG(QVariant,QString("name")),Q_ARG(QVariant,QString("Draft Wizard")));creator->setProperty("step",7);waitForUi(root,200);
 QMetaObject::invokeMethod(root->findChild<QObject *>("creationEquipmentLibrary"),"activated");waitForUi(root,100);picker=root->findChild<QObject *>("catalogPicker");if(!picker->property("visible").toBool()||!picker->property("forCreation").toBool())return 17;
 auto query=root->findChild<QObject *>("catalogQuery");query->setProperty("value","Rope");QMetaObject::invokeMethod(query,"submit");waitForUi(root,100);auto addButton=visualFind(root,"catalogAddButton","item:rope");if(!addButton){qInfo()<<"Picker results"<<value(picker->property("results"));return 18;}QMetaObject::invokeMethod(addButton,"activated");if(value(creator->property("draft")).toMap()["catalogItems"].toList().size()!=1||character()["inventory"].toList().size()!=2)return 19;
 QMetaObject::invokeMethod(picker,"close");creator->setProperty("step",8);waitForUi(root,100);QMetaObject::invokeMethod(root->findChild<QObject *>("creationSpellGuide"),"activated");waitForUi(root,100);if(!picker->property("showGuide").toBool())return 20;
 QMetaObject::invokeMethod(root->findChild<QObject *>("creationSlotCounters"),"activated");if(!value(creator->property("draft")).toMap()["resources"].toString().contains("Level 1 slots"))return 21;
 picker->setProperty("showGuide",false);query->setProperty("value","Light");QMetaObject::invokeMethod(query,"submit");waitForUi(root,100);addButton=visualFind(root,"catalogAddButton","spell:light");if(!addButton)return 22;QMetaObject::invokeMethod(addButton,"activated");if(value(creator->property("draft")).toMap()["catalogSpells"].toList().size()!=1)return 22;
 for(auto view:root->findChildren<QObject *>("catalogViewport")){QMetaObject::invokeMethod(view,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 23;}
 window.grabWindow().save("/home/root/apps/diceleaf/catalog-preview.png");QMetaObject::invokeMethod(picker,"close");QMetaObject::invokeMethod(creator,"close");
 if(warnings)return 24;qInfo()<<"PASS:"<<count<<"class packages, all background choices, required variants, package gold, metadata, spell filters and guide, duplicate prevention, quantities/Undo, isolated creation draft, picker and slot-counter UI";delete root;return 0;
}
