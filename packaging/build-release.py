"""Create an allowlisted compiled release. No runtime save/notebook files are read."""
from pathlib import Path
import argparse,hashlib,json,re,struct,zipfile
ROOT=Path(__file__).resolve().parents[1]
def build(model="rm2"):
 version=re.search(r'var version = "([^"]+)"',(ROOT/'app/AppInfo.js').read_text(encoding='utf-8'))[1]
 paperpro=model=='paperpro'
 if paperpro and int(version.split('.')[0])>=3: raise SystemExit('Native Notes 3.x is currently RM2-only. Use the paperpro-v2.4.9-beta.36 tag for the supported Paper Pro beta package.')
 build_dir=ROOT/('build-paperpro' if paperpro else 'build')
 if paperpro: version+='-PaperPro-beta.36'
 native=(build_dir/'native/libdiceleafnative.so').read_bytes()
 assert native[:4]==b'\x7fELF' and native[4]==(2 if paperpro else 1) and struct.unpack_from('<H',native,18)[0]==(183 if paperpro else 40),'Wrong architecture for selected model'
 files={
 'DEFENSES.md':ROOT/'docs/defenses.md','SPELLCASTING.md':ROOT/'docs/spellcasting.md','PROFICIENCY.md':ROOT/'docs/proficiency.md','RESTS.md':ROOT/'docs/rests.md','Install.ps1':ROOT/'packaging/Install.ps1','INSTALL.md':ROOT/('docs/paper-pro.md' if paperpro else 'INSTALL.md'),'KALAM-OFL.txt':ROOT/'app/fonts/kalam/OFL.txt','NOTICE.md':ROOT/'NOTICE.md','CHANGELOG.md':ROOT/'CHANGELOG.md',
 'app/resources.rcc':ROOT/('build-paperpro/resources.rcc' if paperpro else 'app/resources.rcc'),'app/native/libdiceleafnative.so':build_dir/'native/libdiceleafnative.so',
 'app/native/qmldir':ROOT/'app/qmldir','app/manifest.json':ROOT/'app/manifest.json','app/icon.png':ROOT/'app/icon.png',
 'app/rules/SRD_CC_v5.2.1.pdf':ROOT/'app/rules/SRD_CC_v5.2.1.pdf','app/PageCrops.js':ROOT/'app/PageCrops.js',
 'app/render-rule-pages.py':ROOT/'app/render-rule-pages.py','app/render-column-pages.py':ROOT/'app/render-column-pages.py'}
 if not paperpro:
  files['app/native/note-capture']=build_dir/'rediceable-note-capture'
  files['NOTES.md']=ROOT/'docs/notes.md'
 crops=(ROOT/'app/PageCrops.js').read_text(encoding='utf-8');cols=json.loads(crops.split('var columns = ',1)[1].rstrip(';\n'))
 manifest={'name':'reDiceable','version':version,'sourceTag':'v'+version,'tested':{'model':'reMarkable 2','software':'3.29.2.1','qt':'6.10.3'},'library':{'pages':len(cols),'columns':sum(map(len,cols.values())),'pageWidth':1058,'pageHeight':1394},'files':[{'path':name,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()} for name,path in sorted(files.items())]}
 if paperpro:
  manifest['sourceTag']='paperpro-v2.4.9-beta.36'
  manifest['target']={'model':'paperpro','codeName':'ferrari','architecture':'aarch64','osVersion':'6.0.112','softwareTarget':'3.29.1.0','qt':'6.10.3'}
  manifest['tested']={'hardwareVerified':False,'method':'ARM64 emulation, Qt offscreen at 1620x2160'}
 payload={name:path.read_bytes() for name,path in files.items()}
 payload['package-manifest.json']=(json.dumps(manifest,indent=2)+'\n').encode()
 out=ROOT/'dist';out.mkdir(exist_ok=True);archive=out/f'reDiceable-{version}.zip'
 with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for name,data in sorted(payload.items()):
   info=zipfile.ZipInfo(f'reDiceable-{version}/'+name,(2000,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=(0o100755 if (name.endswith('.so') or name.endswith('/note-capture')) else 0o100644)<<16;z.writestr(info,data)
 checksum=hashlib.sha256(archive.read_bytes()).hexdigest()
 (out/'SHA256SUMS').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in sorted(out.glob('reDiceable-*.zip'))),encoding='ascii')
 print(f'{archive.name}: {archive.stat().st_size:,} bytes; {len(payload)} allowlisted files; SHA256 {checksum}')
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--model',choices=['rm2','paperpro'],default='rm2');build(parser.parse_args().model)
