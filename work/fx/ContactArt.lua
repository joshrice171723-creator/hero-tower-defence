local WolfBinder=require(script.Parent:WaitForChild("WolfBinderFX"))
local Cinder=require(script.Parent:WaitForChild("CinderVowFX"))
local Night=require(script.Parent:WaitForChild("TyrantFX"))
local Regent=require(script.Parent:WaitForChild("RegentFX"))
-- Light accents on visible character events. No owner lookup, guessed hit,
-- timer, extra mesh template, emitter or connection. Driven by Pieces.
local Profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local Veil=require(script.Parent:WaitForChild("VeilWalkerFX"))
local Art={}
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local shared=game:GetService("ReplicatedStorage").Shared
local tierModule=shared:FindFirstChild("HeroTiers")
local tiers=tierModule and require(tierModule)
local Ribbon=require(script.Parent:WaitForChild("CombatRibbons"))
local Pulse=require(script.Parent:WaitForChild("CombatPulse"))
local weapons=require(script.Parent:WaitForChild("WeaponFX"))
local HeroFX=require(script.Parent:WaitForChild("HeroAbilityFX"))
local Warren=require(script.Parent:WaitForChild("WarrenFX"))
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local clamp,abs=math.clamp,math.abs
local sun,moon=rgb(255,159,25),rgb(159,82,255)
local white,fire,ice=rgb(255,246,198),rgb(255,75,24),rgb(28,188,255)
local spell={frost=ice,fire=fire,heal=rgb(50,240,160),poison=rgb(167,215,26),
    control=rgb(253,66,122),guard=rgb(58,126,255),storm=rgb(170,118,255)}
local slots={}
local center,root,part,stamp,clock,lastDraw,mine
local cursor,quota=0,0
local accents,bends=0,0
local function release(j)
    if j.warrenEmitter then Warren.detachBurst(j) end
    if j.night then Night.release(j) end
    Ribbon.release(j)
    j.p.Parent=nil
    j.veilPrint=nil
    j.birth,j.actor,j.base=nil,nil,nil
end
local due={}
local contactClock,round
local function clear()
    table.clear(due)
    contactClock,round=nil,nil
    for _,j in slots do if j.birth then release(j) end end
    Night.reset()
    center,stamp,clock,lastDraw,mine=nil,nil,nil,nil,nil
    cursor,quota=0,0
end
local function near(x)
    return center and vector.magnitude(center-x)<78
end
function Art.sync(s,focus,parent,make,t)
    if s.phase~="fight" or not s.time then
        if center then clear() end
        return
    end
    if stamp and (s.time<stamp or t-clock>.75) then clear() end
    if not center then quota=16 end
    center,root,part,stamp,clock=focus,parent,make,s.time,t
    mine=s.self and s.self.uid
    accents,bends=0,0
    -- Discard hidden or replaced actors before the next draw.
    for _,j in slots do
        local a=j.actor
        if a and (a.retired or not a.m.Parent or not near(a.now.Position)) then release(j) end
    end
end
local function take(t,life,actor,kind,index,color,point)
    if quota<=0 then return end
    -- Six slots remain available for the local player. In a dense skirmish
    -- crowd accents yield first, with no growth past the 30-slot pool.
    local localUnit=actor and mine and actor.motionId==mine
    if not localUnit and quota<=3 then return end
    local cap=if localUnit then 30 else 24
    local slot
    for _=1,cap do
        cursor=cursor%cap+1
        local j=slots[cursor]
        if not j then
            local p=part(nil,V(.1,.1,.1),F(),color,Enum.Material.Neon)
            p.Name="Contact accent"
            j={p=p}
            slots[cursor]=j
        end
        if not j.birth or t-j.birth>=j.life then slot=j break end
    end
    if not slot then quota=localUnit and 0 or math.min(3,quota) return end
    if slot.warrenEmitter then Warren.detachBurst(slot) end
    if slot.night then Night.release(slot) end
    if slot.cinderBurst then Cinder.release(slot) end
    if slot.lines then Ribbon.release(slot) end
    quota-=1
    slot.veilPrint=nil
    slot.pin,slot.direction,slot.ground=nil,nil,nil
    slot.birth,slot.life,slot.actor,slot.kind,slot.index=t,life,actor,kind,index
    slot.base=point
    slot.p.Shape=Enum.PartType.Block
    slot.p.Material=Enum.Material.Neon
    slot.p.Color=color
    return slot
end
function Art.veilMark(job,now)
    if near(job.b) and near(job.veil.now.Position) then Veil.mark(job,now,take) end
end
local function burst(kind,point,actor,t,count)
    if quota<=0 or not near(point) then return end
    local color=spell[kind] or (actor and actor.artTeam==2 and moon or sun)
    for i=1,count do
        local j=take(t,kind=="hit" and .17 or .32,actor,kind,i,
            i==1 and white or color,point)
        if not j then break end
        j.angle=(actor and actor.motionId or 0)*2.39996+i*6.283185/count
    end
