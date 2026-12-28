"""Run from repo root with LUAU or the existing luau-web test runner.
Real lobby layout, gallery builder and texture routing. Roblox instances mocked.
"""
import os
from pathlib import Path
import subprocess
import tempfile

root = Path("live/src/StarterPlayer/StarterPlayerScripts")
layout = Path("live/src/ReplicatedStorage/Shared/HubLayout.luau").read_text()
visitors = (root / "PlazaVisitors.luau").read_text()
art = (root / "PlazaArt.luau").read_text()
env = (root / "PlazaEnvironment.luau").read_text()
src = """
local tiers={groups={}}
local function rgb() return {} end
local Color3,C={fromRGB=rgb},rgb
""" + layout[layout.index("local Plaza="):layout.index("return Plaza")] + visitors[visitors.index("local routes="):visitors.index("-- Rigid")] + """
local layout=Plaza
for index,g in Plaza.duelGates do
    local a=math.rad(g.yaw)
    assert(math.abs(a+math.sign(g.x)*Plaza.yaw)<1e-6)
    local c,s=math.cos(a),math.sin(a)
    local function point(l,d)
        return g.x+l*c+d*s,-g.n-l*s+d*c
    end
    local function inside(l,d)
        local x,z=point(l,d)
        return Plaza.gateAt(x*16,Plaza.center-z*16)
    end
    for _,l in {-7.19,0,7.19} do
        for _,d in {-10.79,0,4.49} do assert(inside(l,d)==index) end
        assert(not inside(l,-10.81) and not inside(l,4.51))
    end
    assert(not inside(7.21,0) and not inside(-7.21,0))
    local sign=math.sign(g.x)
    local x,z=point(-sign*9.8,-4.55)
    assert(math.abs(x)-1.4>13.5 and not inside(-sign*9.8,-4.55))
    local near=math.abs(point(-sign*8.36,-1.23))
    assert(near>12.36+5)
    local bed=20.5+layout.gardenShift.outward
    local bedZ=33.62-1.6+layout.gardenShift.arrival
    for i=0,359 do
        local u=math.rad(i)
        assert(not Plaza.gateAt(16*12.36*math.cos(u),Plaza.center-16*(20+12.36*math.sin(u))))
        local dx,dz=sign*(bed+7.66*math.cos(u))-g.x,bedZ+8.69*math.sin(u)+g.n
        assert(math.abs(dx*c-dz*s)>8.36 or dx*s+dz*c>4.5)
    end
    for _,r in routes do
        for k=0,20 do
            local dx,dz=r[2]+(r[4]-r[2])*k/20-g.x,r[3]+(r[5]-r[3])*k/20+g.n
            local d=dx*s+dz*c
            assert(math.abs(dx*c-dz*s)>9 or d < -13 or d>5,r[1])
        end
    end
    print(g.title,"inner edge",near,"projector",x,z)
end
for slot=0,99 do
    local x,y=Plaza.spawn(slot)
    assert(not Plaza.gateAt(x,y))
    assert((Plaza.center-y)/16>33.62-1.6+layout.gardenShift.arrival+8.69)
end
print("PASS rotated signup boundaries, compass, garden, visitor and spawn clearance")

-- No renderer needed to count surfaces. Both galleries run through the
-- production constructor with a dummy transform, ignoring decorative lights.
local function noop() end
local lantern,spire,light,heraldry=noop,noop,noop,noop
local frame={Position={X=0,Y=0,Z=0},RightVector={Z=1}}
setmetatable(frame,{__mul=function() return frame end})
local function F() return frame end
local R,pi=F,math.pi
local M={Brick=1}
local Enum={Material=M,NormalId={Back=1,Front=2,Left=3,Right=4,Top=5,Bottom=6}}
""" + art[art.index("local function showcaseArch"):art.index("local function lectern")] + """
local hosts={}
for side=1,2 do
    local function b(name,at,x,y,z,color,material)
        local host={Name=name,Size={X=x,Y=y,Z=z},CFrame=at,Material=material,side=side}
        table.insert(hosts,host)
        return host
    end
    gallery(b,frame,side,{},false)
end
local scene={root={GetChildren=function() return hosts end}}
local task={wait=noop}
local Instance={new=function() return {} end}
for _,small in {true,false} do
    local maps={inlay=1,masonry=2,rime=not small and 3,timber=not small and 4}
    local w={faces={}}
    scene.wash=w
""" + env[env.index("    local function stain("):env.index("    -- Restrict contacts")] + """
    local count={0,0}
    for _,t in w.faces do
        local p=t.Parent
        if t.ColorMapContent==2 then
            assert(t.StudsPerTileU==24 and t.StudsPerTileV==21)
            count[p.side]+=1
            p.seen=p.seen or {}
            assert(not p.seen[t.Face])
            p.seen[t.Face]=true
        end
    end
    print("Masonry per wing",count[1],count[2],"with trim",#w.faces)
    assert(count[1]==count[2] and wallFaces<448 and #w.faces<512)
    for _,p in hosts do
        if p.Name=="Gate tower" or p.Name=="Stone flank" then
            for f=1,4 do assert(p.seen[f]) end
        elseif p.Name=="Buttress" or p.Name=="Belfry" then
            assert(p.seen[1] and p.seen[3] and p.seen[4])
        elseif p.Name=="Gable block" or p.Name=="Flank pier" or p.Name=="Spandrel" then
            assert(p.seen[1])
        end
        p.seen=nil
    end
end
print("PASS both halls, matched wall maps, no repeated faces and bounded trim")
"""
with tempfile.TemporaryDirectory(dir="tests/duel") as folder:
    path = Path(folder).resolve().relative_to(Path.cwd()) / "forecourt.luau"
    path.write_text(src, encoding="utf8")
    runner = [os.environ["LUAU"]] if "LUAU" in os.environ else ["node", "tests/duel/run.mjs"]
    subprocess.run([*runner, str(path)], check=True)
