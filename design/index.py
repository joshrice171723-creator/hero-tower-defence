from pathlib import Path
import json,re
base=Path(__file__).resolve().parent
client=base.parent/'live/src/StarterPlayer/StarterPlayerScripts'
teams=(client.parents[1]/'ReplicatedStorage/Shared/HeroTiers.luau').read_text(encoding='utf8')
tiers={}
for i,(tier,items) in enumerate(re.findall(r'(Free|Pass|Legendary)=\{([^}]+)',teams)):
 for k in re.findall(r'"(\w+)"',items): tiers[k]=['Sun','Moon'][i//3]+' · '+tier
assert tiers
db=[]
def add(group,title,desc,file='',src='',crop=None,kind='Game asset',key=''):
 db.append(dict(group=group,title=title,desc=desc,file=file,src=src,crop=crop,kind=kind,key=key))
for title,desc,file,src,kind in [
 ('Winged Amethyst · All modals','Silver frame, centered gold wings, amethyst gems and navy panel. Preserve corners and extend edges. Use Crown.wingedSheet.','../outputs/WingedDesk.png','Crown','Design standard'),
 ('Duel Presets · Approved reference','Painted castle footer and scenic plaques. Silver bevels catch light. Contact shadows give depth. Gold bloom links the active slot to its card.','../outputs/Royal.png','DuelDraft','Design standard'),
 ('Light · Free illustrations','Ten hero portraits in roster order. Two rows of five.','../outputs/SunCards.png','DuelDraft','Sprite sheet'),
 ('Dark · Free illustrations','Ten hero portraits in roster order. Two rows of five.','../outputs/MoonCards.png','DuelDraft','Sprite sheet'),
 ('Free roster · Duel Presets','Short frames reserve space for names. The active slot uses a gold edge and a moving highlight.','free-roster.jpg','DuelDraft','Studio capture'),
 ('Duel presets','Live squad selection and tier filters in Studio.','presets.jpg','DuelDraft','Studio capture'),
 ('Hero Duel stall','Direct choices with illustrated archer.','duel-menu.jpg','DuelClient','Studio capture'),
 ('Hero Wars shield','Swiveling lobby crest · Blender source in outputs/HeroWars.blend','../outputs/HeroWars.png','HubScene','Render'),
 ('Hero Duel · Archer source','Archer frame, three action buttons and close icon','../outputs/ArcherDesk.png','DuelClient','Sprite sheet'),
 ('Stall attendants','Comet Archer and Argent Knight at their counters','attendants.jpg','HubScene','Studio capture'),
 ('Lobby','Both registration stalls at player distance','lobby.jpg','HubScene','Studio capture'),
 ('Hero Duel draft','Previous layout • scheduled for redesign','../outputs/Draft.jpg','DuelDraft','Earlier build'),
 ('Dialogue & trio picker','Visual direction only • layout unapproved','../outputs/Dialogue-concept.png','','Concept'),
 ('Registration stalls','Blender render • before in-game lighting','../outputs/Signups.png','','Render'),
 ('Sun side','Battlefield environment','../outputs/SunSide.jpg','World','Capture'),
 ('Blight','Battlefield environment','../outputs/Blight.jpg','World','Capture'),
 ('Stall illustration','Original art direction','../outputs/Stalls.png','','Concept'),
 ('Tower placement','Lane layout','../outputs/Tower-map.png','','Plan'),
 ('Tower coverage','Range diagram','../outputs/Tower-coverage.png','','Plan')]:
 add('Screens',title,desc,file,src,None,kind)
art=json.loads((base/'art/catalog.js').read_text(encoding='utf8')[14:])
names={k:n for _,k,n,*_ in art}
premium=json.loads((base/'premium/sources.json').read_text(encoding='utf8'))
assert set(premium)=={k for k,v in tiers.items() if 'Free' not in v}
for k,module in premium.items():
 assert module=='Premium'+tiers[k].replace(' · ','')
 add('Heroes',names[k],tiers[k].replace('Pass','Battle Pass'),'premium/'+k+'.png',module,kind='Illustration',key=k)
for g,k,n,file,w,h in art:
 if k in premium:
  add('Portraits',n,'Standard portrait · '+tiers[k],'art/'+file,'PortraitData',key=k)
  continue
 if k in tiers:g='Heroes'
 if n==k and k.endswith('2') and k[:-1] in names:n=names[k[:-1]]+' · Moon'
 add(g,'Crown atlas' if g=='HUD' else n,tiers.get(k,f'{w} × {h} px'),'art/'+file,{'HUD':'CrownArt','Shop':'ShopArt/'+k}.get(g,'PortraitData'),key=k)
atlas=db[-1]['file']
for side,offset in [('Sun',0),('Moon',208)]:
 for title,x,y,w,h in [('Crest',0,0,280,98),('Score trim',288,0,224,70),('Left corner',0,102,156,102),('Right corner',156,102,156,102),('Panel',320,100,192,108)]:
  add('HUD',side+' '+title.lower(),f'{w} × {h} px',atlas,'Crown',[x,y+offset,w,h])
for i,n in enumerate(['Move','Stop','Hold / armor','Attack','Advance','Skills','Attack stat','Agility','Strength','Intelligence']):
 add('HUD',n,'48 × 48 px',atlas,'Crown',[i*48,416,48,48])
c=(client/'Crown.luau').read_text(encoding='utf8')
for team in ['sun','moon']:
 for key,r,g,b in re.findall(r'(\w+)=rgb\((\d+),(\d+),(\d+)\)',c.split('local '+team+'={')[1].split('}')[0]):
  color='#%02X%02X%02X'%tuple(map(int,[r,g,b]))
  add('Colors',team.title()+' '+key,color,'','Crown',kind='Palette',key=color)
for f in sorted(client.glob('*.luau')):
 s=f.read_text(encoding='utf-8-sig')
 funcs=re.findall(r'^function\s+([\w.:]+\([^\n)]*\))',s,re.M)
 if f.stat().st_size<250000 and (funcs or 'Gui' in s):
  add('Modules',f.name.split('.')[0],str(len(funcs))+' public functions' if funcs else 'Client script','',f.name[:-5],kind='Source')
  db[-1]['functions']=funcs
for a in db:
 if a['file']:assert (base/a['file']).is_file()
 if a['src']:assert (client/(a['src']+'.luau')).is_file(),a['src']
(base/'index.js').write_text('window.library='+json.dumps(db),encoding='utf8')
print({k:sum(a['group']==k for a in db) for k in sorted(set(a['group'] for a in db))})
