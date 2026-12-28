local function noop() end
local mt={}
local function V(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
mt.__add=function(a,b)return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__mul=function(a,b)return V(a.X*b,a.Y*b,a.Z*b)end
mt.__div=function(a,b)return a*(1/b)end
mt.__index=function(a,k)
 if k=="Dot" then return function(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
 if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
 if k=="Unit" then return a/a.Magnitude end
end
local Vector3={new=V}
local function typeof(a) return getmetatable(a)==mt and "Vector3" or type(a) end
local task={defer=noop,spawn=noop}
local catalog={heroes={{"a","b","c"},{"d","e","f"}},units={efon={speed=16}},items={}}
local tiers={team={},byCode={},groups={}}
for side,heroes in catalog.heroes do
 tiers.groups[side]={Free=heroes}
 for _,id in heroes do
  catalog.units[id]={range=120,speed=12}
  tiers.team[id]=side tiers.byCode[id]="Free"
 end
end
local wall=false
local map={spawn=function(i)return V((i-1)*6,0,0)end,clear=function()return not wall end,newCover=function()return {}end,
 floor=function()return 0 end,move=function(_,v)return v end,trace=noop}
local engine={}
local E
local swings={}
function engine.new(_,_,_,fx)
 local e={time=0,units={},heal=noop,recalc=noop,fx=fx,heroes={}}
 E=e
 function e.spawn(id,t)
  local u={code=id,t=t,name=id,uid=#e.units+1,range=120,cooldown=.8,items={},itemCds={},abilityCodes={},stunUntil=0,frozenUntil=0,rootUntil=0,channelUntil=0,slowUntil=0,nextHit=0,speed=12,regen=0,maxHp=100,maxMp=20,manaRegen=0,angle=0}
  table.insert(e.units,u) return u
 end
 function e.step() e.time=math.round(e.time*10+1)/10 e.heroDuel() end
 function e.hit(a,b,n) b.hp-=n return n end
 function e.duelSwing(a,b,p)
  a.nextHit=e.time+a.cooldown
  table.insert(swings,{at=e.time,p=p,from=a.t})
  if a.range>220 then e.fx("bolt",a.x,a.y,b.x,b.y,a.t,.25) end
  e.hit(a,b,p,"attack")
 end
 return e
end
local modules={Catalog=catalog,HeroTiers=tiers,HeroAccess={allowed=function()return true end},DuelMap=map,Engine=engine,
 Spells={hidden=function()return false end},Economy={spawned=noop,gear=noop,step=noop},DuelDrops={step=noop},
 DuelLedger={new=noop},DuelRating={pick=noop},Commerce={},SpellBook={}}
local refs=setmetatable({},{__index=function(_,k)return k end})
local function require(s)return modules[s] or {} end
local script={Parent=refs}
local game={BindToClose=noop,GetService=function()return {Shared=refs,IsStudio=function()return true end,PlayerAdded={Connect=noop},GetPlayers=function()return {}end}end}
local Server=(function()
-- BODY
end)()
local hub={leave=noop,join=noop}
local p={UserId=1,DisplayName="One"}
local other={UserId=2,DisplayName="Two"}
local users={[p]={inLobby=true,match=hub},[other]={inLobby=true,match=hub}}
local packet
local server=Server.new({hub=hub,users=users},{FireClient=function(_,who,data) if who==p then packet=data end end})
local function input(a,b,c)server:input(p,a,b,c)end
local function step(n)for i=1,n do server:step(.1) end end
local function ready(person,side)
 for _,id in catalog.heroes[side] do server:input(person,"pick",id) end
 server:input(person,"ready")
end
local function pvp()
 input("join",1,false) server:input(other,"join",1,false)
 ready(p,1) ready(other,2) step(1)
 assert(packet.phase=="fight")
end
local aim=V(1,0,0)
-- CASE
