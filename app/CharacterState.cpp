#include <QCoreApplication>
#include <QGuiApplication>
#include <QWindow>
#include <QMetaMethod>
#include <QDebug>
#include <QSet>
#include <QThread>
#include <QQuickWindow>
#include <QQuickItem>
#include <QQmlExpression>
#include <QQmlContext>
#include <qqml.h>
#include <algorithm>
#include "CharacterState.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStringList>
#include <QStandardPaths>
#include <QtGlobal>
#include <QUuid>
#include <cmath>

namespace {
int val(const QJsonObject &obj, const char *key) { return obj.value(QLatin1String(key)).toInt(); }
QString textVal(const QJsonObject &obj, const char *key) { return obj.value(QLatin1String(key)).toString(); }
QJsonObject defaultTurn() {
    return QJsonObject{{"number",1},{"actionUsed",false},{"bonusUsed",false},
        {"lightTriggered",false},{"lightExtraUsed",false},{"flameActive",false}};
}
QJsonObject turnState(const QJsonObject &data) {
    auto result=defaultTurn();const auto existing=data.value("turn").toObject();
    for(auto i=existing.begin();i!=existing.end();++i)result.insert(i.key(),i.value());
    return result;
}
QString spellTiming(const QJsonObject &spell) {
    const auto time=spell.value("time").toString().toLower();
    if(time.contains("bonus")||time=="1ba"||time=="ba")return "bonus";
    if(time.contains("reaction"))return "reaction";
    if(time.contains("action"))return "action";
    return "other";
}

}

CharacterState::CharacterState(QObject *parent) : CharacterState(QString(),parent) {}
CharacterState::CharacterState(const QString &dataDirectory,QObject *parent) : QObject(parent)
{
    QFile creationFile(":/data/creation-classes.json");
    if(creationFile.open(QIODevice::ReadOnly))m_creationClasses=QJsonDocument::fromJson(creationFile.readAll()).array();
    for(auto entry:m_creationClasses){const QString name=entry.toObject().value("name").toString();QFile leveling(":/data/leveling/"+name.toLower()+".json");if(leveling.open(QIODevice::ReadOnly))m_levelingCatalog[name]=QJsonDocument::fromJson(leveling.readAll()).object();}
    QFile prices(":/data/item-costs.json");
    if(prices.open(QIODevice::ReadOnly))m_itemCosts=QJsonDocument::fromJson(prices.readAll()).object();
    QFile featureFile(":/data/feature-reference.json");
    if(featureFile.open(QIODevice::ReadOnly))for(auto value:QJsonDocument::fromJson(featureFile.readAll()).array()){
        auto entry=value.toObject();m_featureCatalog[entry["name"].toString().toCaseFolded()]=entry;m_referenceFeatures.append(entry["name"]);
    }
    m_rollSaveTimer.setSingleShot(true);
    m_rollSaveTimer.setInterval(350);
    connect(&m_rollSaveTimer,&QTimer::timeout,this,[this](){save(m_rollChangedCharacter);});
    m_inkSaveTimer.setSingleShot(true);
    m_currencySaveTimer.setSingleShot(true);
    connect(this,&CharacterState::changed,this,&CharacterState::turnChanged);
    connect(this,&CharacterState::changed,this,&CharacterState::guideChanged);
    connect(this,&CharacterState::changed,this,&CharacterState::currencyChanged);
    connect(this,&CharacterState::changed,this,&CharacterState::typedNotesChanged);
    connect(this,&CharacterState::changed,this,&CharacterState::actionChanged);
    connect(this,&CharacterState::currencyChanged,this,&CharacterState::carryingChanged);
    m_currencySaveTimer.setInterval(300);
    connect(&m_currencySaveTimer,&QTimer::timeout,this,[this](){save();});
    m_inkSaveTimer.setInterval(1000);
    connect(&m_inkSaveTimer, &QTimer::timeout, this, &CharacterState::autosaveInk);
    const QString folder = dataDirectory.isEmpty()?qEnvironmentVariable("DICELEAF_DATA_DIR", "/home/root/.local/share/Diceleaf/Diceleaf"):dataDirectory;
    QDir().mkpath(folder);
    m_path = folder + "/character.json";
    QFile preferences(folder+"/preferences.json");if(preferences.open(QIODevice::ReadOnly))m_preferences=QJsonDocument::fromJson(preferences.readAll()).object();

    bool loadedCharacter=false;
    QFile file(m_path);
    if(file.open(QIODevice::ReadOnly)){
        auto saved=QJsonDocument::fromJson(file.readAll()).object();
        if(!saved.value("name").toString().trimmed().isEmpty() && saved.value("abilities").toArray().size()==6){m_data=saved;loadedCharacter=true;}
    }
    if(!loadedCharacter){
        QFile defaults(":/data/default-character.json");
        if(defaults.open(QIODevice::ReadOnly))m_data=QJsonDocument::fromJson(defaults.readAll()).object();
        m_data.remove("characterId");
    }
    // Old page-text indexes caused mixed-column snippets and irrelevant hits.
    // Prefer the bundled heading index whenever a saved SRD index is legacy.
    QJsonObject indexObject;
    QFile savedRules(QStringLiteral("/home/root/.local/share/Diceleaf/Diceleaf") + "/library.json");
    if (savedRules.open(QIODevice::ReadOnly))
        indexObject = QJsonDocument::fromJson(savedRules.readAll()).object();
    if (indexObject.value("source").toString() == "System Reference Document 5.2.1"
        && indexObject.value("indexType").toString() != "headings")
        indexObject = QJsonObject();
    if (indexObject.isEmpty()) {
        QFile packagedRules(":/rules/diceleaf-library-import.json");
        if (packagedRules.open(QIODevice::ReadOnly))
            indexObject = QJsonDocument::fromJson(packagedRules.readAll()).object();
    }
    m_library = indexObject.value("entries").toArray();
    QFile progressionFile(":/data/warlock_leveling.json");
    if (progressionFile.open(QIODevice::ReadOnly))
        m_progression=QJsonDocument::fromJson(progressionFile.readAll()).object().value("levels").toArray();
    const bool legacyEquipment = !m_data.contains("equipmentVersion");
    const bool legacyACAdjustment = !m_data.contains("acAdjustment");
    // Backfill fields when opening a saved character from an older Diceleaf version.
    QFile seedFile(":/data/default-character.json");
    if (!m_data.value("genericCharacter").toBool() && seedFile.open(QIODevice::ReadOnly)) {
        const QJsonObject defaults=QJsonDocument::fromJson(seedFile.readAll()).object();
        for (auto it=defaults.begin(); it!=defaults.end(); ++it)
            if (!m_data.contains(it.key()) && !QStringList{"genericCharacter","className","profileReferenceVersion"}.contains(it.key())) m_data.insert(it.key(),it.value());
    }
    if (m_data.isEmpty()) {
        m_data["name"] = "Adventurer";
        m_data["maxHP"] = 1;
        m_data["hp"] = 1;
    }
    if (legacyACAdjustment) m_data.remove("acAdjustment");
    normalizeEquipment(legacyEquipment);
    m_data["turn"] = turnState(m_data);
    if(!m_data.contains("profileReferenceVersion")){
        if(!m_data.contains("backgroundDetails"))m_data["backgroundDetails"]=QJsonObject{{"background",m_data.value("background")}};
        if(!m_data.contains("proficiencies"))m_data["proficiencies"]=QJsonObject{};
        m_data["profileReferenceVersion"]=1;
    }
    normalizeTypedNotes();
    m_actionState=m_data;
    if(loadedCharacter && QUuid(m_data.value("characterId").toString()).isNull())m_data["characterId"]=QUuid::createUuid().toString(QUuid::WithoutBraces);
    m_actionState=m_data;
    if(loadedCharacter)save();
}

// Keep equipment rules as a single source of truth for the native UI.
static QString slotOf(const QJsonObject &item)
{
    const QString slot=item.value("equipSlot").toString();
    if (QStringList{"gear","weapon","armor","shield"}.contains(slot)) return slot;
    const QString cat=item.value("category").toString().toLower(), name=item.value("name").toString().toLower();
    return name=="shield"?"shield":cat=="weapon"?"weapon":cat=="armor"?"armor":"gear";
}

static int abilityModifier(const QJsonObject &data, const QString &which)
{
    for(const auto &v:data.value("abilities").toArray()) {
        const auto a=v.toObject(); if(a.value("name").toString()==which)return a.value("modifier").toInt();
    }
    return 0;
}

// SRD 5.2.1 pp. 89–92. Custom gear can override these default traits.
static QJsonObject armorRule(const QString &name)
{
    const QString n=name.toLower();
    const QStringList stealth={"padded armor","scale mail","scale mail (dwarf)","half plate armor","ring mail","chain mail","splint armor","plate armor"};
    const QJsonObject details{
        {"padded armor",QJsonArray{11,-1,QStringLiteral("light"),0}},
        {"leather armor",QJsonArray{11,-1,QStringLiteral("light"),0}},
        {"studded leather armor",QJsonArray{12,-1,QStringLiteral("light"),0}},
        {"hide armor",QJsonArray{12,2,QStringLiteral("medium"),0}},
        {"chain shirt",QJsonArray{13,2,QStringLiteral("medium"),0}},
        {"scale mail",QJsonArray{14,2,QStringLiteral("medium"),0}},
        {"scale mail (dwarf)",QJsonArray{14,2,QStringLiteral("medium"),0}},
        {"breastplate",QJsonArray{14,2,QStringLiteral("medium"),0}},
        {"half plate armor",QJsonArray{15,2,QStringLiteral("medium"),0}},
        {"ring mail",QJsonArray{14,0,QStringLiteral("heavy"),0}},
        {"chain mail",QJsonArray{16,0,QStringLiteral("heavy"),13}},
        {"splint armor",QJsonArray{17,0,QStringLiteral("heavy"),15}},
        {"plate armor",QJsonArray{18,0,QStringLiteral("heavy"),15}}};
    const auto values=details.value(n).toArray();
    if (values.isEmpty()) return QJsonObject{};
    return QJsonObject{{"armorBase",values[0]}, {"armorDexCap",values[1]},
        {"armorCategory",values[2]}, {"armorStrengthMin",values[3]},
        {"armorStealthDisadvantage",stealth.contains(n)}};
}
static QJsonObject weaponRule(const QString &name)
{
    const QString n=name.toLower();
    const QStringList heavy={"greatsword","greataxe","glaive","halberd","pike","maul","lance","longbow","heavy crossbow"};
    const QStringList twoHanded={"greatclub","greatsword","greataxe","glaive","halberd","pike","maul","lance","longbow","heavy crossbow","light crossbow","shortbow"};
    const QStringList ranged={"longbow","heavy crossbow","light crossbow","shortbow","hand crossbow"};
    const QStringList light={"dagger","sickle","club","handaxe","light hammer","shortsword","scimitar","hand crossbow"};
    const QStringList nick={"dagger","sickle","light hammer","scimitar"};
    return QJsonObject{{"heavyWeapon",heavy.contains(n)}, {"twoHandedWeapon",twoHanded.contains(n)},
        {"rangedWeapon",ranged.contains(n)}, {"lightWeapon",light.contains(n)}, {"nickWeapon",nick.contains(n)}};
}
void CharacterState::refreshArmorClass()
{
    normalizeMagicEquipment();
    normalizeProficiency();
    normalizeRecoveryState();
    normalizeSpellcasting();
    const QJsonObject tr=m_data.value("armorTraining").toObject();
    const int dex=abilityModifier(m_data,"DEX");
    int score=10+dex,shield=0, speedPenalty=0;
    bool armorUntrained=false, stealthDisadv=false, weaponDisadv=false, weaponBlocked=false;
    QJsonObject wornArmor, equippedShield, mainWeapon, offWeapon;
    QStringList effects;
    int strength=10,dexterity=10;
    for(const auto &v:m_data.value("abilities").toArray()){
        const auto a=v.toObject();
        if(a.value("name").toString()=="STR") strength=a.value("score").toInt(10);
        if(a.value("name").toString()=="DEX") dexterity=a.value("score").toInt(10);
    }
    for(const auto &v:m_data.value("inventory").toArray()){
        const QJsonObject e=v.toObject();
        if(!e.value("equipped").toBool()||e.value("qty").toInt()<1) continue;
        const QString slot=slotOf(e);
        if(slot=="armor")wornArmor=e;
        else if(slot=="shield")equippedShield=e;
        else if(slot=="weapon"){
            const QJsonArray hands=e.value("equippedHands").toArray();
            if(hands.contains("main"))mainWeapon=e;
            if(hands.contains("off"))offWeapon=e;
        }
    }
    if(!wornArmor.isEmpty()){
        const int cap=wornArmor.value("armorDexCap").toInt(-1);
        const QString category=wornArmor.value("armorCategory").toString("light");
        score=wornArmor.value("armorBase").toInt(11)+(category=="heavy"?0:(cap<0?dex:qMin(dex,cap)))+wornArmor.value("acBonus").toInt();
        armorUntrained=!tr.value(category).toBool();
        stealthDisadv=wornArmor.value("armorStealthDisadvantage").toBool();
        const int required=wornArmor.value("armorStrengthMin").toInt();
        if(category=="heavy"&&required>0&&strength<required){
            speedPenalty=10;effects.append(QString("Heavy armor requires STR %1: Speed -10 ft (SRD p. 92)").arg(required));
        }
        if(stealthDisadv)effects.append("Stealth checks have disadvantage from "+wornArmor.value("name").toString()+" (SRD p. 92)");
        if(armorUntrained)effects.append("No "+category+" armor training: STR/DEX D20 tests at disadvantage, cannot cast spells (SRD p. 92)");
    }
    if(!equippedShield.isEmpty()){
        if(tr.value("shield").toBool())shield=2+equippedShield.value("acBonus").toInt();
        else effects.append("Shield not trained: +2 AC does not apply (SRD p. 92)");
    }
    const auto hasHeavyPenalty=[&](const QJsonObject &w){return !w.isEmpty()&&w.value("heavyWeapon").toBool()&&
        (w.value("rangedWeapon").toBool()?dexterity:strength)<13;};
    weaponDisadv=hasHeavyPenalty(mainWeapon)||hasHeavyPenalty(offWeapon);
    if(weaponDisadv)effects.append("Heavy weapon requirement unmet: that weapon's attacks have disadvantage (SRD p. 89)");
    weaponBlocked=!mainWeapon.isEmpty()&&mainWeapon.value("twoHandedWeapon").toBool()&&
        (!equippedShield.isEmpty()||!offWeapon.isEmpty());
    if(weaponBlocked)effects.append("Two-Handed weapon requires both hands (SRD p. 90)");
    const bool lightExtra=!mainWeapon.isEmpty()&&!offWeapon.isEmpty()&&
        mainWeapon.value("lightWeapon").toBool()&&offWeapon.value("lightWeapon").toBool()&&
        !mainWeapon.value("twoHandedWeapon").toBool()&&!offWeapon.value("twoHandedWeapon").toBool();
    bool fightingStyle=false;
    for(const auto &v:m_data.value("features").toArray()){
        if(v.toString().contains("Two-Weapon Fighting",Qt::CaseInsensitive))fightingStyle=true;
    }
    m_data["lightExtraAvailable"]=lightExtra;
    m_data["twoWeaponFightingStyle"]=fightingStyle;
    const auto magical=itemDefenseBonuses();
    if(wornArmor.isEmpty()&&magical.value("baseAC").toInt()>0)score=qMax(score,magical.value("baseAC").toInt()+dex);
    m_data["itemACBonus"]=magical.value("ac");m_data["itemSaveBonus"]=magical.value("saves");
    m_data["itemSpellSaveAdvantage"]=magical.value("spellAdvantage");m_data["itemMagicSaveAdvantage"]=magical.value("magicAdvantage");
    applyItemSaveBonuses(magical.value("saves").toInt());
    m_data["armorClass"]=qMax(0,score+shield+m_data.value("acAdjustment").toInt()+magical.value("ac").toInt());
    m_data["effectiveSpeed"]=qMax(0,m_data.value("speed").toInt()-speedPenalty-5*m_data["exhaustion"].toInt());
    m_data["armorCheckDisadvantage"]=armorUntrained;
    m_data["stealthDisadvantage"]=stealthDisadv||armorUntrained;
    m_data["spellcastingBlocked"]=armorUntrained;
    m_data["weaponDisadvantage"]=weaponDisadv;
    m_data["weaponBlocked"]=weaponBlocked;
    QJsonArray list;for(const QString &v:effects)list.append(v);
    m_data["equipmentWarnings"]=list;
}

