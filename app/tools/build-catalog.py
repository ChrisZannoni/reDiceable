"""Build selectable SRD 5.2.1 spells, equipment and starting packages.
Reads only the bundled CC BY rules PDF. Run from any directory.
"""
from pathlib import Path
import json,re,unicodedata
import pymupdf
ROOT=Path(__file__).resolve().parents[1]
def clean(s):
 s=s.replace('\u00ad','').replace('\ufffd',"'").replace('\u2019',"'")
 return re.sub(r'-\s*\n\s*(?=[a-z])','',s)
def key(s):return re.sub('[^a-z0-9]','',clean(s).lower())
def number(s):
 s=s.replace("'",'').replace(',','').strip()
 if '/' in s:
  a,b=s.split('/');return float(a)/float(b)
 return float(s)
def build():
 doc=pymupdf.open(ROOT/'rules/SRD_CC_v5.2.1.pdf')
 library=json.loads((ROOT/'rules/diceleaf-library-import.json').read_text(encoding='utf-8-sig'))['entries']
 columns=[]
 for page in doc:
  # Native PDF text order keeps paragraphs and tables together.
  columns.append(clean(page.get_text()))
 spells=[]
 for entry in library:
  if entry['kind']!='Spell':continue
  name=clean(entry['name']);p=entry['page'];text=columns[p-1]+'\n'+columns[p]
  # A spell title is immediately followed by a school/level line.
  candidates=list(re.finditer(r'(?m)^'+re.escape(name)+r'\s*\n((?:Level \d |[A-Za-z]+ Cantrip)[\s\S]*?)Casting Time:',text))
  if not candidates:raise ValueError(('spell title',name,p))
  m=candidates[0];header=' '.join(m[1].split());level=int(re.search(r'Level (\d)',header)[1]) if header.startswith('Level ') else 0
  cls=re.search(r'\((.*?)\)',header);assert cls,(name,header)
  following=text[m.end():];fields={}
  for field,nextfield in [('time','Range'),('range','Components'),('components','Duration')]:
   match=re.search(r'([\s\S]*?)\n'+nextfield+':',following);assert match,(name,field)
   fields[field]=' '.join(match[1].split());following=following[match.end():]
  duration=following.strip().split('\n')[0].strip()
  if duration.endswith('up to'):duration+=' '+following.strip().split('\n')[1].strip()
  spells.append(dict(id='spell:'+key(name),kind='spell',name=name,page=p,level=level,classes=[v.strip() for v in cls[1].split(',')],duration=duration,concentration='Concentration' in duration,**fields))
 items={}
 for n in [91,92,95]:
  category='Weapon' if n==91 else 'Armor' if n==92 else 'Gear'
  for table in doc[n-1].find_tables().tables:
   for row in table.extract():
    text=' '.join(clean(v or '') for v in row);text=' '.join(text.split())
    m=re.search(r"(?P<w>[\d,/'\.]+) lb\.(?: \(full\))? (?P<c>[\d,]+ [GSC]P)",text)
    if not m:
     m=re.search(r"['—–] (?P<c>[\d,]+ [GSC]P)",text)
     if not m:continue
     weight=0;start=m.start()
    else:weight=number(m['w']);start=m.start()
    if row[1] is not None:name=clean(row[0])
    else:
     before=text[:start].strip();name=re.split(r' \d+d\d+ | \d+ | \+2 ',before)[0] if n in [91,92] else before
    name=' '.join(name.split());name=name.replace("Short'sword",'Shortsword')
    if n==95:name=name.rstrip(" '—–")
    items[key(name)]=dict(id='item:'+key(name),kind='item',name=name,page=n,weight=weight,cost=m['c'],category='Shield' if name=='Shield' else category,equipSlot='shield' if name=='Shield' else category.lower() if category in ['Weapon','Armor'] else 'gear')
 # Weapon damage and properties come from the full table (including its last row).
 weapon_text=columns[90]
 for match in re.finditer(r'(?m)^([^\n]+)\n(\d+d\d+|1) (Bludgeoning|Piercing|Slashing)\n([\s\S]*?)\n([\d/]+) lb\.\n([\d,]+ [GSC]P)',weapon_text):
  name=match[1];properties=match[4];w=number(match[5])
  entry=items.setdefault(key(name),dict(id='item:'+key(name),kind='item',name=name,page=91,weight=w,cost=match[6],category='Weapon',equipSlot='weapon'))
  ranged='Ammunition' in properties;finesse='Finesse' in properties
  entry.update(damageDice=match[2],damageType=match[3],attackAbility='DEX' if ranged or finesse else 'STR',damageAbility=True,proficient=True,properties=' '.join(properties.split()),rangedWeapon=ranged,heavyWeapon='Heavy' in properties,twoHandedWeapon='Two-Handed' in properties,lightWeapon='Light' in properties,nickWeapon='Nick' in properties)
 items[key('Battleaxe')].update(damageDice='1d8',damageType='Slashing',attackAbility='STR',damageAbility=True,proficient=True)
 # Tools have cost in the heading and Weight in the next line.
 for n in [93,94]:
  for m in re.finditer(r'(?m)^([^\n]+) \(([\d,]+ GP)\)\s*\nAbility:[\s\S]{0,80}?Weight: ([\d/]+) lb\.',columns[n-1]):
   name=m[1];items[key(name)]=dict(id='item:'+key(name),kind='item',name=name,page=n,weight=number(m[3]),cost=m[2],category='Tool',equipSlot='gear')
 # Focus and ammunition variants: quantity is always per individual item.
 variants=[('Spellbook',3,'50 GP',100),("Entertainer's Pack",58.5,'40 GP',95),('Arrows',.05,'5 CP',96),('Bolts',.075,'5 CP',96),('Arcane Focus (Crystal)',1,'10 GP',96),('Arcane Focus (Orb)',3,'20 GP',96),('Arcane Focus (Rod)',2,'10 GP',96),('Arcane Focus (Quarterstaff)',4,'5 GP',96),('Arcane Focus (Wand)',1,'10 GP',96),('Druidic Focus (Quarterstaff)',4,'5 GP',97),('Druidic Focus (Sprig of Mistletoe)',0,'1 GP',97),('Druidic Focus (Wooden Staff)',4,'5 GP',97),('Druidic Focus (Yew Wand)',1,'10 GP',97),('Holy Symbol (Amulet)',1,'5 GP',98),('Holy Symbol (Emblem)',0,'5 GP',98),('Holy Symbol (Reliquary)',2,'5 GP',98),('Parchment',0,'1 SP',95),('Book',5,'25 GP',95),('Clothes, Traveler\'s',4,'2 GP',95)]
 for name,w,c,p in variants:items[key(name)]=dict(id='item:'+key(name),kind='item',name=name,page=p,weight=w,cost=c,category='Gear',equipSlot='gear')
 # Named instrument/gaming variants (SRD tool descriptions).
 for name,c,w in [('Bagpipes',30,6),('Drum',6,3),('Dulcimer',25,10),('Flute',2,1),('Horn',3,2),('Lute',35,2),('Lyre',30,2),('Pan Flute',12,2),('Shawm',2,1),('Viol',30,1),('Dice',.1,0),('Dragonchess',1,0),('Playing Cards',.5,0),('Three-Dragon Ante',1,0)]:
  items[key(name)]=dict(id='item:'+key(name),kind='item',name=name,page=94,weight=w,cost=str(c)+' GP',category='Tool',equipSlot='gear')
 def refs(text):
  result=[]
  for raw in text.split(';'):
   m=re.match(r'(\d+) (.*)',raw);qty=int(m[1]) if m else 1;name=m[2] if m else raw
   if key(name) not in items:raise ValueError(('missing item',name))
   result.append(dict(id=items[key(name)]['id'],qty=qty))
  return result
 classes={
 'Barbarian':(28,75,[('A',15,'Greataxe;4 Handaxe;Explorer\'s Pack',None)]),
 'Bard':(31,90,[('A',19,'Leather Armor;2 Dagger;Entertainer\'s Pack','instrument')]),
 'Cleric':(36,110,[('A',7,'Chain Shirt;Shield;Mace;Priest\'s Pack','holy')]),
 'Druid':(41,50,[('A',9,'Leather Armor;Shield;Sickle;Druidic Focus (Quarterstaff);Explorer\'s Pack;Herbalism Kit',None)]),
 'Fighter':(47,155,[('A',4,'Chain Mail;Greatsword;Flail;8 Javelin;Dungeoneer\'s Pack',None),('B',11,'Studded Leather Armor;Scimitar;Shortsword;Longbow;20 Arrows;Quiver;Dungeoneer\'s Pack',None)]),
 'Monk':(49,50,[('A',11,'Spear;5 Dagger;Explorer\'s Pack','monkTool')]),
 'Paladin':(53,150,[('A',9,'Chain Mail;Shield;Longsword;6 Javelin;Priest\'s Pack','holy')]),
 'Ranger':(57,150,[('A',7,'Studded Leather Armor;Scimitar;Shortsword;Longbow;20 Arrows;Quiver;Druidic Focus (Sprig of Mistletoe);Explorer\'s Pack',None)]),
 'Rogue':(61,100,[('A',8,'Leather Armor;2 Dagger;Shortsword;Shortbow;20 Arrows;Quiver;Thieves\' Tools;Burglar\'s Pack',None)]),
 'Sorcerer':(64,50,[('A',28,'Spear;2 Dagger;Arcane Focus (Crystal);Dungeoneer\'s Pack',None)]),
 'Warlock':(70,100,[('A',15,'Leather Armor;Sickle;2 Dagger;Arcane Focus (Orb);Book;Scholar\'s Pack',None)]),
 'Wizard':(77,55,[('A',5,'2 Dagger;Arcane Focus (Quarterstaff);Robe;Spellbook;Scholar\'s Pack',None)])}
 backgrounds={'Acolyte':(8,'Calligrapher\'s Supplies;Book;10 Parchment;Robe','holy'),'Criminal':(16,'2 Dagger;Thieves\' Tools;Crowbar;2 Pouch;Clothes, Traveler\'s',None),'Sage':(8,'Quarterstaff;Calligrapher\'s Supplies;Book;8 Parchment;Robe',None),'Soldier':(14,'Spear;Shortbow;20 Arrows;Healer\'s Kit;Quiver;Clothes, Traveler\'s','gaming')}
 groups={'classes':{},'backgrounds':{}}
 for name,(page,gold,options) in classes.items():
  groups['classes'][name]=[dict(id=label,label='Package '+label,gold=g,items=refs(e),choice=choice or '',page=page) for label,g,e,choice in options]+[dict(id=chr(65+len(options)),label='Gold only',gold=gold,items=[],choice='',page=page)]
 for name,(gold,e,choice) in backgrounds.items():groups['backgrounds'][name]=[dict(id='A',label='Package A',gold=gold,items=refs(e),choice=choice or '',page=83),dict(id='B',label='Gold only',gold=50,items=[],choice='',page=83)]
 groups['choices']={'instrument':[i['id'] for i in items.values() if i['name'] in ['Bagpipes','Drum','Dulcimer','Flute','Horn','Lute','Lyre','Pan Flute','Shawm','Viol']], 'holy':[i['id'] for i in items.values() if i['name'].startswith('Holy Symbol')], 'gaming':[i['id'] for i in items.values() if i['name'] in ['Dice','Dragonchess','Playing Cards','Three-Dragon Ante']]}
 groups['choices']['monkTool']=groups['choices']['instrument']+[i['id'] for i in items.values() if i['category']=='Tool' and i['name'] not in ["Thieves' Tools",'Herbalism Kit','Disguise Kit','Forgery Kit','Navigator\'s Tools','Poisoner\'s Kit'] and ('Tools' in i['name'] or 'Supplies' in i['name'] or 'Utensils' in i['name'])]
 # Magic item entries retain a source link; weight, cost and effects require review.
 for e in library:
  if e['kind']=='Magic item':
   name=clean(e['name']);items['magic'+key(name)]=dict(id='magic:'+key(name),kind='item',name=name,page=e['page'],weight=0,weightUnknown=True,cost='Varies',category='Magic item',equipSlot='gear')
 output=dict(source='SRD 5.2.1 (CC BY 4.0)',spells=spells,items=sorted(items.values(),key=lambda v:v['name']),packages=groups)
 (ROOT/'data/catalog.json').write_text(json.dumps(output,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
 print('Catalog:',len(spells),'spells,',len(items),'items,',len(classes),'classes,',len(backgrounds),'backgrounds')
if __name__=='__main__':build()
