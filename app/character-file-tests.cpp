#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QFile>
#include <QDir>
#include <QUuid>
#include <QDebug>
#define CHECK(x) do{if(!(x)){qCritical()<<"Character file check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());
 QFile input(argc>1?QString::fromLocal8Bit(argv[1]):QString(REDICEABLE_IMPORT_FIXTURE));CHECK(input.open(QIODevice::ReadOnly));auto incoming=QJsonDocument::fromJson(input.readAll()).object();CHECK(incoming["genericCharacter"].toBool());CHECK(incoming["abilities"].toArray().size()==6);auto id=QUuid::createUuid().toString(QUuid::WithoutBraces);incoming["characterId"]=id;
 CharacterState game;CHECK(game.createCharacter("{\"name\":\"Unchanged existing hero\",\"className\":\"Fighter\"}"));auto existing=game.character();auto existingId=game.activeCharacterId();
 QFile active(data.path()+"/character.json");CHECK(active.open(QIODevice::ReadOnly));auto before=active.readAll();active.close();CHECK(QDir().mkpath(data.path()+"/characters"));QFile added(data.path()+"/characters/"+id+".json");CHECK(added.open(QIODevice::WriteOnly|QIODevice::NewOnly));added.write(QJsonDocument(incoming).toJson());added.close();CHECK(game.characters().size()==2);CHECK(game.activeCharacterId()==existingId);CHECK(game.character()==existing);CHECK(active.open(QIODevice::ReadOnly));CHECK(active.readAll()==before);active.close();
 CHECK(game.switchCharacter(id));auto loaded=game.character();CHECK(loaded["name"]==incoming["name"].toVariant());for(const char*key:{"maxHP","hp","armorClass","proficiencyBonus"}){if(loaded[key]!=incoming[key].toVariant())qWarning()<<key<<loaded[key]<<incoming[key];CHECK(loaded[key]==incoming[key].toVariant());}
 CHECK(loaded["currency"]==incoming["currency"].toVariant());CHECK(loaded["spells"].toList().size()==incoming["spells"].toArray().size());CHECK(loaded["inventory"].toList().size()==incoming["inventory"].toArray().size());
 {CharacterState restarted;CHECK(restarted.activeCharacterId()==id);CHECK(restarted.character()["name"]==incoming["name"].toVariant());CHECK(restarted.characters().size()==2);CHECK(restarted.switchCharacter(existingId));CHECK(restarted.character()["name"]==existing["name"]);}
 qInfo()<<"PASS: new archive entry is listed without changing active save; imported stats/AC/currency/items/spells survive normalization, switching and restart; previous character preserved";return 0;
}
