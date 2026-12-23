#pragma once
#include <QObject>
#include <QJsonObject>
#include <QJsonArray>
#include <QProcess>
#include <QRectF>
#include <QVariantList>
#include <QTimer>

class NativeNotesStore:public QObject {
 Q_OBJECT
 Q_PROPERTY(QString rootDirectory READ rootDirectory WRITE setRootDirectory)
 Q_PROPERTY(QString captureProgram READ captureProgram WRITE setCaptureProgram)
 Q_PROPERTY(QVariantList sessions READ sessions NOTIFY sessionsChanged)
 Q_PROPERTY(QString currentSessionId READ currentSessionId NOTIFY currentChanged)
 Q_PROPERTY(QString currentName READ currentName NOTIFY currentChanged)
 Q_PROPERTY(int pageIndex READ pageIndex NOTIFY currentChanged)
 Q_PROPERTY(int pageCount READ pageCount NOTIFY currentChanged)
 Q_PROPERTY(QString imageUrl READ imageUrl NOTIFY currentChanged)
 Q_PROPERTY(bool hasSession READ hasSession NOTIFY currentChanged)
 Q_PROPERTY(bool dirty READ dirty NOTIFY dirtyChanged)
 Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
 Q_PROPERTY(bool saving READ saving NOTIFY savingChanged)
 Q_PROPERTY(QString error READ error NOTIFY errorChanged)
 Q_PROPERTY(qreal penThickness READ penThickness NOTIFY thicknessChanged)
 Q_PROPERTY(QString pageBackground READ pageBackground NOTIFY currentChanged)
 Q_PROPERTY(QString defaultBackground READ defaultBackground WRITE setDefaultBackground)
public:
 explicit NativeNotesStore(QObject *parent=nullptr);
 ~NativeNotesStore()override;
 QString rootDirectory()const{return m_root;}
 void setRootDirectory(const QString &value);
 QString captureProgram()const{return m_program;}
 void setCaptureProgram(const QString &value);
 QVariantList sessions()const;
 QString currentSessionId()const{return m_index["activeSession"].toString();}
 Q_PROPERTY(QString currentPageId READ currentPageId NOTIFY currentChanged)
 QString currentPageId()const{return pageId();}
 QString currentName()const;
 int pageIndex()const{return m_index["activePage"].toInt();}
 int pageCount()const;
 bool hasSession()const{return !current().isEmpty();}
 QString imageUrl()const;
 bool dirty()const{return m_dirty;}
 bool busy()const{return m_busy;}
 bool saving()const{return m_encoding||!m_jobs.isEmpty();}
 QString error()const{return m_error;}
 qreal penThickness()const{return m_index["penThickness"].toDouble(2);}
 Q_INVOKABLE bool openCharacter(const QString &id);
 Q_INVOKABLE QString createSession(const QString &name=QString());
 Q_INVOKABLE bool selectSession(const QString &id);
 Q_INVOKABLE bool renameSession(const QString &id,const QString &name);
 Q_INVOKABLE bool deleteSessions(const QStringList &ids);
 Q_INVOKABLE bool addPage();
 Q_INVOKABLE bool selectPage(int page);
 Q_INVOKABLE bool deletePage();
 QString defaultBackground()const{return m_defaultBackground;}
 void setDefaultBackground(const QString &mode);
 QString pageBackground()const;
 Q_INVOKABLE bool setPageBackground(const QString &mode);
 Q_INVOKABLE bool setPenThickness(qreal thickness);
 Q_INVOKABLE void search(const QString &query);
 Q_INVOKABLE void markDirty();
 Q_INVOKABLE bool checkpoint(const QRectF &sceneRect,const QRectF &floatingControl=QRectF(),const QRectF &secondControl=QRectF());
 Q_INVOKABLE void persistPending();
 Q_INVOKABLE bool save(const QRectF &sceneRect,const QRectF &floatingControl=QRectF(),const QRectF &secondControl=QRectF());
 Q_INVOKABLE bool waitForSave(int milliseconds=3000);
 Q_INVOKABLE void cancelSave();
signals:
 void sessionsChanged();void currentChanged();void dirtyChanged();void busyChanged();void errorChanged();void thicknessChanged();
 void saveFinished(bool ok);
 void checkpointFinished(bool ok);void savingChanged();
private:
 QString m_root,m_dir,m_program,m_error,m_query,m_defaultBackground="blank";
 QJsonObject m_index;
 bool m_loaded=false,m_dirty=false,m_busy=false,m_cancelled=false,m_timedOut=false,m_encoding=false,m_persistAfterCapture=false,m_stopping=false;
 quint64 m_revision=0,m_savingRevision=0;
 QProcess m_capture,m_encoder;
 QTimer m_captureTimeout,m_encoderTimeout;
 QByteArray m_responses,m_request;
 QString m_pending,m_captureKey;
 QRect m_captureRect;
 struct Encoding {QString key,raw,final;};
 QList<Encoding> m_jobs;Encoding m_encodingJob;
 static QString newId();static bool validId(const QString &id);
 QJsonObject current()const;
 QString pageId()const;QString sessionDirectory(const QString &id)const;
 QString pagePath(const QString &session,const QString &page)const;
 bool fail(const QString &message);
 bool commit(const QJsonObject &next);
 bool editable();
 bool startCheckpoint(const QRectF &,const QRectF &,const QRectF &,bool persist);
 void ensureCaptureService();void captureResponse();void finishCheckpoint(bool ok,const QString &error=QString());
 void encodeNext();void encoderFinished(int code,QProcess::ExitStatus status);
 void applyDefault(QJsonObject &index,const QString &session,const QString &page)const;
 bool pageExists(const QString &key)const;QString pendingImage(const QString &key)const;
 bool queued(const QString &raw)const;void stopCaptureService();
};
