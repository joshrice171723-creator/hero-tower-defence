-- Bone Scribe, Ulic only. BattleArt owns the clock, six trace parts and ribbons.
-- No timers, physics, target lookups, damage prediction or independent render loop.
local Scribe={}
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local clamp,sin,cos,pi=math.clamp,math.sin,math.cos,math.pi
local up=V(0,1,0)
local ink,violet,ivory,jade=rgb(40,26,76),rgb(121,68,202),rgb(255,240,194),rgb(91,244,197)
local wedge,ball,bar=Enum.PartType.Wedge,Enum.PartType.Ball,Enum.PartType.Block
local neon,matte=Enum.Material.Neon,Enum.Material.SmoothPlastic
local function still()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Scribe.active(a)
    return a and a.code=="Ulic" and a.wasHero and a.visualTier=="Legendary"
        and not a.stand and not a.retired and a.style=="staff"
end

-- A cast row identifies the skill only on its own motion pulse. Keep it
-- through recovery after BattleArt clears typed on the next snapshot.
local designs={
    quill={low=ink,edge=jade,tip=ivory,life=1.67,particles=6},
    AUfn={low=rgb(45,52,148),edge=rgb(65,198,250),tip=rgb(208,255,255),life=2.56,particles=12},
    ANfb={low=rgb(106,31,56),edge=rgb(253,82,31),tip=rgb(255,205,96),life=2.15,particles=10},
    AUan={low=ink,edge=rgb(169,103,246),tip=rgb(245,223,255),life=2.84,particles=3},
    Arai={low=rgb(27,72,76),edge=jade,tip=ivory,life=2.23,particles=5},
}
for _,d in designs do d.color=ColorSequence.new(d.tip,d.edge) end
function Scribe.cast(a,row,now)
    if not Scribe.active(a) then return end
    a.scribeCue=nil
    local id=row[2]
    if id~=a.typed or not designs[id] or not a.casting or not a.pulse or now-a.pulse>.1 then return end
    a.scribeCue={id=id,pulse=a.pulse,points=row[5]}
end
function Scribe.gesture(a)
    if not Scribe.active(a) then return end
    if not a.casting then return "quill" end
    local cue=a.scribeCue
    if cue and cue.pulse==a.pulse then return cue.id end
end

-- Radians about the hip and shoulders. The staff and its grip stay rigid.
-- Frost shears sideways. Cinder thrusts. Lives lifts both arms. Grave hooks downward.
function Scribe.chest(id,load,drive,finish,kick)
    if id=="AUfn" then
        return .13*load-.21*drive+.09*kick,.64*load-.73*drive-.41*finish,.18*load-.14*drive,.08*load
    elseif id=="ANfb" then
        return .26*load-.34*drive+.19*kick,.27*load-.47*drive-.19*finish,-.13*load+.09*drive,-.08*drive
    elseif id=="AUan" then
        return -.22*load+.29*drive+.15*finish,-.23*load+.18*drive,.12*drive,.07*load
    elseif id=="Arai" then
        return .09*load-.29*drive-.16*finish+.11*kick,.53*load-.28*drive,.24*load-.16*finish,-.11*drive
    end
    return .18*load-.18*drive+.17*kick,.47*load-.61*drive-.32*finish,.16*load-.09*drive,.07*(load-drive)
end
function Scribe.arms(id,load,drive,finish,kick)
    if id=="AUfn" then
        return .45*load-.39*drive+.22*kick,1.59*load+.45*drive,-.23*load+.76*drive,
            -.71*load+.49*drive+.37*finish,-.61*load-.26*drive,-.37*load-1.07*drive
    elseif id=="ANfb" then
        return .61*load-.85*drive+.46*kick-.29*finish,1.26*load+1.92*drive+.44*finish,
            .26*load-.11*drive,-.18*load-.21*drive,-.37*drive,-.69*load-.18*drive
    elseif id=="AUan" then
        return -.53*load+.37*drive+.21*finish,.78*load+2.36*drive+1.19*finish,
            -.37*load+.16*drive,.19*load-.62*drive-.35*finish,.29*drive,-.35*load-.93*drive-.49*finish
    elseif id=="Arai" then
        return .42*load-.97*drive-.42*finish+.18*kick,1.78*load+.63*drive+.31*finish,
            -.34*load+.44*drive,-.68*load-.37*drive,-.36*load+.42*drive,-.81*load-.39*drive
    end
    return .58*load-.73*drive+.35*kick-.24*finish,1.39*load+.85*drive+.42*finish,
        -.19*load+.34*drive+.12*finish,-.31*load+.18*drive+.22*finish,-.32*load-.56*drive,-.62*load-.91*drive
