#include "notes/FramebufferReader.h"
#include "notes/FastNotesImage.h"
#include <QTemporaryDir>
#include <QImageReader>
#include <QCoreApplication>
#include <QTemporaryFile>
#include <QDebug>
#define CHECK(x) do{if(!(x)){qCritical()<<"Reader test"<<__LINE__<<#x;return 1;}}while(0)
int main(int argc,char **argv){QCoreApplication app(argc,argv);LabFrame::Layout layout{4,3,16,8};QString error;
 const QString maps="1000-2000 rw-s 00000000 00:06 1 /dev/fb0\n2000-3000 rw-p 00000000 00:00 0\n";auto buffer=LabFrame::locate(maps,layout,error);CHECK(buffer);CHECK(buffer->start==0x2018);
 CHECK(!LabFrame::locate(maps+maps,layout,error));CHECK(!LabFrame::locate(QString(maps).replace(QString("rw-p"),QString("r--p")),layout,error));
 CHECK(!LabFrame::locate("1000-2000 rw-s 00000000 00:06 1 /dev/fb0\n2000-2020 rw-p 00000000 00:00 0\n",layout,error));
 QTemporaryFile file;CHECK(file.open());CHECK(file.resize(0x3000));QByteArray pixels(48,static_cast<char>(255));for(int i=0;i<12;i++){pixels[i*4]=char(i*3);pixels[i*4+1]=char(i*4);pixels[i*4+2]=char(i*5);pixels[i*4+3]=0;}CHECK(file.seek(buffer->start));CHECK(file.write(pixels)==pixels.size());CHECK(file.flush());
 auto image=LabFrame::crop(file,*buffer,layout,QRect(1,1,2,1),error);CHECK(image.size()==QSize(2,1));CHECK(qRed(image.pixel(0,0))==25);CHECK(qGreen(image.pixel(0,0))==20);CHECK(qBlue(image.pixel(0,0))==15);CHECK(qAlpha(image.pixel(0,0))==255);CHECK(qRed(image.pixel(1,0))==30);
 auto full=LabFrame::crop(file,*buffer,layout,QRect(0,0,4,3),error);CHECK(full.size()==QSize(4,3));CHECK(qRed(full.pixel(3,2))==55);CHECK(qGreen(full.pixel(3,2))==44);CHECK(qBlue(full.pixel(3,2))==33);CHECK(qAlpha(full.pixel(3,2))==255);
 CHECK(LabFrame::crop(file,*buffer,layout,QRect(-1,0,2,2),error).isNull());CHECK(LabFrame::crop(file,*buffer,layout,QRect(3,2,2,2),error).isNull());CHECK(file.resize(buffer->start+20));CHECK(LabFrame::crop(file,*buffer,layout,QRect(0,2,4,1),error).isNull());
 LabFrame::Layout screen;
 const QString fragmented="1000-2000 rw-s 00000000 00:06 1 /dev/fb0\n2000-3000 rw-p 00000000 00:00 0\n3000-4000 r-xp 00000000 00:00 0\n100000-b07000 rw-p 00000000 00:00 0\n";
 auto separate=LabFrame::locate(fragmented,screen,error);CHECK(separate);CHECK(separate->start==0x100008);CHECK(separate->allocation==0x100000);
 CHECK(!LabFrame::locate(fragmented+"c00000-1607000 rw-p 00000000 00:00 0\n",screen,error));
 CHECK(file.resize(0xb07000));CHECK(file.seek(0x100000));QByteArray header(8,0);qToLittleEndian<quint32>(0xa06ffa,header.data()+4);CHECK(file.write(header)==8);CHECK(file.seek(0x100008));CHECK(file.write(pixels)==pixels.size());CHECK(file.flush());CHECK(!LabFrame::crop(file,*separate,screen,QRect(0,0,2,1),error).isNull());
 CHECK(file.seek(0x100004));CHECK(file.write(QByteArray(4,0))==4);CHECK(file.flush());CHECK(LabFrame::crop(file,*separate,screen,QRect(0,0,2,1),error).isNull());
 QTemporaryDir images;CHECK(images.isValid());const auto bitmap=images.path()+"/checkpoint.bmp";QImage drawing(32,64,QImage::Format_RGB32);drawing.fill(Qt::white);drawing.setPixel(3,7,qRgb(0,0,0));drawing.setPixel(4,7,qRgb(99,99,99));CHECK(NoteBitmap::write(drawing,bitmap));CHECK(NoteBitmap::size(bitmap)==drawing.size());CHECK(NoteBitmap::read(bitmap)==drawing);QImageReader standard(bitmap);CHECK(standard.read()==drawing);QFile broken(bitmap);CHECK(broken.open(QIODevice::ReadWrite));CHECK(broken.resize(55));broken.close();CHECK(NoteBitmap::read(bitmap).isNull());
 qInfo()<<"PASS: bounded map detection, ambiguous/unsupported layout rejection, crop geometry, BGRA decoding, forced opacity, truncated-read rejection. No GUI or target process used.";return 0;}
