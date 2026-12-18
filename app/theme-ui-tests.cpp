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
#include <QFont>
#include <QCryptographicHash>
#include <functional>
#define CHECK(x) do{if(!(x)){qCritical()<<"Theme UI check"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char**argv){
 QGuiApplication app(argc,argv);QTemporaryDir data;CHECK(data.isValid());qputenv("DICELEAF_DATA_DIR",data.path().toUtf8());qputenv("DICELEAF_PEN_INPUT","/dev/null");CHECK(QResource::registerResource(qEnvironmentVariable("REDICEABLE_RESOURCE_FILE","/home/root/xovi/exthome/appload/diceleaf/resources.rcc")));
 QQmlEngine engine;bool warnings=false;QObject::connect(&engine,&QQmlEngine::warnings,&engine,[&](const QList<QQmlError>&errors){warnings=true;qWarning()<<errors;});QQmlComponent component(&engine,QUrl("qrc:/diceleaf-appload/Main.qml"));auto root=qobject_cast<QQuickItem*>(component.create());if(!root)qCritical()<<component.errors();CHECK(root);QQuickWindow window;const int width=(qEnvironmentVariableIntValue("REDICEABLE_WIDTH")?qEnvironmentVariableIntValue("REDICEABLE_WIDTH"):1404),height=(qEnvironmentVariableIntValue("REDICEABLE_HEIGHT")?qEnvironmentVariableIntValue("REDICEABLE_HEIGHT"):1872);window.resize(width,height);root->setParentItem(window.contentItem());root->setSize({qreal(width),qreal(height)});engine.setIncubationController(window.incubationController());QQmlComponent stub(&engine);stub.setData("import QtQml; QtObject {property int count:0;function refresh(){count++}}",QUrl());auto refresh=stub.create();root->setProperty("refreshService",QVariant::fromValue(refresh));window.show();waitForUi(root,200);auto game=root->property("game").value<QObject*>();CHECK(game);QQmlExpression initialFonts(qmlContext(root),root,"Style.Theme.journalRegular.status");CHECK(initialFonts.evaluate().toInt()==0);bool ok=false;CHECK(QMetaObject::invokeMethod(game,"createCharacter",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("{\"name\":\"Aster Vale\",\"className\":\"Wizard\",\"level\":3,\"maxHP\":20}"))));CHECK(ok);waitForUi(root,100);auto character=game->property("character");
 auto navigate=[&](int page){CHECK(QMetaObject::invokeMethod(root,"navigate",Q_ARG(QVariant,page)));waitForUi(root,150);QTest::qWait(250);waitForRefresh(root);CHECK(root->property("page").toInt()==page);return 0;};
 std::function<QQuickItem*(QQuickItem*,QString)> find=[&](QQuickItem*item,QString name)->QQuickItem*{if(item->objectName()==name)return item;for(auto child:item->childItems())if(auto found=find(child,name))return found;return nullptr;};
 std::function<QQuickItem*(QQuickItem*,QString)> choice=[&](QQuickItem*item,QString name)->QQuickItem*{if(item->objectName()=="themeChoice"&&item->property("themeId").toString()==name)return item;for(auto child:item->childItems())if(auto found=choice(child,name))return found;return nullptr;};
 CHECK(navigate(14)==0);auto exportButton=find(root,"exportCharacterButton");CHECK(exportButton);QSizeF buttonSize=exportButton->size();auto fontSize=exportButton->property("fontSize");QSet<QByteArray> images;auto output=qEnvironmentVariable("REDICEABLE_THEME_CAPTURE_DIR","/home/root/apps/diceleaf/theme-previews");CHECK(QDir().mkpath(output));
 for(const QString &name:{"classic","medieval","minimal","arcane","journal","sheet"}){
  CHECK(navigate(14)==0);auto target=choice(root,name);CHECK(target);CHECK(QMetaObject::invokeMethod(target,"activated"));if(name!=game->property("appTheme").toString())CHECK(root->property("changingTheme").toBool()&&!root->property("loadingMessage").toString().isEmpty());waitForUi(root,350);CHECK(game->property("appTheme").toString()==name);CHECK(target->property("selected").toBool());CHECK(exportButton->size()==buttonSize&&exportButton->property("fontSize")==fontSize);CHECK(game->property("character")==character);
  if(name=="journal"){auto label=exportButton->findChild<QObject*>("buttonLabel");CHECK(label);CHECK(label->property("font").value<QFont>().family()=="Kalam");}
  CHECK(exportButton->property("themedOutline").toBool()==(name!="classic"&&name!="minimal"&&name!="journal"));
  const int radius=name=="classic"?9:(name=="medieval"||name=="sheet")?2:name=="arcane"?4:0;CHECK(exportButton->property("radius").toInt()==radius);
  for(int page:{0,1,2,3,11,12,14}){CHECK(navigate(page)==0);auto view=root->findChild<QObject*>("mainViewport");QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));if(!valid.toBool()){qWarning()<<name<<page<<"actual"<<root->property("page")<<"layoutKey"<<view->property("layoutKey");window.grabWindow().save("/home/root/apps/diceleaf/style-failure.png");}CHECK(valid.toBool());auto clip=view->findChild<QQuickItem*>("pagedViewport");CHECK(qAbs(clip->height()-view->property("availableHeight").toDouble())<1);}
  if(name=="journal")for(int page:{4,5,8,9,10,13}){CHECK(navigate(page)==0);auto view=root->findChild<QObject*>("mainViewport");QVariant valid;CHECK(QMetaObject::invokeMethod(view,"validatePages",Q_RETURN_ARG(QVariant,valid)));CHECK(valid.toBool());}
  CHECK(navigate(0)==0);auto frame=window.grabWindow();CHECK(frame.save(output+"/"+name+".png"));auto hash=QCryptographicHash::hash(QByteArrayView(reinterpret_cast<const char*>(frame.constBits()),frame.sizeInBytes()),QCryptographicHash::Sha256);CHECK(!images.contains(hash));images.insert(hash);
  if(name=="sheet"){
   auto badge=find(root,"abilityScoreBadge"),save=find(root,"abilitySaveButton");CHECK(badge&&badge->isVisible()&&save&&save->isVisible());CHECK(badge->mapToScene({badge->width(),0}).x()<save->mapToScene({0,0}).x());
   auto before=game->property("lastAction");QTest::mouseClick(&window,Qt::LeftButton,{},save->mapToScene({save->width()/2,save->height()/2}).toPoint());waitForUi(root,150);auto popup=root->findChild<QObject*>("savingThrowPopup");CHECK(popup&&popup->property("visible").toBool());CHECK(game->property("lastAction")==before);CHECK(QMetaObject::invokeMethod(popup,"close"));
  }
 }
 QQmlComponent buttonProbe(&engine);buttonProbe.setData("import QtQuick; UiButton {width:320;height:80;label:'BUTTON';property int activations:0;onActivated:activations++}",QUrl("qrc:/diceleaf-appload/ButtonProbe.qml"));auto probe=qobject_cast<QQuickItem*>(buttonProbe.create());CHECK(probe);QQuickWindow probeWindow;probeWindow.setColor(Qt::white);probeWindow.resize(320,80);probe->setParentItem(probeWindow.contentItem());probeWindow.show();
 for(const QString &name:{"classic","medieval","minimal","arcane","journal","sheet"}){
  CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,name)));CHECK(ok);QTest::qWait(100);auto normal=probeWindow.grabWindow();
  probe->setProperty("label","");QTest::qWait(50);normal=probeWindow.grabWindow();CHECK(qGray(normal.pixel(160,40))>220);bool topInk=false;for(int y=0;y<6;y++)if(qGray(normal.pixel(160,y))<180)topInk=true;CHECK(topInk==(name!="minimal"&&name!="journal"));
  if(name=="medieval"||name=="arcane")CHECK(qGray(normal.pixel(1,1))>220);
  probe->setProperty("selected",true);QTest::qWait(60);auto selected=probeWindow.grabWindow();CHECK(name=="journal"?qGray(selected.pixel(160,40))>220:qGray(selected.pixel(160,40))<80);
  probe->setProperty("enabled",false);QTest::qWait(60);auto disabled=probeWindow.grabWindow();CHECK(name=="journal"?probe->findChild<QObject*>("journalUnavailableScribble")->property("active").toBool():qGray(disabled.pixel(160,40))>150);int count=probe->property("activations").toInt();QTest::mouseClick(&probeWindow,Qt::LeftButton,{},QPoint(2,2));CHECK(probe->property("activations").toInt()==count);
  probe->setProperty("enabled",true);QTest::qWait(50);QTest::mouseClick(&probeWindow,Qt::LeftButton,{},QPoint(2,2));CHECK(probe->property("activations").toInt()==count+1);probe->setProperty("selected",false);
 }
 delete probe;
 CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("classic"))));CHECK(ok);
 QQmlComponent movingRows(&engine);movingRows.setData("import QtQuick; import \"style\" as Style; PagedView {width:600;height:400;showControls:false;contentWidth:600;contentHeight:600;Column {width:600;Rectangle {width:600;height:Style.Theme.name==='journal'?200:300} Rectangle {width:600;height:Style.Theme.name==='journal'?400:300}}}",QUrl("qrc:/diceleaf-appload/MovingRows.qml"));auto rows=qobject_cast<QQuickItem*>(movingRows.create());CHECK(rows);probeWindow.resize(600,400);rows->setParentItem(probeWindow.contentItem());probeWindow.requestActivate();QTest::qWait(100);probeWindow.grabWindow();
 CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("journal"))));CHECK(ok);QTest::qWait(250);QVariant validRows;QElapsedTimer rowWait;rowWait.start();do{CHECK(QMetaObject::invokeMethod(rows,"validatePages",Q_RETURN_ARG(QVariant,validRows)));if(validRows.toBool())break;QTest::qWait(30);}while(rowWait.elapsed()<2000);CHECK(validRows.toBool());delete rows;
 CHECK(QMetaObject::invokeMethod(game,"setScreenRefresh",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("never")),Q_ARG(int,5),Q_ARG(bool,true)));CHECK(ok);refresh->setProperty("count",0);CHECK(QMetaObject::invokeMethod(game,"setAppTheme",Q_RETURN_ARG(bool,ok),Q_ARG(QString,QString("arcane"))));CHECK(ok);QTest::qWait(300);CHECK(refresh->property("count").toInt()==0);
 CHECK(!warnings);delete root;qInfo()<<"PASS: all six themes visibly distinct, rendered button outlines/selected/disabled fills and unchanged corner tap targets, live Settings selection, unchanged control/text sizes and character data, pagination and full clip on main/standalone pages, Never clearing preference honored";return 0;
}
