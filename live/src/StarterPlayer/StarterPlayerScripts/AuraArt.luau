local WolfBinder=require(script.Parent:WaitForChild("WolfBinderFX"))
local Cinder=require(script.Parent:WaitForChild("CinderVowFX"))
local Night=require(script.Parent:WaitForChild("TyrantFX"))
local Regent=require(script.Parent:WaitForChild("RegentFX"))
local RootElder=require(script.Parent:WaitForChild("RootElderFX"))
-- Two independent channels. Only allied artFlags authorize the ground field.
-- Visible hero design IDs authorize body energy, regardless of account rights.
local Profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local Scribe=require(script.Parent:WaitForChild("BoneScribeFX"))
local Legend=require(script.Parent:WaitForChild("AuraLegend"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Silk=require(script.Parent:WaitForChild("SilkMatronFX"))
local Aura={}
local Baked=require(script.Parent:WaitForChild("PaidAuraArt"))
local Hawk=require(script.Parent:WaitForChild("WinterHawkFX"))
local shared=game:GetService("ReplicatedStorage").Shared
local Power=require(script.Parent:WaitForChild("PowerArt"))
local Warren=require(script.Parent:WaitForChild("WarrenFX"))
local book=require(shared.SpellBook)
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local up=V(0,1,0)
local tau=math.pi*2
-- Spells.collect uses this area at all ranks of all nine sources. The three
-- allied Economy.pulseAuras use the same radius. QA checks that invariant.
local radius=book.AHad.stats[1].area/16
local tide=rgb(5,112,139)
local threads={
    [1]=ColorSequence.new(rgb(233,68,13),rgb(255,177,48)),
    [2]=ColorSequence.new(rgb(116,41,231),rgb(36,184,255)),
}
local function part(name)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=false
    p.Material=Enum.Material.SmoothPlastic
    p.Transparency=1
    return p
end
local function knot(p)
    local a=Instance.new("Attachment")
    a.Parent=p
    return a
end
local function arc(p,a,b,bend,w1,w2,color,n)
    local beam=Instance.new("Beam")
    beam.Attachment0,beam.Attachment1=a,b
    beam.CurveSize0,beam.CurveSize1=bend,bend
    beam.Width0,beam.Width1=w1,w2
    beam.Segments=n
    beam.Color=color
    beam.Transparency=NumberSequence.new(.16)
    beam.LightInfluence=0
    beam.LightEmission=.12
    beam.FaceCamera=true
    beam.Parent=p
    return beam
end
local flat=R(0,0,math.pi/2)
local untilt=R(0,0,-math.pi/2)
local function disc(p,r,alpha)
    p.Shape=Enum.PartType.Cylinder
    p.Size=V(.04,r*2,r*2)
    p.Color=tide
    p.Transparency=alpha
end
-- Fade four short accents per quadrant. Gaps remain empty even
-- during the cry pulse. The four centerlines never move radially.
local function feather(alpha,half)
    local keys={NumberSequenceKeypoint.new(0,1)}
    for i=0,3 do
        local mid=(i+.5)/4
        table.insert(keys,NumberSequenceKeypoint.new(mid-half,1))
        table.insert(keys,NumberSequenceKeypoint.new(mid,alpha))
        table.insert(keys,NumberSequenceKeypoint.new(mid+half,1))
    end
    table.insert(keys,NumberSequenceKeypoint.new(1,1))
    return NumberSequence.new(keys)
end
local primary=feather(.19,.055)
local secondary=feather(.39,.035)
local function field(r)
    local p=part("Allied aura range")
    p.Size=V(.2,.2,.2)
    local nodes,beams={},{}
    for i=1,4 do nodes[i]=knot(p) end
    for i=1,4 do
        local b=arc(p,nodes[i],nodes[i%4+1],r*.55228475,.38,.38,threads[1],32)
        b.FaceCamera=false
        b.LightEmission=.16
        b.Transparency=primary
        beams[i]=b
    end
    return {p=p,beams=beams,nodes=nodes,r=r}
end
local function fitField(j,u)
    j.tags=u.tags
    j.r=if u.tags and u.tags.Aoar then book.Aoar.stats[1].area/16 else radius
    local rows,color=Legend.read(u.tags)
    j.rows=rows
    j.sample,j.overlap=nil,nil
    local team=if u.t==1 then rgb(233,168,68) else rgb(151,101,235)
    local gradient=ColorSequence.new({
        ColorSequenceKeypoint.new(0,team),ColorSequenceKeypoint.new(.19,color),
        ColorSequenceKeypoint.new(.81,color),ColorSequenceKeypoint.new(1,team),
    })
    for _,b in j.beams do
        b.Color=gradient
        b.CurveSize0,b.CurveSize1=j.r*.55228475,j.r*.55228475
    end
    Legend.fit(j)
end
-- A small translucent floor seal, with no upright beam or floating wings.
local function seal()
    return {p=part("Allied aura received"),seal=true}
end
local function fitSeal(j,u)
    local r=if u.source then 1.75 elseif u.hero then 1.32 else .94
    disc(j.p,r,if u.source then .74 else .64)
    j.p.Color=if u.cry then rgb(255,155,55) elseif u.t==1 then rgb(14,180,161) else rgb(100,124,244)
    j.sample=nil
end
-- FootSurface intentionally excludes paving. Use the common walk plane
-- there and sample raised snow at the source and eight boundary positions.
local function ground(x,z)
    return math.max(.54,(Surface.height(x,z) or .42)+.12)
end
local function terrain(j,center,now)
    if j.sample and now-j.sample<.12 and (center-j.sampleAt).Magnitude<2 then return end
    j.sample,j.sampleAt=now,center
    local y=ground(center.X,center.Z)
    j.height=y
    if not j.nodes then return end
    for i=1,4 do
        local angle=i*math.pi/2
        local rimHeight=y
        for offset=-1,1 do
            local q=angle+offset*math.pi/4
            rimHeight=math.max(rimHeight,ground(center.X+j.r*math.sin(q),center.Z+j.r*math.cos(q)))
        end
        -- Beam width lies in the ground plane. X is tangent, Y radial.
        j.nodes[i].CFrame=untilt*R(0,angle,0)*F(0,rimHeight-y+.065,j.r)*R(math.pi/2,0,0)
    end
end

-- A soft mantle in the camera plane. Broad color lives behind the
-- silhouette. Only the narrow edge light and motes reach the foreground.
local veil=NumberSequence.new({
    NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.24,.74),
    NumberSequenceKeypoint.new(.57,.57),NumberSequenceKeypoint.new(.84,.81),
    NumberSequenceKeypoint.new(1,1),
})
local edge=NumberSequence.new({
    NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.33,.29),
    NumberSequenceKeypoint.new(.76,.47),NumberSequenceKeypoint.new(1,1),
})
local function mantle()
    local p=part("Hero energy")
    local nodes,beams={},{}
    for i=1,6 do nodes[i]=knot(p) end
    for i=1,3 do beams[i]=arc(p,nodes[i*2-1],nodes[i*2],1,.5,.5,threads[1],12) end
    local e=Instance.new("ParticleEmitter")
    e.Enabled=false
    e.LockedToPart=true
    e.LightInfluence=0
    e.LightEmission=.32
    e.Shape=Enum.ParticleEmitterShape.Sphere
    e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
    e.Speed=NumberRange.new(1.35,2.7)
    e.EmissionDirection=Enum.NormalId.Top
    e.Lifetime=NumberRange.new(.52,.78)
    e.Size=NumberSequence.new(.66,.08)
    e.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.09),
        NumberSequenceKeypoint.new(.66,.27),NumberSequenceKeypoint.new(1,1),
    })
    e.Parent=p
    return {p=p,nodes=nodes,beams=beams,sparks=e}
