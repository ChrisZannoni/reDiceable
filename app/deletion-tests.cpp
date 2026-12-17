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
#include <QFile>
#include <QDir>
#include <QtTest>
#include <functional>
int main(int argc,char **argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder,notebooks;qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());qputenv("REDICEABLE_NOTEBOOK_DIR",notebooks.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&e){warnings=true;qWarning()<<e;});
 QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml")),stub(&engine);stub.setData("import QtQml; QtObject { function refresh() {} }",QUrl());
 QQuickWindow window;window.resize(1404,1872);QQuickItem *root=nullptr;QObject *game=nullptr;
 auto open=[&](){root=qobject_cast<QQuickItem *>(component.create());if(!root){qCritical()<<component.errors();return false;}root->setParentItem(window.contentItem());root->setSize({1404,1872});root->setProperty("refreshService",QVariant::fromValue(stub.create()));game=root->property("game").value<QObject *>();window.show();waitForUi(root,100);return game!=nullptr;};
 std::function<QQuickItem *(QQuickItem *,QString,QString)> find=[&](QQuickItem *item,QString name,QString id)->QQuickItem *{if(item->objectName()==name&&(id.isEmpty()||item->property("characterId").toString()==id))return item;for(auto child:item->childItems())if(auto found=find(child,name,id))return found;return nullptr;};
 auto create=[&](QString name){bool ok=false;QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString::fromUtf8(QJsonDocument(QJsonObject{{"name",name},{"className","Wizard"}}).toJson())));waitForUi(root);return ok;};
 auto remove=[&](QString id,QString text){bool ok=false;QMetaObject::invokeMethod(game,"deleteCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,id),Q_ARG(QString,text));waitForUi(root);return ok;};
 auto data=[&](){return game->property("character").toMap();};
 if(!open()||!create("First Wizard"))return 1;QString first=game->property("activeCharacterId").toString();
 QMetaObject::invokeMethod(game,"setNotes",Q_ARG(QString,QString("First character notes")));auto firstData=data();
 if(!create("Second Wizard"))return 2;QString second=game->property("activeCharacterId").toString();
 QMetaObject::invokeMethod(game,"setNotes",Q_ARG(QString,QString("Second character notes")));auto secondData=data();
 if(remove(first,"")||remove(first,"DELETE")||remove(first,"delet")||remove("../character","delete")||data()!=secondData||game->property("characters").toList().size()!=2)return 3;
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,11));waitForUi(root,100);
 auto button=find(root,"deleteCharacterButton",first);if(!button||button->width()!=130||button->height()!=38)return 4;
 QTest::mouseClick(&window,Qt::LeftButton,Qt::NoModifier,button->mapToScene(QPointF(button->width()/2,button->height()/2)).toPoint());waitForUi(root,70);
 auto dialog=root->findChild<QObject *>("deleteCharacterDialog"),input=root->findChild<QObject *>("deleteCharacterConfirmation"),confirm=root->findChild<QObject *>("confirmCharacterDeletion");
 if(!dialog->property("visible").toBool()||dialog->property("characterId").toString()!=first||confirm->property("enabled").toBool())return 5;
 input->setProperty("value","DELETE");if(confirm->property("enabled").toBool())return 6;
 input->setProperty("value","delete");if(!confirm->property("enabled").toBool())return 7;
 QMetaObject::invokeMethod(root->findChild<QObject *>("cancelCharacterDeletion"),"activated");if(dialog->property("visible").toBool()||game->property("characters").toList().size()!=2||data()!=secondData)return 8;
 QMetaObject::invokeMethod(button,"activated");if(confirm->property("enabled").toBool()||input->property("value").toString()!="")return 9;
 input->setProperty("value","delete");window.grabWindow().save("/home/root/apps/diceleaf/delete-character-preview.png");QMetaObject::invokeMethod(confirm,"activated");waitForUi(root,80);
 if(dialog->property("visible").toBool()||game->property("characters").toList().size()!=1||data()!=secondData||root->property("page").toInt()!=11||QFile::exists(folder.path()+"/characters/"+first+".json"))return 10;
 QFile recovery(folder.path()+"/deleted-characters/"+first+".json");if(!recovery.open(QIODevice::ReadOnly)||QJsonDocument::fromJson(recovery.readAll()).object().toVariantMap()!=firstData)return 11;
 // Pending currency, roll and handwriting saves must never resurrect a deleted active character.
 QMetaObject::invokeMethod(game,"adjustCurrency",Q_ARG(QString,QString("GP")),Q_ARG(int,12));QMetaObject::invokeMethod(game,"rollDie",Q_ARG(int,20));QMetaObject::invokeMethod(game,"beginInkStroke");
 if(!remove(second,"delete"))return 12;waitForUi(root,700);QMetaObject::invokeMethod(game,"flushInk");QMetaObject::invokeMethod(game,"undoLastAction");
 if(game->property("hasCharacter").toBool()||!game->property("characters").toList().isEmpty()||game->property("undoCount").toInt()!=0||QFile::exists(folder.path()+"/character.json")||QFile::exists(folder.path()+"/characters/"+second+".json")||root->property("page").toInt()!=11)return 13;
 delete root;if(!open()||game->property("hasCharacter").toBool()||root->property("page").toInt()!=11||!game->property("characters").toList().isEmpty())return 14;
 if(!create("Third Wizard"))return 15;QString third=game->property("activeCharacterId").toString();if(!create("Fourth Wizard"))return 16;QString fourth=game->property("activeCharacterId").toString();
 if(!remove(fourth,"delete")||game->property("hasCharacter").toBool()||game->property("characters").toList().size()!=1||root->property("page").toInt()!=11)return 17;
 bool switched=false;QMetaObject::invokeMethod(game,"switchCharacter",Q_RETURN_ARG(bool,switched),Q_ARG(QString,third));waitForUi(root);if(!switched||!game->property("hasCharacter").toBool()||root->property("page").toInt()!=0)return 18;
 delete root;if(warnings)return 19;qInfo()<<"PASS: small card Delete hit target, typed confirmation and Cancel, inactive/active/last deletion, other-character preservation, recovery copy, pending saves/Undo cannot resurrect deleted characters, restart and selecting a remaining character";return 0;
}
