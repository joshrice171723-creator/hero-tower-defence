-- OC32. All geometry is owned by the current AuraArt, BattleArt or ContactArt slot.
local Veil={}
local Weapon=require(script.Parent:WaitForChild("WeaponFX"))
local Pulse=require(script.Parent:WaitForChild("CombatPulse"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local up=V(0,1,0)
local tau=2*math.pi
local sin,cos,clamp=math.sin,math.cos,math.clamp
local ink,indigo,teal=rgb(26,18,65),rgb(81,49,168),rgb(14,148,167)
local mint,pearl,lilac=rgb(60,244,220),rgb(208,254,251),rgb(174,122,255)
local copper,honey=rgb(212,68,39),rgb(255,190,84)
local block,wedge,ball=Enum.PartType.Block,Enum.PartType.Wedge,Enum.PartType.Ball
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Veil.active(a)
    return a and a.code=="OC32" and a.wasHero and a.visualTier=="Legendary"
        and not a.retired and not a.stand
end

-- Radians about the original shoulder and hip pivots. Positive pitch
-- raises the lantern at the butt of the pole and draws its tip back.
function Veil.chest(role,load,drive,finish,kick)
    local recoil=.14*kick
    if role=="fire" then -- reach up and catch the falling coals
        return -.2*load+.28*drive+recoil,.36*load-.25*drive,-.14*drive,.05*load
    elseif role=="veil" then -- fold across the cloak
        return .12*load-.23*drive,-.64*load+.67*drive+.38*finish,.19*drive,-.12*drive
    elseif role=="shift" then -- open both shoulders
        return -.26*load+.23*drive+.09*finish,.19*(load-finish),.08*(load-drive),0
    elseif role=="gale" then -- low, sweeping release
        return .14*load-.25*drive+.08*kick,.68*load-.69*drive-.49*finish,-.22*load+.16*drive,.09*(drive-load)
    end
    return .13*load-.19*drive+recoil,.52*load-.39*drive-.25*finish+.14*kick,
        -.12*load+.11*drive,.09*load-.07*drive
end
function Veil.arms(role,load,drive,finish,kick)
    if role=="fire" then
        return -.58*load+.23*drive+.12*finish,1.16*load+2.45*drive+1.32*finish,
            .36*load,-.63*load-.36*drive,.32*drive,-.56*drive
    elseif role=="veil" then
        return .42*load-.39*drive,.35*load+1.72*drive+.48*finish,
            -.58*load+.81*drive,.43*load-.67*drive,-.73*drive,.32*drive
    elseif role=="shift" then
        return -.16*load+.34*drive,1.41*load+1.77*drive+.79*finish,
            .28*(load-drive),.34*load-1.02*drive-.51*finish,-.41*load,-1.03*drive
    elseif role=="gale" then
        return .37*load-.91*drive-.43*finish+.14*kick,.56*load+1.61*drive+.31*finish,
            -.73*load+.4*drive+.78*finish,-.86*load+.13*drive+.32*finish,.24*drive,-.91*load-.53*finish
    end
    return .54*load-.88*drive-.21*finish+.34*kick,1.65*load+.63*drive+.34*finish,
        -.34*load+.21*drive,-.39*load-.09*drive-.29*kick,-.51*load+.38*drive,-.38*load-.93*drive
end

local mist=ColorSequence.new(ink,indigo)
local river=ColorSequence.new(indigo,mint)
local wick=ColorSequence.new(teal,pearl)
local sparks={
    bolt=ColorSequence.new(mint,teal),AUcs=ColorSequence.new(pearl,mint),
    ANrf=ColorSequence.new(honey,copper),AOwk=ColorSequence.new(lilac,indigo),
    AEme=ColorSequence.new(pearl,lilac),
}
local function socket(actor,name)
    local arms=actor.legs and actor.legs.arms
    local arm=arms and arms[-1]
    local tag=arm and arm.group:FindFirstChild(name,true)
    if tag and tag:IsA("Attachment") and tag.Parent then return tag end
end
function Veil.fit(j,a)
    j.veilBody=true
    j.veilPulse=nil
    for i,beam in j.beams do
        beam.Color=if i<=2 then river elseif i<=4 then mist elseif i<=6 then wick else river
        beam.LightEmission=if i<=4 then .12 else .34
        beam.Brightness=if i<=2 then 1.42 elseif i<=4 then .91 else 1.88
        beam.Segments=10
    end
    local e=j.sparks
    e.Color=sparks.bolt
    e.Rate=10
    e.Brightness=1.42
    e.Speed=NumberRange.new(3.1,6.4)
    e.Acceleration=up*11
    e.Size=NumberSequence.new(.47,.04)
    if input.TouchEnabled then return end
    local grip,tip=socket(a,"Grip"),socket(a,"StaffTip")
    if not grip or not tip then return end
    if not j.veilTrail then
        local trail=Instance.new("Trail")
        trail.Enabled=false
        trail.Lifetime=.128
        trail.MinLength=.065
        trail.MaxLength=11
        trail.LightInfluence=0
        trail.LightEmission=.23
        trail.Color=river
        trail.WidthScale=NumberSequence.new(.24,.035)
        trail.Transparency=NumberSequence.new(.23,1)
        trail.Parent=j.p
        j.veilTrail=trail
    end
    j.veilTrail.Attachment0,j.veilTrail.Attachment1=grip,tip
end
function Veil.detach(j)
    j.veilBody,j.veilLast=nil,nil
    if j.veilTrail then
        j.veilTrail.Enabled=false
        j.veilTrail:Clear()
        j.veilTrail.Attachment0,j.veilTrail.Attachment1=nil,nil
    end
end

-- Two nested, open curtains. A pair of knots travels up each outside
-- edge. Keep the hood open to the camera, even during a sharp turn.
function Veil.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local flat=V(view.LookVector.X,0,view.LookVector.Z)
    local yaw=if flat.Magnitude>.01 then CFrame.lookAt(V(),flat) else F()
    j.p.CFrame=F(center+up*(.46*h))*yaw
    local gap=j.veilLast and (j.veilLast-center).Magnitude>12
    j.veilLast=center
    local age=if a.pulse then now-a.pulse else math.huge
    local active=age>=0 and age<.58
    if j.veilTrail then
        local trail=j.veilTrail
        trail.Enabled=count==8 and not still and not gap and active and age<.21
            and trail.Attachment1~=nil and trail.Attachment1.Parent~=nil
        if still or gap or count<8 then trail:Clear() end
    end
    local id=active and a.veilEvent or nil
    local tint=sparks[id] or sparks.bolt
    if j.sparks.Color~=tint then j.sparks.Color=tint end
    if active and age>=.105 and j.veilPulse~=a.pulse then
        j.veilPulse=a.pulse
        if id and j.sparks.Enabled and age<.23 then
            j.sparks:Emit(if id=="AEme" then 10 elseif id=="AOwk" then 3 elseif id=="ANrf" then 7 else 5)
        end
    end
    if j.lastFlame and (still or now-j.lastFlame<.032) then return end
    j.lastFlame=now
    local t=if still then 0 else now
    local surge=if active and not still then sin(math.pi*clamp((age-.075)/.50,0,1)) else 0
    local load=if still then 0 else a.wind or 0
    local span=1-.18*load+surge*(if id=="AOwk" then -.46 elseif id=="AEme" then .42 else .19)
    for i=1,count do
        local side=if i%2==0 then 1 else -1
        local layer=math.ceil(i*.5)
        local phase=j.phase+i*1.76+t*(2.8+layer*.29)
        local wave=sin(phase+.27*sin(phase*1.31))
        local rear=layer==2
        local depth=if rear then -.19 else .13
        local x,y=.15,-.42
        local tx,ty=.29+.044*wave,.59+.071*cos(phase)+.12*surge-.16*load
        local width,bend=.174,.49
        if rear then
            tx,ty,width,bend=.37+.066*wave,ty+.11,.24,.55
        elseif layer>2 then
            local cycle=if still then .43 else (t*(if layer==3 then 1.02 else 1.38)+j.phase+i*.37)%1
            local curl=sin(cycle*5.7+side*.54)
            x,y=.255+.064*curl,-.41+.78*cycle
            tx,ty=.35+.072*wave+.058*curl,y+.31+.12*surge
            depth=if layer==3 then .22 else -.07
            width,bend=(if layer==3 then .083 else .117)*sin(cycle*math.pi),.18
        end
        local beam=j.beams[i]
        j.nodes[2*i-1].CFrame=F(side*x*h*span,y*h,depth*h)*R(0,side*.45,1.57-side*.98)
        j.nodes[2*i].CFrame=F(side*tx*h*span,ty*h,(depth-.16)*h)*R(0,-side*.6,1.57-side*(.98+.24*wave))
        beam.Width0,beam.Width1=math.max(.01,h*width*(1+.15*wave+.21*surge)),.013*h
        beam.CurveSize0,beam.CurveSize1=h*bend*span,h*bend*(.71+.12*wave)
    end
end

-- The six-field flash is public. Match a typed, visible receipt from
-- this exact snapshot before replacing any stationary family effect.
function Veil.rows(me,actors,trim)
    if not me then return end
    local rows
    local function append(actor,key,id,x,y)
        rows=rows or {}
        table.insert(rows,{actor=actor,key=key,id=id,x=x,y=y,team=trim[actor.artTeam]})
    end
    for _,row in me.ground or {} do
        local a=actors[row[1]]
        if Veil.active(a) then
            if row[4]=="OC32Sky" then append(a,"fire","sky",row[2],row[3])
            elseif row[4]=="shift" then append(a,"bolt","shift",row[2],row[3]) end
        end
    end
    for _,row in me.artCasts or {} do
        local a,id=actors[row[1]],row[2]
        if row[4]~=false and Veil.active(a) and (id=="AOwk" or id=="AEme") then
            local pos=(a.to or a.now).Position
            append(a,if id=="AOwk" then "blink" else "burst",id,math.round(pos.X*16),math.round(-pos.Z*16))
        end
    end
    return rows
end
local function match(j,rows)
    local found
    for _,row in rows or {} do
        if row.key==j.key and row.team==j.team
            and row.x==math.round(j.b.X*16) and row.y==math.round(-j.b.Z*16) then
            if found then return end
            found=row
        end
    end
    if found and not found.used then
        found.used=true
        return found
    end
end
local function hitAt(j,me)
    if not me or me.uid~=j.shooter.motionId then return false end
    for _,hit in me.hits or {} do
        local r=Pulse.receipt(hit[1])
        if r and r.flight and not r.multiple and r.at and hit[2]>0
            and r.at.X*16==math.round(j.b.X*16) and r.at.Z*16==math.round(j.b.Z*16) then return true end
    end
    return false
end
function Veil.bind(j,owner,me,rows)
    if not owner then
        if not rows or j.travel>0 or j.length>.01 then return end
        local row=match(j,rows)
        if not row or row.id=="shift" then return end
        owner,j.veilKind,j.veilGround=row.actor,row.id,true
    elseif not Veil.active(owner) or not j.legend then
        return
    elseif j.source then
        local id=j.source.skill
        if not sparks[id] then return end
        j.veilKind=id
        owner.veilEvent=id
    elseif j.basic and j.rig=="staff" then
        local row=rows and match(j,rows)
        j.veilShift=row and row.actor==owner and row.id=="shift"
        j.veilGround=j.veilShift or hitAt(j,me)
        j.veilKind="bolt"
        owner.veilEvent="bolt"
    elseif j.gale and j.rig=="fan" then
        j.veilKind,j.veilGround="AUcs",true
    else
        return
    end
    if not j.source and (j.veilKind=="AEme" or j.veilKind=="AOwk") then
        j.veilDelay=clamp((owner.motionContactAt or j.start+.15)-j.start,0,.15)
    end
    j.veil=owner
    j.veilOrigin=owner.now.Position
    j.veilPulse=owner.pulse
    if (j.source or j.travel>0) and not quiet() then j.veilLamp=socket(owner,"Lantern") end
    j.veilBase=V(j.b.X,math.max(.38,Surface.height(j.b.X,j.b.Z) or 0)+.12,j.b.Z)
end
local function valid(j)
    local a=j.veil
    return Veil.active(a) and a.m and a.m.Parent and (a.now.Position-j.veilOrigin).Magnitude<18
end
local function paint(part,shape,pose,size,tint,alpha)
    part.Shape=shape
    part.CFrame=pose
    part.Size=size
    part.Color=tint
    part.Material=if tint==ink or tint==indigo then Enum.Material.SmoothPlastic else Enum.Material.Neon
    part.Transparency=clamp(alpha,0,1)
end
local function charge(j,tip,t,ribbon)
    local pose=F(tip)*j.veil.now.Rotation
    local size=1.05+t*.83
    paint(j.parts[1],ball,pose,V(1,1,1)*size,pearl,.08)
    paint(j.parts[2],ball,pose,V(1,1,1)*(size+.87),teal,.58)
    for i=3,6 do
        local at=pose*R(0,0,i*tau/4+t*.88)*F(0,2.33-1.43*t,0)*R(.71,.27,.56)
        paint(j.parts[i],wedge,at,V(.44,1.52,.72),if i%2==0 then mint else indigo,.12)
    end
    local lamp=j.veilLamp
    if lamp and lamp.Parent and not input.TouchEnabled then
        local low=lamp.WorldPosition
        if (tip-low).Magnitude<14 then
            local side=pose.RightVector
            ribbon.veilLine(j,1,low,tip,up-side,up+side,2.82,.21,.61,indigo,mint,.18,9)
        end
    end
end

-- The center and the two curled tips use the published cone, including
-- an empty cast. Its origin stays fixed while the staff follows the arm.
local function gale(j,t,ribbon)
    local row=Book.AUcs.stats[1]
    local width=(row.area+(row.d-row.area)*t)/16
    local path=j.b-j.a
    local forward=path.Unit
    local left=up:Cross(forward).Unit
    local front=j.a+path*t
    local lift=sin(t*math.pi)
    for i=1,2 do
        local side=left*(i*2-3)
        local tip=front+side*width-forward*(width*.42)+up*(1+3.8*lift)
        local edge=front+side*.22
        local tangent=side+up*.48
        local hook=side*.15-forward+up*.84
        for k=1,3 do
            local u=(k-1)*.33
            local at=tip-side*(width*u)-forward*(.9*k)+up*(1.4*u)
            local pose=CFrame.lookAt(at,at+forward+side*.6)*R(-.39,.13,.78)
            paint(j.parts[(i-1)*3+k],wedge,pose,V(.51,1.01,2.45+lift*2),if k==1 then pearl else teal,.12+.1*k)
        end
        if not quiet() then
            ribbon.veilLine(j,i,edge,tip,tangent,hook,width*.52,2.83,.09,indigo,mint,.13+.12*t,10)
            if not input.TouchEnabled then
                ribbon.veilLine(j,i+2,edge+up*.41,tip+up*.08,tangent,hook,width*.56,.81,.04,pearl,mint,.12,10)
            end
        end
    end
end
function Veil.flight(j,age,ribbon)
    if not valid(j) then return false end
    if j.lines and quiet() then ribbon.release(j) end
    local a=j.veil
    local fan=j.veilKind=="AUcs"
    local flight=clamp(age/j.travel,0,1)
    local loadFraction=if quiet() then 0 else .4
    if not j.veilLaunched then
        local tip=a.pulse==j.veilPulse and Weapon.position(a)
        if tip and (tip-j.veilOrigin).Magnitude<19 then
            if not fan and (j.b-tip).Magnitude>.4 and (j.b-tip):Dot(j.b-j.a)>0 then j.a=tip end
            if flight<loadFraction then
                charge(j,tip,flight/loadFraction,ribbon)
                return true
            end
        end
        if flight>=loadFraction then
            ribbon.release(j)
            j.veilLaunched=true
        end
    end
    local t=clamp((flight-loadFraction)/(1-loadFraction),0,1)
    if fan then
        gale(j,t,ribbon)
        return true
    end
    local path=j.b-j.a
    local height=if quiet() then 0 else math.min(3.5,path.Magnitude*.11)
    local point=j.a+path*t+up*(4*height*t*(1-t))
    local facing=path+up*(4*height*(1-2*t))
    if facing.Magnitude<.01 then return false end
    local frame=CFrame.lookAt(point,point+facing,if math.abs(facing.Unit.Y)>.98 then V(1,0,0) else up)
    local spin=if quiet() then 0 else 2.14*t
    local scale=j.scale*(if j.veilShift then 1.2 else 1)
    paint(j.parts[1],ball,frame,V(1.24,1.24,2.58)*scale,pearl,.08)
    paint(j.parts[2],block,frame*R(0,0,spin+.78),V(1.58,1.58,1.65)*scale,indigo,.44)
    for i=3,6 do
        local at=frame*R(0,0,i*tau/4+spin)*F(0,scale,scale)*R(.34,.22,0)
        paint(j.parts[i],wedge,at,V(.34,.61,3.55)*scale,if i%2==0 then mint else lilac,.17)
    end
    if not quiet() then
        local u=math.max(0,t-.64)
        local tail=j.a+path*u+up*(4*height*u*(1-u))
        local back=path+up*(4*height*(1-2*u))
        if back.Magnitude>.01 then
            local bend=path.Magnitude*(t-u)/3
            ribbon.veilLine(j,1,tail,point,back,facing,bend,.04,1.49*scale,indigo,teal,.24,8)
            if not input.TouchEnabled then
                local wing=frame.RightVector*path.Magnitude*.28
                ribbon.veilLine(j,2,tail,point,back+wing,facing-wing,bend,.03,.45*scale,mint,pearl,.09,7)
            end
        end
    end
    return true
end

-- The source gesture belongs to the visible caster only. Neither the
-- projected fan nor a fire pulse is inferred from this animation.
local function invoke(j,t,ribbon)
    local a,id=j.veil,j.veilKind
    local root=a.now
    local height=clamp((a.badgeHeight or 9)*(a.powerScale or 1),6,16)
    local tip=Weapon.position(a) or (root*F(-2,height*.59,-1)).Position
    local lamp=j.veilLamp
    local base=if lamp and lamp.Parent then lamp.WorldPosition else root.Position+up*2
    local progress=if quiet() then .52 else t
    local fade=.11+.89*t*t
    local reach=sin(math.pi*progress)
    for i=1,6 do
        local side=if i%2==0 then 1 else -1
        local band=math.ceil(i/2)
        local phase=i*tau/6
        local pose,size,tint
        if id=="ANrf" then
            -- Kindle each side of the lamp, then loft a shower of coal.
            local lift=clamp((progress-.055*(band-1))*1.24,0,1)
            pose=F(tip)*R(0,phase+lift,0)*F(0,6*lift^2,-(.55+lift*2.74))*R(.25,.44,.68)
            size=V(.53,1.76-.82*lift,.76)
            tint=if side>0 then honey else copper
        elseif id=="AOwk" then
            -- Pleats fold inward to the position of the lantern.
            local start=(root*R(0,phase+2*progress,0)*F(0,height*(.22+.14*band),-3.86)).Position
            pose=F(start+(base-start)*progress)*R(.18,phase+progress,.27*side)
            size=V(.69,3.42-2.85*progress,.81)
            tint=if side>0 then lilac else ink
        elseif id=="AEme" then
            -- Open a split diadem above the hood.
            local arc=side*(.22+.34*(band-1))
            pose=root*F(0,height*(.58+.18*progress),0)*R(0,0,arc)*F(0,1.6+2.87*reach,0)*R(.11,.62,0)
            size=V(.95,1.12+1.65*reach,.62)
            tint=if band==2 then pearl else lilac
        else
            local origin=base+(tip-base)*clamp(progress*2.6,0,1)
            pose=F(origin)*root.Rotation*R(0,phase+.85*progress,0)*F(0,1.36*reach,-(.58+3.7*progress))*R(-.3,.26,.91)
            size=V(.52,.82,1.87)
            tint=if side>0 then mint else indigo
        end
        paint(j.parts[i],wedge,pose,size,tint,fade)
    end
    if quiet() or input.TouchEnabled then return end
    local right=root.RightVector
    for i=1,2 do
        local side=right*(2*i-3)
        local shoulder=root.Position+up*height*.53+side*1.67
        if id=="AEme" then
            local top=root.Position+up*height*(1+.22*reach)
            ribbon.veilLine(j,i,shoulder,top,side+up*.32,up-side,height*.52,1.66,.12,indigo,pearl,fade,10)
        elseif id=="ANrf" then
            local top=tip+up*(2.45+progress*6)+side*(1+progress*3)
            ribbon.veilLine(j,i,tip,top,up-side,up+side,3.46,.88,.04,copper,honey,fade,8)
        elseif id=="AOwk" then
            local high=shoulder+up*(3.7-2*progress)
            ribbon.veilLine(j,i,high,base,side-up,-side-up,4.4,1.75,.06,indigo,lilac,fade,9)
        else
            ribbon.veilLine(j,i,base,tip,side+up,up-side,3.7,.26,.84,indigo,mint,fade,8)
        end
    end
end
local function impact(j,t,ribbon)
    local id,base=j.veilKind,j.veilBase
    local fire=id=="sky"
    local bolt=id=="bolt"
    local hue=if fire then honey elseif id=="AOwk" or j.veilShift then lilac else mint
    local still=quiet()
    local phase=if still then .5 else 1-(1-t)^3
    local open=if bolt then 4.68 elseif fire then 6.3 else 4.7
    local fade=.1+.9*t^1.32
    if bolt and not j.veilGround then
        for i,p in j.parts do
            paint(p,wedge,F(j.b)*R(0,i*tau/6,0)*F(0,.6*t,-1.42*phase),V(.26,.57,1.25),hue,fade)
        end
        return
    end
    for i,p in j.parts do
        local odd=i%2==1
        local angle=i*tau/6+(if id=="AOwk" then -phase else .17)
        local y=if fire then (if odd then 4.2 else 2.7) elseif bolt then 2.9 else 4.3
        local radius=.56+open*phase*(if odd then 1 else .71)
        local pose=F(base)*R(0,angle,0)*F(0,.21+y*sin(phase*2.97),-radius)*R(-.39-.94*phase,.18,.29)
        local size=V(if odd then .73 else .47,.96,1.31+1.98*(1-phase))
        if bolt and i==1 then
            -- Catch the projectile at its actual endpoint before the floor opens.
            local extent=1.8+2.65*phase
            paint(p,ball,F(j.b),V(extent,.64+extent,extent),pearl,.19+.81*phase)
            continue
        elseif fire and not odd then
            pose=F(base)*R(0,angle,0)*F(0,.6+6.4*(1-phase),-1.34-radius*.65)*R(.48,.43,.22)
            size=V(.92,1.58+10.2*(1-phase),.93)
        end
        paint(p,wedge,pose,size,if odd then hue elseif fire then copper else indigo,fade)
    end
    if still then return end
    for i=1,2 do
        local side=V(2*i-3,0,0)
        local span=open*(.2+phase)
        local crest=base+side*span
        local low=base-side*span+up*.05
        local axis=up*.58+V(0,0,side.X)
        ribbon.veilLine(j,i,low,crest,axis,-axis,span*1.16,.86*(1-t),.05,
            if fire then copper else indigo,hue,fade,9)
    end
end
function Veil.drawRelease(j,age,now,ribbon,contact)
    local elapsed=age-j.travel
    if not valid(j) or elapsed>=.37 then return false end
    if j.lines and quiet() then ribbon.release(j) end
    if not j.veilLanded then
        j.veilLanded=true
        ribbon.release(j)
    end
    if j.source then
        if j.veil.pulse~=j.veilPulse then return false end
        invoke(j,elapsed/.37,ribbon)
    else
        local delay=j.veilDelay or 0
        if elapsed<delay then return true end
        if j.veilGround and not j.veilMarked and elapsed-delay<.16 then
            j.veilMarked=true
            contact.veilMark(j,now)
        end
        impact(j,(elapsed-delay)/(.37-delay),ribbon)
    end
    return true
end

-- Fixed shards use the 30-slot contact pool. Each floor sample is made
-- once, before either unit can move. Expiry uses the normal contact clock.
function Veil.mark(job,now,take)
    local id=job.veilKind
    local simple=input.TouchEnabled or quiet()
    local fan=id=="AUcs"
    local count=if simple then 2 elseif fan then 6 else 4
    local life=if fan then 2.24 elseif id=="sky" then .94 elseif id=="bolt" then 1.46 else 1.77
    local forward=job.b-job.a
    local yaw=if forward.Magnitude>.01 then math.atan2(-forward.X,-forward.Z) else .44
    local color=if id=="sky" then honey elseif id=="AOwk" or job.veilShift then lilac elseif id=="AEme" then pearl else mint
    for i=1,count do
        local at=job.veilBase
        local angle=yaw+i*tau/count+.23*sin(i*2.1)
        local length=if id=="bolt" then 4.93 else 5.7
        if fan then
            local pos=job.b-forward*((i-1)/count)
            at=V(pos.X,math.max(.38,Surface.height(pos.X,pos.Z) or 0)+.12,pos.Z)
            angle=yaw+(if i%2==0 then -.23 else .23)
            length=6.87
        end
        local slot=take(now,life,job.veil,"veilPrint",i,if i%2==0 then ink else color,at)
        if not slot then break end
        slot.veilPrint=F(at)*R(0,angle,0)*F(0,.018*i,if fan then .51*length else -.5*length)
        slot.span=length
        slot.side=if i%3==0 then -1 else 1
        slot.still=quiet()
        slot.p.Shape=wedge
        if i%2==0 then slot.p.Material=Enum.Material.SmoothPlastic end
    end
end
function Veil.drawMark(j,t,ribbon)
    local dark=j.index%2==0
    local phase=if j.still then 1 else clamp(t*j.life/.42,0,1)
    local lift=sin(math.pi*phase)*(if dark then 1.23 else .81)
    j.p.CFrame=j.veilPrint*F(0,lift*.45,0)*R(lift*.47,0,0)
    j.p.Size=V(if dark then .9 else .54,.078+lift,j.span)
    j.p.Transparency=if dark then .25+.75*t^1.6 else .14+.86*t^.7
    if dark or j.still or quiet() or input.TouchEnabled or t>.73 then
        if j.lines then ribbon.release(j) end
        return
    end
    -- The low edge peels up once, then stays pinned as the seam cools.
    local axis=j.veilPrint
    local side=axis.RightVector*j.side
    local tail=axis*V(0,.09,j.span*.44)
    local tip=axis*V(0,.11,-j.span*.54)
    ribbon.veilLine(j,1,tail,tip,side+up*lift,axis.LookVector-side-up*lift,
        j.span*.54,.79+.62*lift,.03,ink,j.p.Color,.18+.82*(t/.73)^1.3,8)
end
return Veil