end
-- Main.fx supplies endpoints, not a skill or a victim. A shared burst may
-- also be a crit or a buff. Keep it neutral and never draw a range circle.
local snow=rgb(194,241,255)
local imprint={burst=snow,blast=white,frost=ice,fire=fire,poison=spell.poison,storm=spell.storm}
local slate=rgb(40,56,89)
local cinder=rgb(100,38,36)
function Art.ground(kind,from,at,t)
    if not near(at) or vector.magnitude(at-from)>=.01 then return end
    local hue=imprint[kind]
    if not hue then
        if spell[kind] then burst(kind,at,nil,t,5) end
        return
    end
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local pairs=if input.TouchEnabled or still then 2 else 3
    if quota<3+2*pairs then return end
    -- The incoming point is at projectile height. FootSurface covers snow
    -- and pack. Use the existing BattleArt floor on excluded paving.
    local point=V(at.X,(Surface.height(at.X,at.Z) or .36)+.085,at.Z)
    for _,j in slots do
        if j.birth and j.ground==kind and t-j.birth<.09 and vector.magnitude(j.base-point)<.5 then return end
    end
    local radial=kind=="burst" or kind=="blast"
    local life=if still then .28 elseif radial then .42 elseif kind=="fire" then .49 else .54
    local yaw=at.X*.57+at.Z*.31
    for i=1,pairs do
        local angle=yaw+i*math.pi*2/pairs
        local a=take(t,life,nil,"print",1,hue,point)
        if not a then break end
        local b=take(t,life,nil,"print",2,if kind=="fire" then cinder else slate,point)
        if not b then release(a) break end
        a.angle,b.angle=angle,angle
        a.ground,b.ground=kind,kind
        a.still,b.still=still,still
    end
end

-- Three disconnected crests open away from the impact. The dark underside
-- reads against snow. Each pair then breaks into a short-lived fracture,
-- coal, spatter or fork. Never follow a moving actor or a cast cursor.
local function imprintFrame(j,age)
    if not near(j.base) then release(j) return end
    local p,k=j.p,j.ground
    local bright=j.index==1
    local f=F(j.base)*R(0,j.angle,0)
    local radial=k=="burst" or k=="blast"
    local t=if j.still then 1 else math.min(1,age/.42)
    local u=1-(1-t)^3
    local r=if radial then 5.2 else 3.55
    if t<1 then
        local w=if bright then .38 else .63
        local crest=.58+r*u
        p.Size=V(1.14*crest,.1,w*(1-.53*t))
        p.CFrame=f*F(0,if bright then .056+.26*math.sin(t*math.pi) else 0,
            -crest+(bright and 0 or .24))
        p.Transparency=.09+.89*t^3
    else
        local fade=if j.still then age else (age-.42)/.58
        local lift=if j.still then 0 else math.sin(math.pi*fade)
        local x=if bright then 0 else .22
        if k=="fire" or k=="poison" then
            local heat=k=="fire"
            local size=if bright then .66 else 1.16
            local h=if bright then .18+lift*(heat and .85 or .34) else .05
            p.Size=V(size,.09,if heat then size*1.79 else size)
            p.CFrame=f*F(x,h,-r*.72)*R(0,heat and .36 or .79,0)
        else
            local fork=k=="storm" or k=="frost"
            local length=if bright then 2.34 else 1.53
            local bend=if fork then .72 else .37
            p.Size=V(bright and .29 or .39,.09,length*(1-.35*fade))
            p.CFrame=f*F(x,bright and .06 or 0,-r*(bright and .66 or .99))
                *R(0,bright and -.16 or bend,0)
        end
        p.Transparency=.18+.82*fade
    end
    if p.Parent~=root then p.Parent=root end
end
-- Only the public model code participates. Staff motifs come from the
-- authored equipment on the visible rig, independent of skills or inventory.
local function motif(a)
    if a.style~="staff" then return a.style end
    if a.m:FindFirstChild("Web.L",true) then return "web" end
    if a.m:FindFirstChild("Lantern",true) then return "veil" end
    if a.m:FindFirstChild("Pelt",true) then return "fang" end
    return "briar"
end

local ember=rgb(255,101,18)
local gold=rgb(255,218,74)
local violet=rgb(160,69,255)
local function glow(a,core)
    if a.artTeam==1 then return core and gold or ember end
    return core and ice or violet
end

-- Called only on the existing planted-foot crossing. Cosmetic tracks yield
-- before weapon strokes and never replay travel between snapshots.
function Art.step(a,foot,y,side,t)
    if not center or not a.legend or not near(foot.Position) or not a.m.Parent or a.retired or quota<9 then return false end
    local own=a.motionId==mine
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local n=if still or input.TouchEnabled or not own then 2 else 3
    local active=0
    for _,j in slots do
        if j.birth and j.kind=="flame" and j.actor and (j.actor.motionId==mine)==own then active+=1 end
    end
    if active+n>(own and 9 or 4) then return false end
    local f=foot*F(0,(y or .36)+.055-foot.Position.Y,0)*R(0,-side*.19,0)
    for i=1,n do
        local j=take(t,if still then .27 elseif own then .61 else .36,a,"flame",i,glow(a,i==2),f.Position)
        if not j then return i>1 end
        j.frame,j.still=f,still
        j.bootSize=clamp((a.hip or 2)/1.8,1,1.43)
        j.side=side
    end
    return true
end