end
local function fitMantle(j,u)
    j.scale=u.actor.powerScale or 1
    local h=math.clamp(u.actor.badgeHeight or 9,6.5,13)*j.scale
    j.h=h
    j.power=u.tier=="Legendary" and 2 or 1
    j.p.Size=V(.7,.6,.7)*h
    j.sparks.Color=threads[u.t]
    j.sparks.Brightness=1.25*j.power
    j.sparks.Rate=5*j.power
    local motif=Profiles.get(u.actor)
    local span=motif and motif.span or 1
    local lift=motif and motif.lift or .18
    local tilt=motif and motif.spin or 1
    j.spin=tilt
    local color=threads[u.t]
    local r=h*(.17+.08*span)
    for i,b in j.beams do
        local a,z=j.nodes[2*i-1],j.nodes[2*i]
        local side=i==1 and -1 or 1
        if i<3 then
            a.CFrame=F(side*r*.64,-h*.43,-.07*h)*R(0,0,1.57-side*.68)
            z.CFrame=F(side*r*.49,h*(.4+.09*lift),-.07*h)*R(0,0,1.57+side*.98)
        else
            a.CFrame=F(-r,-h*.23,-.19*h)*R(0,0,-.41*tilt)
            z.CFrame=F(r,h*.17,-.19*h)*R(0,0,.32*tilt)
        end
        b.Color=color
        b.Transparency=veil
        b.LightEmission=.48
        b.Width0,b.Width1=.31*h,.16*h
        b.CurveSize0,b.CurveSize1=.4*h,.36*h
        b.Brightness=1.1*j.power
        if j.power==2 and not input.TouchEnabled then
            j.fringe=j.fringe or {}
            local tip=j.fringe[i]
            if not tip then
                tip=arc(j.p,a,z,1,.2,.2,color,12)
                tip.Transparency=edge
                tip.LightEmission=.39
                j.fringe[i]=tip
            end
            tip.Color=color
            tip.CurveSize0,tip.CurveSize1=.46*h,.4*h
            tip.Width0,tip.Width1=.038*h,.004*h
            tip.Enabled=true
        elseif j.fringe then j.fringe[i].Enabled=false end
    end
