"""Exercise the real input dispatch, learned spell slots and delayed arrows."""
from pathlib import Path
exec(Path('tests/duel/parity.py').read_text().split('\nrun("""')[0])
fixture=fixture.replace("return Server\n","Server.fixture={init=initDraft,hero=hero}\nreturn Server\n")
run("""
local suite=Server.fixture
local direct,manual,fallback=0,0,0
for side,ids in C.heroes do
 for _,code in ids do
  local match={phase="draft"}
  suite.init(match)
  local u=suite.hero(match.E,{p=p,side=side,heroes={},gold=5000,bag={},active=1},code)
  local i=u.secondarySlot
  if u.manualRazor then
   assert(u.abilityCodes[i]=="AOcr" and u.manualRazor.b==4,code)
   manual+=1
  elseif i then
   assert(u.skills[i]>0 and modules.SpellBook[u.abilityCodes[i]].target~="passive",code)
   direct+=1
  else
   assert(table.find({"H00P","Hamg","E00A","H00U"},code),code)
   fallback+=1
  end
 end
end
print("PASS roster bindings",direct,manual,fallback)
assert(direct==43 and manual==3 and fallback==4)

-- Tower Defence must still roll the learned passive, even if passed a multiplier.
local td=new({},"Warmup")
td.time=3600
local hunter=td.spawn("HC08",2,0,0)
local target=td.spawn("HC10",1,72,0)
hunter.level,hunter.skillPoints=10,100
for i in hunter.abilityCodes do while modules.Spells.learn(td,hunter,i) do end end
td.recalc(hunter)
local procs=0
math.randomseed(19)
for i=1,100 do
 local n,critical=modules.Spells.onDamage(td,hunter,target,10,"attack",false,2)
 assert(n==(critical and 40 or 10))
 if critical then procs+=1 end
end
assert(procs>0 and procs<100)
print("PASS TD passive roll retained, seeded critical count",procs)

input("join",1,false) server:input(other,"join",1,false)
input("changeFaction") server:input(other,"changeFaction")
for _,code in {"HC08","Ulic","UC28"} do input("pick",code) end
for _,code in {"HC10","OC27","H00P"} do server:input(other,"pick",code) end
input("ready") server:input(other,"ready") step(1)
assert(packet.phase=="fight")
local u,v=E.contestants[1],E.contestants[2]
local function view() return packet.teams[1].heroes[1] end
assert(u.code=="HC08" and v.code=="HC10")
local slot=u.secondarySlot
assert(u.manualRazor.a==15 and view().skills[slot].mode=="HOLD")
for i=1,100 do
 local n,critical=modules.Spells.onDamage(E,u,v,10,"attack",false)
 assert(not critical and n>0)
end
input("release",aim,u.code)
input("secondary",aim,"Ulic")
assert(not u.intent and not u.chargeStart)
input("secondary",aim,u.code)
step(4) input("release",aim,u.code)
assert(not u.intent and not u.chargeStart)
input("secondary",aim,u.code)
step(5) input("swap",2) step(7) input("swap",1) step(7)
input("release",aim,u.code)
assert(E.contestants[1]==u and not u.intent and not u.chargeStart)
print("PASS no forged, early or stale release")

local before=v.hp
local away=V(0,0,-1)
input("attack",away)
step(1)
assert(u.intent and u.intent.freeAim and packet.fighters[1].wind and not packet.fighters[1].threat)
step(2)
local misses=0
for _,fx in packet.fx do
 if fx.freeAim then
  assert(fx.kind=="bolt" and fx.sourceCode=="HC08" and fx.target.Z<fx.pos.Z)
  misses+=1
 end
end
assert(misses==1 and v.hp==before and u.nextHit>E.time)
step(20)
assert(v.hp==before)
print("PASS free shot, draw and one attributed arrow without rival damage")

local function shot(ticks)
 v.hp=v.maxHp
 local expected=math.min(4,math.floor(ticks/5))
 if ticks==0 then
  input("attack",aim)
  assert(u.intent and not u.intent.razor)
 else
  input("secondary",aim,u.code)
  step(ticks)
  assert(view().razorTier==expected,tostring(view().razorTier))
  input("attack",aim) assert(not u.intent)
  input("release",aim,u.code)
  assert(u.intent and u.intent.razor==expected and not u.chargeStart)
 end
 math.randomseed(42)
 local launches=0
 for j=1,12 do
  step(1)
  for _,e in packet.fx do
   if e.arrow then
    launches+=1
    assert(e.sourceCode=="HC08" and e.source==1 and e.target.Y>v.pos.Y)
   end
   if e.kind=="contact" then
    assert(launches==1)
    assert(e.razor==(ticks>0 and expected or nil))
    assert(e.sourceCode=="HC08" and e.critical==(expected>1))
    return e.amount
   end
  end
 end
 error("no arrow contact")
end
local base=shot(0)
for _,n in {5,10,15,20,26} do
 step(110)
 local hit=shot(n)
 local tier=math.min(4,math.floor(n/5))
 print("Quill",n/10,tier,hit,base)
 assert(math.abs(hit-tier*base)<.001)
 if tier>=2 then
  assert(view().skills[slot].cd>0)
  input("secondary",aim,u.code) assert(not u.chargeStart)
 end
 step(12)
 assert(math.abs(shot(0)-base)<.001)
end
step(110)
input("attack",aim)
step(6)
input("secondary",aim,u.code)
step(5)
assert(u.nextHit>E.time)
input("release",aim,u.code)
assert(u.intent and u.intent.razor==1)
step(6)
assert(u.cds[slot]>E.time)
input("attack",aim)
assert(u.intent and not u.intent.razor)
print("PASS independent Razor Edge tiers, cooldown and normal arrows")
step(15)
local reverse=V(-1,0,0)
server:input(other,"secondary",reverse,v.code)
step(1)
assert(v.abilityCodes[v.secondarySlot]=="AOsh" and math.abs(v.cds[v.secondarySlot]-E.time-7.9)<.001)
server:input(other,"swap",3) step(7)
local heavy=E.contestants[2]
assert(heavy.code=="H00P" and not heavy.secondarySlot)
server:input(other,"secondary",reverse,heavy.code) step(10)
server:input(other,"release",reverse,heavy.code)
assert(heavy.intent and heavy.intent.power>0 and not heavy.intent.razor)
print("PASS learned spell cooldown and fallback power")
""")
fixture=fixture.replace('local hub={','local function testSpell(code,side)\nlocal hub={')
run("""
input("join",1,false) server:input(other,"join",1,false)
if side==2 then input("changeFaction") end
server:input(other,"changeFaction")
input("pick",code)
local picked=1
for _,id in C.heroes[side] do
 if id~=code and picked<3 then input("pick",id) picked+=1 end
end
for _,id in {"HC10","OC27","H00P"} do server:input(other,"pick",id) end
input("ready") server:input(other,"ready") step(1)
local u=E.contestants[1]
assert(u.code==code)
local i=u.secondarySlot
if not i or u.manualRazor then return 0 end
input("secondary",aim,code)
assert(u.cds[i]>E.time,code.." "..u.abilityCodes[i])
return 1
end
local n=0
for side,ids in C.heroes do
 for _,code in ids do n+=testSpell(code,side) end
end
assert(n==43)
print("PASS server input and cooldown for all learned secondaries",n)
""")
client=next(Path('live').rglob('DuelClient.luau')).read_text()
helpers=client[client.index('local bagOpen=false'):client.index('local function fireSlot')]
keys=client[client.index('local keys=Enum.KeyCode'):client.index('UIS.WindowFocusReleased:Connect')]
q=Path('tests/duel/secondary.luau')
q.write_text("""
local sent={}
local function send(...) table.insert(sent,{...}) end
local hero={code="HC08",skills={{cd=0}},secondarySlot=1,razorMax=4}
local state={teams={{active=1,heroes={hero}}},side=1}
local phase,buttons,aim,heldAt,fire,chargeCode="fight",{},"aim"
local function signal() return {Connect=function(self,fn) self.emit=fn end} end
local UIS={InputBegan=signal(),InputEnded=signal(),IsKeyDown=function()return false end,GetFocusedTextBox=function()end}
local key=setmetatable({},{__index=function(t,i) return i end})
local Enum={KeyCode=key,UserInputType=key}
"""+helpers+keys+"""
local function button(kind,code) return {UserInputType=kind,KeyCode=code or "Unknown"} end
local down,up=UIS.InputBegan.emit,UIS.InputEnded.emit
local rmb=button("MouseButton2")
down(rmb,true) assert(#sent==0)
down(rmb,false) up(button("MouseButton1"))
assert(#sent==1 and sent[1][1]=="secondary" and sent[1][3]=="HC08")
up(button("MouseButton2"))
assert(#sent==2 and sent[2][1]=="release" and sent[2][3]=="HC08")
down(button("MouseButton1"),false)
assert(sent[3][1]=="attack")
down(button("Gamepad1","ButtonL2"),false)
up(button("Gamepad1","ButtonL2"))
assert(sent[4][1]=="secondary" and sent[5][1]=="release")
local finger=button("Touch")
startSecondary(finger)
up(button("Touch"))
assert(#sent==6)
up(finger)
assert(sent[7][1]=="release")
hero.skills[1].cd=2
down(rmb,false) up(rmb) assert(#sent==7)
hero.skills[1].cd=0
down(rmb,false) hero.code="HC10" up(rmb)
assert(#sent==8 and not heldAt)
hero.razorMax=nil
down(rmb,false) up(rmb)
assert(#sent==9 and sent[9][1]=="secondary" and sent[9][3]=="HC10")
print("PASS mouse, gamepad, independent touch release, cooldown and swapped hero input")
""")
subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
q.unlink()

