-- Wolf Binder. The only state lives on existing pooled jobs and visible actors.
-- Distances are studs, clocks are seconds and joint angles are radians.
local Wolf={}
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local bark,pine=rgb(69,40,35),rgb(13,68,69)
local copper,honey,ivory=rgb(215,84,26),rgb(255,181,55),rgb(255,244,187)
local jade,mist,moon,iris=rgb(108,243,132),rgb(86,238,216),rgb(144,193,255),rgb(201,114,255)
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
local function fraction(t) return math.clamp(t,0,1) end
local function smooth(t)
    t=fraction(t)
    return t*t*(3-2*t)
end
local function floorAt(point)
    return V(point.X,math.max(.38,Surface.height(point.X,point.Z) or 0)+.105,point.Z)
end

function Wolf.active(a)
    return a and (a.code=="EC14" or (a.code=="E002" and a.wolfOrigin))
        and a.wasHero and a.visualTier=="Legendary" and not a.stand and not a.retired
end

-- Frame substitutes the form code. Only the same visible hero record
-- authorizes the E002 treatment. A generic fist rig cannot opt in.
function Wolf.identify(a,heroes)
    a.wolfOrigin=false
    for _,hero in heroes or {} do
        if hero.uid==a.motionId and hero.t==a.artTeam and hero.code=="EC14" and hero.alive then
            a.wolfOrigin=true
            return
        end
    end
end

-- Keep the hip pivot and stance. The pole and glove are a single mesh.
-- Pose channels are load, release, follow-through and kick respectively.
function Wolf.torso(a,hand,w,d,t,q)
    local role=a.casting and a.castRole
    if role=="shift" then
        return -.47*w+.42*d+.15*t, .17*(w-t), .10*(w-d), 0
    elseif a.code=="E002" then
        return .21*w-.42*d-.25*t+.14*q,hand*(-.83*w+.74*d+1.04*t),hand*(.22*w-.22*d),hand*.12*(w-t)
    elseif role=="pack" then
        return -.32*w+.28*d+.15*t, .39*w-.15*d, -.24*w+.09*t, -.07*d
    elseif role=="wind" then
        return -.33*w+.24*d+.16*q, -.75*w+.54*d+.88*t, -.22*w+.31*d, -.12*w+.10*t
    elseif role=="pierce" then
        return .17*w-.42*d+.11*q, .59*w-.68*d-.41*t, .09*w-.13*d, .12*w-.11*d
    end
    return .25*w-.26*d+.18*q-.15*t, .74*w-.46*d-.72*t+.14*q, .17*w-.13*d, .11*w-.08*t
end
function Wolf.arms(a,w,d,t,q)
    local role=a.casting and a.castRole
    if role=="shift" then
        -- Fold the claws into the chest and throw them apart in a howl.
        return .98*w+1.62*d+.36*t,.98*w+1.62*d+.36*t,.67*w-.36*d,-.35*w+1.01*d,-.67*w+.36*d,.35*w-1.01*d
    elseif a.code=="E002" then
        return .61*w+.86*d+.46*t-.22*q,.69*w-.33*d+.38*t,-.85*w+.84*d+.99*t,1.06*w-.39*d,.44*w-.36*t,-.48*w-.72*d
    elseif role=="pack" then
        return -.52*w+.54*d+.24*t,.49*w+1.38*d+.88*t,-.2*w-.36*d,.32*w-.65*d,.24*w+.44*d,-1.03*d-.61*t
    elseif role=="wind" then
        return -.87*w+.46*d+.22*t,.26*w+1.87*d+.91*t,.25*w-.66*d-.32*t,-.39*w+.32*d,-.71*w+.36*t,-.76*w-.29*d
    elseif role=="pierce" then
        return .27*w-.94*d+.21*q-.52*t,1.23*w+1.57*d+.41*t,-.25*w-.61*d,.08*w+.23*d,.17*w-.61*d,-.25*w-.09*d
    end
    return .52*w-.82*d+.31*q-.39*t,1.29*w+.54*d+.76*t,-.24*w-.41*d-.52*t,.14*w+.29*d-.18*t,.32*w-.36*d,-.39*w-.87*d
