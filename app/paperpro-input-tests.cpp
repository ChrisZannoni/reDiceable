#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQmlExpression>
#include <QResource>
#include <QQuickWindow>
#include <QQuickItem>
#include <QTabletEvent>
#include <QPointingDevice>
#include <QtTest>
#define CHECK(x) do { if(!(x)){qCritical()<<__LINE__<<#x;return 1;} } while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/InkPad.qml"));auto ink=qobject_cast<QQuickItem*>(component.create());CHECK(ink);
 QQuickWindow window;window.resize(1620,2160);ink->setParentItem(window.contentItem());ink->setSize({1620,2160});window.show();QTest::qWait(60);
 auto paths=[&](){QQmlExpression expression(engine.rootContext(),ink,"JSON.stringify(paths)");return expression.evaluate().toString();};
 QTest::mouseClick(&window,Qt::LeftButton,{},QPoint(100,100));CHECK(paths()=="[]");
 auto touch=QTest::createTouchDevice();QTest::touchEvent(&window,touch).press(0,{600,600},&window);QTest::touchEvent(&window,touch).release(0,{600,600},&window);CHECK(paths()=="[]");
 QPointingDevice pen("test pen",991,QInputDevice::DeviceType::Stylus,QPointingDevice::PointerType::Pen,QInputDevice::Capability::Position|QInputDevice::Capability::Pressure,1,1);
 QPointingDevice eraser("test eraser",992,QInputDevice::DeviceType::Stylus,QPointingDevice::PointerType::Eraser,QInputDevice::Capability::Position|QInputDevice::Capability::Pressure,1,1);
 auto send=[&](QPointingDevice*device,QEvent::Type type,QPointF pos){bool down=type!=QEvent::TabletRelease;QTabletEvent event(type,device,pos,window.mapToGlobal(pos.toPoint()),down?.7:0,0,0,0,0,0,Qt::NoModifier,type==QEvent::TabletMove?Qt::NoButton:Qt::LeftButton,down?Qt::LeftButton:Qt::NoButton);QGuiApplication::sendEvent(&window,&event);QCoreApplication::processEvents();};
 send(&pen,QEvent::TabletPress,{100,100});QTest::touchEvent(&window,touch).press(1,{800,800},&window);send(&pen,QEvent::TabletMove,{200,200});QTest::touchEvent(&window,touch).release(1,{800,800},&window);send(&pen,QEvent::TabletRelease,{250,250});
 const auto before=paths();CHECK(before!="[]");CHECK(before==ink->property("committedJson").toString());
 send(&eraser,QEvent::TabletPress,{150,150});send(&eraser,QEvent::TabletMove,{200,200});send(&eraser,QEvent::TabletRelease,{250,250});
 CHECK(paths()!=before);CHECK(paths()==ink->property("committedJson").toString());
 delete ink;qInfo()<<"PASS: Paper Pro Qt pen coordinates, palm rejection, eraser and persistence";return 0;
}
