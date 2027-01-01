import {LuauState} from '../recovery/node_modules/luau-web/src/index.js';
import fs from 'node:fs';
const dir=new URL('../checkpoint-r8/source/',import.meta.url);
const local=new URL('./',import.meta.url);
const src=(prefix,patched=false)=>fs.readFileSync(new URL(fs.readdirSync(patched?local:dir).find(n=>n.startsWith(prefix+'-')&&n.endsWith('.luau')),patched?local:dir),'utf8');
const wrap=s=>'(function()\n'+s+'\nend)()';
const setup=`local function require(x)return x end
local Rect={new=function(a,b,c,d)return {Min={X=a,Y=b},Max={X=c,Y=d}} end}
local Kits=${wrap(src('RingKits'))}
local Terrains=${wrap(src('RingTerrains'))}
local script={Parent={RingTerrains=Terrains}}
local Motion=${wrap(src('RingMotion'))}
script.Parent.RingMotion=Motion
local Stage=${wrap(src('RingStage',true))}
script.Parent.RingMechanics=${wrap(src('RingMechanics',true))}
local Engine=${wrap(src('RingEngine',true))}(Stage,Kits)
`;
const checks=`local n=0
local function ok(v,why) assert(v,why);n+=1 end
local function fight()
 local s=Engine.new(18,{"Hmkg","Vesp"})
 Engine.enableSky(s,true,1734)
 for i,p in s.players do p.cooldownsOnly=true end
 for t=1,30 do Engine.step(s,{{},{}}) end
 return s
end
local s=fight()
ok(#Engine.skyCatalog==24,"24 entries")
ok(s.sky.next==480,"spawn cadence")
for t=31,480 do Engine.step(s,{{},{}}) end
ok(#s.sky.drops==1,"drop exists")
local d=s.sky.drops[1]
ok(d.ready-d.fall==42 and d.fall-d.born==72,"warning & descent")
for t=481,d.ready do Engine.step(s,{{},{}}) end
local p=s.players[1]
p.x,p.y,p.vx,p.vy,p.action,p.ground=d.x,d.land-2,0,0,"idle",d.ground
Engine.step(s,{{attack=true,manual=true},{}})
ok(p.skyHeld and p.skyHeld.item==d.item,"primary takes nearby landed drop")
ok(#s.sky.drops==0 and p.attackBuffer==0 and not p.moveKey,"pickup suppresses old attack")
for t=1,18 do Engine.step(s,{{},{}}) end
p.skyHeld={item=1,uses=4,expires=s.tick+900};p.skyNext=0
p.x,p.y,p.vx,p.vy,p.action,p.ground=0,-11,0,0,"idle",1
local q=s.players[2]
q.x,q.y,q.vx,q.vy,q.action,q.ground=10,-11,0,0,"idle",1
q.invuln=0
local prior=q.pct
Engine.step(s,{{attack=true,manual=true,x=1},{}})
ok(p.skyHeld.uses==3,"finite use")
for t=1,11 do Engine.step(s,{{},{}}) end
ok(q.pct>prior,"melee impact through real engine")
ok(not p.moveKey,"no hero basic leaked")
local x=fight();local y=fight()
for t=31,1200 do Engine.step(x,{{},{}});Engine.step(y,{{},{}}) end
ok(x.sky.seed==y.sky.seed and x.sky.drops[1].item==y.sky.drops[1].item,"deterministic stream")
local disabled=Engine.new(18,{"Hmkg","Vesp"})
for t=1,500 do Engine.step(disabled,{{},{}}) end
ok(disabled.sky==nil,"off by default")
-- Test each authored item from a held-state fixture through the real primary
-- input path; this isolates behavior without requiring 24 random rolls.
for id,item in Engine.skyCatalog do
 local a=fight()
 local p,q=a.players[1],a.players[2]
 p.x,p.y,p.vx,p.vy,p.ground,p.action=0,-11,0,0,1,"idle"
 q.x,q.y,q.vx,q.vy,q.ground,q.action=8,-11,0,0,1,"idle"
 p.skyHeld={item=id,uses=item[3],expires=a.tick+900}
 p.skyNext=0
 if id==17 then p.ground=nil;p.y=8;p.vy=-30;p.action="fall" end
 if id==16 then p.pct=45 end
 if id==15 then p.shield=25 end
 local jumpBefore=p.airJump
 Engine.step(a,{{attack=true,manual=true,x=1},{}})
 ok(#a.sky.effects>=1,"activation "..item[1])
 ok(not p.skyHeld or p.skyHeld.uses==item[3]-1,"finite activation "..item[1])
 ok(p.attackBuffer==0 and not p.moveKey,"arbitration "..item[1])
 if id==16 then ok(p.pct==31,"heal") end
 if id==15 then ok(p.shield>40,"ward") end
 if id==17 then ok(p.skyFeather and p.airJump==jumpBefore and p.vy>-30,"feather never resets jump") end
 if id==13 or id==14 then ok(p.skyBarrier~=nil,item[1].." barrier") end
 if id==20 then
  Engine.step(a,{{},{}})
  ok(a.sky.effects[1].platformID~=nil,"temporary seed platform identity")
 end
 for i=1,105 do Engine.step(a,{{},{}}) end
 if id==1 or id==2 or id==3 or id==5 or id==6 or id==7 or id==8 or id==9 or id==10 or id==11 or id==12 then
  ok(q.pct>0,"real damage "..item[1])
 end
 ok(a.winner==nil,"bounded utility "..item[1])
end
-- Mechanics-specific collision/ownership exercises.
local function position(a,x1,x2)
 local p,q=a.players[1],a.players[2]
 p.x,p.y,p.vx,p.vy,p.ground,p.action=x1,-11,0,0,1,"idle"
 q.x,q.y,q.vx,q.vy,q.ground,q.action=x2,-11,0,0,1,"idle"
 return p,q
end
local function give(s,p,id)
 p.skyHeld={item=id,uses=Engine.skyCatalog[id][3],expires=s.tick+900};p.skyNext=0
end
do
 local s=fight();local p,q=position(s,0,19)
 give(s,p,4)
 Engine.step(s,{{attack=true,manual=true,x=1},{}})
 for i=1,55 do Engine.step(s,{{},{}}) end
 ok(q.pct>0,"Pop Orb actual timed collision")
end
for id=13,14 do
 local s=fight();local p,q=position(s,-10,10)
 give(s,p,2);give(s,q,id)
 Engine.step(s,{{attack=true,manual=true,x=1},{attack=true,manual=true,x=-1}})
 for i=1,55 do Engine.step(s,{{},{}}) end
 ok(q.pct==0 and q.skyBarrier==nil,"projectile intercepted "..id)
 if id==14 then ok(p.pct>0,"Mirror reflects against original shooter") end
end
do
 local s=Engine.new(18,{"Emoo","Hmkg"})
 Engine.enableSky(s,true,123)
 for _,p in s.players do p.cooldownsOnly=true end
 for i=1,30 do Engine.step(s,{{},{}}) end
 local p,q=position(s,-25,25)
 local firstShot,blocked=false,false
 for t=1,80 do
    if #s.shots>0 and not firstShot then firstShot=true;q.skyBarrier={kind="parasol",expires=s.tick+100,face=-1} end
    Engine.step(s,{{attack=t<=18,manual=true,x=1},{}})
    for _,e in s.events do if e.kind=="stop" and e.result=="blocked" then blocked=true end end
    if blocked then break end
 end
 ok(firstShot,"native bow actually fired")
 ok(blocked and q.pct==0 and q.skyBarrier==nil,"parasol blocks native bow contact")
end
do
 local s=fight();local p,q=position(s,0,18)
 give(s,p,20)
 Engine.step(s,{{attack=true,manual=true},{}})
 local e=s.sky.effects[1]
 q.x,q.y,q.vy,q.ground,q.action=0,e.y+6,-32,nil,"fall"
 for i=1,15 do Engine.step(s,{{},{}}) end
 ok(q.ground==e.platformID,"Root Seed is actual collidable platform")
end
do
 local s=fight();local p,q=position(s,0,18)
 give(s,p,19)
 Engine.step(s,{{attack=true,manual=true},{}})
 q.x,q.y,q.vy,q.ground,q.action=0,-6,-40,nil,"fall"
 q.airJump,q.spareJump,q.recovery=false,false,false
 for i=1,8 do Engine.step(s,{{},{}}) end
 ok(q.vy>20 and not q.airJump and not q.recovery,"spring bounce with no restored aerial resources")
end
do
 local s=fight();local p,q=position(s,0,18)
 give(s,p,23)
 Engine.step(s,{{attack=true,manual=true,x=1},{}})
 for i=1,25 do Engine.step(s,{{},{}}) end
 local e=s.sky.effects[1]
 p.x,p.y,p.vx,p.ground,p.action=e.x,e.y-1,20,1,"idle"
 local a=fight();local z=position(a,e.x,18)
 z.vx=20
 Engine.step(s,{{},{}})
 Engine.step(a,{{},{}})
 ok(p.vx>z.vx and p.skyGlaze,"Glaze actually lowers local braking")
end
-- Hold-to-pickup cannot fire the item or the hero basic on subsequent ticks.
local a=fight()
local p,q=a.players[1],a.players[2]
p.x,p.y,p.ground,p.action=0,-11,1,"idle"
a.sky.drops={{serial=1,item=2,x=0,y=-9,land=-9,born=0,fall=0,ready=0,expires=900,ground=1}}
Engine.step(a,{{attack=true,manual=true},{}})
for i=1,35 do Engine.step(a,{{attack=true,manual=true},{}}) end
ok(p.skyHeld and p.skyHeld.uses==5 and not p.moveKey,"hold edge stays consumed")
Engine.step(a,{{},{}})
Engine.step(a,{{heavy=true,manual=true,x=1},{}})
ok(p.skyHeld==nil and a.sky.effects[1].kind=="toss","heavy throws and consumes")
-- Two same-tick contenders use the distance/serial rule, never double-own.
local a=fight()
for _,p in a.players do p.x,p.y,p.ground,p.action=0,-11,1,"idle" end
a.sky.drops={{serial=1,item=1,x=0,y=-9,land=-9,born=0,fall=0,ready=0,expires=900,ground=1}}
Engine.step(a,{{attack=true,manual=true},{attack=true,manual=true}})
ok(not a.players[1].skyHeld and a.players[2].skyHeld~=nil,"fair deterministic tie")
ok(#a.sky.drops==0,"no duplication")
local count=0
for id=1,#Stage.names do
 local a=Engine.new(id,{"Hmkg","Vesp"})
 Engine.enableSky(a,true,123)
 a.tick=479
 Engine.step(a,{{},{}})
 for _,d in a.sky.drops do
  local safe=false
  for _,r in Stage.sample(id,a.time,a.ringMap) do
   if r.id==d.ground and d.x>=r.a+3 and d.x<=r.b-3 then safe=true end
  end
  ok(safe,"map safe "..tostring(id));count+=1
 end
end
print("safe initial drop positions on "..count.." of "..#Stage.names.." arenas (others conservatively skipped)")
local ascents,followed=0,0
for _,time in {0,8,21,45,68,103,145} do
 local a=Engine.new(71,{"Hmkg","Vesp"})
 Engine.enableSky(a,true,123)
 a.tick=math.floor(time*60)
 a.time=a.tick/60
 a.sky.next=a.tick+1
 for _,p in a.players do p.respawn=800 end
 Engine.step(a,{{},{}})
 if #a.sky.drops>0 then
  ascents+=1
  local d=a.sky.drops[1]
  local serial,ground,initial=d.serial,d.ground,d.land
  for t=1,114 do
   Engine.step(a,{{},{}})
   local cur=a.sky.drops[1]
   if not cur then break end
   ok(cur.serial==serial and cur.ground==ground,"ascent stable drop anchor")
   local f=Stage.frame(71,a.time,a.ringMap)
   local r=f.byID[ground]
   ok(r and cur.x>=r.a+3 and cur.x<=r.b-3 and cur.land>f.lavaY+14,"ascent safe active drop")
   if t==114 and time>=8 then
    ok(cur.land<initial,"ascent drop follows camera")
    followed+=1
   end
  end
 end
end
ok(ascents>=5 and followed>=3,"multi-chunk ascent item coverage")
print("ascent drop windows / followed full descent",ascents,followed)


local v3Count=0
for id=18,92 do
 if Stage.supportsV3(id) then
  local a=Engine.new(id,{"Hmkg","Vesp"},true)
  Engine.enableSky(a,true,123)
  a.tick,a.time=479,479/60
  for _,p in a.players do p.respawn=800 end
  Engine.step(a,{{},{}})
  local f=Stage.frame(id,a.time,a.ringMap)
  ok(f.v3,"V3 fixture is actual stage")
  for _,d in a.sky.drops do
   local r=f.byID[d.ground]
   ok(r and not r.hazard and not r.warning and d.x>=r.a+3 and d.x<=r.b-3,"safe V3 sky placement")
   v3Count+=1
  end
 end
end
ok(v3Count>=65,"V3 stage item coverage")
print("safe V3 item placements",v3Count)
return n`;
const st=await LuauState.createAsync();
for(const p of ['RingEngine','RingSessions','ArenaCombat','RingView','RingClient']) {st.loadstring(src(p,true),'compile '+p,true);console.log('COMPILES',p)}
console.log('assertions',await st.loadstring(setup+checks,'tests',true)());