end

-- In the battlefield camera frame +Z faces the viewer. Keep the fire
-- outboard of the chest, but in front of capes and the wide wing rigs.
-- Reuse the showroom's pool factory without changing its preview style.
local fireEdge=NumberSequence.new({
    NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.19,.22),
    NumberSequenceKeypoint.new(.49,.09),NumberSequenceKeypoint.new(.79,.38),
    NumberSequenceKeypoint.new(1,1),
})
local flameBase={rgb(211,49,6),rgb(86,21,210)}
local flamePeak={rgb(255,175,23),rgb(23,188,255)}
local flameCore={rgb(255,244,135),rgb(134,255,255)}
-- Base X,Y, tip X,Y, width, initial bend and return angle in the view plane.
local tongues={
    {.15,-.35,.29,.36,.178,.96,.62},
    {.18,-.27,.235,.19,.102,.66,.89},
    {.23,-.16,.355,.415,.163,.78,.55},
    {.145,-.37,.315,.055,.106,1.16,.76},
}
local Veil=require(script.Parent:WaitForChild("VeilWalkerFX"))
-- One handler per occupied body slot. E002 belongs to Wolf Binder only
-- when its public hero identity was verified during snapshot sync.
local function bodyStyle(a)
    if a.stand or a.retired then return end
    if Night.active(a) then return Night end
    if a.code=="HC22" then return Regent end
    if a.code=="EC02" then return RootElder end
    if WolfBinder.active(a) then return WolfBinder end
    if Warren.active(a) then return Warren end
    if Veil.active(a) then return Veil end
    if Scribe.active(a) then return Scribe end
    if Cinder.active(a) then return Cinder end
    if a.code=="HC33" then return Hawk end
    if Silk.active(a) then return Silk end
