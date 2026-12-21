#include "CharacterState.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QTemporaryFile>
#include <QThread>
#include <memory>
#include <cerrno>
#include <cstdio>
#include <unistd.h>

namespace {
struct InkSnapshot {
    QString archive,active,error;
    ~InkSnapshot(){if(!archive.isEmpty())QFile::remove(archive);if(!active.isEmpty())QFile::remove(active);}
};
bool stage(const QString &directory,const QByteArray &bytes,QString &path){
    if(!QDir().mkpath(directory))return false;
    QTemporaryFile file(directory+"/.rediceable-ink-XXXXXX");
    if(!file.open())return false;
    if(file.write(bytes)!=bytes.size()||!file.flush())return false;
    int result;do{result=::fsync(file.handle());}while(result<0&&errno==EINTR);
    if(result<0)return false;
    path=file.fileName();file.setAutoRemove(false);return true;
}
bool publish(const QString &source,const QString &destination){
    return std::rename(QFile::encodeName(source).constData(),QFile::encodeName(destination).constData())==0;
}
}

void CharacterState::autosaveInk(){
    if(!m_inkPending||m_inkWriting||m_inkSaveInFlight||!hasCharacter())return;
    const auto snapshot=m_data;const auto active=m_path;
    const auto archive=QFileInfo(active).absolutePath()+"/characters/"+activeCharacterId()+".json";
    auto result=std::make_shared<InkSnapshot>();m_inkSaveInFlight=true;
    // Serialize and sync unique staging files away from the input/UI thread.
    // Only the GUI callback may publish them, after confirming this snapshot is current.
    auto job=QThread::create([snapshot,active,archive,result](){
        const auto bytes=QJsonDocument(snapshot).toJson(QJsonDocument::Indented);
        if(!stage(QFileInfo(archive).absolutePath(),bytes,result->archive)||!stage(QFileInfo(active).absolutePath(),bytes,result->active))result->error="Could not autosave handwritten notes. Please check available storage.";
    });
    job->setParent(this);m_inkSaveWorker=job;
    connect(job,&QThread::finished,this,[this,snapshot,active,archive,result](){
        m_inkSaveInFlight=false;m_inkSaveWorker=nullptr;
        if(m_inkPending&&active==m_path&&snapshot==m_data){
            if(!result->error.isEmpty())characterFailure(result->error);
            else if(!publish(result->archive,archive)||!publish(result->active,active))characterFailure("Could not finish saving handwritten notes. Please check available storage.");
            else m_inkPending=false;
        }
        if(m_inkPending&&!m_inkWriting&&!m_inkSaveTimer.isActive())m_inkSaveTimer.start();
    });
    connect(job,&QThread::finished,job,&QObject::deleteLater);
    job->start(QThread::LowPriority);
}
