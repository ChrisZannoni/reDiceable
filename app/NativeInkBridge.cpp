#include "NativeInkBridge.h"
#include <QGuiApplication>
#include <QQuickWindow>
#include <QQmlContext>
#include <QJSValue>
#include <QMetaProperty>
#include <QMetaEnum>
#include <QRegion>
#include <QTransform>
#include <QColor>
#include <QSet>
#include <qqml.h>
#include <QQmlEngine>

bool NativeInkBridge::nativeClass(QObject *object,const QByteArray &name){if(!object)return false;for(auto meta=object->metaObject();meta;meta=meta->superClass()){QByteArray type=meta->className();if(type==name||type.endsWith("::"+name))return true;}return false;}
QObject *NativeInkBridge::objectValue(const QVariant &value){return value.metaType()==QMetaType::fromType<QJSValue>()?value.value<QJSValue>().toQObject():value.value<QObject*>();}
QObject *NativeInkBridge::findManager(QObject *root){
 // This is a borrowed firmware object. Returning a parentless QObject from
 // an invokable otherwise hands it to QML's garbage collector. Inventory
 // allocations can then collect it, leaving the firmware owner with a stale
 // surfaceManager pointer. Keep native ownership explicit on every return.
 if(m_manager&&m_owner){QQmlEngine::setObjectOwnership(m_manager,QQmlEngine::CppOwnership);return m_manager;}QList<QObject*> pending{QCoreApplication::instance(),root};for(auto window:QGuiApplication::allWindows())pending.append(window);QSet<QObject*> visited;
 while(!pending.isEmpty()&&visited.size()<50000){auto object=pending.takeLast();if(!object||visited.contains(object))continue;visited.insert(object);
  if(nativeClass(object,"PenInput")){auto manager=objectValue(object->property("surfaceManager"));if(manager&&nativeClass(manager,"PenInputSurfaceManager")){QQmlEngine::setObjectOwnership(manager,QQmlEngine::CppOwnership);m_owner=object;m_manager=manager;connect(object,SIGNAL(penDownChanged(bool)),this,SLOT(observePenDown(bool)));m_error.clear();emit errorChanged();return manager;}}
  pending.append(object->children());pending.append(object->parent());if(auto window=qobject_cast<QQuickWindow*>(object))pending.append(window->contentItem());if(auto item=qobject_cast<QQuickItem*>(object)){pending.append(item->parentItem());for(auto child:item->childItems())pending.append(child);}
  if(auto context=qmlContext(object))for(auto c=context;c;c=c->parentContext()){pending.append(c->contextObject());for(const auto name:{"penInput","PenInput","DeviceApp"})if(auto ptr=objectValue(c->contextProperty(name)))pending.append(ptr);}
  auto meta=object->metaObject();for(int i=0;i<meta->propertyCount();i++){auto property=meta->property(i);if(property.isReadable()&&(QByteArray(property.typeName()).contains("PenInput")||QByteArray(property.name())=="penInput"))if(auto ptr=objectValue(property.read(object)))pending.append(ptr);}
 }
 fail("Native pen input is not available in this environment. Typed and native notebook notes remain available.");return nullptr;
}
bool NativeInkBridge::configure(QObject *handler,qreal thickness){
 if(!handler||!QList<qreal>{1,2,3,5,8}.contains(thickness))return fail("Choose a supported pen thickness.");
 auto setEnum=[&](const char *name,const char *word){auto meta=handler->metaObject();int i=meta->indexOfProperty(name);if(i<0)return false;auto property=meta->property(i);const auto enumeration=property.enumerator();bool found=false;const auto value=enumeration.keyToValue(word,&found);return found&&property.write(handler,value)&&property.read(handler).toInt()==value;};
 if(!setEnum("lineTool","Fineliner")||!setEnum("lineColor","Black")||!setEnum("eraserTool","Fineliner")||!setEnum("eraserColor","White")||!handler->setProperty("lineThickness",thickness)||!handler->setProperty("eraserThickness",16.0))return fail("The native pen configuration was rejected.");return true;
}
QRectF NativeInkBridge::sceneRect(QObject *surface)const{auto item=qobject_cast<QQuickItem*>(surface);return item?item->mapRectToScene(item->boundingRect()):QRectF();}
void NativeInkBridge::restoreFrame(){if(m_container)m_container->setZ(m_originalZ);m_container=nullptr;observePenDown(false);}
bool NativeInkBridge::foreground()const{if(!m_focusWrapper)return true;if(!m_focusWindow||!m_focusWrapper->isVisible())return false;for(auto item=m_focusWindow->activeFocusItem();item;item=item->parentItem())if(item==m_focusWrapper)return true;return false;}
bool NativeInkBridge::activate(QObject *surface,QObject *appRoot){
 auto item=qobject_cast<QQuickItem*>(surface);if(!item||!m_manager)return fail("The native notes surface is not ready.");
 if(!m_container){
  // Startup.qml adds an inner Loader. Walk outward until the actual AppLoad
  // content container and its transparent frame are found.
  for(auto loader=qobject_cast<QQuickItem*>(appRoot);loader;loader=loader->parentItem()){
   auto container=loader->parentItem();auto wrapper=container?container->parentItem():nullptr;
   if(!nativeClass(loader,"QQuickLoader")||!nativeClass(container,"QQuickRectangle")||!wrapper)continue;
   qreal top=container->z();bool frameFound=false;
   for(auto sibling:wrapper->childItems())if(sibling!=container&&nativeClass(sibling,"QQuickRectangle")&&sibling->isVisible()&&sibling->property("color").value<QColor>().alpha()==0&&sibling->width()>=container->width()&&sibling->height()>=container->height()){top=qMax(top,sibling->z());frameFound=true;}
   if(!frameFound)continue;
   m_focusWrapper=wrapper;
   if(m_focusWindow!=wrapper->window()){if(m_focusWindow)disconnect(m_focusWindow,nullptr,this,nullptr);m_focusWindow=wrapper->window();if(m_focusWindow)connect(m_focusWindow,&QQuickWindow::activeFocusItemChanged,this,&NativeInkBridge::foregroundChanged);}
   m_container=container;m_originalZ=container->z();if(top>=m_originalZ)container->setZ(top+1);
   break;
  }
 }
 if(!foreground())return fail("Return to the notes window before writing.");
 if(!QMetaObject::invokeMethod(surface,"setTransform",Qt::DirectConnection,Q_ARG(QTransform,QTransform())))return fail("The native notes transform is unavailable.");
 item->ensurePolished();QMetaObject::invokeMethod(m_manager,"updateRegions",Qt::DirectConnection);const auto region=m_manager->property("region").value<QRegion>();if(!region.contains(sceneRect(surface).center().toPoint()))return fail("Native notes input is blocked by another panel. Close the panel and reopen notes.");m_error.clear();emit errorChanged();return true;
}
