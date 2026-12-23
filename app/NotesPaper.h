#pragma once
#include <QQuickPaintedItem>
#include <QImage>
#include <QPointer>
#include <QTimer>
class QQuickWindow;
class NotesPaper:public QQuickPaintedItem {
 Q_OBJECT
 Q_PROPERTY(QString pattern READ pattern WRITE setPattern NOTIFY patternChanged)
 Q_PROPERTY(bool inputActive READ inputActive WRITE setInputActive)
 Q_PROPERTY(bool checkpointRequired READ checkpointRequired WRITE setCheckpointRequired)
 Q_PROPERTY(int restorationCount READ restorationCount)
 Q_PROPERTY(QRect lastRestoredRect READ lastRestoredRect)
public:
 explicit NotesPaper(QQuickItem *parent=nullptr);
 ~NotesPaper()override;
 QString pattern()const{return m_pattern;}
 void setPattern(const QString &value);
 bool inputActive()const{return m_inputActive;}
 bool checkpointRequired()const{return m_checkpointRequired;}
 void setCheckpointRequired(bool value);
 void setInputActive(bool value);
 bool contains(const QPointF &)const override{return false;}
 void paint(QPainter *painter)override;
 int restorationCount()const{return m_restorations;}
 QRect lastRestoredRect()const{return m_lastRestored;}
 Q_INVOKABLE void requestRestore(const QRectF &rect);
 Q_INVOKABLE void finishStroke();
 Q_INVOKABLE void resetErasure();
 Q_INVOKABLE void snapshotApplied();
signals:void patternChanged();void eraserStarted();void eraserCheckpointRequested();
protected:bool eventFilter(QObject *object,QEvent *event)override;
private:
 QString m_pattern="blank",m_cachedPattern;QImage m_overlay;
 QPointer<QQuickWindow> m_window;QTimer m_restoreTimer,m_finalRestoreTimer;
 QRect m_pendingRect,m_lastRestored,m_lastEraseRect;QPointF m_lastErasePoint;
 int m_fd=-1,m_minX=0,m_maxX=0,m_minY=0,m_maxY=0,m_rawX=0,m_rawY=0,m_restorations=0;
 bool m_inputActive=false,m_trackingAttempted=false,m_contact=false,m_rubber=false,m_erasing=false,m_hasErasePoint=false,m_eraserRestorePending=false,m_checkpointRequired=false;
 void ensureTracking();void readEvents();void erasePoint(const QPointF &point);void restorePending();void restoreAfterEraser();
};
