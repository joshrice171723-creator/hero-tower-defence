-- HC24. Cosmetics only. UnitMotion owns all timing, BattleArt and ContactArt
-- lend geometry, AuraArt owns the eight mantle beams and their lifetime.
local Warren={}
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local up=V(0,1,0)
local iron,steel=rgb(56,42,48),rgb(116,133,155)
local oxide,copper,amber,ivory=rgb(124,40,16),rgb(231,86,18),rgb(255,183,31),rgb(255,237,171)
local sea,mint=rgb(14,123,126),rgb(108,255,202)
local neon,matte,wedge=Enum.Material.Neon,Enum.Material.SmoothPlastic,Enum.PartType.Wedge
local function still()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Warren.active(a)
    return a and a.code=="HC24" and a.visualTier=="Legendary" and a.wasHero
        and not a.stand and not a.retired
end

-- Angles in radians. The rig has one rigid forearm, glove and axe.
-- Wind up over the left horn, drive through center, roll out past the knee.
function Warren.chest(a,load,drive,finish,kick)
    local role=a.casting and a.castRole
    if role=="quake" then
        return .26*load-.52*drive-.25*finish+.12*kick, .14*load-.51*drive-.18*finish,
            -.08*load+.21*drive, .03*drive
    elseif role=="plate" then
        return -.22*load+.26*drive+.11*finish, .23*(load-finish), -.11*drive, 0
    elseif role=="bands" then
        return .08*load-.19*drive, -.53*load+.67*drive+.26*finish, -.12*drive, .09*drive
    end
    return .30*load-.37*drive-.40*finish+.13*kick, .80*load-.84*drive-1.12*finish+.10*kick,
        .09*load+.06*drive-.05*finish, .05*load+.04*drive+.11*finish
end
function Warren.arms(a,load,drive,finish,kick)
    local role=a.casting and a.castRole
    if role=="quake" then
        return -.40*load-1.08*drive-.82*finish+.14*kick, -.19*load+.49*drive,
            .31*load+.17*drive, .84*load-.48*drive, .27*load-.47*drive, -.89*load-1.14*drive
    elseif role=="plate" then
        -- Cross the arms, then lift the head of the axe as the plates lock.
        return -.84*load-.19*drive-.31*finish, .87*load-.25*drive, .08*load+.69*drive,
            1.06*load+1.88*drive+.72*finish, -.87*load+.28*drive, .48*load-1.05*drive-.71*finish
    elseif role=="bands" then
        -- Rally sends the open right palm forward. Keep the axe behind it.
        return -.45*load-1.07*drive-.52*finish, .43*load+.08*drive, .17*load+.04*drive,
            -.26*load+1.57*drive+.97*finish, .38*load-.34*drive, -.82*load-.14*drive-.63*finish
    end
    return -.19*load-.86*drive-1.02*finish+.24*kick, -.22*load+.36*drive+.63*finish,
        .99*load+.07*drive+.03*finish, 1.12*load-.47*drive+.22*finish,
        .27*load-.48*drive-.36*finish, -.51*load-1.02*drive-.65*finish
end

local emberThread=ColorSequence.new(copper,ivory)
local shellThread=ColorSequence.new(oxide,amber)
local hotThread=ColorSequence.new(amber,ivory)
local temperThread=ColorSequence.new(steel,ivory)
local rallyThread=ColorSequence.new(sea,mint)
local key=NumberSequenceKeypoint.new
local veil=NumberSequence.new({key(0,1),key(.18,.72),key(.45,.44),key(.76,.65),key(1,1)})
function Warren.detach(j)
    local trail=j.warrenTrail
    trail.Enabled=false
    trail:Clear()
    trail.Attachment0,trail.Attachment1=nil,nil
    j.warrenLast=nil
