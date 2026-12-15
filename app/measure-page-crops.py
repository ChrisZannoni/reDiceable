from pathlib import Path
import json
import math
import pymupdf
from PIL import Image, ImageDraw

root=Path(__file__).resolve().parent
pages=root/'rules-pages'
document=pymupdf.open(root/"rules"/"SRD_CC_v5.2.1.pdf")
rectangles={}
columns={}
for file in sorted(pages.glob('p*.png')):
    with Image.open(file) as image:
        gray=image.convert('L')
        w,h=image.size
        page=document[int(file.stem[1:])-1]
        blocks=page.get_text("blocks")
        footers=[block for block in blocks if block[1]>page.rect.height*.93 and "System Reference Document" in block[4]]
        assert len(footers)==1, file.name
        footer=footers[0]
        # Ignore only the identified footer rectangle while measuring. Some body-font boxes
        # have oversized descenders, so a whole bottom-band cutoff would be unsafe.
        analysis=gray.copy()
        footer_rect=(math.floor(footer[0]/page.rect.width*w)-1,math.floor(footer[1]/page.rect.height*h)-1,
                     math.ceil(footer[2]/page.rect.width*w)+1,math.ceil(footer[3]/page.rect.height*h)+1)
        ImageDraw.Draw(analysis).rectangle(footer_rect,fill=255)
        bounds=analysis.point(lambda p:255 if p<235 else 0).getbbox()
        if bounds:
            x,y,r,b=bounds
            x=max(0,x-8);y=max(0,y-8);r=min(w,r+8);b=min(h,b+8)
        else:x,y,r,b=0,0,w,h
        # The crop includes all body ink with padding; only the verified printed footer is omitted.
        if bounds: assert x<=bounds[0] and y<=bounds[1] and r>=bounds[2] and b>=bounds[3]
        rectangles[str(int(file.stem[1:]))]=[x,y,r-x,b-y,w,h]
        ink=analysis.point(lambda p:255 if p<235 else 0)
        # Locate near-empty vertical gutters. Full-width pages remain a single reading region.
        def gutter(fraction):
            target=x+(r-x)*fraction
            candidates=range(max(x+1,int(target-(r-x)*.035)),min(r-1,int(target+(r-x)*.035))+1)
            position=min(candidates,key=lambda q:(sum(ink.crop((q,y,q+1,b)).getdata()),abs(q-target)))
            density=sum(ink.crop((position,y,position+1,b)).getdata())/255/max(1,b-y)
            return position if density<.08 else None
        thirds=[gutter(1/3),gutter(2/3)]
        middle=gutter(.5)
        cuts=[x]+(thirds if all(v is not None for v in thirds) else [middle] if middle is not None else [])+[r]
        regions=[]
        for left,right in zip(cuts,cuts[1:]):
            bounds=ink.crop((left,y,right,b)).getbbox()
            if not bounds:continue
            lx=max(left,left+bounds[0]-8);rx=min(right,left+bounds[2]+8)
            ty=max(y,y+bounds[1]-8);by=min(b,y+bounds[3]+8)
            rows=ink.crop((lx,ty,rx,by)).getprojection()[1]
            breaks=[0];start=None
            for row,occupied in enumerate(rows+[1]):
                if not occupied and start is None:start=row
                elif occupied and start is not None:
                    if row-start>=2:breaks.append((start+row)//2)
                    start=None
            breaks.append(by-ty)
            regions.append([lx,ty,rx-lx,by-ty,sorted(set(breaks))])
        columns[str(int(file.stem[1:]))]=regions
assert len(rectangles)==364
(root/'PageCrops.js').write_text('.pragma library\nvar rectangles = '+json.dumps(rectangles,separators=(',',':'))+';\nvar columns = '+json.dumps(columns,separators=(',',':'))+';\n')
print('Measured and validated body crops without printed footers for',len(rectangles),'pages')
print('Page 150:',rectangles['150'])

print("Reading regions:", {n:sum(len(v)==n for v in columns.values()) for n in (1,2,3)})
