local Facade=require(script.Parent:WaitForChild("Facade"))
local Pilot=require(script.Parent:WaitForChild("Pilot"))
-- One approved mount per code, with a texture-free standby before admission.
local profiles = require(script.Parent:WaitForChild("TowerProfiles"))
local Tween = game:GetService("TweenService")
local Relief = require(script.Parent:WaitForChild("Relief"))
local First=require(script.Parent:WaitForChild("FirstView"))
local Glints=require(script.Parent:WaitForChild("CrystalGlints"))
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local Towers = {}
local V, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi = math.pi
local mat = Enum.Material
local metal, stone, wood, neon = mat.Metal, mat.Slate, mat.Wood, mat.Neon
local ink, iron, silver = rgb(21,22,40), rgb(56,60,85), rgb(162,181,202)
local brass, gold, honey = rgb(167,93,30), rgb(250,172,48), rgb(255,214,109)
local timber, oak = rgb(94,45,25), rgb(181,101,45)
local ruby, blue, moon = rgb(186,28,43), rgb(25,82,198), rgb(92,42,156)
local frost, ivory = rgb(151,226,255), rgb(241,241,225)
local ember, flame, acid = rgb(255,93,26), rgb(255,210,77), rgb(157,255,37)
local energy = {
    bolt=rgb(72,206,255), flare=ember, gore=rgb(255,42,45), ice=rgb(47,210,255),
    farshot=honey, hawk=rgb(194,74,255), viper=acid, lantern=flame, sling=ember,
    furnace=ember, ruin=rgb(217,73,255), venom=acid, tar=rgb(145,58,249), citadel=rgb(255,30,45),
}
local stations = setmetatable({}, {__mode="v"})
local function key(x,z) return math.round(x*16)*65536+math.round(z*16)+32768 end

function Towers.has(code)
    return profiles[code] ~= nil
end

-- Sunrise 02 fitted tips in weapon-pivot space (verification/fit.json).
-- The two multi-tip models still emit one visual per replicated strike.
local tips = {
    owtw={cf(0,.669800,3.103569)},
    o002={cf(0,.865598,3.877699)},
    o003={cf(-.979236,.860288,3.313869),cf(.979236,.929879,3.313869)},
    o001={cf(-1.264207,.893295,3.582763),cf(-.014924,1.145734,3.387563),cf(1.234359,1.398173,3.192364)},
    o004={cf(0,.689527,3.800000)},
    o000={cf(-.203603,1.325233,3.320256)},
}

function Towers.origin(start, color, finish)
    local m = stations[key(start.X,start.Z)]
    if m and m.Parent then
        local code = m:GetAttribute("TowerCode")
        local d = profiles[code]
        if d then
            local origin=V(start.X,m:GetAttribute("ShotHeight") or d[4],start.Z)
            local flash=m:FindFirstChild("Strike")
            if finish and flash and flash.Transparency<1 then
                local tip=flash.CFrame.Position
                -- Keep the center launch if the target is inside the bow's reach.
                if (finish.X-tip.X)*(finish.X-start.X)+(finish.Z-tip.Z)*(finish.Z-start.Z)>0 then
                    origin=tip
                end
            end
            return origin, energy[d[1]], code
        end
    end
    return start, color
end

-- All subassemblies are authored in local space, with positive Z forward.
local function toolkit(m, part)
    local function box(f,x,y,z,c,material,shape)
        return part(m,V(x,y,z),f,c,material,shape)
    end
    local function ring(f,d,h,c,material)
        return box(f,d,h,d,c,material,"c")
    end
    local function ball(f,d,c,material)
        return box(f,d,d,d,c,material,"s")
    end
    local function beam(a,b,w,h,c,material)
        return box(CFrame.lookAt((a+b)*.5,b),w,h,(a-b).Magnitude+.035,c,material)
    end
    local function diamond(f,r,c,material)
        return box(f*rot(0,0,pi/4),r,r,r*.34,c,material)
    end
    return {box=box,ring=ring,ball=ball,beam=beam,diamond=diamond}
end

