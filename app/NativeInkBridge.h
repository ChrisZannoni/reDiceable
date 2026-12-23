#pragma once
#include <QObject>
#include <QQuickItem>
#include <QPointer>
class QQuickWindow;

class NativeInkBridge:public QObject {
 Q_OBJECT
 Q_PROPERTY(bool penDown READ penDown NOTIFY penDownChanged)
 Q_PROPERTY(QString error READ error NOTIFY errorChanged)
 Q_PROPERTY(bool foreground READ foreground NOTIFY foregroundChanged)
public:
 using QObject::QObject;
 ~NativeInkBridge()override{restoreFrame();}
 bool penDown()const{return m_penDown;}
 QString error()const{return m_error;}
 bool foreground()const;
 Q_INVOKABLE QObject *findManager(QObject *root);
 Q_INVOKABLE bool configure(QObject *handler,qreal thickness);
 Q_INVOKABLE bool activate(QObject *surface,QObject *appRoot);
 Q_INVOKABLE void restoreFrame();
 Q_INVOKABLE QRectF sceneRect(QObject *surface)const;
public slots:
 void observePenDown(bool down){if(m_penDown!=down){m_penDown=down;emit penDownChanged();}}
signals:void penDownChanged();void errorChanged();void foregroundChanged();
private:
 QPointer<QObject> m_owner,m_manager;
 QPointer<QQuickItem> m_container;
 QPointer<QQuickItem> m_focusWrapper;
 QPointer<QQuickWindow> m_focusWindow;
 qreal m_originalZ=0;bool m_penDown=false;QString m_error;
 bool fail(const QString &message){m_error=message;emit errorChanged();return false;}
 static bool nativeClass(QObject *object,const QByteArray &name);
 static QObject *objectValue(const QVariant &value);
};
