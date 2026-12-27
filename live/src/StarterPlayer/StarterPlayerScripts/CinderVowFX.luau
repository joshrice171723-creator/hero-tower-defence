-- HC10 only. Posed sockets and accepted effects drive presentation.
-- No simulation callbacks, independent render loop or target selection.
local Cinder={}
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local up=V(0,1,0)
local clamp,sin,pi=math.clamp,math.sin,math.pi
local coal,red,orange=rgb(64,26,31),rgb(196,38,30),rgb(255,102,19)
local gold,cream=rgb(255,184,43),rgb(255,239,166)
local plume=ColorSequence.new(red,orange)
local feather=ColorSequence.new(orange,gold)
local core=ColorSequence.new(gold,cream)
local spark=ColorSequence.new(cream,orange)
local mantleRadius=Book.AEim.stats[1].area/16
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end

function Cinder.active(a)
    return a and a.code=="HC10" and a.visualTier=="Legendary" and a.wasHero
        and not a.stand and not a.retired
end

-- Return hip pitch, yaw, roll and shift. Keep the original foot anchors.
function Cinder.chest(role,wind,drive,follow,kick)
    if role=="fire" then
        return -.22*wind+.13*drive-.08*follow,.32*wind-.14*drive,
            -.08*wind+.09*drive,0
    elseif role=="rift" then
        return .24*wind-.37*drive-.2*follow+.11*kick,.36*wind-.58*drive-.36*follow,
            .18*wind-.09*drive,-.06*wind+.056*drive
    end
    return .13*wind-.26*drive-.18*follow+.115*kick,.62*wind-.79*drive-1.04*follow+.12*kick,
        .15*wind-.04*drive-.31*follow,.062*wind-.046*follow
end

-- Pitch, sweep and arc in UnitMotion's left-hand convention, then offhand.
function Cinder.arms(role,wind,drive,follow,kick)
    if role=="fire" then
        -- Cross the guard, then flare both hands out to open the mantle.
        return -.35*wind+.26*drive,.68*wind-.35*drive,-.46*wind+.61*drive+.35*follow,
            1.28*wind+.69*drive+.3*follow,.42*wind-.48*drive,.48*wind-1.13*drive-.62*follow
    elseif role=="rift" then
        -- Vertical chop with the free arm braced behind the shoulder.
        return .6*wind-1.03*drive-.66*follow+.21*kick,-.14*wind+.64*drive+.52*follow,
            .34*wind-.21*drive-.18*follow,.99*wind-.57*drive+.36*follow,
            .21*wind-.58*drive,-.56*wind-.86*drive-.36*follow
    end
    return .14*wind-.75*drive-.44*follow+.22*kick,-.63*wind+.54*drive+1.2*follow,
        .62*wind-.24*drive-.58*follow,1.05*wind-.4*drive+.37*follow,
        .28*wind-.54*drive,-.62*wind-.24*drive-.9*follow
end

-- Use the existing body pool. Keep HC10's Trail separate from the Udre
-- Trail so swapping a mantle slot can never carry its color to another rig.
function Cinder.detach(j)
    local trail=j.cinderTrail
    if trail then
        trail.Enabled=false
        trail:Clear()
        trail.Attachment0,trail.Attachment1=nil,nil
    end
    j.cinder,j.cinderCenter,j.cinderEvent,j.cinderStep=nil,nil,nil,nil
end
function Cinder.fit(j,a)
    j.cinder=true
    j.sparks.Color=spark
    j.sparks.Acceleration=up*10
    j.sparks.Brightness=1.7
    j.sparks.Speed=NumberRange.new(3,6)
    for i,b in j.beams do
        b.Color=if i<=2 then plume elseif i<=4 then feather elseif i<=6 then core else spark
        b.LightEmission=if i<=2 then .07 else .23
        b.Brightness=if i<=2 then 1.16 else 1.68
        b.Segments=10
    end
    local arm=a.legs and a.legs.arms and a.legs.arms[-1]
    if input.TouchEnabled or not arm then return end
    local tip=arm.group:FindFirstChild("BladeTip",true)
    local grip=arm.group:FindFirstChild("Grip",true)
    if not (tip and grip and tip:IsA("Attachment") and grip:IsA("Attachment")) then return end
    if not j.cinderTrail then
        local trail=Instance.new("Trail")
        trail.Enabled=false
        trail.Lifetime=.128
        trail.MinLength=.07
        trail.MaxLength=14
        trail.Color=spark
        trail.LightInfluence=0
        trail.LightEmission=.22
        trail.WidthScale=NumberSequence.new(.85,.035)
        trail.Transparency=NumberSequence.new(.24,1)
        trail.Parent=j.p
        j.cinderTrail=trail
    end
    j.cinderTrail.Attachment0,j.cinderTrail.Attachment1=grip,tip
