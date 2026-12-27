-- HC22 only. All clocks below are visual seconds on the existing client drivers.
local Regent={}
local Book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local tau,clamp,sin,cos=math.pi*2,math.clamp,math.sin,math.cos
local up=V(0,1,0)
local wine,ruby,rose=rgb(70,10,51),rgb(196,15,68),rgb(255,64,107)
local ivory,amber,ember=rgb(255,225,191),rgb(255,173,48),rgb(244,55,14)
local glass,mint,steel=rgb(156,227,255),rgb(73,245,178),rgb(92,114,165)
local wedge,ball=Enum.PartType.Wedge,Enum.PartType.Ball
local vortex=Book.AOww.stats[1]
local radiusStuds=vortex.area/16
local colors={
    AUdc=ColorSequence.new(ruby,ivory),ANfb=ColorSequence.new(ember,amber),
    AOmi=ColorSequence.new(rose,glass),AOww=ColorSequence.new(steel,ivory),
}
local function still()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Regent.active(a)
    return a and a.code=="HC22" and a.wasHero and a.visualTier=="Legendary"
        and not a.stand and not a.retired
end
local function smooth(x)
    x=clamp(x,0,1)
    return x*x*(3-2*x)
end
function Regent.cancel(a)
    a.regentSpin,a.regentTurn,a.regentForce=nil,nil,nil
    a.regentSkill,a.regentCast,a.regentHold,a.regentHit=nil,nil,nil,nil
    a.regentSeen=nil
end
function Regent.observe(a,s,now,adjacent)
    if not adjacent or not Regent.active(a) then
        Regent.cancel(a)
        return
    end
    a.regentSeen=now
    local skill=a.typed
    if not colors[skill] then return end
    a.regentCast,a.regentSkill=now,skill
    if skill=="AOww" then
        -- Only a new, identified cast starts a turn. Generic fire and ward
        -- flags are shared by unrelated abilities and never start a vortex.
        local age=0
        local me=s.self
        if me and me.uid==a.motionId and me.magicImmuneUntil then
            age=clamp(vortex.dur-(me.magicImmuneUntil-s.time),0,.375)
        end
        a.regentSpin=now-age
        a.motionActive=true
    end
end
function Regent.advance(a,now)
    local age=now-a.regentSpin
    if age<0 or age>=vortex.dur or now-a.regentSeen>.75 or not Regent.active(a) then
        Regent.cancel(a)
        return
    end
    a.motionActive=true
    a.regentTurn,a.regentForce=nil,nil
    if still() then return end
    -- Integral turns return to the server facing. Never rotate a.now or a.to.
    local ramp=.24
    local turns=9
    local t=math.min(age,vortex.dur-age)
    local elapsed=if t<ramp then .5*t*t/ramp else t-.5*ramp
    local phase=elapsed/(vortex.dur-ramp)
    a.regentTurn=turns*tau*(if age>vortex.dur*.5 then 1-phase else phase)
    a.regentForce=smooth(t/ramp)
end

-- Shoulder angles are radians about the imported rigid right arm. The
-- sword's Grip and BladeTip remain on the same mesh through every pose.
function Regent.chest(a,load,drive,finish,kick)
    if a.regentForce then
        local force=a.regentForce
        return -.1*force,-.14*force,-.04*force,0
    end
    local role=a.casting and a.castRole
    if role=="mirror" then
        return -.21*load+.19*drive,.3*load-.27*finish,.08*finish,0
    elseif role=="fire" then
        return .18*load-.31*drive+.12*kick,.16*load+.46*drive+.22*finish,-.15*load+.14*kick,.1*load
    elseif a.casting then
        return .16*load+.06*drive-.11*finish,.44*load-.54*drive-.25*finish,.16*load-.13*drive,-.08*load
    end
    return .14*load-.23*drive-.16*finish+.09*kick,
        -.86*load+.99*drive+1.5*finish-.13*kick,
        .2*load-.12*drive-.26*finish,.095*load-.076*finish