-- Calibrated on 03J's decoded meshes. Lift from the authored pivot,
-- horizontal head multiplier and absolute plate height, in local studs.
-- Do not widen a 3.8-stud sweep or a wider authored weapon.
local crownY=1.24
local fit={
    owtw={10.2332,1.180,17.553},
    o002={12.1115,1.000,20.686},
    o003={14.2087,1.000,23.653},
    o001={15.7270,1.000,26.521},
    o004={14.6677,1.000,22.732},
    o000={19.5587,1.000,29.214},
    hctw={9.5878,1.180,18.681},
    h000={11.7359,1.180,22.021},
    h002={12.9213,1.180,24.385},
    h003={14.7919,1.180,27.254},
    h004={13.2833,1.180,25.501},
    h001={20.9110,1.096,29.863},
    o00E={10.7503,1.000,17.379},
    o00F={12.8721,1.000,23.064},
    o00K={12.9974,1.000,25.155},
    o00L={12.3035,1.167,24.209},
    h00M={13.1844,1.180,25.950},
    h00D={11.5545,1.009,20.314},
    h005={13.2861,1.160,21.713},
    o007={12.7029,1.180,21.169},
    o00J={12.3730,1.180,21.405},
    o005={12.3783,1.180,23.358},
    o008={16.5665,1.000,27.777},
}

-- Only widen the masonry. The gun and its bearing retain their authored
-- scale. Tight batteries have 8 studs between centers along one axis.
local function fittedSpan(span,offset,paired)
    local limit=if paired then 7.8 else 8.72
    return math.clamp(span*1.16,span,math.max(span,limit-2*math.abs(offset)))
end

local function foundation(u,size,at)
    local x,y=u.x,u.y
    local row=x and Layout.sites[x]
    local west=x and Layout.sites[x-128]
    local east=x and Layout.sites[x+128]
    local across=y and ((west and west[y]) or (east and east[y]))
    local along=y and row and (row[y-128] or row[y+128])
    return fittedSpan(size.X,at.X,across),fittedSpan(size.Z,at.Z,along)
end

local function dressFoot(m,u,g,kind,rank)
    local foot=m:FindFirstChildWhichIsA("MeshPart")
    local head=m:FindFirstChild("Weapon") or m:FindFirstChild("Brazier")
    local row=fit[u.code]
    if not (foot and head and row) then return 0 end
    local rise=row[1]
    local size=foot.Size
    local w,d=foundation(u,size,foot.Position)
    local y=foot.Position.Y
    local shoulder=y+size.Y*.5
    -- Keep the foundation center and weapon bearing. Grow the masonry
    -- below the weapon instead of doubling the radius of a battery.
    local gain=math.min(shoulder*.66,rise*.37)
    local stretch=1+gain/size.Y
    local baseHeight=rise-gain
    foot.Size=V(w,size.Y*stretch,d)
    foot.CFrame+=V(0,baseHeight+gain*.5,0)
    local pivot=head:GetPivot()
    local piece=head:FindFirstChildWhichIsA("MeshPart")
    local scale=V(row[2],crownY,row[2])
    local localPart=pivot:ToObjectSpace(piece.CFrame)
    piece.Size*=scale
    piece.CFrame=pivot*cf(localPart.Position*scale)*localPart.Rotation
    head:PivotTo(pivot+V(0,rise,0))
    m:SetAttribute("ArtRise",rise)
    m:SetAttribute("ShotHeight",pivot.Y+rise+(profiles[u.code][4]-pivot.Y)*crownY)
    local shadow=g.ring(cf(.085,.23,.08),math.max(w,d)*1.076,.084,ink,mat.SmoothPlastic)
    shadow.Name="Foot shadow"
    shadow.Transparency=.62
    shadow.CastShadow=false
    local plinth=Relief.foot(m,w*.986,d*.986,baseHeight+.078)
    if not plinth then
        plinth=g.ring(cf(0,baseHeight*.5,0),math.min(w,d)*.94,baseHeight+.11,iron,stone)
        g.ring(cf(0,baseHeight*.93,0),math.min(w,d),.20,brass,metal)
    end
    plinth.Name="Cut footing"
    local solar=u.t==1
    local sign=if solar then 1 else -1
    local cloth=if solar then blue else moon
    local edge=if solar then honey else frost
    local high=kind=="gore" or kind=="ice" or kind=="citadel"
    local k=if high then 1.12 elseif rank>=3 then 1.04 else .92
    -- The cut crystal sits in a dark bezel on a gilded, pointed standard.
    -- Keep it beside the barrel and outside the rotating assembly.
    local y0=shoulder+rise
    local f=cf(sign*w*.316,y0-1.37,-d*.166)*rot(0,-sign*.22,0)
    g.box(f*cf(0,-.47,0),.22,3.29,.23,brass,metal)
    local flag=f*cf(sign*.24*k,.006,0)
    g.box(flag*cf(0,.77*k,0),1.77*k,.183,.25,edge,metal)
    g.box(flag,1.433*k,1.47*k,.175,cloth,mat.Fabric)
    g.diamond(flag*cf(0,-.71*k,0),1.015*k,cloth,mat.Fabric)
    g.diamond(flag*cf(0,.032,.156*k),.985*k,edge,metal)
    local gem=g.diamond(flag*cf(0,.032,.314*k),.716*k,if solar then rgb(255,166,64) else rgb(159,180,255),neon)
    gem.Name="Crown crystal"
    gem.CastShadow=false
    -- The lower keep carries a cut jewel and paired buttresses. The silhouette
    -- rises alongside the shaft, leaving the weapon and its pivot unobstructed.
    local span=math.min(w,d)
    local core=math.min(span*.412,baseHeight*.55+.75)
    local inset=cf(0,baseHeight*.71,d*.426)
    local bezel=g.diamond(inset,core*.828,edge,metal)
    bezel.Name="Keystone bezel"
    local hue=if solar then rgb(66,199,255) else rgb(178,151,255)
    local facet=Facade.energy(u.t,kind)
    local socket=inset*cf(0,core*.044,core*.063)
    local crest=Facade.keystone(m,socket,core,baseHeight*.71+core*.044,facet,u.code,u.t)
    local inner=crest
        or Relief.prism(m,socket,V(core*.989,math.min(core*1.93,(baseHeight*.71+core*.044)/.465),core*.54),facet)
        or g.diamond(socket,core*.695,facet,neon)
    inner.Name="Keystone"
    inner.CastShadow=false
    -- Crest light already registered its cut tip. Also cover a native prism fallback.
    if not crest then
        Glints.bind(inner,socket.Position,facet,u.t,.78)
    end
    local anchor=Instance.new("Attachment")
    anchor.Name="TowerCrystal"
    anchor.CFrame=socket
    anchor.Parent=m.PrimaryPart
    if Facade.keep(m,u,w,d,baseHeight,y0,kind,rank) then return rise end
    for _,side in {-1,1} do
        local h=baseHeight+(if high then 1.095 elseif rank>=3 then .871 else .58)
        local corner=cf(w*.338*side,0,d*.331)
        g.box(corner*cf(0,h*.535,0)*rot(0,pi/4,0),.771,h*.96,.771,iron,stone)
        g.box(corner*cf(0,h,0)*rot(0,pi/4,0),.869,.241,.869,edge,metal)
        Relief.prism(m,corner*cf(0,h+.39*k,0),V(.819*k,1.29*k,.819*k),hue)
    end
    return rise