void CharacterState::normalizeEquipment(bool legacy)
{
    QJsonArray items=m_data.value("inventory").toArray();
    const QJsonArray oldAttacks=m_data.value("attacks").toArray();
    QStringList weaponNames;
    const int priorAC=m_data.value("armorClass").toInt(10);
    if (!m_data.contains("armorTraining"))
        m_data["armorTraining"]=QJsonObject{{"light",true},{"medium",false},{"heavy",false},{"shield",false}};
    bool armorUsed=false,shieldUsed=false,mainUsed=false,offUsed=false;
    for(int i=0;i<items.size();++i){
        QJsonObject e=items.at(i).toObject(); const QString slot=slotOf(e),name=e.value("name").toString();
        e["equipSlot"]=slot;
        if(slot=="armor"){
            const bool scale=name.contains("Scale",Qt::CaseInsensitive);
            if(!e.contains("armorBase"))e["armorBase"]=scale?14:11;
            if(!e.contains("armorDexCap"))e["armorDexCap"]=scale?2:-1;
            if(!e.contains("armorCategory"))e["armorCategory"]=scale?"medium":"light";
            if(!e.contains("acBonus"))e["acBonus"]=0;
            const auto rules=armorRule(name);
            for(auto i=rules.begin(); i!=rules.end();++i)
                if(!e.contains(i.key()))e[i.key()]=i.value();
        }else if(slot=="shield"){
            if(!e.contains("acBonus"))e["acBonus"]=0;
        }else if(slot=="weapon"){
            weaponNames.append(name);
            const bool dagger=name=="Dagger", longsword=name=="Longsword", sickle=name=="Sickle";
            if(!e.contains("attackAbility"))e["attackAbility"]=dagger?"DEX":"STR";
            if(!e.contains("proficient"))e["proficient"]=true;
            if(!e.contains("attackBonus"))e["attackBonus"]=0;
            if(!e.contains("damageDice"))e["damageDice"]=longsword?"1d8":dagger||sickle?"1d4":"1d6";
            if(!e.contains("damageAbility"))e["damageAbility"]=true;
            if(!e.contains("damageBonus"))e["damageBonus"]=0;
            if(!e.contains("damageType"))e["damageType"]=dagger?"Piercing":"Slashing";
            if(!e.contains("extraDamage"))e["extraDamage"]="";
            if(!e.contains("extraType"))e["extraType"]="";
            const auto rules=weaponRule(name);
            for(auto i=rules.begin();i!=rules.end();++i)
                if(!e.contains(i.key()))e[i.key()]=i.value();
            if(legacy){
                for(const auto &v:oldAttacks){const auto a=v.toObject();if(a.value("name").toString()!=name)continue;
                    e["damageDice"]=a.value("damage").toString("1d6");e["damageAbility"]=false;
                    e["damageType"]=a.value("type").toString("Slashing");
                    e["extraDamage"]=a.value("extraDamage").toString();
                    break;
                }
            }
        }
        bool active=e.value("equipped").toBool()&&e.value("qty").toInt()>0;
        if(slot=="armor"&&active){if(armorUsed)active=false;armorUsed=true;}
        if(slot=="shield"&&active){if(shieldUsed)active=false;shieldUsed=true;}
        if(slot=="weapon"){
            QJsonArray hands=e.value("equippedHands").toArray();
            if(!e.contains("equippedHands")&&active)hands=QJsonArray{QStringLiteral("main")};
            QJsonArray valid;
            for(const auto &h:hands){
                if(valid.size()>=e.value("qty").toInt())break;
                if(h.toString()=="main"&&!mainUsed){valid.append("main");mainUsed=true;}
                if(h.toString()=="off"&&!offUsed){valid.append("off");offUsed=true;}
            }
            e["equippedHands"]=valid;active=!valid.isEmpty();
        }
        e["equipped"]=active;items.replace(i,e);
    }
    // Resolve hand conflicts in old imports: a shield takes the off hand.
    if(shieldUsed){
        for(int i=0;i<items.size();++i){QJsonObject it=items[i].toObject();if(slotOf(it)!="weapon")continue;
            QJsonArray kept;for(const auto &h:it.value("equippedHands").toArray())if(h.toString()!="off")kept.append(h);
            it["equippedHands"]=kept;it["equipped"]=!kept.isEmpty();items.replace(i,it);
        }
    }
    m_data["inventory"]=items;
    if(legacy){
        QJsonArray filtered;
        for(const auto &v:oldAttacks)if(!weaponNames.contains(v.toObject().value("name").toString()))filtered.append(v);
        m_data["attacks"]=filtered;
    }
    m_data["equipmentVersion"]=1;
    m_data["equipmentRulesVersion"]=3;
    if(!m_data.contains("acAdjustment")){
        m_data["acAdjustment"]=0;
        refreshArmorClass();
        int legacyShield=0;
        for(const auto &v:items){const auto e=v.toObject();
            if(slotOf(e)=="shield"&&e.value("equipped").toBool()&&e.value("qty").toInt()>0){
                legacyShield=2+e.value("acBonus").toInt();break;
            }
        }
        const bool shieldTrained=m_data.value("armorTraining").toObject().value("shield").toBool();
        m_data["acAdjustment"]=priorAC-m_data.value("armorClass").toInt()-(shieldTrained?0:legacyShield);
    }
    refreshArmorClass();
}

int CharacterState::equippedWeaponHit(const QJsonObject &item) const
{
    return abilityModifier(m_data,item.value("attackAbility").toString("STR"))
        +(item.value("proficient").toBool(true)?m_data.value("proficiencyBonus").toInt():0)
        +item.value("attackBonus").toInt();
}

