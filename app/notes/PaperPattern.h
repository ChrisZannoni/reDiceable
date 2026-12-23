#pragma once
#include <QImage>
#include <QPainter>
#include <QString>
#include <algorithm>
#include <QtMath>

namespace NotePaper {
inline bool valid(const QString &mode){return mode==QLatin1String("blank")||mode==QLatin1String("ruled")||mode==QLatin1String("wide-ruled")||mode==QLatin1String("graph");}
inline int spacing(const QString &mode,int width){return qMax(8,qRound((mode=="wide-ruled"?72:mode=="graph"?40:48)*width/1404.0));}
inline int shadeAt(int x,int y,const QString &mode,int width){
 if(mode=="blank"||!valid(mode))return 255;
 const int step=spacing(mode,width);
 if(mode=="graph"){
  int tone=255;
  if(x>0&&x%step==0)tone=(x/step)%5==0?180:200;
  if(y>0&&y%step==0)tone=qMin(tone,(y/step)%5==0?180:200);
  return tone;
 }
 if(x==qRound(100*width/1404.0))return 176;
 return y>0&&y%step==0?200:255;
}
// Transparent black gives standard SourceOver the required behavior: rules
// darken white paper while black ink stays black, without custom render nodes.
inline QImage overlay(const QSize &size,const QString &mode){
 if(size.isEmpty())return {};
 QImage image(size,QImage::Format_ARGB32_Premultiplied);image.fill(Qt::transparent);
 if(mode=="blank"||!valid(mode))return image;
 const int step=spacing(mode,size.width()),margin=qRound(100*size.width()/1404.0);const bool graph=mode==QLatin1String("graph");
 for(int y=0;y<size.height();++y){auto row=reinterpret_cast<QRgb*>(image.scanLine(y));
  if(y>0&&y%step==0){
   const int tone=graph&&(y/step)%5==0?180:200;std::fill(row,row+size.width(),qRgba(0,0,0,255-tone));
   if(graph){for(int x=step;x<size.width();x+=step)row[x]=qRgba(0,0,0,255-qMin(tone,(x/step)%5==0?180:200));}
   else if(margin<size.width())row[margin]=qRgba(0,0,0,79);
  }else if(graph){for(int x=step;x<size.width();x+=step)row[x]=qRgba(0,0,0,255-((x/step)%5==0?180:200));}
  else if(margin<size.width())row[margin]=qRgba(0,0,0,79);
 }
 return image;
}
inline void draw(QPainter &painter,const QSize &size,const QString &mode){
 if(mode=="blank"||!valid(mode)||size.isEmpty())return;
 painter.setCompositionMode(QPainter::CompositionMode_SourceOver);painter.drawImage(QPoint(),overlay(size,mode));
}
// Undo the known transparent-black paper tint at rule/grid pixels. Native
// black ink and white eraser areas are exact; antialiased edges round by <=1.
// Page backgrounds are metadata, never baked into the stored ink image.
inline void remove(QImage &image,const QString &mode){
 if(mode=="blank"||!valid(mode))return;
 const int step=spacing(mode,image.width()),margin=qRound(100*image.width()/1404.0);const bool graph=mode==QLatin1String("graph");
 auto clear=[&](QRgb &pixel,int tone){auto untint=[&](int value){return qMin(255,(value*255+tone/2)/tone);};const int r=qRed(pixel),g=qGreen(pixel),b=qBlue(pixel);if(r==g&&g==b){const int v=untint(r);pixel=qRgb(v,v,v);}else pixel=qRgb(untint(r),untint(g),untint(b));};
 for(int y=0;y<image.height();++y){auto row=reinterpret_cast<QRgb*>(image.scanLine(y));
  if(y>0&&y%step==0){
   const int rowTone=graph&&(y/step)%5==0?180:200;
   for(int x=0;x<image.width();++x){int tone=rowTone;if(graph&&x>0&&x%step==0)tone=qMin(tone,(x/step)%5==0?180:200);else if(!graph&&x==margin)tone=176;clear(row[x],tone);}
  }else if(graph){for(int x=step;x<image.width();x+=step)clear(row[x],(x/step)%5==0?180:200);}
  else if(margin<image.width())clear(row[margin],176);
 }

}
}
