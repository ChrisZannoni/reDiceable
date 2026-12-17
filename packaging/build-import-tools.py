"""Package only the public import workflow; no player PDFs or converted sheets."""
from pathlib import Path
import hashlib,zipfile
root=Path(__file__).resolve().parents[1]
names=['README.md','CONVERSION-PROMPT.md','character-template.json','character.schema.json','Upload-Character.ps1','Extract-Pdf-Fields.py']
out=root/'dist/reDiceable-DnDBeyond-Import-Windows.zip'
with zipfile.ZipFile(out,'w',compression=zipfile.ZIP_DEFLATED) as archive:
 for name in names:
  entry=zipfile.ZipInfo('reDiceable-DnDBeyond-Import/'+name,(2000,1,1,0,0,0));entry.compress_type=zipfile.ZIP_DEFLATED
  archive.writestr(entry,(root/'tools/character-import'/name).read_bytes())
(root/'dist/SHA256SUMS').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in sorted((root/'dist').glob('reDiceable-*.zip'))),encoding='ascii')
print(f'{out.name}: {out.stat().st_size:,} bytes; six public files')
