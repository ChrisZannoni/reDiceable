#include "NativeNotesStore.h"
#include "notes/SnapshotPaths.h"
#include "notes/FastNotesImage.h"
#include "notes/PaperPattern.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QJsonDocument>
#include <QImageReader>
#include <QRegularExpression>
#include <QUuid>
#include <QUrl>
#include <QTimer>
#include <QDateTime>
#include <cmath>
#include <QSet>
#include <QProcessEnvironment>
#include <QElapsedTimer>

namespace {
QProcessEnvironment cleanEnvironment(){auto environment=QProcessEnvironment::systemEnvironment();environment.remove("LD_PRELOAD");environment.remove("XOVI_ROOT");return environment;}
}
NativeNotesStore::NativeNotesStore(QObject *parent):QObject(parent){
 m_program=qEnvironmentVariable("REDICEABLE_CAPTURE_PROGRAM","/home/root/xovi/exthome/appload/diceleaf/native/note-capture");
 m_captureTimeout.setSingleShot(true);m_captureTimeout.setInterval(8000);connect(&m_captureTimeout,&QTimer::timeout,this,[this]{if(m_busy){m_timedOut=true;m_capture.kill();}});
 m_encoderTimeout.setSingleShot(true);m_encoderTimeout.setInterval(15000);connect(&m_encoderTimeout,&QTimer::timeout,this,[this]{if(m_encoding)m_encoder.kill();});
 connect(&m_capture,&QProcess::readyReadStandardOutput,this,&NativeNotesStore::captureResponse);
 connect(&m_capture,&QProcess::started,this,[this]{if(!m_request.isEmpty()){m_capture.write(m_request);m_request.clear();}});
 connect(&m_capture,qOverload<int,QProcess::ExitStatus>(&QProcess::finished),this,[this](int,QProcess::ExitStatus){if(m_busy&&!m_stopping)finishCheckpoint(false,m_timedOut?"Preparing the notes page took too long. Please try again.":m_cancelled?"Snapshot paused while the page was hidden. Your previous save was kept.":"The notes snapshot helper stopped. Please try again.");});
 connect(&m_capture,&QProcess::errorOccurred,this,[this](QProcess::ProcessError error){if(error==QProcess::FailedToStart&&m_busy)finishCheckpoint(false,"Could not start the notes snapshot helper.");});
 connect(&m_encoder,qOverload<int,QProcess::ExitStatus>(&QProcess::finished),this,&NativeNotesStore::encoderFinished);
 connect(&m_encoder,&QProcess::errorOccurred,this,[this](QProcess::ProcessError error){if(error==QProcess::FailedToStart&&m_encoding)encoderFinished(-1,QProcess::CrashExit);});
}
NativeNotesStore::~NativeNotesStore(){waitForSave(3000);m_stopping=true;stopCaptureService();if(m_encoder.state()!=QProcess::NotRunning){m_encoder.kill();m_encoder.waitForFinished(1000);}}
void NativeNotesStore::stopCaptureService(){if(m_capture.state()!=QProcess::NotRunning){const bool stopping=m_stopping;m_stopping=true;m_capture.kill();m_capture.waitForFinished(1000);m_stopping=stopping;}m_responses.clear();m_request.clear();}
void NativeNotesStore::setCaptureProgram(const QString &value){if(m_busy||value.isEmpty())return;if(m_program!=value){stopCaptureService();m_program=value;}if(m_loaded)ensureCaptureService();}
void NativeNotesStore::ensureCaptureService(){if(m_capture.state()==QProcess::NotRunning){m_responses.clear();m_capture.setProcessEnvironment(cleanEnvironment());m_capture.start(m_program,{"--serve"});}}
bool NativeNotesStore::waitForSave(int milliseconds){
 QElapsedTimer timer;timer.start();const auto limit=qBound(100,milliseconds,5000);
 while(m_busy&&timer.elapsed()<limit){if(!m_capture.waitForReadyRead(limit-int(timer.elapsed())))break;captureResponse();}
 persistPending();while(saving()&&timer.elapsed()<limit){if(m_encoder.state()==QProcess::NotRunning)encodeNext();if(!m_encoder.waitForFinished(limit-int(timer.elapsed())))break;}
 return !m_busy&&!saving()&&!m_dirty;
}
void NativeNotesStore::cancelSave(){if(m_busy){m_cancelled=true;m_capture.kill();}}
QString NativeNotesStore::newId(){return QUuid::createUuid().toString(QUuid::WithoutBraces);}
bool NativeNotesStore::validId(const QString &id){static const QRegularExpression pattern("^[A-Za-z0-9_-]{1,80}$");return pattern.match(id).hasMatch();}
void NativeNotesStore::setRootDirectory(const QString &value){if(!m_busy&&!m_dirty&&!saving()&&!value.isEmpty()&&m_root!=QDir::cleanPath(value)){m_root=QDir::cleanPath(value);m_loaded=false;}}
bool NativeNotesStore::fail(const QString &message){m_error=message;emit errorChanged();return false;}
QJsonObject NativeNotesStore::current()const{for(auto value:m_index["sessions"].toArray()){auto entry=value.toObject();if(entry["id"].toString()==currentSessionId())return entry;}return {};}
QString NativeNotesStore::currentName()const{return current()["name"].toString();}
int NativeNotesStore::pageCount()const{return current()["pages"].toArray().size();}
QString NativeNotesStore::pageId()const{auto pages=current()["pages"].toArray();return pageIndex()>=0&&pageIndex()<pages.size()?pages[pageIndex()].toString():QString();}
QString NativeNotesStore::sessionDirectory(const QString &id)const{return m_dir+"/sessions/"+id;}
QString NativeNotesStore::pagePath(const QString &session,const QString &page)const{return sessionDirectory(session)+"/"+page+".png";}
QString NativeNotesStore::imageUrl()const{if(!hasSession())return {};auto path=pendingImage(currentSessionId()+"/"+pageId());if(path.isEmpty())path=pagePath(currentSessionId(),pageId());return QFile::exists(path)?QUrl::fromLocalFile(path).toString():QString();}
QVariantList NativeNotesStore::sessions()const{QVariantList rows;auto entries=m_index["sessions"].toArray();for(auto i=entries.size();i>0;--i){auto entry=entries[i-1].toObject();if(!m_query.isEmpty()&&!entry["name"].toString().contains(m_query,Qt::CaseInsensitive))continue;auto pages=entry["pages"].toArray();QString thumbnail;if(!pages.isEmpty()){auto path=pagePath(entry["id"].toString(),pages.first().toString())+".thumb.png";if(QFile::exists(path))thumbnail=QUrl::fromLocalFile(path).toString();const auto pending=pendingImage(entry["id"].toString()+"/"+pages.first().toString());if(!pending.isEmpty())thumbnail=QUrl::fromLocalFile(pending).toString();}rows.append(QVariantMap{{"id",entry["id"].toString()},{"name",entry["name"].toString()},{"pageCount",pages.size()},{"thumbnail",thumbnail},{"paper",m_index["pageBackgrounds"].toObject()[entry["id"].toString()+"/"+pages.first().toString()].toString("blank")}});}return rows;}
bool NativeNotesStore::commit(const QJsonObject &next){
 if(!m_loaded||m_dir.isEmpty())return fail("Notes storage is not ready.");
 QSaveFile file(m_dir+"/index.json");const auto bytes=QJsonDocument(next).toJson();if(!file.open(QIODevice::WriteOnly)||file.write(bytes)!=bytes.size()||!file.commit())return fail("Could not save the notes index. Previous notes were kept.");
 m_index=next;m_error.clear();emit errorChanged();emit sessionsChanged();return true;
}
bool NativeNotesStore::editable(){if(m_busy||m_dirty)return fail("Save the current page before changing notes.");if(!m_loaded)return fail("Notes storage is not ready.");return true;}
bool NativeNotesStore::openCharacter(const QString &id){
 if(!validId(id)||m_root.isEmpty())return fail("Choose a character before opening notes.");if(m_busy||m_dirty)return fail("The current notes page must finish saving first.");
 const auto dir=m_root+"/"+id;if(saving()&&dir!=m_dir)return fail("Finishing the previous character’s notes. Please try again shortly.");if(m_loaded&&dir==m_dir){ensureCaptureService();persistPending();emit currentChanged();return true;}m_dir=dir;m_loaded=false;
 if(!QDir().mkpath(m_dir))return fail("Could not open the character's notes folder.");
 QJsonObject next{{"schema",1},{"sessions",QJsonArray()},{"activeSession",""},{"activePage",0},{"penThickness",2}};QFile file(m_dir+"/index.json");
 if(file.exists()){if(!file.open(QIODevice::ReadOnly)||file.size()>4*1024*1024)return fail("The notes index could not be read. Existing notes were kept.");QJsonParseError error;auto doc=QJsonDocument::fromJson(file.readAll(),&error);if(error.error!=QJsonParseError::NoError||!doc.isObject()||doc.object()["schema"].toInt()!=1||!doc.object()["sessions"].isArray())return fail("The notes index is not supported. Existing notes were kept.");next=doc.object();QSet<QString> sessionIds;for(auto value:next["sessions"].toArray()){auto session=value.toObject();auto sid=session["id"].toString();if(!validId(sid)||sessionIds.contains(sid)||!session["pages"].isArray()||session["pages"].toArray().isEmpty())return fail("The notes index has invalid sessions. Existing notes were kept.");sessionIds.insert(sid);QSet<QString> pages;for(auto page:session["pages"].toArray()){auto pid=page.toString();if(!validId(pid)||pages.contains(pid))return fail("The notes index has invalid pages. Existing notes were kept.");pages.insert(pid);}}}
 m_index=next;m_loaded=true;m_revision=0;m_dirty=false;auto entries=next["sessions"].toArray();if(!entries.isEmpty()&&current().isEmpty())m_index["activeSession"]=entries.first().toObject()["id"];
 if(pageIndex()<0||pageIndex()>=pageCount())m_index["activePage"]=0;
 if(!QList<qreal>{1,2,3,5,8}.contains(penThickness()))m_index["penThickness"]=2;
 m_error.clear();emit errorChanged();emit sessionsChanged();emit currentChanged();emit dirtyChanged();emit thicknessChanged();ensureCaptureService();persistPending();return true;
}
QString NativeNotesStore::createSession(const QString &name){
 if(!editable())return {};const auto title=name.trimmed().isEmpty()?"Session "+QString::number(m_index["sessions"].toArray().size()+1):name.trimmed();if(title.size()>120){fail("Use a session name of 120 characters or fewer.");return {};}
 const auto id=newId();if(!QDir().mkpath(sessionDirectory(id))){fail("Could not create a notes session.");return {};}
 auto next=m_index;const auto page=newId();applyDefault(next,id,page);auto entries=next["sessions"].toArray();entries.append(QJsonObject{{"id",id},{"name",title},{"pages",QJsonArray{page}}});next["sessions"]=entries;next["activeSession"]=id;next["activePage"]=0;if(!commit(next))return {};emit currentChanged();return id;
}
bool NativeNotesStore::selectSession(const QString &id){if(!editable())return false;bool found=false;for(auto value:m_index["sessions"].toArray())if(value.toObject()["id"].toString()==id)found=true;if(!found)return fail("That session no longer exists.");auto next=m_index;if(id!=currentSessionId())next["activePage"]=0;next["activeSession"]=id;if(!commit(next))return false;emit currentChanged();return true;}
bool NativeNotesStore::renameSession(const QString &id,const QString &name){if(!editable())return false;auto title=name.trimmed();if(title.isEmpty()||title.size()>120)return fail("Enter a session name from 1 to 120 characters.");auto next=m_index;auto entries=next["sessions"].toArray();bool found=false;for(int i=0;i<entries.size();i++){auto entry=entries[i].toObject();if(entry["id"].toString()==id){entry["name"]=title;entries[i]=entry;found=true;}}if(!found)return fail("That session no longer exists.");next["sessions"]=entries;if(!commit(next))return false;emit currentChanged();return true;}
bool NativeNotesStore::deleteSessions(const QStringList &ids){
 if(!editable())return false;if(ids.isEmpty())return fail("Select a session to delete.");QSet<QString> requested(ids.begin(),ids.end());auto next=m_index;QJsonArray kept;QStringList found;for(auto value:next["sessions"].toArray()){auto entry=value.toObject();auto id=entry["id"].toString();if(requested.contains(id))found.append(id);else kept.append(entry);}if(found.size()!=requested.size())return fail("One of the selected sessions no longer exists.");
 // Move only validated session directories to a private recovery area. Commit
 // the index after those moves, and roll moves back if the index cannot commit.
 const auto trash=m_dir+"/.deleted/"+newId();if(!QDir().mkpath(trash))return fail("Could not prepare session deletion.");QStringList moved;for(const auto &id:found){const auto source=sessionDirectory(id);if(QFileInfo::exists(source)&&!QDir().rename(source,trash+"/"+id)){for(const auto &old:moved)QDir().rename(trash+"/"+old,sessionDirectory(old));return fail("Could not delete the sessions. Existing notes were kept.");}if(QFileInfo::exists(trash+"/"+id))moved.append(id);}
 next["sessions"]=kept;if(requested.contains(currentSessionId())){next["activeSession"]=kept.isEmpty()?QString():kept.first().toObject()["id"].toString();next["activePage"]=0;}
 if(!commit(next)){for(const auto &old:moved)QDir().rename(trash+"/"+old,sessionDirectory(old));return false;}emit currentChanged();return true;
}
bool NativeNotesStore::addPage(){if(!editable()||!hasSession())return false;auto next=m_index;auto entries=next["sessions"].toArray();for(int i=0;i<entries.size();i++){auto entry=entries[i].toObject();if(entry["id"].toString()!=currentSessionId())continue;auto pages=entry["pages"].toArray();const auto added=newId();pages.append(added);applyDefault(next,currentSessionId(),added);entry["pages"]=pages;entries[i]=entry;next["activePage"]=pages.size()-1;}next["sessions"]=entries;if(!commit(next))return false;emit currentChanged();return true;}
bool NativeNotesStore::selectPage(int page){if(!editable()||!hasSession())return false;if(page<0||page>=pageCount())return fail("That notes page does not exist.");auto next=m_index;next["activePage"]=page;if(!commit(next))return false;emit currentChanged();return true;}
bool NativeNotesStore::deletePage(){
 if(!editable()||!hasSession())return false;
 auto next=m_index;auto entries=next["sessions"].toArray();
 for(int i=0;i<entries.size();i++){
  auto entry=entries[i].toObject();if(entry["id"].toString()!=currentSessionId())continue;
  auto pages=entry["pages"].toArray();pages.removeAt(pageIndex());
  if(pages.isEmpty()){const auto added=newId();pages.append(added);applyDefault(next,currentSessionId(),added);}
  entry["pages"]=pages;entries[i]=entry;next["activePage"]=qMin(pageIndex(),pages.size()-1);
 }
 next["sessions"]=entries;if(!commit(next))return false;emit currentChanged();return true;
}
void NativeNotesStore::setDefaultBackground(const QString &mode){if(NotePaper::valid(mode))m_defaultBackground=mode;}
void NativeNotesStore::applyDefault(QJsonObject &index,const QString &session,const QString &page)const{
 if(m_defaultBackground=="blank")return;
 auto backgrounds=index["pageBackgrounds"].toObject();backgrounds[session+"/"+page]=m_defaultBackground;index["pageBackgrounds"]=backgrounds;
}
QString NativeNotesStore::pageBackground()const{const auto mode=m_index["pageBackgrounds"].toObject()[currentSessionId()+"/"+pageId()].toString("blank");return NotePaper::valid(mode)?mode:"blank";}
bool NativeNotesStore::setPageBackground(const QString &mode){
 if(!editable()||!hasSession())return false;
 if(!NotePaper::valid(mode))return fail("Choose Blank, Ruled, Wide ruled or Graph paper.");
 if(mode==pageBackground())return true;
 auto next=m_index;auto backgrounds=next["pageBackgrounds"].toObject();auto key=currentSessionId()+"/"+pageId();if(mode=="blank")backgrounds.remove(key);else backgrounds[key]=mode;next["pageBackgrounds"]=backgrounds;
 if(!commit(next))return false;emit currentChanged();return true;
}
bool NativeNotesStore::setPenThickness(qreal thickness){if(m_busy)return false;if(!QList<qreal>{1,2,3,5,8}.contains(thickness))return fail("Choose one of the five pen thicknesses.");auto next=m_index;next["penThickness"]=thickness;if(!commit(next))return false;emit thicknessChanged();return true;}
void NativeNotesStore::search(const QString &query){m_query=query.trimmed().left(120);emit sessionsChanged();}
void NativeNotesStore::markDirty(){if(!hasSession())return;++m_revision;if(!m_dirty){m_dirty=true;emit dirtyChanged();}}
bool NativeNotesStore::pageExists(const QString &key)const{auto parts=key.split('/');if(parts.size()!=2)return false;for(auto value:m_index["sessions"].toArray()){auto session=value.toObject();if(session["id"].toString()==parts[0])for(auto page:session["pages"].toArray())if(page.toString()==parts[1])return true;}return false;}
QString NativeNotesStore::pendingImage(const QString &key)const{
 auto value=m_index["pendingImages"].toObject()[key].toString();if(!pageExists(key))return {};
 static const QRegularExpression legacy("^\\.pending/[a-f0-9-]+\\.bmp$");if(legacy.match(value).hasMatch())value=m_dir+"/"+value;
 else{const auto expected=NoteSnapshots::root(m_dir)+"/pages";if(QFileInfo(value).absolutePath()!=expected||QFileInfo(expected).canonicalFilePath()!=expected||!QRegularExpression("^[a-f0-9-]+\\.bmp$").match(QFileInfo(value).fileName()).hasMatch())return {};}
 return QFile::exists(value)?value:QString();
}
bool NativeNotesStore::queued(const QString &raw)const{if(m_encoding&&m_encodingJob.raw==raw)return true;for(const auto &job:m_jobs)if(job.raw==raw)return true;return false;}
bool NativeNotesStore::checkpoint(const QRectF &rect,const QRectF &first,const QRectF &second){return startCheckpoint(rect,first,second,false);}
bool NativeNotesStore::save(const QRectF &rect,const QRectF &first,const QRectF &second){return startCheckpoint(rect,first,second,true);}
bool NativeNotesStore::startCheckpoint(const QRectF &sceneRect,const QRectF &floatingControl,const QRectF &secondControl,bool persist){
 if(m_busy)return false;if(!m_dirty){if(persist)persistPending();QTimer::singleShot(0,this,[this,persist]{emit checkpointFinished(true);if(persist&&!saving())emit saveFinished(true);});return true;}if(!hasSession()||!m_loaded)return fail("No notes page is selected.");
 const auto rect=sceneRect.toAlignedRect();if(rect.width()<64||rect.height()<64||rect.x()<0||rect.y()<0||rect.right()>=1404||rect.bottom()>=1872)return fail("The notes page is outside the supported display area.");
 const auto snapshots=NoteSnapshots::root(m_dir);if(snapshots.isEmpty()||!QDir().mkpath(snapshots+"/pages"))return fail("Could not prepare notes recovery storage.");
 QFile::setPermissions(QFileInfo(snapshots).absolutePath(),QFileDevice::ReadOwner|QFileDevice::WriteOwner|QFileDevice::ExeOwner);m_pending=snapshots+"/pages/"+newId()+".bmp";m_captureKey=currentSessionId()+"/"+pageId();m_captureRect=rect;m_savingRevision=m_revision;m_persistAfterCapture=persist;m_cancelled=false;m_timedOut=false;m_busy=true;emit busyChanged();m_error.clear();emit errorChanged();
 QJsonArray masks;for(const auto &control:{floatingControl,secondControl}){const auto mask=control.translated(-rect.topLeft()).toAlignedRect().intersected(QRect(QPoint(),rect.size()));if(!mask.isEmpty())masks.append(QJsonArray{mask.x(),mask.y(),mask.width(),mask.height()});}
 m_request=QJsonDocument(QJsonObject{{"root",snapshots},{"notesRoot",m_root},{"character",QFileInfo(m_dir).fileName()},{"output",m_pending},{"base",QUrl(imageUrl()).toLocalFile()},{"rect",QJsonArray{rect.x(),rect.y(),rect.width(),rect.height()}},{"masks",masks},{"paper",pageBackground()}}).toJson(QJsonDocument::Compact)+"\n";
 ensureCaptureService();m_captureTimeout.start();if(m_capture.state()==QProcess::Running){m_capture.write(m_request);m_request.clear();}return true;
}
void NativeNotesStore::captureResponse(){
 m_responses+=m_capture.readAllStandardOutput();while(m_responses.contains('\n')){auto end=m_responses.indexOf('\n');auto line=m_responses.left(end);m_responses.remove(0,end+1);auto response=QJsonDocument::fromJson(line).object();if(response.contains("ready"))continue;if(m_busy){qInfo()<<"Notes snapshot ms"<<response["snapshotMs"].toInt();finishCheckpoint(response["ok"].toBool(),response["error"].toString());}}
}
void NativeNotesStore::finishCheckpoint(bool ok,const QString &message){
 if(!m_busy)return;m_captureTimeout.stop();ok=ok&&!m_cancelled&&!m_timedOut&&NoteBitmap::size(m_pending)==m_captureRect.size();
 const auto previous=pendingImage(m_captureKey);if(ok){auto next=m_index;auto pending=next["pendingImages"].toObject();pending[m_captureKey]=m_pending;next["pendingImages"]=pending;ok=commit(next);}
 m_busy=false;emit busyChanged();if(ok){if(m_revision==m_savingRevision){m_dirty=false;emit dirtyChanged();}if(!previous.isEmpty()&&previous!=m_pending&&!queued(previous))QFile::remove(previous);emit currentChanged();if(m_persistAfterCapture)persistPending();}
 else{fail(message.isEmpty()?"Could not prepare the notes snapshot. Your previous save was kept.":message.left(200));}
 emit checkpointFinished(ok);if(!ok)emit saveFinished(false);
}
void NativeNotesStore::persistPending(){
 if(!m_loaded)return;const auto pending=m_index["pendingImages"].toObject();for(auto it=pending.begin();it!=pending.end();++it){const auto raw=pendingImage(it.key());auto parts=it.key().split('/');if(raw.isEmpty()||parts.size()!=2||queued(raw))continue;m_jobs.append({it.key(),raw,pagePath(parts[0],parts[1])});}emit savingChanged();encodeNext();
}
void NativeNotesStore::encodeNext(){
 if(m_encoding||m_jobs.isEmpty())return;m_encodingJob=m_jobs.takeFirst();if(!pageExists(m_encodingJob.key)){encodeNext();return;}m_encoding=true;emit savingChanged();m_encoder.setProcessEnvironment(cleanEnvironment());m_encoderTimeout.start();m_encoder.start(m_program,{"--encode",m_root,m_encodingJob.raw,m_encodingJob.final});
}
void NativeNotesStore::encoderFinished(int code,QProcess::ExitStatus status){
 if(!m_encoding)return;m_encoderTimeout.stop();const auto result=QJsonDocument::fromJson(m_encoder.readAllStandardOutput().trimmed()).object();bool ok=code==0&&status==QProcess::NormalExit&&result["ok"].toBool();qInfo()<<"Notes encode ms"<<result["encodeMs"].toInt();const auto job=m_encodingJob;
 if(ok&&pageExists(job.key)){auto next=m_index;auto pending=next["pendingImages"].toObject();if((pending[job.key].toString()==job.raw||pending[job.key].toString()==QDir(m_dir).relativeFilePath(job.raw))){pending.remove(job.key);next["pendingImages"]=pending;ok=commit(next);}}
 if(ok)QFile::remove(job.raw);else if(pageExists(job.key))fail("Could not finish saving notes. The recovery snapshot is kept and can still be reopened.");
 m_encoding=false;m_encodingJob={};emit savingChanged();emit sessionsChanged();emit currentChanged();emit saveFinished(ok);encodeNext();
}
