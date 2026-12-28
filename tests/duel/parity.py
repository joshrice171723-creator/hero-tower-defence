from pathlib import Path
exec(Path('tests/duel/pair.py').read_text().split('run("""')[0])
modules="""
modules.TerrainData={setDuel=noop}
modules.GroundSignals=setmetatable({},{__index=function() return noop end})
modules.Motion={reset=noop}
"""
for n in ['SpellBook','Catalog','Layout','ShopRules','CombatMath','Spells','Economy','Engine']:
 modules+='modules.'+n+'=(function()\n'+next(Path('live').rglob(n+'.luau')).read_text()+'\nend)()\n'
modules+="""
local C=modules.Catalog
local eco=modules.Economy
for side,ids in C.heroes do
 tiers.groups[side].Free=ids
 for _,id in ids do tiers.team[id]=side tiers.byCode[id]="Free" end
end
local new=modules.Engine.new
modules.Engine.new=function(...) E=new(...) return E end
"""
fixture=fixture.replace('local Server=(function()', modules+'local Server=(function()')
run("""
local id="HC10"
local ref=new({},"Warmup")
ref.time=3600
local base=ref.spawn(id,1,0,0)
eco.spawned(ref,base)
base.player=p
base.level,base.skillPoints,base.gold=10,100,5000
for j in base.abilityCodes do while modules.Spells.learn(ref,base,j) do end end
ref.recalc(base)
local dummy=ref.spawn(id,2,72,0)
dummy.level=10 ref.recalc(dummy)
local function trial(world,u,v)
 v.hp=v.maxHp
 math.randomseed(42)
 world.duelSwing(u,v,1)
 local loss=v.maxHp-v.hp
 assert(loss>0)
 return loss
end
local function buy(code)
 for vendor,data in C.units do
  if table.find(data.shop or {},code) then
   local shop=ref.spawn(vendor,0,0,0)
   assert(eco.buy(ref,base,code,shop.uid),code)
   return
  end
 end
 error(code)
end
input("join",1,false) server:input(other,"join",1,false)
local function select3(who,side)
 local ids=C.heroes[side]
 for _,code in {id,ids[1],ids[2]} do server:input(who,"pick",code) end
end
select3(p,1)
server:input(other,"changeFaction")
select3(other,1)
step(1)
local function compare(row)
 for _,k in {"str","agi","int","armor","maxHp","maxMp","speed","cooldown","damage","regen","manaRegen"} do
  assert(base[k]==row[k],k.." "..tostring(base[k]).." vs "..tostring(row[k]))
 end
end
local function verify(code)
 local u=packet.teams[1].heroes[1].loadoutStats
 local lo,hi=modules.CombatMath.damageBounds(C.units[id],base.damage)
 assert(u.low==lo and u.high==hi and u.health==base.maxHp and u.mana==base.maxMp and u.armor==base.armor)
 assert(u.str==base.str and u.agi==base.agi and u.int==base.int and u.rate==1/math.max(base.cooldown,.5))
 print(code,lo,hi,base.maxHp,base.maxMp,base.armor,base.cooldown,trial(ref,base,dummy),u.dps)
end
verify("base")
for _,code in {"tst2","tin2","tdx2","I000","I002"} do
 buy(code)
 local t=packet.teams[1]
 local h=t.heroes[1]
 local args={slot=1,hero=h.code,gold=t.gold,revision=t.revision}
 local delta=h.preview[code]
 local wrong=table.clone(args)
 wrong.slot=2
 input("buy",wrong,code) step(1)
 assert(packet.teams[1].gold==t.gold)
 input("buy",args,code) step(1) verify(code)
 local after=packet.teams[1]
 assert(after.gold<t.gold)
 if delta then
  for key,value in delta do assert(after.heroes[1].loadoutStats[key]==value,key) end
 end
 input("buy",args,code) step(1)
 assert(packet.teams[1].gold==after.gold,"duplicate purchase")
end
input("stash",1,1) step(1)
assert(packet.teams[1].heroes[1].loadoutStats.low==base.damage+2-60)
input("equip",1,1) step(1) verify("reequipped")
input("ready") server:input(other,"ready") step(1)
assert(packet.phase=="fight")
modules.Spells.step(ref,.1)
local u,v=E.contestants[1],E.contestants[2]
for n=1,3 do
 compare(u)
 local actual=trial(E,u,v)
 local expected=trial(ref,base,dummy)
 print("tag parity",n,actual,expected)
 assert(math.abs(actual-expected)<.00001)
 input("swap",2) step(7) assert(E.contestants[1]~=u)
 input("swap",1) step(7) assert(E.contestants[1]==u)
end
compare(u)
local function receipt(kind)
 for _,e in packet.fx do if e.kind==kind then return e end end
end
v.hp=v.maxHp
step(11)
input("attack",aim)
step(3)
local hit=receipt("contact")
assert(hit and hit.source==1 and hit.victim==2 and hit.amount>0)
assert(packet.fighters[2].hp==v.hp and packet.teams[2].heroes[1].hp==v.hp)
print("PASS confirmed hit, active opponent, new HP",hit.amount,v.hp)
step(10)
server:input(other,"guard",V(-1,0,0))
input("attack",aim) step(2)
assert(receipt("blocked") and not receipt("contact"))
step(10) input("attack",V(-1,0,0)) step(1)
assert(receipt("report").label=="AIM AT RIVAL")
step(6) input("attack",aim) server:input(other,"dash",aim) step(3)
assert(receipt("report").label=="MISS" and not receipt("contact"))
print("PASS directional block, invalid aim and dash miss")
step(8)
assert(u.abilityCodes[2]=="AEim")
input("cast",2,aim) step(1)
assert(u.burn and u.cds[2]<=E.time and packet.teams[1].heroes[1].skills[2].mode=="ON")
input("cast",3,aim) step(1)
assert(u.cds[3]>E.time)
local cd=packet.teams[1].heroes[1].skills[3].cd
input("cast",3,aim) step(2)
assert(u.burn and packet.teams[1].heroes[1].skills[3].cd<cd)
print("PASS real purchased tomes, stash, re-equip, repeated tag, actual damage and AEim toggle + AOsh cooldown",cd)
""")
fixture=fixture.replace("return Server\n","Server.fixture={init=initDraft,hero=hero,purchase=purchase,view=view}\nreturn Server\n")
run("""
local suite=Server.fixture
local count=0
local groups={str=0,agi=0,int=0}
local stalls={}
for _,id in C.heroes[1] do assert(C.units[id].primary) end
for a=-230,230,5 do for b=-150,150,5 do
 assert(modules.Layout.zone(a*12,1400+b*12)==0)
end end
for side,heroes in C.heroes do for _,code in heroes do
 local primary=C.units[code].primary
 groups[primary]+=1
 local ref=new({},"Warmup")
 ref.time=3600
 local td=ref.spawn(code,side,0,0)
 td.player=p
 eco.spawned(ref,td)
 td.level,td.skillPoints,td.gold=10,100,5000
 for i in td.abilityCodes do while modules.Spells.learn(ref,td,i) do end end
 ref.recalc(td)
 local match={phase="draft"}
 suite.init(match)
 local team={p=p,side=side,heroes={},gold=5000,bag={},active=1}
 local u=suite.hero(match.E,team,code)
 team.heroes[1]=u
 for _,item in {"tstr","tdex","tint","tst2","tdx2","tin2","I000"} do
  local old=td.damage
  local modifier=modules.ShopRules.tomes[item]
  for vendor,data in C.units do
   if table.find(data.shop or {},item) then
    local shop=ref.spawn(vendor,0,0,0)
    assert(eco.buy(ref,td,item,shop.uid),item)
    break
   end
  end
  assert(suite.purchase(match,team,1,item),item)
  local card=suite.view(team,match.E.time,true,match.E).heroes[1].loadoutStats
  local lo,hi=modules.CombatMath.damageBounds(C.units[code],td.damage)
  assert(card.low==lo and card.high==hi and card.health==td.maxHp and card.mana==td.maxMp)
  assert(math.abs(td.damage-old-(modifier[primary] or 0))<.001)
  for _,k in {"str","agi","int","armor","maxHp","maxMp","speed","cooldown","damage","regen","manaRegen"} do assert(td[k]==u[k],code..k) end
  count+=1
 end
end end
print("PASS neutral enlarged court grid, real TD stat parity checks",count,"heroes str/agi/int",groups.str,groups.agi,groups.int)
""")
