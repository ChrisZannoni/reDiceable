#include <QQmlExtensionPlugin>
#include <qqml.h>
#include "CharacterState.h"
#include "NativeNotesStore.h"
#include "NativeInkBridge.h"
#include "NotesPaper.h"
#include "notes/PaperPattern.h"
#include <QUrlQuery>
#include "notes/FastNotesImage.h"
#include <QQuickImageProvider>
#include <QQmlEngine>
#include <QUrl>

#include <QDebug>

#include <QQuickItem>
#include <QQuickPaintedItem>
#include <QPainter>
#include <QPainterPath>
#include <QJsonDocument>
#include <QtMath>
#include <QQuickWindow>
#include <QTabletEvent>
#include <QPointer>
#include <QSet>
#include <algorithm>
#include <QSocketNotifier>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <fcntl.h>
#include <unistd.h>

class PenInput : public QQuickPaintedItem {
    Q_OBJECT
public:
    PenInput(QQuickItem *parent = nullptr) : QQuickPaintedItem(parent) {
        connect(this, &QQuickItem::windowChanged, this, [this](QQuickWindow *window) {
            if (m_window) m_window->removeEventFilter(this);
            m_window = window;
            if (m_window) m_window->installEventFilter(this);
        });
#ifdef REDICEABLE_PAPER_PRO
        // Paper Pro has different pen hardware and orientation. Qt supplies calibrated
        // window coordinates; never apply the RM2 evdev transform to that device.
        const QByteArray path;
#else
        const auto path = qEnvironmentVariable("DICELEAF_PEN_INPUT", "/dev/input/event1").toLocal8Bit();
#endif
        if (!path.isEmpty()) m_fd = ::open(path.constData(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (m_fd >= 0) {
            input_absinfo info{};
            if (ioctl(m_fd, EVIOCGABS(ABS_X), &info) == 0) { m_minX=info.minimum; m_maxX=info.maximum; }
            if (ioctl(m_fd, EVIOCGABS(ABS_Y), &info) == 0) { m_minY=info.minimum; m_maxY=info.maximum; }
            auto notifier = new QSocketNotifier(m_fd, QSocketNotifier::Read, this);
            connect(notifier, &QSocketNotifier::activated, this, [this]() {
                input_event events[64];
                ssize_t length;
                while ((length=::read(m_fd, events, sizeof(events))) > 0) {
                    for (ssize_t i=0; i<length / ssize_t(sizeof(input_event)); ++i) {
                        const auto &event=events[i];
                        if (event.type == EV_ABS && event.code == ABS_X) m_rawX=event.value;
                        else if (event.type == EV_ABS && event.code == ABS_Y) m_rawY=event.value;
                        else if (event.type == EV_KEY && event.code == BTN_TOUCH) m_contact=event.value;
                        else if (event.type == EV_KEY && event.code == BTN_TOOL_RUBBER) m_eraser=event.value;
                        else if (event.type == EV_SYN && event.code == SYN_REPORT) readPenFrame();
                    }
                }
            });
            qInfo() << "Diceleaf: Marker device ready";
        } else if (!path.isEmpty()) qWarning() << "Diceleaf: Marker device unavailable";
        else qInfo() << "reDiceable: using Qt tablet input";
    }
    void paint(QPainter *) override {}
    ~PenInput() override { if (m_fd >= 0) ::close(m_fd); }
signals:
    void penPressed(qreal x, qreal y);
    void penMoved(qreal x, qreal y);
    void penReleased();
    void eraserMoved(qreal x, qreal y);
    void eraserReleased();
protected:
    bool eventFilter(QObject *, QEvent *event) override {
        if (event->type() != QEvent::TabletPress && event->type() != QEvent::TabletMove
            && event->type() != QEvent::TabletRelease) return false;
        if (!isVisible() || !isEnabled()) return false;
        auto tablet = static_cast<QTabletEvent *>(event);
        if (tablet->pointerType() == QPointingDevice::PointerType::Eraser && m_fd < 0) {
            const QPointF point = mapFromScene(tablet->position());
            if (!m_erasing && !contains(point)) return false;
            if (event->type() == QEvent::TabletRelease) {
                m_erasing = false; emit eraserReleased();
            } else { m_erasing = true; emit eraserMoved(point.x(), point.y()); }
            event->accept(); return true;
        }
        if (tablet->pointerType() != QPointingDevice::PointerType::Pen) return false;
        const QPointF point = mapFromScene(tablet->position());
        if (event->type() == QEvent::TabletPress) {
            if (!contains(point)) return false;
            m_drawing = true;
            emit penPressed(point.x(), point.y());
        } else if (m_drawing && event->type() == QEvent::TabletMove) {
            emit penMoved(point.x(), point.y());
        } else if (m_drawing && event->type() == QEvent::TabletRelease) {
            emit penMoved(point.x(), point.y());
            m_drawing = false;
            emit penReleased();
        } else return false;
        event->accept();
        return true;
    }
private:
    void readPenFrame() {
        if (!m_window || !isVisible() || !isEnabled()) { m_rawDrawing=false; return; }
        const QPointF scene((m_rawY-m_minY) * m_window->width() / qreal(m_maxY-m_minY),
                            (m_maxX-m_rawX) * m_window->height() / qreal(m_maxX-m_minX));
        const QPointF point=mapFromScene(scene);
        if (m_contact && m_eraser) {
            if (contains(point) || m_erasing) { m_erasing=true; emit eraserMoved(point.x(),point.y()); }
            return;
        }
        if (m_erasing) { m_erasing=false; emit eraserReleased(); }
        if (m_contact && !m_eraser) {
            if (!m_rawDrawing) {
                if (!contains(point)) return;
                m_rawDrawing=true;
                emit penPressed(point.x(), point.y());
            } else emit penMoved(point.x(), point.y());
        } else if (m_rawDrawing) {
            emit penMoved(point.x(), point.y());
            m_rawDrawing=false;
            emit penReleased();
        }
    }
    QPointer<QQuickWindow> m_window;
    bool m_drawing = false;
    int m_fd=-1, m_minX=0, m_maxX=20966, m_minY=0, m_maxY=15725;
    int m_rawX=0, m_rawY=0;
    bool m_contact=false, m_eraser=false, m_rawDrawing=false;
    bool m_erasing=false;
};

class NativeInk : public PenInput {
    Q_OBJECT
    Q_PROPERTY(QString strokesJson READ strokesJson WRITE setStrokesJson NOTIFY pathsChanged)
    Q_PROPERTY(QString committedJson READ strokesJson NOTIFY pathsChanged)
    Q_PROPERTY(QVariantList paths READ paths NOTIFY pathsChanged)
    Q_PROPERTY(bool incrementalCommit MEMBER m_incrementalCommit)
    struct Stroke { QVector<QPointF> points; QPainterPath path; QRectF bounds; int sourceIndex=-1; };
public:
    NativeInk(QQuickItem *parent=nullptr) : PenInput(parent) {
        setOpaquePainting(true); setFillColor(Qt::white);
        connect(this,&PenInput::penPressed,this,[this](qreal x,qreal y){
            if(m_penActive){append(x,y);return;}
            emit writingStarted();m_penActive=true;m_strokes.append(Stroke{});append(x,y);
        });
        connect(this,&PenInput::penMoved,this,[this](qreal x,qreal y){if(m_penActive)append(x,y);});
        connect(this,&PenInput::penReleased,this,[this](){finishPen();});
        connect(this,&PenInput::eraserMoved,this,[this](qreal x,qreal y){
            if(m_penActive)finishPen();
            if(!m_erasing){emit writingStarted();m_erasing=true;m_eraseChanges.clear();m_eraseOriginalCount=m_strokes.size();for(int i=0;i<m_strokes.size();i++)m_strokes[i].sourceIndex=i;}
            const QPointF point(x,y);
            if(!m_eraseHasPoint||point!=m_lastErase)eraseSweep(m_eraseHasPoint?m_lastErase:point,point);
            m_lastErase=point;m_eraseHasPoint=true;
        });
        connect(this,&PenInput::eraserReleased,this,[this](){finishErase();});
    }
    QString strokesJson() const {
        if(m_jsonDirty){QJsonArray result;for(const auto &stroke:m_strokes)result.append(strokeJson(stroke));m_json=QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));m_jsonDirty=false;}
        return m_json;
    }
    QVariantList paths() const {
        QVariantList result;
        for(const auto &stroke:m_strokes){QVariantList points;for(auto p:stroke.points)points.append(QVariant(QVariantList{p.x(),p.y()}));result.append(QVariant(points));}
        return result;
    }
    void setStrokesJson(const QString &json) {
        if(!m_jsonDirty&&json==m_json)return;
        auto doc=QJsonDocument::fromJson(json.toUtf8());if(!doc.isArray())return;
        m_penActive=false;m_erasing=false;m_eraseHasPoint=false;m_strokes.clear();
        for(auto value:doc.array()){QVector<QPointF> points;for(auto point:value.toArray()){auto a=point.toArray();if(a.size()>=2)points.append({a[0].toDouble(),a[1].toDouble()});}if(!points.isEmpty())m_strokes.append(makeStroke(points));}
        m_json=json;m_jsonDirty=false;m_image=QImage();rebuild();emit pathsChanged();
    }
    Q_INVOKABLE bool inputActive() const {return m_penActive||m_erasing;}
    Q_INVOKABLE void flushInput(){finishPen();finishErase();}
    Q_INVOKABLE void commit() {const auto json=strokesJson();emit pathsChanged();emit strokeCommitted(json);}
    Q_INVOKABLE void clearInk(){m_penActive=false;m_erasing=false;m_eraseHasPoint=false;m_strokes.clear();m_jsonDirty=true;m_image=QImage();rebuild();commit();}
    Q_INVOKABLE void eraseLast(){
        flushInput();if(m_strokes.isEmpty())return;
        const int count=m_strokes.size();auto dirty=m_strokes.takeLast().bounds.adjusted(-4,-4,4,4).toAlignedRect();m_jsonDirty=true;rebuild(dirty);
        if(m_incrementalCommit){emit pathsChanged();emit strokesEdited(QString::fromUtf8(QJsonDocument(QJsonObject{{"count",count},{"edits",QJsonArray{QJsonObject{{"index",count-1},{"strokes",QJsonArray{}}}}}}).toJson(QJsonDocument::Compact)));}
        else commit();
    }
    void paint(QPainter *painter) override {
        if(m_image.isNull())return;
        QRect region=painter->hasClipping()?painter->clipBoundingRect().toAlignedRect():m_image.rect();
        painter->drawImage(region,m_image,region);
    }
signals:
    void pathsChanged();
    void writingStarted();
    void strokeCommitted(const QString &json);
    void strokeAppended(const QString &json);
    void strokesEdited(const QString &json);
protected:
    void geometryChange(const QRectF &now,const QRectF &before) override {
        PenInput::geometryChange(now,before);
        if(now.size()!=before.size()){for(auto &stroke:m_strokes)stroke=makeStroke(stroke.points,stroke.sourceIndex);m_image=QImage();rebuild();}
    }
private:
    void finishPen(){
        if(!m_penActive)return;m_penActive=false;
        if(!m_strokes.isEmpty())rebuild(m_strokes.last().bounds.adjusted(-4,-4,4,4).toAlignedRect());
        if(m_incrementalCommit&&!m_strokes.isEmpty()){
            emit pathsChanged();emit strokeAppended(QString::fromUtf8(QJsonDocument(strokeJson(m_strokes.last())).toJson(QJsonDocument::Compact)));
        }else commit();
    }
    void finishErase(){
        if(!m_erasing)return;m_erasing=false;m_eraseHasPoint=false;
        if(m_incrementalCommit){
            QJsonArray edits;auto indices=m_eraseChanges.values();std::sort(indices.begin(),indices.end());
            for(int index:indices){QJsonArray replacements;for(const auto &stroke:m_strokes)if(stroke.sourceIndex==index)replacements.append(strokeJson(stroke));edits.append(QJsonObject{{"index",index},{"strokes",replacements}});}
            emit pathsChanged();emit strokesEdited(QString::fromUtf8(QJsonDocument(QJsonObject{{"count",m_eraseOriginalCount},{"edits",edits}}).toJson(QJsonDocument::Compact)));
        }else commit();
    }
    QPointF pixel(QPointF p) const {return {p.x()*width(),p.y()*height()};}
    QPen inkPen() const {return QPen(QColor("#171717"),2.6,Qt::SolidLine,Qt::RoundCap,Qt::RoundJoin);}
    static QJsonArray strokeJson(const Stroke &stroke){QJsonArray points;for(auto p:stroke.points)points.append(QJsonArray{p.x(),p.y()});return points;}
    Stroke makeStroke(const QVector<QPointF> &points,int sourceIndex=-1) const {
        Stroke stroke;stroke.points=points;stroke.sourceIndex=sourceIndex;
        for(int i=0;i<points.size();i++){auto p=pixel(points[i]);if(i==0)stroke.path.moveTo(p);else stroke.path.lineTo(p);stroke.bounds=stroke.bounds.united(QRectF(p-QPointF(.01,.01),QSizeF(.02,.02)));}
        return stroke;
    }
    void rebuild(QRect dirty=QRect()) {
        if(width()<1||height()<1)return;
        if(m_image.size()!=QSize(qCeil(width()),qCeil(height()))){m_image=QImage(qCeil(width()),qCeil(height()),QImage::Format_RGB32);m_image.fill(Qt::white);dirty=m_image.rect();}
        if(dirty.isNull())dirty=m_image.rect();
        dirty=dirty.intersected(m_image.rect());if(dirty.isEmpty())return;
        QPainter painter(&m_image);painter.setClipRect(dirty);painter.fillRect(dirty,Qt::white);
        painter.setRenderHint(QPainter::Antialiasing);painter.setPen(inkPen());
        for(const auto &stroke:m_strokes){
            if(stroke.points.isEmpty()||!stroke.bounds.adjusted(-3,-3,3,3).intersects(dirty))continue;
            if(stroke.points.size()==1){auto p=pixel(stroke.points.first());painter.drawLine(p,p+QPointF(.1,0));}
            else painter.drawPath(stroke.path);
        }
        painter.end();update(dirty);
    }
    void append(qreal x,qreal y) {
        if(m_strokes.isEmpty())return;
        auto &stroke=m_strokes.last();
        QPointF point(qBound(0.,x/qMax(1.,width()),1.),qBound(0.,y/qMax(1.,height()),1.));
        if(stroke.points.size()>=20000||(!stroke.points.isEmpty()&&stroke.points.last()==point))return;
        auto previous=stroke.points.isEmpty()?point:stroke.points.last();
        if(m_image.isNull())rebuild();
        const auto a=pixel(previous),p=pixel(point);
        if(stroke.points.isEmpty())stroke.path.moveTo(p);else stroke.path.lineTo(p);
        m_jsonDirty=true;stroke.points.append(point);stroke.bounds=stroke.bounds.united(QRectF(p-QPointF(.01,.01),QSizeF(.02,.02)));
        if(m_image.isNull())return;
        auto b=p;if(a==b)b+=QPointF(.1,0);
        QPainter painter(&m_image);painter.setRenderHint(QPainter::Antialiasing);painter.setPen(inkPen());painter.drawLine(a,b);painter.end();
        update(QRectF(a,b).normalized().adjusted(-4,-4,4,4).toAlignedRect());
    }
    static qreal distanceSquared(QPointF p,QPointF a,QPointF b) {
        auto d=b-a;const auto length=QPointF::dotProduct(d,d);
        const qreal t=length?qBound(0.,QPointF::dotProduct(p-a,d)/length,1.):0.;
        auto offset=p-(a+t*d);return QPointF::dotProduct(offset,offset);
    }
    void eraseSweep(QPointF from,QPointF to) {
        const QRectF sweep=QRectF(from,to).normalized().adjusted(-20,-20,20,20);
        QVector<Stroke> result;result.reserve(m_strokes.size());QRectF dirty;bool changed=false;
        auto segmentNear=[&](QPointF a,QPointF b){
            if(QLineF(a,b).intersects(QLineF(from,to),nullptr)==QLineF::BoundedIntersection)return true;
            return qMin(qMin(distanceSquared(a,from,to),distanceSquared(b,from,to)),qMin(distanceSquared(from,a,b),distanceSquared(to,a,b)))<=16.*16.;
        };
        auto mark=[&](QPointF a,QPointF b){dirty=dirty.united(QRectF(a,b).normalized().adjusted(-4,-4,4,4));};
        for(const auto &source:m_strokes){
            if(!source.bounds.intersects(sweep)){result.append(source);continue;}
            QVector<QVector<QPointF>> runs;QVector<QPointF> run;bool hit=false;
            for(int i=0;i<source.points.size();i++){
                auto point=source.points[i],p=pixel(point);
                if(distanceSquared(p,from,to)<=16.*16.){
                    if(!run.isEmpty())runs.append(run);run.clear();hit=true;
                    mark(i?pixel(source.points[i-1]):p,p);if(i+1<source.points.size())mark(p,pixel(source.points[i+1]));
                }else if(i>0&&segmentNear(pixel(source.points[i-1]),p)){
                    if(!run.isEmpty())runs.append(run);run={point};hit=true;mark(pixel(source.points[i-1]),p);
                }else run.append(point);
            }
            if(!hit){result.append(source);continue;}
            if(!run.isEmpty())runs.append(run);
            for(const auto &points:runs)result.append(makeStroke(points,source.sourceIndex));
            m_eraseChanges.insert(source.sourceIndex);changed=true;
        }
        if(changed){m_jsonDirty=true;m_strokes=std::move(result);rebuild(dirty.toAlignedRect());}
    }
    QVector<Stroke> m_strokes;
    QImage m_image;
    mutable QString m_json="[]";
    mutable bool m_jsonDirty=false;
    bool m_incrementalCommit=false,m_penActive=false;
    QSet<int> m_eraseChanges;
    int m_eraseOriginalCount=0;
    QPointF m_lastErase;
    bool m_erasing=false,m_eraseHasPoint=false;
};