end

-- Quick March requires the visible allied source tag. Bit 16 alone cannot
-- establish Ember Mantle. Only the owner has a continuous burn flag.
function Cinder.status(a,tags,owner)
    a.cinderMarch=tags and tags.AOae
    a.cinderOwner=owner and true or false
    a.cinderBurn=owner and owner.burn==true
end

local function pennant(j,i,start,finish,tilt,bend,width)
    local side=i%2==0 and 1 or -1
    j.nodes[2*i-1].CFrame=F(start)*R(0,0,pi*.5-side*tilt)
    j.nodes[2*i].CFrame=F(finish)*R(0,0,pi*.5+side*(.49+.45*tilt))
    local beam=j.beams[i]
    beam.CurveSize0,beam.CurveSize1=bend,bend*.66
    beam.Width0,beam.Width1=width,.026
end

function Cinder.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local flat=V(view.LookVector.X,0,view.LookVector.Z)
    local face=flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F()
    j.p.CFrame=F(center+up*(.45*h))*face
    local jumped=j.cinderCenter and (center-j.cinderCenter).Magnitude>12
    j.cinderCenter=center
    local trail=j.cinderTrail
    if trail and trail.Attachment1 then
        local swing=a.pulse and a.motionContactAt and now>=a.pulse and now<a.motionContactAt+.09
            and (not a.casting or a.castRole=="rift")
        trail.Enabled=not still and not jumped and count==8 and swing==true
        if still or jumped or count<8 then trail:Clear() end
    end
    if jumped then j.sparks:Clear() end
    if j.lastFlame and now-j.lastFlame<.032 then return end
    j.lastFlame=now
    local clock=still and 0 or now
    local wind=still and 0 or a.wind or 0
    local drive=still and 0 or a.drive or 0
    local burst=still and 0 or clamp(1-(now-(a.cinderImpact or -1))/.46,0,1)
    local fire=a.cinderBurn or (not a.cinderOwner and a.casting and a.castRole=="fire" and drive>.1)
    local heat=fire and 1 or 0
    local march=a.cinderMarch
    local stride=march and not still and (a.weight or 0) or 0
    j.sparks.Rate=if fire then 18 elseif march then 12 else 9
    if j.sparks.Enabled and not still then
        if a.pulse and a.motionContactAt and (a.castRole~="fire" or fire) and now>=a.motionContactAt and now-a.motionContactAt<.11 and j.cinderEvent~=a.pulse then
            j.cinderEvent=a.pulse
            j.sparks:Emit(if a.castRole=="fire" then 7 elseif a.castRole=="rift" then 4 else 2)
        end
        local step=math.floor((a.cycle or 0)*2)
        if stride>.45 and step~=j.cinderStep then j.sparks:Emit(2) end
        j.cinderStep=step
    end
    -- Claret outer vanes, a faster gold filament and detached rising tips.
    -- Leave a clear channel through the face from either camera heading.
    for i=1,count do
        local side=i%2==0 and 1 or -1
        local rank=math.ceil(i/2)
        local phase=clock*(4.7+rank*.85)+i*1.63+j.phase
        local curl=sin(phase+.48*sin(phase*1.36))
        local lift=sin(phase*.76)
        local fan=1-.18*wind+.21*burst+.16*heat+.11*drive
        if rank<=2 then
            local outside=rank==1
            local base=V(side*(outside and .19 or .17),-.405,outside and -.08 or .23)
            local tipX=(outside and .43 or .326)+.058*curl
            local tipY=(outside and .64 or .45)+.093*lift+.14*heat+.12*burst-.11*wind
            local width=(outside and .242 or .145)*(1+.12*curl+.26*heat)
            pennant(j,i,base*h,V(side*tipX*fan,tipY,outside and -.1 or .09)*h,
                (outside and .91 or .56)+.2*lift,(outside and .44 or .32)*h,width*h)
        elseif rank==4 and march then
            -- Paired boot spurs trail the actual stride, with no world tracks.
            local beat=still and .5 or .5+.5*sin(2*pi*(a.cycle or 0)+i*pi)
            local start=(a.now*F(side*h*.115,.89,0)).Position
            local tip=(a.now*F(side*h*.27,1.76+beat*.83,h*(.14+.37*stride))).Position
            local frame=j.p.CFrame
            pennant(j,i,frame:PointToObjectSpace(start),frame:PointToObjectSpace(tip),
                1.18,.98,h*(.071+.05*stride))
        else
            local q=still and .44 or (clock*(rank==3 and 1.56 or 1.14)+j.phase+.37*i)%1
            local x=(rank==3 and .21 or .32)+.095*q
            local y=-.375+.69*q
            local top=V(side*(x+.086+.061*curl)*fan,y+.26+.19*heat+.052*lift,.18)
            pennant(j,i,V(side*x,y,.26)*h,top*h,.74+.22*curl,.17*h,
                h*(.077+.033*heat)*sin(pi*q))
        end
    end
