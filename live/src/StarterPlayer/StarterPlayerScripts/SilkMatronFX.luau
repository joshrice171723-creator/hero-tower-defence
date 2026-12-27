-- Silk Matron • UC28 only. The owner supplies the job, six parts and clock.
-- The only long-lived objects here are immutable palette values and the
-- receipt list for the current snapshot. No connections or delayed work.
local Silk={}
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Weapon=require(script.Parent:WaitForChild("WeaponFX"))
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos,clamp=math.pi,math.sin,math.cos,math.clamp
local up=V(0,1,0)
local ink,plum,iris=rgb(39,17,65),rgb(100,35,153),rgb(170,65,242)
local rose,silk=rgb(253,108,193),rgb(255,219,242)
local jade,frost,ember,apricot=rgb(64,233,192),rgb(103,214,255),rgb(255,76,54),rgb(255,197,93)
local tint={web=jade,storm=frost,fire=apricot,gale=rose,spindle=silk}
local roles={ANdp="web",AHbz="storm",ANfb="fire",AUcs="gale"}
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Silk.active(a)
    return a and a.code=="UC28" and a.visualTier=="Legendary" and a.wasHero
        and not a.stand and not a.retired and a.m and a.m.Parent~=nil
end

-- Shoulders rotate the authored glove and staff as one rigid piece.
-- Lift a portal, rake down the ice, stab with the staff, or sweep cross-body.
function Silk.pose(a,w,d,t,q)
    local role=a.casting and a.castRole
    if role=="web" then
        return -.16*w+.14*d,.32*w-.38*d,-.10*w+.09*d,
            -.62*w+.31*d+.17*t,.41*w+1.85*d+.96*t,-.41*w+.14*d,.58*w+.42*d,.27*w-.76*d,-1.11*d-.58*t
    elseif role=="storm" then
        return .17*w-.23*d+.09*q,-.24*w+.19*d,.13*w-.09*t,
            .37*w-.62*d+.26*q,2.26*w+.54*d+.74*t,.22*w-.14*d,.34*w+.10*d,-.73*w+.19*d,-.25*w-1.13*d
    elseif role=="fire" then
        return .14*w-.28*d+.14*q,.51*w-.45*d+.15*q,.19*w-.06*d,
            .48*w-.94*d+.38*q-.31*t,1.34*w+.46*d-.32*t,-.38*w+.52*d,.14*w-.18*d,.15*w-.72*d,-.84*w-.47*d
    elseif role=="gale" then
        return .09*w-.14*d-.08*t,.81*w-.72*d-1.02*t,.18*w-.17*d-.19*t,
            .19*w-.73*d-.53*t,1.16*w+1.41*d+.44*t,-.65*w+.62*d+1.04*t,.22*w+.24*d-.36*t,.41*w-.32*d,-.82*w-.54*d-.44*t
    end
    -- Draw the spinneret back, pinch both hands together, then spring open.
    return .12*w-.16*d+.10*q,.46*w-.39*d-.17*t,.14*w-.11*d,
        .38*w-.83*d+.41*q-.23*t,1.72*w+.82*d+.61*t,-.27*w+.32*d,.29*w-.07*d+.16*t,-.66*w+.41*d,-.51*w-.95*d-.34*t
end

-- Refit the existing mantle. Two outer arches, two inner silks,
-- two climbing shuttles and a scallop across each shoulder.
local shell=ColorSequence.new(plum,iris)
local thread=ColorSequence.new(iris,rose)
local pearl=ColorSequence.new(rose,silk)
local sparkTints={}
for role,color in tint do sparkTints[role]=ColorSequence.new(color,silk) end
local key=NumberSequenceKeypoint.new
local gauze=NumberSequence.new({key(0,1),key(.18,.72),key(.45,.44),key(.76,.65),key(1,1)})
function Silk.fit(j)
    j.sparks.Color=pearl
    j.sparks.Rate=11
    j.sparks.Speed=NumberRange.new(4,7)
    j.sparks.Brightness=1.55
    j.sparks.Size=NumberSequence.new(.37,.035)
    j.silkPulse,j.silkRole,j.silkPosition=nil,nil,nil
    for i,b in j.beams do
        b.Color=if i<=2 then shell elseif i<=4 then thread else pearl
        b.LightEmission=if i<=2 then .07 else .22
        b.Brightness=if i<=2 then 1.3 else 1.65
        b.Segments=10
        if i<=2 then b.Transparency=gauze end
    end
