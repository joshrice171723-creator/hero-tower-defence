-- Winter Hawk | HC33. Client cosmetics only, sampled by the existing renderers.
local Hawk={}
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local wedge,cylinder=Enum.PartType.Wedge,Enum.PartType.Cylinder
local neon,matte,metal=Enum.Material.Neon,Enum.Material.SmoothPlastic,Enum.Material.Metal
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local up=V(0,1,0)
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local navy,blue,cyan,snow=rgb(21,46,98),rgb(38,128,217),rgb(91,230,255),rgb(223,255,255)
local amber,sun=rgb(249,162,69),rgb(255,236,143)
local inner=ColorSequence.new(blue,cyan)
local outer=ColorSequence.new(navy,blue)
local edge=ColorSequence.new(cyan,snow)
local horizon=ColorSequence.new(amber,sun)
local sight=ColorSequence.new(blue,sun)
local key=NumberSequenceKeypoint.new
local plume=NumberSequence.new({key(0,1),key(.18,.54),key(.57,.26),key(.88,.35),key(1,1)})
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end

function Hawk.active(a)
    return a and a.code=="HC33" and a.wasHero and a.visualTier=="Legendary"
        and not a.retired and not a.stand
end

-- The shaft is part of Arm.R and the bow is part of Arm.L. Turn both
-- about the shoulder line. The calibrated draw adds .5 model units
-- from Nock to BowRest and returns to the authored plane on release.
function Hawk.chest(a,load,drive,finish,kick)
    local snap=a.casting
    local pitch=(snap and .22 or .085)*load-.052*drive+.15*kick-.085*finish
    local yaw=-1.57*a.engage+.21*load+.35*finish+.08*kick
    local roll=(snap and -.36 or -.12)*load-.01*drive+.13*kick+.06*finish
    return pitch,yaw,roll,.05*load-.064*kick
end
function Hawk.arms(a,load,drive,finish,kick)
    local tilt=(a.casting and .77 or .24)*load-.04*drive+.34*kick-.21*finish
    -- UnitMotion mirrors yaw and roll at the left shoulder.
    return tilt+.007*load,tilt-.007*load,-.453*load,.262*load,-.179*load,.092*load
end

-- The body pool already owns eight tapered Beams and one locked emitter.
-- Keep broad cobalt vanes behind the silhouette. Two small outer vanes
-- turn gold only for an allied source with a current AEar tag.
function Hawk.fit(j)
    for i,b in j.beams do
        b.Color=if i<=2 then inner elseif i<=4 then outer else edge
        b.Transparency=plume
        b.Segments=10
        b.LightEmission=if i<=4 then .09 else .22
        b.Brightness=if i<=4 then 1.14 else 1.65
    end
    j.sparks.Acceleration=V(0,9,0)
    j.sparks.Size=NumberSequence.new(.48,.035)
    j.sparks.Speed=NumberRange.new(2,4)
    j.sparks.Brightness=1.43
    j.hawkRank=nil
end

