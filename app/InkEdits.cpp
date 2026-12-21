#include "CharacterState.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QMap>
#include <cmath>
namespace {
bool validStroke(const QJsonArray &points){
    if(points.isEmpty()||points.size()>20000)return false;
    for(const auto &point:points){if(!point.isArray())return false;auto p=point.toArray();if(p.size()!=2||!p[0].isDouble()||!p[1].isDouble())return false;for(auto v:p)if(!std::isfinite(v.toDouble())||v.toDouble()<0||v.toDouble()>1)return false;}
    return true;
}
int jsonBytes(const QJsonArray &array){return QJsonDocument(array).toJson(QJsonDocument::Compact).size();}
}
QString CharacterState::inkPageStrokes(int index){
    const auto pages=m_data["inkPages"].toArray();if(index<0||index>=pages.size())return "[]";
    const auto strokes=pages[index].toObject()["strokes"].toArray();const auto bytes=QJsonDocument(strokes).toJson(QJsonDocument::Compact);
    m_inkCacheKey=activeCharacterId()+":"+QString::number(index);m_inkCacheStrokes=strokes;m_inkCacheBytes=bytes.size();return QString::fromUtf8(bytes);
}
void CharacterState::setInkPageTitle(int index,const QString &title){
    auto pages=m_data["inkPages"].toArray();if(index<0||index>=pages.size())return;auto page=pages[index].toObject();const auto name=title.left(100);if(page["title"].toString()==name)return;
    page["title"]=name;pages.replace(index,page);m_data["inkPages"]=pages;scheduleInkSave();
}
void CharacterState::scheduleInkSave(){recordAction();m_inkWriting=false;m_inkPending=true;m_inkSaveTimer.start();}
void CharacterState::appendInkStroke(int index,const QString &title,const QString &json){
    auto pages=m_data["inkPages"].toArray();if(index<0||index>=pages.size()||json.size()>2000000)return;
    const auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isArray()||!validStroke(doc.array()))return;
    auto page=pages[index].toObject();auto strokes=page["strokes"].toArray();const auto key=activeCharacterId()+":"+QString::number(index);
    if(m_inkCacheKey!=key||m_inkCacheStrokes!=strokes)inkPageStrokes(index);
    const int size=m_inkCacheBytes+json.toUtf8().size()+(strokes.isEmpty()?0:1);if(size>2000000)return;
    strokes.append(doc.array());page["title"]=title.left(100);page["strokes"]=strokes;pages.replace(index,page);m_data["inkPages"]=pages;
    m_inkCacheStrokes=strokes;m_inkCacheBytes=size;scheduleInkSave();
}
void CharacterState::applyInkEdits(int index,const QString &title,const QString &json){
    auto pages=m_data["inkPages"].toArray();if(index<0||index>=pages.size()||json.size()>2000000)return;
    const auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isObject())return;const auto edit=doc.object();
    auto page=pages[index].toObject();const auto strokes=page["strokes"].toArray();if(edit["count"].toInt(-1)!=strokes.size()||!edit["edits"].isArray())return;
    const auto edits=edit["edits"].toArray();if(edits.isEmpty()){m_inkWriting=false;if(m_inkPending)m_inkSaveTimer.start();return;}
    const auto key=activeCharacterId()+":"+QString::number(index);if(m_inkCacheKey!=key||m_inkCacheStrokes!=strokes)inkPageStrokes(index);
    QMap<int,QJsonArray> replacements;int removedBytes=0,addedBytes=0;
    for(const auto &v:edits){if(!v.isObject())return;auto e=v.toObject();const int at=e["index"].toInt(-1);if(at<0||at>=strokes.size()||replacements.contains(at)||!e["strokes"].isArray())return;const auto runs=e["strokes"].toArray();for(const auto &run:runs){if(!run.isArray()||!validStroke(run.toArray()))return;addedBytes+=jsonBytes(run.toArray());}removedBytes+=jsonBytes(strokes[at].toArray());replacements.insert(at,runs);}
    QJsonArray updated;for(int i=0;i<strokes.size();i++){if(replacements.contains(i)){for(const auto &run:replacements[i])updated.append(run);}else updated.append(strokes[i]);}
    const int bytes=m_inkCacheBytes-removedBytes+addedBytes-qMax(0,int(strokes.size())-1)+qMax(0,int(updated.size())-1);if(bytes>2000000)return;
    page["title"]=title.left(100);page["strokes"]=updated;pages.replace(index,page);m_data["inkPages"]=pages;m_inkCacheStrokes=updated;m_inkCacheBytes=bytes;scheduleInkSave();
}