QVariantMap CharacterState::standardItemRules(const QString &name, const QString &slot) const
{
    if(slot=="armor")return armorRule(name).toVariantMap();
    if(slot=="weapon"){
        QJsonObject properties=weaponRule(name);
        const QString n=name.toLower();
        const QJsonObject known{
            {"dagger",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d4"),QStringLiteral("Piercing")}},
            {"longsword",QJsonArray{QStringLiteral("STR"),QStringLiteral("1d8"),QStringLiteral("Slashing")}},
            {"greatsword",QJsonArray{QStringLiteral("STR"),QStringLiteral("2d6"),QStringLiteral("Slashing")}},
            {"greataxe",QJsonArray{QStringLiteral("STR"),QStringLiteral("1d12"),QStringLiteral("Slashing")}},
            {"rapier",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d8"),QStringLiteral("Piercing")}},
            {"shortsword",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d6"),QStringLiteral("Piercing")}},
            {"scimitar",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d6"),QStringLiteral("Slashing")}},
            {"longbow",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d8"),QStringLiteral("Piercing")}},
            {"shortbow",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d6"),QStringLiteral("Piercing")}},
            {"light crossbow",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d8"),QStringLiteral("Piercing")}},
            {"heavy crossbow",QJsonArray{QStringLiteral("DEX"),QStringLiteral("1d10"),QStringLiteral("Piercing")}},
            {"maul",QJsonArray{QStringLiteral("STR"),QStringLiteral("2d6"),QStringLiteral("Bludgeoning")}},
            {"battleaxe",QJsonArray{QStringLiteral("STR"),QStringLiteral("1d8"),QStringLiteral("Slashing")}}};
        const auto dice=known.value(n).toArray();
        if(!dice.isEmpty()){
            properties["attackAbility"]=dice[0];properties["damageDice"]=dice[1];
            properties["damageType"]=dice[2];
        }
        return properties.toVariantMap();
    }
    return QVariantMap{};
}

QVariantMap CharacterState::carrying() const
{
    const auto settings=m_data.value("carryingSettings").toObject();
    double gear=0;for(auto value:m_data.value("inventory").toArray()){auto item=value.toObject();gear+=qMax(0,item["qty"].toInt())*qMax(0.0,item["weight"].toDouble());}
    double coins=0;for(auto value:m_data.value("currency").toObject())coins+=qMax(0,value.toInt());coins/=50.0;
    int strength=10;for(auto value:m_data.value("abilities").toArray())if(value.toObject()["name"].toString()=="STR")strength=value.toObject()["score"].toInt(10);
    const double multiplier=settings.value("multiplier").toDouble(15),extra=settings.value("extraWeight").toDouble(0);
    const bool custom=settings.value("useCustomLimit").toBool(),includeCoins=settings.value("includeCoins").toBool(true);
    const double customLimit=settings.value("customLimit").toDouble(strength*multiplier),limit=custom?customLimit:strength*multiplier;
    const double weight=gear+extra+(includeCoins?coins:0);
    return QVariantMap{{"weight",weight},{"gearWeight",gear},{"coinWeight",coins},{"extraWeight",extra},{"strength",strength},{"multiplier",multiplier},{"useCustomLimit",custom},{"customLimit",customLimit},{"includeCoins",includeCoins},{"limit",limit},{"encumbered",weight>limit+0.000001}};
}
void CharacterState::setCarryingSettings(double multiplier,double extraWeight,bool useCustomLimit,double customLimit,bool includeCoins)
{
    if(!qIsFinite(multiplier)||!qIsFinite(extraWeight)||!qIsFinite(customLimit)){finish("Enter valid carrying weights");return;}
    m_data["carryingSettings"]=QJsonObject{{"multiplier",qBound(0.0,multiplier,1000.0)},{"extraWeight",qBound(0.0,extraWeight,1000000.0)},{"useCustomLimit",useCustomLimit},{"customLimit",qBound(0.0,customLimit,1000000.0)},{"includeCoins",includeCoins}};
    finish("Carrying capacity updated");
}

void CharacterState::setArmorTraining(const QString &category, bool trained)
{
    if(!QStringList{"light","medium","heavy","shield"}.contains(category)) return;
    QJsonObject t=m_data.value("armorTraining").toObject();t[category]=trained;m_data["armorTraining"]=t;
    if(category=="medium"&&!trained){auto items=m_data.value("inventory").toArray();for(int i=0;i<items.size();++i){auto item=items[i].toObject();if(slotOf(item)=="armor"&&item.value("armorCategory").toString()=="medium"){item["equipped"]=false;items[i]=item;}}m_data["inventory"]=items;}
    finish("Updated "+category+" equipment training");
}

void CharacterState::toggleEquip(int index)
{
    QJsonArray a=m_data.value("inventory").toArray(); if(index<0||index>=a.size())return;
    QJsonObject e=a.at(index).toObject(); const QString slot=slotOf(e);
    if(slot=="weapon"){toggleEquipHand(index,"main");return;}
    if(e.value("qty").toInt()<1)return;
    if(slot=="gear"){
        if(spellItemRules(e.value("name").toString()).isEmpty()&&!e.value("spellBonus").isObject())return;
        const bool active=!e.value("equipped").toBool();e["equipped"]=active;auto settings=e.value("spellBonus").toObject();settings["active"]=active;e["spellBonus"]=settings;e["magicEquipmentVersion"]=1;a[index]=e;m_data["inventory"]=a;
        finish((active?"Equipped ":"Unequipped ")+e.value("name").toString()+"; magic-item bonuses updated");return;
    }
    const bool active=!e.value("equipped").toBool();
    if(active&&slot=="armor"&&e.value("armorCategory").toString()=="medium"&&!m_data.value("armorTraining").toObject().value("medium").toBool()){
        finish("Medium armor training required before equipping");return;
    }
    if(active){for(int i=0;i<a.size();++i){QJsonObject other=a.at(i).toObject();
        if(slotOf(other)==slot){other["equipped"]=false;a.replace(i,other);}
        if(slot=="shield"&&slotOf(other)=="weapon"){
            QJsonArray hands;for(const auto &h:other.value("equippedHands").toArray())
                if(h.toString()!="off")hands.append(h);
            other["equippedHands"]=hands;other["equipped"]=!hands.isEmpty();a.replace(i,other);
        }
    }}
    e["equipped"]=active;a.replace(index,e);m_data["inventory"]=a;
    finish((active?"Equipped ":"Unequipped ")+e.value("name").toString()+"; AC/attack updated");
}

void CharacterState::toggleEquipHand(int index,const QString &hand)
{
    if(hand!="main"&&hand!="off")return;
    QJsonArray a=m_data.value("inventory").toArray();if(index<0||index>=a.size())return;
    QJsonObject item=a[index].toObject();
    if(slotOf(item)!="weapon"||item.value("qty").toInt()<1)return;
    if(hand=="off"&&item.value("twoHandedWeapon").toBool()){
        finish("Two-Handed weapons cannot occupy the off-hand slot");return;
    }
    QJsonArray current=item.value("equippedHands").toArray();
    if(current.contains(hand)){
        QJsonArray rest;for(const auto &v:current)if(v.toString()!=hand)rest.append(v);
        item["equippedHands"]=rest;item["equipped"]=!rest.isEmpty();a.replace(index,item);
        m_data["inventory"]=a;finish("Unequipped "+item.value("name").toString()+" from "+hand+" hand");return;
    }
    // If the stack has only one copy, moving to the other hand is permitted.
    if(current.size()>=item.value("qty").toInt())current=QJsonArray{};
    QStringList changes;
    for(int i=0;i<a.size();++i){QJsonObject w=a[i].toObject();const QString slot=slotOf(w);
        if(slot=="weapon"){
            QJsonArray kept;for(const auto &h:w.value("equippedHands").toArray()){
                const QString assigned=h.toString();
                if(assigned==hand)continue;
                if(hand=="main"&&item.value("twoHandedWeapon").toBool()&&assigned=="off")continue;
                if(hand=="off"&&assigned=="main"&&w.value("twoHandedWeapon").toBool())continue;
                if(i==index&&current.isEmpty())continue;
                kept.append(assigned);
            }
            w["equippedHands"]=kept;w["equipped"]=!kept.isEmpty();a.replace(i,w);
        }else if(slot=="shield"&&w.value("equipped").toBool()&&
            (hand=="off"||(hand=="main"&&item.value("twoHandedWeapon").toBool()))){
            w["equipped"]=false;a.replace(i,w);changes.append("shield removed");
        }
    }
    item=a[index].toObject();QJsonArray updated=item.value("equippedHands").toArray();updated.append(hand);
    item["equippedHands"]=updated;item["equipped"]=true;a.replace(index,item);
    m_data["inventory"]=a;
    finish("Equipped "+item.value("name").toString()+" in "+hand+" hand"+(changes.isEmpty()?"":" ("+changes.join(", ")+")"));
}

bool CharacterState::upsertEquipment(int index, const QString &itemJson)
{
    const auto doc=QJsonDocument::fromJson(itemJson.toUtf8());
    if(!doc.isObject()||itemJson.size()>30000)return false;
    const QJsonObject incoming=doc.object(); const QString name=incoming.value("name").toString().trimmed();
    if(name.isEmpty())return false;
    QJsonArray a=m_data.value("inventory").toArray();
    QJsonObject old=(index>=0&&index<a.size())?a.at(index).toObject():QJsonObject{};
    const QString rawSlot=incoming.value("equipSlot").toString();
    const QString slot=QStringList{"armor","shield","weapon","gear"}.contains(rawSlot)?rawSlot:"gear";
    QJsonObject e{{"name",name.left(160)},
        {"qty",qBound(0,incoming.value("qty").toInt(1),999999)},
        {"weight",qBound(0.0,incoming.value("weight").toDouble(),100000.0)},
        {"cost",incoming.value("cost").toString(old.value("cost").toString()).trimmed().left(60)},
        {"category",incoming.value("category").toString("Gear").left(100)},
        {"description",incoming.value("description").toString().left(10000)},
        {"equipSlot",slot},
        {"equipped",old.value("equipped").toBool()&&slot==slotOf(old)&&incoming.value("qty").toInt(1)>0}};
    if(slot=="weapon"&&slot==slotOf(old)){
        QJsonArray hands=old.value("equippedHands").toArray();
        while(hands.size()>e.value("qty").toInt())hands.removeLast();
        e["equippedHands"]=hands;e["equipped"]=!hands.isEmpty();
    }
    if(slot=="armor"){
        e["armorStealthDisadvantage"]=incoming.value("armorStealthDisadvantage").toBool();
        e["armorStrengthMin"]=qBound(0,incoming.value("armorStrengthMin").toInt(),30);
        e["armorBase"]=qBound(0,incoming.value("armorBase").toInt(11),40);
        e["armorDexCap"]=qBound(-1,incoming.value("armorDexCap").toInt(-1),10);
        e["armorCategory"]=incoming.value("armorCategory").toString("light").left(20);
        e["acBonus"]=qBound(-20,incoming.value("acBonus").toInt(),20);
    }else if(slot=="shield")e["acBonus"]=qBound(-20,incoming.value("acBonus").toInt(),20);
    else if(slot=="weapon"){
        const QString ability=incoming.value("attackAbility").toString("STR").trimmed().toUpper();
        e["attackAbility"]=QStringList{"STR","DEX","CON","INT","WIS","CHA"}.contains(ability)?ability:"STR";
        e["proficient"]=incoming.value("proficient").toBool(true);
        e["attackBonus"]=qBound(-99,incoming.value("attackBonus").toInt(),99);
        e["damageDice"]=incoming.value("damageDice").toString("1d6").left(40);
        e["damageAbility"]=incoming.value("damageAbility").toBool(true);
        e["damageBonus"]=qBound(-99,incoming.value("damageBonus").toInt(),99);
        e["damageType"]=incoming.value("damageType").toString("Slashing").left(80);
        e["extraDamage"]=incoming.value("extraDamage").toString().left(40);
        e["extraType"]=incoming.value("extraType").toString().left(80);
        e["heavyWeapon"]=incoming.value("heavyWeapon").toBool();
        e["rangedWeapon"]=incoming.value("rangedWeapon").toBool();
        e["twoHandedWeapon"]=incoming.value("twoHandedWeapon").toBool();
        e["lightWeapon"]=incoming.value("lightWeapon").toBool();
        e["nickWeapon"]=incoming.value("nickWeapon").toBool();
        static const QRegularExpression rx("^(\\d{1,3}d\\d{1,4}([+-]\\d{1,4})?|0)$",QRegularExpression::CaseInsensitiveOption);
        auto diceValid=[&](const QString &formula){
            const auto m=rx.match(formula);
            if(!m.hasMatch())return false;
            if(formula=="0")return true;
            static const QRegularExpression parts("^(\\d{1,3})d(\\d{1,4})",QRegularExpression::CaseInsensitiveOption);
            const auto numbers=parts.match(formula);
            return numbers.hasMatch() && numbers.captured(1).toInt()>=1 && numbers.captured(1).toInt()<=100 && numbers.captured(2).toInt()>=2 && numbers.captured(2).toInt()<=1000;
        };
        if(!diceValid(e.value("damageDice").toString())||
           (!e.value("extraDamage").toString().isEmpty()&&!diceValid(e.value("extraDamage").toString()))){
            finish("Use dice like 1d8 or 2d4+1 (1–100 dice, 2–1000 sides)");return false;
        }
    }
    if(name.compare(old.value("name").toString(),Qt::CaseInsensitive)==0){
        for(QString key:{"id","page","weightUnknown","spellBonus","magicEquipmentVersion"})if(old.contains(key))e[key]=old.value(key);
        if(e.value("weight")!=old.value("weight"))e["weightUnknown"]=false;
    }else if(old.value("magicEquippable").toBool()||old.contains("spellBonus"))e["equipped"]=false;
    if(slot=="armor"&&e.value("armorCategory").toString()=="medium"&&!m_data.value("armorTraining").toObject().value("medium").toBool())e["equipped"]=false;
    if(index>=0&&index<a.size())a.replace(index,e);else a.append(e);
    m_data["inventory"]=a;finish("Saved equipment: "+name);return true;
}

void CharacterState::rollEquipmentAttack(int index)
{
    const QJsonArray a=m_data.value("inventory").toArray();if(index<0||index>=a.size())return;
    const QJsonObject it=a.at(index).toObject();
    if(slotOf(it)!="weapon"||!it.value("equipped").toBool()||it.value("qty").toInt()<1)return;
    if(it.value("twoHandedWeapon").toBool()&&m_data.value("weaponBlocked").toBool()){
        finish("Two-Handed weapon requires both hands");return;}
    const QString ability=it.value("rangedWeapon").toBool()?"DEX":"STR";
    int score=10;for(const auto &v:m_data.value("abilities").toArray())if(v.toObject().value("name").toString()==ability)score=v.toObject().value("score").toInt();
    const bool disadvantage=(it.value("heavyWeapon").toBool()&&score<13)||
        (m_data.value("armorCheckDisadvantage").toBool()&&
            QStringList{"STR","DEX"}.contains(it.value("attackAbility").toString()));
    const int first=rollOne(20),second=disadvantage?rollOne(20):first,die=qMin(first,second),hit=equippedWeaponHit(it);
    auto turn=turnState(m_data);turn["actionUsed"]=true;
    if(it.value("lightWeapon").toBool() && it.value("equippedHands").toArray().contains("main"))
        turn["lightTriggered"]=true;
    m_data["turn"]=turn;
    finishRoll(QString("%1 attack: %2 + (%3) = %4%5")
        .arg(it.value("name").toString())
        .arg(disadvantage?QString("%1/%2 disadvantage → %3").arg(first).arg(second).arg(die):QString::number(die))
        .arg(hit).arg(die+hit)
        .arg(die==20?" (natural 20!)":die==1?" (natural 1)":""), die+hit, disadvantage?(first<=second?0:1):0, "ATTACK");
}

void CharacterState::rollEquipmentDamage(int index, bool extraOnly)
{
    const QJsonArray a=m_data.value("inventory").toArray();if(index<0||index>=a.size())return;
    const QJsonObject it=a.at(index).toObject();
    if(slotOf(it)!="weapon"||!it.value("equipped").toBool()||it.value("qty").toInt()<1)return;
    QString mainRoll,extraRoll;
    const int base=extraOnly?0:rollExpression(it.value("damageDice").toString("1d6"),mainRoll,it.value("damageType").toString());
    const int mod=extraOnly?0:(it.value("damageAbility").toBool(true)?abilityModifier(m_data,it.value("attackAbility").toString("STR")):0)+it.value("damageBonus").toInt();
    const int extra=it.value("extraDamage").toString().isEmpty()?0:rollExpression(it.value("extraDamage").toString(),extraRoll,it.value("extraType").toString());
    finishRoll(QString("%1: %2 %3 damage (%4 %5 %6; extra %7 %8 %9)")
        .arg(it.value("name").toString()).arg(base+mod+extra).arg(extraOnly?"EXTRA":"TOTAL")
        .arg(mainRoll).arg(mod).arg(it.value("damageType").toString())
        .arg(extraRoll).arg(extra).arg(it.value("extraType").toString()), base+mod+extra, -1, "DAMAGE");
}

void CharacterState::rollEquipmentLightAttack(int index)
{
    const auto turn=turnState(m_data);
    if(turn.value("bonusUsed").toBool() || !turn.value("lightTriggered").toBool()){
        finish("Make an Attack with the main-hand Light weapon first; Bonus Action must be ready");return;
    }
    if(!m_data.value("lightExtraAvailable").toBool()){
        finish("Equip two Light weapons for an extra attack");return;
    }
    const auto items=m_data.value("inventory").toArray();if(index<0||index>=items.size())return;
    const auto it=items[index].toObject();
    if(!it.value("equippedHands").toArray().contains("off"))return;
    const QString ability=it.value("rangedWeapon").toBool()?"DEX":"STR";
    int score=10;for(const auto &v:m_data.value("abilities").toArray())
        if(v.toObject().value("name").toString()==ability)score=v.toObject().value("score").toInt();
    const bool disadvantage=(it.value("heavyWeapon").toBool()&&score<13)||
        (m_data.value("armorCheckDisadvantage").toBool()&&
         QStringList{"STR","DEX"}.contains(it.value("attackAbility").toString()));
    const int first=rollOne(20),second=disadvantage?rollOne(20):first,die=qMin(first,second);
    auto updated=turn;updated["bonusUsed"]=true;updated["lightExtraUsed"]=true;m_data["turn"]=updated;
    finishRoll(QString("LIGHT EXTRA (Bonus Action) %1 attack: d20 %2 + %3 = %4")
        .arg(it.value("name").toString())
        .arg(disadvantage?QString("%1/%2 (disadv. %3)").arg(first).arg(second).arg(die):QString::number(die))
        .arg(equippedWeaponHit(it)).arg(die+equippedWeaponHit(it)), die+equippedWeaponHit(it), disadvantage?(first<=second?0:1):0, "ATTACK");
}

void CharacterState::rollEquipmentLightDamage(int index)
{
    if(!m_data.value("lightExtraAvailable").toBool() || !turnState(m_data).value("lightExtraUsed").toBool()){finish("Roll the Light extra attack first");return;}
    const auto items=m_data.value("inventory").toArray();if(index<0||index>=items.size())return;
    const QJsonObject it=items[index].toObject();if(!it.value("equippedHands").toArray().contains("off"))return;
    QString mainRoll, extraRoll;
    const int base=rollExpression(it.value("damageDice").toString("1d6"),mainRoll,it.value("damageType").toString());
    const int ability=it.value("damageAbility").toBool(true)?abilityModifier(m_data,it.value("attackAbility").toString("STR")):0;
    const int mod=(m_data.value("twoWeaponFightingStyle").toBool()?ability:qMin(0,ability))+
        it.value("damageBonus").toInt();
    const int extra=it.value("extraDamage").toString().isEmpty()?0:rollExpression(it.value("extraDamage").toString(),extraRoll,it.value("extraType").toString());
    finishRoll(QString("LIGHT extra (Bonus Action) %1: %2 damage [%3 + %4 %5; extra %6 %7]")
        .arg(it.value("name").toString()).arg(base+mod+extra).arg(mainRoll).arg(mod)
        .arg(it.value("damageType").toString()).arg(extraRoll).arg(extra), base+mod+extra, -1, "DAMAGE");
}

QString CharacterState::savePath() const { return m_path; }
static bool availableNotebook(const QDir &library,const QString &id){
    if(id.isEmpty()||id.contains('/')||id.contains('\\'))return false;
    QFile metadata(library.filePath(id+".metadata")),content(library.filePath(id+".content"));
    if(!metadata.open(QIODevice::ReadOnly)||!content.open(QIODevice::ReadOnly))return false;
    const auto meta=QJsonDocument::fromJson(metadata.readAll()).object();
    return !meta.value("deleted").toBool()&&meta.value("parent").toString()!="trash"&&QJsonDocument::fromJson(content.readAll()).object().value("fileType").toString()=="notebook";
}
QString CharacterState::nativeNotebookName() const {
    QString name=m_data.value("name").toString().trimmed();if(!hasCharacter()||name.isEmpty())return "reDiceable";
    for(auto other:characters()){auto character=other.toMap();if(character.value("id").toString()!=activeCharacterId()&&character.value("name").toString().trimmed().compare(name,Qt::CaseInsensitive)==0)return name+" ["+activeCharacterId().left(8)+"]";}
    return name;
}
QString CharacterState::nativeNotebookId(const QString &title) const {
    QDir library(qEnvironmentVariable("REDICEABLE_NOTEBOOK_DIR","/home/root/.local/share/remarkable/xochitl"));
    QSet<QString> claimed;auto links=m_preferences.value("nativeNotebooks").toObject();for(auto i=links.begin();i!=links.end();++i)if(i.key()!=activeCharacterId())claimed.insert(i.value().toString());
    for(const auto &name:library.entryList({"*.metadata"},QDir::Files)){
        QString id=name.left(name.size()-9);if(claimed.contains(id)||!availableNotebook(library,id))continue;
        QFile file(library.filePath(name));if(!file.open(QIODevice::ReadOnly))continue;
        auto meta=QJsonDocument::fromJson(file.readAll()).object();
        if(meta.value("visibleName").toString().trimmed().compare(title.trimmed(),Qt::CaseInsensitive)==0)return id;
    }
    return {};
}
QString CharacterState::characterNotebookId() const {
    QDir library(qEnvironmentVariable("REDICEABLE_NOTEBOOK_DIR","/home/root/.local/share/remarkable/xochitl"));
    QString linked=m_preferences.value("nativeNotebooks").toObject().value(activeCharacterId()).toString();
    if(availableNotebook(library,linked))return linked;
    return nativeNotebookId(nativeNotebookName());
}
QString CharacterState::legacyNotebookId() const {
    QString id=nativeNotebookId("reDiceable");return id.isEmpty()?nativeNotebookId("Diceleaf Notes"):id;
}
bool CharacterState::nativeNotebookExists() const { return !characterNotebookId().isEmpty(); }
bool CharacterState::legacyNativeNotebookExists() const { return !legacyNotebookId().isEmpty(); }
bool CharacterState::openNativeNotes(bool legacy) {
    flushInk();
    const QString documentId=legacy?legacyNotebookId():characterNotebookId();
    if(legacy && documentId.isEmpty()){finish("The earlier notebook was not found. Use a notebook named "+nativeNotebookName()+" and try Notes again.");return false;}
    QList<QObject *> pending;
    for(auto window:QGuiApplication::allWindows())if(auto quick=qobject_cast<QQuickWindow *>(window))pending.append(quick->contentItem());
    QSet<QObject *> seen;
    while(!pending.isEmpty()){
        auto object=pending.takeLast();if(!object||seen.contains(object))continue;seen.insert(object);
        pending.append(object->children());if(auto item=qobject_cast<QQuickItem *>(object))for(auto child:item->childItems())pending.append(child);
        if(!QString(object->metaObject()->className()).startsWith("Navigator_QML"))continue;
        QString script;
        if(documentId.isEmpty()){
            script="windowNavigator.open('library-ui/window/create-notebook', { currentFolderId: explorer.currentFolderId, onCreated: (id) => { windowNavigator.open('legacydevice/window/main', {documentId:id}); }, openedFrom: 'reDiceable' })";
        } else {
            const QString quoted=QString::fromUtf8(QJsonDocument(QJsonArray{documentId}).toJson(QJsonDocument::Compact));
            script="windowNavigator.open('legacydevice/window/main', {documentId: "+quoted+"[0]})";
        }
        QQmlExpression action(qmlContext(object),object,script);
        action.evaluate();
        if(action.hasError()){qWarning()<<"Diceleaf native notes:"<<action.error();return false;}
        if(!documentId.isEmpty()&&hasCharacter()){
            auto preferences=m_preferences,links=preferences.value("nativeNotebooks").toObject();links[activeCharacterId()]=documentId;preferences["nativeNotebooks"]=links;savePreferences(preferences);
        }
        qInfo()<<"Diceleaf: native notes route opened; existing notebook:"<<!documentId.isEmpty();
        return true;
    }
    finish("Unable to reach the native notebook navigator. Reopen Diceleaf and try again.");
    return false;
}
void CharacterState::inspectNativeNotes() {
    for(const QString &path: {QString(":/qml/device/view/navigator/Navigator.qml"),QString(":/qml/device/view/main/MainView.qml"),QString(":/qml/device/view/documentview/DocumentView.qml")}) {
        QFile source(path);
        if(!source.open(QIODevice::ReadOnly))continue;
        const auto data=QString::fromUtf8(source.readAll());
        for(const QString &name:{QString("function createNotebook"),QString("function openDocument_helper"),QString("function openDocument("),QString("function openDocumentOnPage")}){
            int pos=data.indexOf(name);
            if(pos>=0)qInfo().noquote()<<"Diceleaf native source:"<<path<<data.mid(pos,2300);
        }
    }
    QList<QObject *> roots{QCoreApplication::instance()};
    for(auto window:QGuiApplication::allWindows()){
        roots.append(window);
        if(auto quick=qobject_cast<QQuickWindow *>(window))roots.append(quick->contentItem());
    }
    QSet<QObject *> seen;
    while(!roots.isEmpty()){
        auto object=roots.takeLast();if(!object||seen.contains(object))continue;seen.insert(object);
        roots.append(object->children());
        if(auto item=qobject_cast<QQuickItem *>(object))for(auto child:item->childItems())roots.append(child);
            auto meta=object->metaObject();
            for(int i=0;i<meta->methodCount();++i){auto method=meta->method(i);auto name=method.name().toLower();
                if((name.contains("open")&&name.contains("doc")) || (name.contains("create")&&(name.contains("doc")||name.contains("notebook"))))
                    qInfo()<<"Diceleaf native navigation:"<<meta->className()<<object->objectName()<<method.methodSignature();
            }
    }
    qInfo()<<"Diceleaf native scan objects:"<<seen.size();
}

bool CharacterState::characterFailure(const QString &message)
{
    m_characterError=message;emit charactersChanged();return false;
}
QVariantList CharacterState::characters() const
{
    QVariantList result;QDir folder(QFileInfo(m_path).absolutePath()+"/characters");
    for(const auto &name:folder.entryList({"*.json"},QDir::Files,QDir::Name)){
        QFile file(folder.filePath(name));if(!file.open(QIODevice::ReadOnly))continue;
        auto data=QJsonDocument::fromJson(file.readAll()).object();const QString id=data["characterId"].toString();
        if(QUuid(id).isNull()||name!=id+".json"||data["name"].toString().isEmpty())continue;
        result.append(QVariantMap{{"id",id},{"name",data["name"].toString()},{"classLevel",data["classLevel"].toString()},
            {"species",data["species"].toString()},{"hp",data["hp"].toInt()},{"maxHP",data["maxHP"].toInt()},{"active",id==activeCharacterId()}});
    }
    std::sort(result.begin(),result.end(),[](const QVariant &a,const QVariant &b){auto x=a.toMap(),y=b.toMap();if(x["active"]!=y["active"])return x["active"].toBool();return QString::localeAwareCompare(x["name"].toString(),y["name"].toString())<0;});
    return result;
}
bool CharacterState::activateCharacter(const QJsonObject &data)
{
    if(!save())return false; // Commit pending rolls, coins and ink to the character being left.
    const auto previous=m_data;m_data=data;normalizeTypedNotes();normalizeEquipment(false);m_data["turn"]=turnState(m_data);
    if(!save()){m_data=previous;emit charactersChanged();return false;}
    m_inkSaveTimer.stop();m_currencySaveTimer.stop();m_rollSaveTimer.stop();m_inkPending=false;
    m_undoStates.clear();m_actionState=m_data;m_characterError.clear();
    emit undoChanged();emit changed();emit charactersChanged();emit characterSwitched();return true;
}
bool CharacterState::switchCharacter(const QString &id)
{
    if(QUuid(id).isNull())return characterFailure("Choose a valid character.");
    if(id==activeCharacterId()){m_characterError.clear();emit charactersChanged();emit characterSwitched();return true;}
    QFile file(QFileInfo(m_path).absolutePath()+"/characters/"+id+".json");
    if(!file.open(QIODevice::ReadOnly))return characterFailure("This character could not be opened.");
    auto data=QJsonDocument::fromJson(file.readAll()).object();
    if(data["characterId"].toString()!=id||data["name"].toString().trimmed().isEmpty()||data["abilities"].toArray().size()!=6)
        return characterFailure("This character's saved data is incomplete.");
    return activateCharacter(data);
}
bool CharacterState::createCharacter(const QString &json)
{
    if(json.size()>150000)return characterFailure("The character draft is too large.");
    const auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject())return characterFailure("The character draft could not be read.");
    const auto draft=doc.object();
    const QString creationId=draft["_creationDraftId"].toString();
    if(!creationId.isEmpty()){
        if(QUuid(creationId).isNull()||QUuid(creationId).toString(QUuid::WithoutBraces)!=creationId)return characterFailure("Choose a valid creation draft.");
        if(QFile::exists(QFileInfo(m_path).absolutePath()+"/characters/"+creationId+".json"))return switchCharacter(creationId);
        if(creationDraft(creationId).isEmpty())return characterFailure("This creation draft could not be found.");
    }
    const QString name=draft["name"].toString().simplified(),className=draft["className"].toString().simplified();
    if(name.isEmpty()||name.size()>100)return characterFailure("Enter a character name (up to 100 characters).");
    if(className.isEmpty()||className.size()>100)return characterFailure("Choose a class or enter a custom class name.");
    QString problem;
    auto integer=[&](const QJsonObject &object,const QString &key,int minimum,int maximum,int fallback){
        if(!object.contains(key))return fallback;
        bool valid=false;int value=object[key].toVariant().toString().toInt(&valid);
        if(!valid||value<minimum||value>maximum)problem=QString("%1 must be a whole number from %2 to %3.").arg(key).arg(minimum).arg(maximum);
        return value;
    };
    int level=integer(draft,"level",1,20,1),bonus=draft["proficiencyOverride"].toBool()?integer(draft,"bonus",0,20,2+(level-1)/4):2+(level-1)/4;
    QJsonObject data{{"characterId",creationId.isEmpty()?QUuid::createUuid().toString(QUuid::WithoutBraces):creationId},{"genericCharacter",true},{"profileReferenceVersion",1},
        {"name",name},{"className",className},{"classLevel",className+" "+QString::number(level)},{"level",level},
        {"species",draft["species"].toString().trimmed().left(160)},{"background",draft["background"].toString().trimmed().left(160)},
        {"proficiencyBonus",bonus},{"proficiencyOverride",draft["proficiencyOverride"].toBool()},{"proficiencyOverrideValue",bonus},{"maxHP",integer(draft,"maxHP",1,9999,10)},{"speed",integer(draft,"speed",0,999,30)},
        {"initiative",integer(draft,"initiative",-99,99,0)},{"spellAttackBonus",integer(draft,"spellAttackBonus",-99,99,0)},
        {"spellSaveDC",integer(draft,"spellSaveDC",0,99,8)},{"pactLevel",0},{"pactMax",0},{"pactUsed",0},
        {"hitDiceNeedsReview",false},{"exhaustion",0},{"tempHP",0},{"deathSuccesses",0},{"deathFailures",0},{"concentration",""},{"manualDice",false},
        {"activeConditions",QJsonArray{}},{"attacks",QJsonArray{}},{"notes",""},{"turn",defaultTurn()},
        {"equipmentVersion",1},{"equipmentRulesVersion",2},{"features",QJsonArray{}},{"featureDetails",QJsonObject{}},
        {"inkPages",QJsonArray{QJsonObject{{"title","Session notes"},{"strokes",QJsonArray{}}}}},
        {"levelGuide",QJsonObject{{"selectedLevel",qMin(20,level+1)},{"completed",QJsonObject{}}}}};
    const QStringList names={"STR","DEX","CON","INT","WIS","CHA"};
    auto scores=draft["scores"].toObject(),ranks=draft["skillRanks"].toObject();auto saves=draft["saveProficiencies"].toArray();
    QJsonArray abilities,skills;QJsonObject modifiers;
    for(const auto &ability:names){int score=integer(scores,ability,1,30,10),modifier=int(std::floor((score-10)/2.0));modifiers[ability]=modifier;
        abilities.append(QJsonObject{{"name",ability},{"score",score},{"modifier",modifier},{"save",modifier+(saves.contains(ability)?bonus:0)},{"saveProficient",saves.contains(ability)}});}
    QFile seed(":/data/default-character.json");if(!seed.open(QIODevice::ReadOnly))return characterFailure("Skill definitions are unavailable.");
    const auto definitions=QJsonDocument::fromJson(seed.readAll()).object();
    data["conditions"]=definitions.value("conditions");
    for(auto value:definitions.value("skills").toArray()){
        auto skill=value.toObject();const QString skillName=skill["name"].toString();int rank=integer(ranks,skillName,0,2,0);
        skill["proficiencyRank"]=rank;skill["bonus"]=modifiers[skill["ability"].toString()].toInt()+rank*bonus;skills.append(skill);
    }
    data["abilities"]=abilities;data["skills"]=skills;data["hp"]=data.value("maxHP");
    int dex=modifiers["DEX"].toInt(),ac=integer(draft,"armorClass",0,99,10+dex);data["armorClass"]=ac;data["acAdjustment"]=ac-(10+dex);
    QJsonObject armor;for(const auto &key:{QString("light"),QString("medium"),QString("heavy"),QString("shield")})armor[key]=draft["armorTraining"].toObject()[key].toBool();data["armorTraining"]=armor;
    QJsonObject prof;for(const auto &key:{QString("weapons"),QString("tools"),QString("languages")})prof[key]=draft[key].toString().trimmed().left(10000);data["proficiencies"]=prof;
    data["backgroundDetails"]=QJsonObject{{"background",data["background"]},{"abilityScoreNotes",draft["originNotes"].toString().left(10000)}};
    auto lines=[](const QJsonValue &value){return value.toString().split(QRegularExpression("[\\r\\n]+"),Qt::SkipEmptyParts);};
    QJsonArray features;for(const auto &line:lines(draft["features"]))if(!line.trimmed().isEmpty()&&!features.contains(line.trimmed()))features.append(line.trimmed().left(160));data["features"]=features;
    QJsonArray gear;
    for(const auto &line:lines(draft["gear"])){
        auto parts=line.split('|');QString itemName=parts[0].trimmed();if(itemName.isEmpty())return characterFailure("An equipment line needs an item name.");
        QJsonObject raw;if(parts.size()>1)raw["quantity"]=parts[1].trimmed();int qty=integer(raw,"quantity",1,99999,1);
        bool valid=true;double weight=parts.size()>2?parts[2].trimmed().toDouble(&valid):0;
        if(!valid||!std::isfinite(weight)||weight<0||weight>100000)return characterFailure("Equipment weight must be a nonnegative number: "+itemName);
        gear.append(QJsonObject{{"name",itemName.left(160)},{"qty",qty},{"weight",weight},{"category","Gear"},{"description",""},{"equipped",false},{"equipSlot","gear"}});
    }
    data["inventory"]=gear;
    QJsonArray spells;
    for(const auto &line:lines(draft["spells"])){
        auto parts=line.split('|');QString spellName=parts[0].trimmed();QJsonObject raw;if(parts.size()>1)raw["spell level"]=parts[1].trimmed();int spellLevel=integer(raw,"spell level",0,9,0);
        if(spellName.isEmpty())return characterFailure("A spell line needs a name.");
        spells.append(QJsonObject{{"name",spellName.left(120)},{"level",spellLevel},{"time","Action"},{"range",""},{"duration",""},{"source",className},{"casting",spellLevel==0?"atwill":"manual"},{"concentration",false}});
    }
    data["spells"]=spells;
    QJsonArray resources;
    for(const auto &line:lines(draft["resources"])){
        auto parts=line.split('|');if(parts.size()<2||parts[0].trimmed().isEmpty())return characterFailure("Use this counter format: Name | maximum | short or long.");
        QJsonObject raw{{"counter maximum",parts[1].trimmed()}};int maximum=integer(raw,"counter maximum",1,9999,1);
        QString recharge=parts.size()>2?parts[2].trimmed().toLower():"long";if(!QStringList{"short","long","dawn","manual"}.contains(recharge))return characterFailure("Counter recovery must be short, long, dawn or manual.");
        resources.append(QJsonObject{{"name",parts[0].trimmed().left(160)},{"max",maximum},{"used",0},{"recharge",recharge}});
    }
    data["resources"]=resources;data["currency"]=QJsonObject{{"CP",0},{"SP",0},{"EP",0},{"GP",integer(draft,"gold",0,100000000,0)},{"PP",0}};
    QString catalogError;if(!applyCreationCatalog(draft,data,catalogError))return characterFailure(catalogError);
    initializeSpellcasting(draft,data);
    data["creationNotes"]=draft["creationNotes"].toString().left(16000);
    if(!data["creationNotes"].toString().trimmed().isEmpty()){
        auto f=data["features"].toArray();if(!f.contains("Creation choices"))f.append("Creation choices");data["features"]=f;
        data["featureDetails"]=QJsonObject{{"Creation choices",QJsonObject{{"category","Other"},{"description",data["creationNotes"]},{"source","Character creation"}}}};
    }
    data["log"]="Created "+name+". Review equipment and spells before playing.";
    if(!problem.isEmpty())return characterFailure(problem);
    if(!activateCharacter(data))return false;
    if(!creationId.isEmpty()){QFile::remove(QFileInfo(m_path).absolutePath()+"/creation-drafts/"+creationId+".json");emit creationDraftsChanged();}
    return true;
}

QVariantList CharacterState::featureEntries() const
{
    QVariantList result;int index=0;const auto details=m_data.value("featureDetails").toObject();
    for(auto value:m_data.value("features").toArray()){
        const QString name=value.toString();auto entry=m_featureCatalog.value(name.toCaseFolded()).toObject();
        const auto custom=details.value(name).toObject();for(auto i=custom.begin();i!=custom.end();++i)entry[i.key()]=i.value();
        entry["name"]=name;entry["index"]=index++;if(entry["category"].toString().isEmpty())entry["category"]="Other";
        int resourceIndex=0;for(auto resource:m_data.value("resources").toArray()){auto r=resource.toObject();if(r["name"].toString()==name){entry["resourceIndex"]=resourceIndex;entry["remaining"]=qMax(0,r["max"].toInt()-r["used"].toInt());entry["maximum"]=r["max"];break;}++resourceIndex;}
        result.append(entry.toVariantMap());
    }
    return result;
}
bool CharacterState::saveFeatureRecord(int index,const QString &json)
{
    auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject()||json.size()>30000)return false;
    auto incoming=doc.object();QString name=incoming["name"].toString().simplified();if(name.isEmpty()){finish("Enter a feature name");return false;}
    auto features=m_data.value("features").toArray();auto details=m_data.value("featureDetails").toObject();
    for(int i=0;i<features.size();++i)if(i!=index&&features[i].toString().compare(name,Qt::CaseInsensitive)==0){finish("That feature already exists");return false;}
    if(index>=0&&index<features.size()){details.remove(features[index].toString());features[index]=name.left(160);}else features.append(name.left(160));
    QString category=incoming["category"].toString();if(!QStringList{"Class features","Species traits","Feats","Other"}.contains(category))category="Other";
    details[name.left(160)]=QJsonObject{{"category",category},{"description",incoming["description"].toString().left(16000)},{"source",incoming["source"].toString().left(400)}};
    m_data["features"]=features;m_data["featureDetails"]=details;finish("Saved feature: "+name);return true;
}
bool CharacterState::saveProfileSection(const QString &section,const QString &json)
{
    const auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject()||json.size()>100000)return false;const auto incoming=doc.object();
    if(section=="identity"){
        const QString name=incoming.value("name").toString().trimmed(),identity=incoming.value("classLevel").toString().trimmed();
        if(name.isEmpty()||identity.isEmpty()||name.size()>100||identity.size()>100){finish("Enter a character name and class/level (up to 100 characters each)");return false;}
        auto match=QRegularExpression("(\\d+)$").match(identity);int level=match.hasMatch()?match.captured(1).toInt():m_data.value("level").toInt(1);if(multiclassLevel(identity)>0)level=multiclassLevel(identity);
        if(level<1||level>20){finish("Level must be from 1 to 20");return false;}
        QString label=identity;if(!match.hasMatch())label+=" "+QString::number(level);
        if(label!=m_data.value("classLevel").toString()){
            m_data["level"]=level;QString className=label;className.remove(QRegularExpression("\\s*\\d+$"));m_data["className"]=className;
            auto guide=m_data.value("levelGuide").toObject();guide.remove("selectedClass");guide["selectedLevel"]=qMin(20,level+1);m_data["levelGuide"]=guide;
        }
        m_data["name"]=name;m_data["classLevel"]=label;
        if(incoming.contains("species"))m_data["species"]=incoming.value("species").toString().trimmed().left(160);
    }else if(section=="background"){
        auto details=m_data.value("backgroundDetails").toObject();
        const QStringList keys={"background","abilityScoreNotes","alignment","gender","eyes","size","height","faith","hair","skin","age","weight","personalityTraits","ideals","bonds","flaws","appearance"};
        for(const auto &key:keys)if(incoming.contains(key))details[key]=incoming[key].toString().trimmed().left(16000);
        if(details["background"].toString().isEmpty()){finish("Enter a background name");return false;}
        m_data["backgroundDetails"]=details;m_data["background"]=details["background"];
    }else if(section=="proficiencies"){
        auto details=m_data.value("proficiencies").toObject();for(const auto &key:{QString("weapons"),QString("tools"),QString("languages")})if(incoming.contains(key))details[key]=incoming[key].toString().trimmed().left(10000);
        // The text editor edits training lists only; proficiency mode has its own explicit controls.
        m_data["proficiencies"]=details;
        if(incoming.contains("bonus")){
            bool valid=false;int bonus=incoming["bonus"].toVariant().toString().toInt(&valid);
            if(!valid||bonus<0||bonus>20){finish("Enter a proficiency bonus from 0 to 20");return false;}
            m_data["proficiencyOverride"]=true;m_data["proficiencyOverrideValue"]=bonus;
        }
    }else return false;
    finish("Saved "+section);return true;
}

CharacterState::ChangeScope CharacterState::recordAction(bool force)
{
    auto current=m_data,previous=m_actionState;
    for(const QString &key:{QString("log"),QString("lastRoll")}){current.remove(key);previous.remove(key);}
    ChangeScope scope=ChangeScope::ActionOnly;
    if(current!=previous){
        current.remove("turn");previous.remove("turn");
        scope=current==previous?ChangeScope::TurnOnly:ChangeScope::Character;
    }
    if(force || scope!=ChangeScope::ActionOnly){m_undoStates.append(m_actionState);while(m_undoStates.size()>3)m_undoStates.removeFirst();emit undoChanged();}
    m_actionState=m_data;
    return scope;
}
void CharacterState::undoLastAction()
{
    if(m_undoStates.isEmpty())return;
    m_currencySaveTimer.stop();m_rollSaveTimer.stop();m_inkSaveTimer.stop();m_inkPending=false;m_rollDice=QJsonArray();
    m_data=m_undoStates.takeLast();refreshArmorClass();m_actionState=m_data;save();
    emit changed();emit undoChanged();
}
int CharacterState::referencePage(const QString &name,const QString &kind) const
{
    const QString key=name.simplified().toCaseFolded(),cacheKey=kind+":"+key;
    if(m_referencePages.contains(cacheKey))return m_referencePages.value(cacheKey);
    int page=0;
    if(kind=="item")page=m_itemCosts.value(key).toObject().value("page").toInt();
    if(kind=="skill"){
        static const QStringList skills={"acrobatics","animal handling","arcana","athletics","deception","history","insight","intimidation","investigation","medicine","nature","perception","performance","persuasion","religion","sleight of hand","stealth","survival"};
        if(skills.contains(key))page=9;
    }
    if(!page)for(const auto &value:m_library){auto entry=value.toObject();if(entry["name"].toString().simplified().toCaseFolded()!=key)continue;
        const QString category=entry["category"].toString().toCaseFolded();
        if(kind=="spell"&&category!="spells")continue;
        if(kind=="item"&&category!="equipment"&&category!="magic items")continue;
        const int found=entry["page"].toInt();if(found>=1&&found<=364){page=found;break;}
    }
    m_referencePages.insert(cacheKey,page);return page;
}

bool CharacterState::save(bool notifyCharacters)
{
    if(!hasCharacter())return true;
    m_rollSaveTimer.stop();m_rollChangedCharacter=false;
    const QString id=activeCharacterId();
    if(QUuid(id).isNull())return characterFailure("Character has no valid identifier.");
    const QString folder=QFileInfo(m_path).absolutePath()+"/characters";
    if(!QDir().mkpath(folder))return characterFailure("Cannot create the character storage folder.");
    const QByteArray bytes=QJsonDocument(m_data).toJson(QJsonDocument::Indented);
    QSaveFile archive(folder+"/"+id+".json");
    if(!archive.open(QIODevice::WriteOnly)||archive.write(bytes)!=bytes.size()||!archive.commit())return characterFailure("Could not save this character. Please check available storage.");
    QSaveFile file(m_path);
    if(!file.open(QIODevice::WriteOnly)||file.write(bytes)!=bytes.size()||!file.commit())return characterFailure("Could not save the active character.");
    const bool hadError=!m_characterError.isEmpty();
    m_characterError.clear();if(notifyCharacters||hadError)emit charactersChanged();return true;
}

void CharacterState::finish(const QString &message, const QJsonObject &roll)
{
    if (roll.isEmpty()) refreshArmorClass();
    if (!message.isEmpty()) m_data["log"] = message;
    if (roll.isEmpty()) m_data.remove("lastRoll"); else m_data["lastRoll"] = roll;
    m_rollDice = QJsonArray();
    const auto scope=recordAction(!roll.isEmpty());
    // A dice result does not invalidate every retained character screen. Actions
    // that spend resources publish character data; turn-only rolls update turn consumers.
    if (roll.isEmpty()) save();
    else {m_rollChangedCharacter=m_rollChangedCharacter||scope==ChangeScope::Character;m_rollSaveTimer.start();}
    if(roll.isEmpty()||scope==ChangeScope::Character)emit changed();
    else {if(scope==ChangeScope::TurnOnly)emit turnChanged();emit actionChanged();}
}

void CharacterState::finishRoll(const QString &message, int total, int kept, const QString &label, int secondary)
{
    QString shownMessage=message;
    bool d20Test=false;for(auto die:m_rollDice)if(die.toObject()["sides"].toInt()==20&&kept>=0)d20Test=true;
    const int exhaustion=qBound(0,m_data["exhaustion"].toInt(),6);
    if(d20Test&&exhaustion>=6){m_rollDice={};finish("Exhaustion 6: character is dead; resolve revival with the GM before D20 tests.");return;}
    if(d20Test&&exhaustion){total-=2*exhaustion;shownMessage+=QString(" · Exhaustion -%1 → %2").arg(2*exhaustion).arg(total);}
    if(m_rollDice.isEmpty()){finish(message);return;}
    if(manualDice()){
        auto formula=[&](int start,int end){
            QStringList terms;QList<int> order;QMap<int,int> counts;
            for(int i=start;i<end;++i){int sides=m_rollDice[i].toObject()["sides"].toInt();if(!counts.contains(sides))order.append(sides);++counts[sides];}
            for(int sides:order)terms.append(QString::number(counts[sides])+"d"+QString::number(sides));
            return terms.join(" + ");
        };
        auto withBonus=[](QString dice,int bonus){return dice+(bonus>0?" + "+QString::number(bonus):bonus<0?" − "+QString::number(-bonus):QString());};
        QString instruction;
        if(secondary>=0)instruction="Attack: "+withBonus(formula(0,1),total)+"; damage: "+withBonus(formula(1,m_rollDice.size()),secondary);
        else {
            instruction=formula(0,m_rollDice.size());
            if(kept>=0 && m_rollDice.size()==2)instruction+=message.contains("disadv",Qt::CaseInsensitive)?" (keep lowest)":" (keep highest)";
            instruction=withBonus(instruction,total);
        }
        QJsonArray dice;for(auto value:m_rollDice){auto die=value.toObject();die.remove("value");die["kept"]=true;dice.append(die);}
        finish("ROLL YOUR OWN · "+instruction,QJsonObject{{"manual",true},{"dice",dice},{"instruction",instruction},{"label",label},{"modifier",total},{"secondaryModifier",secondary},{"choice",secondary<0&&kept>=0&&m_rollDice.size()==2?(message.contains("disadv",Qt::CaseInsensitive)?"KEEP LOWEST":"KEEP HIGHEST"):""}});
        return;
    }
    int sum=0, natural=0;
    for(int i=0;i<m_rollDice.size();++i){
        auto die=m_rollDice[i].toObject();
        const bool used=kept<0 || i==kept;
        die["kept"]=used;m_rollDice[i]=die;
        if(used){sum+=die["value"].toInt();if(die["sides"].toInt()==20)natural=die["value"].toInt();}
    }
    // A combined spell attack has a separate damage total; its damage dice are not discarded.
    if(secondary>=0){for(int i=0;i<m_rollDice.size();++i){auto die=m_rollDice[i].toObject();die["kept"]=true;m_rollDice[i]=die;}}
    QJsonObject roll{{"dice",m_rollDice},{"total",total},{"modifier",total-sum},{"label",label},
        {"natural",natural},{"selection",kept>=0 && secondary<0 && m_rollDice.size()==2}, {"secondary",secondary}};
    finish(shownMessage,roll);
}

void CharacterState::damage(int amount)
{
    amount = qBound(0, amount, 100000);
    const int absorbed = qMin(val(m_data, "tempHP"), amount);
    m_data["tempHP"] = val(m_data, "tempHP") - absorbed;
    m_data["hp"] = qMax(0, val(m_data, "hp") - (amount - absorbed));
    finish(QString("Took %1 damage (%2 absorbed by temp HP)").arg(amount).arg(absorbed));
}

void CharacterState::heal(int amount)
{
    m_data["hp"] = qMin(qMax(1, val(m_data, "maxHP")), val(m_data, "hp") + qBound(0, amount, 100000));
    finish(QString("Healed %1 HP").arg(amount));
}

void CharacterState::changeTempHp(int amount)
{
    m_data["tempHP"] = qBound(0, val(m_data,"tempHP") + amount, 9999);
    finish("Updated temporary HP");
}

void CharacterState::applyBlessing()
{
    m_data["tempHP"] = qMax(val(m_data, "tempHP"), 5);
    finish("Dark One's Blessing: at least 5 temporary HP (does not stack)");
}

void CharacterState::spendPact()
{
    if (val(m_data, "pactUsed") >= val(m_data, "pactMax")) {
        finish("No Pact Magic slots remaining"); return;
    }
    m_data["pactUsed"] = val(m_data, "pactUsed") + 1;
    finish("Used one Pact Magic slot");
}
void CharacterState::restorePact()
{
    m_data["pactUsed"] = qMax(0, val(m_data, "pactUsed") - 1);
    finish("Restored one Pact Magic slot");
}

void CharacterState::useResource(int index)
{
    QJsonArray resources = m_data.value("resources").toArray();
    if (index < 0 || index >= resources.size()) return;
    QJsonObject r = resources.at(index).toObject();
    if (val(r, "used") >= val(r, "max")) {
        finish(textVal(r, "name") + " has no uses remaining"); return;
    }
    if (!m_data["genericCharacter"].toBool() && textVal(r, "name") == "Magical Cunning") {
        if (val(m_data, "pactUsed") == 0) { finish("No expended Pact slot to restore with Magical Cunning"); return; }
        m_data["pactUsed"] = val(m_data, "pactUsed") - 1;
    }
    r["used"] = val(r, "used") + 1;
    resources.replace(index, r);
    m_data["resources"] = resources;
    finish("Used " + textVal(r, "name"));
}

void CharacterState::toggleCondition(const QString &name)
{
    if(name=="Exhaustion"){setExhaustion(m_data["exhaustion"].toInt()?0:1,m_data["exhaustionRecoveryBlocked"].toBool());return;}
    const QJsonArray existing = m_data.value("activeConditions").toArray();
    QJsonArray updated;
    bool found = false;
    for (const auto &v : existing) {
        if (v.toString() == name) found = true;
        else updated.append(v);
    }
    if (!found) updated.append(name);
    m_data["activeConditions"] = updated;
    finish(name + (found ? " cleared" : " applied"));
}

void CharacterState::changeDeathSave(bool success, int delta)
{
    const char *key = success ? "deathSuccesses" : "deathFailures";
    m_data[QLatin1String(key)] = qBound(0, val(m_data, key) + delta, 3);
    finish("Updated death saves");
}

void CharacterState::clearConcentration()
{
    m_data["concentration"] = "";
    finish("Concentration ended");
}

void CharacterState::shortRest() { beginRest(false); }
void CharacterState::longRest() { beginRest(true); }

int CharacterState::rollOne(int faces) const
{
    const int value=manualDice()?0:QRandomGenerator::global()->bounded(faces)+1;
    m_rollDice.append(QJsonObject{{"sides",faces},{"value",value},{"kept",true}});
    return value;
}

QString CharacterState::itemCost(const QString &name) const
{
    return m_itemCosts.value(name.trimmed().toLower()).toObject().value("cost").toString();
}
void CharacterState::setManualDice(bool enabled)
{
    m_data["manualDice"]=enabled;
    finish(enabled?"Roll Your Own ON · tap roll controls for dice and modifiers":"Roll Your Own OFF · app rolls enabled");
}

void CharacterState::rollD20(int bonus, int mode)
{
    const int first = rollOne(20);
    const int second = (mode == 0 ? 0 : rollOne(20));
    const int chosen = mode == 1 ? qMax(first, second) : (mode == -1 ? qMin(first, second) : first);
    const QString explanation = mode == 0 ? QString("d20=%1").arg(first)
        : QString("d20=%1,%2 %3").arg(first).arg(second).arg(mode == 1 ? "advantage" : "disadvantage");
    finishRoll(QString("%1 | modifier %2 | TOTAL %3").arg(explanation).arg(bonus).arg(chosen+bonus), chosen+bonus, mode==0?0:(chosen==first?0:1));
}

void CharacterState::rollInitiative()
{
    const int bonus=val(m_data,"initiative");
    const bool disadvantage=m_data.value("armorCheckDisadvantage").toBool();
    const int first=rollOne(20),second=disadvantage?rollOne(20):first;
    const int chosen=qMin(first,second);
    const QString dice=disadvantage?QString("%1 / %2 disadvantage → %3").arg(first).arg(second).arg(chosen):QString::number(first);
    finishRoll(QString("Initiative: d20 %1 + (%2) = %3").arg(dice).arg(bonus).arg(chosen+bonus),chosen+bonus,first<=second?0:1,"INIT");
}

void CharacterState::rollDie(int sides)
{
    if (sides < 2 || sides > 1000) return;
    const int die=rollOne(sides);
    finishRoll(QString("d%1 = %2").arg(sides).arg(die),die);
}

int CharacterState::rollExpression(const QString &expression, QString &breakdown, const QString &damageType)
{
    const int group=m_rollDice.size();
    const QString expr = expression.simplified().remove(' ');
    if (expr == "0") { breakdown = "0"; return 0; }
    static const QRegularExpression pattern("^(\\d{1,3})d(\\d{1,4})([+-]\\d{1,4})?$", QRegularExpression::CaseInsensitiveOption);
    const auto match = pattern.match(expr);
    if (!match.hasMatch()) { breakdown = "Unsupported dice expression: " + expression; return 0; }
    const int count = match.captured(1).toInt(), faces = match.captured(2).toInt();
    if (count < 1 || count > 100 || faces < 2 || faces > 1000) { breakdown = "Dice out of bounds"; return 0; }
    const int flatBonus = match.captured(3).toInt();
    int total = flatBonus;
    QStringList parts;
    for (int i=0; i<count; ++i) { int r=rollOne(faces); if(!damageType.trimmed().isEmpty()){auto die=m_rollDice.last().toObject();die["damageType"]=damageType.trimmed();die["damageGroup"]=group;m_rollDice[m_rollDice.size()-1]=die;} total+=r; parts.append(QString::number(r)); }
    breakdown = QString("%1: [%2] %3%4").arg(expr, parts.join(','), flatBonus>=0?"+":"", QString::number(flatBonus));
    return total;
}

void CharacterState::rollAttack(int index)
{
    const QJsonArray attacks = m_data.value("attacks").toArray();
    if (index < 0 || index >= attacks.size()) return;
    const QJsonObject a = attacks.at(index).toObject();
    if(textVal(a,"name")=="Produce Flame"){hurlProduceFlame();return;}
    auto turn=turnState(m_data);turn["actionUsed"]=true;m_data["turn"]=turn;
    const int die = rollOne(20);
    finishRoll(QString("%1 attack: d20 %2 %3 = %4%5")
               .arg(textVal(a,"name")).arg(die).arg(val(a,"hit") >= 0 ? "+" + QString::number(val(a,"hit")) : QString::number(val(a,"hit")))
               .arg(die+val(a,"hit"))
               .arg(die == 20 ? " (natural 20!)" : die == 1 ? " (natural 1)" : ""), die+val(a,"hit"), 0, "ATTACK");
}

void CharacterState::rollDamage(int index)
{
    const QJsonArray attacks = m_data.value("attacks").toArray();
    if (index < 0 || index >= attacks.size()) return;
    const QJsonObject a = attacks.at(index).toObject();
    QString breakdown;
    const int amount = rollExpression(textVal(a,"damage"), breakdown,textVal(a,"type"));
    // Extra damage is shown as a separate roll so the player can apply it when appropriate.
    finishRoll(QString("%1: %2 damage (%3). Extra damage, if applicable: %4")
           .arg(textVal(a,"name")).arg(amount).arg(breakdown)
           .arg(textVal(a,"extraDamage").isEmpty() ? "none" : textVal(a,"extraDamage")), amount, -1, "DAMAGE");
}

void CharacterState::rollExtraDamage(int index)
{
    const QJsonArray attacks = m_data.value("attacks").toArray();
    if (index < 0 || index >= attacks.size()) return;
    const QJsonObject a = attacks.at(index).toObject();
    const QString expr = textVal(a, "extraDamage");
    if (expr.isEmpty()) { finish("No extra damage defined"); return; }
    QString breakdown;
    int amount = rollExpression(expr, breakdown,textVal(a,"extraType"));
    finishRoll(QString("%1 extra damage: %2 (%3)")
           .arg(textVal(a,"name")).arg(amount).arg(breakdown), amount, -1, "DAMAGE");
}

void CharacterState::castSpell(int index, bool freeCast)
{
    if(m_data.value("spellcastingBlocked").toBool()){
        finish("Cannot cast while wearing untrained armor (SRD p. 92)");return;
    }
    const auto spells=m_data.value("spells").toArray();
    if(index<0||index>=spells.size())return;
    const auto spell=spells.at(index).toObject();
    if(spell.contains("prepared")&&!spell["prepared"].toBool()){finish("This spell is not prepared. Use the rest preparation choices or cast it as a ritual when allowed.");return;}
    if(m_data["exhaustion"].toInt()>=6){finish("Exhaustion 6: character is dead.");return;}
    const QString casting=textVal(spell,"casting"),name=textVal(spell,"name");
    const auto timing=spellTiming(spell);auto turn=turnState(m_data);
    if(timing=="bonus" && turn.value("bonusUsed").toBool()){
        finish(name+": Bonus Action already used this turn");return;
    }
    if(timing=="action" && turn.value("actionUsed").toBool()){
        finish(name+": Action already used this turn");return;
    }
    QString method="Pact slot";
    if(casting=="resource" || (casting=="free-or-pact"&&freeCast)){
        const QString resourceName=!textVal(spell,"resourceName").isEmpty()
            ? textVal(spell,"resourceName")
            : (casting=="resource"&&name=="Misty Step"?"Fey Step (Misty Step)":name+" (free cast)");
        auto resources=m_data.value("resources").toArray();bool found=false;
        for(int i=0;i<resources.size();++i){
            auto res=resources.at(i).toObject();
            if(textVal(res,"name")!=resourceName)continue;
            if(val(res,"used")>=val(res,"max")){finish(resourceName+" unavailable");return;}
            res["used"]=val(res,"used")+1;resources.replace(i,res);found=true;break;
        }
        if(!found){finish("No matching free resource for "+name);return;}
        m_data["resources"]=resources;method="Free use";
    }else if(casting=="manual"){
        method="Manual slot tracking";
    }else if(casting!="atwill"){
        if(val(m_data,"pactUsed")>=val(m_data,"pactMax")||val(spell,"level")>val(m_data,"pactLevel")){
            finish("No usable Pact Magic slot for "+name);return;
        }
        m_data["pactUsed"]=val(m_data,"pactUsed")+1;
    }else method="At will";
    if(timing=="bonus")turn["bonusUsed"]=true;
    if(timing=="action")turn["actionUsed"]=true;
    if(name=="Produce Flame")turn["flameActive"]=true;
    m_data["turn"]=turn;
    if(spell.value("concentration").toBool())m_data["concentration"]=name;
    finish("Cast "+name+" · "+(timing=="bonus"?"Bonus Action":timing=="action"?"Magic Action":timing=="reaction"?"Reaction":"Special")+" · "+method+
        (name=="Produce Flame"?" · flame active; hurl with Magic Action":name=="Expeditious Retreat"?" · Dash immediately; later Dash as a Bonus Action":""));
}

void CharacterState::nextTurn()
{
    const auto old=turnState(m_data);auto next=defaultTurn();
    next["number"]=old.value("number").toInt(1)+1;
    next["flameActive"]=old.value("flameActive").toBool();
    m_data["turn"]=next;
    finish(QString("Turn %1: Action and Bonus Action refreshed").arg(next.value("number").toInt()));
}

void CharacterState::endBattle()
{
    auto reset=defaultTurn();
    reset["flameActive"]=turnState(m_data).value("flameActive").toBool();
    m_data["turn"]=reset;
    finish("Battle ended · Turn 1 · Action and Bonus Action ready");
}

void CharacterState::useBonusAction(const QString &label)
{
    auto turn=turnState(m_data);
    if(turn.value("bonusUsed").toBool()){finish("Bonus Action already used this turn");return;}
    if(label=="EXPEDITIOUS DASH"&&m_data.value("concentration").toString()!="Expeditious Retreat"){
        finish("Expeditious Retreat isn't active");return;
    }
    turn["bonusUsed"]=true;m_data["turn"]=turn;
    finish(label.left(100)+" · Bonus Action used");
}

void CharacterState::hurlProduceFlame()
{
    auto turn=turnState(m_data);
    if(!turn.value("flameActive").toBool()){finish("Create Produce Flame with a Bonus Action first");return;}
    if(turn.value("actionUsed").toBool()){finish("Action already used this turn");return;}
    if(m_data.value("spellcastingBlocked").toBool()){finish("Spellcasting blocked by armor");return;}
    turn["actionUsed"]=true;m_data["turn"]=turn;
    int spellIndex=-1;auto spells=m_data.value("spells").toArray();for(int i=0;i<spells.size();++i)if(spells[i].toObject().value("name")=="Produce Flame")spellIndex=i;const int spellBonus=spellcastingForSpell(spellIndex).value("attack").toInt();
    const int first=rollOne(20),level=val(m_data,"level");
    QString breakdown;const int amount=rollExpression(QString::number(level>=17?4:level>=11?3:level>=5?2:1)+"d8",breakdown,"Fire");
    finishRoll(QString("HURL PRODUCE FLAME · Magic Action · spell attack %1 + %2 = %3 · %4 Fire damage (%5); flame remains active")
        .arg(first).arg(spellBonus).arg(first+spellBonus).arg(amount).arg(breakdown), first+spellBonus, 0, "ATTACK", amount);
}

void CharacterState::endProduceFlame()
{
    auto turn=turnState(m_data);turn["flameActive"]=false;m_data["turn"]=turn;
    finish("Produce Flame ended");
}

void CharacterState::setInfo(const QString &name, const QString &classLevel)
{
    m_data["name"] = name.left(100);
    m_data["classLevel"] = classLevel.left(100);
    finish("Character details updated");
}

bool CharacterState::importFromFile()
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::HomeLocation) + "/diceleaf-import.json";
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) { finish("Import failed: copy diceleaf-import.json to home directory"); return false; }
    QJsonParseError error;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &error);
    if (!doc.isObject() || !doc.object().contains("name") || !doc.object().value("abilities").isArray()) {
        finish("Import failed: expected complete Diceleaf character JSON"); return false;
    }
    if(!hasCharacter()){
        auto imported=doc.object();imported["characterId"]=QUuid::createUuid().toString(QUuid::WithoutBraces);imported["log"]="Character imported successfully";
        return activateCharacter(imported);
    }
    const QString activeId=activeCharacterId();
    m_data = doc.object();m_data["characterId"]=activeId;
    const bool old=!m_data.contains("equipmentVersion");
    normalizeEquipment(old);normalizeTypedNotes();
    m_data["turn"] = turnState(m_data);
    finish("Character imported successfully");
    return true;
}

