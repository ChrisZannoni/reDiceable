#include "CharacterState.h"
#include <QFileInfo>
#include <QJsonDocument>
#include <QSaveFile>
#include <QUuid>
#include <QSet>
#include <QStringList>

void CharacterState::normalizeTypedNotes(){
    QJsonArray pages=m_data.value("typedNotesPages").toArray();
    if(pages.isEmpty())pages.append(QJsonObject{{"title","Notes 1"},{"text",m_data.value("notes").toString()}});
    QSet<QString> ids;
    for(int i=0;i<pages.size();++i){auto page=pages[i].toObject();QString id=page.value("id").toString();if(QUuid(id).isNull()||ids.contains(id)){id=QUuid::createUuid().toString(QUuid::WithoutBraces);page["id"]=id;}ids.insert(id);
        if(!page.contains("title"))page["title"]="Notes "+QString::number(i+1);
        if(!page.contains("text"))page["text"]=pages[i].isString()?pages[i].toString():QString();pages[i]=page;
    }
    m_data["typedNotesPages"]=pages;
    m_data["notes"]=pages.first().toObject().value("text");
}
QString CharacterState::addTypedPage(){
    if(!hasCharacter())return {};
    normalizeTypedNotes();auto pages=m_data.value("typedNotesPages").toArray();const QString id=QUuid::createUuid().toString(QUuid::WithoutBraces);
    pages.append(QJsonObject{{"id",id},{"title","Notes "+QString::number(pages.size()+1)},{"text",""}});m_data["typedNotesPages"]=pages;finish("Added a typed notes page");return id;
}
bool CharacterState::saveTypedPage(const QString &id,const QString &title,const QString &text){
    if(!hasCharacter())return false;
    if(title.size()>100||text.size()>200000){finish("Use a title up to 100 characters and split long notes into more pages");return false;}
    auto pages=m_data.value("typedNotesPages").toArray();
    for(int i=0;i<pages.size();++i){auto page=pages[i].toObject();if(page.value("id").toString()!=id)continue;
        if(page.value("title").toString()==title&&page.value("text").toString()==text)return true;
        const auto previous=m_data;
        page["title"]=title;page["text"]=text;pages[i]=page;m_data["typedNotesPages"]=pages;
        if(i==0)m_data["notes"]=text;
        // Notes do not alter armor, proficiency, spells, recovery or currency.
        // Persist and notify only the consumers that actually depend on this edit.
        m_data["log"]="Saved typed notes: "+(title.isEmpty()?QString("Untitled"):title);
        m_data.remove("lastRoll");
        if(!save()){m_data=previous;return false;}
        m_rollDice=QJsonArray();recordAction();
        emit typedNotesChanged();emit actionChanged();return true;
    }
    finish("This typed page is no longer available. Choose another page.");return false;
}
void CharacterState::setNotes(const QString &notes){
    normalizeTypedNotes();auto pages=m_data.value("typedNotesPages").toArray();saveTypedPage(pages.first().toObject().value("id").toString(),pages.first().toObject().value("title").toString(),notes);
}
bool CharacterState::savePreferences(const QJsonObject &preferences){
    QSaveFile file(QFileInfo(m_path).absolutePath()+"/preferences.json");const auto bytes=QJsonDocument(preferences).toJson(QJsonDocument::Indented);
    if(!file.open(QIODevice::WriteOnly)||file.write(bytes)!=bytes.size()||!file.commit())return characterFailure("Could not save the app preferences");
    m_preferences=preferences;emit settingsChanged();return true;
}
bool CharacterState::setTypedNotesOnNav(bool enabled){
    return setNotesOnNav(enabled?"typed":"native");
}
QString CharacterState::notesOnNav() const {
    const auto mode=m_preferences.value("notesOnNav").toString();
    if(QStringList{"typed","in-app","native"}.contains(mode))return mode;
    return m_preferences.value("typedNotesOnNav").toBool()?"typed":"in-app";
}
bool CharacterState::setNotesOnNav(const QString &mode){
    if(!QStringList{"typed","in-app","native"}.contains(mode))return characterFailure("Choose Notes, Typed notes, or Native notes.");
    if(m_preferences.value("notesOnNav").toString()==mode)return true;
    auto preferences=m_preferences;preferences["notesOnNav"]=mode;preferences["typedNotesOnNav"]=mode=="typed";return savePreferences(preferences);
}

QString CharacterState::defaultNotesPaper() const {
    const auto mode=m_preferences.value("defaultNotesPaper").toString("blank");
    return QStringList{"blank","ruled","wide-ruled","graph"}.contains(mode)?mode:QString("blank");
}
bool CharacterState::setDefaultNotesPaper(const QString &mode){
    if(!QStringList{"blank","ruled","wide-ruled","graph"}.contains(mode))return characterFailure("Choose Blank, Ruled, Wide ruled or Graph paper.");
    if(m_preferences.value("defaultNotesPaper").toString()==mode)return true;
    auto preferences=m_preferences;preferences["defaultNotesPaper"]=mode;return savePreferences(preferences);
}

QVariantMap CharacterState::screenRefresh() const {
    const auto settings=m_preferences.value("screenRefresh").toObject();
    QString mode=settings.value("mode").toString("always");
    if(mode!="always"&&mode!="interval"&&mode!="never")mode="always";
    return {{"mode",mode},{"interval",qBound(2,settings.value("interval").toInt(5),20)},{"manual",mode!="always"&&settings.value("manual").toBool()}};
}
bool CharacterState::setScreenRefresh(const QString &mode,int interval,bool manual) {
    if(mode!="always"&&mode!="interval"&&mode!="never")return characterFailure("Choose a screen refresh option.");
    if(interval<2||interval>20)return characterFailure("Enter a whole number from 2 to 20 page transitions.");
    const QVariantMap settings{{"mode",mode},{"interval",interval},{"manual",mode!="always"&&manual}};
    if(settings!=screenRefresh()){
        auto preferences=m_preferences;preferences["screenRefresh"]=QJsonObject::fromVariantMap(settings);
        if(!savePreferences(preferences))return false;
        emit refreshSettingsChanged();
    }
    if(!m_characterError.isEmpty()){m_characterError.clear();emit charactersChanged();}
    return true;
}

QString CharacterState::appTheme() const {
    const auto name=m_preferences.value("appTheme").toString("classic");
    return QStringList{"classic","medieval","minimal","arcane","journal","sheet"}.contains(name)?name:QString("classic");
}
bool CharacterState::setAppTheme(const QString &name) {
    if(!QStringList{"classic","medieval","minimal","arcane","journal","sheet"}.contains(name))return characterFailure("Choose an app style.");
    if(name!=appTheme()){
        auto preferences=m_preferences;preferences["appTheme"]=name;if(!savePreferences(preferences))return false;
        emit appThemeChanged();
    }
    if(!m_characterError.isEmpty()){m_characterError.clear();emit charactersChanged();}
    return true;
}
