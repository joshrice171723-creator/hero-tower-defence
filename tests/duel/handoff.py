from pathlib import Path
import subprocess
c=next(Path('live').rglob('DuelClient.luau')).read_text()
prefix=Path('tests/duel/arena.lua').read_text().split('local task=')[0]
test=prefix+"""
local now=0
local os={clock=function()return now end}
local stats={builds=0,promoted=0,retries=0}
local actors,scene,screen,state={},{},{},{slot=1,target=2}
local Map={offset=V(0,0,1500)}
local Motion={stand=noop}
local F=function(v)return v end
local Enum={Font={}}
local px,text=function()return {} end,function()return {} end
local function model(name)
 return {Name=name,GetScale=function()return 1 end,ScaleTo=noop,PivotTo=function(a,f)a.at=f end,GetPivot=function(a)return a.at end,Destroy=function(a)a.dead=true end}
end
local Instance={new=model}
local shift=noop
local ready=false
local Pilot={fieldReady=function()return ready end}
local Pieces={preview=function(_,code,side,bust,champion,strict)
 assert(champion and strict,"primitive path allowed")
 if not ready then return end
 return model(code),model(),nil,V(3,6,3),V(0,0,0),true
end}
"""+c[c.index("local function arriving"):c.index("local function renderHero")]+"""
local f={{code="A",name="A",side=1,pos=V(0,0,0)}}
for i=1,30 do
 f[1].code=tostring(i)
 local old=actors[1]
 ready=false now+=1 syncActors(f,now)
 assert(actors[1].arrival and (not old or old.model.dead))
 local prior=actors[1]
 now+=.05 syncActors(f,now) assert(prior==actors[1])
 ready=true now+=.05 syncActors(f,now)
 assert(actors[1].detail and actors[1].model.Name==f[1].code and prior.model.dead)
 now+=.25 syncActors(f,now)
end
f[1].out=true syncActors(f,now)
assert(not actors[1] and stats.builds==60 and stats.promoted==30)
print("PASS 30 delayed swaps, strict art only, old crest destroyed, no steady rebuild, final cleanup")
"""
q=Path('tests/duel/actors.luau')
q.write_text(test)
subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
q.unlink()
