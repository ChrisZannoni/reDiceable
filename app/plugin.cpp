#include <QQmlExtensionPlugin>
#include <qqml.h>
#include "CharacterState.h"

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
public:
    NativeInk(QQuickItem *parent=nullptr) : PenInput(parent) {
        setOpaquePainting(true);
        setFillColor(Qt::white);
        connect(this,&PenInput::penPressed,this,[this](qreal x,qreal y){
            emit writingStarted(); m_strokes.append(QVector<QPointF>{}); append(x,y);
        });
        connect(this,&PenInput::penMoved,this,[this](qreal x,qreal y){append(x,y);});
        connect(this,&PenInput::penReleased,this,[this](){commit();});
        connect(this,&PenInput::eraserMoved,this,[this](qreal x,qreal y){
            if(!m_erasing){emit writingStarted();m_erasing=true;}
            QPointF p(x,y);
            if(m_lastErase.x()<0) erasePoint(p);
            else {
                int steps=qMax(1,int(std::ceil(QLineF(m_lastErase,p).length()/8)));
                for(int i=1;i<=steps;++i)erasePoint(m_lastErase+(p-m_lastErase)*qreal(i)/steps);
            }
            m_lastErase=p;
        });
        connect(this,&PenInput::eraserReleased,this,[this](){
            m_erasing=false;m_lastErase={-1,-1};commit();
        });
    }
    QString strokesJson() const { return m_json; }
    QVariantList paths() const {
        QVariantList result;
        for(const auto &stroke:m_strokes){QVariantList points;for(auto p:stroke)points.append(QVariant(QVariantList{p.x(),p.y()}));result.append(QVariant(points));}
        return result;
    }
    void setStrokesJson(const QString &json) {
        if(json==m_json)return;
        auto doc=QJsonDocument::fromJson(json.toUtf8()); if(!doc.isArray())return;
        m_strokes.clear();
        for(auto value:doc.array()) {QVector<QPointF> stroke;for(auto point:value.toArray()){auto a=point.toArray();if(a.size()>=2)stroke.append({a[0].toDouble(),a[1].toDouble()});}if(!stroke.isEmpty())m_strokes.append(stroke);}
        m_json=json; m_image=QImage(); rebuild();emit pathsChanged();
    }
    Q_INVOKABLE void commit() {
        QJsonArray result;
        for(const auto &stroke:m_strokes){QJsonArray points;for(auto p:stroke)points.append(QJsonArray{p.x(),p.y()});result.append(points);}
        m_json=QString::fromUtf8(QJsonDocument(result).toJson(QJsonDocument::Compact));
        emit pathsChanged();emit strokeCommitted(m_json);
    }
    Q_INVOKABLE void clearInk(){m_strokes.clear();m_image=QImage();rebuild();commit();}
    Q_INVOKABLE void eraseLast(){if(!m_strokes.isEmpty()){m_strokes.removeLast();m_image=QImage();rebuild();commit();}}
    void paint(QPainter *painter) override {
        if(m_image.isNull())return;
        QRect region=painter->hasClipping()?painter->clipBoundingRect().toAlignedRect():m_image.rect();
        painter->drawImage(region,m_image,region);
    }
signals:
    void pathsChanged();
    void writingStarted();
    void strokeCommitted(const QString &json);
protected:
    void geometryChange(const QRectF &now,const QRectF &before) override {
        PenInput::geometryChange(now,before);
        if(now.size()!=before.size()){m_image=QImage();rebuild();}
    }
private:
    QPointF pixel(QPointF p) const {return {p.x()*width(),p.y()*height()};}
    QPen inkPen() const {return QPen(QColor("#171717"),2.6,Qt::SolidLine,Qt::RoundCap,Qt::RoundJoin);}
    void rebuild(QRect dirty=QRect()) {
        if(width()<1||height()<1)return;
        if(m_image.size()!=QSize(qCeil(width()),qCeil(height()))){m_image=QImage(qCeil(width()),qCeil(height()),QImage::Format_RGB32);m_image.fill(Qt::white);dirty=m_image.rect();}
        if(dirty.isNull())dirty=m_image.rect();
        QPainter painter(&m_image);painter.setClipRect(dirty);painter.fillRect(dirty,Qt::white);
        painter.setRenderHint(QPainter::Antialiasing);painter.setPen(inkPen());
        for(const auto &stroke:m_strokes){
            if(stroke.isEmpty())continue;
            QPainterPath path;path.moveTo(pixel(stroke.first()));
            for(int i=1;i<stroke.size();++i)path.lineTo(pixel(stroke[i]));
            if(stroke.size()==1)path.lineTo(pixel(stroke.first())+QPointF(.1,0));
            if(path.boundingRect().adjusted(-3,-3,3,3).intersects(dirty))painter.drawPath(path);
        }
        painter.end();update(dirty);
    }
    void append(qreal x,qreal y) {
        if(m_strokes.isEmpty())return;
        auto &stroke=m_strokes.last();
        QPointF point(qBound(0.,x/qMax(1.,width()),1.),qBound(0.,y/qMax(1.,height()),1.));
        if(stroke.size()>=20000 || (!stroke.isEmpty()&&stroke.last()==point))return;
        QPointF previous=stroke.isEmpty()?point:stroke.last();
        // Initialize the cache before adding the new segment, then rasterize only that segment.
        if(m_image.isNull())rebuild();
        stroke.append(point);
        if(m_image.isNull())return;
        QPainter painter(&m_image);painter.setRenderHint(QPainter::Antialiasing);painter.setPen(inkPen());
        auto a=pixel(previous),b=pixel(point);if(a==b)b+=QPointF(.1,0);
        painter.drawLine(a,b);painter.end();
        update(QRectF(a,b).normalized().adjusted(-4,-4,4,4).toAlignedRect());
    }
    void erasePoint(QPointF eraser) {
        QVector<QVector<QPointF>> result;QRectF dirty;bool changed=false;
        auto near=[&](QPointF a,QPointF b){a=pixel(a);b=pixel(b);auto d=b-a;auto q=eraser-a;auto len=QPointF::dotProduct(d,d);qreal t=qBound(0.,len?QPointF::dotProduct(q,d)/len:0.,1.);return QLineF(eraser,a+t*d).length()<=16.;};
        for(const auto &source:m_strokes){
            QVector<QPointF> run;bool hit=false;
            for(int i=0;i<source.size();++i){auto p=source[i];
                if(near(p,p)){if(!run.isEmpty())result.append(run);run.clear();hit=true;}
                else if(i>0&&near(source[i-1],p)){if(!run.isEmpty())result.append(run);run={p};hit=true;}
                else run.append(p);
            }
            if(!run.isEmpty())result.append(run);
            if(hit){changed=true;for(auto p:source){auto v=pixel(p);dirty=dirty.united(QRectF(v-QPointF(4,4),QSizeF(8,8)));}}
        }
        if(changed){m_strokes=std::move(result);rebuild(dirty.toAlignedRect());}
    }
    QVector<QVector<QPointF>> m_strokes;
    QImage m_image;
    QString m_json="[]";
    QPointF m_lastErase{-1,-1};
    bool m_erasing=false;
};

class DiceleafPlugin : public QQmlExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override {
        qmlRegisterType<CharacterState>(uri, 1, 0, "CharacterState");

        qmlRegisterType<PenInput>(uri, 1, 0, "PenInput");
        qmlRegisterType<NativeInk>(uri, 1, 0, "NativeInk");
    }
};
#include "plugin.moc"
