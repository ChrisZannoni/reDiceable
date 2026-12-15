#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QResource>
#include <QDebug>
#include <QQuickWindow>
#include <QQuickItem>
#include <QEventLoop>
#include <QTimer>
int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    if (!QResource::registerResource("/home/root/xovi/exthome/appload/diceleaf/resources.rcc")) return 2;
    QQmlEngine engine;
    bool warnings = false;
    QObject::connect(&engine, &QQmlEngine::warnings, &engine, [&](const QList<QQmlError> &errors) {
        warnings = true; qWarning() << errors;
    });
    QQmlComponent component(&engine, QUrl("qrc:/diceleaf-appload/Main.qml"));
    auto root = component.create();
    if (!root) { qCritical() << component.errors(); return 3; }
    auto game = root->property("game").value<QObject *>();
    if (!game) return 4;
    const auto character = game->property("character").toMap();
    qInfo() << "Character:" << character.value("name").toString();
    qInfo() << "Data:" << game->property("savePath").toString();
    qInfo() << "Library:" << game->property("libraryPageDirectory").toString();
    if (character.value("name").toString().isEmpty()) return 5;
    QQuickWindow window;
    window.resize(1404, 1872);
    auto item = qobject_cast<QQuickItem *>(root);
    item->setParentItem(window.contentItem()); item->setSize({1404,1872});
    for (int page=0; page<13; ++page) {
        root->setProperty("page", page);
        QCoreApplication::processEvents();
        QEventLoop settle;
        QTimer::singleShot(80, &settle, &QEventLoop::quit);
        settle.exec();
        auto views=root->findChildren<QObject *>("pagedView");
        if(auto mainView=root->findChild<QObject *>("mainViewport")) views.append(mainView);
        for (auto view : views) {
            if (!view->property("visible").toBool()) continue;
            QMetaObject::invokeMethod(view, "rebuildPages");
            QVariant valid;
            QMetaObject::invokeMethod(view, "validatePages", Q_RETURN_ARG(QVariant, valid));
            qInfo() << "Tab" << page << "pages" << view->property("pageCount") << "whole blocks" << valid;
            if (!valid.toBool()) return 7;
            if(page==0 && view->objectName()=="mainViewport" && view->property("pageCount").toInt()!=1)return 8;
        }
    }
    root->setProperty("inkDetails", true);
    QCoreApplication::processEvents();
    if (warnings) return 6;
    qInfo() << "PASS: all thirteen pages and notes details loaded without QML warnings";
    delete root;
    return 0;
}
