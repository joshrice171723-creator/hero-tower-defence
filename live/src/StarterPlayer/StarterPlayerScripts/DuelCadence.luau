local forms={
    OC27={"heavy","Strike",2,"hammer"},
    Hmkg={"blade","BladeTip",1,"sunblade"},
    H00P={"heavy","Strike",1,"hammer"},
    O00A={"heavy","BladeTip",1,"axe"},
    HC10={"blade","BladeTip",3,"sword"},
    Emoo={"shot","Grip",1,"bow"},
    HC23={"heavy","Star",2,"hammer"},
    E00A={"shot","Grip",1,"bow"},
    Edem={"blade","BladeTip",2,"sword"},
    Hamg={"staff","StaffTip",1,"staff"},
    H00R={"heavy","AxeEdge",2,"axe"},
    E00D={"blade","BladeTip",2,"sword"},
    HC30={"staff","StaffTip",1,"staff"},
    H00U={"staff","StaffTip",2,"staff"},
    EC01={"shot","Muzzle",2,"gun"},
    EC29={"blade","BladeTip",1,"sword"},
    EC11={"heavy","Fist.L",2,"fists"},
    EC02={"staff","StaffTip",3,"staff"},
    H00S={"staff","Headpiece",1,"staff"},
    E00B={"heavy","Fist.L",2,"fists"},
    HC06={"staff","Headpiece",1,"staff"},
    EC34={"shot","Grip",2,"bow"},
    HC24={"heavy","AxeEye",3,"axe"},
    HC33={"shot","Grip",3,"bow"},
    EC14={"staff","StaffTip",3,"staff"},
    OC25={"heavy","AxeEdge",2,"axe"},
    HC22={"blade","BladeTip",3,"sword"},
    Ulic={"staff","StaffTip",3,"staff"},
    E00C={"shot","Grip",2,"bow"},
    UC07={"staff","StaffTip",1,"staff"},
    U008={"staff","StaffTip",1,"staff"},
    UC31={"heavy","Tip",2,"axe"},
    OC26={"heavy","Hammer",2,"hammer"},
    Otch={"heavy","Maul",1,"hammer"},
    UC00={"heavy","Strike.L",1,"fists"},
    O00D={"staff","StaffTip",2,"staff"},
    Udre={"blade","Tip",3,"sword"},
    UC13={"heavy","Impact",1,"hammer"},
    OC04={"staff","StaffTip",2,"staff"},
    HC08={"shot","Grip",1,"bow"},
    OC35={"blade","Tip",2,"sword"},
    U006={"heavy","Axe",2,"axe"},
    OC03={"blade","BladeTip",1,"sword"},
    UC09={"heavy","Strike",1,"hammer"},
    EC36={"blade","Tip",2,"sword"},
    UC28={"staff","StaffTip",3,"staff"},
    U005={"heavy","Fist.L",2,"fists"},
    O009={"shot","Muzzle",1,"gun"},
    O00C={"shot","Muzzle",1,"gun"},
    OC32={"staff","StaffTip",3,"staff"},
}
local Art={forms=forms}
-- Local presentation only. The server strike counter is the sole release trigger.
local function smooth(x)
    x=math.clamp(x,0,1)
    return x*x*(3-2*x)
end
-- Return wind, drive, follow and extra shoulder pitch/yaw/roll.
function Art.sample(kind,remaining,age,beat)
    local w,d,f=0,0,0
    if remaining then
        local duration=beat==2 and .2 or beat==3 and .4 or .3
        local progress=math.clamp(1-remaining/duration,0,1)
        w=.22+.78*smooth(progress*1.36)
        if kind=="heavy" then w=.26+.74*smooth(progress*1.7)
        elseif kind=="shot" then w=.38+.62*smooth(progress) end
        -- Ease into the commitment without emitting a projectile ahead of the server.
        local sweep=smooth(1-remaining/(kind=="heavy" and .185 or .095))
        w*=1-.70*sweep
        d=.68*sweep
    elseif age and age>=0 then
        local impact=kind=="heavy" and .18 or kind=="staff" and .16 or kind=="shot" and .065 or .10
        d=1-smooth(age/impact)
        f=smooth(age/impact)*(1-smooth((age-impact)/(kind=="heavy" and .20 or .18)))
    end
    if kind=="blade" then
        local side=beat==2 and -1 or 1
        return w,d,f,.31*d+.09*w,side*(-.39*w+.31*d+.36*f),side*(-.32*w+.38*d+.19*f)
    elseif kind=="heavy" then
        return w,d,f,.46*w+.12*d-.24*f,.17*w-.08*d-.19*f,-.18*w+.24*d
    elseif kind=="staff" then
        return w,d,f,.27*w+.24*d-.12*f,-.26*w+.09*d,.24*w+.14*d-.16*f
    end
    return w,d,f,.08*w+.16*d-.055*f,0,0
end

