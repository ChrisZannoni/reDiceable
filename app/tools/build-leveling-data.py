"""Rebuild the twelve level 1-20 references from the bundled SRD 5.2.1 PDF.

Level-number anchors and column geometry are used because alternating shaded
rows are merged by PDF table detection. No personal character data is read.
"""
from pathlib import Path
import json,re
import pymupdf
ROOT=Path(__file__).resolve().parents[1]
MAP=[('Barbarian',28,1,28,31,'Path of the Berserker'),('Bard',31,1,31,36,'College of Lore'),('Cleric',36,1,36,41,'Life Domain'),('Druid',41,1,41,47,'Circle of the Land'),('Fighter',47,1,47,50,'Champion'),('Monk',50,0,50,53,'Warrior of the Open Hand'),('Paladin',53,1,53,58,'Oath of Devotion'),('Ranger',58,0,57,62,'Hunter'),('Rogue',62,0,61,65,'Thief'),('Sorcerer',65,0,64,71,'Draconic Sorcery'),('Warlock',71,0,70,77,'Fiend Patron'),('Wizard',77,1,77,83,'Evoker')]
LAYOUT={
 'Barbarian':[(3,'Rages'),(4,'Rage damage bonus'),(5,'Weapon masteries')],
 'Bard':[(3,'Bardic Inspiration die')], 'Cleric':[(3,'Channel Divinity uses')],
 'Druid':[(3,'Wild Shape uses')], 'Fighter':[(3,'Second Wind uses'),(4,'Weapon masteries')],
 'Monk':[(3,'Martial Arts die'),(4,'Focus Points'),(5,'Unarmored Movement bonus')],
 'Paladin':[(3,'Channel Divinity uses')], 'Ranger':[(3,"Hunter's Mark free casts")],
 'Rogue':[(3,'Sneak Attack damage')], 'Sorcerer':[(3,'Sorcery Points')],
 'Warlock':[(3,'Invocations known')], 'Wizard':[]}
SPELL_COLS={'Bard':(4,5,6),'Cleric':(4,5,6),'Druid':(4,5,6),'Paladin':(None,4,5),'Ranger':(None,4,5),'Sorcerer':(4,5,6),'Warlock':(4,5,None),'Wizard':(3,4,5)}
SPELL_GRANTS={
 'Druid':{3:['Arid: Blur, Burning Hands, Fire Bolt','Polar: Fog Cloud, Hold Person, Ray of Frost','Temperate: Misty Step, Shocking Grasp, Sleep','Tropical: Acid Splash, Ray of Sickness, Web'],5:['Arid: Fireball','Polar: Sleet Storm','Temperate: Lightning Bolt','Tropical: Stinking Cloud'],7:['Arid: Blight','Polar: Ice Storm','Temperate: Freedom of Movement','Tropical: Polymorph'],9:['Arid: Wall of Stone','Polar: Cone of Cold','Temperate: Tree Stride','Tropical: Insect Plague']},
 'Cleric':{3:['Aid','Bless','Cure Wounds','Lesser Restoration'],5:['Mass Healing Word','Revivify'],7:['Aura of Life','Death Ward'],9:['Greater Restoration','Mass Cure Wounds']},
 'Paladin':{3:['Protection from Evil and Good','Shield of Faith'],5:['Aid','Zone of Truth'],9:['Beacon of Hope','Dispel Magic'],13:['Freedom of Movement','Guardian of Faith'],17:['Commune','Flame Strike']},
 'Sorcerer':{3:['Alter Self','Chromatic Orb','Command',"Dragon's Breath"],5:['Fear','Fly'],7:['Arcane Eye','Charm Monster'],9:['Legend Lore','Summon Dragon']},
 'Warlock':{3:['Burning Hands','Command','Scorching Ray','Suggestion'],5:['Fireball','Stinking Cloud'],7:['Fire Shield','Wall of Fire'],9:['Geas','Insect Plague']}}
def clean(text):
 text=re.sub(r'(?<=[A-Za-z])\ufffd(?=[A-Za-z])',"'",text)
 return ' '.join(text.replace('\ufffd','—').replace('\u2019',"'").split())
def number(value):
 return 0 if value in ['', '—'] else int(value.lstrip('+'))
def extract_rows(page,table):
 cols=[(cell[0],cell[2]) for cell in table.rows[0].cells];words=page.get_text('words')
 anchors=sorted([w for w in words if cols[0][0]<=(w[0]+w[2])/2<cols[0][1] and table.bbox[1]-2<=w[1]<=table.bbox[3]+22 and w[4].isdigit() and 1<=int(w[4])<=20],key=lambda w:w[1])
 assert [int(w[4]) for w in anchors]==list(range(1,21))
 for i,anchor in enumerate(anchors):
  lo=anchor[1]-1;hi=anchors[i+1][1]-1 if i<19 else anchor[1]+22;row=[]
  for x0,x1 in cols:
   cell=sorted([w for w in words if x0<=(w[0]+w[2])/2<x1 and lo<=(w[1]+w[3])/2<hi],key=lambda w:(round(w[1]/2)*2,w[0]))
   row.append(clean(' '.join(w[4] for w in cell)))
  yield row
def build():
 doc=pymupdf.open(ROOT/'rules/SRD_CC_v5.2.1.pdf')
 creation={r['name']:r for r in json.loads((ROOT/'data/creation-classes.json').read_text(encoding='utf-8'))}
 output=ROOT/'data/leveling';output.mkdir(exist_ok=True)
 for name,page_num,table_index,start,end,subclass in MAP:
  page=doc[page_num-1];rows=list(extract_rows(page,page.find_tables().tables[table_index]));levels=[]
  for raw in rows:
   level=int(raw[0]);prof=number(raw[1]);assert prof==2+(level-1)//4
   row=dict(level=level,proficiency=prof,features='' if raw[2]=='—' else raw[2],metrics=[dict(name=label,value=raw[col]) for col,label in LAYOUT[name]],slots={},sourcePage=page_num)
   if name=='Paladin':row['metrics'].append(dict(name='Lay On Hands healing pool',value=str(5*level)))
   if name in SPELL_COLS:
    can,prep,slots=SPELL_COLS[name];row['cantrips']=number(raw[can]) if can is not None else None;row['preparedSpells']=number(raw[prep])
    if slots is not None:row['slots']={str(i+1):number(v) for i,v in enumerate(raw[slots:]) if number(v)>0}
   if name=='Warlock':row['pactSlots']=number(raw[6]);row['pactLevel']=number(raw[7])
   levels.append(row)
  subfeatures={};subpage=None;active=False
  for n in range(start,end+1):
   text=doc[n-1].get_text()
   match=re.search(name+r' Subclass:',text)
   if match:active=True;subpage=n;text=text[match.start():]
   if not active:continue
   stop=re.search(r'\n[A-Za-z]+\nCore [A-Za-z]+ Traits',text)
   if stop:text=text[:stop.start()]
   for nlevel,title in re.findall(r'Level (\d+): ([^\n]+)',text):subfeatures.setdefault(nlevel,[]).append(clean(title))
   if stop:break
  result=dict(name=name,hitDie=creation[name]['hitDie'],primary=creation[name]['primary'],source='SRD 5.2.1',sourcePage=page_num,subclass=dict(name=subclass,sourcePage=subpage,features=subfeatures,spellGrants={str(k):v for k,v in SPELL_GRANTS.get(name,{}).items()}),levels=levels)
  assert len(levels)==20 and subpage and '3' in subfeatures
  (output/(name.lower()+'.json')).write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
 print('Generated 12 classes / 240 levels from SRD 5.2.1')
if __name__=='__main__':build()
