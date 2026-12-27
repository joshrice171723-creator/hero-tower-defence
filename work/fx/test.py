import sys,subprocess,re
from pathlib import Path
sys.path.insert(0,'work')
from fx import patch
s=patch(Path(sys.argv[1]).read_bytes()).decode()
for n,m in re.findall(r'<string name="Name">([^<]+)</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',s,re.S):
 if n in ['BattleArt','TowerSpellFX','CombatRibbons','Pieces']:
  p=Path('work/fx/'+n+'-test.lua')
  p.write_text(m,encoding='utf8')
  subprocess.run(['../../2026-12-25/thi/work/RC/tools/luau/luau-compile.exe',str(p)],stdout=subprocess.DEVNULL,check=True)
  print(n,'OK')