end
function Warren.fit(j,a)
    for i,b in j.beams do
        b.Color=if i<=2 then shellThread elseif i<=4 then emberThread else hotThread
        if i<=2 then b.Transparency=veil end
        b.Brightness=if i<=2 then 1.17 else 1.62
        b.LightEmission=if i<=2 then .09 else .23
        b.Segments=10
    end
    j.sparks.Color=emberThread
    j.sparks.Rate=12
    j.sparks.Speed=NumberRange.new(4,7)
    j.sparks.Size=NumberSequence.new(.38,.04)
    j.sparks.Acceleration=V(0,10,0)
    j.sparks.Brightness=1.42
    local arm=a.legs and a.legs.arms and a.legs.arms[-1]
    if not arm or input.TouchEnabled then return end
    local grip=arm.group:FindFirstChild("Grip",true)
    local eye=arm.group:FindFirstChild("AxeEye",true)
    if not (grip and eye and grip:IsA("Attachment") and eye:IsA("Attachment")) then return end
    if not j.warrenTrail then
        local tr=Instance.new("Trail")
        tr.Enabled=false
        tr.Lifetime=.135
        tr.MinLength=.09
        tr.MaxLength=15
        tr.LightInfluence=0
        tr.LightEmission=.19
        tr.FaceCamera=false
        tr.Color=emberThread
        tr.WidthScale=NumberSequence.new(.94,.02)
        tr.Transparency=NumberSequence.new(.21,1)
        tr.Parent=j.p
        j.warrenTrail=tr
    end
    j.warrenTrail.Attachment0,j.warrenTrail.Attachment1=grip,eye
end

-- Banks of rising coals, two curling horns, then four traveling sparks.
-- Keep world up when the camera pitches. Leave the face and badge clear.
function Warren.body(j,center,view,now,quiet,count)
    local a,h=j.actor,j.h
    local flat=V(view.LookVector.X,0,view.LookVector.Z)
    local yaw=flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F()
    j.p.CFrame=F(center+up*(h*.45))*yaw
    local jumped=j.warrenLast and (center-j.warrenLast).Magnitude>12
    j.warrenLast=center
    local trail=j.warrenTrail
    if trail and trail.Attachment1 then
        local sweep=a.pulse and a.motionContactAt and now>=a.pulse and now<a.motionContactAt+.076
            and (not a.casting or a.castRole=="quake")
        trail.Enabled=not quiet and count==8 and not jumped and sweep==true
        if jumped or quiet or count<8 then trail:Clear() end
    end
    if jumped then j.sparks:Clear() end
    if j.lastFlame and (quiet or now-j.lastFlame<.032) then return end
    j.lastFlame=now
    local t=quiet and 0 or now
    local since=if a.warrenHeat then now-a.warrenHeat else 1
    local surge=if quiet then 0 else sin(pi*clamp(since/.66,0,1)^.61)
    local load=quiet and 0 or (a.wind or 0)
    local pulse=if quiet then nil elseif a.casting then a.castRole else nil
    local accent=if pulse=="bands" then rallyThread elseif pulse=="plate" then temperThread else hotThread
    for i=1,count do
        local pair=math.ceil(i/2)
        local side=i%2==0 and 1 or -1
        local phase=j.phase+i*1.37
        local curl=sin(phase+t*(4.2+.47*pair))
        local rise=cos(.68*phase+t*(3.1+.49*pair))
        local startX,startY,startZ,tipX,tipY,tipZ,bend,width
        if pair==1 then
            startX,startY,startZ=.19,-.41,-.17
            tipX,tipY,tipZ=.34+.046*curl,.68+.082*rise,-.21
            bend,width=.63,.31
        elseif pair==2 then
            startX,startY,startZ=.25,-.35,.23
            tipX,tipY,tipZ=.43+.055*curl,.54+.077*rise,.07
            bend,width=.39,.158
        else
            local climb=if quiet then .43 else (t*(1.13+.18*pair)+phase)%1
            startX=.23+.065*(pair-3)+.063*sin(5*climb+side)
            startY,startZ=-.38+.76*climb,.26
            tipX,tipY,tipZ=startX+.16+.062*curl,startY+.29+.22*climb,.14
            bend,width=.22,.094*sin(pi*climb)
        end
        local spread=1+.23*surge-.17*load
        local top=tipY+.13*surge-.18*load
        j.nodes[2*i-1].CFrame=F(side*h*startX,h*startY,h*startZ)*R(0,-side*.23,pi/2-side*(.92+.18*rise))
        j.nodes[2*i].CFrame=F(side*h*tipX*spread,h*top,h*tipZ)*R(0,side*.34,pi/2+side*(.82+.41*curl))
        local beam=j.beams[i]
        if pair>=3 then beam.Color=accent end
        beam.Width0,beam.Width1=h*width*(1+.13*rise+.25*surge),.002*h
        beam.CurveSize0,beam.CurveSize1=h*bend*spread,h*bend*(.57+.12*curl)
    end
