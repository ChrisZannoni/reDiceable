"""Structural and numerical checks for the bundled single-class leveling data."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[1]
data={p.stem:json.loads(p.read_text(encoding='utf-8')) for p in (ROOT/'data/leveling').glob('*.json')}
assert len(data)==12
for name,c in data.items():
 assert [r['level'] for r in c['levels']]==list(range(1,21))
 assert c['hitDie'] in [6,8,10,12]
 for row in c['levels']:
  assert row['proficiency']==2+(row['level']-1)//4
  assert all(1<=int(k)<=9 and 1<=v<=4 for k,v in row['slots'].items())
  assert '\ufffd' not in json.dumps(row,ensure_ascii=False)
 assert '3' in c['subclass']['features']
for name in ['bard','cleric','druid','sorcerer','wizard']:assert list(data[name]['levels'][-1]['slots'].values())==[4,3,3,3,3,2,2,1,1]
for name in ['paladin','ranger']:assert list(data[name]['levels'][-1]['slots'].values())==[4,3,3,3,2]
for row in data['warlock']['levels']:
 n=row['level'];assert row['pactSlots']==(1 if n==1 else 2 if n<11 else 3 if n<17 else 4);assert row['pactLevel']==min(5,(n+1)//2)
for row in data['rogue']['levels']:assert row['metrics'][0]['value']==f"{(row['level']+1)//2}d6"
for n in [4,6,8,12,14,16]:assert 'Ability Score Improvement' in data['fighter']['levels'][n-1]['features']
assert 'Ability Score Improvement' in data['rogue']['levels'][9]['features']
assert set(data['paladin']['subclass']['spellGrants'])=={'3','5','9','13','17'}
assert set(data['druid']['subclass']['spellGrants'])=={'3','5','7','9'}
print('PASS: twelve level-1-to-20 class references, slots/scaling, feat levels and subclass spell milestones')
