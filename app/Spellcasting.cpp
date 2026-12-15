#include "CharacterState.h"
#include <QRegularExpression>
#include <QJsonDocument>
#include <QMap>
static QString classAbility(QString name){static const QMap<QString,QString> a{{"Bard","CHA"},{"Cleric","WIS"},{"Druid","WIS"},{"Paladin","CHA"},{"Ranger","WIS"},{"Sorcerer","CHA"},{"Warlock","CHA"},{"Wizard","INT"}};return a.value(name,"NONE");}
static int modifier(const QJsonObject &d,const QString &ability){for(auto v:d.value("abilities").toArray())if(v.toObject().value("name")==ability)return v.toObject().value("modifier").toInt();return 0;}
static QString family(QString name){name=name.toLower();name.remove(QRegularExpression("\\+\\s*\\d+"));name.remove(QRegularExpression("[^a-z0-9]"));return name;}
static bool ritualFeat(const QJsonObject &s){for(auto v:s.value("creationGroups").toArray())if(v.toString().startsWith("feat"))return true;return false;}
QVariantMap CharacterState::spellItemRules(const QString &name) const {
 QString n=name.toLower().simplified();QJsonObject r;int attack=0,dc=0;QString group,classes,dcClasses;int ac=0,saves=0,baseAC=0;bool noArmor=false,noShield=false,spellAdvantage=false,magicAdvantage=false;
 if(n.startsWith("wand of the war mage")){group="wand-of-the-war-mage";attack=-1;}
 else if(n.startsWith("rod of the pact keeper")){group="rod-of-the-pact-keeper";attack=dc=-1;classes="Warlock";dcClasses="Warlock";}
 else if(n=="staff of power"){group="staff-of-power";attack=2;ac=saves=2;classes="Sorcerer,Warlock,Wizard";}
 else if(n=="staff of the magi"){group="staff-of-the-magi";attack=2;spellAdvantage=true;classes="Sorcerer,Warlock,Wizard";}
 else if(n=="robe of the archmagi"){group="robe-of-the-archmagi";attack=dc=2;baseAC=15;spellAdvantage=magicAdvantage=true;classes="Sorcerer,Warlock,Wizard";}
 else if(n=="cloak of protection"){group="cloak-of-protection";ac=saves=1;}
 else if(n=="ring of protection"){group="ring-of-protection";ac=saves=1;}
 else if(n=="bracers of defense"){group="bracers-of-defense";ac=2;noArmor=noShield=true;}
 else if(n=="ioun stone of protection"||n=="ioun stone (protection)"||n=="ioun stone, protection"){group="ioun-stone-protection";ac=1;}
 if(group.isEmpty())return {};
 auto m=QRegularExpression("\\+([123])(?:\\s|$|[,)])").match(n);bool generic=n.contains("or +")||n.contains("+1, +2");int variant=m.hasMatch()&&!generic?m.captured(1).toInt():0;
 if(attack<0){attack=variant;if(dc<0)dc=variant;r["variantRequired"]=true;}
 r["ac"]=ac;r["saves"]=saves;r["baseAC"]=baseAC;r["noArmor"]=noArmor;r["noShield"]=noShield;r["spellAdvantage"]=spellAdvantage;r["magicAdvantage"]=magicAdvantage;r["spellcasterRequired"]=group=="wand-of-the-war-mage";r["attack"]=attack;r["dc"]=dc;r["variant"]=variant;r["family"]=group;r["attunementRequired"]=true;r["attuneClasses"]=classes;r["dcClasses"]=dcClasses;r["attackClasses"]="";r["held"]=group.startsWith("staff-")||group.startsWith("wand-")||group.startsWith("rod-");r["known"]=true;return r.toVariantMap();
}
static QString primaryAbility(const QJsonObject &d,QString cls){auto settings=d.value("spellcastingSettings").toObject();QString selected=settings.value("ability").toString("AUTO");if(selected!="AUTO")return selected;QString ability=classAbility(cls);if(ability=="NONE"){QString feat=d.value("spellSetup").toObject().value("featAbility").toString();if(QStringList{"INT","WIS","CHA"}.contains(feat))ability=feat;}return ability;}
QVariantMap CharacterState::spellcastingNumbers(const QString &ability,const QString &cls,const QJsonObject &previewSettings) const {
 auto settings=previewSettings.isEmpty()?m_data.value("spellcastingSettings").toObject():previewSettings;int attackBonus=0,dcBonus=0;QVariantList items;QMap<QString,QPair<int,int>> groups;
 auto scope=[&](QString names){if(names.trimmed().isEmpty())return true;for(auto n:names.split(','))if(n.trimmed().compare(cls,Qt::CaseInsensitive)==0)return true;return false;};
 const auto inventory=m_data.value("inventory").toArray();for(int i=0;i<inventory.size();++i){auto e=inventory[i].toObject(),saved=e.value("spellBonus").toObject();auto rule=QJsonObject::fromVariantMap(spellItemRules(e.value("name").toString()));if(saved.value("custom").toBool())rule=saved;else if(rule.isEmpty()&&!saved.isEmpty())rule=saved;
  if(rule.isEmpty())continue;int a=rule.value("attack").toInt(),dc=rule.value("dc").toInt();bool needsVariant=rule.value("variantRequired").toBool();int variant=saved.value("variant").toInt(rule.value("variant").toInt());if(needsVariant){a=variant;dc=rule.value("family")=="rod-of-the-pact-keeper"?variant:0;}
  QString reason=magicItemEligibility(e,rule);bool active=e.value("equipped").toBool();
  if(reason.isEmpty()&&needsVariant&&(variant<1||variant>3))reason="Choose +1, +2 or +3";
  int appliedAttack=reason.isEmpty()&&scope(rule.value("attackClasses").toString())?a:0,appliedDC=reason.isEmpty()&&scope(rule.value("dcClasses").toString())?dc:0;
  QString group=family(rule.value("family").toString(e.value("name").toString()));auto best=groups.value(group);groups[group]={qMax(best.first,appliedAttack),qMax(best.second,appliedDC)};
  if(reason.isEmpty())reason=(!appliedAttack&&!appliedDC)?"Does not affect this spell source":"Eligible; same-item bonuses use highest only";
  items.append(QVariantMap{{"index",i},{"name",e.value("name").toString()},{"attack",appliedAttack},{"dc",appliedDC},{"ac",rule.value("ac").toInt()},{"saves",rule.value("saves").toInt()},{"reason",reason},{"active",active},{"attuned",saved.value("attuned").toBool()}});
 }
 for(auto v:groups){attackBonus+=v.first;dcBonus+=v.second;}
 bool enabled=ability!="NONE";int base=enabled?m_data.value("proficiencyBonus").toInt()+modifier(m_data,ability):0;int otherA=settings.value("attackAdjustment").toInt(),otherDC=settings.value("dcAdjustment").toInt();int automaticA=enabled?base+attackBonus+otherA:0,automaticDC=enabled?8+base+dcBonus+otherDC:0;
 int attack=settings.value("attackOverride").toBool()?settings.value("attackValue").toInt():automaticA,dc=settings.value("dcOverride").toBool()?settings.value("dcValue").toInt():automaticDC;
 return {{"ability",ability},{"className",cls},{"abilityModifier",modifier(m_data,ability)},{"proficiency",m_data.value("proficiencyBonus").toInt()},{"itemAttack",attackBonus},{"itemDC",dcBonus},{"attackAdjustment",otherA},{"dcAdjustment",otherDC},{"automaticAttack",automaticA},{"automaticDC",automaticDC},{"attack",attack},{"dc",dc},{"items",items},{"settings",settings.toVariantMap()},{"enabled",enabled}};
}
QVariantMap CharacterState::spellcasting() const {auto settings=m_data.value("spellcastingSettings").toObject();QString cls=settings.value("className").toString("AUTO");if(cls=="AUTO")cls=characterClass();return spellcastingNumbers(primaryAbility(m_data,cls),cls);}
QVariantMap CharacterState::spellcastingForSpell(int index) const {
 const auto spells=m_data.value("spells").toArray();if(index<0||index>=spells.size())return spellcasting();auto s=spells[index].toObject();auto primary=spellcasting();QString cls=s.value("spellcastingClass").toString(),ability=s.value("spellcastingAbility").toString();
 if(cls.isEmpty()){QString source=s.value("source").toString();cls=m_levelingCatalog.contains(source)?source:primary.value("className").toString();}
 if(ability.isEmpty()&&ritualFeat(s))ability=m_data.value("spellSetup").toObject().value("featAbility").toString();
 if(ability.isEmpty())ability=cls==primary.value("className").toString()?primary.value("ability").toString():classAbility(cls);if(ability=="NONE"||ability.isEmpty())ability=primary.value("ability").toString();return spellcastingNumbers(ability,cls);
}
QVariantMap CharacterState::previewSpellcasting(const QString &json) const {auto s=QJsonDocument::fromJson(json.toUtf8()).object();auto d=m_data;d["spellcastingSettings"]=s;QString cls=s.value("className").toString("AUTO");if(cls=="AUTO")cls=characterClass();return spellcastingNumbers(primaryAbility(d,cls),cls,s);}
void CharacterState::initializeSpellcasting(const QJsonObject &draft,QJsonObject &data) const {
 if(draft.value("spellcastingSettings").isObject()){data["spellcastingSettings"]=draft.value("spellcastingSettings");return;}
 QString ability=primaryAbility(data,data.value("className").toString());int base=data.value("proficiencyBonus").toInt()+modifier(data,ability);QJsonObject s{{"ability","AUTO"},{"className","AUTO"}};
 if(ability!="NONE"){if(draft.value("spellAttackBonus").toInt()!=0)s["attackAdjustment"]=draft.value("spellAttackBonus").toInt()-base;if(draft.value("spellSaveDC").toInt()!=0)s["dcAdjustment"]=draft.value("spellSaveDC").toInt()-8-base;}
 else{if(draft.value("spellAttackBonus").toInt()!=0){s["attackOverride"]=true;s["attackValue"]=draft.value("spellAttackBonus");}if(draft.value("spellSaveDC").toInt()!=0){s["dcOverride"]=true;s["dcValue"]=draft.value("spellSaveDC");}}
 data["spellcastingSettings"]=s;
}
void CharacterState::normalizeSpellcasting(){
 if(!m_data.value("spellcastingSettings").isObject()){
  QString ability=primaryAbility(m_data,characterClass());int oldPB=m_data.value("spellMigrationPreviousPB").toInt(m_data.value("proficiencyBonus").toInt());int base=oldPB+modifier(m_data,ability);QJsonObject s{{"ability","AUTO"},{"className","AUTO"}};
  if(ability!="NONE"){int a=m_data.value("spellAttackBonus").toInt(),dc=m_data.value("spellSaveDC").toInt();if(a)s["attackAdjustment"]=a-base;if(dc)s["dcAdjustment"]=dc-8-base;s["reviewLegacy"]=s.value("attackAdjustment").toInt()!=0||s.value("dcAdjustment").toInt()!=0;}
  else{int a=m_data.value("spellAttackBonus").toInt(),dc=m_data.value("spellSaveDC").toInt();if(a){s["attackOverride"]=true;s["attackValue"]=a;}if(dc){s["dcOverride"]=true;s["dcValue"]=dc;}s["reviewLegacy"]=a!=0||dc!=0;}
  m_data["spellcastingSettings"]=s;
 }
 m_data.remove("spellMigrationPreviousPB");auto totals=spellcasting();m_data["spellAttackBonus"]=totals.value("attack").toInt();m_data["spellSaveDC"]=totals.value("dc").toInt();m_data["spellcastingAbility"]=totals.value("ability").toString();
}
bool CharacterState::saveSpellcasting(const QString &json){
 auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject())return characterFailure("Check spellcasting settings.");auto s=doc.object();if(!QStringList{"AUTO","NONE","STR","DEX","CON","INT","WIS","CHA"}.contains(s.value("ability").toString()))return characterFailure("Choose a spellcasting ability.");QString cls=s.value("className").toString("AUTO");if(cls!="AUTO"&&!m_levelingCatalog.contains(cls)&&cls!="Custom")return characterFailure("Choose the spell source class.");
 for(QString k:{"attackAdjustment","dcAdjustment","attackValue","dcValue","attunementLimit"})if(s.contains(k)){double number=s.value(k).toDouble(9999);if(number!=int(number)||number<-99||number>99||(k=="dcValue"&&number<0)||(k=="attunementLimit"&&(number<0||number>20)))return characterFailure("Enter whole-number bonuses; DC must be nonnegative and attunement limit 0–20.");}
 s["reviewLegacy"]=false;m_data["spellcastingSettings"]=s;finish("Saved automatic spellcasting / overrides");return true;
}
bool CharacterState::saveSpellItem(int index,const QString &json){
 auto a=m_data.value("inventory").toArray();auto doc=QJsonDocument::fromJson(json.toUtf8());if(index<0||index>=a.size()||!doc.isObject())return characterFailure("Choose an inventory item first.");auto s=doc.object();for(QString k:{"attack","dc","ac","saves","variant"}){double n=s.value(k).toDouble();if(n!=int(n)||n<0||n>20||(k=="variant"&&n>3))return characterFailure("Use whole-number item bonuses 0–20; variant must be 0–3.");}
 if(s.contains("baseAC")){double base=s.value("baseAC").toDouble(-1);if(base!=int(base)||base<0||base>40)return characterFailure("Alternative base AC must be a whole number from 0 to 40.");}
 auto item=a[index].toObject();if(s.value("attuned").toBool()){int count=0;for(int i=0;i<a.size();++i)if(i!=index&&a[i].toObject().value("spellBonus").toObject().value("attuned").toBool())++count;int limit=m_data.value("spellcastingSettings").toObject().value("attunementLimit").toInt(3);if(count>=limit)return characterFailure("Attunement limit reached. End an attunement first, or change the limit for a feature that allows more.");}
 if(s.value("custom").toBool()){s["family"]=family(item.value("name").toString());for(QString k:{"attuneClasses","attackClasses","dcClasses"})s[k]=s.value(k).toString().left(180);}
 if(item.value("equipSlot").toString("gear")=="gear")item["equipped"]=s.value("active").toBool()&&item.value("qty").toInt()>0;
 s["active"]=item.value("equipped").toBool();item["magicEquipmentVersion"]=1;item["spellBonus"]=s;a[index]=item;m_data["inventory"]=a;finish("Saved magic-item effects: "+item.value("name").toString());return true;
}
