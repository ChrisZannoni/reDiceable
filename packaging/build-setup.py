"""Bundle only public Windows setup scripts and instructions; no cached downloads."""
from pathlib import Path
import hashlib
import zipfile

root = Path(__file__).resolve().parents[1]
names = ['Install-Existing-AppLoad.ps1', 'Install-With-Xovi-AppLoad.ps1', 'Install-PaperPro-Existing-AppLoad.ps1', 'Install-PaperPro-With-Xovi-AppLoad.ps1', 'Setup.Common.ps1', 'targets.json', 'README.md']
for edition in ['Windows', 'PaperPro-Windows']:
    folder = 'reDiceable-Setup-' + edition
    out = root / 'dist' / (folder + '.zip')
    with zipfile.ZipFile(out, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        for name in names:
            source = root / 'docs/paper-pro.md' if name == 'README.md' and edition == 'PaperPro-Windows' else root / 'installers' / name
            entry = zipfile.ZipInfo(folder + '/' + name, (2000, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(entry, source.read_bytes())
    print(f'{out.name}: {out.stat().st_size:,} bytes; seven public files')
(root / 'dist' / 'SHA256SUMS').write_text(''.join(
    f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n'
    for p in sorted((root / 'dist').glob('reDiceable-*.zip'))), encoding='ascii')