end
function Regent.arms(a,load,drive,finish,kick)
    if a.regentForce then
        local force=a.regentForce
        return -.52*force,-.02*force,-.85*force,.23*force,.51*force,-1.12*force
    end
    local role=a.casting and a.castRole
    if role=="mirror" then
        return -.62*load+.16*drive,.95*load-.76*drive,.34*load-.91*drive-.57*finish,
            1.2*load+.57*finish,-.61*load+.68*drive,.53*load-1.34*drive-.6*finish
    elseif role=="fire" then
        return -.31*load-.54*drive+.18*kick,.56*load+.79*drive+.34*finish,
            -.34*load-.46*drive-.28*finish,1.3*load-.74*drive+.16*finish,.23*load-.6*drive,-.82*finish-.43*load
    elseif a.casting then
        -- Dusk Gift raises the sword upright and offers the open left hand.
        return -.42*load+.19*drive-.18*finish,.58*load-.37*drive,
            .61*load+.24*drive-.13*finish,-.34*load+1.5*drive+.76*finish,
            -.46*load+.37*drive,-.24*load-.79*drive-.38*finish
    end
    return .11*load-.74*drive-1.07*finish+.19*kick,
        -.48*load+.37*drive+.77*finish,-.28*load-.32*drive+.05*finish,
        1.1*load-.64*drive-.12*finish,.61*load-.43*drive-.89*finish,
        -.51*load-.26*drive-1.03*finish
end
function Regent.cut(j,line,fromAxis,toAxis,fromBlade,toBlade,length,fade,scale)
    local radius=math.min(6.7,length*.51)
    local alpha=.12+.88*fade*fade
    local width=math.min(2.7,2.43*scale)
    line(j,1,j.first,j.edge,fromAxis,toAxis,radius,.045,width,wine,rose,alpha,14)
    if not input.TouchEnabled then
        line(j,2,j.first-fromBlade*.9,j.edge-toBlade*.55,fromAxis,toAxis,
            radius*.71,.08,width*.4,ruby,wine,.29+.71*fade,11)
        line(j,3,j.first+fromBlade*.13,j.edge,fromAxis,toAxis,
            radius+.19,.04,width*.18,rose,ivory,alpha,14)
    end
    return true
end

-- Keep the same appearance on enemy-visible Glass Army doubles. Tier
-- selection, distance, crowd reduction and emission stay with AuraArt.
local veil=ColorSequence.new(wine,ruby)
local edge=ColorSequence.new(ruby,rose)
local gold=ColorSequence.new(rose,ivory)
function Regent.fit(j,a)
    j.regent=a.code=="HC22" and j.power==2 and not a.stand
    if not j.regent then return end
    j.regentPrevious,j.regentBurst,j.regentColor,j.regentStrike=nil,nil,nil,nil
    for i,line in j.beams do
        line.Color=if i<=2 then edge elseif i<=4 then veil else gold
        line.LightEmission=if i<=4 then .14 else .28
        line.Brightness=if i<=4 then 1.29 else 1.92
        line.Segments=11
    end
    local sparks=j.sparks
    sparks.Color=gold
    sparks.Rate=11
    sparks.Brightness=1.6
    sparks.Speed=NumberRange.new(3.7,6.4)
    sparks.Acceleration=up*8
    sparks.Size=NumberSequence.new(.43,.04)
    local arm=a.legs and a.legs.arms and a.legs.arms[1]
    if not arm or input.TouchEnabled then return end
    local grip=arm.group:FindFirstChild("Grip",true)
    local tip=arm.group:FindFirstChild("BladeTip",true)
    if not (grip and tip and grip:IsA("Attachment") and tip:IsA("Attachment")) then return end
    if not j.regentTrail then
        local trail=Instance.new("Trail")
        trail.Enabled=false
        trail.Lifetime=.136
        trail.MinLength=.09
        trail.MaxLength=13
        trail.LightInfluence=0
        trail.LightEmission=.24
        trail.FaceCamera=false
        trail.WidthScale=NumberSequence.new(.89,.022)
        trail.Transparency=NumberSequence.new(.24,1)
        trail.Color=edge
        trail.Parent=j.p
        j.regentTrail=trail
    end
    j.regentTrail.Attachment0,j.regentTrail.Attachment1=grip,tip
end
function Regent.detach(j)
    local trail=j.regentTrail
    if trail then
        trail.Enabled=false
        trail:Clear()
        trail.Attachment0,trail.Attachment1=nil,nil
    end
    j.regent=false
