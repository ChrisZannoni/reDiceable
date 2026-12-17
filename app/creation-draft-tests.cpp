#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QJsonDocument>
#include <QFile>
#include <QDir>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Creation draft check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());CharacterState game;
 CHECK(game.createCharacter("{\"name\":\"Existing hero\",\"className\":\"Fighter\"}"));auto active=game.character();auto activeId=game.activeCharacterId();QSignalSpy changes(&game,&CharacterState::charactersChanged),switches(&game,&CharacterState::characterSwitched),draftChanges(&game,&CharacterState::creationDraftsChanged);
 QJsonObject draft{{"name","Draft wizard"},{"className","Wizard"},{"classChoice","Wizard"},{"level","3"},{"scores",QJsonObject{{"INT","18"}}},{"spellGuideStep",3},{"catalogSpells",QJsonArray{"spell:mage-hand"}},{"classPackage","a"},{"gear","Dagger | 1 | 1"}};
 auto json=QString::fromUtf8(QJsonDocument(draft).toJson());auto id=game.saveCreationDraft("",json,8,2);CHECK(!id.isEmpty());CHECK(game.creationDrafts().size()==1);CHECK(game.character()==active);CHECK(changes.count()==0&&switches.count()==0&&draftChanges.count()==1);
 CHECK(game.saveCreationDraft(id,json,7,1)==id);CHECK(game.creationDrafts().size()==1);
 {CharacterState restarted;auto saved=restarted.creationDraft(id);CHECK(saved["step"].toInt()==7&&saved["pageIndex"].toInt()==1);CHECK(saved["data"].toMap()["spellGuideStep"].toInt()==3);CHECK(saved["data"].toMap()["catalogSpells"].toList().size()==1);CHECK(restarted.activeCharacterId()==activeId);}
 CHECK(game.saveCreationDraft("../bad",json,1,0).isEmpty());CHECK(game.saveCreationDraft(id,"bad",1,0).isEmpty());CHECK(game.saveCreationDraft(id,json,10,0).isEmpty());CHECK(game.creationDraft(id)["step"].toInt()==7);
 auto second=game.saveCreationDraft("","{}",0,0);CHECK(!second.isEmpty()&&second!=id);CHECK(game.creationDrafts().size()==2);CHECK(!game.deleteCreationDraft(second,"yes"));CHECK(game.deleteCreationDraft(second,"delete"));CHECK(game.creationDraft(second).isEmpty());CHECK(!QDir(data.path()+"/deleted-creation-drafts").entryList({"*.json"},QDir::Files).isEmpty());
 draft["_creationDraftId"]=id;draft["name"]="";CHECK(!game.createCharacter(QString::fromUtf8(QJsonDocument(draft).toJson())));CHECK(!game.creationDraft(id).isEmpty());CHECK(game.activeCharacterId()==activeId);
 draft["name"]="Completed wizard";draft.remove("catalogSpells");draft.remove("classPackage");CHECK(game.createCharacter(QString::fromUtf8(QJsonDocument(draft).toJson())));CHECK(game.activeCharacterId()==id);CHECK(game.creationDrafts().isEmpty());CHECK(game.creationDraft(id).isEmpty());CHECK(game.characters().size()==2);
 CHECK(game.createCharacter(QString::fromUtf8(QJsonDocument(draft).toJson())));CHECK(game.characters().size()==2);CHECK(game.switchCharacter(activeId));CHECK(game.character()["name"]==active["name"]);
 qInfo()<<"PASS: isolated creation drafts, restart/step/spell/package preservation, multiple drafts, validation and safe IDs, confirmed deletion/recovery, validation failure preservation and idempotent completion";return 0;
}