end

-- The same eight body beams fold into four paired ribs. The front pair
-- climbs independently of the rear plumes. Never place a stripe on the face.
local key=NumberSequenceKeypoint.new
local edgeFade=NumberSequence.new({key(0,1),key(.19,.28),key(.53,.13),key(.86,.37),key(1,1)})
local gauze=NumberSequence.new({key(0,1),key(.25,.54),key(.63,.42),key(1,1)})
local bands={ColorSequence.new(ink,violet),ColorSequence.new(violet,jade),
    ColorSequence.new(jade,ivory),ColorSequence.new(violet,ivory)}
function Scribe.fit(j,a)
    if not Scribe.active(a) then return end
    j.scribe=true
    j.sparks.Color=bands[3]
    j.sparks.Speed=NumberRange.new(4,7)
    j.sparks.Acceleration=up*11
    j.sparks.Size=NumberSequence.new(.44,.05)
    j.sparks.Brightness=1.44
    for i,b in j.beams do
        b.Color=bands[math.ceil(i/2)]
        b.Transparency=i<=2 and gauze or edgeFade
        b.Segments=10
        b.LightEmission=i<=4 and .12 or .26
        b.Brightness=i<=4 and 1.34 or 1.65
    end
    local arm=a.legs and a.legs.arms and a.legs.arms[-1]
    if not arm or input.TouchEnabled then return end
    local tip=arm.group:FindFirstChild("StaffTip",true)
    local grip=arm.group:FindFirstChild("Grip",true)
    if not tip or not grip or not tip:IsA("Attachment") or not grip:IsA("Attachment") then return end
    if not j.quillTrail then
        local tr=Instance.new("Trail")
        tr.Enabled=false
        tr.Lifetime=.117
        tr.MinLength=.08
        tr.MaxLength=12
        tr.WidthScale=NumberSequence.new(.49,.012)
        tr.Transparency=NumberSequence.new(.27,1)
        tr.Color=bands[3]
        tr.LightEmission=.19
        tr.LightInfluence=0
        j.quillTrail=tr
    end
    j.quillTrail.Parent=j.p
    j.quillTrail.Attachment0,j.quillTrail.Attachment1=grip,tip
end
function Scribe.detach(j)
    j.scribe,j.lastRoot,j.lastPulse=nil,nil,nil
    if j.quillTrail then
        j.quillTrail.Enabled=false
        j.quillTrail:Clear()
        j.quillTrail.Attachment0,j.quillTrail.Attachment1=nil,nil
        j.quillTrail.Parent=nil
    end