end
function Silk.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local flat=V(look.X,0,look.Z)
    j.p.CFrame=F(center+up*(h*.45))*(flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F())
    if j.silkPosition and (center-j.silkPosition).Magnitude>12 then j.sparks:Clear() end
    j.silkPosition=center
    if j.lastFlame and (still or now-j.lastFlame<.043) then return end
    j.lastFlame=now
    local role=a.casting and a.castRole or "spindle"
    if role~=j.silkRole then
        j.silkRole=role
        j.sparks.Color=sparkTints[role] or pearl
    end
    if j.sparks.Enabled and a.pulse and a.motionContactAt and j.silkPulse~=a.pulse and now>=a.motionContactAt then
        j.silkPulse=a.pulse
        if now-a.motionContactAt<.105 then j.sparks:Emit(a.casting and 6 or 3) end
    end
    local time=still and 0 or now
    local draw=still and 0 or a.wind or 0
    local open=still and 0 or a.drive or 0
    for i=1,count do
        local side=i%2==1 and -1 or 1
        local pair=math.ceil(i/2)
        local phase=time*(2.7+.57*pair)+j.phase+.91*i
        local sway=.036*sin(phase)
        local rise=.056*cos(phase*.81)
        local span=.50+sway-.13*draw+.09*open
        local x,y,z,tx,ty,tz,angle0,angle1,width,bend
        if pair==1 then
            x,y,z,tx,ty,tz=.14,-.37,-.13,span,.59+rise+.12*open,-.16
            angle0,angle1,width,bend=1.23,.46,.168,.48
        elseif pair==2 then
            x,y,z,tx,ty,tz=.23,-.31,.19,span*.74,.34+rise+.08*open,.14
            angle0,angle1,width,bend=.91,.96,.061,.36
        elseif pair==3 then
            local climb=(time*.88+j.phase+i*.39)%1
            x,y,z,tx,ty,tz=.39+sway,-.33+.65*climb,.17,span,.015+.54*climb,.08
            angle0,angle1,width,bend=.68,.87,.052*sin(pi*climb),.16
        else
            x,y,z,tx,ty,tz=.275,.18+rise,-.18,span,.51+rise+.09*open,-.16
            angle0,angle1,width,bend=2.28,-.23,.032,.22
        end
        j.nodes[i*2-1].CFrame=F(side*h*x,y*h,z*h)*R(0,0,pi*.5-side*angle0)
        j.nodes[i*2].CFrame=F(side*h*tx,ty*h,tz*h)*R(0,0,pi*.5+side*angle1)
        local b=j.beams[i]
        b.CurveSize0,b.CurveSize1=h*bend,h*bend*.7
        b.Width0,b.Width1=h*width*(1+.17*open),.006*h
    end
end

-- Point effects have no caster in the public FX tuple. Match only this
-- snapshot's witnessed receipts, at the same map cell, team and FX key.
local receipts={}
local function cell(point,x,y)
    return math.round(point.X*16)==x and math.round(-point.Z*16)==y
end
function Silk.sync(rows,actors,jobs,now,trim)
    table.clear(receipts)
    for _,row in rows or {} do
        local actor=actors[row[1]]
        if not Silk.active(actor) then continue end
        local kind=row[4]
        if kind=="silkHatch" then
            for _,j in jobs do
                if j.silk=="gate" and j.silkActor==actor and cell(j.b,row[2],row[3]) then
                    j.hatched=now
                end
            end
        elseif kind=="silkBolt" or kind=="silkGate" or kind=="silkIce" or kind=="fire" then
            table.insert(receipts,{actor=actor,team=trim[actor.artTeam],x=row[2],y=row[3],kind=kind})
        end
    end
end
local function consume(kind,point,actor,team)
    local match
    for _,r in receipts do
        if r.kind~=kind or not cell(point,r.x,r.y) then continue end
        if actor and actor~=r.actor or team and r.team~=team then continue end
        if match then return end
        match=r
    end
    if match then
        match.kind=nil
        return match.actor
    end
end
function Silk.stationary(key,point,team)
    if key=="blink" then return consume("silkGate",point,nil,team) end
    if key=="frost" then return consume("silkIce",point,nil,team) end
