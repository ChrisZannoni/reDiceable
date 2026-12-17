#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QInputMethodEvent>
#include <QElapsedTimer>
#include <QSignalSpy>
#include <QtTest>
#include <algorithm>
#define CHECK(x) do{if(!(x)){qCritical()<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");
 CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());CHECK(root);
 QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {function refresh(){}}",QUrl());root->setProperty("refreshService",QVariant::fromValue(stub.create()));
 QQuickWindow window;window.resize(1404,1872);root->setParentItem(window.contentItem());root->setSize({1404,1872});window.show();auto game=root->property("game").value<QObject*>();CHECK(game);
 bool created=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,created),Q_ARG(QString,QString("{\"name\":\"Performance demo\",\"className\":\"Wizard\",\"level\":5}"))));CHECK(created);
 QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,13));QTest::qWait(350);window.grabWindow();
 auto body=root->findChild<QQuickItem*>("typedPageBody");auto page=root->findChild<QObject*>("typedNotesPage");CHECK(body&&page);QSignalSpy changed(game,SIGNAL(changed()));
 auto report=[](QString label,QVector<double> values){std::sort(values.begin(),values.end());qInfo().noquote()<<label<<"median_ms"<<values[values.size()/2]<<"p95_ms"<<values[int(values.size()*.95)]<<"max_ms"<<values.last();};
 for(int lines:{0,100}){
  QString note;for(int i=0;i<lines;++i)note+="A paragraph of example session notes for the performance test.\n";
  body->setProperty("text",note);body->setProperty("cursorPosition",note.size());body->forceActiveFocus();QVariant setupSaved;QMetaObject::invokeMethod(page,"saveDraft",Q_RETURN_ARG(QVariant,setupSaved));CHECK(setupSaved.toBool());QTest::qWait(100);window.grabWindow();changed.clear();QVector<double> input,paint,saves;
  for(int i=0;i<30;++i){QElapsedTimer timer;timer.start();QInputMethodEvent event;event.setCommitString("a");QGuiApplication::sendEvent(body,&event);QCoreApplication::processEvents();input.append(timer.nsecsElapsed()/1e6);timer.restart();window.grabWindow();paint.append(timer.nsecsElapsed()/1e6);}
  report(QString("input_%1_lines").arg(lines),input);report(QString("paint_%1_lines").arg(lines),paint);
  const int fastChanges=changed.count();changed.clear();
  for(int i=0;i<10;++i){QInputMethodEvent event;event.setCommitString("b");QGuiApplication::sendEvent(body,&event);QElapsedTimer timer;timer.start();QVariant ok;QMetaObject::invokeMethod(page,"saveDraft",Q_RETURN_ARG(QVariant,ok));CHECK(ok.toBool());QCoreApplication::processEvents();saves.append(timer.nsecsElapsed()/1e6);}
  report(QString("save_%1_lines").arg(lines),saves);qInfo()<<"global_changes fast input"<<fastChanges<<"during saves"<<changed.count();
 }
 delete root;return 0;
}