end
function Scribe.body(j,center,view,now,reduced,count)
    local a,h=j.actor,j.h
    local facing=view.LookVector
    local flat=V(facing.X,0,facing.Z)
    j.p.CFrame=F(center+up*(.45*h))*(flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F())
    local elapsed=a.pulse and now-a.pulse or math.huge
    local gesture=Scribe.gesture(a)
    local gap=j.lastRoot and (center-j.lastRoot).Magnitude>12
    if gap then j.sparks:Clear() end
    j.lastRoot=center
    local tr=j.quillTrail
    if tr and tr.Attachment1 then
        if reduced or gap or count<8 then tr:Clear() end
        if a.pulse~=j.lastPulse then
            tr.Color=designs[gesture or "quill"].color
            j.lastPulse=a.pulse
        end
        tr.Enabled=not reduced and not gap and count==8 and gesture~=nil and elapsed>=0
            and elapsed<.29 and now<(a.motionContactAt or 0)+.097
    end
    if j.lastFlame and (reduced or now-j.lastFlame<.032) then return end
    j.lastFlame=now
    local time=reduced and 0 or now
    local fold=reduced and 0 or .24*(a.wind or 0)
    local surge=reduced and 0 or sin(pi*clamp((elapsed-.08)/.61,0,1)^.63)
    for i=1,count do
        local side=i%2==1 and -1 or 1
        local band=math.ceil(i*.5)
        local phase=j.phase+i*1.61
        local sway=sin(time*(3.3+.52*band)+phase)
        local rise=cos(phase+.71*time*5)
        local cycle=reduced and .49 or (time*(.96+.18*band)+i*.41+j.phase)%1
        local height=if band<=2 then .49+.19*(2-band)+.098*rise else .08+.71*cycle
        local dx=if band<=2 then .29+.112*(2-band)+.087*sway else .46-.14*cycle+.075*sway
        local width=if band==1 then .37 elseif band==2 then .205 else (.137-.026*(band-3))*sin(pi*cycle)
        local y=if band<=2 then -.39 else -.38+.61*cycle
        local z=if band==1 then -.24 elseif band==2 then .08 else .29
        local x=if band<=2 then .15 else .29+.055*cycle
        local push=1-fold+.23*surge
        j.nodes[2*i-1].CFrame=F(side*x*h,y*h,z*h)*R(0,-side*.28,pi/2-side*(1.01+.24*sway))
        j.nodes[2*i].CFrame=F(side*dx*h*push,(height+.15*surge-fold*.57)*h,(z-.15)*h)
            *R(0,side*.39,pi/2-side*(.65+.46*rise))
        local b=j.beams[i]
        b.Width0,b.Width1=math.max(.01,width*h*push),.017
        b.CurveSize0,b.CurveSize1=h*(band<=2 and .49 or .21)*push,h*(band<=2 and .34 or .12)
    end
end

local actors={}
function Scribe.sync(visible) actors=visible end
local function present(a)
    return Scribe.active(a) and a.m and a.m.Parent and actors[a.motionId]==a
end
function Scribe.valid(j)
    if not present(j.scribe) then return false end
    -- An accepted trace or visible summon survives a second action. Stop
    -- sampling the old staff immediately. Caster gestures alone can cancel.
    if j.source and not j.rises and j.pulse~=j.scribe.pulse then return false end
    return true
end
function Scribe.bind(j,a)
    if not j.legend or not present(a) then return end
    local id=Scribe.gesture(a)
    if not id then return end
    if j.source then
        if id~=j.source.skill or j.travel~=0 then return end
        j.rises=a.scribeCue.points
    else
        if j.rig~="staff" or j.travel<=0 or not j.pulse then return end
        if not ((id=="quill" and j.basic and j.key=="bolt") or (id=="AUfn" and j.key=="frost")
            or (id=="ANfb" and j.key=="fire")) then return end
    end
    j.scribe,j.inscription,j.pulse=a,id,a.pulse
    j.paint=designs[id]
end

-- Two reusable one-shot emitters share the existing trace hosts. Particles
-- are world locked after launch. Return the attachment before recycling its part.
local emitters={}
local function detachBurst(j)
    local slot=j.burstSlot
    if not slot then return end
    slot.emitter:Clear()
    slot.anchor.Parent=nil
    slot.busy=false
    j.burstSlot=nil
end
local function burst(j)
    if input.TouchEnabled or still() then return end
    for i=1,2 do
        local slot=emitters[i]
        if not slot then
            local anchor=Instance.new("Attachment")
            local e=Instance.new("ParticleEmitter")
            e.Name="Ulic splinters"
            e.Enabled=false
            e.Rate=0
            e.LightInfluence=0
            e.LightEmission=.18
            e.LockedToPart=false
            e.Transparency=NumberSequence.new(.14,1)
            e.Lifetime=NumberRange.new(.12,.21)
            e.Parent=anchor
            slot={anchor=anchor,emitter=e}
            emitters[i]=slot
        end
        if slot.busy then continue end
        slot.busy=true
        j.burstSlot=slot
        slot.anchor.Parent=j.parts[1]
        local e,id=slot.emitter,j.inscription
        local frozen=id=="AUfn"
        local rise=id=="AUan" or id=="Arai"
        local speed=if frozen then 24 elseif id=="ANfb" then 16 elseif rise then 9 else 12
        local spread=if frozen then 87 elseif id=="AUan" then 12 elseif id=="Arai" then 29 else 59
        e.Color=j.paint.color
        e.Speed=NumberRange.new(speed*.53,speed)
        e.Size=NumberSequence.new(if id=="ANfb" then .92 elseif rise then .57 else .43,.04)
        e.SpreadAngle=Vector2.new(spread,spread)
        e.RotSpeed=NumberRange.new(-120,120)
        e.Acceleration=up*(if rise then 31 elseif id=="ANfb" then 11 else -42)
        for _,point in j.grounds do
            slot.anchor.WorldCFrame=F(point+up*.55)
            e:Emit(j.paint.particles)
        end
        return
    end
