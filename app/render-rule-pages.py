import argparse
import json
from pathlib import Path
import pymupdf

root = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description="Render original SRD pages at the reader's measured crop resolution.")
parser.add_argument('--output', type=Path, default=root / 'rules-pages')
parser.add_argument('--width', type=int, default=None, help='Override width only when also regenerating crop metadata.')
args = parser.parse_args()
args.output.mkdir(parents=True, exist_ok=True)
metadata = (root / 'PageCrops.js').read_text(encoding='utf-8')
rectangles = json.loads(metadata.split('var rectangles = ', 1)[1].split(';\nvar columns', 1)[0])
doc = pymupdf.open(root / 'rules' / 'SRD_CC_v5.2.1.pdf')
for i, page in enumerate(doc):
    width, height = rectangles[str(i + 1)][4:6]
    if args.width is not None:
        width = args.width
        height = round(width * page.rect.height / page.rect.width)
    if width <= 0 or height <= 0:
        raise ValueError('Render dimensions must be positive')
    # Tiny epsilon avoids an extra pixel from floating-point bounds rounding.
    matrix = pymupdf.Matrix((width - 0.0001) / page.rect.width, (height - 0.0001) / page.rect.height)
    pixmap = page.get_pixmap(matrix=matrix, colorspace=pymupdf.csGRAY, alpha=False)
    assert (pixmap.width, pixmap.height) == (width, height), (i + 1, pixmap.width, pixmap.height)
    pixmap.save(args.output / f'p{i + 1:04d}.png')
    if (i + 1) % 50 == 0:
        print(f'Rendered {i + 1} pages', flush=True)
print(f'Rendered {len(doc)} pages to {args.output}')