-- Offsets and widths use the visible badge height. Pair order keeps both
-- sides readable when the mobile or crowd limit removes the last four.
local feathers={
    {.14,-.35,.38,.49,.144,-.15},
    {.17,-.28,.51,.31,.153,-.21},
    {.21,-.23,.36,.42,.044,.19},
    {.18,-.34,.47,.09,.069,.082},
}
function Hawk.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local flat=V(look.X,0,look.Z)
    local yaw=flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F()
    j.p.CFrame=F(center+up*(.44*h))*yaw
    local rank=a.hawkHorizon or 0
    if j.hawkRank~=rank then
        j.hawkRank=rank
        j.sparks.Color=if rank>0 then horizon else edge
        j.sparks.Rate=10+2*rank
        for i=3,4 do j.beams[i].Color=if rank>0 then sight else outer end
    end
    local armed=a.hawkBarbStart
    if armed and j.hawkArmed~=armed and now-armed<.12 and j.sparks.Enabled then
        j.sparks:Emit(4)
    end
    j.hawkArmed=armed
    local time=still and 0 or now
    local load=if still then 0 else a.wind or 0
    local spread=if still then 0 else (a.kick or 0)*(a.casting and .24 or .13)
    local beat=if rank>0 and not still then (.5+.5*math.sin(time*3.15+j.phase))^4 else 0
    for i=1,count do
        local layer=math.ceil(i*.5)
        local side=i%2==0 and 1 or -1
        local f=feathers[layer]
        local cycle=(time*(.61+.052*layer)+j.phase+layer*.21+side*.035)%1
        local lift=if still then 0 else math.sin(2*math.pi*cycle)
        local rise=if layer==2 then beat*.10 else 0
        local x=f[3]+.044*lift+spread+rise-.11*load
        local y=f[4]+.061*lift+.43*spread+rise+.04*load
        local x0,y0=f[1],f[2]
        local weight=1
        if layer==4 and not still then
            -- A traveling sliver sheds upward from each hip. Taper to
            -- zero at both ends of its cycle to avoid a visible reset.
            x0+=.12*cycle
            y0+=.62*cycle
            y+=.51*cycle
            weight=math.sin(math.pi*cycle)
        end
        local start=F(side*x0*h,y0*h,f[6]*h)
        local tip=F(side*x*h,y*h,(f[6]+.045)*h)
        local line=j.beams[i]
        j.nodes[i*2-1].CFrame=start*R(0,0,math.pi*.5+side*.31)
        j.nodes[i*2].CFrame=tip*R(0,0,math.pi*.5-side*(.84+.14*lift))
        line.CurveSize0,line.CurveSize1=h*.29,h*.22
        line.Width0,line.Width1=f[5]*h*weight*(1+.14*lift+.65*rise),.003*h*weight
    end
end

-- A toggle says the string is armed. Only a matching same-snapshot
-- ground row says the engine paid for this particular frost arrow.
function Hawk.barbs(me,shooter,point)
    local x,y=math.round(point.X*16),math.round(-point.Z*16)
    for _,row in me and me.ground or {} do
        if row[1]==shooter.motionId and row[4]=="barbs" and row[2]==x and row[3]==y then return true end
    end
    return false
end
function Hawk.nock(halo,point,size,angle,solid)
    local draw=quiet() and 0 or halo.actor.wind or 0
    local age=os.clock()-(halo.actor.hawkBarbStart or 0)
    local fold=if quiet() then 0 else (1-math.clamp(age/.33,0,1))^2
    local orbit=F(point)*halo.actor.now.Rotation*R(0,0,angle+1.2*fold)
    for i,p in halo.parts do
        local at=orbit*R(0,0,i*math.pi*.5)*F(0,(.77-.45*draw+1.63*fold)*size,.09*size)
        solid(p,wedge,i%2==0 and neon or metal,at*R(.84,0,.32),
            V(.21,.5,1.15+.65*draw)*size,i%2==0 and cyan or blue,.12)
    end
end

-- Two shared one-shot emitters at most. Never allocate a new emitter
-- for a busy slot. Clear it before returning its host to BattleArt.
local bursts={}
function Hawk.release(j)
    local emitter=j.hawkBurst
    if not emitter then return end
    emitter:Clear()
    emitter.Parent=nil
    j.hawkBurst=nil
