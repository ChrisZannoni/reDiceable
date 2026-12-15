#include "CharacterState.h"
#include <QRegularExpression>
int CharacterState::multiclassLevel(const QString &identity) const {
 QStringList classes;for(auto it=m_levelingCatalog.begin();it!=m_levelingCatalog.end();++it)if(it.key()!="Custom")classes<<QRegularExpression::escape(it.key());
 auto matches=QRegularExpression("\\b(?:"+classes.join("|")+")\\s+(\\d+)\\b",QRegularExpression::CaseInsensitiveOption).globalMatch(identity);int total=0,count=0;while(matches.hasNext()){total+=matches.next().captured(1).toInt();++count;}return count>1?total:0;
}
// Preserve separately entered bonuses by applying only the proficiency difference.
void CharacterState::normalizeProficiency()
{
 const int level=qBound(1,m_data.value("level").toInt(1),20);
 const int automatic=2+(level-1)/4;
 const int previous=m_data.value("proficiencyBonus").toInt(automatic);
 const bool override=m_data.value("proficiencyOverride").toBool(false);
 const int current=override?qBound(0,m_data.value("proficiencyOverrideValue").toInt(previous),20):automatic;
 const int delta=current-previous;
 auto abilities=m_data.value("abilities").toArray();auto skills=m_data.value("skills").toArray();bool review=false;
 for(int i=0;i<abilities.size();++i){
  auto a=abilities[i].toObject();
  if(!a.contains("saveProficient")){
   int difference=a.value("save").toInt()-a.value("modifier").toInt();
   a["saveProficient"]=previous>0&&difference==previous;
   a["trainingNeedsReview"]=difference!=0&&difference!=previous;
  }
  if(a.value("saveProficient").toBool())a["save"]=a.value("save").toInt()+delta;
  review|=a.value("trainingNeedsReview").toBool();abilities[i]=a;
 }
 for(int i=0;i<skills.size();++i){
  auto s=skills[i].toObject();
  if(!s.contains("proficiencyRank")){
   int modifier=0;for(auto v:abilities)if(v.toObject().value("name")==s.value("ability"))modifier=v.toObject().value("modifier").toInt();
   int difference=s.value("bonus").toInt()-modifier,rank=0;
   if(s.contains("expertise")&&s.value("expertise").toBool())rank=2;
   else if(s.contains("proficient"))rank=s.value("proficient").toBool()?1:0;
   else if(previous>0&&difference==previous)rank=1;
   else if(previous>0&&difference==2*previous)rank=2;
   else if(difference!=0)s["trainingNeedsReview"]=true;
   s["proficiencyRank"]=rank;
  }
  s["bonus"]=s.value("bonus").toInt()+delta*qBound(0,s.value("proficiencyRank").toInt(),2);
  review|=s.value("trainingNeedsReview").toBool();skills[i]=s;
 }
 // Spell totals retain their casting-ability and other manually entered adjustments.
 const bool spellTracking=m_data.value("spellSaveDC").toInt()!=0||!m_data.value("spells").toArray().isEmpty()||m_data.value("spellAttackBonus").toInt()!=0;
 if(delta&&spellTracking){m_data["spellAttackBonus"]=m_data.value("spellAttackBonus").toInt()+delta;if(m_data.value("spellSaveDC").toInt()!=0)m_data["spellSaveDC"]=m_data.value("spellSaveDC").toInt()+delta;}
 // Equipment attacks calculate proficiency on demand. Explicitly linked custom attacks do too.
 auto attacks=m_data.value("attacks").toArray();for(int i=0;i<attacks.size();++i){auto a=attacks[i].toObject();if(a.value("proficiencyApplies").toBool())a["hit"]=a.value("hit").toInt()+delta;attacks[i]=a;}
 m_data["attacks"]=attacks;m_data["abilities"]=abilities;m_data["skills"]=skills;
 m_data["proficiencyAutomaticBonus"]=automatic;m_data["proficiencyOverride"]=override;
 if(!m_data.contains("proficiencyOverrideValue"))m_data["proficiencyOverrideValue"]=previous;
 m_data["proficiencyBonus"]=current;m_data["proficiencyTrainingNeedsReview"]=review;
}
bool CharacterState::setProficiencyOverride(bool enabled,int value)
{
 if(!hasCharacter()||value<0||value>20)return false;
 m_data["proficiencyOverride"]=enabled;m_data["proficiencyOverrideValue"]=value;
 finish(enabled?QString("Proficiency override +%1").arg(value):QString("Proficiency follows total character level"));return true;
}
bool CharacterState::setSkillTraining(int index,int rank)
{
 auto skills=m_data.value("skills").toArray();if(index<0||index>=skills.size()||rank<0||rank>2)return false;
 auto s=skills[index].toObject();if(!s.value("trainingNeedsReview").toBool())s["bonus"]=s.value("bonus").toInt()+(rank-s.value("proficiencyRank").toInt())*m_data.value("proficiencyBonus").toInt();s["proficiencyRank"]=rank;s["trainingNeedsReview"]=false;skills[index]=s;m_data["skills"]=skills;finish("Updated training: "+s.value("name").toString());return true;
}
bool CharacterState::setSaveTraining(int index,bool proficient)
{
 auto abilities=m_data.value("abilities").toArray();if(index<0||index>=abilities.size())return false;
 auto a=abilities[index].toObject();if(!a.value("trainingNeedsReview").toBool())a["save"]=a.value("save").toInt()+(int(proficient)-int(a.value("saveProficient").toBool()))*m_data.value("proficiencyBonus").toInt();a["saveProficient"]=proficient;a["trainingNeedsReview"]=false;abilities[index]=a;m_data["abilities"]=abilities;finish("Updated save training: "+a.value("name").toString());return true;
}
