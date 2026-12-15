#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QResource>
#include <QQuickWindow>
#include <QQuickItem>
#include <QTabletEvent>
#include <QPointingDevice>
#include <QJsonDocument>
#include <QJsonArray>
#include <QElapsedTimer>
#include <QEventLoop>
#include <QTimer>
#include <QDebug>
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QResource::registerResource("/home/root/xovi/exthome/appload/diceleaf/resources.rcc");
 QQmlEngine engine;QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/InkPad.qml"));
 auto ink=qobject_cast<QQuickItem*>(component.create());if(!ink){qCritical()<<component.errors();return 1;}
 QQuickWindow window;window.resize(1404,1872);ink->setParentItem(window.contentItem());ink->setSize({1404,1872});window.show();
 QJsonArray history;
 for(int j=0;j<100;++j){QJsonArray stroke;for(int i=0;i<200;++i)stroke.append(QJsonArray{.05+i*.004,.05+j*.008});history.append(stroke);}
 ink->setProperty("strokesJson",QString::fromUtf8(QJsonDocument(history).toJson(QJsonDocument::Compact)));
 QEventLoop settle;QTimer::singleShot(100,&settle,&QEventLoop::quit);settle.exec();
 QPointingDevice pen("benchmark",919,QInputDevice::DeviceType::Stylus,QPointingDevice::PointerType::Pen,QInputDevice::Capability::Position|QInputDevice::Capability::Pressure,1,1);
 auto send=[&](QEvent::Type type,QPointF p){QTabletEvent event(type,&pen,p,p,.5,0,0,0,0,0,Qt::NoModifier,type==QEvent::TabletMove?Qt::NoButton:Qt::LeftButton,type==QEvent::TabletRelease?Qt::NoButton:Qt::LeftButton);QGuiApplication::sendEvent(&window,&event);};
 send(QEvent::TabletPress,{100,100});QElapsedTimer clock;clock.start();
 for(int i=0;i<2000;++i)send(QEvent::TabletMove,{100.+i%1000,100.+(i%700)});
 qInfo()<<"2000 pen events with 20,000 saved points:"<<clock.nsecsElapsed()/1000000.<<"ms CPU delivery";
 send(QEvent::TabletRelease,{300,300});delete ink;return 0;
}
