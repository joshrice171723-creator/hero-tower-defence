"""Run production duel sound dispatch without starting Roblox."""
from pathlib import Path
import os
import subprocess

root = Path("live/src/StarterPlayer/StarterPlayerScripts")
cadence = (root/"DuelCadence.luau").read_text(encoding="utf8")
client = (root/"DuelClient.luau").read_text(encoding="utf8")
sound = (root/"DuelSFX.luau").read_text(encoding="utf8")
fixture = cadence[:cadence.index("local Art=")]
fixture += client[client.index("local castFamilies="):client.index("local combatSounds=")]
fixture += "local audio=(function()\n" + sound + "\nend)()\n"
fixture += """
local history,played={},{}
local function hear(key,point,slot)
    assert(point and slot==1)
    table.insert(played,key)
end
local h={strike=0,pos=1}
local s={fighters={h}}
local function tick()
    audio.route(history,s,forms,castFamilies,hear)
end
local bows,total=0,0
for code,form in forms do
    total+=1
    table.clear(played)
    h.code=code
    tick()
    assert(#played==0)
    h.charging=0
    tick() tick()
    h.charging=nil h.wind=.2
    tick() tick()
    h.wind=nil h.strike+=1
    tick() tick()
    if form[4]=="bow" then
        assert(table.concat(played,",")=="draw,bow",code)
        bows+=1
        h.wind=.2 tick() h.wind=nil tick()
        assert(#played==3 and played[3]=="draw")
    else
        assert(#played==1 and played[1]~="bow",code)
    end
end
assert(total==50 and bows==6)
table.clear(played)
s.cues={{source=1,sourceCode=h.code,pos=1,code="AUfn"},{source=1,sourceCode="stale",pos=1,code="AEim"}}
s.fx={{kind="blocked",source=1,pos=1},{kind="contact",victim=1,target=1,amount=10}}
tick()
assert(table.concat(played,",")=="ice_spell,block,hit")
print("PASS 50 attack bindings, six bow draws, charge to windup, cancel, swap, cast identity, block and hit")
"""
path = Path("tests/duel/sound.luau")
path.write_text(fixture, encoding="utf8")
try:
    runner = [os.environ["LUAU"]] if "LUAU" in os.environ else ["node", "tests/duel/run.mjs"]
    subprocess.run([*runner,path.as_posix()], check=True)
finally:
    path.unlink()