end
local function fitBody(j,row)
    local d=Profiles.get(row.actor)
    local team=row.t
    j.auraCode=row.auraCode
    j.power=row.tier=="Legendary" and 2 or 1
    j.span=d and d.span or 1
    j.lift=d and d.lift or .18
    j.phase=(row.id%17)*.61+(d and d.spin or 0)
    j.scale,j.lastFlame,j.mode=nil,nil,nil
    local accent=d and d.high or flamePeak[team]
    local shell=ColorSequence.new({
        ColorSequenceKeypoint.new(0,flameBase[team]),
        ColorSequenceKeypoint.new(.55,flamePeak[team]),
        ColorSequenceKeypoint.new(1,accent),
    })
    local core=ColorSequence.new(accent,flameCore[team])
    for i=1,4*j.power do
        local a,b=2*i-1,2*i
        if not j.beams[i] then
            j.nodes[a],j.nodes[b]=knot(j.p),knot(j.p)
            j.beams[i]=arc(j.p,j.nodes[a],j.nodes[b],1,1,1,shell,7)
        end
        local line=j.beams[i]
        local inside=(i-1)%4>=2
        line.Color=inside and core or shell
        line.Transparency=fireEdge
        line.LightEmission=inside and .48 or .18
        line.Brightness=inside and 2.35 or 1.64
        line.Segments=7
    end
    local e=j.sparks
    e.Color=core
    e.Rate=9*j.power
    e.Size=NumberSequence.new(.48,.055)
    e.Acceleration=V(0,7,0)
    e.Speed=NumberRange.new(3,5)
    e.Brightness=2.1
    e.Lifetime=NumberRange.new(.34,.55)
    j.style=if j.power==2 then bodyStyle(row.actor) else nil
    if j.style then j.style.fit(j,row.actor) end
end
local function drawBody(j,view,center,now,still,mobile,parent)
    local k=j.actor.powerScale or 1
    if k~=j.scale then
        j.h=math.clamp(j.actor.badgeHeight or 9,6.5,13)*k
        j.p.Size=V(.59,.51,.57)*j.h
        j.scale,j.lastFlame=k,nil
    end
    local h=j.h
    j.p.CFrame=F(center+up*(.46*h))*view
    local count=(if mobile or j.crowded then 2 else 4)*j.power
    local baked=Baked.show(j,j.auraCode,j.tier,parent,center,h,now,still)
    local mode=(still and -count or count)+(baked and 100 or 0)
    if mode~=j.mode then
        for i,b in j.beams do b.Enabled=not baked and i<=count end
        j.mode,j.lastFlame=mode,nil
    end
    local emit=not (baked or still or mobile or j.crowded)
    if emit~=j.sparks.Enabled then
        j.sparks.Enabled=emit
        if not emit then j.sparks:Clear() end
    end
    if j.style then return j.style.body(j,center,view,now,still,count) end
    -- Follow the actor every frame, resample the local curl at most 15 Hz.
    if j.lastFlame and (still or now-j.lastFlame<.065) then return end
    j.lastFlame=now
    for i=1,count do
        local n=math.ceil(i*.5)
        local side=i%2==0 and 1 or -1
        local f=tongues[n]
        local phase=j.phase+i*2.04+now*(4.25+n*.74)
        local rise=still and 0 or math.sin(phase)
        local curl=still and 0 or math.cos(phase)
        local width=h*f[5]*(1+.11*rise)
        local z=h*(.35+.011*n)
        local x=f[3]*j.span+.029*curl
        local y=f[4]+.22*(j.lift-.18)+.062*rise
        j.nodes[2*i-1].CFrame=F(side*h*f[1],h*f[2],z)*R(0,0,1.571-side*f[6])
        j.nodes[2*i].CFrame=F(side*h*x,h*y,z)*R(0,0,1.571+side*(f[7]+.36*curl))
        local b=j.beams[i]
        b.CurveSize0,b.CurveSize1=.32*h,.18*h
        b.Width0,b.Width1=width,.004*h
    end
end

-- One small, stationary escutcheon. A cyan open crest means spell
-- immunity. Amber inlay is reserved for full invulnerability.
local wardTint={
    ColorSequence.new(rgb(40,95,244),rgb(66,249,255)),
    ColorSequence.new(rgb(239,90,16),rgb(255,237,89)),
}
local outline={{0,.53},{.43,.32},{.36,-.14},{0,-.55},{-.36,-.14},{-.43,.32}}
local function ward()
    local p=part("Active protection")
    p.Size=V(.15,.15,.15)
    local nodes,lines={},{}
    for i=1,10 do nodes[i]=knot(p) end
    local function stroke(i,a,b)
        lines[i]=arc(p,nodes[a],nodes[b],0,.1,.1,wardTint[1],5)
    end
    for i=1,6 do stroke(i,i,i%6+1) end
    stroke(7,1,7)
    stroke(8,7,4)
    stroke(9,8,9)
    stroke(10,9,10)
    return {p=p,nodes=nodes,lines=lines}