local function flame(j,age)
    local p,i=j.p,j.index
    local size=j.bootSize
    local cool=j.actor.artTeam==2
    local press=math.min(1,age*7)
    if i==1 then
        -- A dark, compressed sole behind each planted boot.
        p.Material=Enum.Material.SmoothPlastic
        p.Shape=Enum.PartType.Cylinder
        p.Size=V(.07,(1.14+.29*press)*size,(1.79+.49*press)*size)
        p.CFrame=j.frame*F(0,.08,.29*size)*R(0,0,math.pi/2)
        p.Color=cool and rgb(45,37,118) or rgb(125,48,21)
        p.Transparency=.19+.81*age^2
    else
        local core=i==2
        local side=if core then j.side else -j.side
        local trail=if j.still then 0 else age
        local h=(core and 2.72 or 1.91)*size*(.63+.37*press)*(1-.64*age)
        p.Shape=Enum.PartType.Wedge
        -- Wedge tapers to local -Z. Sweep the tip up and backward.
        p.Size=V((core and .89 or .67)*size,(core and 1.09 or .85)*size,h)
        p.CFrame=j.frame*F(.26*size*side,.24+h*.29,(.7+trail*.92)*size)
            *R(0,math.pi+side*(.21+trail*.28),0)*R(.49+.46*trail,0,.19*side)
        p.Color=if core then (cool and ice or ember) else (cool and violet or gold)
        p.Transparency=.08+.92*age^2.5
        if core and mine==j.actor.motionId and not j.still then
            if p.Parent~=root then p.Parent=root end
            Ribbon.ember(j,size,age,cool)
        end
    end
end

-- One flourish per changed strike byte, at the pose's real release. Freeze
-- its frame at the weapon. Do not draw a second projectile or guess a victim.
local function signature(a,point,t)
    if not a.litStrike or a.litStrike~=a.pulse or t<a.motionContactAt then return end
    a.litStrike=nil
    if not point or t-a.motionContactAt>.105 then return end
    if Regent.active(a) then return end
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local n=if still then 2 elseif input.TouchEnabled or mine~=a.motionId then 4 else 6
    local frame=F(point)*a.now.Rotation
    for i=1,n do
        local j=take(t,still and .18 or .26,a,"crest",i,glow(a,i%2==0),point)
        if not j then break end
        a.crestPulse=a.pulse
        j.frame,j.still,j.count=frame,still,n
    end
end
local function crest(j,age)
    local p,f,k=j.p,j.frame,j.actor.legend
    local i=j.index
    local u=j.still and .46 or 1-(1-age)^2
    local side=i%2==0 and 1 or -1
    local tier=math.ceil(i/2)
    local angle=i*2*math.pi/j.count
    local width=.48-.19*u
    local profile=Profiles.get(j.actor)
    if profile then p.Color=i%2==0 and profile.high or profile.low end
    local span=(2.6-1.15*u)*(profile and profile.span or 1)
    if k=="sword" then
        local sweep=(j.actor.artTeam==1 and 1 or -1)
        f*=R(0,0,sweep*(i*.41-j.count*.205+u*.85))*F(0,1.2+1.62*u,0)*R(0,1.57,0)
        span=1.58
    elseif k=="axe" or k=="hammer" then
        local axe=k=="axe"
        f*=R(0,angle,0)*F(0,-.63*u,-(.57+2.14*u))*R(axe and -.32 or .91,axe and 1.28 or 0,0)
        width*=1.43
    elseif k=="bow" or k=="fang" then
        local wing=k=="bow"
        f*=F(side*(wing and .75*tier or .62)*u,(tier-2)*.62,-1.65*u)
            *R(wing and -.13*tier or -.48,side*(wing and .76 or .22),0)
        span*=1.26-.16*tier
    elseif k=="gun" then
        f*=R(0,0,angle+.42*u)*F(0,.53+1.1*u,-1.48*u)*R(.63,0,0)
    elseif k=="web" then
        f*=R(0,0,angle)*F(0,.9+1.4*u,-.6*u)*R(0,1.57,0)
        span=1.22+u
    elseif k=="veil" then
        f*=R(0,angle+1.86*u,0)*F(0,1.45*u,-1.75)*R(.38,1.19,0)
    else
        f*=R(0,angle,0)*F(0,1.27*u,-.83-u)*R(.96,0,.52)
    end
    -- Taper the release sparks instead of laying bars across the hand.
    p.Shape=Enum.PartType.Wedge
    p.Size=V(width,1.21*width,span)
    p.CFrame=f
    p.Transparency=.12+.88*age^1.4
end

local function flags(s,u)
    local raw=s.artFlags and (s.artFlags[tostring(u.uid)] or s.artFlags[u.uid])
    local mask=type(raw)=="number" and bit32.band(raw,127) or 0
    local me=s.self
    if me and me.uid==u.uid then
        if (me.invulnUntil or 0)>s.time or (me.magicImmuneUntil or 0)>s.time then mask=bit32.bor(mask,4) end
        if (me.stunUntil or 0)>s.time or (me.rootUntil or 0)>s.time or (me.silenceUntil or 0)>s.time
            or ((me.slowUntil or 0)>s.time and (me.slow or 0)>0) then mask=bit32.bor(mask,8) end
        if me.burn then mask=bit32.bor(mask,16) end
        if (me.frozenUntil or 0)>s.time then mask=bit32.bor(mask,128) end
    end
    return mask
