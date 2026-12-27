local WolfBinder=require(script.Parent:WaitForChild("WolfBinderFX"))
local Cinder=require(script.Parent:WaitForChild("CinderVowFX"))
local Night=require(script.Parent:WaitForChild("TyrantFX"))
local Regent=require(script.Parent:WaitForChild("RegentFX"))
local RootElder=require(script.Parent:WaitForChild("RootElderFX"))
-- Client geometry only. One render driver, no detached tweens or delayed callbacks.
local Profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local Veil=require(script.Parent:WaitForChild("VeilWalkerFX"))
local Contact=require(script.Parent:WaitForChild("ContactArt"))
local Scribe=require(script.Parent:WaitForChild("BoneScribeFX"))
local Silk=require(script.Parent:WaitForChild("SilkMatronFX"))
local Art={}
local Hawk=require(script.Parent:WaitForChild("WinterHawkFX"))
local Aura=require(script.Parent:WaitForChild("AuraArt"))
local Glints=require(script.Parent:WaitForChild("CrystalGlints"))
local WeaponFX=require(script.Parent:WaitForChild("WeaponFX"))
local Pulse=require(script.Parent:WaitForChild("CombatPulse"))
local Audio=require(script.Parent:WaitForChild("Feedback"))
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local Book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Warren=require(script.Parent:WaitForChild("WarrenFX"))
local lastPhase,covered,snap,dawn
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local ink=rgb(31,27,69)
local palette={
    fire=rgb(255,92,24), frost=rgb(27,197,255), storm=rgb(176,101,255),
    beam=rgb(244,78,192), poison=rgb(157,220,34), heal=rgb(18,222,140),
    blink=rgb(41,206,212), burst=rgb(255,182,46), guard=rgb(35,139,255),
    control=rgb(244,78,126), summon=rgb(66,226,203), melee=rgb(255,123,47),
}
local jobs,free,halos={},{},{}
local previous,lastFrame,lastSync,root=nil,-1,-1,nil
local function release(list)
    for _,p in list do
        p.Parent=nil
        if p.Shape~=Enum.PartType.Block then p.Shape=Enum.PartType.Block end
        table.insert(free,p)
    end
end
local powder,nextDrift=nil,0
local function clearDrift()
    if powder then release(powder) powder=nil end
