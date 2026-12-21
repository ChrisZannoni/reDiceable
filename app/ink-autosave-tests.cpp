#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QJsonDocument>
#include <QFile>
#include <QDir>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Ink autosave"<<__LINE__<<#x;return 1;}}while(0)
static QJsonObject read(const QString &path){QFile f(path);if(!f.open(QIODevice::ReadOnly))return {};return QJsonDocument::fromJson(f.readAll()).object();}
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir folder;CHECK(folder.isValid());qputenv("DICELEAF_DATA_DIR",folder.path().toUtf8());const QString ink="[[[0.1,0.2],[0.3,0.4]]]";const QString active=folder.path()+"/character.json";CharacterState state;
 CHECK(state.createCharacter("{\"name\":\"Ink Save Demo\",\"className\":\"Fighter\",\"level\":1}"));const QString oldId=state.activeCharacterId(),archive=folder.path()+"/characters/"+oldId+".json";QSignalSpy changed(&state,&CharacterState::changed),characters(&state,&CharacterState::charactersChanged);
 state.saveInkPage(0,"Sample",ink);QTest::qWait(1800);CHECK(read(active)["inkPages"].toArray()[0].toObject()["title"]=="Sample");CHECK(read(active)==read(archive));CHECK(changed.count()==0&&characters.count()==0);
 // Start a snapshot, then mutate before its queued completion can publish it.
 state.saveInkPage(0,"Before edit",ink);CHECK(QMetaObject::invokeMethod(&state,"autosaveInk"));state.setCurrency("GP",55);state.flushInk();QTest::qWait(500);CHECK(read(active)["currency"].toObject()["GP"].toInt()==55);CHECK(read(active)==read(archive));
 state.appendInkStroke(0,"Two strokes","[[0.6,0.7],[0.8,0.9]]");CHECK(state.inkPageStrokes(0)=="[[[0.1,0.2],[0.3,0.4]],[[0.6,0.7],[0.8,0.9]]]");
 state.applyInkEdits(0,"Erased","{\"count\":2,\"edits\":[{\"index\":0,\"strokes\":[]}]}");CHECK(state.inkPageStrokes(0)=="[[[0.6,0.7],[0.8,0.9]]]");const auto before=state.inkPageStrokes(0);state.applyInkEdits(0,"Invalid","{\"count\":2,\"edits\":[{\"index\":0,\"strokes\":[]}]}");CHECK(state.inkPageStrokes(0)==before);
 state.setInkPageTitle(0,"Renamed");CHECK(state.inkPageStrokes(0)==before);
 CHECK(QMetaObject::invokeMethod(&state,"autosaveInk"));CHECK(state.createCharacter("{\"name\":\"Other Demo\",\"className\":\"Wizard\",\"level\":1}"));const auto nextId=state.activeCharacterId();CHECK(nextId!=oldId);QTest::qWait(500);CHECK(read(active)["characterId"].toString()==nextId);CHECK(read(archive)["inkPages"].toArray()[0].toObject()["title"]=="Renamed");
 state.saveInkPage(0,"Delete-safe",ink);CHECK(QMetaObject::invokeMethod(&state,"autosaveInk"));CHECK(state.deleteCharacter(nextId,"delete"));QTest::qWait(500);CHECK(!QFile::exists(active));CHECK(!QFile::exists(folder.path()+"/characters/"+nextId+".json"));CHECK(QFile::exists(folder.path()+"/deleted-characters/"+nextId+".json"));
 CHECK(state.switchCharacter(oldId));state.saveInkPage(0,"Final",ink);state.beginInkStroke();QTest::qWait(1200);CHECK(read(active)["inkPages"].toArray()[0].toObject()["title"]!="Final");state.flushInk();CHECK(read(active)["inkPages"].toArray()[0].toObject()["title"]=="Final");
 QTemporaryDir closing;CHECK(closing.isValid());qputenv("DICELEAF_DATA_DIR",closing.path().toUtf8());auto ending=new CharacterState;CHECK(ending->createCharacter("{\"name\":\"Closing Demo\",\"className\":\"Fighter\",\"level\":1}"));ending->saveInkPage(0,"Closing safely",ink);CHECK(QMetaObject::invokeMethod(ending,"autosaveInk"));delete ending;CHECK(read(closing.path()+"/character.json")["inkPages"].toArray()[0].toObject()["title"]=="Closing safely");CHECK(QDir(closing.path()).entryList({".rediceable-ink-*"},QDir::Files|QDir::Hidden).isEmpty());CHECK(QDir(closing.path()+"/characters").entryList({".rediceable-ink-*"},QDir::Files|QDir::Hidden).isEmpty());
 qInfo()<<"PASS: quiet autosave without UI invalidation, incremental stroke/eraser edits, stale snapshot rejection, switch/delete safety and explicit flush";return 0;
}
