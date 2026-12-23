#include "NotesPaper.h"
#include "notes/PaperPattern.h"
#include <QQuickWindow>
#include <QSGRenderNode>
#include <QSGRendererInterface>
#include <QPainter>
#include <QMatrix4x4>
namespace {
class PaperNode:public QSGRenderNode {
public:
 QQuickWindow *window=nullptr;QSize size;QString mode;
 RenderingFlags flags()const override{return BoundedRectRendering;}
 QRectF rect()const override{return {QPointF(),QSizeF(size)};}
 void render(const RenderState *state)override{
  if(!window||mode=="blank")return;
  auto painter=static_cast<QPainter*>(window->rendererInterface()->getResource(window,QSGRendererInterface::PainterResource));if(!painter)return;
  painter->save();
  if(state->clipRegion())painter->setClipRegion(*state->clipRegion(),Qt::IntersectClip);
  if(matrix())painter->setWorldTransform(matrix()->toTransform());
  painter->setClipRect(rect(),Qt::IntersectClip);painter->setOpacity(inheritedOpacity());NotePaper::draw(*painter,size,mode);painter->restore();
 }
};
}
void NotesPaper::setPattern(const QString &value){if(!NotePaper::valid(value)||value==m_pattern)return;m_pattern=value;emit patternChanged();update();}
QSGNode *NotesPaper::updatePaintNode(QSGNode *old,UpdatePaintNodeData *){
 auto node=static_cast<PaperNode*>(old);if(!node)node=new PaperNode;
 node->window=window();node->size=QSize(qRound(width()),qRound(height()));node->mode=m_pattern;node->markDirty(QSGNode::DirtyMaterial);return node;
}