end

-- Three shared burst hosts per client. Return the attachment with its
-- owning trace or contact slot, including cancellation and early eviction.
local bursts={}
function Cinder.release(j)
    local host=j.cinderBurst
    if not host then return end
    host.emitter:Clear()
    host.node.Parent=nil
    j.cinderBurst=nil
end
local function scatter(j,point,color,count,speed)
    if input.TouchEnabled or quiet() or j.cinderBurst then return end
    for i=1,3 do
        local host=bursts[i]
        if not host then
            local node=Instance.new("Attachment")
            node.Name="Vow sparks"
            local emitter=Instance.new("ParticleEmitter")
            emitter.Enabled=false
            emitter.Rate=0
            emitter.Lifetime=NumberRange.new(.16,.31)
            emitter.Drag=2
            emitter.Size=NumberSequence.new(.55,.045)
            emitter.LightEmission=.24
            emitter.Brightness=1.54
            emitter.Acceleration=-up*18
            emitter.SpreadAngle=Vector2.new(62,62)
            emitter.Parent=node
            host={node=node,emitter=emitter}
            bursts[i]=host
        end
        if host.node.Parent then continue end
        host.node.Parent=j.p or j.parts[1]
        host.node.WorldCFrame=F(point)
        host.emitter.Color=color
        host.emitter.Speed=NumberRange.new(speed*.5,speed)
        host.emitter:Emit(count)
        j.cinderBurst=host
        break
    end
end

function Cinder.cut(j,line,v,w,t0,t1,length,scale,fade)
    local bend=math.min(6.1,.51*length)
    local width=math.min(2.42,2.21*scale)
    local start,finish=j.first,j.edge
    -- The narrow hot edge and two offset feathers stop on the tracked sword.
    line(j,1,start,finish,t0,t1,bend,.08,width,red,orange,.16+.84*fade^2,12)
    line(j,2,start+v.Unit*.1,finish,t0,t1,bend+.12,.04,.34*width,gold,cream,.08+.92*fade,12)
    if not input.TouchEnabled then
        line(j,3,start-v.Unit*.86,finish-w.Unit*1.33,t0,t1,bend*.84,.04,.45*width,
            coal,red,.22+.78*fade,10)
    end
    return true
end

local function wedge(p,frame,size,color,alpha,stone)
    p.Shape=Enum.PartType.Wedge
    p.Material=stone and Enum.Material.Slate or Enum.Material.Neon
    p.Size,p.CFrame,p.Color=size,frame,color
    p.Transparency=clamp(alpha,0,1)
end

