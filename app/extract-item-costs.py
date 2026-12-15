import pymupdf,re,json
from pathlib import Path
root=Path(__file__).resolve().parent;doc=pymupdf.open(root/'rules/SRD_CC_v5.2.1.pdf');prices={}
for n in [91,92,95]:
 for table in doc[n-1].find_tables().tables:
  for row in table.extract():
   cells=[v for v in row if v];joined=' '.join(cells).replace('\n',' ')
   price=re.search(r'([\d,]+(?:\.\d+)?\s+(?:GP|SP|CP))$',joined)
   if not price:continue
   if len(cells)>1:name=cells[0]
   elif n==91:
    m=re.match(r'^(.*?)\s+\d+(?:d\d+)?\s+(?:Bludgeoning|Piercing|Slashing)',joined)
    if not m:continue
    name=m[1]
   elif n==92:
    m=re.match(r'^(.*?)\s+[+\d]',joined)
    if not m:continue
    name=m[1]
   else:
    m=re.match(r'^(.*?)\s+(?:[\d,.]+\s*lb\.|�|Varies)',joined)
    if not m:continue
    name=m[1]
   prices[name.strip().lower()]={'cost':price[1],'page':n}
for n in range(93,101):
 for line in doc[n-1].get_text().splitlines():
  m=re.match(r'^(.+?)\s*\(([\d,.]+\s+(?:GP|SP|CP))\)$',line.strip())
  if m:prices[m[1].strip().lower()]={'cost':m[2],'page':n}
(root/'data/item-costs.json').write_text(json.dumps(prices,ensure_ascii=False,indent=2),encoding='utf-8')
print('Extracted standard prices',len(prices));print({x:prices.get(x) for x in ['shield','leather armor','dagger','longsword','backpack','book','rope']})
