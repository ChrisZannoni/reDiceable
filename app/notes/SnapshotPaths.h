#pragma once
#include <QCryptographicHash>
#include <QDir>
#include <QFileInfo>
#include <QRegularExpression>
namespace NoteSnapshots {
inline QString root(const QString &characterDirectory){
 const auto path=QFileInfo(characterDirectory).canonicalFilePath();if(path.isEmpty())return {};
 const auto key=QString::fromLatin1(QCryptographicHash::hash(path.toUtf8(),QCryptographicHash::Sha256).toHex().left(24));
 return QDir::tempPath()+"/rediceable-notes-"+key+"/native-notes";
}
inline bool rawFor(const QString &notesRoot,const QString &raw,const QString &final){
 const auto canonical=QFileInfo(notesRoot).canonicalFilePath();const auto relative=QDir(canonical).relativeFilePath(final).split('/');
 if(canonical.isEmpty()||relative.size()!=4||relative[1]!="sessions")return false;
 const auto expected=root(canonical+"/"+relative[0]);
 return !expected.isEmpty()&&QFileInfo(raw).absolutePath()==expected+"/pages"&&QFileInfo(QFileInfo(raw).absolutePath()).canonicalFilePath()==expected+"/pages"&&QRegularExpression("^[a-f0-9-]+\\.bmp$").match(QFileInfo(raw).fileName()).hasMatch();
}
}
