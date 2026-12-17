#include "CharacterState.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QJsonDocument>
#include <QDateTime>
#include <QUuid>
#include <algorithm>
namespace {
bool validId(const QString &id){return !QUuid(id).isNull()&&QUuid(id).toString(QUuid::WithoutBraces)==id;}
QString folderFor(const QString &save){return QFileInfo(save).absolutePath()+"/creation-drafts";}
QJsonObject readDraft(const QString &save,const QString &id){
 if(!validId(id))return {};
 QFile file(folderFor(save)+"/"+id+".json");if(!file.open(QIODevice::ReadOnly)||file.size()>250000)return {};
 auto record=QJsonDocument::fromJson(file.readAll()).object();if(record["id"].toString()!=id||!record["data"].isObject())return {};return record;
}
}
QVariantMap CharacterState::creationDraft(const QString &id) const{return readDraft(m_path,id).toVariantMap();}
QVariantList CharacterState::creationDrafts() const{
 QVariantList result;QDir directory(folderFor(m_path));
 for(const auto &name:directory.entryList({"*.json"},QDir::Files)){
  auto record=readDraft(m_path,name.chopped(5));if(record.isEmpty())continue;
  const auto id=record["id"].toString();if(QFile::exists(QFileInfo(m_path).absolutePath()+"/characters/"+id+".json"))continue;
  auto data=record["data"].toObject();auto title=data["name"].toString().simplified();if(title.isEmpty())title="Unnamed character";
  result.append(QVariantMap{{"id",id},{"name",title},{"classLevel",data["className"].toString()+" "+data["level"].toVariant().toString()},{"step",record["step"].toInt()},{"updated",record["updated"].toString()}});
 }
 std::sort(result.begin(),result.end(),[](const QVariant &a,const QVariant &b){return a.toMap()["updated"].toString()>b.toMap()["updated"].toString();});return result;
}
QString CharacterState::saveCreationDraft(const QString &requestedId,const QString &json,int step,int pageIndex){
 auto fail=[&](const QString &message){characterFailure(message);return QString();};
 if(json.toUtf8().size()>200000)return fail("This creation draft is too large to save.");
 auto document=QJsonDocument::fromJson(json.toUtf8());if(!document.isObject()||step<0||step>9||pageIndex<0||pageIndex>1000)return fail("This creation draft could not be saved.");
 QString id=requestedId;if(id.isEmpty()){id=QUuid::createUuid().toString(QUuid::WithoutBraces);}else if(!validId(id)||readDraft(m_path,id).isEmpty())return fail("This creation draft could not be found.");
 QDir directory(folderFor(m_path));if(!directory.mkpath("."))return fail("Could not create the draft storage folder.");
 QJsonObject record{{"version",1},{"id",id},{"data",document.object()},{"step",step},{"pageIndex",pageIndex},{"updated",QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)}};
 auto bytes=QJsonDocument(record).toJson();QSaveFile file(directory.filePath(id+".json"));if(!file.open(QIODevice::WriteOnly)||file.write(bytes)!=bytes.size()||!file.commit())return fail("Could not save the creation draft. Check available storage.");
 m_characterError.clear();emit creationDraftsChanged();return id;
}
bool CharacterState::deleteCreationDraft(const QString &id,const QString &confirmation){
 if(confirmation.trimmed()!="delete")return characterFailure("Type delete to confirm draft deletion.");
 if(readDraft(m_path,id).isEmpty())return characterFailure("This creation draft could not be found.");
 const QString recovery=QFileInfo(m_path).absolutePath()+"/deleted-creation-drafts";if(!QDir().mkpath(recovery))return characterFailure("Could not keep a recovery copy. Draft was kept.");
 const QString destination=recovery+"/"+id+"-"+QUuid::createUuid().toString(QUuid::WithoutBraces)+".json";
 if(!QFile::rename(folderFor(m_path)+"/"+id+".json",destination))return characterFailure("Could not remove this creation draft.");
 m_characterError.clear();emit creationDraftsChanged();return true;
}
