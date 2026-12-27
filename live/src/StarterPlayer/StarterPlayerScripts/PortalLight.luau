-- Cosmetic only. Use the existing gate coordinates and the current visible frame.
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local ice,white=Color3.fromRGB(68,225,255),Color3.fromRGB(220,255,255)
local Portal={}
local pads,slots={},{}
local anchors={}
function Portal.bind(region,attachment)
    anchors[region]=attachment
end
local visible,nextFrame,lastSync,stamp=nil,0,-2,nil
local function center(r) return V((r[1]+r[3])/32,0,-(r[2]+r[4])/32) end
for _,g in Layout.gates do
    local region=Layout.regions[g[2]]
    table.insert(pads,{source=g[2],destination=g[3],team=g[1],r=region,at=center(region),dest=center(Layout.regions[g[3]])})
end

local function hide(slot)
    if slot.pad then
        for _,p in slot.parts do p.Parent=nil end
        slot.pad=nil
    end
end
-- Windward silk. Only the nearest source gate can carry the standard.
-- It stays on the back quarter even while the lens follows an arrival.
local silk={}
local function lower()
    for _,part in silk do if part.Parent then part.Parent=nil end end
end
local function stitch(index,root,cf,size,color,glow,wedge)
    local part=silk[index]
    if not part then
        part=Instance.new(if wedge then "WedgePart" else "Part")
        part.Name=if glow then "Votive glass" else "Windward silk"
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
        part.Material=if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
        part.Transparency=0
        silk[index]=part
    end
    part.CFrame,part.Size,part.Color=cf,size,color
    if not part.Parent then part.Parent=root end
end
local function standard(root,pad,now)
    local C=Color3.fromRGB
    local sun=pad.team==1
    local gilt=if sun then C(243,165,56) else C(150,176,233)
    local silkColor=if sun then C(181,48,27) else C(74,46,153)
    local seam=if sun then C(255,205,93) else C(145,225,255)
    local wood=if sun then C(92,47,36) else C(46,43,79)
    local base=F(pad.at)*F(-3.04,.07,-2.26)
    local phase=now*2.52+pad.at.X*.15
    local gust=math.sin(phase)+.36*math.sin(phase*1.7)
    stitch(1,root,base*F(0,2.66,0),V(.16,5.32,.16),wood)
    stitch(2,root,base*F(0,5.41,0)*R(0,.44,.785),V(.41,.41,.34),gilt)
    stitch(3,root,base*F(.39,4.94,0),V(1.16,.13,.18),gilt)
    stitch(4,root,base*F(0,.39,0)*R(0,.785,0),V(.52,.78,.52),wood)
    local joint=base*F(-.04,4.87,0)
    for i=1,3 do
        local wave=math.sin(phase-i*.87)
        local panel=joint*R(0,.32*wave+.13*gust,.09+.093*wave)
        local depth=1.44-.085*i
        local cloth=silkColor:Lerp(seam,.14+.11*wave)
        stitch(4+i,root,panel*F(-.323,-depth*.5,0),V(.69,depth,.067),cloth)
        stitch(7+i,root,panel*F(-.323,-.08,0),V(.69,.123,.081),gilt)
        if i==1 then
            stitch(11,root,panel*F(-.35,-.71,0)*R(0,0,.785),V(.45,.45,.093),seam)
        end
        joint=panel*F(-.646,0,0)
    end
    stitch(12,root,joint*F(-.29,-.49,0)*R(math.pi,math.pi*.5,0),V(.072,1.06,.65),silkColor,false,true)
    -- A pendulum lags the cloth. Only the glass emits, with no extra PointLight.
    local hook=base*F(.86,4.91,0)*R(.14*math.sin(phase-.6),0,.23*math.sin(phase-1.13))
    stitch(13,root,hook*F(0,-.27,0),V(.06,.56,.06),wood)
    stitch(14,root,hook*F(0,-.57,0)*R(0,.785,0),V(.56,.12,.56),gilt)
    stitch(15,root,hook*F(0,-.94,0)*R(0,.785,0),V(.42,.66,.42),
        seam:Lerp(white,.22+.19*math.sin(phase*1.38)),true)
    stitch(16,root,hook*F(0,-1.29,0)*R(0,.785,0),V(.48,.11,.48),gilt)
end
local function clear()
    lower()
    for _,slot in slots do hide(slot) end
    for _,pad in pads do pad.started=nil pad.uid=nil end
    visible=nil
end
function Portal.sync(s,actors,now)
    if s.phase~="fight" or not s.time then clear() stamp=nil return end
    if stamp and (s.time<stamp or now-lastSync>1) then clear() end
    stamp,lastSync,visible=s.time,now,s.units
    for _,pad in pads do
        if pad.uid and not actors[pad.uid] then pad.started=nil pad.uid=nil nextFrame=0 end
    end
end

-- Blink is also used by spells. Require matching side, visible hero and exact
-- pad region (outgoing) or center (incoming). No inferred route or scheduled arrival.
function Portal.blink(x,y,team,now)
    if not visible or now-lastSync>1 then return false end
    local pos=V(x/16,0,-y/16)
    local cam=workspace.CurrentCamera
    if not cam then return false end
    if (pos-cam.Focus.Position).Magnitude>100 and (pos-cam.CFrame.Position).Magnitude<=330 then return false end
    for _,pad in pads do
        if pad.team~=team then continue end
        local r=pad.r
        local arrival=(pad.dest-pos).Magnitude<.001
        if not arrival and (x<r[1] or x>r[3] or y<r[2] or y>r[4]) then continue end
        local tolerance=if arrival then 64^2 else 1
        for _,u in visible do
            if u.hero and u.t==team and (u.x-x)^2+(u.y-y)^2<=tolerance then
                pad.started,pad.arrival,pad.uid=now,arrival,u.uid
                nextFrame=0
                return true
            end
        end
    end
    return false
