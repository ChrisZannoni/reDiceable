#include "CharacterState.h"
#include <QJsonDocument>
#include <QRegularExpression>
#include <QStringList>
#include <QSet>
#include <cmath>

QString CharacterState::characterClass() const {
    const QString identity=m_data.value("className").toString().trimmed();
    const QString description=m_data.value("classLevel").toString(),key=identity+"\n"+description;
    if(!m_resolvedClass.isEmpty()&&key==m_classIdentityKey)return m_resolvedClass;
    // Checklist generation asks for class identity repeatedly. Compile/match the
    // class names only when the saved identity changes, not for each checklist step.
    QString found;
    for(auto it=m_levelingCatalog.begin();it!=m_levelingCatalog.end();++it){
        if(!description.contains(QRegularExpression("\\b"+it.key()+"\\b",QRegularExpression::CaseInsensitiveOption)))continue;
        if(!found.isEmpty()){found="Custom";break;}found=it.key();
    }
    if(found.isEmpty())for(auto it=m_levelingCatalog.begin();it!=m_levelingCatalog.end();++it)
        if(identity.compare(it.key(),Qt::CaseInsensitive)==0){found=it.key();break;}
    if(found.isEmpty())found="Custom";
    if(!m_levelingCatalog.isEmpty()){m_classIdentityKey=key;m_resolvedClass=found;}
    return found;
}
QString CharacterState::guideClass() const {
    const QString choice=m_data.value("levelGuide").toObject().value("selectedClass").toString();
    return m_levelingCatalog.contains(choice)||choice=="Custom"?choice:characterClass();
}
QString CharacterState::guideSubclass() const {
    const auto choices=m_data.value("levelGuide").toObject().value("subclasses").toObject();
    if(choices.contains(guideClass()))return choices.value(guideClass()).toString();
    if(guideClass()=="Warlock" && m_data.value("features").toArray().contains("Dark One's Blessing"))return "Fiend Patron";
    return {};
}
QString CharacterState::guideKey() const { return guideClass()+"|"+guideSubclass(); }
QJsonObject CharacterState::levelRow(int level) const {
    for(auto entry:m_levelingCatalog.value(guideClass()).toObject().value("levels").toArray())if(entry.toObject().value("level").toInt()==level)return entry.toObject();
    return {};
}
bool CharacterState::guideStepDone(int level,const QString &id) const {
    return m_data.value("levelGuide").toObject().value("checklists").toObject().value(guideKey()).toObject().value(QString::number(level)).toObject().value(id).toBool();
}
static QString slotSummary(const QJsonObject &pools) {
    QStringList text;for(int n=1;n<=9;++n){int count=pools.value(QString::number(n)).toInt();if(count)text.append(QString("level %1: %2").arg(n).arg(count));}return text.join("; ");
}
QVariantList CharacterState::levelSteps(int level) const {
    QVariantList result;const auto cls=m_levelingCatalog.value(guideClass()).toObject(),row=levelRow(level),previous=levelRow(level-1);const QString name=guideClass(),features=row.value("features").toString();
    auto step=[&](QString id,QString title,QString body){result.append(QVariantMap{{"id",id},{"title",title},{"body",body},{"done",guideStepDone(level,id)}});};
    step("class","Confirm class and level",QString("Advance %1 to level %2. This checklist is for a single class; multiclass characters need their own class-level and spell-slot calculations. Changes to your sheet remain manual.").arg(name).arg(level));
    int con=0;for(auto v:m_data.value("abilities").toArray())if(v.toObject().value("name")=="CON")con=v.toObject().value("modifier").toInt();
    const int die=cls.value("hitDie").toInt();
    step("hp","Hit Points and Hit Dice",die?QString("%1 one d%2 Hit Die. %3 With your current CON modifier (%4), the fixed HP value is %5. Update maximum HP and your Hit Dice total. If CON changes, adjust HP from earlier character levels too.")
        .arg(level==1?"Start with":"Add").arg(die).arg(level==1?"At level 1, HP is the maximum hit-die value + CON (minimum 1).":QString("Gain 1d%1 + CON HP (minimum 1), or the fixed %2 + CON.").arg(die).arg(die/2+1)).arg(con).arg(qMax(1,(level==1?die:die/2+1)+con)):
        "Use your class's Hit Die and HP rules. Enter the HP increase manually, including any retroactive adjustment from a changed Constitution modifier.");
    int proficiency=2+(level-1)/4;
    step("prof","Proficiency and derived bonuses",QString("Proficiency bonus at this character level is +%1. It follows your saved total character level automatically unless an override is enabled. Trained skills, saves, equipment attacks and recorded spellcasting totals follow changes; custom attack totals remain manual.").arg(proficiency));
    step("features","Class features",features.isEmpty()?"Review the chosen class's rules for new or improved features at this level. Add the appropriate entries in Features & Traits.":features+". Add or update these in Features & Traits. For a Subclass feature entry, use the separate subclass step. Open CLASS RULES for the complete effects and choices.");
    QStringList totals;for(auto metric:row.value("metrics").toArray()){auto m=metric.toObject();totals.append(m.value("name").toString()+": "+m.value("value").toString());}
    if(!totals.isEmpty()){
        QString extra=" Update maxima, damage dice, movement bonuses and known-feature counts as appropriate. Edit counters for limited-use pools; do not treat a known-feature count or damage die as a use counter.";
        if(name=="Barbarian"||name=="Cleric"||name=="Druid"||name=="Fighter")extra+=" Some Short Rest recoveries restore only one use. Apply partial recovery manually instead of resetting the whole pool.";
        if(name=="Bard")extra+=" Bardic Inspiration uses equal CHA modifier (minimum 1); check Font of Inspiration recovery from level 5.";
        step("resources","Class totals and scaling",totals.join("; ")+"."+extra);
    }
    if(row.contains("preparedSpells")){
        QString spell=QString("Have %1 class-prepared spells, before any separately granted always-prepared spells. Use your class spell list and the spellcasting rules for this level.").arg(row.value("preparedSpells").toInt());
        if(!row.value("cantrips").isNull()&&row.contains("cantrips"))spell+=QString(" Class cantrips: %1 (previous level: %2). Origin/feat cantrips are separate.").arg(row.value("cantrips").toInt()).arg(previous.value("cantrips").toInt());
        if(name=="Wizard")spell+=" Add two eligible Wizard spells to your spellbook for each Wizard level after level 1, plus any other spells gained. Spellbook size is separate from prepared-spell count.";
        spell+=" Review any class-specific spell replacement option; edit your spells on the Spells page.";
        step("spells","Cantrips and prepared spells",spell);
        QString slotText=row.contains("pactSlots")?QString("Pact Magic: %1 slots, each level %2. These recover on a Short or Long Rest. Slot count and slot level are different.").arg(row.value("pactSlots").toInt()).arg(row.value("pactLevel").toInt()):"Spell slots: "+slotSummary(row.value("slots").toObject())+". These are the single-class spellcasting totals; keep each spell level in its own counter.";
        slotText+=" Update the slot fields/counters manually. Existing Pact-mode characters use the Pact fields below; manually created characters use Edit Counters and log spell casts separately.";
        step("slots","Spell slots",slotText);
    }
    QStringList choices;
    if(features.contains("Ability Score Improvement"))choices.append("Choose Ability Score Improvement or another eligible feat. Review score caps, all affected modifiers, and retroactive HP if CON increases.");
    if(features.contains("Epic Boon"))choices.append("Choose an eligible Epic Boon feat or another feat allowed by this feature. Apply its choices and limits manually.");
    if(features.contains("Fighting Style"))choices.append("Choose the granted Fighting Style feat and update relevant attacks/effects.");
    if(features.contains("Expertise"))choices.append("Choose the eligible skill proficiencies for Expertise, following this class feature's selection count and restrictions.");
    if(features.contains("Weapon Mastery"))choices.append("Choose the eligible mastery weapons, using this level's mastery total and your feature's replacement rules.");
    if(features.contains("Scholar")||features.contains("Deft Explorer")||features.contains("Primal Knowledge"))choices.append("Record the new skill, Expertise, language or other training choices specified by the named feature.");
    if(features.contains("Divine Order")||features.contains("Primal Order"))choices.append("Choose your order and apply its extra armor, weapon, cantrip or skill benefits where applicable.");
    if(features.contains("Blessed Strikes")||features.contains("Elemental Fury"))choices.append("Choose the feature option offered by your class; update the affected attack damage or spellcasting bonus.");
    if(features.contains("Magical Secrets")||features.contains("Spell Mastery")||features.contains("Signature Spells"))choices.append("Review the feature's permitted spell lists and spell choices, and record any special preparation or free-casting benefits separately.");
    if(features.contains("Metamagic"))choices.append("Choose or expand your Metamagic options as described in the class feature.");
    if(features.contains("Mystic Arcanum"))choices.append("Choose the indicated arcanum spell. Its once-per-Long-Rest use is separate from Pact Magic slots.");
    if(features.contains("Primal Champion")||features.contains("Body and Mind"))choices.append("Apply the capstone's ability-score increases and new maximums, then recalculate modifiers, HP and other affected values.");
    if(name=="Warlock")choices.append("Review your invocation total and prerequisites. Choose newly gained invocations and consider the class's replacement options.");
    if(!choices.isEmpty())step("choices","Selections at this level",choices.join(" "));
    const auto sub=cls.value("subclass").toObject();const bool supported=!guideSubclass().isEmpty()&&guideSubclass()==sub.value("name").toString();
    const auto names=sub.value("features").toObject().value(QString::number(level)).toArray(),grants=sub.value("spellGrants").toObject().value(QString::number(level)).toArray();
    if(level==3||features.contains("Subclass",Qt::CaseInsensitive)||(supported&&(!names.isEmpty()||!grants.isEmpty()))){
        QString body;
        if(supported){QStringList list,spells;for(auto v:names)list.append(v.toString());for(auto v:grants)spells.append(v.toString());body=guideSubclass()+": "+(list.isEmpty()?"review continuing subclass benefits":list.join(", "))+". Read SUBCLASS RULES and record any required choices.";if(!spells.isEmpty())body+=(name=="Druid"?" Land-table additions (only your chosen land): ":" Newly always-prepared spells: ")+spells.join(", ")+". These do not use your normal prepared-spell choices.";if(name=="Druid")body+=" Circle of the Land spells depend on the land selected after a Long Rest; use its four land tables.";}
        else body="Choose your subclass if this level grants it, or apply your chosen subclass's new benefits. The SRD subclass button offers a detailed reference option; leave My subclass / manual selected for other subclasses and follow their own rules.";
        step("subclass","Subclass features and spells",body);
    }
    step("review","Review changes before finishing","Verify HP, Hit Dice, proficiency, features, feats, attacks, resource maxima, spells and slots. Mark every checklist step only after making its changes. Finish updates level and automatic proficiency; it does not grant or apply the other benefits automatically.");
    return result;
}
bool CharacterState::canFinishGuidedLevel(int level) const {
    if(!hasCharacter()||level<2||level>20||level!=m_data.value("level").toInt()+1||guideClass()!=characterClass())return false;
    const auto steps=levelSteps(level);if(steps.isEmpty())return false;for(auto v:steps)if(!v.toMap().value("done").toBool())return false;return true;
}
QVariantMap CharacterState::classLevelingGuide() const {
    const auto cls=m_levelingCatalog.value(guideClass()).toObject(),saved=m_data.value("levelGuide").toObject(),sub=cls.value("subclass").toObject();
    const int target=qBound(1,saved.value("selectedLevel").toInt(qMin(20,m_data.value("level").toInt(1)+1)),20);auto row=levelRow(target);
    QStringList summary{guideClass()+" "+QString::number(target),"Proficiency +"+QString::number(2+(target-1)/4)};
    for(auto metric:row.value("metrics").toArray()){auto m=metric.toObject();summary.append(m.value("name").toString()+" "+m.value("value").toString());}
    if(row.contains("preparedSpells"))summary.append(QString::number(row.value("preparedSpells").toInt())+" prepared spells");
    if(row.contains("cantrips")&&!row.value("cantrips").isNull())summary.append(QString::number(row.value("cantrips").toInt())+" cantrips");
    if(row.contains("pactSlots"))summary.append(QString("%1 level-%2 Pact slots").arg(row.value("pactSlots").toInt()).arg(row.value("pactLevel").toInt()));
    else if(!row.value("slots").toObject().isEmpty())summary.append("Slots "+slotSummary(row.value("slots").toObject()));
    QStringList classes;for(auto c:m_creationClasses)classes.append(c.toObject().value("name").toString());
    return {{"className",guideClass()},{"actualClass",characterClass()},{"classes",classes},{"subclass",guideSubclass()},{"srdSubclass",sub.value("name").toString()},{"sourcePage",cls.value("sourcePage").toInt(23)},{"subclassPage",sub.value("sourcePage").toInt(23)},{"target",target},{"currentLevel",m_data.value("level").toInt(1)},{"steps",levelSteps(target)},{"canFinish",canFinishGuidedLevel(target)},{"summary",summary.join(" · ")},{"features",row.value("features").toString()}};
}
// Browsing a checklist does not change stats, equipment or spell calculations.
// Publish only its guide/action state and coalesce disk writes, as for dice rolls.
void CharacterState::finishGuide(const QString &message){
    m_data["log"]=message;m_data.remove("lastRoll");m_rollDice={};recordAction();
    m_rollSaveTimer.start();emit guideChanged();emit actionChanged();
}
void CharacterState::setGuideClass(const QString &name){
    if(!m_levelingCatalog.contains(name)&&name!="Custom")return;auto guide=m_data.value("levelGuide").toObject();guide["selectedClass"]=name;guide["selectedLevel"]=qMin(20,m_data.value("level").toInt(1)+1);m_data["levelGuide"]=guide;finishGuide("Viewing "+name+" level-up guide");
}
void CharacterState::setGuideSubclass(const QString &name){
    if(!name.isEmpty()&&name!=m_levelingCatalog.value(guideClass()).toObject().value("subclass").toObject().value("name").toString())return;
    auto guide=m_data.value("levelGuide").toObject(),choices=guide.value("subclasses").toObject();choices[guideClass()]=name;guide["subclasses"]=choices;m_data["levelGuide"]=guide;finishGuide(name.isEmpty()?"Using manual subclass guidance":"Using "+name+" guidance");
}
void CharacterState::setGuideTargetLevel(int level){level=qBound(1,level,20);if(m_data.value("levelGuide").toObject().value("selectedLevel").toInt(qMin(20,m_data.value("level").toInt(1)+1))==level)return;auto guide=m_data.value("levelGuide").toObject();guide["selectedLevel"]=qBound(1,level,20);m_data["levelGuide"]=guide;finishGuide("Viewing "+guideClass()+" level "+QString::number(level));}
void CharacterState::setGuideStepDone(int level,const QString &id,bool done){
    if(level<1||level>20)return;bool valid=false;for(auto step:levelSteps(level))if(step.toMap().value("id").toString()==id)valid=true;if(!valid)return;
    auto guide=m_data.value("levelGuide").toObject(),all=guide.value("checklists").toObject(),scope=all.value(guideKey()).toObject(),row=scope.value(QString::number(level)).toObject();row[id]=done;scope[QString::number(level)]=row;all[guideKey()]=scope;guide["checklists"]=all;m_data["levelGuide"]=guide;finishGuide("Updated level-up checklist");
}
void CharacterState::resetGuideSteps(int level){auto guide=m_data.value("levelGuide").toObject(),all=guide.value("checklists").toObject(),scope=all.value(guideKey()).toObject();scope.remove(QString::number(level));all[guideKey()]=scope;guide["checklists"]=all;m_data["levelGuide"]=guide;finishGuide("Cleared level-up checklist");}
void CharacterState::finishGuidedLevel(int level){
    if(!canFinishGuidedLevel(level))return;m_data["level"]=level;QString name=m_data.value("classLevel").toString();if(name.contains(QRegularExpression("\\d+$")))name.replace(QRegularExpression("\\d+$"),QString::number(level));else name+=" "+QString::number(level);m_data["classLevel"]=name;
    auto guide=m_data.value("levelGuide").toObject();guide["selectedLevel"]=qMin(20,level+1);m_data["levelGuide"]=guide;finish("Level set to "+QString::number(level)+"; manual sheet changes retained");
}
bool CharacterState::saveLevelResources(const QString &json){
    auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject()||json.size()>100000)return false;const auto data=doc.object();QJsonArray counters;QSet<QString> names;
    for(auto line:data.value("counters").toString().split(QRegularExpression("[\\r\\n]+"),Qt::SkipEmptyParts)){
        auto fields=line.split('|');if(fields.size()<2||fields.size()>4||fields[0].trimmed().isEmpty()){finish("Use Name | maximum | short or long | used");return false;}
        QString name=fields[0].trimmed(),recharge=fields.size()>2?fields[2].trimmed().toLower():"long";bool maxOk=false,usedOk=true;int maximum=fields[1].trimmed().toInt(&maxOk),used=0;
        for(auto old:m_data.value("resources").toArray())if(old.toObject().value("name").toString()==name)used=old.toObject().value("used").toInt();
        if(fields.size()>3)used=fields[3].trimmed().toInt(&usedOk);
        if(!maxOk||!usedOk||maximum<1||maximum>9999||used<0||used>maximum||!QStringList{"short","long","dawn","manual"}.contains(recharge)||names.contains(name.toCaseFolded())){finish("Check counter names, maxima, used values and short/long/dawn/manual recovery");return false;}
        names.insert(name.toCaseFolded());counters.append(QJsonObject{{"name",name.left(160)},{"max",maximum},{"used",used},{"recharge",recharge}});
    }
    m_data["resources"]=counters;finish("Saved slot and feature counters");return true;
}
