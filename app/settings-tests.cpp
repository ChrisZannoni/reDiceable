#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QFile>
#include <QSignalSpy>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Settings check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());
 {CharacterState fresh;CHECK(fresh.notesOnNav()=="in-app");CHECK(fresh.defaultNotesPaper()=="blank");}
 QFile seed(data.path()+"/preferences.json");CHECK(seed.open(QIODevice::WriteOnly));seed.write("{\"typedNotesOnNav\":true,\"nativeNotebooks\":{\"example\":\"document\"},\"other\":\"keep\"}");seed.close();
 CharacterState game;CHECK(game.screenRefresh()["mode"]=="always");CHECK(game.screenRefresh()["interval"].toInt()==5);CHECK(!game.screenRefresh()["manual"].toBool());QSignalSpy changes(&game,&CharacterState::refreshSettingsChanged);
 CHECK(game.setScreenRefresh("interval",2,true));CHECK(changes.count()==1);CHECK(game.setScreenRefresh("interval",2,true));CHECK(changes.count()==1);
 auto before=game.screenRefresh();CHECK(!game.setScreenRefresh("interval",1,true));CHECK(!game.setScreenRefresh("interval",21,true));CHECK(!game.setScreenRefresh("bad",5,true));CHECK(game.screenRefresh()==before);CHECK(changes.count()==1);
 CHECK(game.setScreenRefresh("interval",20,true));{CharacterState reopened;CHECK(reopened.screenRefresh()["interval"].toInt()==20);CHECK(reopened.screenRefresh()["manual"].toBool());CHECK(reopened.typedNotesOnNav());}
 CHECK(game.setScreenRefresh("always",5,true));CHECK(!game.screenRefresh()["manual"].toBool());CHECK(game.setScreenRefresh("never",5,true));CHECK(game.screenRefresh()["manual"].toBool());
 CHECK(game.createCharacter("{\"name\":\"Settings demo\",\"className\":\"Wizard\",\"level\":3}"));auto character=game.character();CHECK(game.setScreenRefresh("interval",7,false));CHECK(game.character()==character);CHECK(game.createCharacter("{\"name\":\"Second settings demo\",\"className\":\"Fighter\"}"));CHECK(game.screenRefresh()["interval"].toInt()==7);
 QFile stored(data.path()+"/preferences.json");CHECK(stored.open(QIODevice::ReadOnly));auto prefs=QJsonDocument::fromJson(stored.readAll()).object();CHECK(prefs["typedNotesOnNav"].toBool());CHECK(prefs["nativeNotebooks"].toObject()["example"]=="document");CHECK(prefs["other"]=="keep");
 CHECK(game.notesOnNav()=="typed");CHECK(game.setNotesOnNav("in-app"));CHECK(!game.typedNotesOnNav());{CharacterState reopened;CHECK(reopened.notesOnNav()=="in-app");}CHECK(!game.setNotesOnNav("invalid"));CHECK(game.notesOnNav()=="in-app");CHECK(game.setNotesOnNav("native"));CHECK(game.setNotesOnNav("typed"));CHECK(game.typedNotesOnNav());
 CHECK(game.defaultNotesPaper()=="blank");CHECK(game.setDefaultNotesPaper("graph"));CHECK(!game.setDefaultNotesPaper("invalid"));CHECK(game.defaultNotesPaper()=="graph");{CharacterState reopened;CHECK(reopened.defaultNotesPaper()=="graph");CHECK(reopened.notesOnNav()=="typed");}CHECK(game.setDefaultNotesPaper("wide-ruled"));CHECK(game.setDefaultNotesPaper("blank"));
 qInfo()<<"PASS: refresh defaults, 2/20 boundaries, invalid input, persistence, disabled manual mode for every transition, global character-independent settings, existing preference preservation";return 0;
}