end

local function paint(slot,index,root,at,size,col,alpha)
    local p=slot.parts[index]
    if not p then
        p=Instance.new(if index>=6 then "WedgePart" else "Part")
        p.Name="Gate light"
        p.Anchored=true
        p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
        p.Material=Enum.Material.Neon
        if index<3 then p.Shape=Enum.PartType.Cylinder end
        slot.parts[index]=p
    end
    p.CFrame,p.Size,p.Color,p.Transparency=at,size,col,alpha
    if not p.Parent then p.Parent=root end
end
function Portal.render(now,root)
    if not visible or now<nextFrame then return end
    local cam=workspace.CurrentCamera
    if not cam or now-lastSync>1 then clear() return end
    local quiet=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
    local light=quiet or input.TouchEnabled or workspace:GetAttribute("LowPortalFX")==true
    nextFrame=now+(light and .1 or .06)
    local focus=cam.Focus.Position
    local nearest,second,third
    local banner,best=nil,64
    for _,pad in pads do
        if not light then
            local d=(pad.at-focus).Magnitude
            if d<best then
                local _,on=cam:WorldToViewportPoint(pad.at)
                if on then banner,best=pad,d end
            end
        end
        local age=now-(pad.started or -2)
        local flashing=age<.42
        pad.pos=if flashing and pad.arrival then pad.dest else pad.at
        local distance=(pad.pos-focus).Magnitude
        if distance>105 then continue end
        pad.score=distance-(flashing and 120 or 0)
        if not nearest or pad.score<nearest.score then third,second,nearest=second,nearest,pad
        elseif not second or pad.score<second.score then third,second=second,pad
        elseif not third or pad.score<third.score then third=pad end
    end
    if banner then standard(root,banner,now) else lower() end
    for i=1,3 do
        local pad=if i==1 then nearest elseif i==2 then second else third
        local slot=slots[i]
        if not pad then if slot then hide(slot) end continue end
        if not slot then slot={parts={}} slots[i]=slot end
        slot.pad=pad
        local t=math.clamp((now-(pad.started or -2))/.42,0,1)
        local power=(1-t)^2
        local wave=quiet and 0 or math.sin(now*2.6+pad.at.X)
        local width=3.1+wave*.25+power*(quiet and .25 or 2.2)
        local anchor=anchors[if t<1 and pad.arrival then pad.destination else pad.source]
        local f=F(if anchor and anchor.Parent then anchor.WorldPosition else pad.pos+V(0,.76,0))
        local flat=f*F(0,.05,0)*R(0,0,math.pi/2)
        -- Spend the original pulse on a contracting core for departure,
        -- an opening one for arrival. Resting plates remain ice blue.
        local rim,center,ratio=ice,white,.56
        if power>0 then
            local iris=if pad.arrival then Color3.fromRGB(53,238,255)
                elseif pad.team==1 then Color3.fromRGB(255,145,34) else Color3.fromRGB(179,88,249)
            rim=ice:Lerp(iris,power)
            center=white:Lerp(iris,.56*power)
            if not quiet and not pad.arrival then ratio-=.35*power end
        end
        paint(slot,1,root,flat,V(.09,width,width),rim,.83-.04*wave-.57*power)
        paint(slot,2,root,flat*F(.06,0,0),V(.08,width*ratio,width*ratio),center,.78-.05*wave-.55*power)
        if light or pad.score>64 then
            for index=3,11 do if slot.parts[index] then slot.parts[index].Parent=nil end end
            continue
        end
        -- Aurora fins twist toward the eye on departure and fan out at arrival.
        -- One nearby anchor only. Do not author a second route or anticipate a blink.
        local _,onscreen=cam:WorldToViewportPoint(f.Position)
        if i==1 and onscreen then
            local release=if pad.arrival then power else -power
            local tint=if pad.team==1 then Color3.fromRGB(255,195,85) else Color3.fromRGB(199,139,255)
            for blade=0,2 do
                local turn=now*.89+blade*2.094395+release*.78
                local crest=.5+.5*math.sin(now*3.1+blade*2.094395)
                local h=1.04+.91*crest+power*2.05
                local pivot=f*R(0,turn,0)*F(0,.08,-1.42-.66*release)
                local lean=R(-.21+.47*release,.29,-.46)
                paint(slot,6+blade,root,pivot*lean*F(0,h*.5,0)*R(0,math.pi/2,0),
                    V(.29,h,1.28),ice:Lerp(tint,.24*crest),.62-.22*crest-.16*power)
                paint(slot,9+blade,root,pivot*lean*F(.27,h*.37,-.16)*R(0,math.pi/2,0),
                    V(.12,h*.74,.32),tint:Lerp(white,.29),.27+.18*crest)
            end
        else
            for index=6,11 do if slot.parts[index] then slot.parts[index].Parent=nil end end
        end
        for k=1,3 do
            local phase=(now*.63+k/3)%1
            local lift=phase*2.7+power*(pad.arrival and 4 or 2)
            local radius=1.35+power*(pad.arrival and 1.55 or -1.12)
            local size=.1+.26*math.sin(phase*math.pi)+power*.45
            local at=f*R(0,now*.8+k*2.094,0)*F(0,.24+lift,-radius)*R(0,now,.785)
            paint(slot,k+2,root,at,V(size,size*1.55,size),if k==2 then ice else white,
                .08+.86*math.abs(2*phase-1)^3)
        end
    end
end
return Portal