end
function Silk.bind(j,shooter)
    local source=j.source
    local a=source and source.actor or shooter
    if not Silk.active(a) then return end
    if source and source.silkPoint then
        j.silk=source.silkPoint
    elseif source and roles[source.skill] then
        j.silk="charge"
        j.silkRole=roles[source.skill]
    elseif j.basic and j.key=="bolt" and j.rig=="staff" then
        j.silk="spindle"
        j.silkHit=consume("silkBolt",j.b,a)
    elseif j.legend and j.key=="fire" and a.typed=="ANfb" and j.rig=="staff" then
        j.silk="cinder"
        j.silkHit=consume("fire",j.b,a)
    elseif j.gale and j.yaw and j.rig=="fan" and a.typed=="AUcs" then
        j.silk="gale"
    else
        return
    end
    j.silkActor,j.silkPulse=a,a.pulse
    j.silkPoint=V(j.b.X,math.max(.36,Surface.height(j.b.X,j.b.Z) or 0)+.123,j.b.Z)
    j.parts[1].Name="Silk "..j.silk
end
local wedge,ball,block=Enum.PartType.Wedge,Enum.PartType.Ball,Enum.PartType.Block
local function paint(p,shape,frame,size,color,alpha)
    p.Shape=shape
    p.Material=if color==ink or color==plum then Enum.Material.SmoothPlastic else Enum.Material.Neon
    p.CFrame,p.Size,p.Color,p.Transparency=frame,size,color,clamp(alpha,0,1)
end
local function axis(point,direction)
    if direction.Magnitude<.001 then return F(point) end
    return CFrame.lookAt(point,point+direction,math.abs(direction.Unit.Y)>.98 and V(1,0,0) or up)
end
local function strand(j,index,a,b,left,right,bend,width,c1,c2,alpha)
    if quiet() or (input.TouchEnabled and index>2) then return end
    Ribbon.silkLine(j,index,a,b,left,right,bend,width,width*.21,c1,c2,alpha,9)
end
local function stage(j,phase)
    if phase~=j.silkStage or (j.lines and (quiet() or j.silkTouch~=input.TouchEnabled)) then
        Ribbon.release(j)
        j.silkStage,j.silkTouch=phase,input.TouchEnabled
    end
end

-- The right palm and the two web roots are real CastData05 sockets.
-- Cache only on the short-lived charge job, never across a respawn.
local function charge(j,age)
    local actor,role=j.silkActor,j.silkRole
    if actor.pulse~=j.silkPulse or age>=.41 then return false end
    local tip=Weapon.position(actor) or actor.now.Position+up*5
    if not j.sockets then
        j.sockets={}
        for _,name in {"Spell","Web.L","Web.R"} do
            local socket=actor.m:FindFirstChild(name,true)
            if socket and socket:IsA("Attachment") then table.insert(j.sockets,socket) end
        end
    end
    local release=math.max(.055,(actor.motionContactAt or j.start+.15)-j.start)
    local load=clamp(age/release,0,1)
    local out=clamp((age-release)/(.41-release),0,1)
    local still=quiet()
    local at=F(tip)*actor.now.Rotation
    local color=tint[role]
    stage(j,"charge")
    for i,s in j.sockets do
        if s.Parent then
            strand(j,i,s.WorldPosition,tip,up,actor.now.LookVector,2.7-1.6*load,
                .22+.12*load,iris,color,.22+.78*out)
        end
    end
    for i,p in j.parts do
        local angle=i*pi/3
        local radial=at*R(0,angle,0)
        local frame,size
        if still then
            frame,size=radial*F(0,0,-.9),V(.18,.58,.38)
        elseif role=="web" then
            frame=radial*F(0,-2.8*(1-load)+2.5*out,-(1.6-.96*load+.91*out))*R(-.37,0,.3)
            size=V(.27,1.65,.41)
        elseif role=="storm" then
            frame=radial*F(0,1.28*load-3.2*out,-(1.7-load+.5*out))*R(2.7,0,.23)
            size=V(.34,1.88,.66)
        elseif role=="fire" then
            frame=at*R(0,0,angle+age*12)*F(0,.51+1.68*(1-load),-3*out)*R(.21,0,.16)
            size=V(.32,.45,1.59)
            if i%2==0 then color=ember else color=apricot end
        else
            frame=at*R(0,(i-3.5)*.45+1.36*(1-load),.18)*F(0,out,-(.83+out*3.2))*R(.31,.59,0)
            size=V(.29,.62,2.12)
        end
        paint(p,wedge,frame,size,if i%3==0 then plum else color,.14+.86*out)
    end
    return true
end

