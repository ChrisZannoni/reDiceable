#pragma once
#include <QQuickItem>
class NotesPaper:public QQuickItem {
 Q_OBJECT
 Q_PROPERTY(QString pattern READ pattern WRITE setPattern NOTIFY patternChanged)
public:
 explicit NotesPaper(QQuickItem *parent=nullptr):QQuickItem(parent){setFlag(ItemHasContents);setAcceptedMouseButtons(Qt::NoButton);setAcceptTouchEvents(false);}
 QString pattern()const{return m_pattern;}
 void setPattern(const QString &value);
 bool contains(const QPointF &)const override{return false;}
signals:void patternChanged();
protected:QSGNode *updatePaintNode(QSGNode *old,UpdatePaintNodeData *)override;
private:QString m_pattern="blank";
};
