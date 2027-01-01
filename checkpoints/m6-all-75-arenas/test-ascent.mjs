import {LuauState} from '../recovery/node_modules/luau-web/src/index.js';
import fs from 'node:fs';
const baseline=new URL('../checkpoint-r8/source/',import.meta.url),local=new URL('./',import.meta.url);
const src=(prefix,patched=false)=>{let d=patched?local:baseline;return fs.readFileSync(new URL(fs.readdirSync(d).find(n=>n.startsWith(prefix+'-')&&n.endsWith('.luau')),d),'utf8')};
const wrap=s=>'(function()\n'+s+'\nend)()';
const setup='local function require(x) return x end\nlocal Rect={new=function(a,b,c,d)return {Min={X=a,Y=b},Max={X=c,Y=d}} end}\n'
+'local Kits='+wrap(src('RingKits'))+'\nlocal Terrains='+wrap(src('RingTerrains'))+'\nlocal script={Parent={RingTerrains=Terrains}}\nlocal Motion='+wrap(src('RingMotion'))+'\nscript.Parent.RingMotion=Motion\n'
+'local OldStage='+wrap(src('RingStage'))+'\nlocal Stage='+wrap(src('RingStage',true))+'\nscript.Parent.RingMechanics='+wrap(src('RingMechanics',true))+'\nlocal Engine='+wrap(src('RingEngine',true))+'(Stage,Kits)\n';
const checks=String.raw`
local n=0
local function ok(v,m) assert(v,m);n+=1 end
local function eq(a,b,m) ok(a==b or type(a)=="number" and type(b)=="number" and math.abs(a-b)<1e-8,m) end
local function shape(f)
 local out={}
 for _,s in f do table.insert(out,table.concat({tostring(s.id),tostring(s.a),tostring(s.b),tostring(s.c),tostring(s.d),tostring(s.gravity),tostring(s.stable),tostring(s.oneWay)},":")) end
 return table.concat(out,";")
end
for id=1,92 do
 eq(Stage.names[id],OldStage.names[id],"stage name changed")
 if id~=71 then
  for _,t in {0,1,5,11,24,60,123} do
   eq(shape(Stage.sample(id,t,{})),shape(OldStage.sample(id,t,{})),"legacy stage geometry "..id)
  end
 end
end
local last=-1
local maxSegments=0
for t=0,6000 do
 local now=t/10
 local f=Stage.frame(71,now,{})
 ok(f.ascent and f.lavaY==-38 and f.scrollY>=last,"continuous climb")
 local ids={}
 for _,seg in f.segments do
  ok(not ids[seg.id] and seg.a<seg.b and f.byID[seg.id]==seg,"unique live geometry")
  ids[seg.id]=true
 end
 maxSegments=math.max(maxSegments,#f.segments)
 ok(#f.segments<=48,"bounded frame")
 for side=1,4 do
  local x,y=Stage.spawn(71,side,now,{})
  local verified=false
  for _,seg in f.segments do if x>=seg.a and x<=seg.b and math.abs(y-seg.c-3)<1e-7 then verified=true end end
  ok(verified and y>f.lavaY+8,"safe reserve spawn, slot "..side.." at "..now)
 end
 last=f.scrollY
end
local f0,f1=Stage.frame(71,9,{}),Stage.frame(71,10,{})
for _,a in f0.segments do
 local b=f1.byID[a.id]
 if b then eq(a.c-b.c,2.5,"platform scroll delta") end
end
ok(not Stage.frame(71,12,{lavaHigh=15}).ascent,"legacy survival scenario preserved")
local legacyScenario=Engine.new(71,{"Hmkg","Vesp"},false,15)
ok(legacyScenario.ringMap.legacyAscent and legacyScenario.ringMap.lavaHigh==15,"legacy scenario configured before initial spawn")
local legacyX,legacyY=OldStage.spawn(71,1,0,{lavaHigh=15})
ok(legacyScenario.players[1].x==legacyX and legacyScenario.players[1].y==legacyY,"legacy scenario start coordinates unchanged")

for _,t in {0,2,10,21} do
 eq(shape(Stage.sample(71,t,{lavaHigh=15})),shape(OldStage.sample(71,t,{lavaHigh=15})),"legacy survival geometry")
end
local function fresh(id)
 local s=Engine.new(id,{"Hmkg","Vesp"})
 for _,p in s.players do p.cooldownsOnly=true end
 for _=1,20 do Engine.step(s,{{},{}}) end
 return s
end
local s=fresh(18)
local p,q=s.players[1],s.players[2]
for i=1,115 do
 p.x,p.y,p.vx,p.vy,p.ground,p.action,p.invuln=96,0,0,0,nil,"fall",0
 Engine.step(s,{{manual=true},{}})
 ok(p.stocks==3,"no timed visible-edge KO")
end
ok((p.offscreenTicks or 0)>90,"old timeout elapsed")
p.x,p.y,p.vx,p.vy,p.ground,p.action,p.recovery,p.stun,p.hitstop=95,-1,0,0,nil,"fall",true,0,0
Engine.step(s,{{manual=true,x=-1,special=true},{}})
ok(p.vx<0 and p.vy>0 and not p.recovery,"directional recovery spends once")
for i=1,16 do Engine.step(s,{{manual=true,x=-1},{}}) end
ok(p.x<95 and p.stocks==3,"return remains possible")
p.x,p.y,p.vx,p.vy,p.ground,p.action=113,0,0,0,nil,"fall"
Engine.step(s,{{},{}})
ok(p.stocks==2 and p.respawn>0,"actual side blast line KO")
local led=fresh(18);p=led.players[1]
local right=Stage.sample(18,led.time,led.ringMap)[3]
p.x,p.y,p.vx,p.vy,p.ground,p.action,p.face,p.invuln=right.b+2,right.d-6.6,0,-1,nil,"fall",1,0
Engine.step(led,{{manual=true,x=-1},{}})
ok(p.ledge and p.face==-1,"back-facing inward input catches ledge")
Engine.step(led,{{manual=true,x=-1,y=1},{}})
for i=1,11 do Engine.step(led,{{manual=true,y=1},{}}) end
ok(p.ground and not p.ledge and not p.edgeRise,"actual mantle lands")
local cl=fresh(71)
p,q=cl.players[1],cl.players[2]
p.x,p.y,p.vx,p.vy,p.ground,p.action,p.invuln,p.stun,p.hitstop,p.pct=-51,-38.1,0,-3,nil,"fall",0,0,0,0
p.airJump,p.recovery=false,false
Engine.step(cl,{{},{}})
eq(p.pct,8,"lava adds percentage")
ok(p.vy>=82 and p.launch and not p.airJump and not p.recovery and p.stocks==3,"lava bounces low percentage without refreshing recovery")
local prior=p.pct
for _=1,4 do Engine.step(cl,{{},{}}) end
eq(p.pct,prior,"magma lockout")
local high=fresh(71);p=high.players[1]
p.x,p.y,p.vx,p.vy,p.ground,p.action,p.invuln,p.stun,p.hitstop,p.pct=-51,-38.1,0,-1,nil,"fall",0,0,0,170
Engine.step(high,{{},{}})
ok(p.vy>190 and p.launch,"high percent stronger lava")
local knocked=false
for t=1,120 do Engine.step(high,{{},{}});if p.stocks<3 then knocked=true break end end
ok(knocked,"high percent can cross actual upper blast")
-- frame translation while standing: exactly carries the same floor ID
local moving=fresh(71)
for t=1,220 do Engine.step(moving,{{},{}}) end
p=moving.players[1]
local current=Stage.frame(71,moving.time,moving.ringMap)
local ledge=current.segments[3]
p.x,p.y,p.ground,p.vx,p.vy,p.action,p.stun,p.hitstop,p.respawn,p.stocks=(ledge.a+ledge.b)/2,ledge.c,ledge.id,0,0,"idle",0,0,0,3
local oldY=p.y
Engine.step(moving,{{},{}})
eq(p.y,oldY-2.5/60,"standing fighter carried by rising camera")
-- actual bots can use native methods; ensure not nil/unhandled across live simulation
local bot=fresh(71)
for t=1,1800 do
 if bot.winner~=nil then break end
 Engine.step(bot,{Engine.bot(bot,1),Engine.bot(bot,2)})
end
ok(bot.tick>20,"actual bot path ran")
return n,maxSegments
`;
const st=await LuauState.createAsync();
for(const n of ['RingEngine','RingMechanics','RingStage','RingView']) {st.loadstring(src(n,true),'compile '+n,true);console.log('COMPILES',n)}
console.log('ASSERTIONS/MAX ACTIVE SEGMENTS',await st.loadstring(setup+checks,'actual-engine QA',true)());
