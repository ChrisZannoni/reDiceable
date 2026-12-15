from pathlib import Path
import json,pymupdf
root=Path(__file__).resolve().parent
s=(root/'PageCrops.js').read_text()
columns=json.loads(s.split('var columns = ',1)[1].rstrip(';\n'))
crops=json.loads(s.split('var rectangles = ',1)[1].split(';\nvar columns',1)[0])
doc=pymupdf.open(root/'rules'/'SRD_CC_v5.2.1.pdf')
out=root/'rules-pages-columns';out.mkdir(exist_ok=True)
for i,page in enumerate(doc):
    w,h=crops[str(i+1)][4:]
    for j,region in enumerate(columns[str(i+1)]):
        x,y,cw,ch=region[:4]
        clip=pymupdf.Rect(x/w*page.rect.width,y/h*page.rect.height,(x+cw)/w*page.rect.width,(y+ch)/h*page.rect.height)
        scale=1280/clip.width
        page.get_pixmap(matrix=pymupdf.Matrix(scale,scale),clip=clip,colorspace=pymupdf.csGRAY,alpha=False).save(out/f'p{i+1:04d}-c{j+1}.png')
    if (i+1)%50==0:print('Rendered',i+1,'pages',flush=True)
print('Column PNGs:',len(list(out.glob('*.png'))),'bytes:',sum(p.stat().st_size for p in out.glob('*.png')),flush=True)
