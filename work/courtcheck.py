from court import patch
from pathlib import Path
import xml.etree.ElementTree as E,subprocess
base=next(Path("outputs").glob("*03.33*")).read_bytes()
data=patch(base)
dest=Path('work/court-check')
dest.mkdir(exist_ok=True)
for i in E.fromstring(data).iter("Item"):
 n=i.findtext('Properties/string[@name="Name"]')
 if n in ("Pieces","PlazaArt","DuelMap"):
  p=dest/(n+".luau")
  p.write_text(i.findtext('Properties/string[@name="Source"]'),encoding="utf8")
  subprocess.run(["../../2026-12-25/thi/work/RC/tools/luau/luau-compile.exe","--null",p],check=True)
  print(n)