bool CharacterState::exportToFile()
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::HomeLocation) + "/diceleaf-export.json";
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) { finish("Export failed"); return false; }
    file.write(QJsonDocument(m_data).toJson(QJsonDocument::Indented));
    if (!file.commit()) { finish("Export failed"); return false; }
    finish("Exported to " + path);
    return true;
}


QVariantList CharacterState::searchLibrary(const QString &query, const QString &category) const
{
    QVariantList results;
    const QString q = query.simplified().toCaseFolded();
    // Do not show thousands of headings before the user searches.
    if (q.isEmpty()) return results;
    struct Match { int score; int nameLength; QJsonObject entry; };
    QList<Match> matches;
    const QStringList tokens = q.split(' ', Qt::SkipEmptyParts);
    for (const auto &entry : m_library) {
        const QJsonObject obj = entry.toObject();
        if (category != "All" && !category.isEmpty() && obj.value("category").toString() != category) continue;
        const QString name = obj.value("name").toString().simplified().toCaseFolded();
        int score = 99;
        if (name == q) score = 0;
        else if (name.startsWith(q + ' ') || name.startsWith(q + ':') || name.startsWith(q + '(')) score = 1;
        else if (name.startsWith(q)) score = 2;
        else {
            const QStringList titleWords = name.split(QRegularExpression("[^\\p{L}\\p{N}]+"), Qt::SkipEmptyParts);
            bool allWords = true;
            for (const auto &word : tokens) if (!titleWords.contains(word)) {allWords = false; break;}
            if (allWords) score = 3;
            else if (name.contains(q)) score = 4;
            else if (tokens.size() > 1) {
                bool containsAll = true;
                for (const auto &word : tokens) if (!name.contains(word)) {containsAll = false; break;}
                if (containsAll) score = 5;
            }
        }
        if (score != 99) matches.append({score, name.size(), obj});
    }
    std::stable_sort(matches.begin(), matches.end(), [](const Match &a, const Match &b) {
        if (a.score != b.score) return a.score < b.score;
        if (a.nameLength != b.nameLength) return a.nameLength < b.nameLength;
        return a.entry.value("name").toString() < b.entry.value("name").toString();
    });
    for (const Match &m : matches) {
        results.append(m.entry.toVariantMap());
        if (results.size() == 35) break;
    }
    return results;
}

