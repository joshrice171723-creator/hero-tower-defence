from pathlib import Path
import xml.etree.ElementTree as ET
import subprocess,tempfile
import presets, teamplay
tool=Path('../../2026-12-25/thi/work/RC/tools/luau').resolve()
base=next(Path('outputs').glob('*33.rbxlx')).read_bytes()
def sources(data):
    return {x.findtext('string[@name="Name"]'):x.findtext('string[@name="Source"]') for x in ET.fromstring(data).iter('Properties')}
s=sources(base)['DuelServer']
data=presets.patch(teamplay.patch(base))
scripts=sources(data)
with tempfile.TemporaryDirectory(dir='work') as d:
    for module in ['DuelServer','DuelDraft','Commerce']:
        path=Path(d)/(module+'.luau')
        path.write_text(scripts[module],encoding='utf8')
        subprocess.run([tool/'luau-compile.exe','--null',path],check=True)
    test="""
local Tiers={team={a=1,b=1,c=1,d=2,locked=1}}
local function allowed(_,code) return code~="locked" end
local Rules={tomes={book=true}}
local function team(p,side) return {p=p,side=side,gold=5000,heroes={},bag={}} end
local function hero(E,t,code)
    local u={code=code,items={},duelBooks={},alive=true,hp=1,maxHp=1,maxMp=1,itemTimers={},itemCds={},tomeCost=0}
    table.insert(E.heroes,u)
    return u
end
local Economy={gear=function() end}
function Economy.buy(E,u,code)
    local price=if code=="costly" then 6000 else 100
    if u.gold<price then return false end
    u.gold-=price
    if not Rules.tomes[code] then
        for j=1,6 do if not u.items[j] then u.items[j]={code=code} break end end
    end
    return true
end
function Economy.reorder(E,u,i,j) u.items[j],u.items[i]=u.items[i],nil return true end
local vendors={book=1,gear=1,costly=1}
local m={phase="draft",E={heroes={},remove=function() end,time=1},stalls={{uid=1}}}
"""
    src=scripts['DuelServer']
    test+=src[src.index('local function slot('):src.index('local function dropGear')]
    test+=presets.server[presets.server.index('local function capture'):presets.server.index('local function annotate')]
    test+="""
local t=team({},1)
for i,code in {"a","b","c"} do t.heroes[i]=hero(m.E,t,code) end
assert(purchase(m,t,1,"book"))
assert(purchase(m,t,2,"gear"))
assert(purchase(m,t,2,"gear"))
transfer(m,t,"stash",2,1)
local b=capture(t)
assert(restore(m,t,b))
assert(t.gold==4700 and #t.bag==1 and t.heroes[2].items[2].code=="gear" and t.heroes[1].tomeCost==100)
local first=t.heroes[1]
for _,code in {"locked","d","b"} do
    b.heroes[1].code=code
    assert(not restore(m,t,b))
end
b.heroes[1].code="a"
for _,code in {"book","costly","unknown"} do
    b.heroes[1].gear[1]=code
    assert(not restore(m,t,b))
end
assert(#m.E.heroes==3 and first==t.heroes[1] and t.gold==4700)
print("Validated restore, bag, slot holes, book and invalid presets")
"""
    path=Path(d)/'preset-test.luau'
    path.write_text(test,encoding='utf8')
    subprocess.run([tool/'luau.exe',path],check=True)