end

local key=NumberSequenceKeypoint.new
local veil=NumberSequence.new({key(0,1),key(.18,.72),key(.45,.44),key(.76,.65),key(1,1)})
local coat=ColorSequence.new(copper,honey)
local frost=ColorSequence.new(pine,moon)
local sparks=ColorSequence.new(honey,ivory)
local bursts={
    pierce={ColorSequence.new(iris,ivory),5}, pack={ColorSequence.new(jade,honey),8},
    wind={ColorSequence.new(mist,ivory),6}, shift={ColorSequence.new(moon,ivory),10},
}
function Wolf.fit(j,a)
    local shifted=a.code=="E002"
    j.wolfPulse=nil
    j.sparks.Rate=9
    j.sparks.Brightness=1.55
    j.sparks.Speed=NumberRange.new(3,6)
    j.sparks.Color=shifted and frost or sparks
    for i,b in j.beams do
        b.Color=if i<=2 then (shifted and frost or coat) elseif i<=4 then ColorSequence.new(pine,shifted and moon or jade)
            elseif i<=6 then sparks else ColorSequence.new(shifted and moon or honey,ivory)
        b.Segments=10
        b.Brightness=if i<=4 then 1.48 else 1.86
        b.LightEmission=if i<=4 then .14 else .31
        if i==3 or i==4 then b.Transparency=veil end
    end
end

-- Two tall ear silhouettes behind the antlers, amber underfur on the
-- flanks and short inner tufts that climb out of phase. Keep the face open.
function Wolf.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local level=V(look.X,0,look.Z)
    j.p.CFrame=F(center+up*(h*.44))*(level.Magnitude>.01 and CFrame.lookAt(V(),level) or F())
    if j.lastFlame and (still or now-j.lastFlame<.041) then return end
    j.lastFlame=now
    local time=still and 0 or now
    local load=still and 0 or (a.wind or 0)
    local age=now-(a.motionContactAt or -10)
    local attack=still and 0 or sin(pi*fraction(age/.52))
    if j.sparks.Enabled and a.pulse and j.wolfPulse~=a.pulse and age>=0 and age<.16 then
        j.wolfPulse=a.pulse
        local burst=a.casting and bursts[a.castRole]
        j.sparks.Color=burst and burst[1] or (a.code=="E002" and frost or sparks)
        j.sparks:Emit(burst and burst[2] or 3)
    elseif age>.46 and j.wolfPulse then
        j.sparks.Color=a.code=="E002" and frost or sparks
        j.wolfPulse=nil
    end
    for i=1,count do
        local side=i%2==0 and 1 or -1
        local band=math.ceil(i*.5)
        local phase=j.phase+i*2.38+time*(3.8+band*.62)
        local curl=sin(phase)
        local cycle=still and .45 or (time*1.37+i*.43+j.phase)%1
        local x,y,z,tx,ty,bend,width
        if band==1 then
            x,y,z,tx,ty,bend,width=.18,-.41,.16,.31,.50,.43,.237
        elseif band==2 then
            x,y,z,tx,ty,bend,width=.19,-.37,-.18,.44,.73,.48,.344
        elseif band==3 then
            x,y,z,tx,ty,bend,width=.32,-.38+.68*cycle,.18,.41,-.12+.75*cycle,.16,.114*sin(pi*cycle)
        else
            x,y,z,tx,ty,bend,width=.27,-.31,.23,.32,.34,.33,.065
        end
        tx+=.044*curl+.105*attack-.08*load
        ty+=.067*cos(phase*.83)+.14*attack-.15*load
        j.nodes[2*i-1].CFrame=F(side*h*x,h*y,z*h)*R(0,0,pi/2-side*(.88+.11*curl))
        j.nodes[2*i].CFrame=F(side*h*tx,h*ty,z*h*.72)*R(0,0,pi/2-side*(.46-.32*curl))
        local b=j.beams[i]
        b.CurveSize0,b.CurveSize1=h*bend,h*bend*.63
        b.Width0,b.Width1=math.max(.001,h*width*(1+.26*attack)),.004*h
    end