end
local function fitWard(j,u)
    j.scale=u.actor.powerScale or 1
    j.h=math.clamp((u.actor.badgeHeight or 8)*j.scale,4.5,16)
    local size=if u.troop then 1.36 else math.clamp(.286*j.h,1.96,3.25)
    local n=j.nodes
    for i,point in outline do
        local angle=if i==2 or i==3 then -math.pi/2 elseif i==5 or i==6 then math.pi/2 else 0
        n[i].CFrame=F(point[1]*size,point[2]*size,0)*R(0,0,angle)
    end
    n[7].CFrame=F(0,.23*size,0)
    n[8].CFrame=F(-.21*size,.15*size,.05)
    n[9].CFrame=F(0,-.12*size,.05)
    n[10].CFrame=F(.21*size,.15*size,.05)
    for i,b in j.lines do
        local face=i==7 or i==8
        b.Enabled=i<=6 or (not u.troop and (face or u.ward==2))
        b.Color=wardTint[u.ward]
        b.Brightness=if face then .76 else 1.34
        b.Width0=size*(if i==8 then .78 elseif i>8 then .083 else .062)
        b.Width1=size*(if i==7 then .78 else .055)
        b.Transparency=NumberSequence.new(if face then .56 else .08)
        b.CurveSize0=if i==3 or i==5 then .18*size else 0
        b.CurveSize1=if i==2 or i==4 then .18*size else 0
    end
end
local shields,wards,escorts,units={},{},{},{}
local fields,seals,bodies={},{},{}
local sources,allies,heroes={},{},{}
local root,cry,cast
local function release(j)
    Baked.detach(j)
    if j.board then j.board.Enabled=false end
    if j.sparks then
        if j.style and j.style.detach and (j.style~=Warren or j.warrenTrail) then
            j.style.detach(j)
        end
        j.style,j.night=nil,nil
        j.sparks.Enabled=false
        j.sparks:Clear()
    end
    j.p.Parent=nil
    j.actor=nil
end
function Aura.clear()
    if cry then release(cry) end
    for _,list in {fields,seals,bodies,shields,escorts} do
        for _,j in list do if j.actor then release(j) end end
    end
    table.clear(sources)
    table.clear(allies)
    table.clear(heroes)
    table.clear(wards)
    table.clear(units)
    root,cast=nil,nil