-- Four short fault branches share the existing melee receipt's eight slots.
-- Each hot edge stays fixed as its dark lip lifts and settles back into snow.
local branch={.37,2.66,3.63,5.36}
function Cinder.scar(j,age,parent)
    local seconds=age*j.life
    local still=j.still or quiet()
    local launch=still and 1 or clamp((seconds-(j.index-1)*.018)/.145,0,1)
    local length=(j.index%2==1 and 4.3 or 3.14)*(.19+.81*(1-(1-launch)^3))
    local yaw=branch[j.index]
    local frame=F(j.base)*R(0,j.yaw+yaw,0)
    local p=j.p
    if j.dark then
        local lift=still and 0 or sin(pi*age^.68)
        wedge(p,frame*F(.17,.41*lift,-length*.51)*R(.32*lift,0,.09),
            V(.91,.13+1.64*lift,length),coal,.08+.92*age^2,true)
    else
        local flash=still and 0 or clamp(1-seconds/.44,0,1)
        local color=if seconds<.19 then cream elseif seconds<.63 then orange else red
        wedge(p,frame*F(-.18,.09,-length*.5)*R(0,0,pi/2),
            V(.11,.34+.6*flash,length),color,.09+.91*age^1.3)
    end
    p.Parent=parent
    if not still and not j.dark and j.index==1 and seconds<.08 then
        scatter(j,j.base+up*.3,spark,10,17)
    end
end

-- Six caster pieces. AEim opens like a brazier to the actual mantle
-- radius. AOsh gathers at BladeTip, then points down the caster's guard.
function Cinder.invoke(j,t,tip)
    local actor=j.source.actor
    local fire=j.source.skill=="AEim"
    if fire and actor.cinderOwner and not actor.cinderBurn then return false end
    local still=quiet()
    local k=still and .66 or t
    local open=clamp((k-.34)/.66,0,1)
    local center=actor.now
    local socket=tip or center.Position+up*4
    for i,p in j.parts do
        local frame,size
        if fire then
            local radius=1.72+(mantleRadius-1.72)*(1-(1-open)^3)
            local lift=sin(pi*open)
            frame=center*R(0,i*pi/3+1.34*k,0)*F(0,1.28+lift*1.35,-radius)*R(-.4-.41*open,.12,.43)
            size=V(.43,2.32+lift*1.86,1.13)
        else
            local radius=.32+1.73*(1-clamp(k/.36,0,1))+1.75*open
            frame=F(socket)*center.Rotation*R(0,0,i*pi/3-1.55*k)*F(0,radius,-open*1.23)*R(.64-1.19*open,0,.2)
            size=V(.32,.61,1.6+1.81*open)
        end
        wedge(p,frame,size,i%2==0 and (fire and orange or gold) or (fire and red or cream),.08+.92*t^2)
    end
    if not still and t>=.34 and t<.58 then scatter(j,fire and center.Position+up or socket,fire and feather or core,7,12) end
    return true
end

-- Only the existing owner death/return proof can create these jobs.
-- Fold the paired feathers into a coal. Open them from the RETURN site.
function Cinder.dawn(j,t,opening)
    if not j.fixed then j.fixed=j.source.actor.now end
    local frame=j.fixed
    local progress=if quiet() then .64 elseif opening then 1-(1-t)^3 else (1-t)^2
    for i,p in j.parts do
        local row,side=math.ceil(i/2),i%2==0 and 1 or -1
        local reach=(2.62+row*.97)*progress
        local high=.54+(9.32-1.75*row)*progress
        local axis=frame*F(side*(.54+reach),high,.58*row)*R(.13,0,side*(.27-1.13*progress))*R(0,pi/2,0)
        wedge(p,axis,V(.44,1.25+3.29*progress,.78+progress),row==1 and cream or row==2 and gold or red,
            .12+.88*t^3)
    end
    if t<.14 then scatter(j,frame.Position+up*.45,opening and core or plume,opening and 14 or 7,opening and 21 or 9) end
    return true
end

-- AOsh always sends its complete segment, even through an empty lane.
-- Show the front and its passing wake. Do not infer victims or damage.
local offsets={0,-.93,.64,-1.33,.82,-.41,0}
local function cachePath(j)
    local path=j.b-j.a
    local side=up:Cross(path).Unit
    local nodes={}
    for i,x in offsets do
        local point=j.a+path*((i-1)/6)+side*x
        nodes[i]=V(point.X,math.max(.38,Surface.height(point.X,point.Z) or 0)+.11,point.Z)
    end
    j.cinderNodes=nodes
