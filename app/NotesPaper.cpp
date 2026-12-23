#include "NotesPaper.h"
#include "notes/PaperPattern.h"
#include <QPainter>
#include <QQuickWindow>
#include <QSocketNotifier>
#include <QTabletEvent>
#include <QDebug>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <fcntl.h>
#include <unistd.h>

NotesPaper::NotesPaper(QQuickItem *parent):QQuickPaintedItem(parent){
 setFillColor(Qt::transparent);setOpaquePainting(false);setAcceptedMouseButtons(Qt::NoButton);setAcceptTouchEvents(false);
 m_restoreTimer.setSingleShot(true);m_restoreTimer.setInterval(60);connect(&m_restoreTimer,&QTimer::timeout,this,&NotesPaper::restorePending);
 m_finalRestoreTimer.setSingleShot(true);m_finalRestoreTimer.setInterval(120);connect(&m_finalRestoreTimer,&QTimer::timeout,this,&NotesPaper::restoreAfterEraser);
 connect(this,&QQuickItem::windowChanged,this,[this](QQuickWindow *next){if(m_window)m_window->removeEventFilter(this);m_window=next;if(m_window)m_window->installEventFilter(this);});
}
NotesPaper::~NotesPaper(){m_restoreTimer.stop();m_finalRestoreTimer.stop();disconnect(this,nullptr,this,nullptr);if(m_window)m_window->removeEventFilter(this);if(m_fd>=0)::close(m_fd);}
void NotesPaper::setPattern(const QString &value){
 if(!NotePaper::valid(value)||value==m_pattern)return;
 m_pattern=value;resetErasure();
 if(value!="blank"||m_checkpointRequired)ensureTracking();emit patternChanged();update();
}
void NotesPaper::setCheckpointRequired(bool value){m_checkpointRequired=value;if(value)ensureTracking();}
void NotesPaper::resetErasure(){m_pendingRect={};m_restoreTimer.stop();m_finalRestoreTimer.stop();m_hasErasePoint=false;m_eraserRestorePending=false;}
void NotesPaper::snapshotApplied(){const bool erased=m_eraserRestorePending;resetErasure();if(erased){m_lastRestored=boundingRect().toAlignedRect();++m_restorations;}update();}
void NotesPaper::setInputActive(bool value){if(value==m_inputActive)return;m_inputActive=value;if(!value){m_hasErasePoint=false;if(!m_pendingRect.isEmpty())m_restoreTimer.start(16);}}
void NotesPaper::paint(QPainter *painter){
 if(m_pattern=="blank")return;
 const QSize size(qRound(width()),qRound(height()));
 if(m_cachedPattern!=m_pattern||m_overlay.size()!=size){m_overlay=NotePaper::overlay(size,m_pattern);m_cachedPattern=m_pattern;}
 painter->drawImage(QPoint(),m_overlay);
}
void NotesPaper::requestRestore(const QRectF &rect){
 if((m_pattern=="blank"&&!m_checkpointRequired)||!isVisible())return;
 const auto bounded=rect.toAlignedRect().intersected(boundingRect().toAlignedRect());if(bounded.isEmpty())return;
 const bool first=!m_eraserRestorePending;m_eraserRestorePending=true;m_pendingRect=m_pendingRect.united(bounded);
 if(first&&m_checkpointRequired)emit eraserStarted();
 if(!m_checkpointRequired&&!m_restoreTimer.isActive())m_restoreTimer.start();
}
void NotesPaper::finishStroke(){
 if(!m_pendingRect.isEmpty())m_restoreTimer.start(16);
 if(m_eraserRestorePending)m_finalRestoreTimer.start();
}
void NotesPaper::restoreAfterEraser(){
 if(!m_eraserRestorePending)return;
 if((m_pattern=="blank"&&!m_checkpointRequired)||!isVisible()){resetErasure();return;}
 // Never repaint over a new stroke that has already started.
 if(m_contact){m_finalRestoreTimer.start();return;}
 if(m_checkpointRequired){if(m_inputActive)emit eraserCheckpointRequested();return;}
 if(!m_inputActive){resetErasure();return;}
 m_eraserRestorePending=false;m_pendingRect={};m_restoreTimer.stop();
 m_lastRestored=boundingRect().toAlignedRect();++m_restorations;update();
 qInfo()<<"Notes paper final eraser redraw"<<m_restorations;
}
void NotesPaper::restorePending(){
 if(m_checkpointRequired)return;
 const auto rect=m_pendingRect;m_pendingRect={};if(rect.isEmpty()||m_pattern=="blank"||!isVisible())return;
 m_lastRestored=rect;++m_restorations;update(rect);
}
void NotesPaper::erasePoint(const QPointF &point){
 m_finalRestoreTimer.stop();
 const auto from=m_hasErasePoint?m_lastErasePoint:point;
 m_lastEraseRect=QRectF(from,point).normalized().adjusted(-64,-64,64,64).toAlignedRect();requestRestore(m_lastEraseRect);m_lastErasePoint=point;m_hasErasePoint=true;
}
void NotesPaper::ensureTracking(){
 if(m_trackingAttempted)return;m_trackingAttempted=true;
#ifndef REDICEABLE_PAPER_PRO
 const auto path=qEnvironmentVariable("DICELEAF_PEN_INPUT","/dev/input/event1").toLocal8Bit();
 m_fd=::open(path.constData(),O_RDONLY|O_NONBLOCK|O_CLOEXEC);
 if(m_fd>=0){input_absinfo x{},y{};if(ioctl(m_fd,EVIOCGABS(ABS_X),&x)<0||ioctl(m_fd,EVIOCGABS(ABS_Y),&y)<0||x.maximum<=x.minimum||y.maximum<=y.minimum){::close(m_fd);m_fd=-1;}
  else {m_minX=x.minimum;m_maxX=x.maximum;m_minY=y.minimum;m_maxY=y.maximum;m_rawX=x.value;m_rawY=y.value;
   constexpr auto bits=8*sizeof(unsigned long);unsigned long keys[(KEY_MAX+bits)/bits]{};
   if(ioctl(m_fd,EVIOCGKEY(sizeof(keys)),keys)>=0){m_contact=keys[BTN_TOUCH/bits]&(1UL<<(BTN_TOUCH%bits));m_rubber=keys[BTN_TOOL_RUBBER/bits]&(1UL<<(BTN_TOOL_RUBBER%bits));}
   auto notifier=new QSocketNotifier(m_fd,QSocketNotifier::Read,this);connect(notifier,&QSocketNotifier::activated,this,[this]{readEvents();});
  }
 }
#endif
 qInfo()<<"Notes paper eraser observer"<<(m_fd>=0?"read-only Marker input":"non-consuming Qt tablet events");
}
void NotesPaper::readEvents(){
 input_event events[64];ssize_t length;
 while((length=::read(m_fd,events,sizeof(events)))>0)for(ssize_t i=0;i<length/ssize_t(sizeof(input_event));++i){const auto &event=events[i];
  if(event.type==EV_ABS&&event.code==ABS_X)m_rawX=event.value;
  else if(event.type==EV_ABS&&event.code==ABS_Y)m_rawY=event.value;
  else if(event.type==EV_KEY&&event.code==BTN_TOUCH)m_contact=event.value;
  else if(event.type==EV_KEY&&event.code==BTN_TOOL_RUBBER)m_rubber=event.value;
  else if(event.type==EV_SYN&&event.code==SYN_REPORT){
   if(m_inputActive&&isVisible()&&m_window&&m_contact&&m_rubber&&(m_pattern!="blank"||m_checkpointRequired)){
    const QPointF scene((m_rawY-m_minY)*m_window->width()/qreal(m_maxY-m_minY),(m_maxX-m_rawX)*m_window->height()/qreal(m_maxX-m_minX));erasePoint(mapFromScene(scene));m_erasing=true;
   }else if(m_erasing){m_erasing=false;m_hasErasePoint=false;requestRestore(m_lastEraseRect);finishStroke();}
  }
 }
}
bool NotesPaper::eventFilter(QObject *,QEvent *event){
 // Observe, never consume or redirect native pen/eraser input.
 if(m_fd>=0||!m_inputActive||!isVisible()||(m_pattern=="blank"&&!m_checkpointRequired))return false;
 if(event->type()!=QEvent::TabletPress&&event->type()!=QEvent::TabletMove&&event->type()!=QEvent::TabletRelease)return false;
 auto tablet=static_cast<QTabletEvent*>(event);m_contact=event->type()!=QEvent::TabletRelease;if(tablet->pointerType()!=QPointingDevice::PointerType::Eraser)return false;
 erasePoint(mapFromScene(tablet->position()));if(event->type()==QEvent::TabletRelease){m_hasErasePoint=false;finishStroke();}return false;
}