end

-- Two burst emitters shared by all visible Chiefs. The parent never moves
-- the particles. Release the attachment before recycling its contact part.
local bursts={}
local events={
    melee={pieces=6,life=1.82,count=9,color=emberThread,speed=16,spread=63},
    clamp={pieces=2,life=.54,count=5,color=hotThread,speed=23,spread=22},
    guard={pieces=4,life=1.34,count=8,color=rallyThread,speed=11,spread=32},
    AHav={pieces=6,life=1.91,count=11,color=temperThread,speed=22,spread=18},
    AOw2={pieces=8,life=2.37,count=14,color=shellThread,speed=27,spread=74},
}
function Warren.detachBurst(j)
    local slot=j.warrenEmitter
    slot.emitter:Clear()
    slot.host.Parent=nil
    slot.busy,j.warrenEmitter=false,nil
end
local function scatter(j,style)
    for i=1,2 do
        local slot=bursts[i]
        if not slot then
            local host=Instance.new("Attachment")
            local e=Instance.new("ParticleEmitter")
            e.Enabled=false
            e.Rate=0
            e.LightEmission=.22
            e.LightInfluence=0
            e.LockedToPart=false
            e.Lifetime=NumberRange.new(.18,.38)
            e.Size=NumberSequence.new(.47,.045)
            e.Transparency=NumberSequence.new(.08,1)
            e.Drag=2.1
            e.Parent=host
            slot={host=host,emitter=e}
            bursts[i]=slot
        end
        if slot.busy then continue end
        slot.busy,j.warrenEmitter=true,slot
        slot.host.Parent=j.p
        slot.host.WorldCFrame=F(j.base+up*(j.warrenKind=="clamp" and 3.5 or .21))
        local e=slot.emitter
        e.Color=style.color
        e.Speed=NumberRange.new(style.speed*.47,style.speed)
        e.SpreadAngle=Vector2.new(style.spread,style.spread)
        e.Acceleration=up*(j.warrenKind=="guard" and 6 or -41)
        e:Emit(style.count)
        return
    end
end
function Warren.stamp(a,at,t,kind,take,remaining)
    local style=events[kind]
    local quiet=still()
    local count=if quiet or input.TouchEnabled then math.min(3,style.pieces) else style.pieces
    local axis=at-a.now.Position
    local basis=if axis.X^2+axis.Z^2<.01 or kind=="AOw2" or kind=="AHav" then a.now.Rotation
        else R(0,math.atan2(-axis.X,-axis.Z),0)
    a.warrenHeat=t
    for i=1,math.min(count,remaining) do
        local chip=i>4
        local j=take(t,chip and .49 or style.life,a,"scar",i,amber,at)
        if not j then break end
        j.frame=F(at)*basis
        j.ground,j.warrenKind,j.still="warren",kind,quiet
        j.warrenFresh=i==1
        j.p.Shape=wedge
    end
end
local function paint(p,frame,size,color,material,alpha)
    p.CFrame,p.Size,p.Color=frame,size,color
    p.Material,p.Transparency=material,clamp(alpha,0,1)
