#include "CharacterState.h"
#include <QRegularExpression>
#include <QMap>
static QString effectFamily(QString name){name=name.toLower();name.remove(QRegularExpression("\\+\\s*\\d+"));name.remove(QRegularExpression("[^a-z0-9]"));return name;}
void CharacterState::normalizeMagicEquipment(){
 auto a=m_data.value("inventory").toArray();for(int i=0;i<a.size();++i){auto e=a[i].toObject();const auto rules=spellItemRules(e.value("name").toString());if(rules.isEmpty()&&!e.value("spellBonus").isObject())continue;
  if(!e.contains("magicEquipmentVersion")){if(e.value("equipSlot").toString("gear")=="gear"&&e.value("spellBonus").toObject().value("active").toBool())e["equipped"]=e.value("qty").toInt()>0;e["magicEquipmentVersion"]=1;}
  if(e.value("qty").toInt()<1)e["equipped"]=false;auto s=e.value("spellBonus").toObject();if(!s.isEmpty()){s["active"]=e.value("equipped").toBool();e["spellBonus"]=s;}e["magicEquippable"]=true;a[i]=e;
 }m_data["inventory"]=a;
}
QString CharacterState::magicItemEligibility(const QJsonObject &item,const QJsonObject &r) const {
 auto s=item.value("spellBonus").toObject();if(item.value("qty").toInt()<1)return "No copies carried";if(!item.value("equipped").toBool())return "Not equipped / held or worn";if(r.value("attunementRequired").toBool()&&!s.value("attuned").toBool())return "Not attuned";
 QStringList classes=r.value("attuneClasses").toString().split(',',Qt::SkipEmptyParts);if(!classes.isEmpty()){bool eligible=false;for(QString cls:classes){cls=cls.trimmed();if(cls.compare(characterClass(),Qt::CaseInsensitive)==0||m_data.value("classLevel").toString().contains(QRegularExpression("\\b"+QRegularExpression::escape(cls)+"\\b",QRegularExpression::CaseInsensitiveOption)))eligible=true;}if(!eligible)return "Attunement class requirement not met";}
 auto casting=m_data.value("spellcastingSettings").toObject();const QString configured=casting.value("ability").toString("AUTO");
 const bool explicitAbility=configured!="AUTO"&&configured!="NONE";
 if(r.value("spellcasterRequired").toBool()&&!explicitAbility&&m_data.value("spells").toArray().isEmpty()&&m_data.value("spellSetup").toObject().value("featAbility").toString().isEmpty()&&!QStringList{"Wizard","Cleric","Druid","Bard","Sorcerer","Paladin","Ranger","Warlock"}.contains(characterClass()))return "Spellcaster required";
 return {};
}
QJsonObject CharacterState::itemDefenseBonuses() const {
 QJsonArray entries;QMap<QString,QJsonObject> groups;bool armor=false,shield=false;
 for(auto v:m_data.value("inventory").toArray()){auto e=v.toObject();if(!e.value("equipped").toBool()||e.value("qty").toInt()<1)continue;if(e.value("equipSlot")=="armor")armor=true;if(e.value("equipSlot")=="shield")shield=true;}
 auto a=m_data.value("inventory").toArray();for(int i=0;i<a.size();++i){auto e=a[i].toObject(),saved=e.value("spellBonus").toObject();auto r=QJsonObject::fromVariantMap(spellItemRules(e.value("name").toString()));if(saved.value("custom").toBool()||r.isEmpty())r=saved;if(r.isEmpty())continue;
  QString reason=magicItemEligibility(e,r);bool eligible=reason.isEmpty();int ac=r.value("ac").toInt(),saves=r.value("saves").toInt(),base=r.value("baseAC").toInt();bool spellAdv=r.value("spellAdvantage").toBool(),magicAdv=r.value("magicAdvantage").toBool();
  QString acReason;if(r.value("noArmor").toBool()&&armor)acReason="AC bonus blocked by equipped armor";if(r.value("noShield").toBool()&&shield)acReason="AC bonus blocked by equipped shield";if(!acReason.isEmpty())ac=0;
  if(base>0&&armor){base=0;acReason="Alternative AC requires no armor";}
  if(eligible){QString group=effectFamily(r.value("family").toString(e.value("name").toString()));auto best=groups.value(group);best["ac"]=qMax(best.value("ac").toInt(),ac);best["saves"]=qMax(best.value("saves").toInt(),saves);best["baseAC"]=qMax(best.value("baseAC").toInt(),base);best["spellAdvantage"]=best.value("spellAdvantage").toBool()||spellAdv;best["magicAdvantage"]=best.value("magicAdvantage").toBool()||magicAdv;groups[group]=best;}
  entries.append(QJsonObject{{"index",i},{"name",e.value("name")},{"ac",eligible?ac:0},{"saves",eligible?saves:0},{"baseAC",eligible?base:0},{"reason",eligible?(acReason.isEmpty()?"Eligible; duplicate item types use highest only":acReason):reason},{"equipped",e.value("equipped").toBool()},{"attuned",saved.value("attuned").toBool()}});
 }
 int ac=0,saves=0,base=0;bool spellAdv=false,magicAdv=false;for(auto v:groups){ac+=v.value("ac").toInt();saves+=v.value("saves").toInt();base=qMax(base,v.value("baseAC").toInt());spellAdv|=v.value("spellAdvantage").toBool();magicAdv|=v.value("magicAdvantage").toBool();}
 return {{"ac",ac},{"saves",saves},{"baseAC",base},{"spellAdvantage",spellAdv},{"magicAdvantage",magicAdv},{"items",entries}};
}
void CharacterState::applyItemSaveBonuses(int bonus){auto a=m_data.value("abilities").toArray();for(int i=0;i<a.size();++i){auto ability=a[i].toObject();ability["itemSaveBonus"]=bonus;ability["effectiveSave"]=ability.value("save").toInt()+bonus+m_data.value("abilitySaveAdjustment").toInt();a[i]=ability;}m_data["abilities"]=a;}
QVariantMap CharacterState::defenses() const {auto d=itemDefenseBonuses();d["armorClass"]=m_data.value("armorClass");d["acAdjustment"]=m_data.value("acAdjustment");d["abilitySaveAdjustment"]=m_data.value("abilitySaveAdjustment").toInt();d["abilities"]=m_data.value("abilities");return d.toVariantMap();}
bool CharacterState::saveDefenseAdjustments(int value,int saves){if(!hasCharacter()||value<-99||value>99||saves<-99||saves>99)return false;m_data["acAdjustment"]=value;m_data["abilitySaveAdjustment"]=saves;finish("Saved other AC adjustment; item bonuses remain automatic");return true;}
void CharacterState::rollSavingThrow(int index,int mode,int kind){
 auto a=m_data.value("abilities").toArray();if(index<0||index>=a.size()||mode<-1||mode>1||kind<0||kind>2)return;auto ability=a[index].toObject();QString name=ability.value("name").toString();
 bool advantage=mode>0||(kind==1&&m_data.value("itemSpellSaveAdvantage").toBool())||(kind==2&&m_data.value("itemMagicSaveAdvantage").toBool());bool disadvantage=mode<0||(m_data.value("armorCheckDisadvantage").toBool()&&(name=="STR"||name=="DEX"));int effectiveMode=advantage==disadvantage?0:advantage?1:-1;
 int first=rollOne(20),second=effectiveMode?rollOne(20):first,chosen=effectiveMode>0?qMax(first,second):effectiveMode<0?qMin(first,second):first;int bonus=ability.value("save").toInt()+m_data.value("itemSaveBonus").toInt()+m_data.value("abilitySaveAdjustment").toInt();
 finishRoll(QString("%1 saving throw%2 · bonus %3 (items +%4)%5").arg(name).arg(kind==1?" vs spell":kind==2?" vs other magic":"").arg(bonus).arg(m_data.value("itemSaveBonus").toInt()).arg(effectiveMode>0?" · advantage":effectiveMode<0?" · disadvantage":""),chosen+bonus,effectiveMode==0?0:(chosen==first?0:1),"SAVE");
}
void CharacterState::rollDeathSavingThrow(int mode){if(m_data.value("hp").toInt()>0){finish("Death saving throws are needed only at 0 HP.");return;}if(mode<-1||mode>1)return;int first=rollOne(20),second=mode?rollOne(20):first,chosen=mode>0?qMax(first,second):mode<0?qMin(first,second):first;int bonus=m_data.value("itemSaveBonus").toInt();finishRoll(QString("Death saving throw · item bonus +%1; apply natural 1/20; record success/failure in Combat Death Saves and HP changes in HP controls").arg(bonus)+(mode>0?" · advantage":mode<0?" · disadvantage":""),chosen+bonus,mode==0?0:(chosen==first?0:1),"DEATH SAVE");}
