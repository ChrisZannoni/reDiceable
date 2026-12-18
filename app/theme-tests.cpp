#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QFile>
#include <QJsonDocument>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Theme check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());QFile seed(data.path()+"/preferences.json");CHECK(seed.open(QIODevice::WriteOnly));seed.write("{\"typedNotesOnNav\":true,\"nativeNotebooks\":{\"existing\":\"document\"},\"other\":\"keep\",\"screenRefresh\":{\"mode\":\"interval\",\"interval\":7,\"manual\":true}}");seed.close();
 CharacterState game;CHECK(game.appTheme()=="classic");CHECK(game.createCharacter("{\"name\":\"Theme hero\",\"className\":\"Wizard\"}"));auto original=game.character();auto first=game.activeCharacterId();QSignalSpy themes(&game,&CharacterState::appThemeChanged),switches(&game,&CharacterState::characterSwitched),actions(&game,&CharacterState::actionChanged);
 for(const QString &name:{"medieval","minimal","arcane","journal","sheet","classic"}){CHECK(game.setAppTheme(name));CHECK(game.appTheme()==name);CHECK(game.character()==original);{CharacterState reopened;CHECK(reopened.appTheme()==name);CHECK(reopened.typedNotesOnNav());CHECK(reopened.screenRefresh()["interval"].toInt()==7);}}
 CHECK(themes.count()==6&&switches.count()==0&&actions.count()==0);CHECK(game.setAppTheme("classic"));CHECK(themes.count()==6);CHECK(!game.setAppTheme("invalid"));CHECK(game.appTheme()=="classic");CHECK(game.setAppTheme("journal"));CHECK(game.createCharacter("{\"name\":\"Second hero\",\"className\":\"Fighter\"}"));CHECK(game.appTheme()=="journal");CHECK(game.switchCharacter(first));CHECK(game.appTheme()=="journal");
 QFile stored(data.path()+"/preferences.json");CHECK(stored.open(QIODevice::ReadOnly));auto prefs=QJsonDocument::fromJson(stored.readAll()).object();CHECK(prefs["nativeNotebooks"].toObject()["existing"]=="document");CHECK(prefs["other"]=="keep");
 qInfo()<<"PASS: Classic default, all six themes persist across restarts/characters, invalid choices rejected, no character/action mutation, existing refresh/nav/notebook preferences preserved";return 0;
}
