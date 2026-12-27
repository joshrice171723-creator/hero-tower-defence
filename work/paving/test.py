from pathlib import Path
from xml.etree import ElementTree as ET
import sys, math, re, subprocess
here = Path(__file__).resolve().parent
tools = Path('../../2026-12-25/thi/work/RC/tools/luau').resolve()
sys.path.insert(0,str(here.parent))
from paving import patch

def scripts(data):
    return {item.get('referent'): (item.findtext('Properties/string[@name="Name"]'),item.findtext('Properties/string[@name="Source"]')) for item in ET.fromstring(data).iter('Item') if item.get('class') in ('ModuleScript','Script','LocalScript')}

data=(Path.home()/'Downloads'/'Hero Tower Defence v03.30 PRIVATE.rbxlx').read_bytes()
before=scripts(data)
after=scripts(patch(data))
assert before.keys()==after.keys()
changed={v[0]:(before[k][1],v[1]) for k,v in after.items() if v!=before[k]}
assert set(changed)=={'Alpine','WinterArt','World'}
files=[]
for name,(_,updated) in changed.items():
    file=here/(name+'.luau')
    file.write_text(updated,encoding='utf8')
    files.append(file)
subprocess.run([tools/'luau-compile.exe','--null',*files],check=True)
code=changed['World'][1]
segs=code.split('local laneSegments={')[1].split('    }')[0]
rows=re.findall(r'\{(-?\d+),(-?\d+),(-?\d+),(-?\d+),true,(true|false)\}',segs)
assert len(rows)==6
length=0
panels=0
for x0,z0,x1,z1,sun in rows:
    d=math.hypot(int(x1)-int(x0),int(z1)-int(z0))
    n=math.floor(d/22+.5)
    length+=d
    panels+=n
    dx=d/n
    ends=[(i*dx,(i+1)*dx) for i in range(n)]
    assert math.isclose(ends[-1][1],d)
    assert all(a[1]==b[0] for a,b in zip(ends,ends[1:]))
print(f'{panels} panels over {length:.3f} studs, {panels-12} unmarked, 12 emblem')
assert 'Lane setts' not in code and 'roadInset' not in code
case='''
local Vector3={new=vector.create}
local Color3={fromRGB=vector.create}
'''
for name,src in zip(['old','new'],changed['Alpine']):
    body=src.split('-- A battered granite')[0].replace('.Unit', '.Unit')
    body=re.sub(r'(\b\w+|\(center-a\))\.Unit',r'vector.normalize(\1)',body)
    body=re.sub(r'([\w\[\]]+):Lerp\(',r'vector.lerp(\1,',body)
    case+=f'local function {name}()\n'+body+'return Alpine.flags\nend\n'
case+='''
local function measure(draw,moon,plain)
    local vertices,triangles={},{}
    local peak=0
    local function v(pos,color)
        assert(pos.X>=0 and pos.X<=20 and pos.Z>=0 and pos.Z<=20)
        peak=math.max(peak,pos.Y)
        table.insert(vertices,tostring(pos).." "..tostring(color))
        return #vertices
    end
    local function face(a,b,c)
        assert(vertices[a] and vertices[b] and vertices[c])
        table.insert(triangles,""..a..","..b..","..c)
    end
    draw(nil,v,face,moon,plain)
    print(moon and "Moon" or "Sun",plain and "unmarked" or "emblem",#vertices,#triangles,peak)
    assert(peak<0.2)
    return table.concat(vertices,"|")..table.concat(triangles,"|")
end
for _,moon in {true,false} do
    local orig=measure(old(),moon,false)
    assert(orig==measure(new(),moon,false))
    assert(orig~=measure(new(),moon,true))
end
'''
test=here/'test.luau'
test.write_text(case,encoding='utf8')
subprocess.run([tools/'luau.exe',test],check=True)