end
-- Only sample a continuous visible life. Do not retain snapshots or a hidden target.
function Art.observe(a,u,s,t,motion)
    a.closeMotion=false
    if not center or not a.m or not a.m.Parent or not near(a.now.Position)
        or not u.hp or not u.maxHp or u.maxHp<=0 then
        a.accentStamp,a.accentHp,a.accentFlags=nil,nil,nil
        return
    end
    local player=mine and u.uid==mine
    if player or (a.wasHero and bends<5 and vector.magnitude(a.now.Position-center)<30) then
        a.closeMotion=true
        if not player then bends+=1 end
    end
    if a.legend==nil then
        a.legend=tiers and u.hero and tiers.isLegendary(u.code) and motif(a) or false
    end
    if a.legend and a.strike~=nil and u.strike~=a.strike and a.pulse==t then a.litStrike=t end
    if Warren.active(a) and a.litStrike==t and not a.casting and a.style=="axe"
        and (a.now.Position-center).Magnitude<50 then
        local edge,_,shoulder=Art.tip(a)
        if edge then a.edgeStart,a.edgeHub,a.cutTime=edge,shoulder,t end
    end
    if a.accentStamp==stamp then return end
    local mask=flags(s,u)
    local previous=a.accentStamp
    if previous and stamp>previous and stamp-previous<=.375 and a.accentMax==u.maxHp
        and a.accentTeam==u.t and a.accentHp>0 and u.hp>0
        and vector.magnitude(a.now.Position-a.accentPos)<18 then
        local loss=(a.accentHp-u.hp)/u.maxHp
        if loss>.001 and (not a.accentHit or t-a.accentHit>.18) then
            a.accentHit=t
            local flinch=player or accents<5
            if flinch and not player then accents+=1 end
            local receipt=Pulse.receipt(u.uid)
            if receipt then
                receipt.react=function(tick,from,flight)
                    if a.retired or not a.m.Parent or not near(a.now.Position) then return end
                    if flinch then motion.hit(a,tick,loss,not receipt.multiple and receipt.slot and receipt.slot.crit) end
                    if flight then return end -- the trace owns the impact geometry
                    local delta=from and a.now.Position-from
                    local yaw=delta and math.atan2(-delta.X,-delta.Z) or 0
                    for i=1,(input.TouchEnabled and 3 or 5) do
                        local j=take(tick,.24,a,"shatter",i,i==1 and slate or i%2==0 and gold or ember,a.now.Position)
                        if not j then break end
                        j.angle=yaw+(i-3)*.59
                    end
                end
            else
                if flinch then motion.hit(a,t,loss) end
                burst("hit",a.now.Position,a,t,a.wasHero and 4 or 2)
            end
        end
        local fresh=bit32.band(mask,bit32.bnot(a.accentFlags))
        if fresh~=0 then
            local k=if bit32.band(fresh,128)>0 then "frost" elseif bit32.band(fresh,16)>0 then "fire"
                elseif bit32.band(fresh,8)>0 then "control" elseif bit32.band(fresh,4)>0 then "guard"
                elseif bit32.band(fresh,1)>0 then "heal" else nil
            if k then burst(k,a.now.Position,a,t,4) end
        end
    end
    a.accentStamp,a.accentHp,a.accentMax,a.accentFlags=stamp,u.hp,u.maxHp,mask
    a.accentPos,a.accentTeam=a.now.Position,u.t
end

-- Read actual visible sockets after the arm transforms. Never add another
-- scale or redirect a spell to a guessed victim.
function Art.tip(a,figures)
    local r=a.legs
    if not r or not r.arms or not a.m or not a.m.Parent or a.retired then return nil end
    local key=a.style
    if key=="staff" or key=="bow" or r.staffTip or r.bowRest then
        return figures.weaponAnchor(a)
    end
    local fist=key=="fists" or key=="piston"
    local hand=if fist and a.reverse then -a.hand else a.hand
    local j=r.arms[hand]
    local off=if hand<0 then r.edgeL else r.edgeR
    if j and off and j.group.Parent then
        local joint=j.group:GetPivot()
        return (joint*off).Position,if fist then "fist" elseif key=="axe" then "axe" else "blade",joint.Position
    end
    return nil
end
-- Short strokes use the same capped pool and fade as ordinary weapon ribbons.
local function stroke(a,t,from,to,width,life,color)
    local delta=to-from
    local n=vector.magnitude(delta)
    if n<.01 then return end
    local j=take(t,life,a,"ribbon",1,color,to)
    if not j then return end
    j.width,j.span=width,n
    j.frame=CFrame.lookAt(from+delta*.5,to,if abs(delta.Y)>.97*n then V(1,0,0) else V(0,1,0))
    return j