-- The trace owns its original 170 ms. Follow the staff for the first
-- samples, then freeze the launch socket and keep the exact endpoint.
local function spindle(j,t)
    local fire=j.silk=="cinder"
    local color=fire and ember or rose
    local hot=fire and apricot or silk
    local still=quiet()
    local gather=if still then 0 else .39
    if not j.tip or (t<=gather and j.silkActor.pulse==j.silkPulse) then
        local tip=Weapon.position(j.silkActor)
        j.tip=if tip and (tip-j.a).Magnitude<14 then tip else j.a
    end
    local u=clamp((t-gather)/(1-gather),0,1)
    local delta=j.b-j.tip
    local at=j.tip+delta*u+up*(still and 0 or (fire and 1.85 or .91)*sin(pi*u))
    local head=axis(at,delta)
    local spin=head*R(0,0,still and 0 or 7*t)
    local s=(fire and 1.35 or 1)*clamp(.48+1.75*t,.48,1)
    local p=j.parts
    stage(j,"flight")
    paint(p[1],ball,head,V(1.2,1.2,2.21)*s,ink,.04)
    paint(p[2],ball,head*F(0,0,-.72*s),V(.92,.92,1.72)*s,hot,.07)
    for i=1,2 do
        local side=i==1 and -1 or 1
        local fin=spin*F(side*.66*s,0,.16*s)*R(0,.32*side,side*.3)
        paint(p[2+i],wedge,fin,V(.46,.72,2.64)*s,color,.09)
        paint(p[4+i],wedge,spin*F(0,.55*s*side,.6*s)*R(-.16*side,0,.21),V(.19,.55,2.35)*s,hot,.17)
        local wing=spin.RightVector*side
        local tail=at-delta*math.min(u,.54)+wing*.25
        strand(j,i,at,tail,wing-head.LookVector,-wing-head.LookVector,
            1.21+math.min(3.6,delta.Magnitude*u*.27),.5*s,color,iris,.19)
    end
    if u>.02 then
        strand(j,3,at,j.tip,-head.LookVector,up,.72,.19*s,hot,plum,.31)
    end
    return true
end

-- Six irregular anchor threads go taut, the knots settle, and a smaller
-- connecting web cools in place. No actor or target resampling after impact.
local lengths={1,.76,.94,.69,1,.83}
local function lace(j,age,radius,color,life,kind)
    if age>=life then return false end
    local still=quiet()
    local spread=if still then 1 else 1-(1-clamp(age/.28,0,1))^3
    local fade=clamp(age/life,0,1)
    local lift=if still then 0 else sin(pi*clamp(age/.39,0,1))
    local frame=F(j.silkPoint)*R(0,j.silkPoint.X*.27+j.silkPoint.Z*.14,0)
    local fire=kind=="cinder"
    local ice=kind=="ice"
    local full=not still and age<.61
    stage(j,full and "impact" or "remnant")
    j.silkTail=age>.34
    for i,p in j.parts do
        local ray=frame*R(0,i*pi/3,0)
        local extent=radius*lengths[i]*(.16+.84*spread)
        local dark=i%2==0
        local pitch=(if fire then .96 elseif ice then .57 else .34)*lift
        local width=(.27+(dark and .18 or 0))*(1+lift)
        local line=ray*R(pitch,0,0)*F(0,.04,-extent*.5)
        local c=if dark then ink elseif fire and age>.19 then ember else color
        paint(p,wedge,line,V(width,.09+.46*lift,extent),c,.09+.91*fade^.76)
        if full then
            local nextIndex=i%6+1
            local origin=ray*V(0,.14+lift*.41,-extent*.84)
            local dest=frame*R(0,nextIndex*pi/3,0)*V(0,.14+lift*.41,-radius*lengths[nextIndex]*spread*.84)
            local bend=(dest-origin).Magnitude*.27
            strand(j,i,origin,dest,frame.Position-origin,dest-frame.Position,bend,
                .16+lift*.23,color,if ice then silk else iris,.19+.81*(age/.61)^2)
        end
    end
    return true
end

-- A shut cocoon cannot hatch from a client timer. Only the summon
-- callback can split it. An interrupted or dropped event simply fades.
local function gate(j,now,age)
    local waitSeconds=book.ANdp.stats[1].dur
    if j.hatched then
        local elapsed=now-j.hatched
        if elapsed>=.3 or quiet() then return lace(j,elapsed,4.68,jade,2.25,"hatch") end
    elseif age>waitSeconds+.31 then
        return false
    end
    local open=if j.hatched then clamp((now-j.hatched)/.3,0,1) else 0
    local still=quiet()
    local swell=if still then 1 else 1-(1-clamp(age/.36,0,1))^2
    local height=4.9*swell+2.1*open
    local center=F(j.silkPoint)
    local fade=if j.hatched then open else clamp((age-waitSeconds)/.31,0,1)
    stage(j,"cocoon")
    for i,p in j.parts do
        local ray=center*R(0,i*pi/3+(still and 0 or age*.63),0)
        local root=ray*V(0,.05,-(.31+3.3*swell))
        local top=ray*V(0,height,-(.34+4.6*open))
        local frame=ray*F(0,.42+open*2,-(3.09+1.31*open)*swell)*R(-.46-open,0,.08)
        paint(p,wedge,frame,V(.7,1.21+open*2.4,1.9),if i%2==0 then ink else jade,.12+.88*fade)
        strand(j,i,root,top,up+ray.LookVector,up-ray.LookVector*1.7,2.51*swell,
            i%2==0 and .91 or .38,plum,if i%2==0 then iris else jade,.12+.88*fade)
    end
    return true
