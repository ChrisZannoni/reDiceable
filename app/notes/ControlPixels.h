#pragma once
#include <QImage>
#include <QPainter>

namespace NotePixels {
// Match Image.PreserveAspectFit without creating a Qt Quick layer.
inline QImage fittedBase(const QImage &prior, const QSize &size) {
    QImage base(size, QImage::Format_RGB32);
    base.fill(Qt::white);
    if (!prior.isNull()) {
        const auto fitted = prior.size().scaled(size, Qt::KeepAspectRatio);
        QPainter painter(&base);
        painter.drawImage(QRect(QPoint((size.width()-fitted.width())/2,
                                     (size.height()-fitted.height())/2), fitted), prior);
    }
    return base;
}
inline bool restoreControl(QImage &capture, const QImage &base, const QRect &mask) {
    if (capture.size()!=base.size() || mask.isEmpty() || mask.width()>300 ||
        mask.height()>160 || !capture.rect().contains(mask)) return false;
    QPainter painter(&capture);
    painter.drawImage(mask.topLeft(), base.copy(mask));
    return true;
}
}
