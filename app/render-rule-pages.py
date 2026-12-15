import argparse
from pathlib import Path
import pymupdf
parser=argparse.ArgumentParser(description='Render original SRD pages for the tablet rules library.')
parser.add_argument('--output',type=Path,default=Path(__file__).resolve().parent/'rules-pages')
parser.add_argument('--width',type=int,default=1404)
args=parser.parse_args();args.output.mkdir(parents=True,exist_ok=True)
doc=pymupdf.open(Path(__file__).resolve().parent/'rules'/'SRD_CC_v5.2.1.pdf')
for i,page in enumerate(doc):
 page.get_pixmap(matrix=pymupdf.Matrix(args.width/page.rect.width,args.width/page.rect.width),colorspace=pymupdf.csGRAY,alpha=False).save(args.output/f'p{i+1:04d}.png')
 if (i+1)%50==0:print(f'Rendered {i+1} pages',flush=True)
print(f'Rendered {len(doc)} pages to {args.output}')
