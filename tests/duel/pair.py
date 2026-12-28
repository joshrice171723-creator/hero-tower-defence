from pathlib import Path
import subprocess
exec(Path('tests/duel/series.py').read_text().split('def run(case):')[0])
def run(case):
 q=Path('tests/duel/pair.luau')
 q.write_text(fixture.replace('-- CASE',case))
 subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
 q.unlink()
run("""
input("join",3,false)
server:input(other,"join",3,false)
ready(p,1) ready(other,2) step(1)
assert(#E.units==2 and #packet.fighters==2 and packet.target==2)
local a,b=E.contestants[1],E.contestants[2]
input("move",0,1) step(1) assert(a.pos.Z>0 and a.facing.Z>0) input("move",0,0) step(1)
input("swap",4) input("assist",1,aim)
assert(E.contestants[1]==a and #E.units==2)
input("dash",aim) server:input(other,"dash",V(-1,0,0))
step(2)
assert((b.pos-a.pos).Magnitude>=4.39 and b.pos.X>a.pos.X)
E.duelContact(b,a,17,true) step(1)
local hit=packet.fx[#packet.fx]
assert(hit.amount==17 and hit.attacker==b.name and hit.victim==1 and hit.critical)
for life=1,3 do
 local prev=E.contestants[2]
 assert(packet.fighters[2].code==packet.teams[2].heroes[life].code)
 assert(packet.fighters[2].hp==packet.teams[2].heroes[life].hp)
 assert(packet.remaining[2]==4-life)
 prev.alive=false step(1)
 if life<3 then
  assert(packet.phase=="fight" and E.contestants[2]~=prev and E.hit(prev,a,55,"attack")==0)
  local n=0 for _,u in E.units do if u.alive and u.inDuel then n+=1 end end assert(n==2)
 end
end
assert(packet.phase=="ended" and packet.winner==1)
print("PASS legacy 3v3 input, two initial units, dash sweep, reserve rejection, damage receipt, identity and health across three KOs")
""")
run("""
input("join","practice","Duelist") ready(p,1) step(1)
assert(packet.practice and not packet.ranked and #packet.fighters==2 and #E.units==2)
print("PASS practice pair, unranked")
""")
prefix=fixture.split('local task=')[0]
m=next(Path('live').rglob('DuelMap.luau')).read_text()
q=Path('tests/duel/geometry.luau')
q.write_text(prefix+'local Map=(function()\n'+m+'\nend)()\n'+"""
local checks=0
assert(Map.spawn(1).X==-112 and Map.spawn(2).X==112)
for _,sign in {-1,1} do
 assert(Map.move(V(225*sign,0,0),V(235*sign,0,0),{}).X==230*sign)
 assert(Map.move(V(0,0,145*sign),V(0,0,155*sign),{}).Z==150*sign)
 assert(Map.clear(V(112*sign,3,0),V(112*sign,3,70),{}))
end
for _,site in Map.pickups do assert(Map.ground(site,{}).Y==site.Y) end
for _,eye in {V(-76,3.85,28),V(-76,3.85,21),V(230,4,150),V(-230,4,-150),V(112,4,0),V(0,16,0),V(-72,4,0)} do
 for i=0,71 do for j=-2,2 do
  local d=V(14*math.cos(i*math.pi/36),j*5,14*math.sin(i*math.pi/36))
  local f=Map.cameraFraction(eye,d,{})
  local at=eye+d*f
  assert(f>=0 and f<=1 and Map.clear(eye,at,{}) and at.Y>=.99 and math.abs(at.X)<=231 and math.abs(at.Z)<=151)
  checks+=1
 end end
end
assert(Map.move(V(-76,0,28),V(-84,0,28),{}).X>=-76.01)
assert(not Map.clear(V(-76,3,28),V(-90,3,28),{}))
print("PASS camera sweeps",checks,"pillar movement and blocked attack line")
""")
subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
q.unlink()
