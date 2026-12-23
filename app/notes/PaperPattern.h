#pragma once
#include <QImage>
#include <QPainter>
#include <QStringList>
#include <QtMath>

namespace NotePaper {
inline bool valid(const QString &mode){return QStringList{"blank","ruled","wide-ruled","graph"}.contains(mode);}
inline int spacing(const QString &mode,int width){return qMax(8,qRound((mode=="wide-ruled"?72:mode=="graph"?40:48)*width/1404.0));}
inline int shadeAt(int x,int y,const QString &mode,int width){
 if(mode=="blank"||!valid(mode))return 255;
 const int step=spacing(mode,width);
 if(mode=="graph"){
  int tone=255;
  if(x>0&&x%step==0)tone=(x/step)%5==0?196:216;
  if(y>0&&y%step==0)tone=qMin(tone,(y/step)%5==0?196:216);
  return tone;
 }
 if(x==qRound(100*width/1404.0))return 192;
 return y>0&&y%step==0?216:255;
}
inline void draw(QPainter &painter,const QSize &size,const QString &mode){
 if(mode=="blank"||!valid(mode)||size.isEmpty())return;
 painter.setRenderHint(QPainter::Antialiasing,false);
 painter.setCompositionMode(QPainter::CompositionMode_Darken);
 const int step=spacing(mode,size.width());
 for(int y=step;y<size.height();y+=step){const int tone=mode=="graph"&&(y/step)%5==0?196:216;painter.fillRect(0,y,size.width(),1,QColor(tone,tone,tone));}
 if(mode=="graph")for(int x=step;x<size.width();x+=step){const int tone=(x/step)%5==0?196:216;painter.fillRect(x,0,1,size.height(),QColor(tone,tone,tone));}
 else painter.fillRect(qRound(100*size.width()/1404.0),0,1,size.height(),QColor(192,192,192));
}
// Only the known light paper pixels are removed. Native black ink and eraser
// edits remain in the image; page backgrounds are stored as metadata, not ink.
inline void remove(QImage &image,const QString &mode){
 if(mode=="blank"||!valid(mode))return;
 const int step=spacing(mode,image.width()),margin=qRound(100*image.width()/1404.0);
 auto clear=[&](QRgb &pixel,int tone){if(qRed(pixel)>=tone-2&&qGreen(pixel)>=tone-2&&qBlue(pixel)>=tone-2)pixel=qRgb(255,255,255);};
 for(int y=0;y<image.height();++y){auto row=reinterpret_cast<QRgb*>(image.scanLine(y));
  if(y>0&&y%step==0)for(int x=0;x<image.width();++x)clear(row[x],shadeAt(x,y,mode,image.width()));
  else if(mode=="graph"){for(int x=step;x<image.width();x+=step)clear(row[x],(x/step)%5==0?196:216);}
  else if(margin<image.width())clear(row[margin],192);
 }

}
}
