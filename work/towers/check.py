import re,sys,pathlib
from pathlib import Path
import xml.etree.ElementTree as ET
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root.parent))
from towers import patch,BATTERIES
game=Path.home()/'Downloads/Hero Tower Defence v03.30 PRIVATE.rbxlx'
orig=game.read_bytes()
data=patch(orig)
assert sum(a!=b for a,b in zip(orig.splitlines(),data.splitlines()))==44
dest=root/'headless'
dest.mkdir(exist_ok=True)
src={}
for item in ET.fromstring(data).iter('Item'):
    name=item.findtext('Properties/string[@name="Name"]')
    code=item.findtext('Properties/string[@name="Source"]')
    if name and code and name not in src:src[name]=code
def convert(text):
    text=re.sub(r'local \w+\s*=\s*game:GetService\("ReplicatedStorage"\)\.Shared\s*\n','',text)
    return re.sub(r'require\((?:script\.Parent|S|Shared|game:GetService\("ReplicatedStorage"\)\.Shared)\.(\w+)\)',r'require("./\1")',text)
stack=['Engine']
seen=set()
while stack:
    k=stack.pop()
    if k in seen: continue
    text=convert(src[k])
    (dest/(k+'.luau')).write_text(text,encoding='utf-8')
    seen.add(k)
    stack.extend(re.findall(r'require\("\./(\w+)"\)',text))
print('Extracted',sorted(seen))
old=(root/'old_Layout.luau').read_text()
for code,team,ox,oy,x,y in BATTERIES:
    item=f'{{"{code}",{team},{x},{y},270,"unit"}}'
    assert src['Layout'].count(item)==1 and old.count(item)==1
print('All 44 rows match exact original tower coordinates.')
entries='return {\n'+''.join(f'    {{"{k}",{t},{x},{y}}},\n' for k,t,_,_,x,y in BATTERIES)+'}'
(dest/'Positions.luau').write_text(entries)
