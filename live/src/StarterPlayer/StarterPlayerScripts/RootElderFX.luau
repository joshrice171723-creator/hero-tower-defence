-- EC02 only. The renderer owns time, visibility, all six trace parts and all beams.
-- Art never issues an order, predicts a hit or moves the model root.
local Elder={}
local Weapon=require(script.Parent:WaitForChild("WeaponFX"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local shared=game:GetService("ReplicatedStorage").Shared
local spec=require(shared.Catalog).units.EC02
local spring=require(shared.SpellBook).AEtq.stats[1]
local input,gui=game:GetService("UserInputService"),game:GetService("GuiService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local up=V(0,1,0)
local pine,bark,leaf=rgb(14,81,62),rgb(87,48,28),rgb(101,198,53)
local gold,nectar=rgb(255,172,38),rgb(255,238,155)
local thorn,rose,dew,mint=rgb(130,38,47),rgb(244,94,77),rgb(42,196,194),rgb(178,255,216)
local wedge,ball=Enum.PartType.Wedge,Enum.PartType.Ball
local matte,neon=Enum.Material.SmoothPlastic,Enum.Material.Neon
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
local function unit(x) return clamp(x,0,1) end
local function smooth(x)
    x=unit(x)
    return x*x*(3-2*x)
end
local function ground(at)
    return V(at.X,math.max(.38,Surface.height(at.X,at.Z) or 0)+.105,at.Z)
end

Elder.loadSeconds=spec.damagePoint
-- Left shoulder drives the staff. The other hand closes the snare, braces
-- the slam, opens to the sky or counters the recoil of the seed shot.
-- UnitMotion supplies the same wind / drive / follow / recoil for every pose.
function Elder.chest(role,w,d,t,q)
    if role=="quake" then
        return .33*w-.51*d-.18*t+.10*q,.34*w-.32*d-.28*t,.13*w-.20*d,-.09*d
    elseif role=="bind" then
        return .16*w-.17*d+.12*q,-.57*w+.53*d+.33*t,-.18*w+.18*t,.085*w-.068*d
    elseif role=="bloom" then
        return -.25*w+.23*d+.16*t,.18*w-.13*d,-.07*w+.12*d,0
    end
    return .21*w-.25*d+.23*q-.08*t,.59*w-.43*d-.45*t,.16*w-.13*t,.09*w-.06*d
end
function Elder.arms(role,w,d,t,q)
    if role=="quake" then
        return .36*w-1.31*d-.54*t+.21*q,1.93*w+.55*d+.46*t,-.44*w+.19*d,
            .23*w-.36*d,-.36*w-.28*t,-.65*w-1.18*d-.58*t
    elseif role=="bind" then
        return .33*w-.68*d+.23*q+.31*t,.83*w+1.83*d+1.44*t,.6*w-.55*d-.53*t,
            -.56*w+.33*d+.38*t,-.59*w+.36*d,-1.09*w-.15*d-.61*t
    elseif role=="bloom" then
        return -.38*w+.16*d+.16*t,.53*w+2.32*d+1.78*t,-.11*w+.38*t,
            .27*w+.42*d+.29*t,-.22*d-.41*t,.22*w-.94*d-1.18*t
    end
    return .65*w-.88*d+.48*q-.3*t,1.54*w+.82*d+.37*t,-.27*w+.33*d+.21*t,
        .23*w-.28*d+.16*q,-.57*w+.27*d,-.32*w-1.02*d-.56*t
end

-- The allied source tag is the only proof of Briar Pact. For Springtide,
-- only the owner receives an interruption deadline. Never guess from a heal.
function Elder.observe(a,s,tags)
    a.elderPact=tags and tags.AEah or nil
    local me=s.self
    if not a.elderChannel then return end
    if not me or me.uid~=a.motionId or me.channelUntil~=a.elderChannel
        or a.elderRound~=(s.warmup and s.warmup.token)
        or not me.alive or me.selecting or s.time>=a.elderChannel
        or (me.stunUntil or 0)>s.time or (me.silenceUntil or 0)>s.time
        or ((a.to.Position-a.elderOrigin)*V(1,0,1)).Magnitude>.45 then
        a.elderChannel=nil
    end
end

local sap=ColorSequence.new(leaf,nectar)
local needles=ColorSequence.new(thorn,gold)
local frond=ColorSequence.new(pine,leaf)
local sunlight=ColorSequence.new(gold,nectar)
local water=ColorSequence.new(dew,mint)
function Elder.fit(j)
    j.elderRank,j.elderFlow=nil,nil
    j.sparks.Color=sap
    j.sparks.Rate=10
    j.sparks.Brightness=1.35
    j.sparks.Size=NumberSequence.new(.4,.04)
    for i,b in j.beams do
        b.Color=if i<=2 then frond elseif i<=4 then sap elseif i<=6 then sunlight else frond
        b.Segments=10
        b.LightEmission=if i<=2 then .08 else .2
        b.Brightness=if i<=2 then 1.06 else 1.48
    end
end
function Elder.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local flat=V(look.X,0,look.Z)
    local yaw=if flat.Magnitude>.01 then CFrame.lookAt(V(),flat) else F()
    j.p.CFrame=F(center+up*(.46*h))*yaw
    local flowing=a.elderChannel~=nil
    local pact=a.elderPact
    if pact~=j.elderRank or flowing~=j.elderFlow then
        if pact and not j.elderRank and j.sparks.Enabled then j.sparks:Emit(5) end
        j.elderRank,j.elderFlow=pact,flowing
        j.sparks.Color=flowing and water or pact and needles or sap
        for i,b in j.beams do
            b.Color=if i<=2 then frond elseif i<=4 then (pact and needles or sap)
                elseif flowing then water elseif i<=6 then sunlight else sap
        end
        j.lastFlame=nil
    end
    if j.lastFlame and (still or now-j.lastFlame<.052) then return end
    j.lastFlame=now
    local clock=still and 0 or now
    local load=still and 0 or a.wind or 0
    local push=still and 0 or a.drive or 0
    local pulse=flowing and .5-.5*cos(2*pi*(clock-a.elderBegan)/spring.b) or 0
    for i=1,count do
        local side=i%2==0 and 1 or -1
        local layer=math.ceil(i/2)
        local phase=clock*(.46+.04*layer)+j.phase+i*.37
        local lift=still and .53 or phase%1
        local breeze=.031*sin(phase*4)
        local spread=1-.18*load+.19*push+.1*pulse
        -- Long stems behind the elbows. Short pointed leaves travel up
        -- the outer edges. The third and fourth beams fork into Pact barbs.
        local x,y,z,ex,ey,width,bend,angle=.11,-.38,-.14,.34+breeze,.39+breeze,.123,.36,.97
        if layer==2 then
            x,y,z=.21,-.21,.12
            ex,ey=.39+breeze,.08+breeze
            width,bend,angle=.055,.18,.77
            if pact then
                ex,ey=.46+.024*pact+breeze,-.01+.04*sin(phase*6)
                width,bend,angle=.091,.13,1.42
            end
        elseif layer>=3 then
            y=-.37+.68*lift
            x,z=.23+.074*lift+breeze,layer==3 and .15 or -.07
            ex,ey=x+.12+.035*side*breeze,y+.17+.08*pulse
            width,bend,angle=.104*sin(pi*lift),.11,.55
        end
        local base=j.nodes[2*i-1]
        local tip=j.nodes[2*i]
        base.CFrame=F(side*h*x*spread,h*y,h*z)*R(0,0,pi/2-side*angle)
        tip.CFrame=F(side*h*ex*spread,h*(ey+.06*push+.07*pulse),h*z)*R(0,0,pi/2+side*(layer==2 and -.83 or .64))
        local beam=j.beams[i]
        beam.Width0,beam.Width1=h*width,.012
        beam.CurveSize0,beam.CurveSize1=h*bend,h*bend*.62
    end
end

-- Reuse at most three disabled burst emitters. Their Attachment is hosted by
-- part 1 only while the owning job is live. Emitted specks stay in world space.
local emitters={}
local function burst(j,at,tint,speed,count)
    if j.elderEmitter or quiet() or input.TouchEnabled then return end
    for i=1,3 do
        local slot=emitters[i]
        if not slot then
            local pin=Instance.new("Attachment")
            local e=Instance.new("ParticleEmitter")
            e.Enabled=false
            e.Rate=0
            e.LockedToPart=false
            e.Texture="rbxasset://textures/particles/sparkles_main.dds"
            e.Lifetime=NumberRange.new(.24,.46)
            e.Size=NumberSequence.new(.53,.035)
            e.Transparency=NumberSequence.new(.11,1)
            e.SpreadAngle=Vector2.new(51,51)
            e.RotSpeed=NumberRange.new(-150,150)
            e.LightEmission=.21
            e.Parent=pin
            slot={pin=pin,e=e}
            emitters[i]=slot
        end
        if slot.pin.Parent then continue end
        slot.pin.Parent=j.parts[1]
        slot.pin.WorldCFrame=F(at)
        slot.e.Color=tint
        slot.e.Speed=NumberRange.new(speed*.55,speed)
        slot.e.Acceleration=up*(-1.5*speed)
        slot.e:Emit(count)
        j.elderEmitter=slot
        return
    end
end
function Elder.release(j)
    local slot=j.elderEmitter
    if slot then
        slot.e:Clear()
        slot.pin.Parent=nil
        j.elderEmitter=nil
    end
end
function Elder.yieldMarks(jobs,retire)
    for i=#jobs,1,-1 do
        if jobs[i].elderRemnant then
            retire(jobs[i])
            table.remove(jobs,i)
        end
    end
end

function Elder.prepare(j,a,me,time,token)
    if a.code~="EC02" or a.visualTier~="Legendary" or not a.wasHero or a.retired or a.stand then return end
    if me and a.motionId==me.uid and (not me.alive or me.selecting) then return end
    local id=j.source and j.source.skill
    if j.wave then
        -- EC02 has exactly one ranked quake. The owner path already read
        -- Book.AHtc and scheduled Pulse.wave against this exact center.
        j.elder="crash"
    elseif id=="AEtq" then
        j.elder="spring"
        if me and me.uid==a.motionId then
            if (me.channelUntil or 0)<=time then
                j.elder="stopped"
                return
            end
            j.a=V(me.x/16,0,-me.y/16)
            a.elderOrigin,a.elderBegan,a.elderChannel=j.a,j.start,me.channelUntil
            a.elderRound=token
            j.elderDeadline=me.channelUntil
        end
    elseif id=="AHtc" then
        j.elder="brace" -- remote, no known rank
    elseif id=="AEer" then
        j.elderPulse=a.pulse
        j.elder="clasp" -- cast only, never a target
    elseif j.legend and j.travel>0 and j.rig=="staff" and j.shooter==a then
        if j.key=="bolt" and j.basic then j.elder="seed"
        elseif j.key=="poison" and a.typed=="AEer" then j.elder="grasp"
        else return end
        j.source={actor=a,uid=a.motionId}
    else
        return
    end
    j.elderAt=ground(j.travel>0 and j.b or j.a)
    j.elderStart=a.now.Position
end

local function shape(p,kind,material,at,size,tint,alpha)
    p.Shape,p.Material,p.CFrame=kind,material,at
    p.Size,p.Color,p.Transparency=size,tint,unit(alpha)
end
local function flight(j,age,bind)
    local a=j.source.actor
    local fraction=age/j.travel
    if not j.released then
        if a.pulse==j.pulse then
            local tip,kind=Weapon.position(a)
            if kind=="staff" and tip and (tip-j.a).Magnitude<18 and (j.b-tip):Dot(j.b-j.a)>0 then
                j.a,j.length=tip,(j.b-tip).Magnitude
            end
        end
        if fraction>=.46 then j.released=true end
    end
    local t=unit((fraction-.46)/.54)
    local rise=bind and .55 or 1.65
    local delta=j.b-j.a
    local pos=j.a+delta*t+up*(4*rise*t*(1-t))
    local axis=delta+up*(4*rise*(1-2*t))
    if axis.Magnitude<.01 then axis=delta end
    local frame=CFrame.lookAt(pos,pos+axis,math.abs(axis.Unit.Y)>.96 and V(1,0,0) or up)
    local scale=j.scale*(.54+.46*smooth(fraction/.46))
    local core=bind and rose or gold
    local shell=bind and thorn or pine
    shape(j.parts[1],ball,matte,frame,V(1.25,1.25,2.44)*scale,shell,.06)
    shape(j.parts[2],ball,neon,frame*F(0,0,-.44*scale),V(.94,.94,1.92)*scale,core,.06)
    for i=3,6 do
        local opening=(1-smooth(fraction/.46))*.86+.58
        local f=frame*R(0,0,i*pi/2+4*t)*F(opening*scale,0,.96*scale)*R(0,.4,pi/2)
        shape(j.parts[i],wedge,i%2==0 and matte or neon,f,V(.32,.73,2.6)*scale,
            i%2==0 and leaf or bind and rose or nectar,.08)
    end
    if not quiet() then Ribbon.wake(j,t,rise,core) end
end

-- Each pair forms one sprouting shoot and its blade. Briar Grasp instead
-- climbs into a crossing cage. The wedge bases cool in place after release.
local function sprout(j,age,bind,simple)
    local life=bind and 2.34 or 1.68
    if age>=life then return false end
    local at=j.elderAt
    local open=smooth(age/.19)
    local sink=smooth((age-(bind and .39 or .18))/(bind and .51 or .38))
    local lift=if simple then 0 else (.22+.78*open)*(1-sink)
    local fade=smooth((age-.34)/(life-.34))
    local luminous=age<.58 and not quiet()
    if not luminous then Ribbon.release(j) end
    for i=1,3 do
        local frame=F(at)*R(0,(j.yaw or 0)+2*pi*i/3,0)
        local height=lift*(bind and 5.79 or 2.74)*(.83+.08*i)
        local span=(bind and 3.34 or 1.93)+.21*i
        local root=frame*F(0,.03,-.5*span)
        shape(j.parts[2*i-1],wedge,matte,root*R(-.11*lift,.16,0),
            V(.75,.13+height*.44,span),bind and thorn or pine,.11+.89*fade)
        local blade=frame*F(.18,.12+.54*height,-span*.72)*R(.12+lift*1.04,-.36,.22*lift)
        shape(j.parts[2*i],wedge,luminous and neon or matte,blade,
            V(.49,.12+.48*lift,span*(.77+.42*lift)),bind and (luminous and rose or bark) or (luminous and gold or leaf),.1+.9*fade)
        if luminous and not simple then
            local start=frame*V(0,.12,-span*.55)
            local finish=frame*V(bind and -1.93 or .85,.25+height,bind and .77 or -span)
            local axis=frame.LookVector
            local turn=frame.RightVector
            Ribbon.ec02Curve(j,i,start,finish,axis+turn*.75+up*.54,up-axis*.42-turn,
                span*(bind and 1.15 or .48),bind and 1.32 or .82,.03,
                bind and thorn or pine,bind and rose or nectar,.1+.9*smooth((age-.17)/.41),9)
        end
    end
    if age<.15 then burst(j,at,bind and needles or sunlight,bind and 15 or 11,bind and 12 or 8) end
    return true
end

local function crash(j,age,simple)
    if age>=2.58 then return false end
    -- Retain the ranked 270 ms wave and its existing four arcs. Turn
    -- the five ice fragments into exposed roots, then settle them flat.
    local at=j.elderAt
    if age<.73 then
        Ribbon.quake(j,age)
        -- Preserve the ring radius. Tint only this wave from pine to gold.
        for i=1,4 do
            local slot=j.lines and j.lines[i]
            if slot then slot.beam.Color=sap slot.c1=nil end
        end
    else
        Ribbon.release(j)
        j.parts[1].Transparency=1
    end
    local progress=unit(age/.27)
    local fade=smooth((age-.49)/2.09)
    for i=2,6 do
        local angle=i*pi*.4+.18*sin(i*5)
        local length=(.29+.045*i)*j.wave
        local extent=math.max(.14,length*progress)
        local lift=if simple then 0 else sin(pi*unit((age-.018*i)/.48))*(2.3+.42*(i%3))
        local distance=extent*.5+progress*(1.52+.43*cos(i*3))
        local f=F(at)*R(0,angle,0)*F(0,.08+lift*.39,-distance)
        -- Rotate wedges on their long axis so the taper reads from above.
        local roll=pi*.5*(i%2==0 and 1 or -1)
        shape(j.parts[i],wedge,matte,f*R(-.064*lift,.15*cos(i*4),roll),V(.11+lift,1.08+.21*lift,extent),
            i%2==0 and bark or pine,.18+.82*fade)
    end
    if age>=.115 and age<.26 then burst(j,at,sunlight,19,15) end
    return true
end

local function invocation(j,age,simple)
    local a=j.source.actor
    local springCast=j.elder=="spring"
    local clasp=j.elder=="clasp"
    local life=springCast and 1.51 or .53
    if age>=life then return false end
    if j.elderDeadline and a.elderChannel~=j.elderDeadline then return false end
    if springCast and (a.now.Position-j.elderStart).Magnitude>1 then return false end
    local t=age/life
    local lift=if simple then .65 else sin(pi*t)
    local tint=if springCast then dew elseif clasp then rose else gold
    local at=j.elderAt
    if clasp then
        if a.pulse~=j.elderPulse then return false end
        local tip=Weapon.position(a)
        if tip and a.pulse and (tip-a.now.Position).Magnitude<20 then at=tip else return false end
    end
    for i,p in j.parts do
        local phase=i*pi/3+(simple and 0 or t*(clasp and -1.7 or .63))
        local radius=if clasp then .51+1.37*(1-lift) else 1.04+lift*(springCast and 3.1 or 1.33)
        local f=F(at)*R(0,phase,0)
        local y=if clasp then .18 else .14+lift*(i%2==0 and .54 or .85)
        local pose=f*F(0,y,-radius)*R(clasp and -.75 or .2+.73*(1-lift),0,springCast and pi/2 or .19)
        local size=if clasp then V(.32,.42,1.48) elseif springCast then V(.46,1.65,3.61) else V(.7,1.12,1.83)
        shape(p,wedge,i%2==0 and neon or matte,pose,size,i%2==0 and tint or pine,.1+.9*t*t)
        if springCast and not simple then
            -- Six dewdrops curve upward from the lotus, never marking a healed unit.
            local endPoint=f*V(.8,1.32+6.8*lift,-1.85)
            Ribbon.ec02Curve(j,i,pose.Position,endPoint,f.LookVector+up,up-f.LookVector,
                2.3,.83,.045,dew,mint,.21+.79*t*t,9)
        end
    end
    if age>=.10 and age<=.27 then
        burst(j,at,springCast and water or clasp and needles or sunlight,springCast and 17 or 8,springCast and 14 or 6)
    end
    return true
end

function Elder.draw(j,age)
    if j.elder=="stopped" then return false end
    local a=j.source.actor
    local camera=workspace.CurrentCamera
    if a.retired or not a.m.Parent or not camera or (j.elderAt-camera.Focus.Position).Magnitude>87
        or (a.now.Position-j.elderStart).Magnitude>18 then return false end
    if j.elder~="spring" then j.elderStart=a.now.Position end
    local still=quiet()
    local simple=still or input.TouchEnabled
    if simple then
        Elder.release(j)
        if j.lines and not j.wave then Ribbon.release(j) end
    end
    if j.elder=="crash" then
        j.elderRemnant=age>=.73
        return crash(j,age,simple)
    end
    if j.travel==0 then return invocation(j,age,simple) end
    local bind=j.elder=="grasp"
    if age<j.travel then
        flight(j,age,bind)
        return true
    end
    if not j.shattering then
        Ribbon.release(j)
        j.shattering=true
    end
    j.elderRemnant=age>=j.travel+.37
    return sprout(j,age-j.travel,bind,simple)
end
return Elder
