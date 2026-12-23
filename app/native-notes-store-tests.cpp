#include "NativeNotesStore.h"
#include "notes/ControlPixels.h"
#include "notes/FastNotesImage.h"
#include "notes/PaperPattern.h"
#include <QCoreApplication>
#include <QTemporaryDir>
#include <QFile>
#include <QDir>
#include <QJsonDocument>
#include <QSignalSpy>
#include <QImage>
#include <QPainter>
#include <QThread>
#include <QUrl>
#include <QDebug>
#include <QTest>
#include <QSaveFile>
#include <QElapsedTimer>
#include <iostream>
#include <cstdio>
#define CHECK(x) do{if(!(x)){qCritical()<<"Native notes test"<<__LINE__<<#x;return 1;}}while(0)
static QByteArray read(const QString &path){QFile file(path);return file.open(QIODevice::ReadOnly)?file.readAll():QByteArray();}
static bool sameInk(const QImage &a,const QImage &b){
 if(a.size()!=b.size())return false;
 for(int y=0;y<a.height();++y){auto aa=reinterpret_cast<const QRgb*>(a.constScanLine(y)),bb=reinterpret_cast<const QRgb*>(b.constScanLine(y));for(int x=0;x<a.width();++x){int expected=qGray(bb[x]),actual=qGray(aa[x]);if(expected==0||expected==255){if(actual!=expected)return false;}else if(qAbs(actual-expected)>1)return false;}}
 return true;
}
int main(int argc,char **argv){QCoreApplication app(argc,argv);
 auto reply=[](QJsonObject value){auto bytes=QJsonDocument(value).toJson(QJsonDocument::Compact);fwrite(bytes.constData(),1,bytes.size(),stdout);fputc('\n',stdout);fflush(stdout);};
 if(argc==2&&QString::fromLocal8Bit(argv[1])=="--serve"){
  if(qEnvironmentVariableIsSet("LD_PRELOAD")||qEnvironmentVariableIsSet("XOVI_ROOT"))return 7;reply({{"ready",true}});std::string line;
  while(std::getline(std::cin,line)){auto request=QJsonDocument::fromJson(QByteArray::fromStdString(line)).object();auto folder=request["notesRoot"].toString(request["root"].toString());if(QFile::exists(folder+"/.fixture-hang"))QThread::msleep(15000);QThread::msleep(30);
   if(QFile::exists(folder+"/.fixture-fail")){reply({{"ok",false},{"error","Fixture capture failed"}});continue;}
   auto rect=request["rect"].toArray();QImage image(rect[2].toInt(),rect[3].toInt(),QImage::Format_RGB32);image.fill(Qt::white);{QPainter painter(&image);painter.fillRect(20,40,160,8,Qt::black);painter.fillRect(90,35,20,20,Qt::white);if(QFile::exists(folder+"/.fixture-erase-saved"))painter.fillRect(130,35,35,20,Qt::white);}
   reply({{"ok",image.save(request["output"].toString(),"BMP")},{"snapshotMs",30}});
  }return 0;
 }
 if(argc==5&&QString::fromLocal8Bit(argv[1])=="--encode"){
  if(qEnvironmentVariableIsSet("LD_PRELOAD")||qEnvironmentVariableIsSet("XOVI_ROOT"))return 7;
  auto delay=qEnvironmentVariableIntValue("NOTES_FIXTURE_ENCODE_DELAY_MS");QThread::msleep(delay>0?delay:180);const auto folder=QString::fromLocal8Bit(argv[2]);if(QFile::exists(folder+"/.fixture-encode-fail")){reply({{"ok",false}});return 1;}
  QImage image(QString::fromLocal8Bit(argv[3]));const auto final=QString::fromLocal8Bit(argv[4]);bool ok=!image.isNull()&&image.save(final,"PNG")&&image.scaled(200,220,Qt::KeepAspectRatio).save(final+".thumb.png","PNG");reply({{"ok",ok},{"encodeMs",delay>0?delay:180}});return ok?0:1;
 }
 if(argc==2){
  QTemporaryDir area;CHECK(area.isValid());NativeNotesStore live;live.setRootDirectory(area.path()+"/native-notes");live.setCaptureProgram(QString::fromLocal8Bit(argv[1]));CHECK(live.openCharacter("pipeline-check"));CHECK(!live.createSession("Read-only pipeline check").isEmpty());QTest::qWait(1500);QSignalSpy ready(&live,&NativeNotesStore::checkpointFinished),finished(&live,&NativeNotesStore::saveFinished);live.markDirty();QElapsedTimer elapsed;elapsed.start();CHECK(live.checkpoint({0,256,1404,1616},{12,268,132,64}));CHECK(ready.wait(5000));CHECK(ready.last()[0].toBool());qInfo()<<"Real checkpoint including index"<<elapsed.elapsed()<<"ms";CHECK(!live.busy());CHECK(!live.saving());const auto raw=QUrl(live.imageUrl()).toLocalFile();CHECK(raw.endsWith(".bmp"));auto expected=NoteBitmap::read(raw);CHECK(expected.size()==QSize(1404,1616));live.persistPending();CHECK(live.saving());CHECK(live.addPage());CHECK(live.selectPage(0));CHECK(finished.wait(10000));CHECK(finished.last()[0].toBool());CHECK(!live.saving());QImage saved(QUrl(live.imageUrl()).toLocalFile());CHECK(saved==expected);qInfo()<<"PASS: actual helper handshake, fast BMP checkpoint, native-pixel fidelity, page navigation during real background PNG save.";return 0;
 }
 // Paper is reconstructed independently after opaque-white eraser edits.
 for(const auto &mode:{QString("blank"),QString("ruled"),QString("wide-ruled"),QString("graph")}){
  QImage ink(1404,400,QImage::Format_RGB32);ink.fill(Qt::white);{QPainter p(&ink);p.fillRect(70,35,360,75,Qt::black);p.fillRect(250,140,100,25,QColor(100,100,100));}
  // Qt recomposites the ink layer then the cached paper layer; it does not
  // paint the paper repeatedly onto an already flattened display image.
  {QPainter p(&ink);p.fillRect(85,42,100,48,Qt::white);}
  auto displayed=ink;{QPainter p(&displayed);NotePaper::draw(p,displayed.size(),mode);}
  NotePaper::remove(displayed,mode);CHECK(sameInk(displayed,ink));
  for(const auto &next:{QString("blank"),QString("ruled"),QString("wide-ruled"),QString("graph")}){auto changed=displayed;{QPainter p(&changed);NotePaper::draw(p,changed.size(),next);}NotePaper::remove(changed,next);CHECK(sameInk(changed,displayed));}
 }
 // Paper tint removal preserves black/white exactly and grayscale edges to
 // the nearest representable value when the native framebuffer is 8-bit.
 for(const auto &mode:{QString("ruled"),QString("wide-ruled"),QString("graph")}){
  QImage ramp(256,100,QImage::Format_RGB32);for(int y=0;y<ramp.height();++y)for(int x=0;x<256;++x)ramp.setPixel(x,y,qRgb(x,x,x));
  auto restored=ramp;{QPainter p(&restored);NotePaper::draw(p,restored.size(),mode);}NotePaper::remove(restored,mode);
  for(int y=0;y<ramp.height();++y)for(int x=0;x<256;++x)CHECK(qAbs(qGray(restored.pixel(x,y))-x)<=1);
 }
 // Defaults apply to new pages/session first pages, never retroactively.
 {QTemporaryDir defaults;NativeNotesStore n;n.setRootDirectory(defaults.path()+"/native-notes");CHECK(n.openCharacter("default-paper"));n.setDefaultBackground("graph");CHECK(!n.createSession("Graph first page").isEmpty());CHECK(n.pageBackground()=="graph");n.setDefaultBackground("ruled");CHECK(n.pageBackground()=="graph");CHECK(n.addPage());CHECK(n.pageBackground()=="ruled");CHECK(n.selectPage(0));CHECK(n.pageBackground()=="graph");CHECK(n.setPageBackground("wide-ruled"));n.setDefaultBackground("blank");CHECK(n.pageBackground()=="wide-ruled");CHECK(!n.createSession("Blank first page").isEmpty());CHECK(n.pageBackground()=="blank");n.setDefaultBackground("graph");CHECK(n.deletePage());CHECK(n.pageBackground()=="graph");NativeNotesStore reopened;reopened.setRootDirectory(defaults.path()+"/native-notes");CHECK(reopened.openCharacter("default-paper"));CHECK(reopened.pageBackground()=="graph");}
 QImage prior(400,400,QImage::Format_RGB32);prior.fill(Qt::white);{QPainter painter(&prior);painter.fillRect(20,20,140,80,Qt::black);}
 const auto base=NotePixels::fittedBase(prior,{400,600});CHECK(qGray(base.pixel(40,140))==0);CHECK(qGray(base.pixel(40,40))==255);
 QImage capture=base;{QPainter painter(&capture);painter.fillRect(10,110,180,90,Qt::gray);painter.fillRect(220,300,40,40,Qt::black);}
 CHECK(NotePixels::restoreControl(capture,base,{10,110,180,90}));CHECK(capture.copy(10,110,180,90)==base.copy(10,110,180,90));CHECK(qGray(capture.pixel(230,310))==0);CHECK(!NotePixels::restoreControl(capture,base,{-1,0,20,20}));CHECK(!NotePixels::restoreControl(capture,base,{0,0,301,20}));
 QTemporaryDir temp;CHECK(temp.isValid());const auto root=temp.path()+"/native-notes";NativeNotesStore notes;notes.setRootDirectory(root);notes.setCaptureProgram(app.applicationFilePath());CHECK(notes.openCharacter("character-a"));CHECK(notes.sessions().isEmpty());CHECK(notes.penThickness()==2);CHECK(!notes.openCharacter("../bad"));CHECK(notes.createSession("First / session").size()>0);const auto first=notes.currentSessionId();const auto firstPage=notes.currentPageId();CHECK(notes.pageBackground()=="blank");CHECK(notes.setPageBackground("ruled"));CHECK(!notes.setPageBackground("invalid"));CHECK(notes.pageBackground()=="ruled");CHECK(notes.pageCount()==1);CHECK(notes.imageUrl().isEmpty());CHECK(notes.setPenThickness(5));CHECK(!notes.setPenThickness(4));CHECK(!notes.renameSession(first,QString(121,'x')));
 notes.markDirty();CHECK(notes.dirty());CHECK(!notes.addPage());CHECK(!notes.createSession("blocked").size());CHECK(!notes.deleteSessions({first}));
 const auto previousPreload=qgetenv("LD_PRELOAD"),previousXovi=qgetenv("XOVI_ROOT");qputenv("LD_PRELOAD","/tmp/must-not-be-loaded.so");qputenv("XOVI_ROOT","/tmp/must-not-be-inherited");QSignalSpy saved(&notes,&NativeNotesStore::saveFinished);const QRectF crop(0,256,1404,1616);CHECK(notes.save(crop,QRectF(12,268,132,64)));CHECK(notes.busy());CHECK(saved.wait(5000));CHECK(saved.last()[0].toBool());CHECK(!notes.dirty());if(previousPreload.isNull())qunsetenv("LD_PRELOAD");else qputenv("LD_PRELOAD",previousPreload);if(previousXovi.isNull())qunsetenv("XOVI_ROOT");else qputenv("XOVI_ROOT",previousXovi);const auto firstPath=QUrl(notes.imageUrl()).toLocalFile();CHECK(!firstPath.isEmpty());QImage restored(firstPath);CHECK(qGray(restored.pixel(40,43))<20);CHECK(qGray(restored.pixel(100,43))>240);CHECK(QFile::exists(firstPath+".thumb.png"));auto savedInk=read(firstPath);CHECK(notes.setPageBackground("graph"));CHECK(read(firstPath)==savedInk);CHECK(notes.setPageBackground("ruled"));CHECK(read(firstPath)==savedInk);
 notes.markDirty();CHECK(notes.save(crop));notes.markDirty();CHECK(saved.wait(5000));CHECK(notes.dirty());CHECK(notes.save(crop));CHECK(saved.wait(5000));CHECK(!notes.dirty());
 const auto previous=read(firstPath);{QFile flag(root+"/.fixture-fail");CHECK(flag.open(QIODevice::WriteOnly));}notes.markDirty();CHECK(notes.save(crop));CHECK(saved.wait(5000));CHECK(!saved.last()[0].toBool());CHECK(notes.dirty());CHECK(read(firstPath)==previous);CHECK(QFile::remove(root+"/.fixture-fail"));CHECK(notes.save(crop));CHECK(saved.wait(5000));CHECK(!notes.dirty());
 notes.markDirty();CHECK(notes.save(crop));notes.cancelSave();CHECK(saved.wait(5000));CHECK(!saved.last()[0].toBool());CHECK(notes.dirty());CHECK(read(firstPath)==previous);CHECK(notes.save(crop));CHECK(saved.wait(5000));CHECK(!notes.dirty());
 {QFile flag(root+"/.fixture-hang");CHECK(flag.open(QIODevice::WriteOnly));}notes.markDirty();CHECK(notes.save(crop));CHECK(saved.wait(10000));CHECK(!saved.last()[0].toBool());CHECK(!notes.busy());CHECK(notes.dirty());CHECK(notes.error().contains("too long"));CHECK(read(firstPath)==previous);CHECK(QFile::remove(root+"/.fixture-hang"));CHECK(notes.save(crop));CHECK(saved.wait(5000));CHECK(!notes.dirty());
 QSignalSpy checkpointed(&notes,&NativeNotesStore::checkpointFinished);notes.markDirty();CHECK(notes.checkpoint(crop));CHECK(checkpointed.wait(3000));CHECK(checkpointed.last()[0].toBool());CHECK(!notes.busy());CHECK(!notes.saving());CHECK(!notes.dirty());CHECK(notes.imageUrl().endsWith(".bmp"));const auto recovery=QUrl(notes.imageUrl()).toLocalFile();CHECK(QFile::exists(recovery));
 CHECK(notes.addPage());CHECK(notes.selectPage(0));CHECK(QUrl(notes.imageUrl()).toLocalFile()==recovery);qputenv("NOTES_FIXTURE_ENCODE_DELAY_MS","1200");notes.persistPending();CHECK(notes.saving());CHECK(!notes.busy());CHECK(notes.selectPage(1));CHECK(notes.selectPage(0));CHECK(saved.wait(5000));CHECK(!notes.saving());CHECK(!notes.imageUrl().endsWith(".bmp"));qunsetenv("NOTES_FIXTURE_ENCODE_DELAY_MS");CHECK(notes.selectPage(1));CHECK(notes.deletePage());CHECK(notes.selectPage(0));
 notes.markDirty();CHECK(notes.checkpoint(crop));CHECK(checkpointed.wait(3000));const auto retryImage=QUrl(notes.imageUrl()).toLocalFile();{QFile flag(root+"/.fixture-encode-fail");CHECK(flag.open(QIODevice::WriteOnly));}notes.persistPending();CHECK(saved.wait(5000));CHECK(!saved.last()[0].toBool());CHECK(!notes.busy());CHECK(QFile::exists(retryImage));CHECK(notes.imageUrl().endsWith(".bmp"));CHECK(QFile::remove(root+"/.fixture-encode-fail"));notes.persistPending();CHECK(saved.wait(5000));CHECK(saved.last()[0].toBool());CHECK(!notes.imageUrl().endsWith(".bmp"));
 CHECK(notes.addPage());CHECK(notes.pageCount()==2);CHECK(notes.pageIndex()==1);CHECK(notes.addPage());CHECK(notes.pageCount()==3);CHECK(notes.pageIndex()==2);const auto thirdPage=notes.currentPageId();
 {NativeNotesStore reopened;reopened.setRootDirectory(root);CHECK(reopened.openCharacter("character-a"));CHECK(reopened.currentSessionId()==first);CHECK(reopened.currentPageId()==thirdPage);CHECK(reopened.penThickness()==5);CHECK(reopened.pageIndex()==2);CHECK(reopened.pageBackground()=="blank");CHECK(reopened.selectPage(0));CHECK(reopened.pageBackground()=="ruled");}
 CHECK(notes.deletePage());CHECK(notes.pageCount()==2);CHECK(notes.pageIndex()==1);CHECK(notes.deletePage());CHECK(notes.pageCount()==1);CHECK(notes.selectPage(0));CHECK(notes.currentPageId()==firstPage);CHECK(notes.deletePage());CHECK(notes.pageCount()==1);CHECK(notes.currentPageId()!=firstPage);CHECK(notes.imageUrl().isEmpty());
 const auto second=notes.createSession("Second");CHECK(!second.isEmpty());CHECK(notes.sessions().size()==2);notes.search("fIrSt");CHECK(notes.sessions().size()==1);notes.search("");CHECK(notes.selectSession(first));CHECK(notes.renameSession(first,"Renamed"));CHECK(notes.currentName()=="Renamed");CHECK(!notes.deleteSessions({"not-a-session"}));CHECK(notes.sessions().size()==2);
 // Failed metadata commit rolls back the private deletion moves.
 const auto index=root+"/character-a/index.json";CHECK(QFile::rename(index,index+".backup"));CHECK(QDir().mkdir(index));CHECK(!notes.deleteSessions({first,second}));CHECK(notes.sessions().size()==2);CHECK(QFileInfo::exists(root+"/character-a/sessions/"+first));CHECK(QFileInfo::exists(root+"/character-a/sessions/"+second));CHECK(QDir().rmdir(index));CHECK(QFile::rename(index+".backup",index));
 CHECK(notes.selectSession(first));CHECK(notes.selectPage(0));CHECK(notes.pageBackground()=="blank");CHECK(notes.setPageBackground("ruled"));CHECK(notes.addPage());CHECK(notes.pageBackground()=="blank");CHECK(notes.setPageBackground("graph"));CHECK(notes.selectPage(0));CHECK(notes.pageBackground()=="ruled");CHECK(notes.setPageBackground("wide-ruled"));CHECK(notes.setPageBackground("blank"));
 CHECK(notes.deleteSessions({first,second}));CHECK(notes.sessions().isEmpty());CHECK(!notes.hasSession());CHECK(notes.openCharacter("character-b"));CHECK(notes.sessions().isEmpty());CHECK(!notes.createSession("Other character").isEmpty());CHECK(notes.openCharacter("character-a"));CHECK(notes.sessions().isEmpty());
 const auto bad=root+"/character-b/index.json";QFile corrupt(bad);CHECK(corrupt.open(QIODevice::WriteOnly));CHECK(corrupt.write("broken")==6);corrupt.close();NativeNotesStore failed;failed.setRootDirectory(root);CHECK(!failed.openCharacter("character-b"));CHECK(failed.createSession("must not overwrite").isEmpty());CHECK(read(bad)=="broken");
 QTemporaryDir restartArea;CHECK(restartArea.isValid());const auto restartRoot=restartArea.path()+"/native-notes";
 {NativeNotesStore writer;writer.setRootDirectory(restartRoot);writer.setCaptureProgram(app.applicationFilePath());CHECK(writer.openCharacter("restart"));CHECK(!writer.createSession("Recovery").isEmpty());writer.markDirty();QSignalSpy staged(&writer,&NativeNotesStore::checkpointFinished),encoded(&writer,&NativeNotesStore::saveFinished);CHECK(writer.checkpoint(crop));CHECK(staged.wait(3000));{QFile flag(restartRoot+"/.fixture-encode-fail");CHECK(flag.open(QIODevice::WriteOnly));}writer.persistPending();CHECK(encoded.wait(5000));CHECK(!encoded.last()[0].toBool());CHECK(writer.imageUrl().endsWith(".bmp"));}
 CHECK(QFile::remove(restartRoot+"/.fixture-encode-fail"));{NativeNotesStore reopened;reopened.setRootDirectory(restartRoot);reopened.setCaptureProgram(app.applicationFilePath());QSignalSpy encoded(&reopened,&NativeNotesStore::saveFinished);CHECK(reopened.openCharacter("restart"));CHECK(reopened.imageUrl().endsWith(".bmp"));CHECK(encoded.wait(5000));CHECK(encoded.last()[0].toBool());CHECK(!reopened.imageUrl().endsWith(".bmp"));}
 qInfo()<<"PASS: background encoding, restart recovery, sessions, last session/page, thumbnails, erased pixels, search, thickness, save revisions, failed-save preservation, transactional bulk deletion, last-page deletion, character isolation and corrupt-index protection.";return 0;
}
