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
#include <QJSValue>
#include <QtTest>
#include <functional>
static QVariant variant(QVariant v){return v.metaType().id()==qMetaTypeId<QJSValue>()?v.value<QJSValue>().toVariant():v;}
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=root->property("game").value<QObject *>(),creator=openDeferred(root,"characterCreator","open()"),picker=openDeferred(root,"catalogPicker","open('spell','Wizard',1,true,'')");
 std::function<QQuickItem *(QQuickItem *,QString,QString)> find=[&](QQuickItem *item,QString name,QString id)->QQuickItem *{if(item->objectName()==name&&(id.isEmpty()||item->property("entryId").toString()==id||item->property("spellId").toString()==id||item->property("abilityKey").toString()==id))return item;for(auto child:item->childItems())if(auto found=find(child,name,id))return found;return nullptr;};
 QMetaObject::invokeMethod(picker,"close");auto draft=[&](){return variant(creator->property("draft")).toMap();};auto put=[&](QString key,QVariant v){QMetaObject::invokeMethod(creator,"put",Q_ARG(QVariant,key),Q_ARG(QVariant,v));};
 auto begin=[&](QString cls,int level,QString background){QMetaObject::invokeMethod(creator,"open");QMetaObject::invokeMethod(creator,"chooseClass",Q_ARG(QVariant,cls));put("name",cls+" guided test");put("level",QString::number(level));put("background",background);creator->setProperty("step",8);waitForUi(root,100);};
 auto wizard=[&](){return root->findChild<QObject *>("spellSetupWizard");};
 auto steps=[&](){return variant(wizard()->property("steps")).toList();};
 auto go=[&](QString key){int index=0;for(auto step:steps()){if(step.toMap()["key"].toString()==key){put("spellGuideStep",index);waitForUi(root,80);return true;}index++;}return false;};
 auto activate=[&](QString name){auto o=root->findChild<QObject *>(name);return o&&QMetaObject::invokeMethod(o,"activated");};
 auto group=[&](QString key){QVariant list;QMetaObject::invokeMethod(creator,"groupIds",Q_RETURN_ARG(QVariant,list),Q_ARG(QVariant,key));return variant(list).toList();};
 auto choose=[&](int number){if(!activate("guidedChooseSpells"))return false;waitForUi(root,100);auto entries=variant(picker->property("results")).toList();if(entries.size()<number)return false;for(int i=0;i<number;i++){auto e=entries[i].toMap();auto b=find(root,"catalogAddButton",e["id"].toString());if(!b||!b->isEnabled())return false;QMetaObject::invokeMethod(b,"activated");}QMetaObject::invokeMethod(picker,"close");return true;};
 auto validate=[&](){auto view=root->findChild<QObject *>("creationViewport");QMetaObject::invokeMethod(view,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid));return valid.toBool();};
 bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Existing character\",\"className\":\"Fighter\"}")));if(!ok)return 2;auto original=game->property("character").toMap();
 begin("Warlock",1,"Sage");activate("creationNext");if(creator->property("step").toInt()!=8||variant(wizard()->property("current")).toMap()["key"]!="cantrips")return 3;
 if(!choose(2)||group("cantrips").size()!=2)return 4;
 activate("creationNext");if(variant(wizard()->property("current")).toMap()["key"]!="class")return 5;
 activate("guidedChooseSpells");waitForUi(root,80);if(picker->property("minLevel").toInt()!=1||picker->property("maxLevel").toInt()!=1||!picker->property("lockFilters").toBool()||picker->property("className")!="Warlock")return 6;
 for(auto entry:variant(picker->property("results")).toList())if(entry.toMap()["level"].toInt()!=1)return 7;QMetaObject::invokeMethod(picker,"close");if(!choose(2))return 8;
 activate("creationNext");if(variant(wizard()->property("current")).toMap()["key"]!="slots")return 9;activate("guidedAddCounters");activate("guidedAddCounters");if(draft()["resources"].toString().split("\n").size()!=1||!draft()["resources"].toString().contains("Pact slots (level 1) | 1 | short"))return 10;
 activate("creationBack");if(creator->property("step").toInt()!=8||variant(wizard()->property("current")).toMap()["key"]!="class")return 11;
 if(!go("featCantrips")||!choose(2)||group("featCantrips").size()!=2||group("cantrips").size()!=2)return 12;
 if(!go("featSpell")||!choose(1))return 13;if(!go("featAbility"))return 14;auto ability=find(root,"magicInitiateAbilityButton","INT");if(!ability)return 15;QMetaObject::invokeMethod(ability,"activated");activate("guidedAddCounters");
 if(!go("extra"))return 16;activate("guidePactTomeToggle");waitForUi(root,80);if(variant(wizard()->property("current")).toMap()["key"]!="tomeCantrips"||!choose(3))return 17;
 if(!go("tomeRitual"))return 18;activate("guidedChooseSpells");waitForUi(root,100);if(!picker->property("ritualOnly").toBool())return 19;for(auto entry:variant(picker->property("results")).toList()){auto e=entry.toMap();if(e["level"].toInt()!=1||!e["time"].toString().contains("Ritual"))return 20;}QMetaObject::invokeMethod(picker,"close");if(!choose(2))return 21;
 if(game->property("character").toMap()!=original)return 22;
 if(!go("review")||!validate())return 23;window.grabWindow().save("/home/root/apps/diceleaf/spell-setup-review.png");activate("creationNext");if(creator->property("step").toInt()!=9)return 24;activate("creationNext");if(creator->property("visible").toBool())return 25;
 auto saved=game->property("character").toMap();if(saved["spellSetup"].toMap()["featAbility"]!="INT"||saved["resources"].toList().size()!=2)return 26;
 begin("Wizard",1,"Sage");if(!go("cantrips")||!choose(3)||!go("class")||!choose(6))return 27;
 auto book=group("class");if(!go("prepare"))return 28;
 for(int i=0;i<4;i++){auto b=find(root,"guidedSpellChoice",book[i].toString());if(!b)return 29;QMetaObject::invokeMethod(b,"activated");}
 if(draft()["wizardPrepared"].toList().size()!=4||wizard()->property("chosenCount").toInt()!=4)return 30;
 // Link an already listed book spell to a feat without duplicating the catalog entry.
 int before=draft()["catalogSpells"].toList().size();QMetaObject::invokeMethod(creator,"assignSpellGroup",Q_ARG(QVariant,book.first()),Q_ARG(QVariant,QString("featSpell")));QMetaObject::invokeMethod(creator,"addCatalog",Q_ARG(QVariant,book.first()),Q_ARG(QVariant,1));if(draft()["catalogSpells"].toList().size()!=before||group("featSpell").size()!=1||group("class").size()!=6)return 31;
 if(!go("slots"))return 32;activate("guidedAddCounters");if(!draft()["resources"].toString().contains("Level 1 slots | 2 | long"))return 33;
 go("review");activate("creationNext");activate("creationNext");if(game->property("character").toMap()["spellSetup"].toMap()["prepared"].toList().size()!=4)return 34;
 begin("Warlock",17,"");for(int level=6;level<=9;level++){QString key="arcanum"+QString::number(level);if(!go(key)||!choose(1))return 35;activate("guidedAddCounters");}
 go("review");activate("creationNext");activate("creationNext");saved=game->property("character").toMap();int arc=0;for(auto s:saved["spells"].toList())if(s.toMap()["source"]=="Mystic Arcanum"){if(s.toMap()["casting"]!="resource")return 36;arc++;}if(arc!=4||saved["resources"].toList().size()!=4)return 37;
 QMetaObject::invokeMethod(game,"castSpell",Q_ARG(int,0),Q_ARG(bool,false));if(game->property("character").toMap()["resources"].toList()[0].toMap()["used"].toInt()!=1)return 38;
 int checked=0;for(auto cls:game->property("creationClasses").toList())for(int level:{1,20}){begin(cls.toMap()["name"].toString(),level,"");int n=steps().size();for(int i=0;i<n;i++){put("spellGuideStep",i);waitForUi(root,25);if(!validate())return 39;checked++;}}
 QMetaObject::invokeMethod(creator,"close");delete root;if(warnings)return 40;qInfo()<<"PASS: guided Next/Back, filtered class cantrips/spells, Pact slots, Sage Magic Initiate, Tome rituals, independent counts, duplicate links, Wizard book/preparation persistence, all four Arcanum free casts, and"<<checked<<"class/level step layouts";return 0;
}