end
local function nearer(a,b) return a.score<b.score or a.score==b.score and a.id<b.id end
local function bind(pool,rows,limit,make,fit)
    table.sort(rows,nearer)
    local n=math.min(limit,#rows)
    -- Preserve the emitter and its live particles when visible heroes
    -- exchange distance order. Match retained actors before reusing slots.
    for i=#pool+1,n do pool[i]=make(radius) end
    for i=1,n do
        for k=1,#pool do
            if pool[k].actor==rows[i].actor then
                pool[i],pool[k]=pool[k],pool[i]
                break
            end
        end
    end
    for i=1,math.max(n,#pool) do
        local j=pool[i]
        if i>n then
            if j.actor then release(j) end
            continue
        end
        local u=rows[i]
        if j.actor~=u.actor or j.tier~=u.tier or (j.sparks and j.auraCode~=u.auraCode) or (j.seal and j.source~=u.source) or j.team~=u.t or (j.lines and j.ward~=u.ward) or (j.seal and j.cry~=u.cry)
            or (j.nodes and j.r and not Legend.same(j.tags,u.tags)) then
            if j.actor then release(j) end
            if fit then fit(j,u) end
            j.ward,j.cry,j.troop=u.ward,u.cry,u.troop
            j.actor,j.tier,j.source,j.team=u.actor,u.tier,u.source,u.t
        end
    end
    table.clear(rows)
end
local function valid(a)
    return a and a.m and a.m.Parent and not a.retired
end
function Aura.consider(s,u,a,mask,distance)
    if not valid(a) or u.building or u.code=="efon" or not u.hp or u.hp<=0 or (u.t~=1 and u.t~=2) then return end
    local own=s.self and s.self.uid==u.uid
    if own and (not s.self.alive or s.self.selecting) then return end
    local tier=Power.tier(s,u)
    -- Visible mirror units carry the same public appearance code. Do
    -- not distinguish the original by giving it a unique cosmetic mantle.
    if not u.hero and s.self and s.self.t~=u.t then tier=tiers.byCode[u.code] end
    local ward=0
    if s.self and s.self.t==u.t then
        local raw=s.artFlags and s.artFlags[tostring(u.uid)] or 0
        if bit32.band(raw,16384)~=0 then ward=2 elseif bit32.band(raw,8192)~=0 then ward=1 end
    end
    local active=s.self and u.t==s.self.t and bit32.band(mask,3072) or 0
    local paid=tier=="Pass" or tier=="Legendary"
    local buff=active==0 and s.self and s.self.t==u.t and bit32.band(s.artFlags and s.artFlags[tostring(u.uid)] or 0,32768)~=0
    local tagged=s.self and u.t==s.self.t and s.artFlags and s.artFlags.sources
    local tags=tagged and tagged[tostring(u.uid)] or nil
    if a.code=="EC02" and paid then RootElder.observe(a,s,tags) end
    if Cinder.active(a) then Cinder.status(a,tags,own and s.self) end
    local source=active==1024 or (tags and tags.Aoar==1) or false
    if not source and active==0 and not paid and ward==0 and not buff then return end
    local row={id=u.uid,actor=a,t=u.t,tier=tier,hero=u.hero,source=source,
        score=distance-(own and 500 or u.hero and 120 or 0)-(source and 25 or 0)}
    if u.code=="HC33" then
        a.hawkHorizon=source and tags and tags.AEar or nil
        a.hawkBarbStart=if bit32.band(mask,32)~=0 then a.hawkBarbStart or os.clock() else nil
    end
    if source then row.tags=tags table.insert(sources,row) end
    if active~=0 then table.insert(allies,row) end
    if paid then
        local code=u.code
        -- Alternate forms retain the public identity already visible in the roster.
        if tiers.byCode[code]~=tier and u.hero then
            for _,hero in s.heroes or {} do
                if hero.uid==u.uid and hero.t==u.t and hero.alive then
                    code=hero.code
                    break
                end
            end
        end
        row.auraCode=code
        table.insert(heroes,row)
    end
    if buff then row.cry=true table.insert(allies,row) end
    if ward>0 then
        row.ward,row.troop=ward,not u.hero
        table.insert(u.hero and wards or units,row)
        return true,paid
    end
end
-- War Cry is a one-time application. A zero cooldown writes the cast
-- timestamp directly. Require a fresh owner deadline, live power bit,
-- and the matching public stationary burst before drawing a fixed pulse.
function Aura.sync(parent,old,s,actor,team,actors)
    root,cast=parent,nil
    local mobile=input.TouchEnabled
    bind(fields,sources,mobile and 2 or 5,field,fitField)
    bind(seals,allies,mobile and 12 or 20,seal,fitSeal)
    bind(bodies,heroes,mobile and 6 or 10,mantle,fitBody)
    bind(shields,wards,5,ward,fitWard)
    bind(escorts,units,mobile and 2 or 3,ward,fitWard)
    local me=s.self
    if cry and cry.actor and (not valid(cry.actor) or not me or me.selecting) then release(cry) end
    -- Confirmed one-shot center. Owner deadline handling below remains
    -- available with the earlier sender. Never follow a moving buff recipient.
    if old and me and not me.selecting and actors then
        for _,row in me.ground or {} do
            local caster=actors[row[1]]
            if row[4]=="cry" and valid(caster) and caster.artTeam==me.t then
                cast={x=row[2],y=row[3],team=team,r=book.ACro.stats[1].area/16,actor=caster}
                return
            end
        end
    end
    if not old or not old.self or not valid(actor) or not me or not me.alive or me.selecting
        or not old.self.abilityCodes or old.self.uid~=me.uid or not old.self.alive or old.self.code~=me.code
        or bit32.band(s.artFlags and s.artFlags[tostring(me.uid)] or 0,2)==0 then return end
    for i,id in me.abilityCodes or {} do
        if id~="ACro" and id~="Aroa" then continue end
        local cd=me.cds and (me.cds[i] or me.cds[tostring(i)])
        local prior=old.self.cds and (old.self.cds[i] or old.self.cds[tostring(i)])
        if cd and prior and cd>prior and cd>old.time and cd<=s.time and old.self.abilityCodes[i]==id then
            cast={x=math.round(me.x),y=math.round(me.y),team=team,r=book[id].stats[1].area/16,actor=actor}
        end
    end
end
function Aura.burst(at,team)
    if not cast or team~=cast.team or math.round(at.X*16)~=cast.x or math.round(-at.Z*16)~=cast.y then return false end
    if not cry then
        cry=field(cast.r)
        local r=book.ACro.stats[1]
        cry.rows={{"sword",string.format("+%g%% damage  %gs",100*r.a,r.dur)}}
        Legend.fit(cry)
    end
    cry.actor,cry.start,cry.at=cast.actor,os.clock(),at
    cry.sample=nil
    for _,b in cry.beams do b.Color=ColorSequence.new(rgb(215,94,36),rgb(255,185,61)) end
    cast=nil
    return true
end
local function pose(j,kind,now,still,mobile)
    local a=j.actor
    if not a then return end
    if not valid(a) then release(j) return end
    local center=a.now.Position
    local cam=workspace.CurrentCamera
    local view=cam and cam.CFrame.Rotation or F()
    if kind=="shield" then
        if j.scale~=(a.powerScale or 1) then fitWard(j,j) end
        j.p.CFrame=F(center+up*(.42*j.h))*view*F(.268*j.h,0,.29*j.h)
    elseif kind=="body" then
        drawBody(j,view,center,now,still,mobile,root)
    elseif kind=="seal" then
        terrain(j,center,now)
        j.p.CFrame=F(center.X,j.height+.04,center.Z)*flat
    else
        local light=if still then 1 else 1+.07*math.sin(now*2)
        if kind=="cry" then
            local t=(now-j.start)/.55
            if t>=1 or t<0 then release(j) return end
            center=j.at
            light*=1-t*t
        end
        terrain(j,center,now)
        j.p.CFrame=F(center.X,j.height,center.Z)*flat
        for _,beam in j.beams do beam.Brightness=light end
    end
    if j.p.Parent~=root then j.p.Parent=root end
end
-- Overlapping sources retain their own radii but use shorter, softer accents.
local function drawFields(now,still,mobile)
    local camera=workspace.CurrentCamera
    local first,firstWidth,firstHeight
    local shown=0
    if cry and cry.actor and cry.board then
        cry.board.Enabled=false
        if camera and cry.at then
            local pos,onScreen=camera:WorldToViewportPoint(cry.at)
            if onScreen then
                cry.board.StudsOffsetWorldSpace=up*1.8
                cry.board.Enabled=true
                first,firstWidth,firstHeight=pos,cry.width,21
                shown=1
            end
        end
    end
    for i,j in fields do
        if not valid(j.actor) then
            if j.actor then release(j) end
            continue
        end
        local center=j.actor.now.Position
        local overlap,same=false,false
        for k=1,i-1 do
            local prior=fields[k]
            if not prior.actor then continue end
            local delta=(center-prior.actor.now.Position).Magnitude
            if delta<j.r+prior.r then overlap=true end
            if delta<.01 and j.r==prior.r then same=true end
        end
        if same then
            j.p.Parent=nil
            j.board.Enabled=false
            continue
        end
        if j.overlap~=overlap then
            j.overlap=overlap
            for _,b in j.beams do b.Transparency=overlap and secondary or primary end
        end
        pose(j,"field",now,still,mobile)
        local visible=false
        if camera and shown<(mobile and 1 or 2) then
            local back=-camera.CFrame.LookVector
            local axis=V(back.X,0,back.Z)
            local offset=if axis.Magnitude>.01 then axis.Unit*4.9 else V(0,0,4.9)
            local pos,onScreen=camera:WorldToViewportPoint(j.p.CFrame.Position+offset)
            local height=20
            if onScreen and (not first or math.abs(pos.X-first.X)>(firstWidth+j.width)*.5+6
                or math.abs(pos.Y-first.Y)>(firstHeight+height)*.5+8) then
                first,firstWidth,firstHeight=pos,j.width,height
                visible=true
                shown+=1
                j.board.StudsOffsetWorldSpace=offset+up*.85
            end
        end
        j.board.Enabled=visible
    end
end

function Aura.draw(now)
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local mobile=input.TouchEnabled
    drawFields(now,still,mobile)
    for _,j in seals do pose(j,"seal",now,still,mobile) end
    for _,j in escorts do pose(j,"shield",now,still,mobile) end
    for _,j in shields do pose(j,"shield",now,still,mobile) end
    -- Priority order comes from bind. Drop extra layers on stacked actors
    -- while keeping both sides of each silhouette visible.
    local camera=workspace.CurrentCamera
    for i,j in bodies do
        j.crowded=false
        if j.actor and camera then
            local pos=j.actor.now.Position
            for k=1,i-1 do
                local other=bodies[k].actor
                if not other then continue end
                local diff=other.now.Position-pos
                if math.abs(diff:Dot(camera.CFrame.RightVector))<4.2
                    and math.abs(diff:Dot(camera.CFrame.UpVector))<5 then
                    j.crowded=true
                    break
                end
            end
        end
        pose(j,"body",now,still,mobile)
    end
    if cry then pose(cry,"cry",now,still,mobile) end
end
-- Fixed showroom anchors share the cosmetic mantle only. No combat
-- collector, terrain field, account, or render-step connection is involved.
function Aura.gallery(station,base,parent)
    local tier=tiers.byCode[station.code]
    if tier~="Pass" and tier~="Legendary" then return end
    local legendary=tier=="Legendary"
    local j=mantle()
    local actor={code=station.code,visualTier=tier,badgeHeight=legendary and 9 or 8}
    fitMantle(j,{actor=actor,tier=tier,t=station.side})
    local center=base*F(0,j.h*.48,0)
    j.p.CFrame=center
    j.p.Parent=parent
    local phase=station.x*.005
    if legendary then
        j.sparks.Speed=NumberRange.new(5,9)
        j.sparks.Acceleration=V(0,6,0)
        j.sparks.Size=NumberSequence.new(.36,.03)
        -- Taper two existing rising ribbons into tongues of light.
        for i=1,2 do
            local beam=j.beams[i]
            beam.Width1=.12
            beam.LightEmission=.8
            local side=i==1 and -1 or 1
            j.nodes[2*i].CFrame=F(side*1.3,5.5,-.65)*R(0,0,1.57+side*.55)
        end
    end
    local active
    return function(now)
        local cam=workspace.CurrentCamera
        if not cam then return end
        local point,shown=cam:WorldToViewportPoint(center.Position)
        local close=shown and point.Z<=(input.TouchEnabled and 60 or 85)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
        local motion=close and not still
        if motion~=active then
            active=motion
            j.sparks.Enabled=motion and not input.TouchEnabled
            if not j.sparks.Enabled then j.sparks:Clear() end
            if not motion then
                j.p.CFrame=center
                for _,beam in j.beams do beam.Brightness=1.1*j.power end
            end
        end
        if not motion then return end
        local wave=math.sin(now*3+phase)
        j.p.CFrame=F(center.Position)*cam.CFrame.Rotation*F(0,.15*wave,0)
        if legendary then
            for i=1,2 do
                local flame=j.beams[i]
                local shimmer=math.sin(now*8+phase+i*3)
                flame.Brightness=2.2+.34*shimmer
                flame.CurveSize0=j.h*(.4+.06*shimmer)
            end
        end
    end
end
return Aura
