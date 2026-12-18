#include "CharacterState.h"
#include <QGuiApplication>
#include <QTemporaryDir>
#include <QSignalSpy>
#include <QJsonDocument>
#include <QFile>
#include <QtTest>
#define CHECK(x) do{if(!(x)){qCritical()<<"Roll check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());CharacterState game;
 CHECK(game.createCharacter("{\"name\":\"Roll regression\",\"className\":\"Wizard\",\"level\":5,\"maxHP\":30}"));
 QSignalSpy updates(&game,&CharacterState::changed),actions(&game,&CharacterState::actionChanged),cards(&game,&CharacterState::charactersChanged),turns(&game,&CharacterState::turnChanged);
 auto roll=[&](){return game.lastAction()["roll"].toMap();};
 game.rollD20(3,1);CHECK(updates.count()==0&&actions.count()==1);auto r=roll();auto dice=r["dice"].toList();CHECK(dice.size()==2);int first=dice[0].toMap()["value"].toInt(),second=dice[1].toMap()["value"].toInt();CHECK(first>=1&&first<=20&&second>=1&&second<=20);CHECK(r["total"].toInt()==qMax(first,second)+3);CHECK(r["natural"].toInt()==qMax(first,second));CHECK(r["modifier"].toInt()==3);
 game.rollD20(-2,-1);r=roll();dice=r["dice"].toList();CHECK(r["total"].toInt()==qMin(dice[0].toMap()["value"].toInt(),dice[1].toMap()["value"].toInt())-2);
 game.rollInitiative();CHECK(updates.count()==0&&actions.count()==3);QTest::qWait(450);CHECK(cards.count()==0);
 {CharacterState reopened;CHECK(reopened.lastAction()==game.lastAction());}
 auto before=game.character();game.rollDie(6);CHECK(game.undoCount()==3);game.undoLastAction();CHECK(game.character()==before);CHECK(updates.count()==1);
 game.setExhaustion(2,false);updates.clear();actions.clear();game.rollD20(3);CHECK(roll()["modifier"].toInt()==-1);CHECK(updates.count()==0&&actions.count()==1);
 game.setManualDice(true);updates.clear();actions.clear();game.rollD20(3,1);CHECK(roll()["manual"].toBool());CHECK(roll()["modifier"].toInt()==-1);CHECK(roll()["choice"].toString()=="KEEP HIGHEST");CHECK(updates.count()==0&&actions.count()==1);
 game.setExhaustion(0,false);game.setManualDice(false);game.upsertAttack(-1,"Test attack",3,"1d8+2","Piercing","");updates.clear();actions.clear();cards.clear();turns.clear();game.rollAttack(0);CHECK(updates.count()==0&&actions.count()==1&&turns.count()==1);CHECK(game.character()["turn"].toMap()["actionUsed"].toBool());QTest::qWait(450);CHECK(cards.count()==0);
 game.undoLastAction();CHECK(!game.character()["turn"].toMap()["actionUsed"].toBool());
 game.rollAttack(0);updates.clear();actions.clear();game.rollDamage(0);CHECK(updates.count()==0&&actions.count()==1);CHECK(roll()["dice"].toList().size()==1);CHECK(roll()["modifier"].toInt()==2);CHECK(roll()["dice"].toList()[0].toMap()["damageType"].toString()=="Piercing");
 game.damage(100);updates.clear();actions.clear();game.rollDeathSavingThrow();CHECK(updates.count()==0&&actions.count()==1);CHECK(roll()["label"].toString()=="DEATH SAVE");
 // A pure roll after a turn-changing attack preserves the turn and pending save.
 game.heal(30);game.nextTurn();updates.clear();cards.clear();turns.clear();game.rollAttack(0);game.rollDie(20);QTest::qWait(450);CHECK(cards.count()==0&&updates.count()==0&&turns.count()==1);{CharacterState reopened;CHECK(reopened.lastAction()==game.lastAction());CHECK(reopened.character()["turn"].toMap()["actionUsed"].toBool());}
 CHECK(game.upsertEquipment(-1,R"({"name":"Winter blade","equipSlot":"weapon","qty":1,"equipped":true,"damageDice":"1d8","damageType":"Slashing","damageAbility":false,"extraDamage":"2d4","extraType":"Cold"})"));
 int weapon=-1;auto items=game.character()["inventory"].toList();for(int i=0;i<items.size();i++)if(items[i].toMap()["name"]=="Winter blade")weapon=i;CHECK(weapon>=0);game.toggleEquipHand(weapon,"main");
 game.rollEquipmentDamage(weapon,false);auto typed=roll();dice=typed["dice"].toList();CHECK(dice.size()==3);CHECK(dice[0].toMap()["damageType"]=="Slashing");CHECK(dice[1].toMap()["damageType"]=="Cold");CHECK(dice[1].toMap()["damageGroup"]==dice[2].toMap()["damageGroup"]);CHECK(dice[0].toMap()["damageGroup"]!=dice[1].toMap()["damageGroup"]);
 int sum=0;for(auto d:dice)sum+=d.toMap()["value"].toInt();CHECK(typed["total"].toInt()==sum);
 game.rollDie(6);CHECK(!roll()["dice"].toList()[0].toMap().contains("damageType"));game.undoLastAction();CHECK(roll()==typed);
 game.setManualDice(true);game.rollEquipmentDamage(weapon,false);dice=roll()["dice"].toList();CHECK(dice.size()==3);CHECK(dice[2].toMap()["damageType"]=="Cold");CHECK(!dice[0].toMap().contains("value"));game.setManualDice(false);
 qInfo()<<"PASS: targeted dice notifications, fresh bounded dice, advantage/disadvantage, modifiers, exhaustion, manual instructions, three-action Undo, targeted turn notifications, persistence and pending-save coalescing";return 0;
}
