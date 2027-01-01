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
local function ok(v,why) assert(v,why); n+=1 end
local minima,maxima=math.huge,0
for _,id in {18,19,20,21,22,23,24,25,26,27} do
 local s=Engine.new(id,{"Hmkg","Vesp"},true)
 local f=Stage.frame(id,0,s.ringMap)
 ok(f.v3 and (f.mechanic=="stable" or f.mechanic=="water"),"authored layout")
 ok(f.viewHalfX>=80 and f.viewHalfY>=45,"expanded view")
 ok(f.blastX>f.viewHalfX and f.blastDown< -f.viewHalfY and f.blastUp>f.viewHalfY,"recovery margins")
 local legacy=Stage.frame(id,0,Engine.new(id,{"Hmkg","Vesp"}).ringMap)
 ok(not legacy.v3,"legacy scenario")
 local d=Stage.layout(id,s.ringMap)
 ok(#d.spawns==4,"four authored placement points")
 minima=math.min(minima,f.viewHalfX);maxima=math.max(maxima,f.viewHalfX)
 for slot=1,4 do
  local x,y=Stage.spawn(id,slot,0,s.ringMap)
  local found=false
  for _,r in f.segments do
   if x>=r.a and x<=r.b then
    local h=r.c+(r.d-r.c)*(x-r.a)/(r.b-r.a)
    if math.abs(y-h-3)<.001 then found=true end
   end
  end
  ok(found,"spawn on real authored geometry")
 end
 for i=1,20 do Engine.step(s,{{manual=true},{manual=true}}) end
 for _,p in s.players do ok(p.ground~=nil,"spawn lands") end
 for t=1,2400 do
  if s.winner then break end
  Engine.step(s,{Engine.bot(s,1),Engine.bot(s,2)})
  for _,p in s.players do
   ok(p.stocks>=0 and p.x==p.x and p.y==p.y,"finite normal match")
  end
 end
 print("pilot",id,#f.segments,f.viewHalfX,s.tick,s.players[1].stocks,s.players[2].stocks)
end
ok(maxima>minima,"different arena camera extents")

local function fixture(id,code,x,y,qx,qy,ground,qground)
 local s=Engine.new(id,{code,"Vesp"},true)
 for _,p in s.players do p.cooldownsOnly=true;p.invuln=0 end
 local p,q=s.players[1],s.players[2]
 p.x,p.y,p.ground,p.action,p.face=x,y,ground,"idle",1
 q.x,q.y,q.ground,q.action,q.face=qx,qy,qground,"idle",-1
 return s,p,q
end
do
 local s,p,q=fixture(19,"Emoo",-25,-14,-8,-14,3,3)
 local blocked=false
 for t=1,90 do
  Engine.step(s,{{attack=t<=18,manual=true,x=0,aimX=1},{manual=true}})
  for _,e in s.events do if e.kind=="stop" and e.result=="blocked" then blocked=true end end
  if blocked then break end
 end
 print("trellis shot",blocked,q.pct,p.x,p.y,p.action,#s.shots,s.ringMap.coverHP and s.ringMap.coverHP[1]);ok(blocked and q.pct==0 and not s.ringMap.coverHP,"trellis blocks native shot without damage")
end
do
 local s,p,q=fixture(19,"Hmkg",-23,-14,-8,-14,3,3)
 local hp=2
 for t=1,480 do
  Engine.step(s,{{attack=t%50<24,manual=true,x=1},{manual=true}})
  local h=s.ringMap.coverHP and s.ringMap.coverHP[1] or 2
  if h<hp then hp=h end
  if h==0 then break end
  p.x,p.y,p.ground=-23,-14,3
 end
 ok(hp==0,"trellis melee breach")
 ok(#Stage.frame(19,s.time,s.ringMap).covers==1,"breach persists")
end
do
 local s,p,q=fixture(22,"Hmkg",-49,-8.615,0,-4,1,2)
 -- Hold towards barricade; an environmental wall stops the body.
 for t=1,120 do Engine.step(s,{{manual=true,x=1},{manual=true}}) end
 ok(p.x<=-46+.02,"solid barricade blocks crossing")
 local hp=3
 for t=1,600 do
  Engine.step(s,{{attack=t%50<24,manual=true,x=1},{manual=true}})
  local h=s.ringMap.coverHP and s.ringMap.coverHP[1] or 3
  if h<hp then hp=h end
  if h==0 then break end
 end
 ok(hp==0,"barricade melee breach")
 for t=1,120 do Engine.step(s,{{manual=true,x=1},{manual=true}}) end
 ok(p.x>-46,"breached passage opens")
 ok(#Stage.frame(22,s.time,s.ringMap).covers==1,"barricade persists until room transitions")
end


do
 local s,p,q=fixture(23,"Hmkg",0,-19,58,3,3,2)
 q.respawn=800
 for t=1,60 do Engine.step(s,{{manual=true},{}}) end
 ok(p.x>5 and p.x<16,"shallow river advects grounded fighter")
 local dry,pd,qd=fixture(23,"Hmkg",-48,-4,58,3,1,2)
 qd.respawn=800
 for t=1,60 do Engine.step(dry,{{manual=true},{}}) end
 ok(math.abs(pd.x+48)<.1,"dry bank remains unaffected")
end
do
 local s,p,q=fixture(24,"Hmkg",-4,24,39,7,5,2)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%50<24,aimX=1},{}})
  if s.ringMap.waterBranch==2 then break end
 end
 ok(s.ringMap.waterBranch==2,"melee turns floodgate")
 local f=Stage.frame(24,s.time,s.ringMap)
 ok(f.channels[1].vx==-20 and f.channels[2].vx==0,"warning before current redirects")
 for t=1,35 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(24,s.time,s.ringMap)
 ok(f.channels[2].vx==20 and f.channels[1].vx==0,"redirected right current")
end
do
 local s,p,q=fixture(25,"Hmkg",-35,-31,56,-8,6,2)
 q.respawn=800
 for t=1,16 do Engine.step(s,{{manual=true},{}}) end
 ok(p.x>-33 and p.vx>8,"outer current moves quickly")
 local inner,a,b=fixture(25,"Hmkg",0,-13,56,-8,3,2)
 b.respawn=800
 for t=1,16 do Engine.step(inner,{{manual=true},{}}) end
 ok(a.x<0 and math.abs(a.vx)<8,"inner eddy moves slowly in reverse")
end
do
 local s,p,q=fixture(26,"Hmkg",0,10,49,11,nil,2)
 local b,r,z=fixture(26,"Hmkg",22,10,49,11,nil,2)
 q.respawn,z.respawn=800,800
 p.action,r.action="fall","fall"
 for t=1,12 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.vy<r.vy-4 and p.y<r.y-.2,"waterfall localized downward force")
end
do
 local s,p,q=fixture(27,"Hmkg",-48,11,43,11,1,2)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%50<24,aimX=1},{}})
  if s.ringMap.waterPressure then break end
 end
 ok(s.ringMap.waterPressure==10,"left pressure valve strike")
 local f=Stage.frame(27,s.time,s.ringMap)
 ok(f.channels[1].vx< -20 and f.channels[2].vx<4,"left strong and right weak")
 local later=Stage.frame(27,s.time+6,s.ringMap)
 ok(later.channels[1].vx>f.channels[1].vx and later.channels[2].vx>f.channels[2].vx,"pressure relaxes proportionally")
end
return n`;
const st=await LuauState.createAsync();
for(const p of ['RingEngine','RingSessions','RingStage','RingView']) {st.loadstring(src(p,true),'compile '+p,true);console.log('COMPILES',p)}
console.log('assertions',await st.loadstring(setup+checks,'tests',true)());
