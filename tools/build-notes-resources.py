"""Stage isolated review/test resources. Does not change source or release files."""
import argparse
import os
from pathlib import Path
import xml.etree.ElementTree as ET

parser = argparse.ArgumentParser()
parser.add_argument("--mode", choices=("test", "preview"), required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
app = Path(__file__).resolve().parents[1] / "app"
output = args.output.resolve()
output.mkdir(parents=True, exist_ok=True)
native_path = (
    "/home/root/apps/diceleaf/notes-tests/native"
    if args.mode == "test"
    else "/home/root/xovi/exthome/appload/rediceable-notes-preview/native"
)
tree = ET.parse(app / "frontend.qrc")
if args.mode == "preview":
    for resource in tree.getroot().iter("qresource"):
        resource.set("prefix", "/rediceable-notes-preview")
for entry in tree.getroot().iter("file"):
    name = entry.text.strip()
    source = app / name
    entry.set("alias", entry.get("alias", name))
    if source.suffix == ".qml":
        original = source.read_text(encoding="utf-8-sig")
        modified = original.replace(
            "/home/root/xovi/exthome/appload/diceleaf/native", native_path
        )
        if modified != original:
            staged = output / "qml" / name
            staged.parent.mkdir(parents=True, exist_ok=True)
            staged.write_text(modified, encoding="utf-8")
            source = staged
    entry.text = os.path.relpath(source, output).replace("\\", "/")
tree.write(output / "resources.qrc", encoding="utf-8", xml_declaration=True)
print(output / "resources.qrc")
