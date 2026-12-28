from pathlib import Path
import subprocess
s=Path('tests/duel/series.py').read_text().split('def run(case):')[0]
exec(s)
fixture=fixture.replace('defer=noop','defer=function(f) f() end').replace('local e={time=0','local e={remove=noop,time=0').replace('local Server=(function()', 'local tick=0 local os={time=os.time,clock=function() tick+=1 return tick end} local Server=(function()')
for mode in ['false','true']:
 case="""
input("presets")
input("changeFaction")
assert(packet.side==2)
for _,id in catalog.heroes[2] do input("pick",id) end
input("savePreset",1)
assert(packet.presets[1].side==2 and table.concat(packet.presets[1].codes)=="def")
input("leave")
users[p].inLobby=true
input("join",1,MODE)
server:input(other,"join",1,MODE)
step(1)
assert(packet.phase=="draft")
local side=packet.side
if packet.faction==2 then input("changeFaction") step(1) end
assert(packet.faction==1)
input("pick","a") step(1)
input("loadPreset",1) step(1)
assert(packet.side==side and packet.faction==2 and #packet.teams[side].heroes==3)
assert(packet.teams[side].heroes[1].code=="d")
input("changeFaction") step(1)
assert(packet.faction==1 and #packet.teams[side].heroes==0 and packet.teams[side].gold==5000)
input("pick","d") step(1)
assert(#packet.teams[side].heroes==0)
input("loadPreset",1) step(1)
input("ready") step(1)
input("changeFaction") step(1)
assert(packet.faction==2 and packet.teams[side].ready)
ready(other,3-side) step(1)
assert(packet.phase==(MODE and "ready" or "fight"))
print("PASS editor Dark save, Light draft load, swap, invalid pick, Ready lock, match start ranked",MODE)
""".replace('MODE',mode)
 Path('tests/duel/run.luau').write_text(fixture.replace('-- CASE',case))
 subprocess.run(['node','tests/duel/run.mjs','tests/duel/run.luau'],check=True)
for mode in ['false','true']:
 case="""
input("join",3,MODE)
step(100)
assert(packet.phase=="queue" and #packet.roster==1)
print("PASS tag duel after 10s",packet.phase,MODE)
""".replace('MODE',mode)
 Path('tests/duel/run.luau').write_text(fixture.replace('-- CASE',case))
 subprocess.run(['node','tests/duel/run.mjs','tests/duel/run.luau'],check=True)
Path('tests/duel/run.luau').unlink()