end
local function scatter(j,palette,count,speed)
    if quiet() or input.TouchEnabled then return end
    for index=1,2 do
        local emitter=bursts[index]
        if not emitter then
            emitter=Instance.new("ParticleEmitter")
            emitter.Enabled=false
            emitter.LockedToPart=false
            emitter.LightEmission=.2
            emitter.LightInfluence=0
            emitter.Lifetime=NumberRange.new(.18,.32)
            emitter.SpreadAngle=Vector2.new(51,51)
            emitter.Size=NumberSequence.new(.47,.04)
            emitter.Transparency=NumberSequence.new(.11,1)
            emitter.Acceleration=V(0,-24,0)
            bursts[index]=emitter
        end
        if emitter.Parent then continue end
        emitter.Color=palette
        emitter.Speed=NumberRange.new(.58*speed,speed)
        emitter.EmissionDirection=Enum.NormalId.Right
        emitter.Parent=j.parts[1]
        j.hawkBurst=emitter
        emitter:Emit(count)
        return
    end
end

-- The current trace supplies the immutable target, posed BowRest, arc
-- tangent and scale. The winged arrow spreads outward into a wider ice spindle
-- for Snapfreeze. The sampled shaft never extends behind the bow.
function Hawk.flight(j,f,t,s,solid)
    local snap=j.key=="frost"
    local barb=j.hawk=="barbs"
    local tip=if snap then snow elseif barb then cyan else sun
    local span=math.clamp(j.length*t/5.4,.06,s)
    local wing=if snap then 1.86 elseif barb then 1.26 else .91
    if t==0 then
        for i,p in j.parts do
            local sign=i%2==0 and 1 or -1
            local pair=math.ceil(i*.5)
            local at=F(j.a)*j.shooter.now.Rotation*R(0,0,sign*(.65+.83*pair))
            local radius=(snap and 2.5 or 1.42)*(1-.85*j.hawkDraw)
            solid(p,wedge,pair==2 and metal or neon,at*F(0,radius,0)*R(1.08,0,0),
                V(.22,.45,.97*wing)*s,pair==2 and blue or tip,.17)
        end
        return
    end
    local p=j.parts
    local roll=if quiet() then 0 elseif snap then t*2.39 else .21*math.sin(t*4)
    local axis=f*R(0,0,roll)
    solid(p[1],cylinder,matte,axis*F(0,0,2.56*span)*R(0,math.pi*.5,0),
        V(5.12,.42,.42)*span,navy,.02)
    solid(p[2],cylinder,neon,axis*F(0,.16*span,2.52*span)*R(0,math.pi*.5,0),
        V(5.1,.21,.21)*span,tip,.08)
    for i=3,6 do
        local side=i%2==0 and 1 or -1
        local leading=i<5
        local bank=if leading then .52 else (barb and 1.06 or .72)
        local offset=if leading then .55 else 1.3
        local z=if leading then .84 else (snap and 2.45 or 3.42)
        local at=axis*F(side*offset*wing*span,0,z*span)*R(0,side*bank,side*math.pi*.5)
        solid(p[i],wedge,leading and neon or metal,at,
            V(.34,leading and .89 or .63,leading and 2.48 or 3.38)*span,
            leading and tip or (snap and blue or cyan),.05)
    end
end