end
local burstCount={AUdc=5,ANfb=8,AOmi=9,AOww=7}
local function particles(j,now,elapsed)
    local a,sparks=j.actor,j.sparks
    local color=elapsed<.54 and colors[a.regentSkill] or gold
    if color~=j.regentColor then
        sparks.Color=color
        j.regentColor=color
    end
    if elapsed>=0 and elapsed<.15 and a.regentCast~=j.regentBurst then
        j.regentBurst=a.regentCast
        if sparks.Enabled then sparks:Emit(burstCount[a.regentSkill]) end
    end
    if a.regentHit and now-a.regentHit<.09 and a.regentHit~=j.regentStrike then
        j.regentStrike=a.regentHit
        if sparks.Enabled then sparks:Emit(4) end
    end
end
function Regent.body(j,center,view,now,quiet,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local flat=V(look.X,0,look.Z)
    local yaw=flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F()
    j.p.CFrame=F(center+up*(.46*h))*yaw
    local gap=j.regentPrevious and (center-j.regentPrevious).Magnitude>12
    j.regentPrevious=center
    local spin=a.regentForce or 0
    local trail=j.regentTrail
    if trail then
        local swing=a.pulse and a.motionContactAt and not a.casting and now>=a.pulse and now<a.motionContactAt+.086
        trail.Enabled=not quiet and not gap and count==8 and (spin>.6 or swing==true)
        if gap or quiet then trail:Clear() end
    end
    if j.lastFlame and (quiet or now-j.lastFlame<.032) then return end
    j.lastFlame=now
    local elapsed=if a.regentCast then now-a.regentCast else math.huge
    particles(j,now,elapsed)
    local age=if a.regentHit then now-a.regentHit else math.huge
    local pulse=if quiet then 0 else math.max(1-smooth(age/.46),1-smooth(elapsed/.64))
    local wind=if quiet then 0 else a.wind or 0
    local time=if quiet then 0 else now
    for i=1,count do
        local side=if i%2==0 then 1 else -1
        local band=math.ceil(i*.5)
        local beam=j.beams[i]
        local base,tip=j.nodes[i*2-1],j.nodes[i*2]
        if spin>0 and (band==2 or band==4) then
            -- Two opposed steel arcs use the real area in world studs.
            local angle=(a.regentTurn or 0)+(side<0 and math.pi or 0)+band*.33
            local sweep=R(0,angle,0)
            local r=(band==2 and radiusStuds or radiusStuds*.79)*spin
            local y=-h*(band==2 and .31 or .13)
            base.CFrame=sweep*F(-r*.71,y,-r*.71)*R(0,.78,0)
            tip.CFrame=sweep*F(r*.71,y+.96*spin,-r*.71)*R(0,-.78,0)
            beam.CurveSize0,beam.CurveSize1=.55*r,.55*r
            beam.Width0,beam.Width1=.065,spin*(band==2 and 1.25 or .63)
            beam.Color=if band==2 then colors.AOww else edge
            continue
        end
        if band==2 then beam.Color=veil elseif band==4 then beam.Color=gold end
        -- The outer scallops clasp at the waist and open like crown points.
        -- A slimmer pair climbs behind each edge on alternate half-beats.
        local phase=time*(3.9+band*.59)+j.phase+i*1.43
        local rise=(time*1.37+i*.5+j.phase)%1
        local travel=band==4
        local x=.18+.032*band+.03*sin(phase)
        local y=-.39+.031*band
        local z=if band==2 then -.19 else .17+.026*band
        local top=(if band==2 then .7 elseif band==1 then .54 else .39)+.073*cos(phase)+.14*pulse
        local spread=(if band==2 then .47 else .34)+.06*sin(phase*.84)+.085*pulse-.086*wind
        local width=if band==2 then .31 elseif band==1 then .215 else .086
        if travel then
            y+=rise*.68
            top=y+.35
            width*=sin(math.pi*rise)
            x+=.09*rise
        end
        base.CFrame=F(side*x*h,y*h,z*h)*R(0,0,1.571-side*1.02)
        tip.CFrame=F(side*spread*h,(top-.105*wind)*h,(z-.15)*h)*R(0,0,1.571-side*.92)
        beam.CurveSize0,beam.CurveSize1=h*(travel and .18 or .52),h*(travel and .1 or .36)
        beam.Width0,beam.Width1=h*width*(1+.27*pulse+.09*sin(phase)),.036
    end
end

-- The six pieces already reserved by BattleArt change jobs in place.
-- Release a charge at the sampled tip and freeze the endpoint of a flight.
local function paint(part,frame,size,color,alpha,shape)
    part.Shape=shape or wedge
    part.CFrame,part.Size=frame,size
    part.Material=if color==wine or color==steel then Enum.Material.SmoothPlastic else Enum.Material.Neon
    part.Color,part.Transparency=color,clamp(alpha,0,1)
end
local function blade(a)
    local rig=a.legs
    local arm=rig and rig.arms and rig.arms[1]
    if arm and rig.edgeR and arm.group.Parent then
        return (arm.group:GetPivot()*rig.edgeR).Position
    end
end
local function groundFrame(frame)
    local p=frame.Position
    return F(p.X,math.max(.36,Surface.height(p.X,p.Z) or 0)+.116,p.Z)*frame.Rotation
end
function Regent.bind(j,a,skill)
    if not j.legend then return end
    if j.source and colors[j.source.skill] then
        j.regentCast=j.source.skill
        j.regentBase=groundFrame(a.to or a.now)
        j.pulse=a.pulse
    elseif j.travel>0 and j.shooter==a and j.rig=="edge" and
        ((skill=="AUdc" and (j.key=="heal" or j.key=="bolt")) or (skill=="ANfb" and j.key=="fire")) then
        j.regentFlight=true
    end
end
local function mirrors(j,age,quiet)
    -- Reflection splits in opposite directions. The fixed shards are
    -- scenery at the cast, never substitute decoy models or extra targets.
    local t=age/1.22
    if t>=1 then return false end
    local open=if quiet then 1 else smooth((age-.045)/.24)
    local fall=if quiet then 1 else smooth((age-.27)/.31)
    for i,p in j.parts do
        local side=i%2==0 and 1 or -1
        local facet=math.ceil(i/2)-2
        local offset=side*(.6+open*(3.82+.74*facet))
        local height=.06+(1-fall)*(3.1+open*(1.05+facet*.83))
        local frame=j.regentBase*F(offset,height,facet*1.09)*R(.25*(1-fall),side*(.65+.33*facet),side*(.4+1.17*fall))
        local size=V(.09+.36*(1-fall),1.34+3.28*(1-fall),1.14+.6*open)
        paint(p,frame,size,if facet==0 then glass elseif facet<0 then steel else rose,.18+.82*t*t)
    end
    return true
end
local function spinStart(j,age,quiet)
    if age>=1.38 then return false end
    local t=if quiet then 1 else smooth((age-.06)/.36)
    local lift=if quiet then 0 else sin(t*math.pi)
    for i,p in j.parts do
        local turn=i*tau/6+1.24*t
        local frame=j.regentBase*R(0,turn,0)*F(0,.04+lift*(1.2+.31*i),-1.35-t*5.2)*R(.43*lift,.8,1.571)
        paint(p,frame,V(.083+.43*lift,.74+.23*lift,4.27),i%2==0 and steel or rose,.17+.83*(age/1.38)^1.18)
    end
    return true
end
function Regent.invoke(j,age)
    local a,id=j.source.actor,j.regentCast
    if not Regent.active(a) or not a.m.Parent or (a.now.Position-j.regentBase.Position).Magnitude>20 then return false end
    local quiet=still()
    if id=="AOmi" then return mirrors(j,age,quiet) end
    if id=="AOww" then return spinStart(j,age,quiet) end
    if age>=.37 or a.pulse~=j.pulse then return false end
    local fire=id=="ANfb"
    local charge=if quiet then 1 else smooth(age/.08)
    local release=if quiet then .6 else smooth((age-.075)/.295)
    if not j.regentSocket or age<.08 then
        j.regentSocket=F(blade(a) or a.now.Position+up*4)*a.now.Rotation
    end
    for i,p in j.parts do
        local side=i%2==0 and 1 or -1
        local tier=math.ceil(i/2)-1
        local frame,size,tint
        if fire then
            local radius=.47+(1-charge)*2.03+release*1.23
            frame=j.regentSocket*R(0,0,i*tau/6+charge+release*1.51)*F(0,radius,release*2.32)*R(.55,.22,.7)
            size=V(.32,.62,1.25+charge*1.02)
            tint=if tier==0 then wine elseif tier==1 then ember else amber
        else
            local span=.33+(1-charge)*1.81+release*(1.14+.29*tier)
            frame=j.regentSocket*F(side*span,.72*tier-.54+1.31*release,tier*.19)*R(-.56,side*.79,side*(.42+release))
            size=V(.26,1.1+.4*charge,1.74-.28*tier)
            tint=if tier==0 then wine elseif tier==1 then rose else ivory
        end
        paint(p,frame,size,tint,.12+.88*(age/.37)^2)
    end
    return true
end
local function validFlight(j)
    local a=j.shooter
    return Regent.active(a) and a.m.Parent and (a.now.Position-j.a).Magnitude<31
end
function Regent.flight(j,t)
    if not validFlight(j) then return false end
    local quiet=still()
    local fire,heal=j.key=="fire",j.key=="heal"
    local caster=j.shooter
    if t<.42 and caster.pulse==j.pulse then
        j.regentLaunch=blade(caster) or j.a
    end
    local start=j.regentLaunch or j.a
    local delta=j.b-start
    local length=delta.Magnitude
    if length<.05 then return true end
    local u=clamp((t-.4)/.6,0,1)
    local peak=if quiet then 0 else math.min(length*.14,fire and 3.55 or 2.08)
    local center=start+delta*u+up*(peak*4*u*(1-u))
    local direction=delta+up*(peak*4*(1-2*u))
    local frame=CFrame.lookAt(center,center+direction,if math.abs(direction.Unit.Y)>.96 then V(1,0,0) else up)
    local hot=if fire then amber elseif heal then mint else rose
    local shell=if fire then ember elseif heal then glass else ruby
    local r=(if fire then 1.56 else 1.13)*(.53+.47*smooth(t/.31))
    paint(j.parts[1],frame,V(r,r,r),hot,.04,ball)
    local span=math.min(8.8,length*u*.67)
    paint(j.parts[2],frame*F(0,0,.41*span),V(.64,.53,.74+span),shell,.13)
    for i=3,6 do
        local sign=i%2==0 and 1 or -1
        local outer=i>=5
        local turn=if quiet then 0 elseif fire then 6*u+i*1.57 else 3.4*u+(outer and math.pi/2 or 0)
        local fin=frame*R(0,0,turn)*F(sign*r*.69,0,.65+span*(outer and .65 or .29))*R(0,sign*.23,.72)
        paint(j.parts[i],fin,V(.32,.79,1.15+span*.48),outer and shell or ivory,.18)
    end
    return true
end
function Regent.arrive(j,seconds)
    if seconds>=.37 or not validFlight(j) then return false end
    local fire,heal=j.key=="fire",j.key=="heal"
    local t=seconds/.37
    local open=if still() then .54 else 1-(1-t)^3
    for i,p in j.parts do
        local frame=F(j.b)*R(0,i*tau/6,0)
        local size,tint
        if fire then
            frame*=F(0,.29+open*(i%3+.84),-.44-open*2.39)*R(-.51,.2,.7)
            size=V(.33,.7,2.74-1.98*open)
            tint=i%2==0 and amber or ember
        elseif heal then
            frame*=F(0,-1.52+open*4.54,-2.36+.76*open)*R(1.2,.23,.45)
            size=V(.29,.48,1.81)
            tint=i%2==0 and mint or ivory
        else
            frame*=F(0,1.86-3.31*open,-2.93+1.74*open)*R(-1.01,0,.48)
            size=V(.34,.59,2.14)
            tint=i%2==0 and wine or rose
        end
        paint(p,frame,size,tint,.07+.93*t*t)
    end
    return true
end

-- GroundSignals has no victim ID. Require a matching cast for elemental
-- marks and keep neutral handling for ambiguous packets and untyped bursts.
function Regent.witness(a,s,row,now)
    local kind=row[4]
    if kind=="melee" then
        if a.pulse and not a.casting and math.abs(now-a.pulse)<.04 and not still() then
            a.regentHold=a.pulse
        end
        return true
    end
    local matched
    for _,cast in s.artCasts or {} do
        if cast[1]~=row[1] or cast[4]==false then continue end
        if matched then return false end
        matched=cast[2]
    end
    return (matched=="ANfb" and kind=="fire") or (matched=="AUdc" and (kind=="decay" or kind=="heal"))
end
function Regent.mark(a,at,kind,now,quiet,take,slots,release)
    -- Reclaim only this actor's older imprint of the same category.
    local melee=kind=="melee"
    for _,slot in slots do
        if slot.birth and slot.kind=="regent" and slot.actor==a and (slot.ground=="melee")==melee then
            release(slot)
        end
    end
    if melee then a.regentHit=now end
    local axis=at-a.now.Position
    local yaw=math.atan2(-axis.X,-axis.Z)
    local count=if quiet then 3 elseif input.TouchEnabled then 4 else 8
    local life=if quiet then .73 elseif melee then 1.61 else 2.15
    for index=1,count do
        local j=take(now,if index>4 then .42 else life,a,"regent",index,ruby,at)
        if not j then break end
        j.ground,j.still,j.yaw=kind,quiet,yaw
    end
end
-- Split crest. Two sickles race around the visible point, then lift
-- toward each other. The straight hot line is short enough to clear a face.
function Regent.impact(j,line,t)
    local base=F(j.base)*R(0,j.yaw,0)
    local fire,heal=j.ground=="fire",j.ground=="heal"
    local shade=if fire then ember elseif heal then mint else ruby
    local light=if fire then amber elseif heal then glass else rose
    local ease=1-(1-t)^3
    local reach=.73+ease*(fire and 4.22 or 3.55)
    local lift=sin(math.pi*t)*(heal and 3.55 or 1.77)
    for index=1,2 do
        local frame=base*R(0,index*math.pi+ease*.86,0)
        local start=frame*V(-reach,.1,-.33*reach)
        local tip=frame*V(reach,.23+lift*1.42,.19*reach)
        local tangent=frame.LookVector
        line(j,index,start,tip,tangent+up*.15,-tangent+up*(heal and 1.32 or .59),
            reach*1.32,.08,(1-t)*1.21+.12,shade,light,.12+.88*t*t,12)
    end
    if input.TouchEnabled then return end
    local edge=base.RightVector*.69+up*.81+base.LookVector*.37
    local start=base*V(-2.81,.18,1.15)
    local tip=start+edge*(6.1+1.98*ease)
    line(j,3,start,tip,edge,up,.93,1.21*(1-t)+.04,.045,light,ivory,.1+.9*smooth(t*1.61),7)
end
function Regent.remnant(j,age,root)
    local kind,i=j.ground,j.index
    local side=i%2==0 and 1 or -1
    local lift=if j.still or age>=.42 then 0 else sin(age/.42*math.pi)
    local open=if j.still then 1 else smooth((age+.045)/.22)
    local t=age/j.life
    local base=F(j.base)*R(0,j.yaw,0)
    local frame,size,tint
    if i>4 then
        local reach=(i%3)*.59+1.21
        local ray=base*R(0,i*math.pi*.5+.41,0)
        frame=ray*F(0,.3+lift*reach,-.42-open*reach)*R(-.39-.58*lift,.21,side*.45)
        tint=if kind=="fire" then amber elseif kind=="heal" then mint elseif i%2==0 then ivory else ruby
        size=V(.19,.49,1.9-1.41*t)
    else
        local inner=i<=2
        local angle,span,width
        if kind=="melee" then
            angle=side*(inner and .43 or 2.66)-.31
            span=inner and 3.45 or 2.03
            width=inner and .71 or .46
            tint=if inner then ruby else wine
        elseif kind=="fire" then
            angle=i*math.pi*.5+.39
            span=if inner then 3.11 else 2.37
            width=1.22
            tint=if i%2==0 then ember else wine
        elseif kind=="heal" then
            angle=i*math.pi*.5
            span,width,tint=2.46,.58,if i%2==0 then mint else ivory
        else
            angle=side*(inner and .78 or 2.36)
            span,width,tint=3.08,.97,if inner then wine else rose
        end
        span*=.19+.81*open
        local rise=lift*(kind=="heal" and .38 or inner and 1.23 or .73)
        frame=base*R(0,angle,0)*F(0,.03+rise,-.47*span)*R(-.44*rise,0,1.571-side*.66*rise)
        size=V(.083+.31*rise,width,span)
    end
    paint(j.p,frame,size,tint,.1+.9*t^1.19)
    j.p.Parent=root
end
return Regent
