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
#include <QDebug>
#include <QQuickPaintedItem>
#include <QPainter>
#include <QTemporaryDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <linux/input.h>
#include <fcntl.h>
#include <unistd.h>

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    int markerPipe[2];
    if (pipe2(markerPipe, O_NONBLOCK | O_CLOEXEC) != 0) return 11;
    qputenv("DICELEAF_PEN_INPUT", QByteArray("/proc/self/fd/") + QByteArray::number(markerPipe[0]));
    QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc"));
    QQmlEngine engine;
    QQuickWindow window;
    window.resize(1000, 1000);
    window.show();
    QQmlComponent inkComponent(&engine, QUrl("qrc:/diceleaf-appload/InkPad.qml"));
    auto ink = qobject_cast<QQuickItem *>(inkComponent.create());
    if (!ink) { qCritical() << inkComponent.errors(); return 1; }
    ink->setParentItem(window.contentItem()); ink->setSize({1000, 1000});
    auto count = [&]() { QQmlExpression e(engine.rootContext(), ink, "paths.length"); return e.evaluate().toInt(); };
    QTest::qWait(50);
    QTest::mouseClick(&window, Qt::LeftButton, {}, {300,300});
    if (count() != 0) return 2;
    auto touch = QTest::createTouchDevice();
    QTest::touchEvent(&window, touch).press(0, {400,400}, &window);
    QTest::touchEvent(&window, touch).move(0, {450,450}, &window);
    QTest::touchEvent(&window, touch).release(0, {450,450}, &window);
    if (count() != 0) return 3;
    QPointingDevice pen("test pen", 999, QInputDevice::DeviceType::Stylus,
                        QPointingDevice::PointerType::Pen,
                        QInputDevice::Capability::Position | QInputDevice::Capability::Pressure, 1, 1);
    auto sendPen = [&](QEvent::Type type, QPointF pos, bool down) {
        QTabletEvent event(type, &pen, pos, window.mapToGlobal(pos.toPoint()), down ? .7 : 0,
                           0,0,0,0,0, Qt::NoModifier, type == QEvent::TabletMove ? Qt::NoButton : Qt::LeftButton,
                           down ? Qt::LeftButton : Qt::NoButton);
        QGuiApplication::sendEvent(&window, &event);
        QCoreApplication::processEvents();
        QQmlExpression debug(engine.rootContext(), ink, "JSON.stringify(paths)");
        qInfo() << "pen event" << type << debug.evaluate().toString();
    };
    sendPen(QEvent::TabletPress, {100,100}, true);
    // Palm contact during a pen stroke must not add another stroke.
    QTest::touchEvent(&window, touch).press(1, {700,700}, &window);
    sendPen(QEvent::TabletMove, {200,200}, true);
    QTest::touchEvent(&window, touch).release(1, {700,700}, &window);
    sendPen(QEvent::TabletRelease, {250,250}, false);
    if (count() != 1) { qCritical() << "Pen stroke count" << count(); return 4; }
    QQmlExpression points(engine.rootContext(), ink, "paths[0].length");
    if (points.evaluate().toInt() < 2) return 5;
    auto raw = [&](int x, int y, int down) {
        input_event events[4]{};
        events[0].type=EV_ABS; events[0].code=ABS_X; events[0].value=x;
        events[1].type=EV_ABS; events[1].code=ABS_Y; events[1].value=y;
        events[2].type=EV_KEY; events[2].code=BTN_TOUCH; events[2].value=down;
        events[3].type=EV_SYN; events[3].code=SYN_REPORT;
        if (::write(markerPipe[1], events, sizeof(events)) != sizeof(events)) return false;
        QTest::qWait(15);
        return true;
    };
    if (!raw(18000, 2000, 1) || !raw(16000, 3000, 1) || !raw(15000, 4000, 0)) return 12;
    if (count() != 2) return 13;
    QQmlExpression rawPoints(engine.rootContext(), ink, "paths[1].length");
    if (rawPoints.evaluate().toInt() < 3) return 14;
    QQmlExpression beforeErase(engine.rootContext(), ink, "JSON.stringify(paths)");
    auto before=beforeErase.evaluate().toString();
    input_event rubber{}; rubber.type=EV_KEY; rubber.code=BTN_TOOL_RUBBER; rubber.value=1;
    ::write(markerPipe[1], &rubber, sizeof(rubber));
    if (!raw(18000,2000,1) || !raw(16000,3000,1) || !raw(15000,4000,0)) return 15;
    QQmlExpression afterErase(engine.rootContext(), ink, "JSON.stringify(paths)");
    auto after=afterErase.evaluate().toString();
    if (after==before || after!=ink->property("committedJson").toString()) return 16;
    auto surface=qobject_cast<QQuickPaintedItem *>(ink->findChild<QObject *>("nativeInkRenderer"));
    if(!surface)return 23;
    QImage expected(990,990,QImage::Format_RGB32);expected.fill(Qt::white);
    {QPainter painter(&expected);surface->paint(&painter);}
    auto reloaded=qobject_cast<QQuickItem *>(inkComponent.create());
    reloaded->setParentItem(window.contentItem());reloaded->setSize({1000,1000});
    reloaded->setProperty("strokesJson",after);
    auto restored=qobject_cast<QQuickPaintedItem *>(reloaded->findChild<QObject *>("nativeInkRenderer"));
    if(!restored)return 24;
    QImage actual(990,990,QImage::Format_RGB32);actual.fill(Qt::white);
    {QPainter painter(&actual);restored->paint(&painter);}
    if(expected!=actual)return 25;
    delete reloaded;
    qInfo()<<"PASS: native ink image matches after erased-note reload";
    qInfo() << "PASS: raw Marker eraser removes ink and commits the edited page";
    delete ink;
    QQmlComponent pagesComponent(&engine, QUrl("qrc:/diceleaf-appload/PagedView.qml"));
    auto pages = qobject_cast<QQuickItem *>(pagesComponent.create());
    if (!pages) { qCritical() << pagesComponent.errors(); return 6; }
    pages->setParentItem(window.contentItem()); pages->setSize({1000,1000});
    pages->setProperty("contentWidth", 1000); pages->setProperty("contentHeight", 3000);
    QCoreApplication::processEvents();
    QMetaObject::invokeMethod(pages, "rebuildPages");
    QMetaObject::invokeMethod(pages, "turnPage", Q_ARG(QVariant, 1));
    auto step = pages->property("pageStep").toDouble();
    if (qAbs(pages->property("contentY").toDouble() - step) > .1) return 7;
    QTest::qWait(100);
    if (qAbs(pages->property("contentY").toDouble() - step) > .1) return 8;
    QMetaObject::invokeMethod(pages, "turnPage", Q_ARG(QVariant, -1));
    if (pages->property("contentY").toDouble() != 0) return 9;
    for (int i=0; i<10; ++i) QMetaObject::invokeMethod(pages, "turnPage", Q_ARG(QVariant, 1));
    if (pages->property("contentY") != pages->property("maxY")) return 10;
    delete pages;
    QTemporaryDir isolated;
    qputenv("DICELEAF_DATA_DIR", isolated.path().toUtf8());
    QQmlComponent stateComponent(&engine);
    stateComponent.setData(QString("import QtQuick; import \"%1\" as Native; Native.CharacterState {}").arg(qEnvironmentVariable("REDICEABLE_NATIVE_IMPORT","file:/home/root/xovi/exthome/appload/diceleaf/native")).toUtf8(), QUrl());
    auto state=stateComponent.create();
    if (!state) return 17;
    bool created=false;
    QMetaObject::invokeMethod(state,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString("{\"name\":\"Input Demo\",\"className\":\"Fighter\",\"level\":1}")));
    if(!created)return 26;
    QSignalSpy changes(state,SIGNAL(changed()));
    const QString sample="[[[0.1,0.2],[0.3,0.4]]]";
    QMetaObject::invokeMethod(state,"saveInkPage",Q_ARG(int,0),Q_ARG(QString,QString("test")),Q_ARG(QString,sample));
    if(changes.count()!=0)return 18;
    QMetaObject::invokeMethod(state,"beginInkStroke");
    QTest::qWait(400);
    if(changes.count()!=0)return 19;
    QMetaObject::invokeMethod(state,"flushInk");
    if(changes.count()!=1)return 20;
    QFile saved(isolated.path()+"/character.json");
    if(!saved.open(QIODevice::ReadOnly))return 21;
    auto doc=QJsonDocument::fromJson(saved.readAll());
    auto strokes=doc.object()["inkPages"].toArray()[0].toObject()["strokes"].toArray();
    if(strokes!=QJsonDocument::fromJson(sample.toUtf8()).array())return 22;
    delete state;
    qInfo()<<"PASS: writing pauses autosave without UI updates; explicit flush persists ink";
    ::close(markerPipe[0]); ::close(markerPipe[1]);
    qInfo() << "PASS: touch/mouse/palm ignored, Qt pen and raw Marker record, page jumps instant and clamped";
    return 0;
}