bool CharacterState::importLibrary()
{
    const QString source = QStandardPaths::writableLocation(QStandardPaths::HomeLocation) + "/diceleaf-library-import.json";
    QFile file(source);
    if (!file.open(QIODevice::ReadOnly)) { finish("Library import not found: ~/diceleaf-library-import.json"); return false; }
    if (file.size() > 32*1024*1024) { finish("Library file too large (32 MB limit)"); return false; }
    const QJsonDocument document=QJsonDocument::fromJson(file.readAll());
    if (!document.isObject() || !document.object().value("entries").isArray()) {finish("Invalid library JSON: expected entries array");return false;}
    if (document.object().value("source").toString() == "System Reference Document 5.2.1"
        && document.object().value("indexType").toString() != "headings") {
        finish("Old page-text index rejected. Use the included v0.6 heading index or regenerate with tools/import_srd.py");
        return false;
    }
    const QJsonArray entries = document.object().value("entries").toArray();
    if (entries.isEmpty() || entries.size() > 20000) { finish("Invalid library size"); return false; }
    for (const auto &v: entries) if (!v.isObject() || !v.toObject().value("name").isString() || !v.toObject().value("text").isString()) {finish("Library has invalid entry");return false;}
    const QString target=QStringLiteral("/home/root/.local/share/Diceleaf/Diceleaf") + "/library.json";
    QSaveFile output(target);
    if (!output.open(QIODevice::WriteOnly)) {finish("Could not save library");return false;}
    output.write(document.toJson(QJsonDocument::Compact));
    if (!output.commit()) {finish("Could not save library");return false;}
    m_library=entries;m_referencePages.clear();
    emit libraryChanged();
    finish(QString("Imported %1 library entries").arg(m_library.size()));return true;
}

