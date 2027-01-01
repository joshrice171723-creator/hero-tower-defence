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
for _,id in {18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92} do
 local s=Engine.new(id,{"Hmkg","Vesp"},true)
 local f=Stage.frame(id,0,s.ringMap)
 ok(f.v3 and (f.mechanic=="stable" or f.mechanic=="water" or f.mechanic=="verdant" or f.mechanic=="blossom" or f.mechanic=="glacial" or f.mechanic=="frostpeak" or f.mechanic=="skyreach" or f.mechanic=="sunspire" or f.mechanic=="sandstone" or f.mechanic=="oasis" or f.mechanic=="ignis" or f.mechanic=="ashen" or f.mechanic=="ember" or f.mechanic=="skywatch" or f.mechanic=="citadel"),"authored layout")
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
 for _,p in s.players do if not p.ground then print("spawn fail",id,p.slot,p.x,p.y,p.vy,p.action) end;ok(p.ground~=nil,"spawn lands") end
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

do
 local s,p,q=fixture(29,"Hmkg",-17,24,34,-15,4,1)
 q.respawn=800
 for t=1,90 do Engine.step(s,{{manual=true},{}}) end
 local f=Stage.frame(29,s.time,s.ringMap)
 ok(f.byID[4].d<f.byID[4].c-3 and p.ground==4,"weighted leaf bends under grounded fighter")
 ok(p.vy==0,"leaf never auto-bounces")
end
do
 local s,p,q=fixture(30,"Hmkg",-4,19,47,-4,nil,2)
 q.respawn=800;p.action="fall"
 local f=Stage.frame(30,0,s.ringMap)
 ok(not f.byID[5],"vine hidden before sap")
 for t=1,30 do
  Engine.step(s,{{manual=true,attack=t<=2,aimX=1},{}})
  if s.ringMap.vineAt then break end
 end
 ok(s.ringMap.vineAt~=nil,"real attack starts vine growth")
 for t=1,70 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(30,s.time,s.ringMap)
 ok(f.byID[5] and f.byID[5].b-f.byID[5].a<58,"partial vine has real collision span")
 for t=1,110 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(30,s.time,s.ringMap)
 ok(f.byID[5] and math.abs(f.byID[5].b-f.byID[5].a-58)<.01 and f.byID[5].stable,"vine stays after full growth")
end
do
 local s,p,q=fixture(31,"Hmkg",-29,4,53,-16,2,1)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%50<24,aimX=1},{}})
  if s.ringMap.pollenUntil then break end
 end
 ok(s.ringMap.pollenUntil and s.ringMap.pollenUntil[1]>s.time,"actual pod hit creates patch")
 p.x,p.y,p.ground,p.action,p.moveKey,p.held,p.vx=-30,-16,1,"idle",nil,nil,0
 local clean,a,b=fixture(31,"Hmkg",-30,-16,53,-16,1,1)
 b.respawn=800
 for t=1,20 do Engine.step(s,{{manual=true,x=1},{}});Engine.step(clean,{{manual=true,x=1},{}}) end
 ok(p.x<a.x and p.pct==0,"pollen slows traversal without damage")
 local f=Stage.frame(31,s.time+8,s.ringMap);ok(#f.pollen==0 and f.plantControls[1].ready,"pollen expires and pod recharges")
end
do
 local s,p,q=fixture(32,"Emoo",-10,18,44,6,3,2)
 q.respawn=800;p.face=-1
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t<=18,aimX=-1},{}})
  if s.ringMap.thornAt then break end
 end
 ok(s.ringMap.thornNext==2,"shot triggers linked thorn")
 local f=Stage.frame(32,s.time,s.ringMap);ok(f.thornWarning and f.covers[1].id==1,"1.5 second warning before swap")
 for t=1,100 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(32,s.time,s.ringMap)
 ok(f.covers[1].id==2 and not f.thornWarning,"linked thorn relocates")
end

do
 local s,p,q=fixture(34,"Hmkg",-5,-9,27,-9,1,1)
 for t=1,75 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1,aimY=1,y=1},{manual=true}})
  if s.ringMap.bellAt then break end
 end
 ok(s.ringMap.bellAt~=nil,"actual attack strikes bell")
 local hp=q.pct;local pushed=false
 for t=1,130 do
  Engine.step(s,{{manual=true},{manual=true}})
  for _,e in s.events do if e.action=="regionPulse" and e.slot==2 then pushed=true end end
 end
 ok(pushed and q.pct==hp,"traveling pulse lifts without damage")