-- The six original trace parts become five pitched shards and a center.
-- Their feet remain on the witnessed plane. Once settled, change only
-- transparency. The short perimeter read belongs to Ribbon.rime alone.
local talons={0,-.57,.57,-2.36,2.36}
function Hawk.land(j,seconds,solid)
    local snap,barb=j.key=="frost",j.hawk=="barbs"
    local life=if snap then 2.64 elseif barb then 1.85 else 1.42
    if seconds>=life then return false end
    local at=F(j.b.X,j.floor,j.b.Z)*R(0,j.yaw,0)
    local still=quiet()
    local flash=math.min(1,seconds/.25)
    local fade=math.clamp((seconds-.26)/(life-.26),0,1)
    local width=if snap then 4.6 elseif barb then 2.9 else 2.32
    local diameter=width*(if still then 1 else .65+.35*math.sin(math.pi*flash))
    solid(j.parts[1],cylinder,matte,at*R(0,0,math.pi*.5),
        V(.065,diameter,diameter),navy,.18+.48*flash+.34*fade)
    if not j.hawkLanded then
        j.hawkLanded=true
        if seconds<.14 then
            scatter(j,if snap then edge elseif barb then inner else horizon,
                if snap then 12 elseif barb then 7 else 4,snap and 21 or 14)
        end
    end
    for i,angle in talons do
        local turn=if snap then (i-1)*math.pi*.4+.14 else angle
        local delay=if snap then ((i*2)%5)*.024 else (i-1)*.013
        local t=math.clamp((seconds-delay)/(snap and .61 or .36),0,1)
        local lift=if still then 0 else math.sin(math.pi*t^.65)
        local length=if snap then 8.28-(i%3)*.88 elseif i>3 then 1.69 else (i==1 and 3.4 or 2.71)
        if barb then length*=1.32 end
        if not snap then
            -- Peel clear of a large victim before the three talons settle.
            length+=lift*(i>3 and 2.45 or 1.58)
            turn+=lift*angle*(i>3 and -.16 or .52)
        end
        local tilt=lift*(snap and .83 or .69)
        local ray=at*R(0,turn,0)*F(0,.05,-.14-(snap and 1.73 or 2.1)*lift)*R(tilt,0,0)
        local base=ray*F(0,0,-length*.5)*R(0,0,math.pi*.5)
        local thick=if snap then 1.85 elseif barb then .89+.32*lift else .58+.39*lift
        local hue=if i%2==0 then blue elseif snap or barb then cyan else sun
        local alpha=if seconds<delay and not still then 1 else .07+.32*flash+.61*fade^1.35
        solid(j.parts[i+1],wedge,i%2==0 and metal or neon,base,
            V(.07+lift*thick*.37,thick*(.54+.53*lift),length),hue,alpha)
    end
    return true
end

-- Preserve the normal .37/.53 s landing slots. Only a fading scratch
-- may give its slot back early. No live projectile or other hero yields.
function Hawk.trim(jobs,retire,now)
    if #jobs<3 then return end
    for i=#jobs,1,-1 do
        local j=jobs[i]
        if j.hawk and now-j.start-j.travel>=(j.key=="frost" and .53 or .37) then
            retire(j)
            table.remove(jobs,i)
        end
    end
end

-- Second Dawn uses the existing owner-only deadline and alive edge.
-- Fold at the recorded death position. Open at the confirmed return.
function Hawk.dawn(j,t,frame,opening,solid)
    local still=quiet()
    local fan=if still then .71 elseif opening then 1-(1-t)^3 else (1-t)^2
    local h=.34+fan*3.8
    local point=frame.Position
    local floor=math.max(.38,Surface.height(point.X,point.Z) or 0)+.11
    local base=F(point.X,math.max(point.Y,floor),point.Z)
    local fade=.08+.92*t*t
    solid(j.parts[1],cylinder,matte,base*F(0,.12,0)*R(0,0,math.pi*.5),
        V(.08,2.6+2*fan,2.6+2*fan),blue,.36+.64*t)
    solid(j.parts[2],wedge,neon,base*F(0,h,0)*R(1.27,0,0),V(.43,1.07,2.64),sun,fade)
    for i=3,6 do
        local side=i%2==0 and 1 or -1
        local outerPair=i<5
        local x=.68+fan*(outerPair and 3.5 or 2.36)
        local y=h+fan*(outerPair and 2.6 or .39)
        local angle=(outerPair and 1.13 or .59)*fan
        solid(j.parts[i],wedge,outerPair and metal or neon,
            base*F(side*x,y,.3)*R(0,0,-side*angle)*R(1.57,0,0),
            V(1.11,.59,outerPair and 5.2 or 3.72),outerPair and blue or sun,fade)
    end
    if not j.hawkLanded then
        j.hawkLanded=true
        if t<.2 then scatter(j,opening and horizon or edge,opening and 12 or 6,opening and 22 or 11) end
    end
    return true
end
return Hawk