end

-- Frame has no summoner ID. Require a new symmetric pair at the actual
-- Spells.group offsets. If they have already moved, draw only the call.
local function hounds(a,current,prior)
    if not prior then return end
    local origin=a.to.Position
    local pair={}
    local rankCode
    for _,v in current do
        if v.t~=a.artTeam or (v.code~="osw1" and v.code~="osw2" and v.code~="osw3") then continue end
        local offset=v.x-origin.X*16
        if math.abs(offset)~=75 or v.y~=-origin.Z*16 then continue end
        for _,old in prior do if old.uid==v.uid then return end end
        local side=offset/75
        if pair[side] or (rankCode and rankCode~=v.code) then return end
        rankCode=v.code
        pair[side]=floorAt(V(v.x/16,0,-v.y/16))
    end
    if pair[-1] and pair[1] then return pair end
end

function Wolf.cast(a,id,units,prior)
    if id=="AOsf" then a.wolfTracks=hounds(a,units,prior) end
end

-- Use only BattleArt's admitted traces. Preserve the 170 ms flight
-- window, including close or ambiguous launches on the generic path.
function Wolf.bind(j)
    local a=j.source and j.source.actor or j.shooter
    if not Wolf.active(a) then return end
    if j.source then
        local id=j.source.skill
        if a.typed~=id then return end
        if id=="AEme" and a.code=="E002" then
            j.wolf="shift"
        elseif a.code=="EC14" then
            if id=="AOsf" then j.wolf,j.pair="pack",a.wolfTracks
            elseif id=="AEmb" then j.wolf="pierce"
            elseif id=="ACcy" then j.wolf="wind" end
        end
    elseif a.code=="EC14" and j.travel>0 and j.rig=="staff" then
        if j.basic and not a.casting then j.wolf="fang"
        elseif a.typed=="AEmb" and j.key=="beam" then j.wolf="spike"
        elseif a.typed=="ACcy" and j.key=="bolt" then j.wolf="gust" end
    end
    if not j.wolf then return end
    j.wolfActor,j.wolfPulse=a,a.pulse
    j.launch=a.to.Position
    j.ground=floorAt(j.source and j.launch or j.b)
    j.direction=a.to.Rotation
    if not j.source then j.direction=R(0,j.yaw,0) end
end

local function tip(a)
    local rig=a.legs
    local arm=rig and rig.arms and rig.arms[-1]
    if arm and arm.group.Parent and rig.staffTip then return (arm.group:GetPivot()*rig.staffTip).Position end
    return a.now.Position+up*3
end
local function shard(p,frame,size,color,alpha,dark)
    p.Shape=Enum.PartType.Wedge
    p.Material=if dark then Enum.Material.Slate else Enum.Material.Neon
    p.Size,p.CFrame,p.Color,p.Transparency=size,frame,color,fraction(alpha)
end
local function arc(j,index,a,b,u,v,curve,width,tail,color,light,alpha)
    if (a-b).Magnitude<.005 or u.Magnitude<.005 or v.Magnitude<.005 then
        if j.lines and j.lines[index] then j.lines[index].beam.Enabled=false end
        return
    end
    Ribbon.wolfLine(j,index,a,b,u,v,curve,width,tail,color,light,alpha,9)
end
local function align(point,delta)
    return CFrame.lookAt(point,point+delta,math.abs(delta.Unit.Y)>.97 and V(1,0,0) or up)
