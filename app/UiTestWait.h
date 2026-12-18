#pragma once
#include <QQuickItem>
#include <QElapsedTimer>
#include <QtTest>
#include <QQmlExpression>
#include <QQmlContext>
inline void waitForUi(QQuickItem*root,int minimum=0){
 QTest::qWait(minimum);QElapsedTimer timer;timer.start();
 while(root&&(root->property("navigationBusy").toBool()||!root->property("loadingMessage").toString().isEmpty())){
  if(root->property("loadingError").toBool())qFatal("Deferred UI failed to load");
  if(timer.elapsed()>15000)qFatal("Timed out waiting for deferred UI: page=%d requested=%d loading=%s",root->property("page").toInt(),root->property("requestedPage").toInt(),qPrintable(root->property("loadingMessage").toString()));
  QTest::qWait(20);
 }
}
inline QObject* openDeferred(QQuickItem*root,const char*name,const QString&expression){
 waitForUi(root);
 auto proxy=root->findChild<QObject*>(QString(name)+"Loader");if(!proxy)qFatal("Missing deferred view");
 QQmlExpression call(qmlContext(proxy),proxy,expression);call.evaluate();if(call.hasError())qFatal("Deferred method invocation failed");
 waitForUi(root);return proxy->property("item").value<QObject*>();
}

inline void waitForRefresh(QQuickItem*root){
 QElapsedTimer timer;timer.start();
 while(root&&root->property("refreshPending").toBool()){
  if(timer.elapsed()>6000)qFatal("Timed out waiting for stable-frame refresh: page=%d",root->property("page").toInt());
  QTest::qWait(20);
 }
}
