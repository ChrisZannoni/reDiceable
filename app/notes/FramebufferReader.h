#pragma once
#include <QFile>
#include <QImage>
#include <QRect>
#include <QRegularExpression>
#include <QStringList>
#include <optional>
#include <QtEndian>
#if defined(__ARM_NEON)
#include <arm_neon.h>
#endif

namespace LabFrame {
struct Layout {int width=1404,height=1872;quint64 offset=2629632,padding=8;};
struct Buffer {quint64 start=0,end=0,allocation=0;};
inline std::optional<Buffer> locate(const QString &maps,const Layout &layout,QString &error){
 const auto lines=maps.split('\n',Qt::SkipEmptyParts);bool afterDevice=false,sawDevice=false;std::optional<Buffer> adjacent;QList<Buffer> separate;
 const quint64 bytes=quint64(layout.width)*layout.height*4;
 const quint64 imageMappingBytes=((bytes+8+4095)/4096)*4096;
 const QRegularExpression pattern("^([0-9a-f]+)-([0-9a-f]+)\\s+(\\S+)\\s+\\S+\\s+\\S+\\s+\\S+(?:\\s+(.*))?$");
 for(const auto &line:lines){
  const auto match=pattern.match(line.trimmed());if(!match.hasMatch()){error="Malformed memory mapping";return {};}
  const auto begin=match.captured(1).toULongLong(nullptr,16),end=match.captured(2).toULongLong(nullptr,16);
  const bool anonymous=match.captured(3)=="rw-p"&&match.captured(4).isEmpty();
  if(afterDevice){afterDevice=false;if(anonymous&&end>begin&&layout.offset<=end-begin&&layout.padding<=end-begin-layout.offset&&bytes<=end-begin-layout.offset-layout.padding)adjacent=Buffer{begin+layout.offset+layout.padding,end,0};}
  if(anonymous&&end>begin&&end-begin==imageMappingBytes)separate.append(Buffer{begin+8,end,begin});
  if(match.captured(4)=="/dev/fb0"){if(sawDevice){error="Ambiguous display mapping";return {};}sawDevice=true;afterDevice=true;}
 }
 if(!sawDevice){error="No supported display device mapping found";return {};}
 if(adjacent)return adjacent;
 // Large image allocations can be mapped separately after a UI restart. Do
 // not read across executable/JIT mappings or guess from unrelated pixels.
 // Accept one exact-size anonymous allocation; crop() also validates its
 // mapped-allocation header before reading any pixels.
 if(separate.size()==1)return separate.first();
 error=separate.isEmpty()?"No bounded display image allocation found":"Ambiguous display image allocations";return {};
}
inline QImage crop(QFile &memory,const Buffer &buffer,const Layout &layout,const QRect &rect,QString &error){
 if(rect.isEmpty()||rect.x()<0||rect.y()<0||qint64(rect.x())+rect.width()>layout.width||qint64(rect.y())+rect.height()>layout.height){error="Invalid scratch crop";return {};}
 if(buffer.allocation){
  if(!memory.seek(qint64(buffer.allocation))){error="Image allocation header is unreadable";return {};}
  const auto header=memory.read(8);if(header.size()!=8){error="Image allocation header is incomplete";return {};}
  const auto previous=qFromLittleEndian<quint32>(header.constData()),tag=qFromLittleEndian<quint32>(header.constData()+4);const auto size=quint64(tag&~quint32(7));
  if(previous!=0||(tag&7)!=2||(size!=buffer.end-buffer.allocation&&size!=buffer.end-buffer.allocation-8)){error="Display image allocation changed";return {};}
 }
 QImage image(rect.size(),QImage::Format_RGB32);if(image.isNull()){error="Image allocation failed";return {};}
 const quint64 address=buffer.start+(quint64(rect.y())*layout.width+rect.x())*4;
 const quint64 span=(quint64(rect.height()-1)*layout.width+rect.width())*4;
 if(address>buffer.end||span>buffer.end-address||!memory.seek(qint64(address))){error="Pixel read exceeded the validated mapping";return {};}
 // One bounded read instead of thousands of per-row /proc reads. Pixel
 // conversion only forces opacity; native BGRA already has QRgb byte order.
 if(rect.x()==0&&rect.width()==layout.width){
  if(memory.read(reinterpret_cast<char*>(image.bits()),qint64(span))!=qint64(span)){error="Incomplete read-only pixel read";return {};}
  for(int y=0;y<rect.height();++y){auto row=reinterpret_cast<QRgb*>(image.scanLine(y));int x=0;
#if defined(__ARM_NEON) && Q_BYTE_ORDER == Q_LITTLE_ENDIAN
   const auto opaque=vdupq_n_u32(0xff000000u);for(;x+4<=rect.width();x+=4)vst1q_u32(row+x,vorrq_u32(vld1q_u32(row+x),opaque));
#endif
   for(;x<rect.width();++x)row[x]=qFromLittleEndian<quint32>(row[x])|0xff000000u;
  }
 }else{
  const auto pixels=memory.read(qint64(span));if(quint64(pixels.size())!=span){error="Incomplete read-only pixel read";return {};}
  for(int y=0;y<rect.height();++y){auto source=pixels.constData()+qint64(y)*layout.width*4;auto row=reinterpret_cast<QRgb*>(image.scanLine(y));for(int x=0;x<rect.width();++x)row[x]=qFromLittleEndian<quint32>(source+4*x)|0xff000000u;}
 }

 return image;
}
}
