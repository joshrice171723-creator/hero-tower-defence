local Cast=require(script.Parent:WaitForChild("Cast"))
local Pilot=require(script.Parent:WaitForChild("Pilot"))
-- Local, anchored miniatures. Articulated pieces share their parent's pivot,
-- so shields, bows and cuffs follow the hand without physics or joint updates.
local C = require(game:GetService("ReplicatedStorage").Shared.Catalog)
local UnitMotion=require(script.Parent:WaitForChild("UnitMotion"))
local First=require(script.Parent:WaitForChild("FirstView"))
local HeroStandby=require(script.Parent:WaitForChild("HeroStandby"))
local Figures = {}
-- Sample after UnitMotion.pose. The second return identifies the equipment,
-- including staff props carried by units whose base rig has a different kind.
function Figures.weaponAnchor(actor)
    local point=UnitMotion.anchor(actor,"StaffTip")
    if point then return point,"staff" end
    point=UnitMotion.anchor(actor,"BowRest")
    if point then return point,"bow" end
    return nil
end


local V,F,R,rgb = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local metal,wood,neon = Enum.Material.Metal,Enum.Material.Wood,Enum.Material.Neon
local pi = math.pi
local sides = {-1,1}
local ink,skin = rgb(32,21,33),rgb(255,206,65)
local gold,amber = rgb(255,194,54),rgb(172,86,22)
local silver,frost = rgb(193,210,238),rgb(239,247,255)
local leather,boot = rgb(119,63,33),rgb(73,40,31)
local navy,blue,iris,violet = rgb(24,43,100),rgb(32,99,224),rgb(59,27,112),rgb(128,51,206)
local sky,ice,lilac = rgb(75,203,255),rgb(136,229,255),rgb(245,120,255)
local scarlet,rose,orange = rgb(181,41,53),rgb(244,82,119),rgb(242,106,29)
local pine,leaf,lime = rgb(23,117,69),rgb(79,183,36),rgb(166,243,46)
local teal,slate,ivory = rgb(18,149,156),rgb(74,88,126),rgb(255,242,210)
-- Costume colors, role, and sizing are shared with the enamel standby.
local dress = {
    Hmkg={"crown","sunblade",blue,ivory,gold,1.43},
    HC10={"crest","sword",scarlet,gold,orange}, HC24={"horn","axe",leather,silver,orange,1.52},
    HC30={"hat","staff",violet,gold,lilac}, HC06={"halo","staff",ivory,gold,gold},
    HC23={"hair","hammer",frost,gold,blue}, OC27={"horn","hammer",teal,amber,orange,1.51},
    EC14={"antler","staff",pine,ivory,lime}, Edem={"crest","sword",blue,silver,sky},
    EC11={"ice","fists",sky,ice,frost,1.83}, O00A={"horn","axe",pine,gold,leaf,1.51},
    EC29={"crown","sword",navy,silver,sky}, EC34={"hood","bow",pine,amber,leaf},
    HC33={"hood","bow",teal,silver,ice}, EC02={"antler","staff",teal,ivory,leaf,1.61},
    Emoo={"hood","bow",blue,silver,sky}, Hamg={"hat","staff",violet,amber,lilac},
    EC01={"pilot","gun",scarlet,silver,sky}, E00A={"hood","bow",violet,gold,rose},
    H00P={"crest","hammer",navy,gold,gold}, E00B={"ice","fists",slate,silver,sky,1.76},
    H00R={"tree","axe",pine,leather,lime}, H00S={"hair","staff",ivory,gold,blue},
    E00D={"antler","sword",teal,gold,lime}, H00U={"halo","staff",frost,silver,ice},
    HC08={"hood","bow",iris,gold,lilac}, UC31={"horn","axe",iris,slate,ice,1.52},
    OC03={"crown","sword",scarlet,slate,orange}, O009={"pilot","gun",iris,gold,orange},
    UC07={"hat","staff",violet,gold,lilac}, UC28={"antler","staff",iris,silver,rose},
    OC35={"hood","sword",scarlet,slate,rose}, OC26={"horn","hammer",scarlet,amber,rose},
    OC25={"horn","axe",scarlet,gold,orange,1.55}, HC22={"crown","sword",iris,gold,rose},
    UC13={"crest","hammer",iris,silver,ice}, UC09={"horn","hammer",iris,gold,orange,1.53},
    OC32={"hood","staff",navy,silver,lilac}, UC00={"ice","fists",iris,slate,orange,1.83},
    Udre={"horn","sword",iris,silver,rose}, Ulic={"hat","staff",iris,silver,ice},
    OC04={"hat","staff",scarlet,amber,orange}, EC36={"hood","sword",iris,amber,lilac},
    O00C={"pilot","gun",leather,gold,sky}, O00D={"hair","staff",violet,gold,rose},
    E00C={"antler","bow",iris,slate,lilac}, U005={"ice","fists",violet,silver,lilac,1.75},
    U006={"horn","axe",pine,slate,lime,1.58}, Otch={"horn","hammer",leather,gold,rose,1.59},
    U008={"halo","staff",navy,silver,ice},
}
-- Fixed looks. Never choose a costume by combat stats.
local battleScale={
    Udre=0.76,
    UC31=0.76,
    Otch=0.76,
    E00D=0.7711,
    UC28=0.7765,
    U006=0.7898,
    UC13=0.7949,
    OC26=0.8015,
    OC35=0.802,
    EC36=0.802,
    EC02=0.8084,
    HC06=0.8163,
    EC14=0.8186,
}
function Figures.figure(m,u,mine,pending)
    local t=u.t
    local d=C.units[u.code] or {}
    local display=Cast.display(u)
    local sample=Pilot.rig(u.code)
    local outfit=dress[display]
    if outfit then
        local size=outfit[6] or 1.32
        if u.uid~=nil then size*=battleScale[display] or 1
        elseif u.legendaryStand then size*=1.22 end
        if not u.uid and u.standScale then size*=u.standScale end
        if not pending and Cast.ready(u,sample) then return Cast.figure(m,u.code,size,u.uid~=nil,sample) end
        local kind,badge,left,shield=Cast.profile(display)
        m:SetAttribute("HeroArtReason",Pilot.heroFallbackReason(u))
        return HeroStandby.build(m,display,t,size,outfit,kind,badge,left,shield)
    end
    local scale=math.clamp((d.scale or 1)*.778,.59,1.16)
    local boss=(d.hp or 0)>12000
    if boss then scale=2.16 end
    if not pending and Cast.ready(u,sample) then return Cast.figure(m,u.code,scale,u.uid~=nil,sample) end
    if not pending and u.code=="n007" and Pilot.hasSentinel() then return Pilot.sentinel(m,scale) end
    if display=="E002" and u.hero then
        local kind,badge,left,shield=Cast.profile(display)
        return HeroStandby.build(m,display,t,scale,{"horn","fists",pine,ivory,lime},kind,badge,left,shield)
    end
    return First.actor(m,display,t,scale),u.hero,nil,nil,scale
