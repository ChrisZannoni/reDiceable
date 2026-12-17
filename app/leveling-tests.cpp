#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QQuickItem>
#include <QResource>
#include <QTemporaryDir>
#include <QtTest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFile>
#include <QDebug>
static QString json(QJsonObject object){return QString::fromUtf8(QJsonDocument(object).toJson(QJsonDocument::Compact));}
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& errors){warnings=true;qWarning()<<errors;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));window.show();
 auto game=root->property("game").value<QObject *>();QString fighterId;bool ok=false;int count=0;
 for(auto v:game->property("creationClasses").toList()){
  auto cls=v.toMap();const QString name=cls["name"].toString();if(name=="Custom")continue;
  QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,json({{"name",name+" guide test"},{"className",name},{"level",1},{"maxHP",20},{"scores",QJsonObject{{"CON",14}}}})));if(!ok)return 2;
  if(name=="Fighter")fighterId=game->property("activeCharacterId").toString();
  auto guide=game->property("classLevelingGuide").toMap();if(guide["className"].toString()!=name||guide["target"].toInt()!=2)return 3;
  for(int n=1;n<=20;++n){QMetaObject::invokeMethod(game,"setGuideTargetLevel",Q_ARG(int,n));guide=game->property("classLevelingGuide").toMap();if(guide["target"].toInt()!=n||guide["steps"].toList().size()<5||guide["canFinish"].toBool())return 4;}
  QMetaObject::invokeMethod(game,"setGuideTargetLevel",Q_ARG(int,2));QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,4));waitForUi(root,150);
  if(!root->findChild<QObject *>("levelGuide")||!root->findChild<QObject *>("levelGuideTitle")->property("text").toString().contains(name.toUpper()))return 5;
  auto pages=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(pages,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(pages,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 6;
  if(name=="Fighter"||name=="Bard"||name=="Warlock")window.grabWindow().save("/home/root/apps/diceleaf/leveling-"+name.toLower()+".png");
  auto before=game->property("character").toMap();QMetaObject::invokeMethod(game,"finishGuidedLevel",Q_ARG(int,2));if(game->property("character").toMap()["level"].toInt()!=1)return 7;
  guide=game->property("classLevelingGuide").toMap();for(auto s:guide["steps"].toList())QMetaObject::invokeMethod(game,"setGuideStepDone",Q_ARG(int,2),Q_ARG(QString,s.toMap()["id"].toString()),Q_ARG(bool,true));
  if(!game->property("classLevelingGuide").toMap()["canFinish"].toBool())return 8;
  QMetaObject::invokeMethod(game,"finishGuidedLevel",Q_ARG(int,2));auto after=game->property("character").toMap();if(after["level"].toInt()!=2)return 9;
  for(QString key:{"maxHP","hp","abilities","skills","spells","resources","proficiencyBonus","inventory"})if(before[key]!=after[key])return 10;
  QMetaObject::invokeMethod(game,"setGuideTargetLevel",Q_ARG(int,3));guide=game->property("classLevelingGuide").toMap();QString sub=guide["srdSubclass"].toString();QMetaObject::invokeMethod(game,"setGuideSubclass",Q_ARG(QString,sub));guide=game->property("classLevelingGuide").toMap();bool saw=false;for(auto step:guide["steps"].toList())if(step.toMap()["id"].toString()=="subclass")saw=step.toMap()["body"].toString().contains(sub);if(!saw)return 11;
  QMetaObject::invokeMethod(game,"setGuideStepDone",Q_ARG(int,3),Q_ARG(QString,QString("subclass")),Q_ARG(bool,true));QMetaObject::invokeMethod(game,"setGuideSubclass",Q_ARG(QString,QString()));guide=game->property("classLevelingGuide").toMap();for(auto step:guide["steps"].toList())if(step.toMap()["id"].toString()=="subclass"&&step.toMap()["done"].toBool())return 12;
  QMetaObject::invokeMethod(game,"setGuideSubclass",Q_ARG(QString,sub));guide=game->property("classLevelingGuide").toMap();saw=false;for(auto step:guide["steps"].toList())if(step.toMap()["id"].toString()=="subclass")saw=step.toMap()["done"].toBool();if(!saw)return 13;
  ++count;
 }
 if(count!=12)return 14;
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,fighterId));if(!ok)return 15;
 QMetaObject::invokeMethod(game,"setGuideClass",Q_ARG(QString,QString("Wizard")));QMetaObject::invokeMethod(game,"setGuideTargetLevel",Q_ARG(int,3));for(auto s:game->property("classLevelingGuide").toMap()["steps"].toList())QMetaObject::invokeMethod(game,"setGuideStepDone",Q_ARG(int,3),Q_ARG(QString,s.toMap()["id"].toString()),Q_ARG(bool,true));if(game->property("classLevelingGuide").toMap()["canFinish"].toBool())return 16;
 QMetaObject::invokeMethod(game,"finishGuidedLevel",Q_ARG(int,3));if(game->property("character").toMap()["level"].toInt()!=2)return 17;
 QMetaObject::invokeMethod(game,"setGuideClass",Q_ARG(QString,QString("Fighter")));
 QMetaObject::invokeMethod(game,"saveLevelResources",Q_RETURN_ARG(bool,ok),Q_ARG(QString,json({{"counters","Second Wind | 3 | long | 1\nTest slots | 2 | short | 0"}})));if(!ok)return 18;
 auto resources=game->property("character").toMap()["resources"].toList();if(resources.size()!=2||resources[0].toMap()["used"].toInt()!=1)return 19;
 QMetaObject::invokeMethod(game,"saveLevelResources",Q_RETURN_ARG(bool,ok),Q_ARG(QString,json({{"counters","Broken | 1 | long | 2"}})));if(ok||game->property("character").toMap()["resources"].toList()!=resources)return 20;
 auto persisted=game->property("character").toMap();delete root;root=qobject_cast<QQuickItem *>(component.create());if(!root)return 21;game=root->property("game").value<QObject *>();if(game->property("character").toMap()!=persisted)return 22;delete root;if(warnings)return 23;
 qInfo()<<"PASS: all 12 classes / 240 guide levels, pagination, manual-only completion, class/subclass isolation, counters, validation and restart persistence";return 0;
}
