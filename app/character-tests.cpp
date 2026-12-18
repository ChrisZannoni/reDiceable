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
#include <QJsonArray>
#include <QFile>
#include <QJSValue>
#include <functional>
static QVariant variant(QVariant value){return value.metaType().id()==qMetaTypeId<QJSValue>()?value.value<QJSValue>().toVariant():value;}
int main(int argc,char **argv){
 qInfo()<<"Starting isolated character UI checks";
 QGuiApplication app(argc,argv);qputenv("DICELEAF_PEN_INPUT","/dev/null");QTemporaryDir folder,notebooks;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("REDICEABLE_NOTEBOOK_DIR",notebooks.path().toUtf8());
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;
 QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>& errors){warnings=true;qWarning()<<errors;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());auto refresh=stub.create();root->setProperty("refreshService",QVariant::fromValue(refresh));window.show();waitForUi(root,120);
 auto game=root->property("game").value<QObject *>();if(!game)return 2;
 if(game->property("hasCharacter").toBool()||!game->property("characters").toList().isEmpty()||root->property("page").toInt()!=11||QFile::exists(folder.path()+"/character.json"))return 40;
 QMetaObject::invokeMethod(root->findChild<QObject *>("charactersSettingsButton"),"activated");waitForUi(root,80);
 if(root->findChild<QObject *>("exportCharacterButton")->property("enabled").toBool())return 41;
 QMetaObject::invokeMethod(root->findChild<QObject *>("aboutBackButton"),"activated");
 delete root;root=qobject_cast<QQuickItem *>(component.create());if(!root)return 42;
 root->setParentItem(window.contentItem());root->setSize({1404,1872});root->setProperty("refreshService",QVariant::fromValue(stub.create()));waitForUi(root,100);game=root->property("game").value<QObject *>();
 if(game->property("hasCharacter").toBool()||!game->property("characters").toList().isEmpty()||root->property("page").toInt()!=11)return 43;
 auto notebook=[&](QString id,QString title,QString kind,bool deleted=false){QFile meta(notebooks.path()+"/"+id+".metadata");meta.open(QIODevice::WriteOnly);meta.write(QJsonDocument(QJsonObject{{"visibleName",title},{"deleted",deleted},{"parent",""}}).toJson());meta.close();QFile content(notebooks.path()+"/"+id+".content");content.open(QIODevice::WriteOnly);content.write(QJsonDocument(QJsonObject{{"fileType",kind}}).toJson());};
 notebook("other","Other notebook","notebook");notebook("deleted","reDiceable","notebook",true);notebook("pdf","reDiceable","pdf");
 bool found=true;QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(found)return 44;
 QMetaObject::invokeMethod(root,"openNotes");waitForUi(root,80);auto setup=root->findChild<QObject *>("notesSetup");if(!setup->property("visible").toBool()||root->findChild<QObject *>("notesNotebookName")->property("text").toString()!="reDiceable")return 45;
 window.grabWindow().save("/home/root/apps/diceleaf/notes-setup.png");
 QMetaObject::invokeMethod(root->findChild<QObject *>("notesSetupCancel"),"activated");if(setup->property("visible").toBool()||QFile::exists(folder.path()+"/character.json"))return 46;
 notebook("legacy","Diceleaf Notes","notebook");QMetaObject::invokeMethod(root,"openNotes");waitForUi(root,60);if(!root->findChild<QObject *>("openLegacyNotebook")->property("visible").toBool())return 47;
 QMetaObject::invokeMethod(root->findChild<QObject *>("notesSetupCancel"),"activated");notebook("legacy","reDiceable","notebook");
 QMetaObject::invokeMethod(game,"nativeNotebookExists",Q_RETURN_ARG(bool,found));if(!found)return 48;
 QMetaObject::invokeMethod(game,"legacyNativeNotebookExists",Q_RETURN_ARG(bool,found));if(!found)return 49;
 bool madeOriginal=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,madeOriginal),Q_ARG(QString,QString("{\"name\":\"Original Tester\",\"className\":\"Fighter\"}")));
 waitForUi(root);if(!madeOriginal||!game->property("hasCharacter").toBool()||root->property("page").toInt()!=0)return 50;
 qInfo()<<"PASS: empty/reopened installs start on Characters without a phantom save; Notes setup, deleted/PDF exclusion and renamed notebook detection";
 const QString originalId=game->property("activeCharacterId").toString();if(originalId.isEmpty()||game->property("characters").toList().size()!=1)return 3;
 QMetaObject::invokeMethod(game,"adjustCurrency",Q_ARG(QString,QString("GP")),Q_ARG(int,7));
 QMetaObject::invokeMethod(game,"rollD20",Q_ARG(int,5),Q_ARG(int,0));
 const auto originalState=game->property("character").toMap();
 bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"\",\"className\":\"Fighter\"}")));
 if(ok||game->property("activeCharacterId").toString()!=originalId||game->property("character").toMap()!=originalState)return 4;
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("../../character")));if(ok||game->property("character").toMap()!=originalState)return 5;
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,11));waitForUi(root,80);
 if(!root->findChild<QObject *>("charactersPage")||!root->findChild<QObject *>("moreButton")->property("selected").toBool()||!root->findChild<QObject *>("charactersMenuItem")->property("selected").toBool())return 6;
 if(root->findChild<QObject *>("characterHeader")->property("visible").toBool()||root->findChild<QObject *>("mainTabs")->property("visible").toBool()||root->findChild<QObject *>("statusPane")->property("visible").toBool()||!root->findChild<QObject *>("charactersExitButton")->property("visible").toBool())return 31;
 window.grabWindow().save("/home/root/apps/diceleaf/characters-clean-header.png");
 QMetaObject::invokeMethod(root->findChild<QObject *>("charactersAboutButton"),"activated");waitForUi(root,160);
 if(root->property("page").toInt()!=12||!root->findChild<QObject *>("aboutPage")||root->findChild<QObject *>("aboutPage")->findChild<QObject *>("exportCharacterButton")||root->findChild<QObject *>("githubQr")->property("status").toInt()!=1)return 32;
 if(root->findChild<QObject *>("appVersion")->property("text").toString()!="Version 2.0.1")return 33;
 window.grabWindow().save("/home/root/apps/diceleaf/about-backup.png");
 QMetaObject::invokeMethod(root->findChild<QObject *>("aboutBackButton"),"activated");waitForUi(root,80);if(root->property("page").toInt()!=11)return 34;
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,0));QMetaObject::invokeMethod(root->findChild<QObject *>("oldNotesMenuItem"),"activated");waitForUi(root,100);
 if(root->property("page").toInt()!=7||(root->findChild<QObject *>("exportCharacterButton")&&root->findChild<QObject *>("exportCharacterButton")->property("visible").toBool()))return 35;
 QMetaObject::invokeMethod(root->findChild<QObject *>("aboutMenuItem"),"activated");waitForUi(root,100);if(root->property("page").toInt()!=12)return 36;
 QMetaObject::invokeMethod(root->findChild<QObject *>("aboutBackButton"),"activated");waitForUi(root);if(root->property("page").toInt()!=7)return 37;
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,11));waitForUi(root,80);
 qInfo()<<"PASS: standalone Characters header, About from Characters and menu, version and QR, Back destinations, separate Old Notes and backup controls";
 QMetaObject::invokeMethod(root->findChild<QObject *>("newCharacterButton"),"activated");waitForUi(root,80);
 auto creator=root->findChild<QObject *>("characterCreator");if(!creator||!creator->property("visible").toBool())return 7;
 QMetaObject::invokeMethod(creator,"next");if(creator->property("step").toInt()!=0)return 8;
 const auto classes=game->property("creationClasses").toList();if(classes.size()!=13)return 9;
 for(auto entry:classes){auto guide=entry.toMap();QMetaObject::invokeMethod(creator,"chooseClass",Q_ARG(QVariant,guide["name"]));if(variant(creator->property("guide")).toMap()["name"]!=guide["name"])return 10;}
 QMetaObject::invokeMethod(creator,"chooseClass",Q_ARG(QVariant,QString("Rogue")));
 QMetaObject::invokeMethod(creator,"put",Q_ARG(QVariant,QString("name")),Q_ARG(QVariant,QString("Test Rogue")));
 QMetaObject::invokeMethod(creator,"put",Q_ARG(QVariant,QString("level")),Q_ARG(QVariant,QString("3")));
 for(auto pair:QList<QPair<QString,QString>>{{"STR","8"},{"DEX","16"},{"CON","14"},{"INT","12"},{"WIS","10"},{"CHA","10"}})QMetaObject::invokeMethod(creator,"nested",Q_ARG(QVariant,QString("scores")),Q_ARG(QVariant,pair.first),Q_ARG(QVariant,pair.second));
 QMetaObject::invokeMethod(creator,"nested",Q_ARG(QVariant,QString("skillRanks")),Q_ARG(QVariant,QString("Stealth")),Q_ARG(QVariant,2));
 QMetaObject::invokeMethod(creator,"suggestStats");
 for(auto pair:QList<QPair<QString,QString>>{{"gear","Dagger | 2 | 1"},{"spells","Mage Hand | 0\nShield | 1"},{"resources","Level 1 slots | 2 | long\nTest power | 1 | short"}})QMetaObject::invokeMethod(creator,"put",Q_ARG(QVariant,pair.first),Q_ARG(QVariant,pair.second));
 for(int step=0;step<10;++step){creator->setProperty("step",step);waitForUi(root,100);auto pages=creator->findChild<QObject *>("creationViewport");QMetaObject::invokeMethod(pages,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(pages,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 11;window.grabWindow().save(QString("/home/root/apps/diceleaf/creation-%1.png").arg(step));}
 QMetaObject::invokeMethod(root->findChild<QObject *>("creationNext"),"activated");waitForUi(root,80);
 if(creator->property("visible").toBool()||root->property("page").toInt()!=0)return 12;
 auto rogue=game->property("character").toMap();QString rogueId=game->property("activeCharacterId").toString();
 qInfo()<<"Created test character"<<rogue["name"]<<"HP"<<rogue["hp"]<<"inventory"<<rogue["inventory"].toList().size()<<"GP"<<rogue["currency"].toMap()["GP"]<<"undo"<<game->property("undoCount");
 if(rogueId==originalId||rogue["name"].toString()!="Test Rogue"||rogue["inventory"].toList().size()!=1||rogue["hp"].toInt()!=24||rogue["currency"].toMap()["GP"].toInt()!=0||game->property("undoCount").toInt()!=0)return 13;
 if(rogue["abilities"].toList()[1].toMap()["save"].toInt()!=5||rogue["abilities"].toList()[0].toMap()["modifier"].toInt()!=-1)return 14;
 if(!rogue["conditions"].toList().contains(QString("Charmed")))return 30;
 bool stealth=false;for(auto s:rogue["skills"].toList())if(s.toMap()["name"].toString()=="Stealth")stealth=s.toMap()["bonus"].toInt()==7;if(!stealth)return 15;
 QMetaObject::invokeMethod(game,"castSpell",Q_ARG(int,1),Q_ARG(bool,false));if(game->property("character").toMap()["turn"].toMap()["actionUsed"].toBool()!=true||game->property("character").toMap()["resources"].toList()[0].toMap()["used"].toInt()!=0)return 16;
 QMetaObject::invokeMethod(game,"useResource",Q_ARG(int,0));if(game->property("character").toMap()["resources"].toList()[0].toMap()["used"].toInt()!=1)return 17;
 for(int page:{0,1,2,3,4,8,9,10,11}){QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page));waitForUi(root,100);auto main=root->findChild<QObject *>("mainViewport");QMetaObject::invokeMethod(main,"rebuildPages");QVariant valid;QMetaObject::invokeMethod(main,"validatePages",Q_RETURN_ARG(QVariant,valid));if(!valid.toBool())return 18;}
 auto rogueSaved=game->property("character").toMap();
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,originalId));if(!ok||game->property("character").toMap()!=originalState||game->property("undoCount").toInt()!=0)return 19;
 waitForUi(root,500);QFile active(folder.path()+"/character.json");active.open(QIODevice::ReadOnly);if(QJsonDocument::fromJson(active.readAll()).object().toVariantMap()!=originalState)return 20;
 QMetaObject::invokeMethod(game,"undoLastAction");if(game->property("character").toMap()!=originalState)return 21;
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,rogueId));if(!ok||game->property("character").toMap()!=rogueSaved)return 22;
 delete root;
 root=qobject_cast<QQuickItem *>(component.create());if(!root)return 23;game=root->property("game").value<QObject *>();
 if(game->property("activeCharacterId").toString()!=rogueId||game->property("character").toMap()!=rogueSaved||game->property("characters").toList().size()!=2)return 24;
 for(auto entry:classes){auto guide=entry.toMap();QJsonObject draft{{"name",guide["name"].toString()+" test"},{"className",guide["name"].toString()},{"level",1},{"maxHP",10},{"features",guide["features"].toString()},{"saveProficiencies",QJsonArray::fromVariantList(guide["saves"].toList())}};QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString::fromUtf8(QJsonDocument(draft).toJson(QJsonDocument::Compact))));if(!ok)return 25;auto c=game->property("character").toMap();if(!c["genericCharacter"].toBool()||!c["inventory"].toList().isEmpty()||!c["spells"].toList().isEmpty()||!c["resources"].toList().isEmpty())return 26;}
 if(game->property("characters").toList().size()!=15)return 27;
 QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,originalId));if(!ok||game->property("character").toMap()!=originalState)return 28;
 delete root;if(warnings)return 29;
 qInfo()<<"PASS: legacy character preserved, all class guides, 10-step wizard, creation validation, independent stats/skills/inventory/spells/counters, pending-save switching, empty per-character undo, restart persistence, all 12 classes and Custom";return 0;
}