void CharacterState::upsertInventory(int index, const QString &name, int qty, double weight, const QString &category, const QString &description)
{
    if (name.trimmed().isEmpty()) return;
    QJsonArray a=m_data.value("inventory").toArray();
    QJsonObject e = (index>=0 && index<a.size()) ? a.at(index).toObject() : QJsonObject{};
    e["name"]=name.left(160);e["qty"]=qBound(0,qty,999999);e["weight"]=qBound(0.0,weight,100000.0);
    e["category"]=category.left(100);e["description"]=description.left(10000);
    if(!e.contains("equipSlot"))e["equipSlot"]="gear";
    if(qty<=0)e["equipped"]=false;
    if (index>=0 && index<a.size()) a.replace(index,e); else a.append(e);
    m_data["inventory"]=a;finish("Inventory updated: "+name);
}
bool CharacterState::deleteInventory(int index){QJsonArray a=m_data.value("inventory").toArray();if(index<0||index>=a.size())return false;a.removeAt(index);m_data["inventory"]=a;finish("Item removed");return true;}
void CharacterState::changeInventoryQty(int index,int delta){QJsonArray a=m_data.value("inventory").toArray();if(index<0||index>=a.size())return;QJsonObject e=a[index].toObject();e["qty"]=qBound(0,e.value("qty").toInt()+delta,999999);if(slotOf(e)=="weapon"){
    QJsonArray h=e.value("equippedHands").toArray();while(h.size()>e.value("qty").toInt())h.removeLast();
    e["equippedHands"]=h;e["equipped"]=!h.isEmpty();
}else if(e.value("qty").toInt()<=0)e["equipped"]=false;
    a.replace(index,e);m_data["inventory"]=a;finish("Updated item quantity");}
