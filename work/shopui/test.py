from pathlib import Path
p=Path('work/DuelDraft.luau')
s=p.read_text(encoding='utf8')
s=s.replace('local category = {}','local category,storefront = {},{}').replace('do category[code]=group end','do\n		category[code]=group\n		storefront[code]=U.storefronts[vendor]\n	end').replace('section(vendor)','section(storefront[v.code] or vendor)')
s=s.replace('local function switch(to,filter)','local function switch(to,filter)').replace('local key = {w,h,scrollKey()', 'local key = {w,h,scrollKey()')
p.write_text(s,encoding='utf8')
mock="""
local function vec(x,y) return {X=x,Y=y} end
local Vector2={new=vec}
local UDim2={fromScale=vec,new=vec,fromOffset=vec}
local UDim={new=vec}
local Color3={fromRGB=vec,new=vec}
local ColorSequence={new=vec}
local Enum=setmetatable({},{__index=function() return {} end})
local nodes={}
local function event() return {Connect=function(self,f) self.f=f end} end
local Instance={new=function(t,p)
 local b={Activated=event(),Destroying=event(),AbsoluteSize=vec(1366,768),AbsoluteWindowSize=vec(680,410),CanvasPosition=vec(0,0),GetPropertyChangedSignal=event,ClearAllChildren=function()end,FindFirstChild=function()end}
 if p then p[t]=b end
 table.insert(nodes,b)
 return b
end}
local U={storefronts={},gem=function()end,shade=function()end}
local Pieces={preview=function()end}
local Gallery={art=function()return nil,true,80 end}
local Icons={draw=function()end}
local Art={item=function()return true end}
local Faces={}
local Rules={tomes={tdex=true}}
local C={units={},items={tdex={desc="Gain agility"}}}
for _,id in {"ngme","nC12","n006","n00C","n00B"} do C.units[id]={shop={}} end
C.units.ngme.shop={"tdex"}
local Tiers={groups={{Free={"A","B","C"},Pass={"D"},Legendary={"E"}}}}
local function load()
"""
test="""
end
local result
local function click(name)
 for i=#nodes,1,-1 do local b=nodes[i] if b.Name==name and b.Activated.f then b.Activated.f() return end end
 error(name)
end
local team={name="Test",heroes={},gold=400,bag={"Shield"}}
local hero={code="A",name="Hero",items={"Boots","","","","",""},skills={},maxHp=100,maxMp=100}
local snapshot={teams={team,{name="Enemy"}},side=1,phase="draft",time=60,message="",options={},shop={{code="tdex",name="Book",vendor="Books",cost=100}}}
for _,id in {"A","B","C","D","E"} do table.insert(snapshot.options,{code=id,name=id,locked=id=="D"}) end
local refresh=load()({},function(...)result=table.concat({...},"/") end)
refresh(snapshot)
click("A") assert(result=="pick/A")
team.heroes={hero}
refresh(snapshot)
click("Filter2") click("D") assert(result=="pick/A")
click("Filter3") click("E") assert(result=="pick/E")
click("Item Shop") click("100 G") assert(result=="buy/1/tdex")
click("Backpack") click("Stash") assert(result=="stash/1/1")
click("Equip") assert(result=="equip/1/1")
click("Sell") assert(result=="sell/1/1")
for _,size in {vec(390,844),vec(720,320),vec(1024,768)} do
 nodes[1].AbsoluteSize=size
 click("Hero Shop") click("Filter1") click("Item Shop") click("Backpack")
end
print("Draft interactions and three resize paths passed")
"""
Path('work/shopui/check.luau').write_text(mock+s[s.index('local rgb ='):]+test,encoding='utf8')
