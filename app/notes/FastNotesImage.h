#pragma once
#include <QImage>
#include <QImageReader>
#include <QFile>
#include <QSaveFile>
#include <QtEndian>

namespace NoteBitmap {
// Top-down 32-bit BMP: a small standard header followed by the exact native
// RGB32 pixels. Avoid a 32-to-24-bit conversion on every quick checkpoint.
inline bool write(const QImage &image,const QString &path){
 if(image.format()!=QImage::Format_RGB32||image.bytesPerLine()!=image.width()*4)return false;
 const quint32 bytes=image.width()*image.height()*4;QByteArray header(54,0);header[0]='B';header[1]='M';
 qToLittleEndian<quint32>(54+bytes,header.data()+2);qToLittleEndian<quint32>(54,header.data()+10);qToLittleEndian<quint32>(40,header.data()+14);
 qToLittleEndian<qint32>(image.width(),header.data()+18);qToLittleEndian<qint32>(-image.height(),header.data()+22);qToLittleEndian<quint16>(1,header.data()+26);qToLittleEndian<quint16>(32,header.data()+28);qToLittleEndian<quint32>(bytes,header.data()+34);
 QSaveFile file(path);return file.open(QIODevice::WriteOnly)&&file.write(header)==header.size()&&file.write(reinterpret_cast<const char*>(image.constBits()),bytes)==bytes&&file.commit();
}
inline QSize size(const QString &path){
 QFile file(path);if(!file.open(QIODevice::ReadOnly))return {};auto header=file.read(54);
 if(header.size()==54&&header.startsWith("BM")&&qFromLittleEndian<quint32>(header.constData()+10)==54&&qFromLittleEndian<quint32>(header.constData()+14)==40&&qFromLittleEndian<quint16>(header.constData()+28)==32){const auto w=qFromLittleEndian<qint32>(header.constData()+18),h=qFromLittleEndian<qint32>(header.constData()+22);if(w>0&&w<=1404&&h<0&&h>=-1872&&file.size()==54+qint64(w)*(-h)*4)return {w,-h};}
 file.close();return QImageReader(path).size();
}
inline QImage read(const QString &path){
 QFile file(path);if(!file.open(QIODevice::ReadOnly))return {};auto header=file.read(54);
 if(header.size()==54&&header.startsWith("BM")&&qFromLittleEndian<quint32>(header.constData()+10)==54&&qFromLittleEndian<quint32>(header.constData()+14)==40&&qFromLittleEndian<quint16>(header.constData()+26)==1&&qFromLittleEndian<quint16>(header.constData()+28)==32&&qFromLittleEndian<quint32>(header.constData()+30)==0){
  const auto width=qFromLittleEndian<qint32>(header.constData()+18),height=qFromLittleEndian<qint32>(header.constData()+22);
  if(width>0&&width<=1404&&height<0&&height>=-1872){const auto bytes=qint64(width)*(-height)*4;if(file.size()==54+bytes){QImage image(width,-height,QImage::Format_RGB32);if(!image.isNull()&&file.read(reinterpret_cast<char*>(image.bits()),bytes)==bytes)return image;}}
 }
 file.close();QImageReader reader(path);const auto size=reader.size();if(size.width()<=0||size.height()<=0||size.width()>1404||size.height()>1872)return {};return reader.read();
}
}