end

function Towers.build(m,u,part)
    local d=profiles[u.code]
    local kind,rank,h=d[1],d[2],d[3]
    local g=toolkit(m,part)
    local top=h+4
    local detail=Pilot.bolt(m,u.code,u.t)
    local row=fit[u.code]
    if detail then
        dressFoot(m,u,g,kind,rank)
        top=row[3]
        if tips[u.code] then m:SetAttribute("FittedBolt",true) end
    else
        top=row[3]
        local width=if kind=="lantern" then 4.65 else 5.48
        First.structure(m,u,top,width,energy[kind])
        m:SetAttribute("ArtRise",row[1])
        m:SetAttribute("ShotHeight",d[4]+row[1])
    end
    m:SetAttribute("TowerCode",u.code)
    -- One reusable flash per attacking tower. It fades between actual strikes.
    if kind~="lantern" then
        local pulse=g.ball(cf(0,m:GetAttribute("ShotHeight") or d[4],0),1.12,energy[kind],neon)
        pulse.Name="Strike"
        pulse.Transparency=1
    end
    return top
end

-- Publish the station only after the owning actor has been committed.
function Towers.bind(m,u)
    if u.x and u.y then stations[key(u.x/16,-u.y/16)]=m end
end
function Towers.fire(m,u)
    local turret=m:FindFirstChild("Weapon")
    if turret then
        turret:PivotTo(cf(turret:GetPivot().Position)*rot(0,pi*.5+u.angle,0))
    end
    local pulse=m:FindFirstChild("Strike")
    if not pulse then return end
    -- A strike powers the fixed channels. The rotating muzzle, contact
    -- effect, strike delay and projectile origin remain owned by combat.
    local lines=m:FindFirstChild("Bastion channels")
    if lines and not script.Parent:GetAttribute("ReducedMotion") then
        local rest=Facade.energy(u.t,profiles[u.code][1])
        lines.Color=rgb(244,255,255)
        Tween:Create(lines,TweenInfo.new(.164),{Color=rest}):Play()
    end
    local d=profiles[u.code]
    local fitted=turret and m:GetAttribute("FittedBolt") and tips[u.code]
    if fitted then
        local index=((u.strike or 1)-1)%#fitted+1
        local xz=fit[u.code][2]
        pulse.CFrame=turret:GetPivot()*cf(fitted[index].Position*V(xz,crownY,xz))
    else
        local reach=turret and (d[1]=="sling" and 2.2 or 3.17) or 0
        if m:FindFirstChild("Keystone") then reach*=fit[u.code][2] end
        pulse.CFrame=m:GetPivot()*rot(0,pi*.5+u.angle,0)*cf(0,m:GetAttribute("ShotHeight") or d[4],reach)
    end
    pulse.Size=V(.75,.75,.75)
    pulse.Transparency=.07
    Tween:Create(pulse,TweenInfo.new(.15),{Size=V(2.54,2.54,2.54),Transparency=1}):Play()