end

function Figures.selector(m,t,pending)
    local sample=Pilot.rig("efon")
    if not pending and (Cast.loaded("efon") or sample) then return Cast.figure(m,"efon",1.32,false,sample) end
    local kind,badge,left,shield=Cast.profile("efon")
    local cloth,edge,light=blue,gold,sky
    if t==2 then cloth,edge,light=violet,lilac,rose end
    return HeroStandby.build(m,"efon",t,1.32,{"tree","fists",cloth,edge,light},kind,badge,left,shield)
end

local function pose(b,body,rx,ry,rz)
    b.group:PivotTo(body*b.at*R(rx,ry,rz))
end
function Figures.animate(a,body,leg,swing)
    local rig=a.legs
    if not rig or (rig.step==leg and rig.strike==swing) then return end
    rig.step,rig.strike=leg,swing
    local typeId=rig.kind
    if rig.head then pose(rig.head,body,.045*leg-.085*swing,0,0) end
    if rig.surge then pose(rig.surge,body,0,.38*leg+.23*swing,0) end
    if rig.tail then pose(rig.tail,body,.12*swing,.38*leg,0) end
    if typeId=="cart" then
        local phase=a.phase or 0
        local step=if leg==0 and phase==0 then 0 else (phase-(rig.prev or 0))%(2*pi)
        rig.prev=phase
        rig.spin=((rig.spin or 0)-step/(1.3*1.03*(a.size or 1)))%(2*pi)
    end
    if typeId=="fixed" then return end
    if typeId=="spider" then
        for i,b in ipairs(rig) do pose(b,body,leg*(i%2==0 and .68 or -.68),.17*swing,0) end
        return
    end
    if typeId=="cart" or typeId=="beast" or typeId=="tide" then
        for _,k in sides do
            if typeId=="cart" then
                pose(rig[k],body,rig.spin,0,0)
                pose(rig.arms[k],body,rig.spin,0,0)
            else
                if rig[k] then pose(rig[k],body,k*leg,0,0) end
                pose(rig.arms[k],body,-k*leg+.64*swing,0,0)
            end
        end
        return
    end
    local ranged=typeId=="bow" or typeId=="gun" or typeId=="crossbow"
    local thrust=typeId=="sunblade" or typeId=="sword"
    local reach=if rig.strikePitch then rig.strikePitch elseif ranged then -.25 elseif typeId=="staff" then -.57 elseif thrust then -.79 elseif typeId=="fists" then 1.15 else -.93
    local swingArm=leg*(ranged and .15 or .77)
    pose(rig[1],body,leg-.16*swing,0,.034+swing*.04)
    pose(rig[-1],body,-leg+.17*swing,0,-.034-swing*.04)
    -- Attack with the hand that owns the exported grip.
    local hand=if rig.leftHanded then -1 else 1
    if rig.pairedGrip then
        -- Equal pitch about collinear shoulder pivots preserves the support hand.
        local pitch=-hand*swingArm+swing*reach
        for _,k in sides do pose(rig.arms[k],body,pitch,0,0) end
    else
        pose(rig.arms[hand],body,-hand*swingArm+swing*reach,-hand*.34*swing,hand*(.06+.19*swing))
        pose(rig.arms[-hand],body,hand*swingArm+swing*(ranged and -.24 or rig.shield and .15 or -.6),hand*.15*swing,-hand*.06)
    end
    if rig.cape then pose(rig.cape,body,-math.abs(leg)*.42-swing*.21,.13*leg,leg*.055) end
end
return Figures