end
local function flight(j,age,calm)
    local a=j.wolfActor
    local t=fraction(age/j.travel)
    local spike=j.wolf=="spike"
    local gust=j.wolf=="gust"
    local color=if spike then iris elseif gust then mist else honey
    -- Track the posed staff through the first two 30 Hz samples, then
    -- commit the origin. Never drag the endpoint with the caster.
    if t<=.41 and a.pulse==j.wolfPulse and not calm then
        local socket=tip(a)
        if (socket-j.launch).Magnitude<15 and (socket-j.b).Magnitude>.2 then j.a=socket end
    end
    local delta=j.b-j.a
    local progress=if calm then t else smooth((t-.30)/.70)
    local lift=if calm or spike then 0 elseif gust then 2.35 else 1.33
    local head=j.a+delta*progress+up*(4*lift*progress*(1-progress))
    local axis=align(head,delta)
    local scale=if calm then .6 else .56+.56*smooth(t/.34)
    -- Two hooked canines around a dark polished spine. Spell traces
    -- separate into a needle or a rotating pair of swept vanes.
    for i,p in j.parts do
        local side=i%2==0 and 1 or -1
        local band=math.ceil(i/2)
        local angle=if gust and not calm then t*5.2 else 0
        local open=if spike then .27 elseif gust then .82 else .53
        local radius=if band==1 then .14 else open*(band-1)
        local length=if band==1 then (spike and 4.1 or 2.65) else 2.06-.21*band
        local f=axis*R(0,0,angle)*F(side*radius*scale,(band-2)*.3*scale,(band-1)*.54*scale)
        shard(p,f*R(-.18,side*(band==1 and .08 or .39),side*1.57),
            V(.31,band==1 and .59 or .39,length)*scale,if band==1 then pine elseif band==2 then color else ivory,.11,band==1)
    end
    if calm then return end
    local right=axis.RightVector
    local from=if a.pulse==j.wolfPulse then tip(a) else j.a
    for side=-1,1,2 do
        local curl=right*side*(if gust then 1.2 else .57)
        local tail=from+curl*.52
        local chord=head-tail
        arc(j,side+2,tail,head,chord+curl*6,chord-curl*6,math.min(6,chord.Magnitude*.47),
            .08,if spike then .49 else .68,if gust then pine else copper,color,.22)
    end
end

-- Each staff hit stamps three tapering cuts into the supplied endpoint.
-- The displaced chips crest once. Only the fixed inlays survive the burst.
local function fang(j,elapsed,calm)
    if elapsed>=1.72 then return false end
    local f=F(j.ground)*j.direction*R(0,-.32,0)
    local t=fraction(elapsed/.38)
    local rise=calm and 0 or sin(pi*t)
    local cool=fraction(elapsed/1.72)
    for i=1,3 do
        local side=i-2
        local axis=f*F(side*1.38,0,0)*R(0,-side*.14,0)
        local length=(i==2 and 6.85 or 5.18)*(calm and 1 or .52+.48*smooth(t*2))
        shard(j.parts[i],axis*R(0,0,pi/2),V(.10,.81,length),bark,.24+.76*cool,true)
        shard(j.parts[i+3],axis*F(0,.081+.97*rise,-.12)*R(.55*rise,0,pi/2),
            V(.072+.41*rise,.38+.26*rise,length*.91),i==2 and ivory or honey,.09+.91*cool^.59)
        if not calm and t<1 then
            local start=(axis*F(0,.09,2.18)).Position
            local finish=(axis*F(side*.5,.1+4.1*rise,-3.35)).Position
            local flare=axis.RightVector*side
            arc(j,i,start,finish,flare+axis.LookVector,up-flare,3.14,.92,.035,honey,ivory,.06+.94*t*t)
        end
    end
    if t>=1 then Ribbon.release(j) end
    return true