end
function Warren.scar(j,age,parent)
    local p,i,kind=j.p,j.index,j.warrenKind
    local side=i%2==1 and -1 or 1
    local row=math.ceil(i/2)
    local seconds=age*j.life
    local quiet=j.still or still()
    local open=if quiet then 1 else 1-(1-clamp(seconds/.18,0,1))^3
    local fade=.14+.86*age^1.45
    if kind=="clamp" then
        -- The passive's two opposed jaws only exist on a clamp receipt.
        local close=if quiet then 1 else 1-(1-clamp(seconds/.12,0,1))^2
        local at=j.frame*F(side*(3.7-2.33*close),3.48+.66*close,0)*R(.14,side*.56,-side*.93)
        paint(p,at,V(.86,2.72,1.46),i==1 and copper or amber,neon,fade)
    elseif kind=="guard" then
        -- A pair of chevrons at the witnessed ally, distinct from a hit.
        local at=j.frame*F(side*.86,.08+.11*row,1.53*row-2.17-.64*open)*R(0,-side*.66,pi/2)
        paint(p,at,V(.085,.60,2.55),row==1 and mint or sea,row==1 and neon or matte,fade)
    elseif i>4 then
        local bounce=quiet and 0 or sin(pi*age)
        local radius=if kind=="AOw2" then 4.6 else 2.26
        local peak=if kind=="AOw2" then 3.4 else 1.84
        local at=j.frame*R(0,i*1.81,0)*F(0,.18+peak*bounce,-radius*(.37+.75*open))
            *R(age*2.4,side*.29,.53*side)
        paint(p,at,V(.83,1.28,1.85),side==1 and steel or iron,Enum.Material.Slate,1-.94*bounce^.52)
    else
        local quake=kind=="AOw2"
        local plate=kind=="AHav"
        local angle=if plate then side*(row==1 and .79 or 2.36)
            elseif quake then side*(row==1 and .54 or 2.48) else side*(row==1 and .31 or 2.63)
        local f=j.frame*R(0,angle,0)
        local extent=if quake then (i%2==1 and 8.23 or 6.62) elseif plate then 3.68 else (row==1 and 4.6 or 2.86)
        local span=extent*(.17+.83*open)
        local at=f*F(0,.03*i,-span*.51)*R(0,side*.12,pi/2)
        local hot=seconds<.36 and not quiet
        local tint=if plate then steel elseif age>.62 then iron else oxide
        paint(p,at,V(.095,plate and 1.46 or .91,span),hot and copper or tint,hot and neon or matte,fade)
        if p.Parent~=parent then p.Parent=parent end
        if i<=2 and not quiet and seconds<.37 then
            j.tip,j.heavy=plate and ivory or amber,true
            Ribbon.scar(j,f,seconds/.37,open,span)
        elseif j.lines then Ribbon.release(j) end
    end
    if p.Parent~=parent then p.Parent=parent end
    if j.warrenFresh then
        j.warrenFresh=nil
        if seconds<.12 and not quiet and not input.TouchEnabled then scatter(j,events[kind]) end
    end
    if j.warrenEmitter and (seconds>.39 or quiet or input.TouchEnabled) then Warren.detachBurst(j) end
end

-- The owner receives a ranked wave. Observers receive only a typed cast.
-- Never reconstruct the missing rank or a list of presumed victims.
local roles={AOw2="quake",AHav="plate",ACbl="bands"}
function Warren.begin(j,state)
    local actor=j.source.actor
    local id=if j.source.wave then "AOw2" else j.source.skill
    if not roles[id] then return end
    j.warren=id
    j.warrenTime=state.time
    j.pulse=actor.pulse
    j.warrenLead=clamp((actor.motionContactAt or j.start)-j.start,0,.15)
    if actor.casting and actor.typed~=false then actor.castRole=roles[id] end
    local root=actor.to or actor.now
    j.origin=root.Position
    j.rotation=root.Rotation
    local arm=actor.legs and actor.legs.arms and actor.legs.arms[id=="ACbl" and 1 or -1]
    if arm then
        local pin=arm.group:FindFirstChild(id=="ACbl" and "OffHand" or "AxeEye",true)
        if pin and pin:IsA("Attachment") then j.pin=pin end
    end
end
local function sameCell(a,b)
    return math.round(a.X*16)==math.round(b.X*16) and math.round(a.Z*16)==math.round(b.Z*16)