end
local function icefall(j,age)
    if age>=.15 or quiet() then return lace(j,math.max(0,age-.15),5.75,frost,.82,"ice") end
    local u=(age/.15)^2
    stage(j,"fall")
    for i,p in j.parts do
        local ray=F(j.silkPoint)*R(0,i*pi/3,0)
        local high=ray*V(0,10+i*.68,-7.3*lengths[i])
        local low=ray*V(0,.46,-4.7*lengths[i])
        local pos=high+(low-high)*u
        paint(p,wedge,axis(pos,low-high),V(.62,.82,3.65),i%2==0 and frost or plum,.085)
        strand(j,i,pos,high,up,up,.45,.34,silk,frost,.21)
    end
    return true
end

-- AUcs is a full public fan, even through empty ground. Sweep a pair
-- of scalloped sails and let the six ribs settle along its path.
local function gale(j,age)
    local row=book.AUcs.stats[1]
    local u=clamp(age/j.travel,0,1)
    local tail=math.max(0,age-j.travel)
    if tail>=2.55 then return false end
    local still=quiet()
    local travel=if still then 1 else u
    local spread=(row.area+(row.d-row.area)*travel)/16
    local front=F(j.a)*R(0,j.yaw,0)*F(0,0,-j.length*travel)
    local fade=clamp(tail/.41,0,1)
    j.silkTail=tail>.39
    stage(j,fade<1 and "sail" or "warp")
    for i,p in j.parts do
        local side=i%2==0 and 1 or -1
        local band=math.ceil(i*.5)
        local wing=front.RightVector*side
        local crest=front.Position+wing*spread*(.33*band)+up*(.77*band)*(1-fade)
        local root=front.Position+wing*spread*(.33*(band-1))
        if fade<1 and not still then
            strand(j,i,root,crest,wing+front.LookVector+up,wing-front.LookVector+up*.3,
                spread*.24,1.78-.23*band,if band==2 then rose else iris,silk,.13+.87*fade)
        end
        if tail==0 and not still then
            paint(p,wedge,front*F(side*spread*.33*band,.56*band,.77)*R(.35,.52*side,0),
                V(.81,1.65,4.54),band==2 and rose or plum,.12)
        else
            if not j.ribs then j.ribs={} end
            local rib=j.ribs[i]
            if not rib then
                local distance=j.length*(band-.5)/3
                local width=(row.area+(row.d-row.area)*distance/j.length)/16
                local mid=(F(j.a)*R(0,j.yaw,0))*V(side*width*.44,0,-distance)
                local ground=V(mid.X,math.max(.36,Surface.height(mid.X,mid.Z) or 0)+.13,mid.Z)
                rib=F(ground)*R(0,j.yaw-.31*side,0)
                j.ribs[i]=rib
            end
            local lift=if still then 0 else 1.28*sin(pi*clamp((tail-.047*band)/.59,0,1))
            local color=if side>0 then plum else iris
            paint(p,wedge,rib*F(0,lift*.36,0),V(.65+lift*.45,.14+lift,j.length*.302),color,.18+.82*(tail/2.55)^.67)
        end
    end
    return true
end
function Silk.draw(j,now)
    local a=j.silkActor
    if not Silk.active(a) then return false end
    local camera=workspace.CurrentCamera
    if not camera or math.min((camera.Focus.Position-j.a).Magnitude,(camera.Focus.Position-j.b).Magnitude)>87 then return false end
    local age=math.max(0,now-j.start)
    local kind=j.silk
    if kind=="charge" then return charge(j,age) end
    if kind=="gate" then return gate(j,now,age) end
    if kind=="ice" then return icefall(j,age) end
    if kind=="gale" then return gale(j,age) end
    if age<j.travel then return spindle(j,age/j.travel) end
    if not j.silkHit then return false end
    if kind=="spindle" then return lace(j,age-j.travel,3.73,rose,2.04,kind) end
    return lace(j,age-j.travel,5.07,apricot,2.54,kind)
end
return Silk