end
function Art.pose(a,t,figures)
    if not center or not a.pulse or not a.motionContactAt or t<a.pulse or t>a.motionContactAt+.115
        or (quota<=3 and a.motionId~=mine) or not near(a.now.Position) or (a.traceAt and t-a.traceAt<.023) then return end
    local point,k,hub=Art.tip(a,figures)
    -- This native gun has a muzzle attachment but no blade socket.
    if a.code=="O00C" and a.legs and a.legs.arms and not a.retired and a.m and a.m.Parent then
        local arm=a.legs.arms[1]
        if arm and arm.group.Parent then
            local muzzle=a.legs.iconMuzzle
            if muzzle==nil then
                muzzle=arm.group:FindFirstChild("Muzzle",true)
                a.legs.iconMuzzle=muzzle or false
            end
            if muzzle and muzzle.Parent then
                point,k,hub=muzzle.WorldPosition,"muzzle",arm.group:GetPivot().Position
            end
        end
    end
    HeroFX.pose(a,point,k,t)
    local axe=Warren.active(a) and k=="axe"
    if axe then a.litStrike=nil end
    if a.legend and a.litStrike and t>=a.motionContactAt then
        signature(a,point or weapons.position(a),t)
    end
    if not point then return end
    -- Project intermediate staff arcs about the posed shoulder, not the root.
    if k=="staff" and (a.code=="Hamg" or a.code=="HC30" or a.code=="U008") then
        local arm=a.legs.arms[-1]
        if arm and arm.group.Parent then hub=arm.group:GetPivot().Position end
    end
    local fresh=a.tracePulse~=a.pulse
    if not hub then hub=a.now.Position+V(0,a.hip*1.9,0) end
    local prior,base=a.tracePoint,a.traceHub
    a.traceHub=hub
    a.tracePulse,a.tracePoint,a.traceAt=a.pulse,point,t
    if axe then return end -- BattleArt's pooled cut follows tracePoint.
    local tint=if a.artTeam==2 then moon else sun
    local profile=Profiles.get(a)
    if profile then tint=profile.high end
    local code=a.code
    -- One capped stroke between consecutive weapon samples. Never bridge a warp or new pulse.
    if k=="muzzle" or (code=="Emoo" and k=="bow") then
        if not fresh and t>=a.motionContactAt-.035 and t<=a.motionContactAt+.055 then
            local span=vector.magnitude(point-prior)
            if span>.085 and span<4 then
                stroke(a,t,prior,point,k=="muzzle" and .17 or .12,.068,tint)
            end
        end
        if k=="muzzle" then return end
    end
    if code=="EC11" and k=="fist" then
        -- Two low, outward release marks under the actual fists.
        if t>=a.motionContactAt and t-a.motionContactAt<.068 and a.traceRelease~=a.pulse then
            a.traceRelease=a.pulse
            for side=-1,1,2 do
                local arm=a.legs.arms[side]
                local socket=if side<0 then a.legs.edgeL else a.legs.edgeR
                if arm and socket then
                    local hit=(arm.group:GetPivot()*socket).Position
                    local floor=V(hit.X,a.now.Position.Y+.19,hit.Z)
                    local forward=a.now.LookVector
                    local out=V(-forward.Z,0,forward.X)*side
                    local mid=floor+forward*1.04+out*.76
                    stroke(a,t,floor,mid,.30,.135,tint)
                    stroke(a,t,mid,mid+out*1.17+forward*.33,.24,.108,tint)
                end
            end
        end
        return
    end
    if (code=="Emoo" and k=="bow") or (code=="U008" and k=="staff") then
        -- No radial sparks. Only the moving tip and the actual arrow axis.
        if t>=a.motionContactAt and t-a.motionContactAt<=.068 and a.traceRelease~=a.pulse then
            a.traceRelease=a.pulse
            local v=a.now.LookVector
            if k=="bow" then
                local j=a.legs.arms[1]
                if not j or not a.legs.bowRest then return end
                local f=j.group:GetPivot()
                v=vector.normalize((f*F(-4.44,.39,0)).Position-f.Position)
            end
            local j=stroke(a,t,point,point+v*(k=="bow" and 1.65 or 1.3),.28,.073,white)
            if j and a.legs.arms and a.legs.arms[-1] then
                j.pin=if k=="bow" then a.legs.bowRest else a.legs.staffTip
                j.direction=v
            end
        end
        return
    end
    if k=="blade" and Regent.active(a) then return end
    if k=="blade" and not a.casting and a.wasHero and (a.style=="sword" or a.style=="sunblade") then return end
    if code=="UC00" and k=="fist" then
        if fresh or t<a.motionContactAt-.037 or t>a.motionContactAt+.035 then return end
        local d=point-prior
        local n=vector.magnitude(d)
        if n<.055 then return end
        local length=1.15
        local start=point-d*math.min(1,length/n)
        if start.Y<a.now.Position.Y+a.hip or vector.dot(d,a.now.LookVector)<=0 then return end
        stroke(a,t,start,point,.32,.058,tint)
        return
    end
    if k=="bow" or k=="staff" then
        if a.traceRelease~=a.pulse and t>=a.motionContactAt and t-a.motionContactAt<=.068 then
            a.traceRelease=a.pulse
            local kind=if k=="bow" then "bow" else "staff"
            if a.crestPulse~=a.pulse then burst(kind,point,a,t,if k=="bow" then 3 else 4) end
        end
        if k=="bow" then return end
    end
    local age=t-a.pulse
    if fresh or age<(a.motionContactAt-a.pulse)*.56 or t>a.motionContactAt+.056 then return end
    -- A frame can span most of a swing. Project intermediate points onto the
    -- actual turning radius about the moving shoulder, never a line through it.
    local length=vector.magnitude(point-prior)
    if length<.25 or length>16 then return end
    local first,last=prior-base,point-hub
    local radius=vector.magnitude(first)
    local dr=vector.magnitude(last)-radius
    local n=if length>6 then 5 elseif length>2.9 then 3 else 1
    local width=if k=="axe" then .89 elseif k=="fist" then .84 elseif k=="staff" then .55 else .72
    if a.visualTier=="Legendary" then width*=if k=="axe" then 1.64 else 1.27 end
    local start=prior
    for i=1,n do
        local u=i/n
        local dest=point
        if i<n then
            local spoke=first+(last-first)*u
            if vector.magnitude(spoke)<.05 then return end
            dest=base+(hub-base)*u+vector.normalize(spoke)*(radius+dr*u)
        end
        local path=dest-start
        local span=vector.magnitude(path)
        if span<.01 or span>6 then return end
        local j=take(t,k=="axe" and .125 or .091,a,"ribbon",1,tint,dest)
        if not j then return end
        local v=path/span
        j.width,j.span=width*(.22+.78*u),span+.115
        j.frame=CFrame.lookAt(start+path*.5,dest,if abs(v.Y)>.97 then V(1,0,0) else V(0,1,0))
        start=dest
    end
