from pathlib import Path
import sys,re
s=Path(sys.argv[1]).read_bytes().decode()
for n,m in re.findall(r'<string name="Name">([^<]+)</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',s,re.S):
 if n in ['BattleArt','TowerSpellFX','WeaponFX','ContactArt','Impact','CombatRibbons'] or 'TowerSpellFX.play' in m:
  print(n,len(m))
  Path('work/fx/'+n+'.lua').write_text(m,encoding='utf8')