local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
function Art.bind(actor,side,compact)
    local profile=forms[actor.code]
    if not profile then return end
    actor.form=profile
    local arms=actor.rig and actor.rig.arms
    local tip
    for _,hand in {-1,1} do
        local joint=arms and arms[hand]
        if not joint then continue end
        local marker=joint.group:FindFirstChild(profile[2],true)
        if marker and marker:IsA("Attachment") and marker.Parent:IsA("BasePart") then
            actor.weaponHand=hand
            tip=marker
            break
        end
    end
    if not tip then return end
    actor.tip=tip
    local tier=profile[3]
    local tint=side==1 and Color3.fromRGB(255,190,75) or Color3.fromRGB(174,145,255)
    local shine=side==1 and Color3.fromRGB(255,250,202) or Color3.fromRGB(202,248,255)
    -- A single short ribbon on the weapon mesh. No new world parts or render connections.
    local grip=tip.Parent:FindFirstChild("Grip")
    local delta=grip and grip:IsA("Attachment") and grip.Position-tip.Position or V(0,-.55,0)
    if delta.Magnitude<.05 then delta=V(0,-.48,0) end
    local seat=Instance.new("Attachment")
    seat.Name="CadenceRoot"
    seat.Position=tip.Position+delta.Unit*math.min(delta.Magnitude,.46+.31*tier)
    seat.Parent=tip.Parent
    local ribbon=Instance.new("Trail")
    ribbon.Enabled=false ribbon.Attachment0=tip ribbon.Attachment1=seat
    ribbon.Color=ColorSequence.new(shine,tint)
    ribbon.Lifetime=(compact and .087 or .117)+tier*.023
    ribbon.MinLength=.045 ribbon.MaxLength=6
    ribbon.LightEmission=.78
    ribbon.Transparency=NumberSequence.new(.38-tier*.08,1)
    ribbon.WidthScale=NumberSequence.new(1,0)
    ribbon.Parent=seat
    actor.ribbon=ribbon
    local flare=Instance.new("Beam")
    flare.Enabled=false flare.Attachment0=seat flare.Attachment1=tip
    flare.Color=ribbon.Color flare.LightEmission=1 flare.FaceCamera=true
    flare.Width0=.025 flare.Width1=.075+.045*tier
    flare.Segments=1 flare.Transparency=NumberSequence.new(.49-.09*tier)
    flare.Parent=seat actor.flare=flare
end
function Art.hide(a)
    if a.ribbon then
        if a.ribbon.Enabled then a.ribbon.Enabled=false end
        if a.showing then a.ribbon:Clear() end
        a.flare.Enabled=false a.showing=false
    end
end
function Art.frame(a,h,now,suppressed)
    a.weight=nil
    if not a.form then return end
    local r=a.motion
    if h.wind then
        a.beat=h.beat a.release=nil
        if a.windSample~=h then a.deadline=now+h.wind a.windSample=h end
    else a.deadline=nil a.windSample=nil end
    local left=a.deadline and math.max(.001,a.deadline-now)
    local age=a.release and now-a.release
    if suppressed or h.out or h.guarding then
        a.release=nil Art.hide(a) return
    end
    if not left and (not age or age>.38) then
        if a.ribbon then a.ribbon.Enabled=false a.flare.Enabled=false end
        return
    end
    local w,d,f,x,y,z=Art.sample(a.form[1],left,age,a.beat)
    local mix=age and smooth((age-.19)/.19) or 0
    r.engage=math.min(1,w+d+f)*(1-mix)+r.engage*mix
    r.wind,r.drive,r.follow=w*(1-mix)+r.wind*mix,d*(1-mix)+r.drive*mix,f*(1-mix)+r.follow*mix
    local heavy=a.form[1]=="heavy"
    if heavy or a.form[1]=="blade" then
        local k=heavy and 1.16 or .94
        local load=w*(1-mix)
        local drive=(d+.6*f)*(1-mix)
        a.weight={load=load*k,drive=drive*k,brace=math.min(1,load+drive)}
        x+=k*(.28*w-.31*d-.16*f)
        y+=k*(.29*w-.32*d)
    end
    if a.ribbon then
        a.ribbon.Enabled=(left~=nil and left<.085) or (age~=nil and age<.22)
        a.flare.Enabled=left~=nil or (age~=nil and age<.09)
        a.showing=true
    end
    return x*(1-mix),y*(1-mix),z*(1-mix)
end
function Art.finish(a,x,y,z,base)
    if not x or not a.weaponHand then return end
    local arms=a.rig.arms
    local hand=a.weaponHand
    local group=arms[hand].group
    if not group.Parent then return end
    local q=a.weight
    if q and base and a.rig.torso then
        local w,d=q.load,q.drive
        local hip=a.motion.hip or 2.5
        local hinge=base*F(0,hip,0)
        local shift=hinge*F(hand*.09*w,-.18*w-.12*d,.24*w-.39*d)
            *R(.09*w-.17*d,hand*(.33*w-.4*d),hand*.08*d)*hinge:Inverse()
        for _,j in {a.rig.torso,a.rig.head,arms[1],arms[-1]} do
            if j then j.group:PivotTo(shift*j.group:GetPivot()) end
        end
        for _,side in {-1,1} do
            local leg=a.rig[side]
            if leg then
                local lead=side==-hand
                local step=lead and -.38*q.brace or .18*w
                local foot=base*F(0,lead and .085*math.sin(math.pi*q.brace) or .11*d,step)
                    *leg.at*R(lead and 0 or -.12*d,side*.12*q.brace,0)
                leg.group:PivotTo(leg.group:GetPivot():Lerp(foot,q.brace))
            end
        end
    end
    local pivot=group:GetPivot()
    local transform=pivot*R(x,y*hand,z*hand)*pivot:Inverse()
    group:PivotTo(transform*pivot)
    -- Move both arms about the same pivot to preserve the nock and two-handed grips.
    local other=arms[-hand]
    if other and (a.form[4]=="bow" or a.rig.pairedGrip) then
        other.group:PivotTo(transform*other.group:GetPivot())
    end
end
function Art.origin(actors,e,offset)
    -- Never infer ownership by proximity. A swap or a missing caster uses the event coordinates.
    local a=e.source and actors[e.source]
    if not a or a.code~=e.sourceCode or a.side~=e.side or not a.posed or (a.selfFade or 0)>0 then return end
    if not a.tip or not a.tip.Parent then return end
    local tip=a.tip.WorldPosition
    if (tip-offset-a.pos).Magnitude<10 then return tip,a.form end
end
return Art