end
function Warren.cover(jobs,at,team,stamp)
    local match
    for _,j in jobs do
        if j.warrenTime~=stamp or j.team~=team or j.center or j.warren=="ACbl" then continue end
        if sameCell(at,j.origin) or sameCell(at,j.source.actor.now.Position) then
            if match then return false end
            match=j
        end
    end
    if not match then return false end
    local floor=math.max(.38,Surface.height(at.X,at.Z) or 0)+.14
    match.center=V(at.X,floor,at.Z)
    if match.wave then match.a,match.floor=V(at.X,0,at.Z),floor end
    return true
end

local function charge(j,actor,t)
    local h=math.clamp(actor.badgeHeight or 9,6,13)*(actor.powerScale or 1)
    local socket=j.pin and j.pin.Parent and j.pin.WorldPosition or actor.now.Position+up*h*.56
    local radius=2.04-1.46*t
    local f=F(socket)*j.rotation
    local tint=if j.warren=="ACbl" then mint elseif j.warren=="AHav" then ivory else amber
    for i,p in j.parts do
        local at=f*R(0,0,i*pi/3+.77*t)*F(0,radius,0)*R(.63,.24,.64)
        p.Shape=wedge
        paint(p,at,V(.29,.66,1.15),i%2==0 and tint or iron,i%2==0 and neon or matte,.14)
    end
end
function Warren.draw(j,age,stamp)
    local actor=j.source.actor
    if not Warren.active(actor) or not actor.m.Parent then return false end
    local quiet=still()
    local elapsed=age-j.warrenLead
    if elapsed<0 then
        if actor.pulse~=j.pulse or (actor.now.Position-j.origin).Magnitude>18 then return false end
        if not quiet then charge(j,actor,age/j.warrenLead) end
        return true
    end
    if not j.struck then
        j.struck=true
        if j.center and elapsed<.20 then stamp(actor,j.center,j.start+age,j.warren) end
    end
    if j.wave then
        -- The original four perimeter arcs and the exact owner radius stay intact.
        if not Ribbon.quake(j,elapsed) then return false end
        for i=2,6 do
            local p=j.parts[i]
            local lift=if quiet then 0 else sin(pi*math.min(1,elapsed/.27))
            p.Color=if i%2==1 then iron else oxide
            p.Size+=V(0,1.34*lift,0)
            p.CFrame+=up*lift*.72
        end
        return true
    end
    local plate=j.warren=="AHav"
    local rally=j.warren=="ACbl"
    local t=elapsed/(plate and .64 or .47)
    if t>=1 then return false end
    local rise=quiet and .62 or 1-(1-t)^3
    local size=math.clamp(actor.badgeHeight or 9,6,13)*(actor.powerScale or 1)
    for i,p in j.parts do
        p.Shape=wedge
        local side=i%2==1 and -1 or 1
        local row=math.ceil(i/2)
        local at,span,color
        if plate then
            -- A hot rivet and two blue-steel shoulder plates on each side.
            at=actor.now*F(side*(.57-.29*rise)*size,(.14+.52*rise-.107*(row-1))*size,.07*size)
                *R(.22,side*(.49+.74*rise),-side*(.84-.54*rise))
            span=V(.067,.19,.27)*size
            color=if row==2 then amber elseif row==1 then steel else iron
        elseif rally then
            -- Three ascending split pennants behind the outstretched palm.
            at=actor.now*F(side*(1.07+.79*row),size*(.28+.45*rise)-.84*row,-.09*size)
                *R(.25,-side*.39,side*(.78+.32*rise))
            span=V(.47,2.91-1.36*t,1.19)
            color=if row==1 then mint elseif row==2 then sea else ivory
        else
            -- A compact upthrust only. No range boundary without owner rank.
            local center=j.center or j.origin
            at=F(center)*R(0,i*pi/3,0)*F(0,.38+2.53*sin(pi*rise),-1.66-2.61*rise)
                *R(.86*rise,.26,side*.43)
            span=V(.97,2.21,1.61)
            color=if row==2 then copper else iron
        end
        paint(p,at,span,color,(color==iron or color==steel or color==sea) and matte or neon,.13+.87*t*t)
    end
    return true
end
return Warren