end
-- One snapshot receipt, one stationary mark. Never follow a target after
-- contact, sample the cursor, or infer a victim from a swing or an HP delta.
local hues={radiance=sun,decay=moon,beam=rgb(99,87,255),guard=rgb(50,184,252),control=rgb(246,67,135)}
-- Event accents only. A short clasp never substitutes for the real stun timer.
local proc={slip=true,notch=true,clamp=true}
local function procAccent(j,age)
    local p=j.p
    local k=j.ground
    local t=if j.still then .56 else age
    local sign=j.index==1 and -1 or 1
    if k=="slip" then
        local h=(j.actor.badgeHeight or 8)*.5
        p.CFrame=F(j.base)*j.actor.now.Rotation*F(-1.86-2.7*t,h+.52*sign,.5)*R(.23,.46,-.77+.38*t)
        p.Size=V(.55,3.65-1.9*t,1.33)
    elseif k=="clamp" then
        p.CFrame=F(j.base)*R(0,j.yaw,0)*F(sign*(1.15+2.08*(1-t)^4),4.76+.31*t,0)*R(.32,sign*.66,-sign*.64)
        p.Size=V(1.15,2.2,.81)
    else
        p.CFrame=F(j.base)*R(0,j.yaw,0)*F(sign*.36,2.43+1.66*t,0)*R(.31,0,-.84)
        p.Size=V(.4,4.1-1.76*t,.78)
    end
    p.Transparency=.09+.91*age^1.5
    if p.Parent~=root then p.Parent=root end
end
local function scar(j,age)
    if not near(j.base) then release(j) return end
    if WolfBinder.receipt(j.actor,j.ground) then
        WolfBinder.scar(j,age)
        if j.p.Parent~=root then j.p.Parent=root end
        return
    end
    if j.ground=="warren" then return Warren.scar(j,age,root) end
    if j.ground=="melee" and Cinder.active(j.actor) then return Cinder.scar(j,age,root) end
    if proc[j.ground] then return procAccent(j,age) end
    local p=j.p
    local t=if j.still then .84 else 1-(1-age)^4
    local d=Profiles.get(j.actor)
    local melee=j.ground=="melee" or j.ground=="claws"
    local length=if j.heavy then 3.46 elseif melee then 2.91 else 2.73
    local reach=.85+length*t*(if j.index%2==0 then 1 else 1.25)
    local bend=if melee then (j.heavy and .18 or .74) elseif j.ground=="storm" or j.ground=="beam" then -.59 else .34
    local f=F(j.base)*R(0,j.angle,0)
    local w=if j.heavy then .96 elseif melee then .56 else .79
    if j.ground=="shift" then
        -- Four arcs of the real 200-unit secondary check. Stay on the
        -- witnessed primary contact. No assertion that another victim exists.
        local r=200/16
        local arc=r*.74
        p.Size=V(arc,.08,j.dark and .56 or .33)
        p.CFrame=f*F(0,j.dark and 0 or .14,-r*(.25+.75*t)+(j.dark and .22 or 0))
        p.Transparency=.23+.77*age*age
        if p.Parent~=root then p.Parent=root end
        if not j.dark and not j.still then Ribbon.splash(j,f,r*(.25+.75*t),age) end
        return
    end
    if d and melee then
        bend*=d.bend
        if d.cut=="knuckle" then
            f=F(j.base)*R(0,j.yaw,0)*F(j.index%2==0 and 1.24 or -1.24,0,1.8)*R(0,(j.index-2)*.29,0)
            w*=1.4
        elseif d.cut=="hook" then
            f*=R(0,d.spin*t*.82,0)
            bend+=.55*d.spin
        end
    end
    -- Only real receipts reach this path. Split the strike along its
    -- incoming axis and let bright tips kick up before settling into ice.
    local kick=0
    if d and j.actor.visualTier=="Legendary" and j.ground~="barbs" then
        w*=1.26
        if not j.dark and not j.still then kick=math.sin(math.pi*math.min(1,age*2.85)) end
        if j.ground=="melee" then
            local side=j.index%2==0 and 1 or -1
            local angle=if j.index<=2 then side*(j.heavy and .33 or .52) else side*2.32
            f=F(j.base)*R(0,j.yaw+angle+d.spin*.22,0)
            if Night.active(j.actor) then
                reach*=if j.index<=2 then .86 else .60
                w*=1.48
            else
                reach*=if j.index<=2 then 1.34 else .81
            end
            bend=side*(j.heavy and .17 or .52)*d.bend
        end
    end
    if j.ground=="claws" then
        f*=F((j.index-2.5)*.86,0,1.71)
        bend=.23
        reach=3.23*t+.95
    end
    if j.ground=="barbs" then
        f=F(j.base)*R(0,j.yaw+(j.index==1 and -.61 or .61),0)
        reach=4.18*t
        bend=.02
    end
    local stretch=reach*(if j.dark then .83 else .93)
    -- Roll each wedge onto its side. The tapered top now lies on the snow.
    p.Size=V(.095,w*(j.dark and 1.55 or 1),stretch)
    p.CFrame=f*F(j.dark and .29 or 0,j.dark and 0 or .092+kick*.39,-reach*.65)
        *R(.27*kick,j.dark and bend*.46 or bend,math.pi/2)
    p.Transparency=(j.dark and .34 or .06)+(j.dark and .66 or .94)*age^1.8
    if p.Parent~=root then p.Parent=root end
    if j.night then Night.light(j,age*j.life) end
    if not j.dark and not j.still then
        if j.ground=="melee" and Night.active(j.actor) then
            if j.index==1 then Ribbon.eclipse(j,age) end
        else
            Ribbon.scar(j,f,age,t,reach+.55)
        end
    end
