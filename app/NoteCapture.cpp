#include "notes/FramebufferReader.h"
#include "notes/ControlPixels.h"
#include "notes/PaperPattern.h"
#include "notes/FastNotesImage.h"
#include "notes/SnapshotPaths.h"
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QSaveFile>
#include <QFileInfo>
#include <QImageReader>
#include <QImageWriter>
#include <QElapsedTimer>
#include <QDebug>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <sys/resource.h>

namespace {
bool verifyFirmware(QString &error){
 QFile executable("/usr/bin/xochitl");if(!executable.open(QIODevice::ReadOnly)){error="Cannot verify firmware";return false;}
 QCryptographicHash hash(QCryptographicHash::Sha256);hash.addData(&executable);
 if(hash.result().toHex()!="dec257e07b443685a612a058119a88ede6dcba5365b81e265180785851ada6cc"){error="Unsupported firmware: no pixels read";return false;}return true;
}
bool underRoot(const QString &root,const QString &path){
 const auto canonical=QFileInfo(root).canonicalFilePath(),parent=QFileInfo(QFileInfo(path).absolutePath()).canonicalFilePath();
 return !canonical.isEmpty()&&QFileInfo(canonical).fileName()=="native-notes"&&parent.startsWith(canonical+"/");
}
bool boundedImage(QImageReader &reader){auto size=reader.size();return !size.isEmpty()&&size.width()<=1404&&size.height()<=1872&&qint64(size.width())*size.height()<=2628288;}
bool writeImage(const QImage &image,const QString &path,const char *format){
 QSaveFile output(path);if(!output.open(QIODevice::WriteOnly))return false;QImageWriter writer(&output,format);if(QByteArray(format)=="PNG")writer.setCompression(1);return writer.write(image)&&output.commit();
}
bool encode(const QString &root,const QString &raw,const QString &final,QString &error){
 if((!underRoot(root,raw)&&!NoteSnapshots::rawFor(root,raw,final))||!underRoot(root,final)||!QRegularExpression("^[a-f0-9-]+\\.bmp$").match(QFileInfo(raw).fileName()).hasMatch()||!QRegularExpression("^[a-f0-9-]+\\.png$").match(QFileInfo(final).fileName()).hasMatch()){error="Invalid notes save path";return false;}
 auto image=NoteBitmap::read(raw);if(image.isNull()){error="Could not read the notes snapshot";return false;}
 if(!writeImage(image,final,"PNG")){error="Could not save notes; the recovery snapshot was kept";return false;}
 if(!writeImage(image.scaled(360,440,Qt::KeepAspectRatio,Qt::SmoothTransformation),final+".thumb.png","PNG")){error="Could not save the notes thumbnail";return false;}return true;
}
QImage capture(const QString &root,const QRect &rect,const QJsonArray &masks,const QString &priorPath,QString &error,QJsonObject &result,const QString &temporaryRoot=QString(),const QString &paperMode="blank"){
 QElapsedTimer phases;phases.start();
 if(rect.width()<64||rect.height()<64||rect.x()<0||rect.y()<0||rect.right()>=1404||rect.bottom()>=1872){error="Unsupported notes crop";return {};}
 QString pid;for(const auto &name:QDir("/proc").entryList(QDir::Dirs|QDir::NoDotAndDotDot)){bool numeric=false;name.toInt(&numeric);if(!numeric)continue;QFile comm("/proc/"+name+"/comm");if(comm.open(QIODevice::ReadOnly)&&comm.readAll().trimmed()=="xochitl"){if(!pid.isEmpty()){error="Ambiguous Xochitl process";return {};}pid=name;}}
 if(pid.isEmpty()){error="Xochitl is not running";return {};}QFile mapsFile("/proc/"+pid+"/maps");if(!mapsFile.open(QIODevice::ReadOnly)){error="Cannot read display mapping metadata";return {};}
 LabFrame::Layout layout;const auto buffer=LabFrame::locate(QString::fromUtf8(mapsFile.readAll()),layout,error);if(!buffer)return {};const auto locateMs=phases.elapsed();
 // Read only: no UI/renderer calls, process suspension, device ioctls or writes.
 QFile memory("/proc/"+pid+"/mem");if(!memory.open(QIODevice::ReadOnly)){error="Cannot open display memory read-only";return {};}
 auto image=LabFrame::crop(memory,*buffer,layout,rect,error);if(image.isNull())return {};const auto second=LabFrame::crop(memory,*buffer,layout,rect,error);if(second.isNull())return {};if(std::memcmp(image.constBits(),second.constBits(),size_t(image.sizeInBytes()))!=0){error="The display changed during capture; please try again";return {};}
 const auto pixelsMs=phases.elapsed()-locateMs;
 QFile mapsAgain("/proc/"+pid+"/maps");if(!mapsAgain.open(QIODevice::ReadOnly)){error="Display process exited";return {};}
 auto checked=LabFrame::locate(QString::fromUtf8(mapsAgain.readAll()),layout,error);if(!checked||checked->start!=buffer->start||checked->end!=buffer->end){error="Display mapping changed; no snapshot saved";return {};}
 const auto recheckMs=phases.elapsed()-locateMs-pixelsMs;
 if(masks.size()>2){error="Too many notes control masks";return {};}
 NotePaper::remove(image,paperMode);
 QImage base;
 for(const auto &value:masks){auto parts=value.toArray();if(parts.size()!=4){error="Invalid notes control mask";return {};}QRect mask(parts[0].toInt(),parts[1].toInt(),parts[2].toInt(),parts[3].toInt());
  if(mask.isEmpty()||mask.width()>300||mask.height()>160||!image.rect().contains(mask)){error="Unsupported notes control mask";return {};}
  if(base.isNull()){base=NotePixels::fittedBase({},image.size());if(!priorPath.isEmpty()&&QFile::exists(priorPath)){if(!underRoot(root,priorPath)&&!underRoot(temporaryRoot,priorPath)){error="Invalid prior notes image path";return {};}auto prior=NoteBitmap::read(priorPath);if(prior.isNull()){error="Previous notes image could not be read";return {};}base=NotePixels::fittedBase(prior,image.size());}}
  if(!NotePixels::restoreControl(image,base,mask)){error="Could not restore covered notes pixels";return {};}
 }
 result={{"pid",pid},{"firmwareMatches",true},{"mappingValidated",true},{"readOnly",true},{"uiModified",false},{"cropWidth",image.width()},{"cropHeight",image.height()},{"locateMs",locateMs},{"pixelsMs",pixelsMs},{"recheckMs",recheckMs},{"maskMs",phases.elapsed()-locateMs-pixelsMs-recheckMs}};return image;
}
void reply(QJsonObject value){const auto bytes=QJsonDocument(value).toJson(QJsonDocument::Compact);fwrite(bytes.constData(),1,bytes.size(),stdout);fputc('\n',stdout);fflush(stdout);}
}
int main(int argc,char **argv){
 QCoreApplication app(argc,argv);const auto args=app.arguments();QString error;if(args.size()==2&&args[1]=="--serve")setpriority(PRIO_PROCESS,0,5);
 if(args.size()==5&&args[1]=="--encode"){
  setpriority(PRIO_PROCESS,0,10);QElapsedTimer timer;timer.start();bool ok=encode(args[2],args[3],args[4],error);reply({{"ok",ok},{"error",error},{"encodeMs",timer.elapsed()}});return ok?0:1;
 }
 if(!verifyFirmware(error)){qCritical().noquote()<<error;return 1;}
 if(args.size()==2&&args[1]=="--serve"){
  // A warm independent process verifies firmware once, then copies bounded
  // pixels to recovery BMPs. PNG/thumbnail encoding happens in other workers.
  reply({{"ready",true}});std::string line;
  while(std::getline(std::cin,line)){
   QElapsedTimer timer;timer.start();QJsonParseError parse;auto doc=QJsonDocument::fromJson(QByteArray::fromStdString(line),&parse);auto request=doc.object();if(parse.error!=QJsonParseError::NoError||!doc.isObject()){reply({{"ok",false},{"error","Invalid snapshot request"}});continue;}
   const auto root=request["root"].toString(),output=request["output"].toString();error.clear();
   const auto notesRoot=request["notesRoot"].toString(),character=request["character"].toString();
   if(!notesRoot.isEmpty()){const auto canonical=QFileInfo(notesRoot).canonicalFilePath();if(QFileInfo(canonical).fileName()!="native-notes"||!QRegularExpression("^[A-Za-z0-9_-]{1,80}$").match(character).hasMatch()||root!=NoteSnapshots::root(canonical+"/"+character)){reply({{"ok",false},{"error","Invalid notes snapshot namespace"}});continue;}}
   if(!underRoot(root,output)||!QRegularExpression("^[a-f0-9-]+\\.bmp$").match(QFileInfo(output).fileName()).hasMatch()){reply({{"ok",false},{"error","Invalid snapshot output path"}});continue;}
   auto geometry=request["rect"].toArray();QRect rect;if(geometry.size()==4)rect=QRect(geometry[0].toInt(),geometry[1].toInt(),geometry[2].toInt(),geometry[3].toInt());QJsonObject result;
   auto image=capture(notesRoot.isEmpty()?root:notesRoot,rect,request["masks"].toArray(),request["base"].toString(),error,result,root,request["paper"].toString("blank"));result["readMs"]=timer.elapsed();bool ok=!image.isNull();if(ok&&!NoteBitmap::write(image,output)){error="Could not write the notes recovery snapshot";ok=false;}
   result["ok"]=ok;result["error"]=error;result["snapshotMs"]=timer.elapsed();reply(result);
  }
  return 0;
 }
 // Keep the original read-only diagnostic command available for recovery.
 if(args.size()!=8){qCritical()<<"Invalid notes capture request";return 1;}
 const auto root=args[1],output=args[2];if(!underRoot(root,output)||!QRegularExpression("^[a-f0-9-]+\\.png\\.pending\\.png$").match(QFileInfo(output).fileName()).hasMatch())return 1;
 QJsonArray masks;for(const auto &text:args[7].split(';',Qt::SkipEmptyParts)){QJsonArray mask;for(const auto &part:text.split(','))mask.append(part.toInt());masks.append(mask);}QJsonObject result;QElapsedTimer timer;timer.start();
 auto image=capture(root,QRect(args[3].toInt(),args[4].toInt(),args[5].toInt(),args[6].toInt()),masks,output.chopped(QString(".pending.png").size()),error,result);
 bool ok=!image.isNull()&&writeImage(image,output,"PNG")&&writeImage(image.scaled(360,440,Qt::KeepAspectRatio,Qt::SmoothTransformation),output+".thumb.png","PNG");result["ok"]=ok;result["error"]=error;result["totalMs"]=timer.elapsed();reply(result);return ok?0:1;
}