end

-- Both Hearts and their eight fixed guards retain the triple-height
-- treatment. Resolve the site from the same table used for server spawns.
function Towers.objective(m,u,top)
    local column=u.x and Layout.sites[u.x]
    local site=column and column[u.y]
    if not site or site[1]~=u.code or site[2]~=u.t then return top end
    local heart=u.code=="hhou" or u.code=="uzig"
    if not heart and u.code~="o007" then return top end
    local width=if heart then 1.20 else 1
    local scale=V(width,3,width)
    local turret=m:FindFirstChild("Weapon")
    local pivot=turret and turret:GetPivot()
    for _,p in m:GetDescendants() do
        if p:IsA("BasePart") and p~=m.PrimaryPart and p.Name~="Foot shadow" then
            local f=p.CFrame
            p.CFrame=cf(f.Position*scale)*f.Rotation
            -- Tilted gems and transients stay rigid. All authored meshes
            -- in this cluster are upright, including the yaw-only turret.
            if p.Name=="Enamel" and p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then
                -- A vertical Roblox cylinder carries its height on local X.
                p.Size*=V(scale.Y,scale.X,scale.Z)
            elseif math.abs(f.UpVector.Y)>.9999 and p.Name~="Strike" then
                p.Size*=scale
                Glints.resize(p,scale)
            end
        elseif p.Name=="TowerCrystal" and p:IsA("Attachment") then
            p.Position*=scale
        end
    end
    if pivot and not turret.PrimaryPart then
        -- Setting WorldPivot updates the bearing without moving the mesh twice.
        turret.WorldPivot=pivot+V(0,2*pivot.Y,0)
    end
    for _,name in {"ShotHeight","ArtRise"} do
        local y=m:GetAttribute(name)
        if y then m:SetAttribute(name,y*3) end
    end
    m:SetAttribute("ObjectiveRadius",heart and 10.95*width or 5.02*1.16)
    -- The dressed Heart tip is above its original 21-stud plate.
    return if heart then 71.5 else top*3
end

-- On the existing snapshot clock, let the player see their hero or
-- selected opponent through a tall foreground keep. Local visuals only.
-- Prepare each camera segment once per snapshot. Both ends move, so
-- nothing is cached across updates or shared between viewers.
local function segment(eye,actor)
    if not eye or not actor or not actor.now then return nil end
    local p=actor.now.Position+V(0,3.2,0)
    local dx,dz=eye.X-p.X,eye.Z-p.Z
    return {p=p,delta=eye-p,dx=dx,dz=dz,length2=math.max(.01,dx*dx+dz*dz)}
end
local function between(line,at,height,r)
    if not line then return false end
    local p=line.p
    local t=((at.X-p.X)*line.dx+(at.Z-p.Z)*line.dz)/line.length2
    if t<=0 or t>=1 then return false end
    local ray=p+line.delta*t
    local x,z=ray.X-at.X,ray.Z-at.Z
    return ray.Y>=at.Y and ray.Y<at.Y+height and x*x+z*z<r*r
end
function Towers.sight(actors,eye,hero,selected)
    local main=segment(eye,hero)
    local other=selected~=hero and segment(eye,selected)
    for _,a in actors do
        local radius=a.objectiveRadius
        if not radius and not fit[a.code] then continue end
        radius=(radius or 4.2*1.16)+(a.towerVeil and .7 or 0)
        local at=eye and a.now.Position
        local delta=at and a.objectiveRadius and eye-at
        local inside=delta and delta.Y<a.badgeHeight and delta.X^2+delta.Z^2<radius^2
        local hidden=eye and (inside or (hero~=a and between(main,at,a.badgeHeight,radius))
            or (selected~=a and between(other,at,a.badgeHeight,radius))) or false
        if hidden==(a.towerVeil==true) then continue end
        a.towerVeil=hidden
        for _,item in a.m:GetDescendants() do
            if item:IsA("BasePart") and item~=a.m.PrimaryPart and item.Name~="Strike" then
                item.LocalTransparencyModifier=if hidden then .79 else 0
            end
        end
    end
end

return Towers