end
local function channel(j,age,calm)
    local wind=j.wolf=="wind"
    local t=fraction(age/(wind and .57 or .38))
    if t>=1 then return false end
    local a=j.wolfActor
    local base=F(tip(a))*a.now.Rotation
    local spin=if calm then 0 elseif wind then 4.71*t else .65*t
    for i,p in j.parts do
        local orbit=base*R(wind and 0 or pi/2,i*pi/3+spin,0)
        local r=if calm then .8 elseif wind then .46+1.38*t else 1.75-1.41*smooth(t*2.4)
        local height=if wind and not calm then t*2.4-1.15 else 0
        shard(p,orbit*F(0,height,-r)*R(wind and .6 or -.24,.31,.72),
            V(.19,.39,1.34-.61*t),i%2==0 and ivory or (wind and mist or iris),.12+.88*t*t)
    end
    return true
end

local function call(j,age,calm)
    local shift=j.wolf=="shift"
    local t=fraction(age/(shift and .86 or .66))
    local life=if shift then 2.36 elseif j.pair then 1.95 else .66
    if age>=life then return false end
    local opening=calm and 1 or smooth((age-.035)/.19)
    local point=j.ground
    local f=F(point)*j.direction
    local cool=smooth((age-.27)/(life-.27))
    for side=-1,1,2 do
        local index=side==1 and 3 or 0
        local endPoint=if j.pair then j.pair[side] else (f*F(side*(shift and 3.24 or 2.6),0,0)).Position
        local dest=F(endPoint)*j.direction
        local color=if shift then moon elseif side<0 then jade else honey
        -- Keep the summoning wisps at the caster if no pair was witnessed.
        if not j.pair and not shift then dest=F(j.wolfActor.now.Position)*j.direction*F(side*2.6,0,0) end
        for i=1,3 do
            local s=i-2
            local lift=if calm then 0 else sin(pi*fraction((age-.036*i)/.52))
            local high=if shift then 2.7 elseif j.pair then 1.32 else 2.25
            local frame=dest*F(s*.63,.09+lift*high,math.abs(s)*.53)*R(.83*lift,s*.14,pi/2+side*lift*.5)
            local size=V(.09+.41*lift,.64+.22*lift,(s==0 and 2.91 or 1.86)+lift)
            if shift then
                frame=f*R(0,side*(.41+.59*(i-1)),0)*F(0,.08+lift*high,-3.7)*R(.96*lift,side*1.16,pi/2)
                size=V(.12+.71*lift,.98,2.31)
            end
            shard(j.parts[index+i],frame,size,i==2 and color or pine,1-opening*(1-cool)*.84,i~=2)
        end
        if not calm and t<1 then
            local first=if shift then (f*F(side*3.4,.38,0)).Position else tip(j.wolfActor)
            if not shift then
                if t<.27 then j.wolfTip=first else first=j.wolfTip or first end
            end
            local crown=if shift then point+up*(6.5+4*t)+f.RightVector*side*1.9 else dest.Position+up*.14
            local outward=f.RightVector*side
            local tangent=if shift then up+outward*1.46 else outward+up*.32
            local exit=if shift then up-outward*1.38 else -up+outward*.28
            local width=if shift then 1.89 else 1.04
            arc(j,side+2,first,crown,tangent,exit,shift and 6 or 4,width,.04,color,ivory,.18+.82*t*t)
            arc(j,side+3,first,crown,tangent,exit,shift and 6.7 or 4.7,width*.25,.02,ivory,color,.13+.87*t)
        end
    end
    if t>=1 then Ribbon.release(j) end
    return true
end