end

local function pointOnFloor(x,z)
    return V(x,math.max(.38,Surface.height(x,z) or 0)+.11,z)
end
local function fixPoints(j)
    local points={}
    if j.source then
        local limit=j.inscription=="AUan" and 6 or 2
        for _,row in j.rises or {} do
            if #points>=limit then break end
            table.insert(points,pointOnFloor(row[1]/16,-row[2]/16))
        end
    else
        table.insert(points,pointOnFloor(j.b.X,j.b.Z))
    end
    j.grounds=points
end
local function charge(j,tip,t,solid)
    local d=j.paint
    local span=j.inscription=="ANfb" and 1.32 or 1
    local core=(.64+.79*t)*span
    solid(j.parts[1],ball,neon,F(tip),V(core,core,core),d.tip,.08)
    solid(j.parts[2],ball,matte,F(tip),V(core,core,core)*1.51,d.edge,.57)
    for i=3,6 do
        local frame=F(tip)*R(0,(i-3)*pi*.5+1.4*t,0)*F(0,.53*(1-t),1.85-1.29*t)
        solid(j.parts[i],wedge,neon,frame*R(-.49,0,.37),V(.32,1.57,.72),i%2==1 and d.edge or d.tip,.13)
    end
end
function Scribe.flight(j,phase,weapon,ribbon,solid)
    local id,d=j.inscription,j.paint
    local start=if id=="AUfn" then .43 elseif id=="ANfb" then .39 else .405
    if not j.released and j.pulse==j.scribe.pulse then
        local tip,kind=weapon.position(j.scribe)
        if kind=="staff" and tip and (tip-j.a).Magnitude<17 and (tip-j.b).Magnitude>.4 then
            j.a,j.length=tip,(tip-j.b).Magnitude
        end
        if phase<start then
            charge(j,j.a,still() and .63 or phase/start,solid)
            return true
        end
        j.released=true
    end
    local t=clamp((phase-start)/(1-start),0,1)
    local rise=math.min(4.6,j.length*(id=="AUfn" and .07 or .14))
    local path=j.b-j.a
    local at=j.a+path*t+up*(4*rise*t*(1-t))
    local heading=path+up*(4*rise*(1-2*t))
    local f=if math.abs(heading.X)+math.abs(heading.Z)<.01 then F(at) else CFrame.lookAt(at,at+heading)
    local scale=j.scale
    if id=="ANfb" then
        solid(j.parts[1],ball,neon,f,V(1,1,1)*1.83*scale,d.tip,.05)
        solid(j.parts[2],ball,neon,f,V(1,1,1)*2.73*scale,d.edge,.48)
    else
        solid(j.parts[1],wedge,matte,f*F(0,0,.54),V(.87,.97,4.28)*scale,d.low,.03)
        solid(j.parts[2],bar,neon,f,V(.34,.42,4.12)*scale,d.tip,.03)
    end
    for i=3,6 do
        local wing=if id=="quill" then (i%2==0 and pi/2 or -pi/2) else (i-3)*pi/2+3*t
        local offset=if id=="quill" then (i-3)*.45 else .62
        local atWing=f*R(0,0,wing)*F(0,.57,offset)*R(-.45,0,.05)
        local size=if id=="ANfb" then V(.68,1.12,3.47) elseif id=="AUfn" then V(.51,1.57,2.51) else V(.34,.96,2.21)
        solid(j.parts[i],wedge,neon,atWing,size*scale,i<=4 and d.edge or d.tip,.09)
    end
    ribbon.wake(j,t,rise,d.edge)
    return true
