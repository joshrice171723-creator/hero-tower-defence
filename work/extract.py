import xml.etree.ElementTree as ET
from pathlib import Path
r=ET.parse('outputs/Hero Tower Defence v03.33.rbxlx')
d=Path("work/modules")
d.mkdir(exist_ok=True)
for p in r.iter("Properties"):
 name=p.findtext('string[@name="Name"]')
 src=p.findtext('string[@name="Source"]')
 if src and len(src)<500000 and name.isidentifier():
  (d/(name+'.luau')).write_text(src,encoding='utf8')
