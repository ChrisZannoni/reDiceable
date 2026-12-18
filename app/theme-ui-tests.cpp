#include "UiTestWait.h"
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QQuickWindow>
#include <QResource>
#include <QTemporaryDir>
#include <QDir>
#include <QSet>
#include <QImage>
#include <QCryptographicHash>
#include <functional>
#define CHECK(x) do{if(!(x)){qCritical()<<"Theme UI check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){warnings=true;qWarning()<<errors;});QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);QQuickWindow window;const int width=(qEnvironmentVariableIntValue("REDICEABLE_WIDTH")?qEnvironmentVariableIntValue("REDICEABLE_WIDTH"):1404),height=(qEnvironmentVariableIntValue("REDICEABLE_HEIGHT")?qEnvironmentVariableIntValue("REDICEABLE_HEIGHT"):1872);window.resize(width,height);root->setParentItem(window.contentItem());root->setSize({qreal(width),qreal(height)});engine.setIncubationController(window.incubationController());QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());auto refresh=stub.create();root->setProperty("refreshService",QVariant::fromValue(refresh));window.show();waitForUi(root,200);auto game=root->property("game").value<QObject*>();CHECK(game);bool ok=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Aster Vale\",\"className\":\"Wizard\",\"level\":3,\"maxHP\":20}"))));CHECK(ok);waitForUi(root,100);auto character=game->property("character");
 auto navigate=[&](int page){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));waitForUi(root,150);QTest::qWait(250);return 0;};
 std::function<QQuickItem*(QQuickItem*,QString)> find=[&](QQuickItem*item,QString name)->QQuickItem*{if(item->objectName()==name)return item;for(auto child:item->childItems())if(auto found=find(child,name))return found;return nullptr;};
 std::function<QQuickItem*(QQuickItem*,QString)> choice=[&](QQuickItem*item,QString name)->QQuickItem*{if(item->objectName()=="themeChoice"&&item->property("themeId").toString()==name)return item;for(auto child:item->childItems())if(auto found=choice(child,name))return found;return nullptr;};
 CHECK(navigate(14)==0);auto exportButton=find(root,"exportCharacterButton");CHECK(exportButton);QSizeF buttonSize=exportButton->size();auto fontSize=exportButton->property("fontSize");QSet<QByteArray> images;auto output=qEnvironmentVariable("REDICEABLE_THEME_CAPTURE_DIR","/home/root/apps/diceleaf/theme-previews");CHECK(QDir().mkpath(output));
 for(const QString &name:{"classic","medieval","minimal","arcane","journal"}){
  CHECK(navigate(14)==0);auto target=choice(root,name);CHECK(target);CHECK(QMetaObject::invokeMethod(target,"activated"));QTest::qWait(350);CHECK(game->property("appTheme").toString()==name);CHECK(target->property("selected").toBool());CHECK(exportButton->size()==buttonSize&&exportButton->property("fontSize")==fontSize);CHECK(game->property("character")==character);
  CHECK(exportButton->property("themedOutline").toBool()==(name!="classic"&&name!="minimal"));
  const int radius=name=="classic"?9:name=="medieval"?2:name=="arcane"?4:0;CHECK(exportButton->property("radius").toInt()==radius);
  for(int page:{0,1,2,3,11,12,14}){CHECK(navigate(page)==0);auto view=root->findChild<QObject*>("mainViewport");QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));if(!valid.toBool())qWarning()<<name<<page;CHECK(valid.toBool());auto clip=view->findChild<QQuickItem*>("pagedViewport");CHECK(qAbs(clip->height()-view->property("availableHeight").toDouble())<1);}
  CHECK(navigate(0)==0);auto frame=window.grabWindow();CHECK(frame.save(output+"/"+name+".png"));auto hash=QCryptographicHash::hash(QByteArrayView(reinterpret_cast<const char*>(frame.constBits()),frame.sizeInBytes()),QCryptographicHash::Sha256);CHECK(!images.contains(hash));images.insert(hash);
 }
 QQmlComponent buttonProbe(&engine);buttonProbe.setData("import QtQuick; UiButton {width:320;height:80;label:'BUTTON';property int activations:0;onActivated:activations++}",QUrl("qrc:/diceleaf-appload/ButtonProbe.qml"));auto probe=qobject_cast<QQuickItem*>(buttonProbe.create());CHECK(probe);QQuickWindow probeWindow;probeWindow.setColor(Qt::white);probeWindow.resize(320,80);probe->setParentItem(probeWindow.contentItem());probeWindow.show();
 for(const QString &name:{"classic","medieval","minimal","arcane","journal"}){
  CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,name)));CHECK(ok);QTest::qWait(100);auto normal=probeWindow.grabWindow();
  probe->setProperty("label","");QTest::qWait(50);normal=probeWindow.grabWindow();CHECK(qGray(normal.pixel(160,40))>220);CHECK(qGray(normal.pixel(160,0))<180);
  if(name=="medieval"||name=="arcane")CHECK(qGray(normal.pixel(1,1))>220);
  probe->setProperty("selected",true);QTest::qWait(60);auto selected=probeWindow.grabWindow();CHECK(qGray(selected.pixel(160,40))<80);
  probe->setProperty("enabled",false);QTest::qWait(60);auto disabled=probeWindow.grabWindow();CHECK(qGray(disabled.pixel(160,40))>150);int count=probe->property("activations").toInt();QTest::mouseClick(&probeWindow,Qt::LeftButton,{},QPoint(2,2));CHECK(probe->property("activations").toInt()==count);
  probe->setProperty("enabled",true);QTest::qWait(50);QTest::mouseClick(&probeWindow,Qt::LeftButton,{},QPoint(2,2));CHECK(probe->property("activations").toInt()==count+1);probe->setProperty("selected",false);
 }
 delete probe;
 CHECK(QMetaObject::invokeMethod(game,"setScreenRefresh",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("never")),Q_ARG(int,5),Q_ARG(bool,true)));CHECK(ok);refresh->setProperty("count",0);CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("arcane"))));CHECK(ok);QTest::qWait(300);CHECK(refresh->property("count").toInt()==0);
 CHECK(!warnings);delete root;qInfo()<<"PASS: all five themes visibly distinct, rendered button outlines/selected/disabled fills and unchanged corner tap targets, live Settings selection, unchanged control/text sizes and character data, pagination and full clip on main/standalone pages, Never clearing preference honored";return 0;
}
