"""Exercise the production sidebar with GUI stand-ins. Run from repo root."""
from pathlib import Path
import os, subprocess, tempfile
draft=next(Path("live").rglob("DuelDraft.luau")).read_text()
src="""
local slot,page,pinned=1,2,false
local canvas,ink,gold,dim,night,slate,panel,teal,edge,center,right={},"ink","gold"
local C={items={tdx2={name="Agility"}},units={A={primary="agi"},B={},C={}}}
local Enum={Font={},TextXAlignment={}}
local buttons,labels={},{}
local function noop() end
local drawHero,refresh,switch,inspectSlot=noop,noop,noop,noop
local function place(o,x,y,w,h)
 assert(x>=0 and y>=0 and w>0 and h>0)
 o.x,o.y,o.w,o.h=x,y,w,h
 return o
end
local function box(parent,name,c,t,fn)
 local b={Parent=parent,activate=fn,GetDescendants=function() return {} end}
 if fn then buttons[name]=b end
 return b
end
local function label(p,value)
 local l={Text=value}
 table.insert(labels,l)
 return l
end
local Instance={new=function()return {} end}
local Vector2,UDim2={new=noop},{fromOffset=noop}
local rgb=noop
""" + draft[draft.index("    local previewTome"):draft.index("    local function renderContents")] + """
local stats={health=900,mana=300,low=49,high=59,dps=55.1,rate=1,armor=3,speed=23,chance=0,str=10,agi=10,int=10}
local team={heroes={}}
for i,code in {"A","B","C"} do
 team.heroes[i]={code=code,name=code,level=10,loadoutStats=stats,preview={tdx2={low=54,high=64,agi=15}}}
end
for _,size in {{390,750},{440,320},{667,375},{844,390},{1024,768},{1738,768}} do
 local w,h=size[1],size[2]
 local mobile=math.min(w/1672,h/941)<.68
 local function render()
  buttons,labels={},{}
  if not mobile then heroCard(team,62,208,518,592,false)
  elseif w<440 then heroCard(team,5,100,w-10,104,true)
  else heroCard(team,5,100,math.clamp(math.floor(w*.29),156,240),h-104,true) end
  for name,b in buttons do
   assert(b.w>=44 and b.h>=44,name)
   for n,v in buttons do
    if v~=b and v.Parent==b.Parent then
     assert(b.x+b.w<=v.x or v.x+v.w<=b.x or b.y+b.h<=v.y or v.y+v.h<=b.y,name..n)
    end
   end
  end
 end
 slot=1
 for _,step in {{"Previous",3},{"Next",1},{"Slot2",2},{"Slot3",3},{"Slot1",1}} do
  render()
  buttons[step[1]].activate()
  assert(slot==step[2] and not pinned)
 end
 previewTome("tdx2")
 local found=false
 for _,v in labels do if v.Text=="49–59 → 54–64" then found=true end end
 assert(found and stats.low==49)
 previewTome()
 print("PASS card",w,h)
end
"""
with tempfile.TemporaryDirectory(dir="tests/duel") as folder:
    path=Path(folder).resolve().relative_to(Path.cwd())/"card.luau"
    path.write_text(src,encoding="utf8")
    runner=[os.environ["LUAU"]] if "LUAU" in os.environ else ["node","tests/duel/run.mjs"]
    subprocess.run([*runner,str(path)],check=True)
