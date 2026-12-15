#include "CharacterState.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QUuid>

bool CharacterState::deleteCharacter(const QString &id,const QString &confirmation){
    if(confirmation.trimmed()!="delete")return characterFailure("Type delete to confirm character deletion.");
    if(QUuid(id).isNull()||QUuid(id).toString(QUuid::WithoutBraces)!=id)return characterFailure("Choose a valid character.");
    const QString folder=QFileInfo(m_path).absolutePath(),source=folder+"/characters/"+id+".json";
    QFile target(source);if(!target.open(QIODevice::ReadOnly))return characterFailure("This character could not be opened.");
    auto stored=QJsonDocument::fromJson(target.readAll()).object();target.close();
    if(stored["characterId"].toString()!=id||stored["name"].toString().isEmpty())return characterFailure("This character's saved data is incomplete.");
    // Save pending actions before making a private, recoverable deletion copy.
    if(!save())return false;
    const QString recovery=folder+"/deleted-characters";
    if(!QDir().mkpath(recovery))return characterFailure("Could not create a recovery copy. Character was kept.");
    const QString destination=recovery+"/"+id+".json";
    if(!QFile::rename(source,destination))return characterFailure("Could not remove this character. Character was kept.");
    const bool active=id==activeCharacterId();
    if(active&&QFile::exists(m_path)&&!QFile::remove(m_path)){
        QFile::rename(destination,source);return characterFailure("Could not remove the active save. Character was kept.");
    }
    if(active){
        m_inkSaveTimer.stop();m_currencySaveTimer.stop();m_rollSaveTimer.stop();m_inkPending=false;
        QFile defaults(":/data/default-character.json");m_data={};
        if(defaults.open(QIODevice::ReadOnly))m_data=QJsonDocument::fromJson(defaults.readAll()).object();
        m_data.remove("characterId");normalizeTypedNotes();normalizeEquipment(false);
        m_undoStates.clear();m_rollDice={};m_actionState=m_data;
        m_characterError.clear();emit undoChanged();emit changed();emit charactersChanged();emit characterSwitched();
    }else{m_characterError.clear();emit charactersChanged();}
    return true;
}