-- At the actual destination, a vertical spiral carries wind seeds up.
-- Mind Spike snaps six inward needles out into falling crystal splinters.
local function splinters(j,elapsed,calm)
    local wind=j.wolf=="gust"
    local t=fraction(elapsed/(wind and .73 or .45))
    if t>=1 then return false end
    local f=F(j.ground)*j.direction
    local spin=if calm then 0 elseif wind then t*6.4 else .39*t
    local lift=if calm then 1 elseif wind then 7.4*t else 3.05+1.6*sin(pi*t)-2.75*t*t
    for i,p in j.parts do
        local axis=f*R(0,i*pi/3+spin,0)
        local radius=if calm then 1.26 elseif wind then 2.31+1.48*t else .66+3.61*t
        local y=lift+((i-1)%3)*.61
        local frame=axis*F(0,y,-radius)*R(if wind then .7 else .55-1.64*t,if wind then 1.43 else 0,.76)
        shard(p,frame,V(.27,.64,2.11-1.16*t),i%2==0 and ivory or (wind and mist or iris),.06+.94*t*t)
        if not calm and i<=3 then
            local start=(axis*F(0,.12,-1.36)).Position
            local finish=frame.Position
            local right=axis.RightVector
            arc(j,i,start,finish,if wind then right+up*.34 else up,
                if wind then -right+up*.52 else axis.LookVector,if wind then 4 else 1.63,
                .76,.08,if wind then mist else iris,ivory,.2+.8*t)
        end
    end
    return true
end

function Wolf.draw(j,age)
    local a=j.wolfActor
    if not Wolf.active(a) or not a.m.Parent or (j.wolfPulse and not a.pulse) then return false end
    local camera=workspace.CurrentCamera
    if not camera or (camera.Focus.Position-j.ground).Magnitude>90 then return false end
    local calm=quiet() or input.TouchEnabled
    if calm and j.lines then Ribbon.release(j) end
    if j.source then
        if j.wolf=="pack" or j.wolf=="shift" then return call(j,age,calm) end
        return a.pulse==j.wolfPulse and channel(j,age,calm)
    end
    if age<j.travel then
        flight(j,age,calm)
        return true
    end
    if not j.landed then
        if age-j.travel>.19 then return false end
        j.landed=true
        Ribbon.release(j)
    end
    if j.wolf=="fang" then return fang(j,age-j.travel,calm) end
    return splinters(j,age-j.travel,calm)
end

-- Reuse ContactArt's two layers per witnessed GroundSignals receipt.
-- The dark cut stays on its original base even as the actors move away.
function Wolf.receipt(a,kind)
    if not Wolf.active(a) then return false end
    if a.code=="E002" then return kind=="claws" end
    return kind=="beam" or kind=="control"
end
function Wolf.scar(j,age)
    local claws=j.ground=="claws"
    local wind=j.ground=="control"
    local calm=j.still or input.TouchEnabled or quiet()
    local seconds=age*j.life
    local t=fraction(seconds/.41)
    local rise=if calm or j.dark then 0 else sin(pi*t)
    local reach=if calm then 1 else .51+.49*smooth(t*2.1)
    local simple=j.wolfSimple
    local lane=j.index-(simple and 1.5 or 2.5)
    local f=F(j.base)*R(0,j.yaw,0)
    local length=if claws then 6.21-.68*math.abs(lane) elseif wind then 4.16 else 4.63
    local color=if claws then honey elseif wind then mist else iris
    if claws then
        f*=F(lane*1.08,0,0)*R(0,-lane*.12,0)
    else
        f*=R(0,j.index*(simple and pi or pi/2)+.51,0)*F(0,0,wind and -2.44 or -2.03)*R(0,wind and 1.18 or .13,0)
    end
    local height=if j.dark then 0 else .079+rise*(if claws then 1.47 elseif wind then .38 else .88)
    local width=if j.dark then .86 else .46
    local frame=f*F(0,height,0)*R(rise*.62,0,pi/2)
    local alpha=if j.dark then .31+.69*age else .082+.918*age^.64
    shard(j.p,frame,V(.096+.48*rise,width,length*reach),if j.dark then pine else color,alpha,j.dark)
    if claws and not calm and not j.dark and t<1 then
        arc(j,1,(f*F(0,3.7*(1-t),2.36)).Position,(f*F(0,.21,-2.22)).Position,
            f.LookVector-up,f.LookVector,2.16,.68,.025,moon,ivory,.14+.86*t)
    elseif j.lines then Ribbon.release(j) end
end
return Wolf