end
local function take(count,name,cosmetic,parent)
    -- Only unused trace parts may hold ground marks. Retire inscriptions
    -- before a new Night wake, and yield both sets to live actions.
    local spare=if cosmetic then 0 else Night.reserve(60-6*#jobs-count-(powder and 6 or 0),release)
    Scribe.reserve(spare,release)
    if #free<count then Scribe.yieldParts(count-#free,release) end
    if #free<count then clearDrift() end
    local list={}
    for i=1,count do
        local p=table.remove(free) or Instance.new("Part")
        p.Anchored=true
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=false
        p.Transparency=1
        p.Name=name
        p.Parent=parent or root
        list[i]=p
    end
    return list
end
local function paint(p,f,size,color,alpha)
    p.Shape=Enum.PartType.Block
    p.CFrame=f
    p.Size=size
    p.Color=color
    p.Material=if color==ink then Enum.Material.SmoothPlastic else Enum.Material.Neon
    p.Transparency=alpha
end
local function retire(j)
    if j.elder then RootElder.release(j) end
    if j.hawkBurst then Hawk.release(j) end
    Ribbon.release(j)
    if j.scribe and Scribe.finish(j,release) then return end
    release(j.parts)
end
local function reset()
    Scribe.clear(release)
    Night.clearAsh(release)
    Silk.sync(nil)
    dawn=nil
    covered,snap=nil,nil
    Aura.clear()
    Glints.clear()
    clearDrift()
    Pulse.reset()
    for _,j in jobs do retire(j) end
    for _,h in halos do Ribbon.release(h) release(h.parts) end
    table.clear(jobs)
    table.clear(halos)
    previous=nil
    lastFrame=-1
end

local hot=rgb(255,244,174)
local ice=rgb(190,252,255)
-- One continuous ribbon in attacker space. The leading tip crosses center
-- at UnitMotion's drive peak. Trailing segments taper as the hand recovers.
-- Ellipsoid sections overlap along the sampled cutting edge.
local function blade(p,at,w,length,tint,fade)
    p.Shape=Enum.PartType.Ball
    p.Material=Enum.Material.Neon
    p.Size=V(.42*w,1.82*w,length*1.24+.14)
    p.CFrame=at
    p.Color=tint
    p.Transparency=fade
end
local function slash(j,age)
    if j.first then return Ribbon.cut(j,age) end
    local actor=j.source.actor
    local duration=math.clamp(actor.duration or .265,.14,.36)
    local peak=if actor.motionContactAt and actor.pulse then math.max(.001,actor.motionContactAt-actor.pulse) else .22*duration
    local t=age/(duration+.035)
    if t>=1 then return false end
    -- Sample the existing posed weapon after UnitMotion.pose. Store six
    -- positions on this job and drop the trail on discontinuous motion.
    local tipNow=WeaponFX.position(actor)
    if tipNow then
        local tip=tipNow
        for i=1,6 do
            local old=j[i]
            j[i]=tip
            local length=old and (old-tip).Magnitude or 0
            if length>.035 and length<12 then
                local w=(1-i*.12)*.78
                blade(j.parts[i],CFrame.lookAt((old+tip)*.5,tip),w,length,
                    i==1 and hot or i==6 and ink or j.team,math.min(1,.087*i+t*t))
            else
                j.parts[i].Transparency=1
            end
            tip=old or tip
        end
        return true
    end
    local size=math.clamp((actor.badgeHeight or 8)/8,.85,1.65)
    local hand=actor.hand or 1
    local lead=math.min(1,.5*(age/peak)^1.45)
    local span=.08+.86*math.sin(math.min(1,t*1.75)*math.pi*.5)
    local frame=actor.now
    local tip
    for i=0,6 do
        local k=lead-span*i/6
        local angle=hand*(2*k-1)*1.12
        local edge=(frame*R(0,angle,0)*F(0,(5.65-2.2*k)*size,-4.95*size)).Position
        if tip then
            local width=(1-i*.122)*size*(.48+.52*lead)
            local at=CFrame.lookAt((tip+edge)*.5,tip)
            blade(j.parts[i],at,width,(tip-edge).Magnitude,
                if i==1 then hot elseif i==6 then ink else j.team,
                math.clamp(.04*i+math.max(0,t-.43)*1.7,0,1))
        end
        tip=edge
    end
    return true
end

local function point(j,t,rise)
    return j.a+(j.b-j.a)*t+V(0,4*rise*t*(1-t),0)
end
-- Non-tower shots share the current six parts, camera clock and trajectory.
local block,ball,wedge,cylinder=Enum.PartType.Block,Enum.PartType.Ball,Enum.PartType.Wedge,Enum.PartType.Cylinder
local glow,metal,matte=Enum.Material.Neon,Enum.Material.Metal,Enum.Material.SmoothPlastic
local steel,wood,brass=rgb(64,89,133),rgb(85,45,31),rgb(255,183,55)
local function solid(p,shape,mat,cf,size,c,alpha)
    if p.Shape~=shape then p.Shape=shape end
    if p.Material~=mat then p.Material=mat end
    p.CFrame=cf
    p.Size=size
    p.Color=c
    p.Transparency=alpha
end
local function bead(p,f,r,c,alpha)
    solid(p,ball,glow,f,V(r,r,r),c,alpha)
end
local function launchScale(at)
    local cam=workspace.CurrentCamera
    if not cam then return 1 end
    return math.clamp(1+((cam.CFrame.Position-at).Magnitude-88)*.003,1,1.42)
end

local function arrow(p,f,t,c,s,len)
    -- Negative Z is forward. Mirror two wedge halves across the shaft.
    -- Grow from the rest, never lay a full shaft through the archer at release.
    local reach=math.clamp(len*t/6.15,.04,s)
    local width=math.min(s,reach*3)
    local cant=.09*math.sin(t*4)
    solid(p[1],cylinder,matte,f*F(0,0,3.34*reach)*R(0,math.pi*.5,0),
        V(5.38*reach,.49*width,.49*width),wood,0)
    for i=1,2 do
        local side=i*2-3
        local face=f*R(0,0,cant+side*math.pi*.5)
        solid(p[i+1],wedge,metal,face*F(0,.68*width,1.16*reach),
            V(.54*width,1.36*width,2.32*reach),i==1 and steel or brass,0)
        local fin=f*R(0,0,cant+side*math.pi*.5-.38)
        solid(p[i+3],wedge,matte,fin*F(0,.46*width,5.22*reach)*R(-.20,0,0),
            V(.32*width,.78*width,1.56*reach),i==1 and c or ink,0)
    end
    -- One short tapered wake. It ends behind the feathers, not at the shooter.
    local wake=math.clamp((len*t-6.05*s)*.86,.055,1.78*s)
    solid(p[6],wedge,glow,f*F(0,0,6.02*reach+wake*.5)*R(0,math.pi,1.22),
        V(.22*width,.48*width,wake),c,if wake<.1 then 1 else .32+.65*t*t)
end

local function missile(p,f,t,key,c,s,len,rig)
    local cold=key=="frost"
    local venom=key=="poison"
    local shot=rig=="gun" or rig=="cart"
    local size=math.min(s,.25+len*t*.3)
    local r=size*(if rig=="gun" then .65 elseif rig=="cart" then .94 else 1)
    local head=f*F(0,0,r*.96)
    local light=if cold then ice elseif venom then rgb(226,255,132) elseif key=="fire" or shot then hot else ice
    if shot then
        solid(p[1],ball,metal,head,V(1.9*r,1.9*r,1.9*r),steel,0)
        solid(p[2],cylinder,metal,head*R(0,math.pi*.5,0),V(.50*r,2*r,2*r),brass,0)
    else
        bead(p[1],head,2.22*r,c,0)
        bead(p[2],head*F(0,.49*r,-.46*r),1.56*r,light,.03)
    end
    for i=1,2 do
        local side=i*2-3
        local spin=f*R(0,0,side*math.pi*.5+3.4*(t-.5))
        if shot or venom then
            bead(p[i+2],spin*F(0,.85*r,1.75*r),r*(venom and .92 or .60),i==1 and light or c,.13+.38*t)
        else
            -- Ice points forward. Flame and staff fins sweep back.
            local at=spin*F(0,1.04*r,1.45*r)*R(cold and .18 or -.19,0,0)
            if not cold then at*=R(0,math.pi,0) end
            solid(p[i+2],wedge,glow,at,V(.68*r,1.25*r,2.89*r),i==1 and c or light,.10)
        end
    end
    local fade=math.clamp((len*t-1.9*s)/(2*s),0,1)*(1-.72*t*t)
    bead(p[5],f*F(0,0,r*2.39),r*1.35,c,1-.79*fade)
    bead(p[6],f*F(0,0,r*3.54),r*.74,light,1-.48*fade)
end

local cobalt,teal,indigo=rgb(20,68,157),rgb(26,205,228),rgb(71,42,152)
local function crystal(j,f,t,s)
    local p=j.parts
    local cold=j.key=="frost"
    local core=cold and cobalt or indigo
    local light=cold and teal or rgb(145,72,238)
    if cold and t==0 and j.link then
        local at=F(j.link)
        bead(p[1],at,1.23*s,core,.06)
        bead(p[2],at,1.71*s,light,.58)
        for i=3,6 do
            local edge=at*R(0,i*math.pi*.5,.65)*F(0,.37*s,-.97*s)
            solid(p[i],wedge,glow,edge,V(.26,.41,.94)*s,light,.2)
        end
        return
    end
    local head=f*R(0,0,t*3.6)
    local width=cold and 1.23*s or s
    local h=math.min(1,.48+4*t)*width
    -- Dark metal facets preserve the outline in snow and under bloom.
    solid(p[1],block,metal,head*F(0,0,h)*R(.51,.63,.72),V(1.83,1.87,1.93)*h,core,0)
    bead(p[2],head*F(0,.57*h,.38*h),.99*h,light,.13)
    for i=1,4 do
        local side=head*R(0,0,i*math.pi*.5)
        local fin=side*F(0,1.01*h,1.3*h)*R(.19,0,0)
        if not cold then fin*=R(0,math.pi,0) end
        local bright=i%2==0
        solid(p[i+2],wedge,if bright then glow else matte,fin,V(.67,1.12,3.12)*h,
            if bright then light elseif cold then rgb(88,159,223) else cobalt,if bright then .22 else .05)
    end
end
-- A single visible release keeps the original six trace pieces, projected
-- along the real flight tangent. Specials never acquire a new destination.
local function payload(j,f,t,s)
    local d,p=j.design,j.parts
    local r=math.min(s,.2+j.length*t*.22)
    local name=d.name
    if d.cut=="wing" or name=="needle" then
        arrow(p,f,t,d.high,s,j.length)
        local twist=name=="thorn" and .59 or name=="needle" and .11 or .31
        for i=1,2 do
            local w=p[1+i]
            w.Color=if i==1 then d.low else d.high
            w.CFrame*=R(twist,0,0)
            local feather=p[3+i]
            feather.Size*=V(1,1.42,1.26)
            feather.Color=i==1 and d.low or d.high
            feather.Material=if i==2 then glow else matte
        end
        return
    end
    if d.cut=="shot" then
        missile(p,f,t,"bolt",d.high,s,j.length,"gun")
        p[1].Color=d.low
        p[2].Material=glow
        p[2].Color=d.high
        return
    end
    local tooth=d.cut=="tooth"
    local orb=d.cut=="orb" or name=="seed" or name=="lantern" or (j.legend and name=="web")
    local spin=f*R(0,0,t*4*d.spin)
    local size=if tooth then .6 elseif name=="ink" then 1.3 else .99
    local head=spin*F(0,0,r*1.16)
    if orb then
        if j.legend then
            local radius=size*r
            solid(p[1],ball,matte,head,V(2.46,2.46,2.68)*radius,d.low,.35)
            bead(p[2],head*F(0,0,-.29*r),1.74*r,d.high,.04)
        else
            bead(p[1],head,size*r*2,d.low,0)
            bead(p[2],head*F(.22*r,.64*r,-.54*r),r*(name=="pearl" and 1.34 or .91),d.high,.03)
        end
    elseif tooth then
        for i=1,2 do
            local side=i*2-3
            solid(p[i],wedge,i==1 and glow or metal,spin*R(0,0,side*1.57)*F(0,.37*r,2.27*r),
                V(.67,.94,4.55)*r,i==1 and d.high or d.low,.04)
        end
    else
        solid(p[1],block,metal,head*R(.6,.68,.11),V(1.56,1.63,1.74)*r,d.low,0)
        bead(p[2],head*F(.24*r,.43*r,-.44*r),1.18*r,d.high,0)
    end
    for i=1,4 do
        local a=spin*R(0,0,i*math.pi/2)
        local wide=name=="web" or name=="seed"
        local h=if tooth then .63 elseif wide then 1.17 else .91
        local z=if name=="lantern" then 3.14 elseif name=="web" then 2.31 else 1.8
        local row=a*F(0,h*r,z*r)
        if name=="ink" or name=="pearl" then
            bead(p[i+2],row*F(0,0,i*.51*r),(.92-i*.13)*r,i%2==0 and d.high or d.low,.09+.21*t)
        else
            local bend=if name=="web" then .98 elseif name=="seed" then .56 elseif tooth then -.44 else .26
            local l=if tooth then 1.27 elseif name=="lantern" then 3.74 else 2.25
            solid(p[i+2],wedge,i%2==0 and glow or metal,row*R(bend,math.pi,.17),
                V(.41,h,l)*r,i%2==0 and d.high or d.low,.08)
        end
    end
end

-- A travelling heart, translucent shell and four hooked petals. Use
-- the six trace parts already assigned to this event, including on touch.
local function comet(j,f,t,s)
    local p,d=j.parts,j.design
    local r=s*math.min(1,.57+j.length*t*.12)
    local tone=j.tone
    local head=f*F(0,0,r)*R(0,0,d.spin*t*5)
    local size=(1.72+.24*math.sin(t*math.pi))*r
    bead(p[1],head,size,tone,.04)
    solid(p[2],ball,matte,head,V(2.69,2.69,2.97)*r,d.low,.48)
    for i=1,4 do
        local long=i%2==0
        local radius=(long and 1.07 or 1.34)*r
        local axis=head*R(0,0,i*math.pi*.5)*F(0,radius,r*(long and .99 or .28))
        local tilt=d.bend*(long and .45 or -.39)
        solid(p[i+2],wedge,long and glow or metal,axis*R(tilt,math.pi,.24),
            V(.57,1.16,long and 3.9 or 2.24)*r,long and tone or d.high,.07)
    end
end

-- Accepted activation only. These forms live on the caster, never on a
-- guessed target. Existing wave, ice shatter and cry remain independent.
local castGui=game:GetService("GuiService")
local castInput=game:GetService("UserInputService")
local function invocation(j,t)
    local d,role,p=j.design,j.role,j.parts
    local a=j.source.actor
    local h=math.clamp(a.badgeHeight or 9,6,13)*(a.powerScale or 1)
    local k=1-(1-t)^3
    local base=a.now
    local tip,kind=WeaponFX.position(a)
    if Cinder.active(a) and (j.source.skill=="AOsh" or j.source.skill=="AEim") then
        return Cinder.invoke(j,t,tip)
    end
    local casting=tip and (kind=="staff" or (j.legend and (kind=="bow" or kind=="edge")))
    local hand=casting and F(tip) or base*F(0,h*.58,-1.12)
    local tyrant=j.source.skill=="AUcs" and Night.active(a)
    if tyrant and casting and t<.28 then j.galeSocket=F(tip)*base.Rotation end
    if j.legend and t<.28 then
        -- Collapse into the actual socket during anticipation. Reuse the
        -- same six pieces for the existing ability-specific release.
        local u=t/.28
        local radius=(1-u)*1.92+.65
        bead(p[1],hand,.82+1.29*u,d.high,.07)
        solid(p[2],ball,matte,hand,V(1,1,1)*(1.71+1.25*u),d.low,.57)
        for i=3,6 do
            local at=hand*R(0,0,i*math.pi*.5+u*d.spin)*F(0,radius,0)*R(.54,.2,.64)
            local tint=if i%2==0 then d.high elseif tyrant then rgb(247,178,255) else j.color
            solid(p[i],wedge,glow,at,V(.38,.93,1.54),tint,.11)
        end
        return true
    end
    if j.legend then
        t=(t-.28)/.72
        k=1-(1-t)^3
    end
    local pulse=math.sin(math.pi*t)
    if tyrant and j.galeSocket and not castInput.TouchEnabled and not castGui.ReducedMotionEnabled
        and not script.Parent:GetAttribute("ReducedMotion") then
        -- A second, smaller pair opens at release and folds into sparks.
        -- Hold the last visible socket rather than moving the fan axis.
        local flare=math.sin(math.pi*t^.61)
        for i,part in p do
            local side=i%2==0 and 1 or -1
            local layer=math.ceil(i*.5)-1
            local span=(.54+2.44*flare)*(1-.19*layer)
            local at=j.galeSocket*F(side*span,.35+1.66*k-.37*layer,-1.82*k+.22*layer)
                *R(-.23-.46*k,side*(.57+.5*flare),side*(.84-.31*k))
            local tint=if layer==0 then d.low elseif layer==1 then d.high else rgb(246,181,255)
            local size=V(.46-.12*layer,.35+1.22*flare,.3+3.15*flare)*(1-.16*layer)
            solid(part,wedge,layer==0 and matte or glow,at,size,tint,.12+.88*t*t)
        end
        return true
    end
    local veil=role=="veil" or role=="curse" or role=="sleep"
    local plant=role=="bloom" or role=="bind" or role=="web"
    local lift=role=="gate" or role=="pack" or role=="bone" or role=="star"
    local gust=role=="wind" or role=="gale" or role=="rift" or role=="pierce"
    local hotCast=role=="fire" or role=="storm"
    for i,part in p do
        local side=i%2==0 and 1 or -1
        local q=math.ceil(i/2)-2
        local color=if i%2==0 then d.high else d.low
        local shape,mat=wedge,i%2==0 and glow or metal
        local at,size
        if role=="plate" or role=="ward" then
            local spot=base*V(side*h*(.25+.1*(1-k)),h*(.24+.18*(q+1)+.19*k),-.15*h)
            bead(part,F(spot),(.43+.33*pulse)*(j.legend and 1.56 or 1),color,.19+.81*t*t)
            continue
        elseif role=="bands" then
            local r=h*.33
            at=base*F(side*(r+(1-k)*2),h*(.52+.093*q),-.8)*R(.18,-side*.39,side*(.29+.75*(1-k)))
            at*=R(0,0,side*1.11)
            size=V(.41,.87,2.2)
        elseif role=="mirror" or role=="shift" then
            local spread=(role=="mirror" and 1 or -1)*(.21+3.24*k)
            at=base*F(side*(h*.27+spread),h*(.53+.164*q),.57*q)*R(q*.33,side*.38,side*(.48+.37*t))
            size=V(.66,1.53,2.34)
        elseif gust then
            at=base*F(side*(1.02+.65*q+1.62*k),h*.51+q*.65,-1.06-k*2.91)*R(-.28,side*.51,.53)
            size=V(.29,.91,3.66-1.35*t)
        elseif lift or veil then
            local r=if lift then 1.41+2.44*k else 4.16-3.43*k
            at=base*R(0,i*1.047+d.spin*k,0)*F(0,h*(.21+k*.55),-r)*R(.93,.16,side*.53)
            size=V(.48,1.04,2.34)
        else
            local radius=if plant then .43+2.48*k else .48+2.03*pulse
            at=hand*R(0,i*1.047+d.spin*k,0)*F(0,q*.43+1.16*k,-radius)*R(.16+k,0,side*.49)
            size=V(.66,1.28,2.38)
            if hotCast and i%2==0 then color=role=="fire" and rgb(255,98,21) or teal end
            if role=="bloom" and i%2==0 then color=rgb(110,255,161) end
        end
        if j.legend then size*=1.29 end
        solid(part,shape,mat,at,size,color,.1+.9*t*t)
    end
    return true
end
local function shatter(j,t)
    local p,s=j.parts,j.scale
    local cold=j.key=="frost"
    local f=F(j.b)
    local k=1-(1-t)^3
    local base=cold and cobalt or indigo
    local hue=cold and teal or rgb(149,79,247)
    if not cold and j.design then base,hue=j.design.low,j.design.high end
    local width=if cold then 5 else 3.7
    -- Low translucent shell opens into pitched ice splinters, then a
    -- shrinking, faceted patch. No freeze indicator or persistent zone.
    local d=(1.5+k*width)*(1-t*.56)*s
    solid(p[1],ball,matte,f,V(d,d,d),base,.35+.65*math.min(1,t*1.92))
    solid(p[2],cylinder,matte,F(j.b.X,j.floor,j.b.Z)*R(0,0,math.pi*.5),
        V(.16,d*1.4,d*1.4),base,.24+.76*t*t)
    for i=3,6 do
        local r=(1.15+k*(if cold then 2.65 else 1.67))*s
        local rise=s*(1-t*.68)*(.65+.35*math.min(1,t*7))
        local h=(if cold then 5.36 else 3.38)*rise*(1-.16*(i%3))
        local at=F(j.b.X,j.floor,j.b.Z)*R(0,i*math.pi*.5+.39,0)
            *F(0,h*.46,-r)*R(1.1-.44*k,0,.11*i)
        solid(p[i],wedge,i%2==0 and glow or metal,at,V(1.12*s,1.72*rise,h),
            i%2==0 and hue or base,.07+.93*t^2)
    end
    return true
end
-- A trace endpoint is a location only. Do not imply a proc or track
-- a victim. Targeted spells already have separate confirmed ground rows.
local function landing(j,t)
    local d,p,c=j.design,j.parts,j.tone
    local ground=j.basic
    local k=1-(1-t)^4
    local at=F(j.b.X,ground and j.floor or j.b.Y,j.b.Z)*R(0,j.yaw,0)
    local thorn=d.name=="seed" or d.name=="web"
    local spread=if thorn then .79 elseif d.cut=="tooth" then .24 else .46
    local fade=.1+.9*t*t
    local r=1.15+1.48*k
    bead(p[1],F(j.b),2.48*(1-t)+.14,c,fade)
    if ground then
        solid(p[2],cylinder,matte,at*R(0,0,1.571),V(.08,1.42*r,1.42*r),d.low,.27+.73*t)
    else
        bead(p[2],at,r*1.36,d.low,.45+.55*t)
    end
    for i=1,4 do
        local side=i%2==0 and 1 or -1
        local frame=at*R(0,side*(i<3 and spread or 2.26)+.26*d.spin,0)
        local y=if ground then .13+.82*(1-k) else .45+.38*k
        local pitch=if ground then .51*(1-k) else .64
        local size=if ground then V(.16,thorn and 1.24 or .88,r*(i<3 and 1.53 or 1.01)) else V(.52,.96,2.64-1.7*t)
        solid(p[2+i],wedge,glow,frame*F(0,y,-r*.84)*R(pitch,side*.29,1.571),
            size,i<3 and c or (ground and j.team or d.high),fade)
    end
    return true
end
local function contact(j,t)
    if j.nightGale then
        Ribbon.breaker(j,t)
        -- The exported fan ends at maximum travel even on a miss.
        -- Lift broken chips at that point, never at a guessed victim.
        local f=F(j.b)*R(0,j.yaw,0)
        local u=1-(1-t)^3
        for i,p in j.parts do
            local side=i%2==0 and 1 or -1
            local k=math.ceil(i*.5)
            if k<3 and not castInput.TouchEnabled and not castGui.ReducedMotionEnabled
                and not script.Parent:GetAttribute("ReducedMotion") then
                local lift=4*t*(1-t)
                local at=f*F(side*(1.28+u*k*2.04),-2.48+lift*(2.62+k),.72+u*(k*3.9))
                    *R(.84+t*4,side*.53,side*(.49+t*2.12))
                local color=if k==1 then rgb(76,71,112) else rgb(117,122,154)
                solid(p,wedge,Enum.Material.Slate,at,V(.64,1.52,.97),color,1-.94*math.min(1,lift*4))
            else
                local at=f*F(side*(.43+u*k*1.19),-.36+u*(3-k),k*u)*R(.31+u,side*.63,.64)
                solid(p,wedge,glow,at,V(.51,1.16,3.19-2.8*t),i%3==0 and teal or j.tone,.24+.76*t)
            end
        end
        return true
    end
    if j.legend and j.key~="frost" then return landing(j,t) end
    if j.key=="frost" or (j.key=="bolt" and j.rig=="staff") then return shatter(j,t) end
    -- Contact is the supplied end position. No tracking or extra damage cue.
    local p,c,s=j.parts,j.color,j.scale
    local u=math.min(1,t*2.35)
    if u>=1 then return false end
    local center=F(j.b)
    local pale=if j.design then j.design.low elseif j.key=="frost" or j.rig=="staff" then ice else hot
    bead(p[1],center,(1.46-u)*s,pale,u)
    bead(p[2],center,(1.94+.62*u)*s,c,.63+.37*u)
    for i=3,6 do
        local at=center*R(0,i*1.571+.31,0)*F(0,(.4+u)*s,-(.66+u*1.56)*s)*R(.42+i%2*.33,0,.7)
        solid(p[i],wedge,glow,at,V(.29,.49,1.39-.81*u)*s,i%2==0 and c or pale,.08+.92*u)
    end
    return true
end
local function flight(j,t)
    local key,p,c=j.key,j.parts,j.color
    local bolt=key=="bolt" and j.rig~="staff"
    local rise=if bolt then math.min(6,j.length*.16) else math.min(8,j.length*.22)
    local gem=key=="frost" or (key=="bolt" and j.rig=="staff")
    -- Charge on the moving edge. Keep the actual fan axis and the
    -- supplied end time unchanged, even if the arm disappears mid-cast.
    if j.nightGale then
        if t<.32 then
            local actor=j.shooter
            if not actor.retired and actor.pulse==j.pulse then
                local tip,kind=WeaponFX.position(actor)
                if tip and kind=="edge" and (tip-j.a).Magnitude<16 then
                    local at=F(tip)
                    bead(p[1],at,(.82+1.9*t)*j.scale,teal,.06)
                    bead(p[2],at,(1.45+3.1*t)*j.scale,j.tone,.48)
                    for i=3,6 do
                        local arc=at*R(.7,i*1.571+t*3.8,0)*F(0,.31,1.92-3.27*t)
                        solid(p[i],wedge,glow,arc*R(.37,0,.72),V(.39,1.62,.68),i%2==0 and teal or j.tone,.14)
                    end
                    return true
                end
            end
        end
        t=math.max(0,(t-.32)/.68)
    end
    local socket=j.rig=="staff" or j.rig=="bow" or j.rig=="edge"
    if (gem and j.rig=="staff") or (j.legend and socket) then
        -- The effect packet arrives before the next posed arm. Sample
        -- again after UnitMotion.pose, even if a slow frame spans release.
        local windup=if key=="frost" then .37 elseif j.legend then .32 else .25
        if j.hawk then
            local releaseSeconds=(j.shooter.motionContactAt or j.start+.08)-j.start
            windup=if key=="frost" then .42 else math.clamp(releaseSeconds/j.travel,.26,.48)
            j.hawkDraw=math.min(1,t/windup)
        end
        j.link=nil
        local actor=j.shooter
        if actor and not actor.retired and actor.pulse==j.pulse and t<.79 then
            local tip,kind=WeaponFX.position(actor)
            local forward=not j.legend or key=="frost" or (tip and (j.b-tip):Dot(j.b-j.a)>0)
            if forward and tip and kind==j.rig and (tip-j.a).Magnitude<18 and (j.b-tip).Magnitude>.4 then
                j.link=tip
                if not j.released then
                    j.a=tip
                    j.length=(j.b-tip).Magnitude
                end
            end
        end
        if t>=windup then j.released=true end
        t=math.max(0,(t-windup)/(1-windup))
    end
    if j.legend and (j.corridor or j.gale) then rise=0 end
    local pos=point(j,t,rise)
    local f=CFrame.lookAt(pos,pos+(j.b-j.a)+V(0,4*rise*(1-2*t),0))
    if j.rig~="tower" then
        local s=j.scale or launchScale(j.a)
        j.scale=s
        if j.hawk then
            Hawk.flight(j,f,t,s,solid)
            Ribbon.wake(j,t,rise,if key=="frost" then ice else j.tone)
            return true
        end
        if j.legend and key~="frost" and not j.basic then
            comet(j,f,t,s)
            if j.corridor then Ribbon.fan(j,t,j.corridor)
            elseif not j.gale then Ribbon.wake(j,t,rise,j.tone) end
        elseif j.legend and j.link and t==0 and j.basic then
            local tip=F(j.link)
            bead(p[1],tip,1.04*s,j.design.high,.06)
            solid(p[2],ball,matte,tip,V(1,1,1)*(1.63*s),j.design.low,.53)
            for i=3,6 do p[i].Transparency=1 end
        elseif j.design and key=="bolt" then
            payload(j,f,t,s)
            Ribbon.wake(j,t,rise,j.design.high)
        elseif gem then
            crystal(j,f,t,s)
            Ribbon.wake(j,t,rise,key=="frost" and teal or indigo)
        elseif bolt and j.rig~="gun" and j.rig~="cart" then
            arrow(p,f,t,c,s,j.length)
        else
            missile(p,f,t,key,c,s,j.length,if bolt then j.rig else nil)
        end
        if j.gale then
            local row=Book.AUcs.stats[1]
            if j.nightGale then Ribbon.nightGale(j,t,row) else Ribbon.fan(j,t,row) end
        end
        return true
    end
    -- Crystal bolt with a brass collar and paired swept vanes.
    local s=launchScale(j.a)
    j.scale=s
    local r=math.min(s,.32+j.length*t*.26)
    local quiet=castGui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local bank=f*R(0,0,if quiet then .65 else .65+4*t)
    local head=bank*F(0,0,1.25*r)
    solid(p[1],ball,metal,head,V(1.51,1.51,2.46)*r,steel,0)
    solid(p[2],cylinder,metal,head*R(0,math.pi/2,0),V(.45,1.72,1.72)*r,brass,0)
    for i=1,2 do
        local fin=head*R(0,0,i*math.pi)
        solid(p[2+i],wedge,glow,fin*F(0,.74*r,.46*r)*R(.24,0,0),
            V(.45,1.19,2.98)*r,c,.08)
        if t<.31 and not quiet then
            local center=j.a
            local crystal=j.crystal
            if crystal and crystal:IsDescendantOf(workspace) then
                if crystal:IsA("Attachment") then center=crystal.WorldPosition
                elseif crystal:IsA("BasePart") then center=crystal.Position end
            end
            local k=t/.31
            local spark=F(center)*R(0,math.pi*i+k*1.6,.64)*F(0,0,2.2*(1-k))
            solid(p[4+i],wedge,glow,spark,V(.48,.94,1.41)*s,c,.16+.84*k)
        else
            local q=math.max(0,t-.055*i)
            local at=point(j,q,rise)
            bead(p[4+i],F(at),(1.51-.47*i)*r,if i==1 then hot else c,.18+.21*i)
        end
    end
    Ribbon.wake(j,t,rise,c)
    return true
end

-- A launch/arrival accent describes the given endpoint only, never a hit.
local function flare(j,t)
    local delta=j.b-j.a
    local f=if math.abs(delta.X)+math.abs(delta.Z)>.05 then CFrame.lookAt(j.b,j.b+V(delta.X,0,delta.Z)) else F(j.b)
    local pulse=1-t
    local tint=if j.key=="frost" or j.key=="storm" then ice else hot
    for i,p in j.parts do
        local ray=f*R(0,(i-3.5)*.56,0)
        local at=ray*F(0,.6+t*2,-(.65+2.6*t+math.sin(i*1.7)*t))*R(.62,0,.35)
        solid(p,wedge,if i%3==0 then metal else glow,at,V(.44,.88,.45+2.7*pulse),if i%3==0 then ink elseif i%2==0 then tint else j.color,.06+.48*t)
    end
end

-- A banked crescent contracts into the reported melee point.
local function meleeArc(j,age)
    local u=age/.29
    if u>=1 then return false end
    local delta=j.b-j.a
    local yaw=if delta.Magnitude>.1 then math.atan2(-delta.X,-delta.Z) else j.b.X*.37
    local frame=F(j.b)*R(0,yaw,-.52)
    local quiet=castGui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local sweep=if quiet then .5 else math.min(1,u*2.6)
    local fade=math.max(0,(u-.32)/.68)
    for i=1,4 do
        local angle=-1.55+1.76*sweep+(i-2.5)*.46
        local arc=frame*F(0,0,3.25)*R(0,angle,0)*F(0,0,-3.25)*R(.12,math.pi/2,.49)
        blade(j.parts[i],arc,if i==2 or i==3 then .81 else .37,1.64,
            if i==4 then hot else j.team,.09+.91*fade)
    end
    for i=5,6 do
        local k=math.clamp((u-.21)/.79,0,1)
        local scatter=if quiet then .4 else 1-(1-k)^2
        local at=frame*R(0,(i-5.5)*2.31,0)*F(0,3*k*(1-k),-scatter*2.9)*R(.58+k,0,.7)
        solid(j.parts[i],wedge,glow,at,V(.4,.68,2.03-1.8*k),j.color,if k==0 then 1 else .1+.9*k)
    end
    return true
end
local function draw(j,now)
    local age=math.max(0,now-j.start)
    local p,c,key=j.parts,j.color,j.key
    if j.hawk and (not Hawk.active(j.shooter) or not j.shooter.m.Parent
        or (j.pulse and not j.shooter.pulse)) then return false end
    if j.legend and j.source then
        local a=j.source.actor
        if a.retired or not a.m.Parent then return false end
    end
    if j.wolf then
        if #jobs>=6 and age>.91 then return false end
        return WolfBinder.draw(j,age)
    end
    if j.regentCast then return Regent.invoke(j,age) end
    if j.regentFlight and now<j.start+j.travel then
        return Regent.flight(j,age/j.travel)
    end
    if j.elder then return RootElder.draw(j,age) end
    if j.warren then return Warren.draw(j,age,Contact.warrenStamp) end
    if j.scribe then
        if not Scribe.valid(j) then return false end
        if j.source then return Scribe.invoke(j,age,WeaponFX,Ribbon,solid) end
        if age<j.travel then return Scribe.flight(j,age/j.travel,WeaponFX,Ribbon,solid) end
    end
    if j.cinderRift then return Ribbon.cinderRift(j,age) end
    -- Cinder retains the existing admitted fire sound at arrival.
    if j.silk and (j.silk~="cinder" or age<j.travel) then return Silk.draw(j,now) end
    if j.wave then return Ribbon.quake(j,age) end
    if j.gesture=="cut" then return slash(j,age) end
    if j.gesture then
        local t=age/.52
        if t>=1 then return false end
        if j.gesture=="fold" or j.gesture=="dawn" then
            local opening=j.gesture=="dawn"
            if j.cinderFold or (opening and Cinder.active(j.source.actor)) then
                return Cinder.dawn(j,t,opening)
            end
            local f=j.fixed or j.source.actor.now
            local d=j.design or Profiles.get(j.source.actor)
            if not d then return false end
            if d==Profiles.designs.HC33 then return Hawk.dawn(j,t,f,opening,solid) end
            local k=if opening then t else 1-t
            for i=1,6 do
                local axis=f*R(0,i*math.pi/3+.63*k,0)*F(0,.7+k*5,-.41-3.16*k)*R(.19+k,0,.48)
                solid(p[i],wedge,i%2==0 and glow or metal,axis,V(.67,1.48,2.21),
                    i%2==0 and d.high or d.low,.1+.9*t*t)
            end
            return true
        end
        local f=j.source.actor.now
        for i=1,6 do
            local at=f*R(0,i*math.pi/3+t,0)*F(0,.8+5*t,-3.2*(1-t)+.1)*R(0,0,.26)
            paint(p[i],at,V(.46,2.2,.52),i%2==0 and j.team or palette.heal,t*t)
        end
        return true
    end
    if key=="melee" and not j.source and not j.legend then return meleeArc(j,age) end
    if j.veil and age<j.travel then return Veil.flight(j,age,Ribbon) end
    if now<j.start+j.travel then
        local t=age/j.travel
        local pos=j.a+(j.b-j.a)*t
        -- Arc segments lock to the supplied endpoints. No target tracking or hit inference.
        if j.legend then return flight(j,t) end
        if key=="storm" or key=="beam" then
            local axis=CFrame.lookAt(j.a,j.b)
            local tail=j.a
            for i=1,6 do
                local distance=j.length*i/6
                local bend=if i==6 then 0 elseif key=="beam" then .38*math.sin(i*1.45+t*6)
                    else (i%2==0 and 1 or -1)*math.min(j.length*.12,1.4)*(.6+.35*math.sin(t*10+i))
                local head=if i==6 then j.b else (axis*F(bend,math.abs(bend)*.65,-distance)).Position
                local width=.34+.55*math.max(0,1-math.abs(i-6*t)*.5)
                paint(p[i],CFrame.lookAt((tail+head)*.5,head),V(width,width,(head-tail).Magnitude+.09),
                    if i%3==0 then j.team else c,.04+t*.22)
                tail=head
            end
            if j.corridor then Ribbon.fan(j,t,j.corridor) end
            return true
        end
        if key=="bolt" or key=="fire" or key=="poison" or key=="frost" then
            return flight(j,t)
        end
        -- Retain the existing heal and utility streamers.
        local f=CFrame.lookAt(pos,j.b+V(0,.001,0))
        local len=math.min(7,j.length*t)
        local roll=f*R(0,0,5*t)
        solid(p[1],ball,matte,roll,V(1.78,1.78,1.78),ink,.21)
        bead(p[2],roll*F(0,0,-.47),1.32,c,.03)
        for i=1,2 do
            local wing=roll*R(0,0,i*math.pi)
            solid(p[2+i],wedge,glow,wing*F(0,1,.42)*R(.34,0,0),V(.37,.98,1.74),j.team,.09)
            solid(p[4+i],ball,glow,wing*F(0,.64,.48+len*.32)*R(-.21,0,0),
                V(.34,.64,.19+len*.64),c,.26+.42*t)
        end
        return true

    end
    -- Only an admitted public fire trace can play the explosion. Skip a
    -- late frame, a dropped job, a personal windup or an offscreen point.
    if key=="fire" and not j.source and not j.sounded then
        j.sounded=true
        if age-j.travel<.12 then Audio.play("fire",.8,j.b) end
    end
    if j.regentFlight then return Regent.arrive(j,age-j.travel) end
    if j.veil then return Veil.drawRelease(j,age,now,Ribbon,Contact) end
    if j.scribe then return Scribe.impact(j,age-j.travel,Ribbon,solid) end
    if j.silk then return Silk.draw(j,now) end
    if j.nightGale and not j.shattering and age-j.travel<.19 then
        -- AUcs exports its full segment, including empty casts. Leave
        -- a wake at the visible terminus. No target or hit is inferred.
        Night.imprint(j.shooter,j.b,now,true,j.a)
    end
    if j.lines and (not j.shattering or (not j.rime and not j.nightGale)) then Ribbon.release(j) end
    j.shattering=true
    if j.hawk then
        local seconds=math.max(0,age-j.travel)
        if j.rime and (j.lines or seconds<.31) then Ribbon.rime(j,seconds/.53) end
        return Hawk.land(j,seconds,solid)
    end
    local t=math.max(0,age-j.travel)/(if j.travel>0 and key=="frost" then .53 else .37)
    if t>=1 then return false end

    local atTarget=j.travel>0 and (key=="bolt" or key=="fire" or key=="frost" or key=="poison" or key=="beam" or key=="storm")
    if (atTarget or (j.legend and j.key=="heal" and j.travel>0)) and j.scale then
        local alive=contact(j,t)
        if alive and j.rime then Ribbon.rime(j,t) end
        return alive
    end
    if atTarget and t<.23 then
        flare(j,t/.23)
        return true
    end
    if key=="burst" and not j.source then
        -- A shared stationary burst can also be a crit. No inferred spell.
        for i,part in p do
            local at=F(j.b)*R(0,i*math.pi/3+.1,0)*F(0,.2+t*2,-(.8+t*3.1))*R(.54,0,.3)
            solid(part,wedge,i%2==0 and glow or metal,at,V(.42,.63,2.76-2.51*t),
                i%2==0 and rgb(237,132,30) or steel,.08+.92*t)
        end
        return true
    end
    if j.role and j.design then return invocation(j,t) end
    if j.source and j.travel==0 then
        -- Acknowledged cast only. Draw six inward strokes before the family release.
        local actor=j.source.actor
        if t<.26 then
            local k=t/.26
            local height=math.clamp((actor.badgeHeight or 8)*.62,3.6,9)
            local tip,kind=WeaponFX.position(actor)
            if kind=="staff" and tip then
                for i=1,6 do
                    local at=F(tip)*R(0,i*math.pi/3+1.6*k,0)*F(0,.6*(1-k),-2.3*(1-k))*R(.7,0,.74)
                    paint(p[i],at,V(.45,.45,.9+.5*k),i%2==0 and c or j.team,.09)
                end
                return true
            end
            for i=1,6 do
                local at=actor.now*R(0,i*math.pi/3+k*.74,0)*F(0,height-1.6+1.6*k,-(5-3.7*k))*R(.65,0,.5)
                paint(p[i],at,V(.51,.58,1.2+1.4*k),if i%3==0 then ink elseif i%2==0 then j.team else c,.12)
            end
            return true
        end
        t=(t-.26)/.74
    end
    local ease=1-(1-t)^2
    local anchor=if j.source then j.source.actor.now.Position else j.b
    local base=if atTarget then j.b.Y+1.4*(1-t) elseif j.source then 2.4 else .36
    local f=F(anchor.X,base,anchor.Z)
    local rising=key=="heal" or key=="summon" or key=="blink"
    local shard=key=="frost" or key=="fire" or key=="storm" or key=="poison"
    local radius=if key=="bolt" then 3.1 elseif key=="burst" then 6 else 3.6
    for i=1,6 do
        local spin=if rising then t*1.8 elseif key=="storm" then -2*t else .18*t
        local ray=f*R(0,i*math.pi/3+spin,0)
        local y=if rising then 1+5*ease elseif shard then 1.5+1.8*ease else .6+ease
        local at=ray*F(0,y,-(.48+radius*ease))
        local size=V(.43,.4,1.9)
        if key=="heal" then
            local bar=(i-1)%2==0
            at=f*R(0,math.floor((i-1)/2)*2.094+t,0)*F(0,1+4*ease,-2)
            size=bar and V(2,.45,.46) or V(.45,2,.46)
        elseif key=="fire" then
            at=ray*F(0,1+3.1*ease,-(.6+1.87*ease))*R(-.47,.43,1.1*t)
            size=V(.94,3.2*(1-t)+.43,.73)
        elseif key=="poison" then
            at*=R(0,.4,t*2)
            size=V(1.27,.67,1.27)
        elseif shard then
            at*=R(key=="storm" and -.83 or -.36,0,i%2==0 and .23 or -.23)
            size=V(.53,(key=="frost" and 5 or 3.5)*(1-t*.65),.61)
        elseif key=="guard" then
            at=ray*F(0,1.8,-2.8*ease)*R(-.16,0,0)
            size=V(1.65,3,.29)
        elseif key=="summon" then
            at*=R(0,.78,0)
            size=V(.62,3.35,.62)
        elseif key=="beam" then
            at*=R(-.82,0,0)
            size=V(.33,.47,3.84)
        elseif rising then
            at*=R(0,0,.65)
            size=V(1.13,1.13,.28)
        elseif key=="control" then
            at*=R(.23,0,.78)
            size=V(1.32,1.32,.47)
        elseif key=="melee" then
            at*=R(.6,0,.54)
            size=V(.35,2.7,.36)
        elseif key=="bolt" then
            size=V(.28,.28,1.26)
        end
        paint(p[i],at,size,if key=="heal" and i>4 then ink elseif i%3==0 and key~="heal" then ink elseif i==1 and key~="heal" then j.team else c,.05+.95*t)
    end
    return true
end
function Art.covered(key,a,b,team)
    if (key=="blink" or key=="frost") and (a-b).Magnitude<.01 then
        local actor=Silk.stationary(key,b,team)
        if actor then
            return Art.flash(key,a,b,team,{actor=actor,uid=actor.motionId,silkPoint=key=="blink" and "gate" or "ice"})
        end
    end
    if key=="burst" and (a-b).Magnitude<.01 and Aura.burst(a,team) then return true end
    if key=="burst" and (a-b).Magnitude<.01 and Pulse.cut(a,team) then return true end
    if key=="burst" and previous and (a-b).Magnitude<.01 and Warren.cover(jobs,a,team,previous.time) then
        return true
    end
    if key=="burst" and covered and covered.team==team and (a-b).Magnitude<.01
        and math.round(a.X*16)==math.round(covered.at.X*16)
        and math.round(a.Z*16)==math.round(covered.at.Z*16) then
        covered=nil
        return true
    end
    return false
end
-- The fading HC10 path yields its six slots before a new action competes.
local function yieldCinderPath(now)
    if #jobs<4 then return end
    for index=#jobs,1,-1 do
        local j=jobs[index]
        if j.cinderRift and now-j.start>=j.travel+.37 then
            retire(j)
            table.remove(jobs,index)
        end
    end
end
function Art.flash(key,a,b,team,source,rig,crystal,shooter,flight)
    if not previous or not team or (key~="bolt" and not palette[key]) then return false end
    local n=(b-a).Magnitude
    yieldCinderPath(os.clock())
    Hawk.trim(jobs,retire,os.clock())
    -- Cool silk never holds a slot needed by a new action.
    if #jobs>=5 then
        for i=#jobs,1,-1 do
            if jobs[i].silkTail then retire(jobs[i]) table.remove(jobs,i) end
        end
    end
    -- Reserve three slots for spells during projectile bursts. Drop excess cosmetics.
    if #jobs>=4 then RootElder.yieldMarks(jobs,retire) end
    if #jobs>=10 and (source and source.wave or shooter and previous.self and shooter.motionId==previous.self.uid) then
        for i,j in jobs do
            if j.key=="bolt" and os.clock()-j.start>j.travel+.09 then
                retire(j)
                table.remove(jobs,i)
                break
            end
        end
    end
    if #jobs>=(key=="bolt" and 7 or 10) then return true end
    local j={rig=rig,crystal=crystal,source=source,key=key,color=palette[key] or team,team=team,a=a,b=b,length=n,
        start=os.clock(),travel=flight or (n>.4 and .17 or 0),parts=take(6,"Trace "..key)}
    if source and source.skill then
        j.design=Profiles.get(source.actor)
        j.role=Profiles.roles[source.skill]
    elseif shooter and not shooter.casting and key=="bolt" then
        j.design=Profiles.get(shooter)
        if j.design then j.color=j.design.high end
    end
    local id=shooter and shooter.typed
    local owner=source and source.actor or shooter
    if owner and owner.visualTier=="Legendary" then
        local d=Profiles.get(owner)
        if d and source and source.skill then
            j.legend=true
        elseif d and shooter and j.travel>0 then
            -- Preserve generic fallback if a caster cannot be distinguished
            -- from a basic shot. These IDs use castTarget's actual FX keys.
            local spell=if key=="fire" then id=="ANfb"
                elseif key=="poison" then id=="AEer" or id=="AUcs"
                elseif key=="beam" then id=="AOsh" or id=="AEmb"
                elseif key=="frost" then id=="AUfn"
                elseif key=="heal" then id=="AUdc"
                else key=="bolt" and (id=="ACbl" or id=="AUsl" or id=="ACcy" or id=="AUdc")
            local basic=key=="bolt" and not shooter.casting and (id==nil or id=="AHca")
            if basic or spell then
                j.basic,j.legend,j.design=basic,true,d
                j.tone=if basic or key=="bolt" then d.high else palette[key]
                j.scale=launchScale(a)*(if rig=="bow" and basic then 1.19 else 1.26)
                j.yaw=math.atan2(a.X-b.X,a.Z-b.Z)
                j.shooter,j.pulse=shooter,shooter.pulse
                if basic then j.floor=math.max(.38,Surface.height(b.X,b.Z) or 0)+.11 end
                if Hawk.active(shooter) and rig=="bow" and (basic or key=="frost") then
                    j.hawk=if not basic then "snap" elseif Hawk.barbs(previous.self,shooter,b) then "barbs" else "arrow"
                end
            end
        end
    end
    if Regent.active(owner) then Regent.bind(j,owner,id) end
    -- Only full-length directional wave traces can draw a corridor.
    if (key=="poison" and id=="AUcs") or (key=="beam" and (id=="AOs2" or id=="AOsh")) then
        local row=Book[id].stats[1]
        if math.abs(n-row.c/16)<.13 then
            if key=="poison" then
                j.gale=true
                if j.shooter==shooter and Night.active(shooter) and rig=="fan" then
                    j.nightGale=true
                    j.tone=rgb(167,76,255)
                    shooter.nightCast=j.start
                end
            else
                if id=="AOsh" and rig=="rift" and owner==shooter and Cinder.active(shooter) then
                    j.cinderRift=true
                end
                j.corridor=row
                j.design=Profiles.get(shooter)
            end
        end
    end
    if source and Warren.active(owner) then Warren.begin(j,previous) end
    if source and source.wave then
        j.wave=source.wave
        if owner and owner.visualTier=="Legendary" then j.crack=Profiles.get(owner) end
        j.floor=math.max(.38,Surface.height(a.X,a.Z) or 0)+.14
        Pulse.wave(a,j.wave,j.start+(j.warrenLead or 0))
        if not j.warren then covered={at=a,team=team} end
    elseif source and source.armor and not j.warren then
        covered={at=a,team=team}
    elseif j.travel>0 and (key=="frost" or (key=="bolt" and rig=="staff")) then
        j.floor=math.max(.38,Surface.height(b.X,b.Z) or 0)+.11
        j.shooter,j.pulse=shooter,shooter and shooter.pulse
    end
    if shooter and j.travel>0 and (key=="bolt" or key=="frost" or key=="fire" or key=="poison") then
        local area=key=="frost" and snap and snap.actor==shooter and snap.radius
        if key=="frost" and (area or shooter.typed=="AUfn") then j.rime=Book.AUfn.stats[1].area/16 end
        Pulse.flight(shooter,b,j.start+j.travel,area)
    end
    -- A point with no shooter can only match a separate witnessed receipt.
    -- Never try another hero after selecting a handler for this trace.
    if not owner or owner.code=="OC32" then
        Veil.bind(j,owner,previous.self,previous.veilRows)
    elseif owner.code=="UC28" then
        Silk.bind(j,shooter)
    elseif owner.code=="Ulic" then
        Scribe.bind(j,owner)
    elseif owner.code=="EC02" then
        RootElder.prepare(j,owner,previous.self,previous.time,previous.token)
    elseif j.legend and (owner.code=="EC14" or owner.code=="E002") then
        WolfBinder.bind(j)
    end
    table.insert(jobs,j)
    draw(j,j.start)
    return true
end

-- Both gestures reuse the existing ten-job pool. Reserve five slots for other cues.
local function gesture(kind,uid,actor,team,now)
    -- Yield EC02 remnants before checking the gesture quota.
    if #jobs>=4 then RootElder.yieldMarks(jobs,retire) end
    if not team then return end
    Hawk.trim(jobs,retire,now)
    if kind=="cut" then
        for _,j in jobs do
            if j.gesture=="cut" and j.source.actor==actor then
                if now>j.start then
                    for i=1,6 do j[i]=nil end
                    j.first,j.hub,j.edge,j.pivot=actor.edgeStart,actor.edgeHub,nil,nil
                    Ribbon.release(j)
                    j.start=now draw(j,now)
                end
                return
            end
        end
    end
    yieldCinderPath(now)
    if #jobs>=5 then
        -- Replace one fading bolt tail only. Never preempt flight, casts or other heroes.
        if kind~="cut" then return end
        local found=false
        for i,j in jobs do
            if j.key=="bolt" and now-j.start>j.travel+.19 then
                retire(j)
                table.remove(jobs,i)
                found=true
                break
            end
        end
        if not found then return end
    end
    local j={gesture=kind,source={uid=uid,actor=actor},team=team,start=now,parts=take(6,kind)}
    if kind=="cut" then j.first,j.hub=actor.edgeStart,actor.edgeHub end
    table.insert(jobs,j)
    draw(j,now)
end

-- Presence flags only. One visible unit can carry several simultaneous signals.
local bits={1,2,4,8,16,32,64,128,256,512}
-- Saturated midtones on snow, with one contrasting index on single-status orbits.
local hues={rgb(0,147,97),rgb(205,106,7),rgb(21,84,204),rgb(208,35,90),rgb(215,52,17),rgb(2,120,179),rgb(215,52,17),rgb(255,181,24),rgb(40,205,255)}
-- Reuse the existing four halo pieces. Sleep outranks the brief spell
-- lock. The separate ward layer is still free to end before sleep does.
local function detail(h,angle)
    local a=h.actor
    local size=math.clamp((a.badgeHeight or 8)/9,.71,1.42)*(a.powerScale or 1)
    local center=a.now.Position
    local r=a.legs
    if bit32.band(h.mask,65536)~=0 then
        local face=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Rotation or F()
        local f=F(center+V(0,8.7*size,0))*face
        for i,p in h.parts do
            local side=if i<3 then -1 else 1
            local wing=i%2==0
            local base=f*F(side*(wing and 1.22 or .59)*size,(wing and .22 or 0)*size,0)
            solid(p,wedge,glow,base*R(0,1.57,side*(wing and .71 or .22)),
                V(.29,.37,wing and .79 or 1.52)*size,wing and rgb(87,32,145) or rgb(222,131,255),.08)
        end
        return true
    end
    if h.crown or h.slow or not r then return false end
    if bit32.band(h.mask,131072)~=0 and r.arms and r.arms[-1] and r.arms[1] then
        for i,p in h.parts do
            local side=if i<3 then -1 else 1
            local arm=r.arms[side].group
            local grip=arm:FindFirstChild("Grip",true) or arm:FindFirstChild("OffHand",true)
                or arm:FindFirstChild(side<0 and "Fist.L" or "Fist.R",true)
            local shoulder=arm:GetPivot()
            local aim=grip and grip:IsA("Attachment") and grip.WorldPosition or shoulder*V(0,-2*size,0)
            local ray=aim-shoulder.Position
            if ray.Magnitude<.04 then ray=V(0,-1,0)*size end
            local axis=ray.Unit
            local normal=math.abs(axis.Y)>.96 and V(0,0,1) or V(0,1,0)
            local mid=shoulder.Position+ray*.89+axis*(i%2==0 and .21 or -.21)*size
            local band=CFrame.fromMatrix(mid,axis,axis:Cross(normal).Unit)
            local width=(1.63+.13*math.sin(angle*2))*size
            solid(p,cylinder,glow,band,V(.22*size,width,width),i%2==0 and rgb(255,186,42) or rgb(236,55,20),.16)
        end
        return true
    end
    if bit32.band(h.mask,32)~=0 and a.code=="HC33" and r.arms and r.arms[1] then
        local n=r.arms[1].group:FindFirstChild("Nock",true)
        if not n or not n:IsA("Attachment") then return false end
        Hawk.nock(h,n.WorldPosition,size,angle,solid)
        return true
    end
    return false
end
local function orbit(h,now)
    local r=math.clamp((h.actor.size or 1)*2.55,2,6)
    local center=h.actor.now.Position
    local low=game:GetService("GuiService").ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local angle=if low then .42 else now*1.65
    if detail(h,angle) then return end
    for i,p in h.parts do
        -- Two falling chevrons flank a slowed local hero. Keep the other
        -- half of the orbit for stacked control, immunity or enchantments.
        if h.slow and (i%2==0 or #h.flags==0) then
            local side=if i%2==0 then 1 else -1
            local arm=if i<=2 then -1 else 1
            local phase=(now*1.7)%1
            local height=math.clamp((h.actor.badgeHeight or 8)*.72,4,14)
            local face=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Rotation or F()
            local at=F(center)*face*F(side*(r+1.3)+arm*.65,height-phase*1.65,1.4)*R(0,0,arm*.64)
            paint(p,at,V(2.05,.59,.5),rgb(255,55,116),.05+.46*phase^3)
            continue
        end
        local slot=if h.slow then math.ceil(i/2) else i
        local flag=h.flags[(slot-1+(#h.flags>4 and math.floor(now*2) or 0))%#h.flags+1]
        -- Reserve two overhead markers while impaired, even with stacked buffs.
        if h.crown and (i==1 or i==3) then flag=h.crown end
        local rise=(i-1)*.24
        local phase=if low then rise else (now*.71+rise)%1
        local side=i%2==0 and 1 or -1
        local view=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Rotation or F()
        local height=math.clamp(h.actor.badgeHeight or 8,4,13)*(h.actor.powerScale or 1)
        local at=F(center+V(0,height*(.21+phase*.42),0))*view*F(side*.268*height,0,.12*height)
        if flag==8 or flag==9 then
            at=F(center+V(0,height*.88,0))*view*F(side*(.66+i*.21),.17*math.sin(angle*2+i),0)
            solid(p,flag==8 and ball or wedge,glow,at,V(.58,.64,.58),hues[flag],.09)
        else
            local size=(.26+.38*math.sin(phase*math.pi))*(flag==5 and 1.22 or 1)
            bead(p,at,size,hues[flag],.16+.84*(2*phase-1)^2)
        end
    end
end
local function personal(u,time)
    local mask=0
    if (u.invulnUntil or 0)>time or (u.magicImmuneUntil or 0)>time then mask+=4 end
    if (u.stunUntil or 0)>time then mask+=128
    elseif (u.frozenUntil or 0)>time then mask+=256 end
    if (u.rootUntil or 0)>time or (u.silenceUntil or 0)>time then mask+=8 end
    if (u.slowUntil or 0)>time and (u.slow or 0)>0 then mask+=512 end
    if u.burn then mask+=16 end
    if u.arrows=="AHca" then mask+=32 elseif u.arrows=="AHfa" then mask+=64 end
    return mask
end
local families=require(script.Parent:WaitForChild("CastFamilies"))
local function slot(t,i) return t and (t[i] or t[tostring(i)]) end
-- AbilityCue retains the unrelated personal accents.
local quake={AOws=true,AOw2=true,AHtc=true,ACtc=true}
local existing={HC06={AHhb=1},Edem={AOs2=1},Hamg={AUfu=2}}
local function localCast(old,u,time,team,actor,announced)
    if not old or old.uid~=u.uid or old.code~=u.code or not old.alive or not u.alive then return end
    for index,id in u.abilityCodes or {} do
        local i=tonumber(index)
        if not i then continue end
        local kind=families[id]
        local a,b=slot(old.cds,i),slot(u.cds,i)
        if kind and id==slot(old.abilityCodes,i) and a and b and b>time and b>a then
            if announced[id] and not quake[id] and id~="AUfn" then continue end
            local pos=V(u.x/16,0,-u.y/16)
            if not (quake[id] and Audio.cue("stomp",pos)) then Audio.cast(kind,pos) end
            local spec=Book[id]
            local rank=spec and spec.stats and spec.stats[slot(u.skills,i)]
            if quake[id] and rank and rank.area>0 then
                Art.flash(kind,pos,pos,team,{uid=u.uid,actor=actor,wave=rank.area/16})
            elseif id=="AUfn" then
                if rank then snap={actor=actor,radius=rank.area/16} end
            elseif id=="AHav" then
                Art.flash(kind,pos,pos,team,{uid=u.uid,actor=actor,armor=true,skill=id})
            elseif not (existing[u.code] and existing[u.code][id]==i) then
                Art.flash(kind,pos,pos,team,{uid=u.uid,actor=actor,skill=actor.visualTier=="Legendary" and id or nil})
            end
        end
    end
end
function Art.sync(s,actors,center,parent,trim)
    covered,snap=nil,nil
    local entering=lastPhase and lastPhase~="fight" and lastPhase~="ended"
    lastPhase=s.phase
    root=parent
    local now=os.clock()
    if s.phase~="fight" or not s.time then
        if previous and actors then
            for _,actor in actors do
                if actor.code=="HC22" then Regent.cancel(actor) end
            end
        end
        reset()
        return
    end
    local token=s.warmup and s.warmup.token
    if previous and (s.time<previous.time or now-lastSync>1 or token~=previous.token) then reset() end
    lastSync=now
    local old=previous
    previous={time=s.time,self=s.self,heroes=s.heroes,units=s.units,token=token}
    local adjacent=old and s.time>old.time and s.time-old.time<=.375
    if adjacent then previous.veilRows=Veil.rows(s.self,actors,trim) end
    Silk.sync(adjacent and s.self and s.self.ground,actors,jobs,now,trim)
    local meActor=s.self and actors[s.self.uid]
    if not old or s.time~=old.time then
        Pulse.sync(adjacent and old.self,s.self,meActor,now,actors,old and old.units,s.self and trim[s.self.t])
    end
    local me=s.self
    -- Only the owner's new Second Dawn deadline proves the special death.
    -- Never infer it from a heal, generic return, or existing cooldown.
    if not adjacent or not me or not old.self or old.self.uid~=me.uid or old.self.code~=me.code then
        dawn=nil
    elseif old.self.alive and not me.alive then
        local i=table.find(me.abilityCodes or {},"AOre")
        local deadline=i and slot(me.cds,i)
        local before=i and slot(old.self.cds,i)
        local d=Profiles.designs[me.code]
        if d and before and deadline and deadline>s.time and deadline>before then
            Hawk.trim(jobs,retire,now)
            dawn=me.uid
            local frame=F(me.x/16,.55,-me.y/16)
            if #jobs<5 and (frame.Position-center).Magnitude<90 then
                local j={gesture="fold",design=d,fixed=frame,start=now,parts=take(6,"Second Dawn")}
                if me.code=="HC10" then j.cinderFold=me.uid end
                table.insert(jobs,j)
                draw(j,now)
            end
        end
    end
    Scribe.sync(actors)
    -- A remote cast is a gesture at a visible actor, never a claim about its target.
    for index=#jobs,1,-1 do
        local j=jobs[index]
        local caster=j.veil or j.scribe or j.silkActor or j.wolfActor
        local lostCaster=caster and actors[caster.motionId]~=caster
        local lostFold=j.cinderFold and (not me or me.uid~=j.cinderFold or me.code~="HC10"
            or me.selecting or me.alive)
        if lostCaster or lostFold or (j.source and actors[j.source.uid]~=j.source.actor) then
            retire(j)
            table.remove(jobs,index)
        end
    end
    if meActor and me.alive and not me.selecting and (entering or (adjacent and old.self and old.self.uid==me.uid and old.self.selecting)) then
        gesture("arrival",me.uid,meActor,trim[me.t],now)
    elseif adjacent then
        -- Compare explicit hero life records. A visibility change alone never triggers a return.
        for _,h in old.heroes or {} do
            if h.alive~=false or not actors[h.uid] then continue end
            for _,current in s.heroes or {} do
                if current.uid==h.uid and current.alive and (actors[h.uid].now.Position-center).Magnitude<90 then
                    local kind=if dawn==h.uid and Profiles.get(actors[h.uid]) then "dawn" else "arrival"
                    gesture(kind,h.uid,actors[h.uid],trim[current.t],now)
                    break
                end
            end
        end
    end
    if me and me.alive then dawn=nil end
    local announced={}
    for _,v in actors do
        v.typed=nil
        if v.code=="E002" then WolfBinder.identify(v,s.heroes) end
        if v.code=="EC14" then v.wolfTracks=nil end
    end
    if old and s.time>old.time then
        local used={}
        local drawn=0
        for _,entry in s.artCasts or {} do
            if entry[4]==false then
                if me and entry[1]==me.uid and entry[2]=="AEim" then announced.AEim=true end
                continue
            end
            if entry[2]=="ACro" or entry[2]=="Aroa" then continue end
            local uid,id=entry[1],entry[2]
            local actor=actors[uid]
            local kind=families[id]
            local role=Profiles.roles[id]
            if actor and role and actor.wasHero then
                actor.typed=if actor.typed~=nil then false else id
                if WolfBinder.active(actor) and adjacent then
                    WolfBinder.cast(actor,id,s.units,old.units)
                    -- Replacing the staff rig clears the owner's cooldown history.
                    if id=="AEme" and actor.code=="E002" and not actor.casting then
                        require(script.Parent.UnitMotion).cast(actor,now)
                    end
                end
                if actor.code=="Ulic" and adjacent then Scribe.cast(actor,entry,now) end
                if id=="AUfn" and adjacent then
                    WeaponFX.snap(actor,uid,old.units)
                end
                local own=me and uid==me.uid
                local designed=Profiles.get(actor)
                if adjacent and designed and actor.visualTier=="Legendary" and actor.casting then
                    actor.castRole=actor.typed and role or nil
                end
                if own and designed and not quake[id] and id~="AUfn" and id~="AHca"
                    and not (existing[me.code] and existing[me.code][id]) then
                    if not announced[id] then
                        local pos=actor.now.Position
                        Audio.cast(kind or "guard",pos)
                        Art.flash(kind or "guard",pos,pos,trim[actor.artTeam],
                            {uid=uid,actor=actor,skill=id,armor=id=="AHav"})
                        announced[id]=true
                    end
                    continue
                end
            end
            if drawn>=3 or not actor or not kind or used[uid] or (me and uid==me.uid) then continue end
            local pos=actor.now.Position
            if (pos-center).Magnitude>90 then continue end
            used[uid]=true
            local team=trim[actor.artTeam]
            if not (quake[id] and Audio.cue("stomp",pos)) then Audio.cast(kind,pos) end
            Art.flash(kind,pos,pos,team,{uid=uid,actor=actor,skill=id})
            drawn+=1

        end
    end
    local pending={}
    for _,u in s.units do
        local actor=actors[u.uid]
        if not actor or u.building or (actor.now.Position-center).Magnitude>100 then continue end
        local mine=me and me.uid==u.uid
        if actor.code=="HC22" and (not old or s.time~=old.time) then Regent.observe(actor,s,now,adjacent) end
        if actor.cutTime then
            if adjacent and now-actor.cutTime<.1 then gesture("cut",u.uid,actor,trim[u.t],actor.cutTime) end
            actor.cutTime=nil
        end
        if mine and adjacent then localCast(old.self,me,s.time,trim[u.t],actor,announced) end
        local mask=if me and u.t==me.t then bit32.band(s.artFlags and s.artFlags[tostring(u.uid)] or 0,4095+65536+131072) else 0
        if mine and me.alive and not me.selecting then mask=bit32.bor(mask,personal(me,s.time)) end
        local guarded,paid=Aura.consider(s,u,actor,mask,(actor.now.Position-center).Magnitude)
        -- Bit 4 also covers ordinary armor. Only AuraArt may represent
        -- protection, and only on the more specific allied status bits.
        mask=bit32.band(mask,bit32.bnot(4))
        if guarded and paid and actor.power then mask=bit32.band(mask,bit32.bnot(2)) end
        -- The range field and receiver seal own these two bits. Keep all
        -- other status slots available for armor, control and enchantments.
        if bit32.band(mask,1023+65536+131072)>0 then
            local score=(actor.now.Position-center).Magnitude-(mine and 300 or u.hero and 120 or 0)
            table.insert(pending,{id=u.uid,actor=actor,mask=mask,score=score,mine=mine})
        end
    end
    Aura.sync(parent,adjacent and old,s,meActor,me and trim[me.t],actors)
    table.sort(pending,function(a,b) return a.score<b.score or (a.score==b.score and a.id<b.id) end)
    local keep={}
    for i=1,math.min(12,#pending) do keep[pending[i].id]=pending[i] end
    for id,h in halos do
        local v=keep[id]
        if not v or v.actor~=h.actor or v.mask~=h.mask or v.mine~=h.mine then
            Ribbon.release(h)
            release(h.parts)
            halos[id]=nil
        end
    end
    for id,v in keep do
        if halos[id] then continue end
        v.crown=if bit32.band(v.mask,128)>0 then 8 elseif bit32.band(v.mask,256)>0 then 9 else nil
        v.aura=bit32.band(v.mask,3072)
        if v.aura==0 then v.aura=nil end
        v.flags={}
        v.slow=bit32.band(v.mask,512)>0
        for index,bit in bits do if bit~=512 and bit32.band(v.mask,bit)>0 then table.insert(v.flags,index) end end
        if #v.flags==0 and not v.slow and not v.aura then
            if bit32.band(v.mask,65536+131072)==0 then continue end
            v.flags[1]=2
        end
        v.parts=take(4,"Orbit "..id)
        halos[id]=v
        orbit(v,now)
    end
end
-- Borrow one idle trace. World.slabFields lays snow below indices 0..6 and 10.
local tiles=require(script.Parent:WaitForChild("WorldData")).slabs
local input,gui=game:GetService("UserInputService"),game:GetService("GuiService")
local slab={}
local fieldLayout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local function snowy(i,x,z)
    if z>384 then return fieldLayout.zone(x*16,-z*16)==0 end
    if z < -185 or ((x-25)^2+(z-90)^2<32^2) then return false end
    local u,v=(384+x)*.5,(384-z)*.5
    local k=slab[i]
    if not k or u<tiles[k] or u>=tiles[k]+tiles[k+2] or v<tiles[k+1] or v>=tiles[k+1]+tiles[k+3] then
        k=nil
        for j=1,#tiles,5 do
            if u>=tiles[j] and u<tiles[j]+tiles[j+2] and v>=tiles[j+1] and v<tiles[j+1]+tiles[j+3] then
                k=j break
            end
        end
        slab[i]=k
    end
    return k and (tiles[k+4]<=6 or tiles[k+4]==10)
end
local function drift(now)
    if now<nextDrift then return end
    nextDrift=now+.08
    local cam=workspace.CurrentCamera
    if not cam or #jobs>=3 or input.TouchEnabled or gui.ReducedMotionEnabled
        or script.Parent:GetAttribute("ReducedMotion") or workspace:GetAttribute("LowPortalFX")
        or workspace:GetAttribute("DisableSnowDrift") or (previous.self and previous.self.selecting) then
        clearDrift() return
    end
    local c=cam.Focus.Position
    if not powder then powder=take(6,"Snow drift") end
    -- Smoothly accelerate downwind for two seconds in each twelve-second cycle.
    local t=math.min(now%12,2)
    local gust=math.sin(t*math.pi*.5)^2
    local wind=now*2+10*(math.floor(now/12)+t*.5-math.sin(math.pi*t)/(2*math.pi))
    for i,p in powder do
        local dx=(wind+13*i-c.X+43)%86-43
        local dz=(19*i+.6*math.sin(now+i)-c.Z+24)%48-24
        local x,z=c.X+dx,c.Z+dz
        local a=math.clamp(math.min(math.abs(dx)-12,43-math.abs(dx),24-math.abs(dz))/6,0,1)
        if a==0 or not snowy(i,x,z) then p.Transparency=1 continue end
        local h=1.15+.72*math.sin(now*1.5+i)
        local w=if i%2==0 then gust else 0
        paint(p,F(x,h,z)*R(0,.05,.11*math.cos(now+i)),V(.31+3.1*w,.16,.22),ice,1-a*(.38-.15*w))
    end
end
function Art.render(now)
    if not previous then return end
    if now-lastSync>1 then reset() return end
    if now-lastFrame<1/30 then return end
    lastFrame=if now-lastFrame>.07 then now else lastFrame+1/30
    drift(now)
    Glints.draw(now,root,#jobs)
    Pulse.render(now)
    for i=#jobs,1,-1 do
        local j=jobs[i]
        if not draw(j,now) then retire(j) table.remove(jobs,i) end
    end
    Night.ash(now,workspace.CurrentCamera and workspace.CurrentCamera.Focus.Position or V(),
        60-6*#jobs-(powder and 6 or 0),take,release)
    Scribe.fade(now,release)
    Aura.draw(now)
    for _,h in halos do orbit(h,now) end
end

-- Duel scenes have no lane snapshots. Keep their traces separate from lane jobs.
local duelJobs={}
function Art.duelFlash(parent,key,a,b,team,flight)
    if #duelJobs>=10 or (key~="bolt" and not palette[key]) then return end
    local n=(b-a).Magnitude
    local j={key=key,color=palette[key] or team,team=team,a=a,b=b,length=n,
        start=os.clock(),travel=if n>.4 then flight or .17 else 0,
        floor=b.Y-2.89,parts=take(6,"Duel "..key,true,parent)}
    table.insert(duelJobs,j)
    draw(j,j.start)
end
function Art.duelRender(now)
    for i=#duelJobs,1,-1 do
        local j=duelJobs[i]
        if not now or not draw(j,now) then
            retire(j)
            table.remove(duelJobs,i)
        end
    end
end
return Art
