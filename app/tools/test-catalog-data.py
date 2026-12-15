"""Check catalog completeness and package references against the bundled SRD index."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[1]
a=json.loads((ROOT/'data/catalog.json').read_text(encoding='utf-8'))
index=json.loads((ROOT/'rules/diceleaf-library-import.json').read_text(encoding='utf-8-sig'))['entries']
all_entries=a['spells']+a['items'];ids={e['id'] for e in all_entries}
assert len(ids)==len(all_entries)
assert len(a['spells'])==len([e for e in index if e['kind']=='Spell'])==339
assert len([e for e in a['items'] if e['category']=='Weapon'])==38
assert len([e for e in a['items'] if e['category']=='Magic item'])==258
classes={'Bard','Cleric','Druid','Paladin','Ranger','Sorcerer','Warlock','Wizard'}
for e in a['spells']:
 assert 0<=e['level']<=9 and e['time'] and e['range'] and e['duration'] and e['components'],e
 assert set(e['classes'])<=classes and e['classes'],e
 assert e['concentration']==('Concentration' in e['duration'])
for e in a['items']:
 assert e['weight']>=0 and e['cost'],e
 if e['category']=='Weapon':assert e['damageDice'] and e['damageType'],e
 if e['category']=='Magic item':assert e['weightUnknown']
p=a['packages'];assert len(p['classes'])==12 and len(p['backgrounds'])==4
for group in ['classes','backgrounds']:
 for name,options in p[group].items():
  assert len({v['id'] for v in options})==len(options)
  assert len([v for v in options if v['label']=='Gold only'])==1
  for option in options:
   assert option['gold']>=0
   for item in option['items']:assert item['id'] in ids and item['qty']>0
   if option['choice']:assert p['choices'][option['choice']]
for choices in p['choices'].values():assert set(choices)<=ids
items={e['id']:e for e in a['items']}
assert items['item:arrows']['weight']==.05
assert items['item:chainmail']['weight']==55
assert items['item:greatsword']['damageDice']=='2d6'
assert p['classes']['Fighter'][2]['gold']==155
assert p['classes']['Wizard'][0]['gold']==5
print('PASS: 339 complete spells, 38 weapons, 258 magic items, 12 class and 4 background package choices, all references and quantities')