void CharacterState::setCurrency(const QString &coin,int qty){if(!QStringList{"CP","SP","EP","GP","PP"}.contains(coin))return;QJsonObject c=m_data.value("currency").toObject();c[coin]=qBound(0,qty,100000000);m_data["currency"]=c;finish("Updated "+coin);}
void CharacterState::adjustCurrency(const QString &coin,int delta){
    if(!QStringList{"CP","SP","EP","GP","PP"}.contains(coin))return;
    auto coins=m_data.value("currency").toObject();
    const int previous=coins.value(coin).toInt(),next=int(qBound(qint64(0),qint64(previous)+delta,qint64(100000000)));
    if(previous==next)return;
    coins[coin]=next;m_data["currency"]=coins;
    m_data["log"]=QString("%1 %2%3 · balance %4").arg(coin).arg(delta>0?"+":"").arg(next-previous).arg(next);
    m_data.remove("lastRoll");recordAction();
    emit currencyChanged();emit actionChanged();m_currencySaveTimer.start();
}
void CharacterState::upsertSpell(int index,const QString &name,int level,const QString &time,const QString &range,const QString &duration,const QString &source,const QString &casting,bool concentration)
{
    if(name.trimmed().isEmpty())return;
    QJsonArray a=m_data.value("spells").toArray();
    const QString mode=QStringList{"atwill","pact","free-or-pact","resource","manual"}.contains(casting)?casting:"pact";
    QJsonObject e=(index>=0&&index<a.size()&&a[index].toObject()["name"].toString().compare(name,Qt::CaseInsensitive)==0)?a[index].toObject():QJsonObject{};
    const QJsonObject edited{{"name",name.left(120)},{"level",qBound(0,level,9)},{"time",time.left(120)},{"range",range.left(120)},{"duration",duration.left(160)},{"source",source.left(120)},{"casting",mode},{"concentration",concentration}};
    for(auto it=edited.begin();it!=edited.end();++it)e[it.key()]=it.value();
    if(index>=0&&index<a.size())a.replace(index,e);else a.append(e);
    m_data["spells"]=a;finish("Saved spell: "+name);
}
void CharacterState::deleteSpell(int index){QJsonArray a=m_data.value("spells").toArray();if(index<0||index>=a.size())return;a.removeAt(index);m_data["spells"]=a;finish("Spell removed");}
void CharacterState::setLevel(int level){level=qBound(1,level,20);m_data["level"]=level;QString s=m_data.value("classLevel").toString();if(multiclassLevel(s)==0)s.replace(QRegularExpression("\\d+$"),QString::number(level));m_data["classLevel"]=s;finish("Level changed to "+QString::number(level)+" — review class features manually");}
void CharacterState::setStat(const QString &key,int value){
    static const QStringList allowed={"maxHP","armorClass","initiative","speed","proficiencyBonus","spellAttackBonus","spellSaveDC","pactLevel","pactMax"};
    if(!allowed.contains(key))return;
    if(key=="proficiencyBonus"){setProficiencyOverride(true,value);return;}
    if(key=="spellAttackBonus"||key=="spellSaveDC"){auto settings=m_data.value("spellcastingSettings").toObject();QString prefix=key=="spellAttackBonus"?"attack":"dc";settings[prefix+"Override"]=true;settings[prefix+"Value"]=value;saveSpellcasting(QString::fromUtf8(QJsonDocument(settings).toJson()));return;}
    value=qBound(key=="maxHP"?1:(key=="initiative"||key=="spellAttackBonus"?-99:0),value,9999);
    if(key=="armorClass"){
        m_data["acAdjustment"]=0;refreshArmorClass();
        m_data["acAdjustment"]=value-m_data.value("armorClass").toInt();
    }else m_data[key]=value;
    if(key=="maxHP")m_data["hp"]=qMin(m_data.value("hp").toInt(),value);
    if(key=="pactMax")m_data["pactUsed"]=qMin(m_data.value("pactUsed").toInt(),value);
    finish("Updated "+key);
}
void CharacterState::setAbility(int index,int score){
    QJsonArray a=m_data.value("abilities").toArray();if(index<0||index>=a.size())return;
    score=qBound(1,score,30);QJsonObject e=a[index].toObject();int old=e.value("modifier").toInt();int newMod=(score-10)/2;if(score<10 && score%2)newMod--; // floor for negative half
    e["score"]=score;e["modifier"]=newMod;e["save"]=e.value("save").toInt()+newMod-old;
    a.replace(index,e);m_data["abilities"]=a;
    QJsonArray skills=m_data.value("skills").toArray();for(int i=0;i<skills.size();i++){QJsonObject sk=skills[i].toObject();if(sk.value("ability")==e.value("name")){sk["bonus"]=sk.value("bonus").toInt()+newMod-old;skills.replace(i,sk);}}m_data["skills"]=skills;
    finish("Updated "+e.value("name").toString()+" to "+QString::number(score));
}
void CharacterState::addFeature(const QString &feature){if(feature.trimmed().isEmpty())return;QJsonArray a=m_data.value("features").toArray();a.append(feature.left(300));m_data["features"]=a;finish("Feature added");}
void CharacterState::removeFeature(int index){QJsonArray a=m_data.value("features").toArray();if(index<0||index>=a.size())return;a.removeAt(index);m_data["features"]=a;finish("Feature removed");}
void CharacterState::upsertAttack(int index,const QString &name,int hit,const QString &damage,const QString &type,const QString &extra,const QString &extraType){if(name.trimmed().isEmpty())return;QJsonArray a=m_data.value("attacks").toArray();QJsonObject e{{"name",name.left(100)},{"hit",qBound(-99,hit,99)},{"damage",damage.left(50)},{"type",type.left(100)},{"extraDamage",extra.left(50)},{"extraType",extraType.left(100)},{"note",""}};if(index>=0&&index<a.size())a.replace(index,e);else a.append(e);m_data["attacks"]=a;finish("Attack saved");}
void CharacterState::deleteAttack(int index){QJsonArray a=m_data.value("attacks").toArray();if(index<0||index>=a.size())return;a.removeAt(index);m_data["attacks"]=a;finish("Attack removed");}
void CharacterState::addInkPage(){QJsonArray a=m_data.value("inkPages").toArray();a.append(QJsonObject{{"title",QString("Session %1").arg(a.size()+1)},{"strokes",QJsonArray()}});m_data["inkPages"]=a;finish("New handwriting page");}
void CharacterState::deleteInkPage(int index){QJsonArray a=m_data.value("inkPages").toArray();if(index<0||index>=a.size()||a.size()<=1)return;a.removeAt(index);m_data["inkPages"]=a;finish("Handwriting page deleted");}
void CharacterState::saveInkPage(int index,const QString &title,const QString &strokesJson){
    QJsonArray a=m_data.value("inkPages").toArray();if(index<0||index>=a.size()||strokesJson.size()>2000000)return;
    const QJsonDocument parsed=QJsonDocument::fromJson(strokesJson.toUtf8());if(!parsed.isArray())return;
    QJsonObject page=a[index].toObject();page["title"]=title.left(100);page["strokes"]=parsed.array();a.replace(index,page);m_data["inkPages"]=a;
    m_inkCacheKey=activeCharacterId()+":"+QString::number(index);m_inkCacheStrokes=parsed.array();m_inkCacheBytes=strokesJson.toUtf8().size();
    scheduleInkSave();
}

CharacterState::~CharacterState() {
    if(m_inkPending||m_currencySaveTimer.isActive()||m_rollSaveTimer.isActive())save();
    // Finish staging before the state/plugin or its storage directory is released.
    if(m_inkSaveWorker)m_inkSaveWorker->wait();
}

void CharacterState::flushInk() {
    m_inkWriting=false;
    if(m_currencySaveTimer.isActive() || m_rollSaveTimer.isActive()){m_currencySaveTimer.stop();save();}
    m_inkSaveTimer.stop();
    if (!m_inkPending) return;
    if(save())m_inkPending=false;
    emit changed();
}

QString CharacterState::libraryPageDirectory() const { return QStringLiteral("/home/root/apps/diceleaf/rules-pages"); }