end
do
 local s,p,q=fixture(35,"Hmkg",8,-9,46,5,5,2)
 q.respawn=800
 for t=1,60 do Engine.step(s,{{manual=true},{}}) end
 ok(s.ringMap.raftX>4 and p.ground==5,"rider on marked raft end drives it")
 local prior=s.ringMap.raftX
 p.x,p.y,p.ground,p.action=-44,-3,1,"idle"
 for t=1,60 do Engine.step(s,{{manual=true},{}}) end
 ok(math.abs(s.ringMap.raftV)<.1 and s.ringMap.raftX-prior<4,"unloaded raft brakes")
end
do
 local s,p,q=fixture(36,"Hmkg",0,20,41,-15,nil,1)
 local c,r,z=fixture(36,"Hmkg",0,20,41,-15,nil,1)
 q.respawn,z.respawn=800,800
 s.time,s.tick=3,180;c.time,c.tick=5,300
 p.action,r.action="fall","fall"
 for t=1,14 do Engine.step(s,{{manual=true,x=1},{}});Engine.step(c,{{manual=true,x=1},{}}) end
 print("petal",p.x,r.x,p.vx,r.vx,p.y,r.y);ok(p.x<r.x and p.pct==0,"petal curtain limits horizontal air travel without damage")
end
do
 local s=Engine.new(37,{"Hmkg","Vesp"},true)
 local f=Stage.frame(37,2.5,s.ringMap)
 ok(f.byID[3] and f.byID[3].warning and f.byID[4],"left bridge warning")
 f=Stage.frame(37,3.5,s.ringMap)
 ok(not f.byID[3] and f.byID[4] and f.byID[5] and f.byID[6],"left bridge opens, lower porch stays")
 f=Stage.frame(37,7.5,s.ringMap)
 ok(f.byID[3] and not f.byID[4] and f.byID[5] and f.byID[6],"right bridge opens next")
end

do
 local s,p,q=fixture(38,"Hmkg",0,-6,58,-6,2,3)
 local b,r,z=fixture(38,"Hmkg",-58,-6,58,-6,1,3)
 q.respawn,z.respawn=800,800;p.vx,r.vx=35,35
 for t=1,12 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.vx>r.vx+12 and p.x>4,"slick lane preserves slide while snow brakes")
end
do
 local s,p,q=fixture(39,"Hmkg",-23,13,39,-14,nil,1)
 q.respawn=800;p.vy=-40;p.action="fall"
 for t=1,20 do Engine.step(s,{{manual=true},{}});if p.ground then break end end
 ok(p.ground==2 and p.vx< -4,"slick slope redirects landing momentum downhill")
end
do
 local s,p,q=fixture(40,"Hmkg",-8,-13,51,-5,3,2)
 q.respawn=800;p.vx=28
 for t=1,20 do Engine.step(s,{{manual=true},{}}) end
 ok(s.ringMap.floeX[3]>.5,"landing impulse nudges floe")
 local f=Stage.frame(40,s.time,s.ringMap)
 ok(f.byID[3].b<=f.byID[4].a+.001,"floe seam never overlaps")
end
do
 local s,p,q=fixture(41,"Hmkg",-7,-16,57,-16,1,1)
 for t=1,100 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{manual=true}})
  if s.ringMap.sphereReady then break end
 end
 ok(s.ringMap.sphereReady and s.ringMap.sphereV<0,"real attack reverses sphere")
 for t=1,260 do Engine.step(s,{{manual=true},{manual=true}});if s.ringMap.sphereV>0 then break end end
 ok(s.ringMap.sphereV>0 and math.abs(s.ringMap.sphereX)<=61,"sphere banks within bumpers")
end
do
 local s,p,q=fixture(42,"Hmkg",-35,-5,29,-5,1,1)
 q.respawn=800;p.face=-1
 for t=1,160 do
  Engine.step(s,{{manual=true,heavy=t%55<24,aimX=-1},{}})
  if s.ringMap.fractureAt and s.ringMap.fractureAt[2] then break end
 end
 ok(s.ringMap.fractureAt and s.ringMap.fractureAt[2],"heavy attack scores seam")
 local f=Stage.frame(42,s.time,s.ringMap)
 ok(f.byID[2] and f.byID[2].warning,"fracture gives warning before disappearing")
 for t=1,80 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(42,s.time,s.ringMap)
 ok(not f.byID[2] and f.byID[1] and f.byID[3],"only chosen outer edge disappears")
