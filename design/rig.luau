-- Minimal offline subset used by HeroStandby and the procedural UnitMotion path.
local Vector3={new=vector.create}
local frame={}
local function basis(p,x,y,z)
    return setmetatable({Position=p,x=x,y=y,z=z},frame)
end
local function translate(x,y,z)
    local p=if type(x)=="vector" then x else vector.create(x or 0,y or 0,z or 0)
    return basis(p,vector.create(1,0,0),vector.create(0,1,0),vector.create(0,0,1))
end
function frame.__mul(a,b)
    local function rotate(v) return a.x*v.X+a.y*v.Y+a.z*v.Z end
    return basis(a.Position+rotate(b.Position),rotate(b.x),rotate(b.y),rotate(b.z))
end
local function angles(x,y,z)
    local cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    local V=vector.create
    return basis(V(0,0,0),V(cy*cz,cx*sz+sx*sy*cz,sx*sz-cx*sy*cz),
        V(-cy*sz,cx*cz-sx*sy*sz,sx*cz+cx*sy*sz),V(sy,-sx*cy,cx*cy))
end
local CFrame={new=translate,Angles=angles}
local function rgb(r,g,b)
    return {r,g,b,Lerp=function(self,c,t)
        return rgb(r+(c[1]-r)*t,g+(c[2]-g)*t,b+(c[3]-b)*t)
    end}
end
local Color3={fromRGB=rgb}
local Enum={Material={},SurfaceType={},PartType={Cylinder="cylinder"}}
local parts={}
local Instance={}
function Instance.new(kind)
    local item={SetAttribute=function() end,IsA=function(_,class) return kind==class end,
        PivotTo=function(self,p) self.pose=p end}
    if kind=="Part" or kind=="WedgePart" then
        item.Shape=if kind=="Part" then "box" else "wedge"
        table.insert(parts,item)
    end
    return item
end
local noFX={gesture=function() return false end,active=function() return false end}
-- GAME SOURCES

local function matrix(m)
    local x,y,z,p=m.x,m.y,m.z,m.Position
    return x.X,x.Y,x.Z,0,y.X,y.Y,y.Z,0,z.X,z.Y,z.Z,0,p.X,p.Y,p.Z,1
end
local function sample(id,team,tier)
    table.clear(parts)
    local outfit,entry=dress[id],entries[id]
    local _,_,rig=Hero.build({},id,team,outfit[6] or 1.32,outfit,entry.kind,entry.badge,entry.left,entry.shield)
    local joints={rig.torso,rig.head,rig.arms[-1],rig.arms[1],rig[-1],rig[1]}
    print("hero",id)
    for _,part in parts do
        local s,c=part.Size,part.Color
        print("part",part.Parent.Name,part.Shape,s.X,s.Y,s.Z,math.round(c[1]),math.round(c[2]),math.round(c[3]),matrix(part.CFrame))
    end
    for _,j in joints do
        local p=j.at.Position
        print("pivot",j.group.Name,p.X,p.Y,p.Z)
    end
    for _,clip in {"Idle","Run","Attack","Cast"} do
        local a=Motion.stand({code=id,t=team,modelX=0,modelY=0},rig,translate())
        a.visualTier=tier
        a.driver=false -- no network Animator in standalone Luau
        a.to=a.now
        if clip=="Attack" then Motion.duelStrike(a,0)
        elseif clip=="Cast" then Motion.cast(a,0) end
        local count=if clip=="Idle" then 70 elseif clip=="Run" then 14 else math.ceil(a.duration*24)+1
        print("clip",clip,count)
        for i=0,count-1 do
            local now=i/24
            local root=a.now
            if clip=="Idle" then
                -- Center the gaze wave on its peak so both ends meet on replay.
                now+=math.pi/(2*1.24)-count/48
                a.idleDue=nil
            else
                if clip=="Run" then
                    a.weight,a.runBlend,a.cycle,a.motionActive=1,1,i/count,true
                end
                root=Motion.advance(a,now)
            end
            for _,j in joints do j.group.pose=root*j.at end
            if clip=="Idle" then Motion.idle(a,now,root.Position) else Motion.pose(a,root) end
            for _,j in joints do
                print("pose",i,j.group.Name,matrix(j.group.pose*translate(-j.at.Position)))
            end
        end
    end
end
for team,list in groups do
    for _,tier in {"Free","Pass","Legendary"} do
        for _,id in list[tier] do sample(id,team,tier) end
    end
end