end
function Art.warrenStamp(a,at,t,kind)
    if not Warren.active(a) or not near(at) or not near(a.now.Position) then return end
    -- At most one set of cooling pieces per event type, even across successive swings.
    local remaining=if input.TouchEnabled or gui.ReducedMotionEnabled
        or script.Parent:GetAttribute("ReducedMotion") then 6 else 12
    for _,j in slots do
        if not j.birth or j.ground~="warren" then continue end
        if j.warrenKind==kind or t-j.birth>=j.life then release(j) else remaining-=1 end
    end
    Warren.stamp(a,at,t,kind,take,remaining)
end
local function mark(row,a,t,witnessed)
    local kind=row[4]
    local melee=kind=="melee" or kind=="claws"
    local tier=a.visualTier
    local d=Profiles.get(a)
    local rich=tier=="Legendary"
    if melee and not rich and tier~="Pass" then return end
    local tint=if proc[kind] and d then d.high elseif kind=="barbs" then ice elseif melee and d then d.high elseif kind=="shift" then ice elseif melee then (a.artTeam==1 and sun or moon) else spell[kind] or hues[kind]
    if not tint then return end
    local x,z=row[2]/16,-row[3]/16
    local at=V(x,math.max(.36,Surface.height(x,z) or 0)+.105,z)
    if not near(at) then return end
    HeroFX.mark(row,a,at,t)
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    if Regent.active(a) and (kind=="melee" or witnessed) then
        Regent.mark(a,at,kind,t,still,take,slots,release)
        return
    end
    if Warren.active(a) and (kind=="melee" or kind=="clamp" or kind=="guard") then
        return Art.warrenStamp(a,at,t,kind)
    end
    local cinderStrike=kind=="melee" and Cinder.active(a)
    if cinderStrike then
        a.cinderImpact=t
        for _,old in slots do
            if old.actor==a and old.kind=="scar" and old.ground=="melee" then release(old) end
        end
    end
    local night=kind=="melee" and Night.active(a)
    if night then Night.imprint(a,at,t,false) end
    if night and not still then
        a.nightImpact=t
        if a.motionId==mine then Pulse.eclipse(t,at-a.now.Position) end
    end
    local simple=input.TouchEnabled or still or tier=="Free"
    local count=if simple or kind=="barbs" then 2 elseif rich then 4 else 3
    local heavy=a.style=="hammer" or a.style=="mace" or a.style=="axe" or a.style=="piston"
    local axis=at-a.now.Position
    local yaw=math.atan2(-axis.X,-axis.Z)
    if proc[kind] then
        for i=1,2 do
            local j=take(t,still and .18 or .29,a,"scar",i,i==1 and tint or d.low,at)
            if not j then return end
            j.ground,j.yaw,j.still=kind,yaw,still
            j.p.Shape=Enum.PartType.Wedge
        end
        return
    end
    local life=if still then .26 elseif rich then .49 else .36
    local wolfReceipt=WolfBinder.receipt(a,kind)
    if not simple and wolfReceipt then life=if kind=="claws" then 1.63 else 1.86 end
    for i=1,count do
        local angle=if kind=="claws" then yaw else yaw+i*math.pi*2/count+(kind=="shift" and 0 or i%2==0 and .26 or -.16)
        local extra=rich and i%2==0
        local tip=if melee and d then (a.artTeam==1 and sun or moon) elseif melee then (a.artTeam==1 and white or ice) elseif kind=="fire" then sun else white
        local accent=if extra then tip else tint
        for layer=1,(simple and 1 or 2) do
            local seconds=life
            if cinderStrike then seconds=if layer==2 then .58 elseif still then .88 else 2.05 end
            local j=take(t,seconds,a,"scar",i,layer==1 and accent or (melee and d and d.low or slate),at)
            if not j then return end
            if night and i==1 and layer==1 then Night.start(j) end
            if wolfReceipt then j.wolfSimple=simple end
            j.ground,j.angle,j.dark,j.still,j.heavy=kind,angle,layer==2,still,heavy
            j.yaw=yaw
            j.tip=if extra then tint else tip
            j.p.Shape=if kind=="shift" then Enum.PartType.Block else Enum.PartType.Wedge
            if j.dark then j.p.Material=Enum.Material.SmoothPlastic end
        end
    end
