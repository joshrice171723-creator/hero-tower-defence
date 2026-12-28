from pathlib import Path
import subprocess
src=next(Path('live').rglob('DuelClient.luau')).read_text()
art=next(Path('live').rglob('DuelCadence.luau')).read_text()
q=Path('tests/duel/movement.luau')
q.write_text(Path('tests/duel/arena.lua').read_text().split('local task=')[0]+'''
local orig=mt.__index
mt.__index=function(a,k)
 if k=="Lerp" then return function(a,b,v)return a+(b-a)*v end end
 return orig(a,k)
end
local function R()return {LookVector=V(0,0,1)} end
local state={slot=1}
local actors={{yaw=-math.pi/2,pos=V(0,0,0)}}
'''+src[src.index('local function renderHero'):src.index('    local intro=',src.index('local function renderHero'))]+'''
end
local h={pos=V(2,0,0),facing=V(1,0,0)}
local x=0
for _,time in {{.01,.07},{.03,.01},{.04,.01},{.10,.02}} do
 renderHero(1,h,time[2],time[1])
 assert(actors[1].pos.X>=x and math.abs(actors[1].yaw+math.pi/2)<.001)
 x=actors[1].pos.X
end
assert(x==2)
local CFrame={}
local art=(function()
'''+art+'''
end)()
local tested=0
for code,form in art.forms do
 local a={form=form,motion={engage=0,wind=0,drive=0,follow=0},ribbon={Clear=noop},flare={}}
 art.frame(a,{wind=.25,beat=1},1,false)
 assert(not a.ribbon.Enabled)
 art.frame(a,{wind=.05,beat=1},1.2,false)
 assert(a.ribbon.Enabled)
 a.release=1.25
 art.frame(a,{missed=true,recovery=.4},1.26,false)
 assert(a.ribbon.Enabled)
 art.frame(a,{},1.70,false) assert(not a.ribbon.Enabled)
 art.frame(a,{wind=.04},1.8,true) assert(not a.ribbon.Enabled)
 tested+=1
end
assert(tested==50)
print("PASS uneven frame interpolation, travel-facing, windup/release/whiff/cleanup/reduced animation states",tested)
''')
subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
q.unlink()
