from pathlib import Path
exec(Path('tests/duel/pair.py').read_text().split('run("""')[0])
for ranked in ('false','true'):
 run("""
input("join",1,RANK) server:input(other,"join",1,RANK) step(1)
ready(p,packet.side) ready(other,3-packet.side) step(1)
if RANK then step(31) end
assert(packet.phase=="fight")
local me=packet.slot local foe=3-me
local arena=E
local function tag(i)
 input(if RANK then {round=packet.token,kind="swap"} else "swap",i)
 step(1)
end
local function check(index)
 assert(packet.teams[me].active==index and packet.target==foe)
 local n=0 for _,u in E.units do if u.alive then n+=1 end end
 assert(n==2 and E==arena and #packet.fighters==2)
end
local a,b=E.contestants[me],E.contestants[foe]
a.hp=63 a.mp=11
tag(2) check(2)
local second=E.contestants[me]
assert(not a.alive and not a.inDuel and E.hit(a,b,9,"attack")==0 and E.hit(b,a,9,"attack")==0)
second.hp=42 tag(1) check(2) step(6)
tag(1) check(1) assert(E.contestants[me]==a and a.hp==63 and a.mp==11)
step(7) tag(2) check(2) assert(second.hp==42)
second.alive=false step(1) check(1)
step(7) tag(2) check(1) tag(4) check(1)
a.alive=false step(1) check(3)
step(7) tag(1) check(3)
local last=E.contestants[me]
last.alive=false step(1) step(30)
assert(packet.phase=="ended" and packet.winner==3-packet.side and arena==E and last==E.contestants[me])
assert(commits==(RANK and 1 or 0) and applied==(RANK and 2 or 0))
print("PASS HP/MP roundtrip, lock, both bench hit directions, eliminated slot, KO3 terminal, ranked",RANK)
""".replace("RANK",ranked))