class NotesImageProvider:public QQuickImageProvider {
public:NotesImageProvider():QQuickImageProvider(QQuickImageProvider::Image){}
 QImage requestImage(const QString &id,QSize *size,const QSize &requested)override{
  auto url=QUrl::fromPercentEncoding(id.section('?',0,0).toUtf8());const auto path=QUrl(url).toLocalFile();
  if(!path.contains("/native-notes/"))return {};
  auto image=NoteBitmap::read(path);const auto paper=QUrlQuery(QUrl("http://notes/"+id)).queryItemValue("paper");if(!image.isNull()&&NotePaper::valid(paper)){QPainter painter(&image);NotePaper::draw(painter,image.size(),paper);}if(size)*size=image.size();if(!image.isNull()&&requested.width()>0&&requested.height()>0)return image.scaled(requested,Qt::KeepAspectRatio,Qt::SmoothTransformation);return image;
 }
};
class PreviewCharacterState:public CharacterState {
    Q_OBJECT
public:explicit PreviewCharacterState(QObject *parent=nullptr):CharacterState("/home/root/.local/share/reDiceablePreview",parent){}
};
class DiceleafPlugin : public QQmlExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void initializeEngine(QQmlEngine *engine,const char *)override{if(!engine->imageProvider("rediceable-notes"))engine->addImageProvider("rediceable-notes",new NotesImageProvider);}
    void registerTypes(const char *uri) override {
        if(QByteArray(uri)=="DiceleafPreview")qmlRegisterType<PreviewCharacterState>(uri, 1, 0, "CharacterState");
        else qmlRegisterType<CharacterState>(uri, 1, 0, "CharacterState");
        qmlRegisterType<NativeNotesStore>(uri,1,0,"NotesStore");
        qmlRegisterType<NativeInkBridge>(uri,1,0,"InkBridge");
        qmlRegisterType<NotesPaper>(uri,1,0,"NotesPaper");

        qmlRegisterType<PenInput>(uri, 1, 0, "PenInput");
        qmlRegisterType<NativeInk>(uri, 1, 0, "NativeInk");
    }
};
#include "plugin.moc"