end
function Cinder.rift(j,age,line,release)
    local actor=j.shooter
    if not Cinder.active(actor) or not actor.m.Parent or age>=j.travel+2.6 then return false end
    local camera=workspace.CurrentCamera
    if not camera or (camera.Focus.Position-j.a).Magnitude>100 then return false end
    if not j.cinderNodes then cachePath(j) end
    local path=j.b-j.a
    local side=up:Cross(path).Unit
    local still=quiet()
    local phase=clamp(age/j.travel,0,1)
    local elapsed=age-j.travel
    local front=if still then 1 else clamp((phase-.24)/.76,0,1)
    local at=j.a+path*front
    local radius=j.corridor.area/16
    local mobile=input.TouchEnabled
    if still and elapsed<0 then
        if j.lines then release(j) end
        for _,p in j.parts do p.Transparency=1 end
        return true
    end
    for i,p in j.parts do
        local start,finish=j.cinderNodes[i],j.cinderNodes[i+1]
        local lag=elapsed-(i-1)*.039
        if not still and elapsed<0 then
            local sign=i%2==0 and 1 or -1
            local row=math.ceil(i/2)
            local f=CFrame.lookAt(at,at+path)*F(sign*(row-.45)*radius/3,.78*sin(i+phase*5),.66*row)
            wedge(p,f*R(.51,sign*.34,0),V(.67,1.18,3.82),row==1 and cream or orange,.1+.28*phase)
        else
            local length=(finish-start).Magnitude
            local f=CFrame.lookAt((start+finish)*.5,finish)
            local lift=still and 0 or sin(pi*clamp(lag/.64,0,1)^.62)
            local alpha=clamp(elapsed/2.6,0,1)
            local sign=i%2==0 and -1 or 1
            local raised=lift>.025
            local color=if raised then coal elseif lag<.92 then orange else red
            local roll=sign*(.16+.24*lift)
            local height=(1.52+.47*sin(i*2.17))*lift
            wedge(p,f*F(sign*.46*lift,.37*height,0)*R(0,0,roll),
                V(.48+1.06*lift,.15+height,length+.12),color,.12+.88*alpha^1.15,raised)
        end
    end
    if elapsed>=0 and elapsed<.1 and not still then scatter(j,j.cinderNodes[7],spark,12,19) end
    if elapsed>=.84 or still then
        if j.lines or j.cinderBurst then release(j) end
        return true
    end
    -- Three fractured ember veins connect the dark, lifting lips. The
    -- line pool can deny any vein, leaving the six self-contained parts.
    if elapsed>=0 and not mobile then
        for i=1,3 do
            local n=i*2
            local a,b,c=j.cinderNodes[n-1],j.cinderNodes[n],j.cinderNodes[n+1]
            local offset=up*.31+side*(i%2==0 and .79 or -.79)
            local t=clamp(elapsed/.84,0,1)
            line(j,4+i,a+offset,c+offset,b-a,c-b,6.4,
                .73-.41*t,.35,orange,cream,.09+.91*t^3,8)
        end
    end
    if elapsed>=.37 then
        if j.lines then
            for i=1,4 do if j.lines[i] then j.lines[i].beam.Enabled=false end end
        end
        return true
    end
    -- Move the holder first. The existing pool stores world-space endpoints.
    local fade=clamp(elapsed/.37,0,1)
    local forward=path.Unit
    local ridge=at+up*(1.8-3.41*fade)
    for i=1,2 do
        local wing=side*(i==1 and -1 or 1)
        local endPoint=at+wing*radius-forward*2.2-up*(1+fade)
        local edge=wing-forward*.5-up*.8
        line(j,i,ridge,endPoint,wing+up*.31,edge,3.36,2.1*(1-fade)+.05,.045,
            gold,red,.13+.87*fade,11)
        if not mobile then
            line(j,i+2,ridge+up*.17,endPoint+up*.29,wing+up*.35,edge,3.61,
                .66*(1-fade)+.04,.02,cream,orange,.08+.92*fade,11)
        end
    end
    return true
end
return Cinder
