"""Create an allowlisted compiled release. No runtime save/notebook files are read."""
from pathlib import Path
import hashlib,json,re,struct,zipfile
ROOT=Path(__file__).resolve().parents[1]
def build():
 version=re.search(r'var version = "([^"]+)"',(ROOT/'app/AppInfo.js').read_text(encoding='utf-8'))[1]
 native=(ROOT/'build/native/libdiceleafnative.so').read_bytes()
 assert native[:4]==b'\x7fELF' and native[4]==1 and struct.unpack_from('<H',native,18)[0]==40,'Expected ARM32 ELF module'
 files={
 'DEFENSES.md':ROOT/'docs/defenses.md','SPELLCASTING.md':ROOT/'docs/spellcasting.md','PROFICIENCY.md':ROOT/'docs/proficiency.md','RESTS.md':ROOT/'docs/rests.md','Install.ps1':ROOT/'packaging/Install.ps1','INSTALL.md':ROOT/'INSTALL.md','NOTICE.md':ROOT/'NOTICE.md','CHANGELOG.md':ROOT/'CHANGELOG.md',
 'app/resources.rcc':ROOT/'app/resources.rcc','app/native/libdiceleafnative.so':ROOT/'build/native/libdiceleafnative.so',
 'app/native/qmldir':ROOT/'app/qmldir','app/manifest.json':ROOT/'app/manifest.json','app/icon.png':ROOT/'app/icon.png',
 'app/rules/SRD_CC_v5.2.1.pdf':ROOT/'app/rules/SRD_CC_v5.2.1.pdf','app/PageCrops.js':ROOT/'app/PageCrops.js',
 'app/render-rule-pages.py':ROOT/'app/render-rule-pages.py','app/render-column-pages.py':ROOT/'app/render-column-pages.py'}
 crops=(ROOT/'app/PageCrops.js').read_text(encoding='utf-8');cols=json.loads(crops.split('var columns = ',1)[1].rstrip(';\n'))
 manifest={'name':'reDiceable','version':version,'sourceTag':'v'+version,'tested':{'model':'reMarkable 2','software':'3.29.2.1','qt':'6.10.3'},'library':{'pages':len(cols),'columns':sum(map(len,cols.values())),'pageWidth':1058,'pageHeight':1394},'files':[{'path':name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()} for name,path in sorted(files.items())]}
 payload={name:path.read_bytes() for name,path in files.items()}
 payload['package-manifest.json']=(json.dumps(manifest,indent=2)+'\n').encode()
 out=ROOT/'dist';out.mkdir(exist_ok=True);archive=out/f'reDiceable-{version}.zip'
 with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for name,data in sorted(payload.items()):
   info=zipfile.ZipInfo(f'reDiceable-{version}/'+name,(2000,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=(0o100755 if name.endswith('.so') else 0o100644)<<16;z.writestr(info,data)
 checksum=hashlib.sha256(archive.read_bytes()).hexdigest()
 (out/'SHA256SUMS').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in sorted(out.glob('reDiceable-*.zip'))),encoding='ascii')
 print(f'{archive.name}: {archive.stat().st_size:,} bytes; {len(payload)} allowlisted files; SHA256 {checksum}')
if __name__=='__main__':build()