# Run the production shot renderer against small deterministic Roblox value/instance fakes.
quill=Path('live/src/StarterPlayer/StarterPlayerScripts/DuelQuill.luau').read_text()
q.write_text(Path('tests/duel/arena.lua').read_text().split('local task=')[0]+"""
local now,alive,parts=0,0,0
local os={clock=function()return now end}
local Enum={Material={SmoothPlastic=1,Neon=2}}
local Color3={fromRGB=function(r,g,b)return {r,g,b} end}
local ColorSequence,NumberSequence={new=noop},{new=noop}
local frame={}
local function cf(x,y,z)
 local pos=type(x)=="table" and x or V(x,y,z)
 return setmetatable({Position=pos,LookVector=V(0,0,-1)},frame)
end
frame.__mul=function(a,b)return cf(a.Position+b.Position)end
local CFrame={new=cf,lookAt=cf}
local Instance={new=function(kind)
 if kind=="Part" then parts+=1 end
 if kind=="Folder" then alive+=1 end
 return {Enabled=true,GetChildren=function() return {} end,Destroy=function() alive-=1 end}
end}
local art=(function()
"""+quill+"""
end)()
local weight,draw,snap=art.sample(.03,nil,nil)
assert(weight==1 and draw==1 and snap==0)
weight,draw,snap=art.sample(nil,nil,.09)
assert(weight==1 and draw==0 and snap>.9)
assert(art.sample(nil,nil,.5)==0)
local scene={}
for i=1,30 do art.launch(scene,V(0,1,0),V(0,1,-12),.2,4,false) end
assert(alive==6 and parts==36)
art.step(.1) art.step(.21) art.step(.32)
assert(alive==0)
parts=0
art.launch(scene,V(0,1,0),V(0,1,-12),.2,1,true)
assert(parts==4 and alive==1)
art.step(nil) assert(alive==0)
print("PASS Quill draw/release curve, six-shot cap, trail expiry, reduced geometry and cleanup")
""")
subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
q.unlink()
