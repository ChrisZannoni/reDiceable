"""Bundle only public Windows setup scripts and instructions; no cached downloads."""
from pathlib import Path
import hashlib
import zipfile

root = Path(__file__).resolve().parents[1]
out = root / 'dist' / 'reDiceable-Setup-Windows.zip'
names = ['Install-Existing-AppLoad.ps1', 'Install-With-Xovi-AppLoad.ps1', 'Setup.Common.ps1', 'README.md']
with zipfile.ZipFile(out, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
    for name in names:
        entry = zipfile.ZipInfo('reDiceable-Setup-Windows/' + name, (2000, 1, 1, 0, 0, 0))
        entry.compress_type = zipfile.ZIP_DEFLATED
        archive.writestr(entry, (root / 'installers' / name).read_bytes())
(root / 'dist' / 'SHA256SUMS').write_text(''.join(
    f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n'
    for p in sorted((root / 'dist').glob('reDiceable-*.zip'))), encoding='ascii')
print(f'{out.name}: {out.stat().st_size:,} bytes; four public files')