end

do
 local s,p,q=fixture(43,"Hmkg",-43,2.66,48,11,1,3)
 q.respawn=800
 for t=1,30 do Engine.step(s,{{manual=true},{}}) end
 ok(p.x>-39 and p.vx>8,"downhill slope moves neutral fighter")
end
do
 local s,p,q=fixture(45,"Hmkg",-9,16,46,16,nil,2)
 q.respawn=800;p.action="fall";s.time,s.tick=5,300
 Engine.step(s,{{manual=true},{}})
 ok(p.avalancheCycle==0 and p.vx>20 and p.pct==0,"snow front bounded displacement, no terrain collapse")
 local f=Stage.frame(45,3,s.ringMap)
 ok(f.avalancheWarning and not f.avalanche,"two-second telegraph")
end
do
 local s,p,q=fixture(46,"Hmkg",0,10,56,-3,nil,3)
 local b,r,z=fixture(46,"Hmkg",-52,10,56,-3,nil,3)
 q.respawn,z.respawn=800,800;p.action,r.action="fall","fall"
 for t=1,10 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.vx>r.vx+0.2 and p.pct==0,"localized sustained wind versus lee")
end
do
 local s,p,q=fixture(47,"Hmkg",-21,30,46,11,4,2)
 q.respawn=800;p.face=1
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.corniceAt then break end
 end
 ok(s.ringMap.corniceAt~=nil,"real hit detaches cornice")
 local f=Stage.frame(47,s.time,s.ringMap);ok(f.corniceFall and #f.covers==0,"debris telegraph")
 for t=1,110 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(47,s.time,s.ringMap);ok(#f.covers==1 and f.covers[1].solid,"temporary obstacle has body collision")
 f=Stage.frame(47,s.time+8,s.ringMap);ok(#f.covers==0 and not f.cornice.ready,"one-use obstacle expires")
end

do
 local s,p,q=fixture(48,"Emoo",-10,6.8,-10,-15,2,1)
 local blocked=false
 for t=1,100 do
  Engine.step(s,{{manual=true,attack=t<=18,aimY=-1},{manual=true}})
  for _,e in s.events do if e.kind=="stop" and e.result=="blocked" then blocked=true end end
  if blocked then break end
 end
 ok(blocked and q.pct==0,"solid roof stops descending shot")
end
do
 local s,p,q=fixture(49,"Hmkg",0,10,47,-5,nil,2)
 local b,r,z=fixture(49,"Hmkg",20,10,47,-5,nil,2)
 q.respawn,z.respawn=800,800;p.action,r.action="fall","fall"
 for t=1,20 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.y>r.y+4 and p.vy>r.vy+10,"localized thermal gradually raises fighter")
end
do
 local s,p,q=fixture(50,"Emoo",-24,21,58,4,6,2)
 q.respawn=800
 for t=1,100 do
  Engine.step(s,{{manual=true,attack=t<=18,aimX=1},{}})
  if s.ringMap.cablePause then break end
 end
 ok(s.ringMap.cablePause~=nil,"actual projectile hits brake")
 local x=Stage.frame(50,s.time,s.ringMap).byID[5].a
 for t=1,85 do Engine.step(s,{{manual=true},{}}) end
 ok(math.abs(Stage.frame(50,s.time,s.ringMap).byID[5].a-x)<.001,"carriage stops at actual position")
 for t=1,85 do Engine.step(s,{{manual=true},{}}) end
 ok(math.abs(Stage.frame(50,s.time,s.ringMap).byID[5].a-x)>.1,"carriage resumes")
end
do
 local s,p,q=fixture(51,"Hmkg",-8,30,47,-11,4,1)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.sailSide then break end
 end
 ok(s.ringMap.sailSide==2,"actual hit switches sail")
 ok(Stage.frame(51,s.time,s.ringMap).sailSide==2,"new wind route state")
end
do
 local s,p,q=fixture(52,"Hmkg",28,-1,56,5,5,2)
 q.respawn=800
 for t=1,90 do Engine.step(s,{{manual=true},{}}) end
 local f=Stage.frame(52,s.time,s.ringMap)
 ok(f.byID[5].c>f.byID[5].d+10 and p.ground==5,"rider leverage tilts shared blade")
end

do
 local s,p,q=fixture(53,"Hmkg",0,-12,48,-12,1,1)
 q.respawn=800;local triggered=false
 for t=1,200 do
  Engine.step(s,{{manual=true},{}})
  for _,e in s.events do if e.action=="regionHeat" then triggered=true end end
  if triggered then break end
 end
 ok(triggered and p.pct==0,"exposure meter triggers spacing pulse only")
 p.x,p.y,p.ground=-50,-12,1
 for t=1,80 do Engine.step(s,{{manual=true},{}}) end
 ok(s.ringMap.heat[1]==0,"shade reduces heat")
end
do
 local s,p,q=fixture(54,"Hmkg",0,41,52,-10,7,2)
 local b,r,z=fixture(54,"Hmkg",-35,25,52,-10,5,2)
 q.respawn,z.respawn=800,800
 for t=1,18 do Engine.step(s,{{manual=true,x=1},{}});Engine.step(b,{{manual=true,x=1},{}}) end
 local f=Stage.frame(54,3,s.ringMap)
 ok(f.shadows[1].a>-41,"solar shadows shift gradually")
 ok(p.vx<r.vx-1 and p.pct==0,"exposed upper deck slows travel, no damage")
end
do
 local s,p,q=fixture(55,"Hmkg",0,-19,49,3,3,2)
 q.respawn=800
 for t=1,180 do Engine.step(s,{{manual=true},{}}) end
 local f=Stage.frame(55,s.time,s.ringMap)
 ok(s.ringMap.sandProgress==1 and #f.covers==1 and f.covers[1].solid,"continuous occupancy exposes real wall")
 ok(f.byID[3]~=nil,"footing remains fixed")
end
do
 local s,p,q=fixture(56,"Hmkg",0,-11,56,-11,1,1)
 q.respawn=800;s.time,s.tick=4.5,270
 Engine.step(s,{{manual=true},{}})
 ok(p.sweepCycle==0 and p.vx>20 and p.pct==0,"sunlight sweep pressure")
 local f=Stage.frame(56,2,s.ringMap)
 ok(f.sunSweep and f.sunSweep.warning,"sweep preview")
end
do
 local s,p,q=fixture(57,"Hmkg",-26,19,60,-15,4,2)
 q.respawn=800;p.face=-1
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=-1},{}})
  if s.ringMap.mirrorAt then break end
 end
 ok(s.ringMap.mirrorSide==1,"actual hit selects mirror")
 local f=Stage.frame(57,s.time,s.ringMap)
 ok(f.sunRay.warning and f.sunRay.b<0,"left ray preview")
 for t=1,65 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(57,s.time,s.ringMap)
 ok(f.sunRay and not f.sunRay.warning,"ray activates after preview")
