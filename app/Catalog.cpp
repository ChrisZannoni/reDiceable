#include "CharacterState.h"
#include <QFile>
#include <QJsonDocument>
#include <QRegularExpression>
#include <algorithm>
static QJsonObject catalogData(){static QJsonObject data=[](){QFile f(":/data/catalog.json");f.open(QIODevice::ReadOnly);return QJsonDocument::fromJson(f.readAll()).object();}();return data;}
QJsonObject CharacterState::catalogObject(const QString &id) const {
 for(const auto &key:{QString("spells"),QString("items")})for(auto value:catalogData()[key].toArray())if(value.toObject()["id"].toString()==id)return value.toObject();return {};
}
QVariantMap CharacterState::catalogEntry(const QString &id)const{return catalogObject(id).toVariantMap();}
QVariantMap CharacterState::startingPackages()const{return catalogData()["packages"].toObject().toVariantMap();}
QVariantList CharacterState::catalogEntries(const QString &kind,const QString &query,const QString &className,int maxLevel)const{
 QString needle=query.trimmed();needle.replace(QChar(0x2019),QChar(39));QVariantList result;for(auto value:catalogData()[kind=="spell"?"spells":"items"].toArray()){
  auto entry=value.toObject();if(!entry["name"].toString().contains(needle,Qt::CaseInsensitive))continue;
  if(kind=="spell"&&((!className.isEmpty()&&!entry["classes"].toArray().contains(className))||(maxLevel>=0&&entry["level"].toInt()>maxLevel)))continue;
  result.append(entry.toVariantMap());
 }return result;
}
QVariantMap CharacterState::spellCreationGuide(const QString &className,int level)const{
 level=qBound(1,level,20);auto cls=m_levelingCatalog[className].toObject();QJsonObject row;for(auto r:cls["levels"].toArray())if(r.toObject()["level"].toInt()==level)row=r.toObject();
 int maximum=0;auto pools=row["slots"].toObject();for(auto it=pools.begin();it!=pools.end();++it)if(it.value().toInt()>0)maximum=qMax(maximum,it.key().toInt());if(className=="Warlock")maximum=row["pactLevel"].toInt();
 QStringList text,counters;text<<QString("%1 level %2 — SRD class spellcasting guide").arg(className).arg(level);
 if(!row.contains("preparedSpells")&&!row.contains("cantrips"))text<<"This class has no base-class Spellcasting at this level. Subclass, background, feat and species spells are separate: use ALL CLASSES and ALL LEVELS, and follow their rules.";
 else {
  text<<QString("Class cantrips: %1. Prepared leveled spells: %2. Highest class slot level: %3.").arg(row["cantrips"].toInt()).arg(row["preparedSpells"].toInt()).arg(maximum);
  if(className=="Wizard")text<<QString("Spellbook: start with six level-1 Wizard spells, then add at least two Wizard spells per Wizard level after 1 (%1 minimum at this level). Add book spells here; your prepared total is separate. Choose your prepared spells manually.").arg(6+2*(level-1));
  if(className=="Cleric"||className=="Druid"||className=="Paladin")text<<"Choose prepared spells from your class list. This catalog tracks spells you add; change your prepared selection manually after rests.";
  if(className=="Bard"||className=="Sorcerer"||className=="Ranger"||className=="Warlock")text<<"Use the class table's prepared total and its replacement rules when you gain levels. Adding a spell here does not grant permission to learn it.";
  if(className=="Warlock"){
   counters<<QString("Pact slots (level %1) | %2 | short").arg(maximum).arg(row["pactSlots"].toInt());text<<"Pact slots recover on a Short or Long Rest. Mystic Arcanum (Warlock 11+) is separate from Pact slots and requires separate spell choices and Long Rest counters.";
  }else for(int i=1;i<=9;i++)if(pools[QString::number(i)].toInt())counters<<QString("Level %1 slots | %2 | long").arg(i).arg(pools[QString::number(i)].toInt());
  text<<"Slot counts are uses, not the number of spells you can choose. Always-prepared subclass spells, feats and species can add choices beyond these base-class totals. Multiclass slot totals need manual calculation.";
 }
 text<<"Open ? to read a spell's complete rules. Added cantrips are at will; leveled spells use manual tracking. Cast logs the spell; spend its matching slot counter separately. For free feat/species casts, edit the casting mode and resource after creation.";
 return QVariantMap{{"text",text.join("\n\n")},{"maxSpellLevel",maximum},{"cantrips",row["cantrips"].toInt()},{"preparedSpells",row["preparedSpells"].toInt()},{"counters",counters.join("\n")},{"page",cls["sourcePage"].toInt(104)},{"slots",pools.toVariantMap()},{"pactSlots",row["pactSlots"].toInt()},{"pactLevel",row["pactLevel"].toInt()},{"hasClassMagic",row.contains("preparedSpells")||row.contains("cantrips")}};
}
static QJsonObject spellRecord(QJsonObject entry,QString source){entry["casting"]=entry["level"].toInt()==0?"atwill":"manual";entry["source"]=source;return entry;}
static QJsonObject itemRecord(QJsonObject entry,int quantity,QVariantMap rules){for(auto i=rules.begin();i!=rules.end();++i)entry[i.key()]=QJsonValue::fromVariant(i.value());if(entry["equipSlot"]=="shield")entry["acBonus"]=2;entry["qty"]=quantity;entry["equipped"]=false;entry["equippedHands"]=QJsonArray{};entry["description"]=entry["weightUnknown"].toBool()?QString("SRD 5.2.1 p. %1. Weight, cost, attunement and effects need manual review. Weight currently excluded from carried total; edit this item to set its actual weight.").arg(entry["page"].toInt()):QString("SRD 5.2.1 p. %1. Pack weights include their contents; do not also add the contents unless you unpack it and remove the pack entry.").arg(entry["page"].toInt());return entry;}
bool CharacterState::addCatalogEntry(const QString &id,int quantity){
 if(!hasCharacter())return characterFailure("Create or choose a character first");auto e=catalogObject(id);if(e.isEmpty()||quantity<1||quantity>99999)return characterFailure("Choose a valid library entry and quantity");
 if(e["kind"]=="spell"){
  auto a=m_data["spells"].toArray();for(auto v:a)if(v.toObject()["name"].toString().compare(e["name"].toString(),Qt::CaseInsensitive)==0)return characterFailure("This spell is already on the character");
  a.append(spellRecord(e,characterClass()));m_data["spells"]=a;
 }else{
  auto a=m_data["inventory"].toArray();bool found=false;for(int i=0;i<a.size();++i){auto item=a[i].toObject();if(item["id"]==id){if(item["qty"].toInt()>999999-quantity)return characterFailure("Item quantity is too large");item["qty"]=item["qty"].toInt()+quantity;a[i]=item;found=true;break;}}
  if(!found)a.append(itemRecord(e,quantity,standardItemRules(e["name"].toString(),e["equipSlot"].toString())));m_data["inventory"]=a;
 }
 m_characterError.clear();finish("Added "+e["name"].toString()+" from library");return true;
}
bool CharacterState::applyCreationCatalog(const QJsonObject &draft,QJsonObject &data,QString &error)const{
 QJsonArray refs=draft["catalogItems"].toArray(),spellRefs=draft["catalogSpells"].toArray();int gold=0;
 const auto packages=catalogData()["packages"].toObject();
 for(const auto &kind:{QString("class"),QString("background")}){
  const QString selection=draft[kind+"Package"].toString();if(selection.isEmpty())continue;
  QString name=draft[kind=="class"?"classChoice":"background"].toString();auto list=packages[kind=="class"?"classes":"backgrounds"].toObject()[name].toArray();QJsonObject pack;
  for(auto option:list)if(option.toObject()["id"]==selection)pack=option.toObject();
  if(pack.isEmpty()){error="The selected equipment package no longer matches the class/background";return false;}
  gold+=pack["gold"].toInt();for(auto item:pack["items"].toArray())refs.append(item);
  const QString choice=pack["choice"].toString();if(!choice.isEmpty()){
   const QString id=draft[kind+"PackageChoice"].toString();if(!packages["choices"].toObject()[choice].toArray().contains(id)){error="Choose the tool, instrument or holy symbol for the "+kind+" equipment package";return false;}refs.append(QJsonObject{{"id",id},{"qty",1}});
  }
 }
 auto inventory=data["inventory"].toArray(),spells=data["spells"].toArray();
 for(auto ref:refs){auto r=ref.toObject(),e=catalogObject(r["id"].toString());int qty=r["qty"].toInt(1);if(e["kind"]!="item"||qty<1||qty>99999){error="Invalid library equipment selection";return false;}bool merged=false;for(int i=0;i<inventory.size();++i){auto item=inventory[i].toObject();if(item["id"]==e["id"]){item["qty"]=item["qty"].toInt()+qty;inventory[i]=item;merged=true;break;}}if(!merged)inventory.append(itemRecord(e,qty,standardItemRules(e["name"].toString(),e["equipSlot"].toString())));}
 for(auto ref:spellRefs){auto e=catalogObject(ref.toString());if(e["kind"]!="spell"){error="Invalid library spell selection";return false;}bool duplicate=false;for(auto v:spells)if(v.toObject()["name"].toString().compare(e["name"].toString(),Qt::CaseInsensitive)==0)duplicate=true;if(duplicate)continue;auto record=spellRecord(e,draft["className"].toString());auto groups=draft["spellGroups"].toObject()[ref.toString()].toArray();record["creationGroups"]=groups;
  for(auto group:groups)if(group.toString().startsWith("arcanum")&&draft["classChoice"]=="Warlock"&&e["level"].toInt()==group.toString().mid(7).toInt()&&draft["level"].toVariant().toInt()>=11+2*(e["level"].toInt()-6)){record["casting"]="resource";record["resourceName"]=e["name"].toString()+" (free cast)";record["source"]="Mystic Arcanum";}
  spells.append(record);}
 auto coins=data["currency"].toObject();coins["GP"]=coins["GP"].toInt()+gold;data["currency"]=coins;data["inventory"]=inventory;data["spells"]=spells;data["spellSetup"]=QJsonObject{{"class",draft["classChoice"]},{"level",draft["level"]},{"groups",draft["spellGroups"]},{"prepared",draft["wizardPrepared"]},{"featAbility",draft["magicInitiateAbility"]},{"completedSteps",draft["spellGuideDone"]}};return true;
}