end
function Art.confirmed(s,actors,now)
    local token=s.warmup and s.warmup.token
    if not center or not contactClock or s.time<contactClock or s.time-contactClock>.375 or token~=round then
        for _,j in slots do
            if j.birth and (j.veilPrint or j.kind=="scar" or j.kind=="regent") then release(j) end
        end
        table.clear(due)
        contactClock,round=s.time,token
        return
    end
    if s.time==contactClock then return end
    contactClock=s.time
    for _,row in s.self and s.self.ground or {} do
        local a=actors[row[1]]
        if row[4]=="OC32Sky" then continue end
        if row[4]=="silkBolt" or row[4]=="silkIce" or row[4]=="silkGate" or row[4]=="silkHatch" then continue end
        if row[4]=="cry" then continue end
        if #due>=12 then break end
        if not a or not a.wasHero or not a.m.Parent or a.retired then continue end
        local delay=if row[4]=="shift" then 0 elseif row[4]=="melee" or row[4]=="claws" then clamp((a.motionContactAt or now)-now,0,.19)
            elseif (a.now.Position-V(row[2]/16,0,-row[3]/16)).Magnitude<=.4 then 0 else .17
        if row[4]=="shift" and Veil.active(a) then delay=.17 end
        if proc[row[4]] then
            local ranged=a.style=="bow" or a.style=="staff" or a.style=="gun"
            delay=if row[4]=="slip" then 0 elseif ranged then .17 else clamp((a.motionContactAt or now)-now,0,.19)
        end
        if row[4]=="guard" and Warren.active(a) and delay==0 then
            delay=clamp((a.motionContactAt or now)-now,0,.15)
        end
        if row[4]=="melee" and not a.casting and a.pulse and math.abs(now-a.pulse)<.04
            and not gui.ReducedMotionEnabled and not script.Parent:GetAttribute("ReducedMotion") then
            if Warren.active(a) then a.warrenHold=a.pulse
            elseif Cinder.active(a) then a.cinderHold=a.pulse
            elseif Night.active(a) then a.nightHold=a.pulse end
        end
        table.insert(due,{at=now+delay,row=row,a=a})
        if Regent.active(a) then
            due[#due].regent=Regent.witness(a,s,row,now)
        end
    end
end
local function marks(now)
    for i=#due,1,-1 do
        local j=due[i]
        if now<j.at then continue end
        if now-j.at<.2 and not j.a.retired and j.a.m.Parent then mark(j.row,j.a,now,j.regent) end
        table.remove(due,i)
    end
end
local function draw(j,t)
    local a=j.actor
    local age=(t-j.birth)/j.life
    if age>=1 or age<0 or (a and (a.retired or not a.m.Parent)) then release(j) return end
    if j.veilPrint then
        if not near(j.base) or not near(a.now.Position) then release(j) return end
        Veil.drawMark(j,age,Ribbon)
        if j.p.Parent~=root then j.p.Parent=root end
        return
    end
    if j.kind=="scar" then return scar(j,age) end
    if j.kind=="regent" then
        if not near(j.base) then release(j) return end
        Regent.remnant(j,t-j.birth,root)
        if j.index==1 and not j.still then Ribbon.regent(j,t-j.birth) end
        return
    end
    if j.ground then return imprintFrame(j,age) end
    local p,k=j.p,j.kind
    local progress=1-(1-age)^2
    if k=="flame" or k=="crest" then
        if not near(j.base) or not near(a.now.Position) then release(j) return end
        if k=="flame" then flame(j,age) else crest(j,age) end
    elseif k=="shatter" then
        local h=clamp((a.hip or 2)*1.55,1.8,5)
        local f=F(j.base)*R(0,j.angle,0)
        p.Shape=Enum.PartType.Wedge
        if j.index==1 then p.Material=Enum.Material.SmoothPlastic end
        p.Size=V(.44,.66,3.61-2.8*progress)
        p.CFrame=f*F(0,h+(j.index%3)*progress,-(.62+3.3*progress))*R(.24*j.index,0,j.angle)
        p.Transparency=.08+.92*age^1.6
    elseif k=="ribbon" then
        local w=j.width*(1-.64*progress)
        p.Size=V(w,w*.83,j.span)
        if j.pin then
            local arm=a.legs.arms[-1].group
            if not arm.Parent then release(j) return end
            local point=(arm:GetPivot()*j.pin).Position
            local v=j.direction
            j.frame=CFrame.lookAt(point+v*(j.span*.5),point+v*j.span,
                if abs(v.Y)>.97 then V(1,0,0) else V(0,1,0))
        end
        p.CFrame=j.frame
        p.Transparency=.06+.94*age^1.17
    else
        local i=j.index
        local mobile=a and k~="staff" and k~="bow"
        local position=mobile and a.now.Position or j.base
        local size=mobile and clamp(a.hip or 2,1.4,3.2) or 1.7
        local f=F(position)*R(0,j.angle,0)
        if k=="hit" or k=="staff" or k=="bow" then
            local r=if k=="hit" then size*(.72+.78*progress) else .81+1.78*progress
            local y=if k=="hit" then size*(1.45+.23*(i%2)) else 0
            p.Shape=Enum.PartType.Wedge
            p.Size=V(.37,.52,(2.13-.86*age)*size*.73)
            p.CFrame=f*F(0,y+progress*.62,-r)*R(i%2==0 and -.56 or .56,0,0)
        elseif k=="control" or k=="guard" then
            local down=k=="control"
            p.Size=if down then V(.92,.92,.28) else V(.95,1.98,.33)
            p.CFrame=f*F(0,size*(if down then 2.65-progress else .63+progress),-size*1.06)*R(0,0,down and .78 or 0)
        elseif k=="heal" then
            p.Size=if i%2==0 then V(.37,1.72,.37) else V(1.56,.38,.38)
            p.CFrame=f*F(0,size*(.38+1.14*progress),-size)
        elseif k=="frost" then
            p.Size=V(.49,1.8+1.52*progress,.47)
            p.CFrame=f*F(0,.52+progress*.76,-size*(.7+.74*progress))*R(-.64,0,.22)
        elseif k=="storm" then
            p.Size=V(.28,2.65,.32)
            p.CFrame=f*F(0,4.3-3.5*progress,-1.7)*R(.43,0,.52)
        else
            local ember=k=="fire"
            p.Size=if ember then V(.52,2.1-age,.47) else V(.72,.75,.7)
            p.CFrame=f*F(0,.6+progress*(ember and 3.3 or 1.7),-size*(1.2-.48*progress))*R(-.42,0,.63)
        end
        p.Transparency=.03+.97*age*age
    end
    if p.Parent~=root then p.Parent=root end
end
function Art.render(t)
    if not center then return end
    if t-clock>.75 then clear() return end
    if lastDraw and t-lastDraw<.021 then return end
    lastDraw=t
    marks(t)
    for _,j in slots do if j.birth then draw(j,t) end end
    quota=16
end
return Art