end

-- Once the appointed beat arrives, fracture outwards and settle into
-- six stationary strokes. Each summon gets its own witnessed spawn point.
local function settle(j,age,duration,solid)
    local id,d,points=j.inscription,j.paint,j.grounds
    local reduced=still()
    for i,p in j.parts do
        local index=(i-1)%#points+1
        local origin=points[index]
        local k=math.floor((i-1)/#points)
        local delay=if reduced then 0 else .009*(i-1)
        local t=clamp((age-delay)/(duration-.045),0,1)
        local lift=if reduced then 0 else sin(pi*t^.73)*(1-t^3)
        local out=if reduced then 1 else 1-(1-t)^4
        local angle=if id=="Arai" then k*2*pi/3+.31 else k*pi/3+(j.yaw or .31)
        local radius,length,height,tilt=.46,3.25,3.19,1.08
        local width=.64
        if id=="AUfn" then
            radius,length,height,tilt=1.4,4.26,5.79,1.29
            width=.78
        elseif id=="ANfb" then
            radius,length,height,tilt=.48,3.3,3.97,1.08
            angle+=i*.079
            width=.84
        elseif id=="AUan" then
            radius,length,height,tilt=0,3.99,8.7,1.53
            angle+=.79*index
            width=1.04
        elseif id=="Arai" then
            radius,length,height,tilt=.07,3.67,5.7,1.3
            width=.76
        end
        local tail=radius+.49*length
        local spread=if id=="AUan" then .5 elseif id=="AUfn" then 3.7 else 1.5
        local reach=tail*out+spread*lift
        if id=="AUan" or id=="Arai" then reach=tail*out*(1-lift*.84) end
        local axis=F(origin)*R(0,angle,0)
        local at=axis*F(0,.02*i+height*lift*.54,-reach)*R(tilt*lift,0,.38*lift)
        local hot=lift>.23 and (i%2==0 or id=="AUan")
        local tint=if hot then d.tip elseif lift>.17 or i%2==0 then d.edge else d.low
        local size=V(width*(.79+.52*lift),.084+.89*lift,length*(.62+.38*out+.31*lift))
        solid(p,wedge,hot and neon or matte,at,size,tint,if age<delay then 1 else .32-.26*lift)
    end
end
-- A pair of turning pen strokes breaks at an impact. Each visible summon
-- gets one rising thread. Rime already has four arcs at the catalog radius.
local function crest(j,age,duration,ribbon)
    if j.rime then return end
    if age>=duration or still() or input.TouchEnabled then ribbon.release(j) return end
    local t=age/duration
    local d=j.paint
    if j.source then
        for i,point in j.grounds do
            local sign=i%2==0 and 1 or -1
            local left=V(sign,0,.42*cos(i))
            local height=if j.inscription=="AUan" then 7.7 else 5.34
            local tip=point+up*(height*(1-(1-t)^2)+.49)+left*(.86+.32*sin(i))
            ribbon.scribeStroke(j,i,point,tip,up-left,left+up,2.3,.09,1.64*(1-t*t),
                d.edge,d.tip,.12+.88*t*t,9)
        end
        return
    end
    local fire=j.inscription=="ANfb"
    local point=j.grounds[1]
    local span=(fire and 5.45 or 4.87)*(1-(1-t)^3)
    for i=1,3 do
        local theta=i*2*pi/3+(j.yaw or 0)+t*(fire and 2.7 or .79)
        local forward=V(cos(theta),0,sin(theta))
        local side=V(-forward.Z,0,forward.X)
        local start=point+up*.2+forward*span*.81
        local height=if fire then 1.45+4.2*t else .47+1.7*sin(pi*t)
        local finish=point+up*height+side*span
        ribbon.scribeStroke(j,i,start,finish,side+up*.41,-forward+up*(fire and 1 or -.23),
            2.5,.055,(fire and 1.62 or 1.14)*(1-t*t),d.low,d.tip,.12+.88*t*t,9)
    end
end
local function strike(j,age,duration,ribbon,solid)
    if age<0 or age>duration+.12 then return false end
    if not j.grounds then
        if age>.19 then return false end
        fixPoints(j)
        if #j.grounds==0 then return false end
        burst(j)
    end
    if still() or input.TouchEnabled then detachBurst(j) end
    j.settleSeconds=if j.source then .74 elseif j.rime then .61 else .48
    settle(j,age,j.settleSeconds,solid)
    crest(j,age,duration,ribbon)
    j.impactTime=j.start+(j.source and j.beat or j.travel)
    j.solid=solid
    if age<duration then return true end
    j.cool=true
    return false
end
function Scribe.impact(j,age,ribbon,solid)
    if not j.shattering then ribbon.release(j) j.shattering=true end
    if j.rime then ribbon.rime(j,age/.53) end
    return strike(j,age,j.rime and .53 or .37,ribbon,solid)
end
function Scribe.invoke(j,age,weapon,ribbon,solid)
    local id=j.inscription
    local raising=id=="AUan" or id=="Arai"
    j.beat=j.beat or clamp((j.scribe.motionContactAt or j.start+.15)-j.start,.07,.15)
    local beat=j.beat
    if raising and j.rises and age>=beat then
        return strike(j,age,.37-beat,ribbon,solid)
    end
    -- No visible spawns means a caster flourish only. An untyped blink
    -- and nearby units cannot identify the locations of graves.
    if age>=.37 then return false end
    if j.pulse~=j.scribe.pulse then
        for _,p in j.parts do p.Transparency=1 end
        return true
    end
    local tip,kind=weapon.position(j.scribe)
    if not tip or kind~="staff" then return false end
    local d=j.paint
    local t=age/.37
    local k=if still() then .54 else t
    for i,p in j.parts do
        local side=i%2==0 and 1 or -1
        local angle=i*pi/3+(id=="AUan" and -1 or 1)*2.5*k
        local radius=if id=="Arai" then 1.54-.71*k elseif id=="ANfb" then 1.2+.71*k else 2.14-1.32*k
        local f=F(tip)*R(0,angle,0)*F(0,side*.28+1.7*k,-radius)
        local tilt=if id=="AUfn" then 1.17 elseif id=="Arai" then -.62 else .39
        solid(p,wedge,i%2==0 and neon or matte,f*R(tilt,.26,-.49),V(.34,.68,1.78),
            i%2==0 and d.edge or d.tip,.15+.85*t*t)
    end
    return true
end

-- No extra trace allocation. Keep at most two spent six-part jobs until
-- the very next request for space, including requests from other heroes.
local marks={}
function Scribe.yieldParts(needed,release)
    while needed>0 and #marks>0 do
        local oldest=table.remove(marks,1)
        release(oldest.parts)
        needed-=#oldest.parts
    end
end
function Scribe.reserve(spare,release)
    if #marks>0 then Scribe.yieldParts(6*#marks-spare,release) end
end
function Scribe.finish(j,release)
    detachBurst(j)
    if not j.cool or not present(j.scribe) then return false end
    if #marks>=2 then Scribe.yieldParts(6,release) end
    for _,p in j.parts do p.Name="Ulic inscription" end
    table.insert(marks,j)
    return true
end
function Scribe.fade(now,release)
    local cam=workspace.CurrentCamera
    for i=#marks,1,-1 do
        local mark=marks[i]
        local age=now-mark.impactTime
        local t=clamp((age-mark.settleSeconds)/mark.paint.life,0,1)
        local shown=false
        if cam and t<1 and present(mark.scribe) then
            if not mark.settled then
                settle(mark,age,mark.settleSeconds,mark.solid)
                mark.settled=age>=mark.settleSeconds
            end
            for k,p in mark.parts do
                local at=mark.grounds[(k-1)%#mark.grounds+1]
                local near=(cam.Focus.Position-at).Magnitude<87
                if not near then p.Transparency=1 elseif mark.settled then p.Transparency=.32+.68*t^.78 end
                shown=shown or near
            end
        end
        if not shown then
            release(mark.parts)
            table.remove(marks,i)
        end
    end
end
function Scribe.clear(release)
    actors={}
    Scribe.yieldParts(12,release)
end
return Scribe