end

do
 local s,p,q=fixture(59,"Hmkg",-45,-9,45,-9,1,2)
 Engine.step(s,{{manual=true},{manual=true}})
 local f=Stage.frame(59,s.time,s.ringMap)
 ok(f.glyphGateOpen and #f.covers==0,"opposite glyph plates open shared gate")
 f=Stage.frame(59,s.time+7,s.ringMap);ok(not f.glyphGateOpen and #f.covers==1,"shared gate closes after countdown")
end
do
 local s,p,q=fixture(60,"Hmkg",-29,17,55,-5,3,2)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.liftTarget then break end
 end
 ok(s.ringMap.liftTarget==17,"actual station hit requests lift")
 for t=1,100 do Engine.step(s,{{manual=true},{}}) end
 ok(math.abs(Stage.frame(60,s.time,s.ringMap).byID[5].c-17)<.01,"lift docks to requested elevation")
 for t=1,360 do Engine.step(s,{{manual=true},{}}) end
 ok(not s.ringMap.liftTarget and math.abs(Stage.frame(60,s.time,s.ringMap).byID[5].c+7)<.01,"lift returns to base")
end
do
 local s,p,q=fixture(61,"Hmkg",15,-8,-48,-8,2,1)
 q.respawn=800
 for t=1,100 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.doorAt then break end
 end
 ok(s.ringMap.doorNext==2,"actual hit opens linked door")
 local f=Stage.frame(61,s.time,s.ringMap);ok(f.doorWarning and f.covers[1].id==2,"warning before change")
 for t=1,65 do Engine.step(s,{{manual=true},{}}) end
 f=Stage.frame(61,s.time,s.ringMap);ok(f.covers[1].id==1,"other door closes")
end
do
 local s,p,q=fixture(62,"Hmkg",-30,9,54,-16,6,5)
 q.respawn=800;local launched=false
 for t=1,120 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  for _,e in s.events do if e.action=="regionFlipperLaunch" then launched=true end end
  if launched then break end
 end
 ok(launched and p.vy>65 and p.vx>20,"pivot charge launches in configured direction")
end

do
 local s,p,q=fixture(63,"Hmkg",0,-10,35,-5,3,2)
 q.respawn=800
 for t=1,110 do Engine.step(s,{{manual=true},{}}) end
 ok(p.ground==3 and p.y< -14,"occupied pontoon sinks")
 p.x,p.y,p.ground=-35,-5,1
 for t=1,110 do Engine.step(s,{{manual=true},{}}) end
 ok(s.ringMap.pontoonOffset> -1,"unloaded pontoon rises")
end
do
 local s,p,q=fixture(64,"Hmkg",-5,20,47,9,503,2)
 q.respawn=800
 for t=1,110 do Engine.step(s,{{manual=true},{}}) end
 local f=Stage.frame(64,s.time,s.ringMap)
 ok(p.y<17 and f.ropeSag>4 and f.byID[501].c==20 and f.byID[506].d==20,"rope center sags, endpoints stay fixed")
 for i=501,505 do ok(math.abs(f.byID[i].d-f.byID[i+1].c)<.001,"continuous rope contact") end
end
do
 local s,p,q=fixture(65,"Hmkg",18,5,50,-5,501,2)
 q.respawn=800
 for t=1,60 do Engine.step(s,{{manual=true},{}}) end
 ok(p.ground==501 and p.y>10 and p.x<18,"wheel carries rider through an arc")
end
do
 local s,p,q=fixture(66,"Hmkg",-35,-10,52,5,1,2)
 q.respawn=800
 ok(not Stage.frame(66,0,s.ringMap).byID[3],"sail starts furled")
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.sailDeckAt then break end
 end
 ok(s.ringMap.sailDeckNext==true,"real hit requests sail crossing")
 for t=1,45 do Engine.step(s,{{manual=true},{}}) end
 local f=Stage.frame(66,s.time,s.ringMap)
 ok(f.byID[3] and f.byID[3].c~=f.byID[3].d,"actual inclined sail spans crossing")
end
do
 local s,p,q=fixture(67,"Hmkg",0,-4.5,43,8,5,2)
 q.respawn=800
 for t=1,180 do Engine.step(s,{{manual=true},{}}) end
 ok(p.ground==5 and math.abs(p.y-8)<.05,"rider follows high tide docking")
 ok(math.abs(Stage.frame(67,9,s.ringMap).byID[5].c+17)<.01,"low dock matches shelf")
end

do
 local s,p,q=fixture(68,"Hmkg",-60,-13,42,-5,2,1)
 q.respawn=800
 Engine.step(s,{{manual=true},{}})
 ok(p.pct==3 and p.vy>20,"hot basalt contact damage and bounded lift")
end
do
 local s,p,q=fixture(69,"Hmkg",0,6,44,-1,nil,2)
 q.respawn=800;p.action="fall";s.time,s.tick=3.5,210
 Engine.step(s,{{manual=true},{}})
 ok(p.fumaroleCycle==0 and p.vy>=80 and p.pct==0,"optional announced fumarole")
end
do
 local s=Engine.new(70,{"Hmkg","Vesp"},true)
 local low,high=Stage.frame(70,0,s.ringMap),Stage.frame(70,4.5,s.ringMap)
 ok(low.byID[5].c< -11 and high.byID[5].c>16 and high.plugPressure>=.99,"pressure plug rises into high dock")
end
do
 local s,p,q=fixture(72,"Hmkg",-57,-9,51,-9,1,2)
 q.respawn=800;s.time,s.tick=1.6,96
 Engine.step(s,{{manual=true},{}})
 ok(p.pct==2 and p.ventCycle==0,"ordered fissure pressure")
 local f=Stage.frame(72,3.2,s.ringMap);ok(f.vent.warning and f.vent.a==-41,"next vent telegraph distinct")
end
do
 local s,p,q=fixture(73,"Hmkg",0,-10,67,-10,2,3)
 q.respawn=800;s.time,s.tick=2,120
 for t=1,60 do Engine.step(s,{{manual=true},{}}) end
 ok(p.x>8 and Stage.frame(73,8,s.ringMap).beltSpeed==0,"conveyor start/stop changes grounded movement")
end
do
 local s=Engine.new(74,{"Hmkg","Vesp"},true)
 ok(Stage.frame(74,2.6,s.ringMap).pressWarning and #Stage.frame(74,2.6,s.ringMap).covers==0,"press warning before block")
 ok(#Stage.frame(74,4,s.ringMap).covers==1 and #Stage.frame(74,7,s.ringMap).covers==0,"press blocks and reopens passage")
end
do
 local s,p,q=fixture(75,"Hmkg",-4,29,60,-4,6,2)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.cargoReady then break end
 end
 ok(s.ringMap.cargoAim==-1,"real switch reverses cargo aim")
 for t=1,85 do Engine.step(s,{{manual=true},{}}) end
 ok(s.ringMap.cargoV<0,"cargo physically decelerates and reverses")
end
do
 local s,p,q=fixture(76,"Hmkg",-4,33,44,16,7,2)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.furnaceDrainAt then break end
 end
 ok(s.ringMap.furnaceDrainAt~=nil,"actual drain valve strike")
 for t=1,70 do Engine.step(s,{{manual=true},{}}) end
 ok(Stage.frame(76,s.time,s.ringMap).spillY< -30,"spill lowers during relief")
 ok(Stage.frame(76,s.time+8,s.ringMap).spillY> -13,"normal spill returns")
end
do
 local s,p,q=fixture(77,"Hmkg",-33,9,57,-12,2,1)
 q.respawn=800
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.cruciblePrimeAt then break end
 end
 ok(s.ringMap.cruciblePrimeAt~=nil and not s.ringMap.cruciblePourAt,"first legal hit primes only")
 p.x,p.y,p.ground,p.action,p.moveKey,p.held,p.face=25,9,3,"idle",nil,nil,1
 p.vx=0
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{}})
  if s.ringMap.cruciblePourAt then break end
 end
 ok(s.ringMap.cruciblePourAt~=nil and Stage.frame(77,s.time,s.ringMap).pour.warning,"second hit releases after telegraph")
end
do
 local s=Engine.new(78,{"Hmkg","Vesp"},true)
 ok(Stage.frame(78,1,s.ringMap).byID[2]~=nil and not Stage.frame(78,4,s.ringMap).byID[2] and Stage.frame(78,7,s.ringMap).byID[2]~=nil,"surf removes and restores only low route")
end
do
 local s=Engine.new(80,{"Hmkg","Vesp"},true)
 local f=Stage.frame(80,3.6,s.ringMap)
 ok(f.wakeActive and math.abs(f.byID[3].c-f.byID[3].d)>1,"wake rocks bridge")
 ok(Stage.frame(80,7,s.ringMap).byID[3].c== -9,"wake settles")
end
do
 local s,p,q=fixture(81,"Hmkg",-35,-13,52,-13,1,1)
 q.respawn=800;s.time,s.tick=3.8,228
 Engine.step(s,{{manual=true},{}})
 ok(p.steamCycle==0 and p.vx==26 and p.pct==0,"wave-delayed steam push")
end
do
 local s,p,q=fixture(82,"Hmkg",-20,6,56,6,4,2)
 q.respawn=800
 for i=1,3 do
  p.ground=4;p.x,p.y=-20,6
  Engine.step(s,{{manual=true},{}})
  p.ground=nil;p.x,p.y=0,10
  Engine.step(s,{{manual=true},{}})
 end
 ok(s.ringMap.strain[4]>=3 and s.ringMap.strainAt[4],"three landings accumulate strain")
 local f=Stage.frame(82,s.time+1.2,s.ringMap)
 ok(not f.byID[4] and f.byID[5] and f.byID[1],"only strained tile collapses")
end

do
 local s,p,q=fixture(84,"Hmkg",-16,0,43,-10,nil,2)
 local b,r,z=fixture(84,"Hmkg",0,0,43,-10,nil,2)
 q.respawn,z.respawn=800,800;p.action,r.action="fall","fall"
 for t=1,20 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.y>r.y+4,"paired ring column lifts only inside marked area")
end
do
 local s,p,q=fixture(85,"Hmkg",0,-16,58,5,nil,2)
 q.respawn=800;p.vy=-4;p.action="fall"
 Engine.step(s,{{manual=true,jump=true},{}})
 ok(p.hookAt~=nil and s.ringMap.hookSlot==1,"intentional jump grabs genuine moving hook")
 for t=1,10 do Engine.step(s,{{manual=true},{}}) end
 Engine.step(s,{{manual=true,jump=true,x=1},{}})
 ok(not p.hookAt and p.hookSpent and p.vx>0,"second jump releases toward right landing")
end
do
 local s,p,q=fixture(86,"Hmkg",28,32,47,-8,nil,2)
 local b,r,z=fixture(86,"Hmkg",51,32,47,-8,nil,2)
 q.respawn,z.respawn=800,800;p.action,r.action="fall","fall"
 for t=1,16 do Engine.step(s,{{manual=true},{}});Engine.step(b,{{manual=true},{}}) end
 ok(p.vy>r.vy+2,"circuit imparts curved airborne guidance")
end
do
 local s=Engine.new(87,{"Hmkg","Vesp"},true)
 local a,b=Stage.frame(87,0,s.ringMap),Stage.frame(87,4.3,s.ringMap)
 ok(a.byID[3] and not a.byID[6] and b.byID[6] and not b.byID[3] and b.byID[7] and b.byID[8],"traveling path changes, lower bypass stays")
end
do
 local s,p,q=fixture(89,"Hmkg",-23,24,44,-3,3,2)
 q.respawn=800
 Engine.step(s,{{manual=true,jump=true},{}})
 ok(p.gateAt~=nil and s.ringMap.gateSlot==1,"intentional jump starts same-gravity transfer")
 for t=1,35 do Engine.step(s,{{manual=true},{}}) end
 ok(p.ground==4 and p.x>20 and p.gravity==1 and (p.gateReady or 0)>s.tick,"transfer arrives on real destination and starts cooldown")
end
do
 local s=Engine.new(90,{"Hmkg","Vesp"},true)
 local a=Stage.frame(90,2,s.ringMap)
 ok(a.byID[5].c~=a.byID[5].d,"clock hand angle changes")
 local w=Stage.frame(90,5.5,s.ringMap);ok(w.byID[5].warning and not Stage.frame(90,6.1,s.ringMap).byID[5],"hand warns and fades")
end
do
 local s=Engine.new(91,{"Hmkg","Vesp"},true)
 local f0,f1,f2=Stage.frame(91,0,s.ringMap),Stage.frame(91,40,s.ringMap),Stage.frame(91,200,s.ringMap)
 ok(f0.blastX>f1.blastX and f1.blastX>f2.blastX and f2.blastX==68 and f2.byID[1],"bounded ward shrink leaves core")
end
do
 local s,p,q=fixture(92,"Hmkg",-26,24,21,24,5,6)
 q.code="Hmkg";q.face=1
 for t=1,90 do
  Engine.step(s,{{manual=true,attack=t%20<2,aimX=1},{manual=true}})
  if s.ringMap.wardAt then break end
 end
 ok(s.ringMap.wardSide==1 and Stage.frame(92,s.time,s.ringMap).wardCharging,"first crystal starts bridge preview")
 for t=1,90 do
  Engine.step(s,{{manual=true},{manual=true,attack=t%20<2,aimX=1}})
  if s.ringMap.wardSide==2 then break end
 end
 ok(s.ringMap.wardSide==2,"rival reroutes pending bridge")
 for t=1,120 do Engine.step(s,{{manual=true},{manual=true}}) end
 local f=Stage.frame(92,s.time,s.ringMap);ok(f.byID[7] and f.byID[7].c==24 and f.byID[7].d==1,"chosen bridge materializes and persists")
end
return n`;
const st=await LuauState.createAsync();
for(const p of ['RingEngine','RingSessions','RingStage','RingView']) {st.loadstring(src(p,true),'compile '+p,true);console.log('COMPILES',p)}
console.log('assertions',await st.loadstring(setup+checks,'tests',true)());
