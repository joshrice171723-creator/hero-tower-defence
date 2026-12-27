local WolfBinder=require(script.Parent:WaitForChild("WolfBinderFX"))
local Cinder=require(script.Parent:WaitForChild("CinderVowFX"))
local Night=require(script.Parent:WaitForChild("TyrantFX"))
local Regent=require(script.Parent:WaitForChild("RegentFX"))
local RootElder=require(script.Parent:WaitForChild("RootElderFX"))
-- Local presentation only. No simulation clock, remote, scheduler or physics writes.
local Profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local Veil=require(script.Parent:WaitForChild("VeilWalkerFX"))
local Scribe=require(script.Parent:WaitForChild("BoneScribeFX"))
local Silk=require(script.Parent:WaitForChild("SilkMatronFX"))
local Motion = {}
local Warren=require(script.Parent:WaitForChild("WarrenFX"))
local Hawk=require(script.Parent:WaitForChild("WinterHawkFX"))
local F, R = CFrame.new, CFrame.Angles
local clamp, abs, tau = math.clamp, math.abs, 2 * math.pi

-- Some older exports predate the handedness flags. The fallback
-- models have no separate head and retain their authored weapon side.
local gripLeft = {hmil=true, n009=true, Emoo=true}
local special = {
    uaco="spell", u000="spell", ugar="wing", ugrm="wing", ehpr="glider",
    n007="piston", h00F="hook", hcth="hook", hwt3="trident",
}
local settle = {
    gun=.49, crossbow=.51, bow=.57, glider=.56, cart=.54, staff=.64,
    spell=.62, hammer=.60, axe=.55, mace=.64, piston=.59, dual=.56, hook=.55,
}
local shooter = {bow=true,glider=true,gun=true,crossbow=true,cart=true}
local function begin(a,now,magic)
    -- The server already made the gameplay decision. Only the visible pose
    -- and FX contact clock belong here. Never infer another hit from a timer.
    local k = a.style
    local interval = a.pulse and now-a.pulse or 1
    if magic and interval==0 then interval=1 end
    local period = math.clamp(interval/.45,.55,1)
    local variant = ((a.motionId or 0)*13 + (a.strike or 0)*7) % 11
    if (a.engage or 0)<.08 or (a.pulse and now-a.pulse>=a.duration) then
        a.variant = (variant-5)*.075
        a.reverse = variant%2==1
        a.casting = magic
    elseif magic then
        a.casting = true
    end
    -- Hero strikes interrupt spell recovery at every detail tier.
    if a.wasHero or a.visualTier=="Legendary" then a.casting=magic end
    if Veil.active(a) then a.veilEvent=nil end
    a.castRole=nil
    a.oldKick=a.kick or 0
    a.primeUntil=nil
    a.pulse, a.motionActive = now, true
    local recovery=if magic or k=="staff" or k=="spell" then .76
        elseif k=="bow" or k=="glider" then .66
        elseif k=="hammer" or a.code=="EC11" then .69
        elseif a.guard then .64 else settle[k] or .57
    a.duration = recovery*period*(1+.014*(variant-5))
    local moment = magic and .15 or shooter[k] and .08 or .125
    a.motionContactAt = now+moment*period
    a.oldDrive,a.oldFollow,a.oldWind,a.oldEngage = a.drive,a.follow,a.wind or 0,a.engage or 0
end

-- Optional visible remote cast entries have the existing BattleArt {uid,id} shape.
function Motion.duelStrike(a,now) begin(a,now,false) end
function Motion.cast(a,now)
    if a and a.style and a.style~="none" then begin(a,now,true) end
end

local function carry(a,prior)
    if not prior or prior==a or prior.code~=a.code or not prior.style then return end
    -- A level/detail rebuild on the killing blow used to eat that very strike.
    if vector.magnitude(a.now.Position-prior.now.Position)>18 then return end
    a.strike=prior.strike
    a.runBlend=prior.runBlend
    a.cycle,a.weight,a.lastMove,a.release=prior.cycle,prior.weight,prior.lastMove,prior.release
    a.cooldowns=prior.cooldowns
    if prior.pulse and prior.motionActive then
        a.oldKick,a.kick=prior.oldKick,prior.kick
        a.pulse,a.duration,a.motionContactAt = prior.pulse,prior.duration,prior.motionContactAt
        a.oldDrive,a.oldFollow,a.oldWind,a.oldEngage = prior.oldDrive,prior.oldFollow,prior.oldWind,prior.oldEngage
        a.drive,a.follow,a.wind,a.engage = prior.drive,prior.follow,prior.wind,prior.engage
        a.casting,a.variant,a.reverse = prior.casting,prior.variant,prior.reverse
    end
end
local function init(a)
    local rig = a.legs
    local k = rig and rig.kind or "none"
    local native = rig and rig.head ~= nil
    local id = a.code
    a.style = (native or id=="n007") and special[id] or k
    a.hand = (rig and rig.leftHanded or native and gripLeft[id]) and -1 or 1
    -- Tint the existing cuirass once, leaving weapons and faces unchanged.
    if rig and rig.torso and rig.torso.group:IsA("BasePart") and a.wasHero and (a.artTeam==1 or a.artTeam==2) then
        rig.torso.group.Color=if a.artTeam==1 then Color3.fromRGB(255,246,221) else Color3.fromRGB(217,232,255)
    end
    a.guard = rig and (rig.shield or native and (id=="hmil" or id=="hfoo"))
    local hip = rig and rig[1]
    a.hip = math.max(.12, hip and hip.at.Position.Y or 1.84 * (a.size or 1))
    -- A short unit covers part of a run airborne. At the fastest legal
    -- speed a 1.5-stud hip has about four full cycles per second.
    a.stride = math.max(2.46*a.hip,4.6+1.12*a.hip)
    -- Distance drives the existing contact arc. Longer bounds for light
    -- skirmishers, shorter steps under a heavy head or raised shield.
    if a.wasHero then
        local burden=k=="hammer" or k=="axe" or a.guard
        local pace=if burden then .95 elseif k=="bow" or k=="sword" then 1.10
            elseif k=="fists" then 1.06 elseif k=="staff" then 1.035 else 1.02
        a.stride=math.max(2.35*a.hip,a.stride*pace)
    end
    a.cycle, a.weight, a.drive, a.follow = 0, 0, 0, 0
    a.turn, a.turnStart, a.bank = 0, 0, 0
    a.travelTime = 0
    a.motionActive = true
end

local function ease(x)
    x = clamp(x,0,1)
    return x*x*(3-2*x)
end

-- Query after pose. These are points on the equipped models, not inferred
-- targets. Never keep the arm or weapon across an actor replacement.
function Motion.anchor(a,key)
    local r=a and a.legs
    if not r or not a.m or not a.m.Parent or a.retired then return nil end
    local isStaff=key=="StaffTip"
    if not isStaff and key~="BowRest" then return nil end
    local socket=if isStaff then r.staffTip else r.bowRest
    if socket then
        local j=r.arms[-1]
        if j and j.group.Parent then return (j.group:GetPivot()*socket).Position end
        return nil
    end
    -- Low-memory Figures.armament returns the actual cylinder or arrow rod.
    -- Their local axes are +X for the pole and -Z for the arrow.
    local part=a.weapon
    if not part or not part.Parent or not a.size then return nil end
    if isStaff and r.kind=="staff" then return (part.CFrame*F(3.07*a.size,0,0)).Position end
    if key=="BowRest" and r.kind=="bow" then return (part.CFrame*F(0,0,.04*a.size)).Position end
    return nil
end

-- Only the local, planted hero can preload a repeated strike. Use the
-- authoritative target and nextHit deadline. This never emits an attack.
local function upcoming(a,uid,me,stamp,now,still)
    if not me or me.uid~=uid or not stamp then return end
    local winter=Hawk.active(a)
    if a.primeUntil then
        local blocked=(me.stunUntil or 0)>stamp or (me.frozenUntil or 0)>stamp
        local tracks=WolfBinder.active(a) or Cinder.active(a) or a.code=="Ulic" or winter
        if not still or not me.target or not me.alive or me.selecting
            or (blocked and Veil.active(a)) or (tracks and (blocked or me.nextHit~=a.primedHit))
            or (winter and me.target~=a.hawkTarget) then
            a.primeUntil=nil
        end
    end
    if not still or not me.target or not me.alive or me.selecting or not me.nextHit
        or not a.pulse or now-a.pulse<a.duration or me.nextHit==a.primedHit
        or (me.stunUntil or 0)>stamp or (me.frozenUntil or 0)>stamp then return end
    local ahead=me.nextHit-stamp
    local window=if Night.active(a) then .43 else .26
    if Regent.active(a) then window=.41 end
    if a.code=="EC02" and a.visualTier=="Legendary" then window=RootElder.loadSeconds end
    if WolfBinder.active(a) then window=if a.code=="EC14" then .40 else .32 end
    if Warren.active(a) then window=.39 end
    if Veil.active(a) then window=.36 end
    if a.code=="Ulic" and Scribe.active(a) then window=.39 end
    if Cinder.active(a) then window=.38 end
    if winter then window=.46 end
    if Silk.active(a) then window=.39 end
    if ahead<=0 or ahead>window then return end
    if winter then a.hawkTarget=me.target end
    -- Choose the coming sword side before the shoulders begin to load.
    -- Switching it at release snapped the preloaded arm across the grip.
    if Night.active(a) and (a.engage or 0)<.08 then
        local variant=((a.motionId or 0)*13+(a.strike or 0)*7)%11
        a.variant,a.reverse=(variant-5)*.075,variant%2==1
    end
    a.primedHit,a.primeStart,a.primeUntil=me.nextHit,now,now+ahead
    a.motionActive=true
end

-- Called once per state, before Pieces consumes the strike byte for sound.
function Motion.observe(a,target,now,stamp,strike,uid,me,prior)
    if not a.style then
        init(a)
        a.time,a.motionId=now,uid
        -- De-sync units spawned in the same wave. Distance still drives each
        -- step, and carry below restores the current phase on an art rebuild.
        if not a.wasHero and a.style~="cart" and a.style~="fixed" and a.style~="none" and type(uid)=="number" then
            a.cycle=(uid*.61803398875)%1
        end
        carry(a,prior)
    end
    local delta = vector.magnitude(target.Position-a.to.Position)
    local elapsed = stamp and a.stamp and stamp-a.stamp or 0
    a.stamp = stamp
    if delta > 18 or vector.magnitude(target.Position-a.now.Position) > 18 then
        a.hitTime,a.flinch,a.traceAt,a.strideSide=nil,0,nil,nil
        if a.code=="HC22" then Regent.cancel(a) end
        a.primeUntil,a.kick=nil,0
        a.runBlend,a.runTarget=0,0
        -- Blink, repick or discontinuity. Never animate the skipped distance.
        a.from, a.to, a.now = target, target, target
        -- Keep a marching unit's phase when it crosses a portal, without
        -- counting the discontinuity as a step or carrying its old lean.
        a.cycle, a.weight, a.turn, a.bank = if a.wasHero then 0 else a.cycle, 0, 0, 0
        a.time, a.travelTime, a.lastMove, a.turnStart, a.startBank = now, 0, nil, now, 0
        a.pulse, a.drive, a.follow, a.wind, a.engage, a.motionActive = nil, 0, 0, 0, 0, true
    elseif delta > .0001 or target.LookVector ~= a.to.LookVector then
        local p = a.now
        local gap = vector.magnitude(target.Position-p.Position)
        local start = now
        if delta > .0001 then
            -- Do not drop the packet frame when update precedes RenderStepped.
            if a.lastMove and now-a.lastMove <= .06 then start = a.lastMove end
            -- E.step is 10 Hz. One delivery can contain one or two steps.
            -- Preserve speed across both and include the distance still in flight.
            local dt = if elapsed > .001 and elapsed <= .3 then elapsed else .125
            -- Measure server travel, independent of render rate or catch-up.
            if a.wasHero then a.runTarget=ease((delta/dt-7)/8) end
            local span = gap * dt / delta
            a.travelTime = clamp(.84*span + .16*.19, .15, .25)
        else
            a.travelTime = clamp(a.time+a.travelTime-now, 0, .075)
        end
        local f, g = p.LookVector, target.LookVector
        a.turn = math.atan2(f.Z*g.X-f.X*g.Z, f.X*g.X+f.Z*g.Z)
        a.startBank = a.bank
        a.from, a.to, a.time, a.turnStart, a.motionActive = p, target, start, start, true
    elseif a.motionActive and now+.055 < a.time+a.travelTime then
        -- Finish the last step from the displayed position. Shrinking the
        -- original span in place would jump forward on the stop packet.
        a.from = a.from.Rotation + a.now.Position
        a.time = math.max(a.lastMove or now, now-.05)
        a.travelTime = now-a.time+.055
    end
    if a.wasHero then upcoming(a,uid,me,stamp,now,delta<=.0001 and a.weight==0) end
    if a.strike ~= nil and strike ~= nil and strike ~= a.strike then
        begin(a,now,false)
    end
    if me and me.uid==uid and me.cds and stamp then
        -- The ordinary strike byte misses manual spells. Compare successive
        -- authoritative ability deadlines, including when the strike stays flat.
        local previous=a.cooldowns
        a.cooldowns=me.cds
        if previous and me.alive and not me.selecting then
            -- A zero-CD action may have no rising deadline. Consume the
            -- same owner row here, on the exact timestamp used for sockets.
            if a.visualTier=="Legendary" and me.artCasts then
                for _,row in me.artCasts or {} do
                    if row[1]~=uid or row[2]=="AHca" or not Profiles.roles[row[2]] then continue end
                    if row[4]==false then
                        if row[2]=="AEim" then return end
                    elseif elapsed>0 and elapsed<=.375 then
                        Motion.cast(a,now)
                        return
                    end
                end
            end
            for slot,deadline in me.cds do
                local old=previous[slot] or previous[tostring(slot)] or previous[tonumber(slot)]
                if type(old)=="number" and type(deadline)=="number" and deadline>stamp and deadline>old then
                    Motion.cast(a,now)
                    break
                end
            end
        end
    end
end

local function attack(a,now)
    if not a.pulse then return end
    local age = now-a.pulse
    if age>=a.duration then
        a.drive,a.follow,a.wind,a.engage,a.kick = 0,0,0,0,0
        a.casting=false
        if a.primeUntil then
            local cue=a.primeUntil
            local load=ease((now-a.primeStart)/math.max(.07,cue-a.primeStart))
            local fade=1-ease((now-cue-.045)/.135)
            a.wind=.82*load*fade
            a.engage=.85*load*fade
            if fade==0 then a.primeUntil=nil end
        end
        return
    end
    local contact=a.motionContactAt-a.pulse
    local lead=age/contact
    -- The receipt holds only the pose sample. Consume the hold inside
    -- recovery, never the root interpolation or the next attack clock.
    local stop=if a.nightHold==a.pulse and not a.casting then .052 else 0
    if a.regentHold==a.pulse and not a.casting then stop=.044 end
    if a.warrenHold==a.pulse and not a.casting then stop=.046 end
    if a.cinderHold==a.pulse and not a.casting and Cinder.active(a) then stop=.043 end
    local after=(age-contact-stop)/(a.duration-contact-stop)
    -- Separate compression, held anticipation, contact, recoil and return.
    -- Heavy tools hang at the apex. Cutters cross earlier. Keep the
    -- existing contact deadline for both, even on a fast second swing.
    local axe=a.style=="axe" and not a.casting
    local cut=(a.style=="sword" or a.style=="sunblade") and not a.casting
    local gather=ease(lead/(axe and .39 or .42))
    local launch=axe and .59 or cut and .51 or .55
    -- Both gauntlets start their descent sooner, meeting the same deadline.
    if a.code=="EC11" and not a.casting then
        gather=ease(lead/.31)
        launch=.31
    end
    if Night.active(a) and (cut or a.castRole=="gale") then
        gather=ease(lead/(cut and .39 or .31))
        launch=if cut then .565 else .405
        if cut and a.oldWind>.45 and a.oldDrive==0 and a.oldFollow==0 then
            gather=ease(lead/.1)
            launch=.1
        end
    end
    if Regent.active(a) and cut then
        gather=ease(lead/.36)
        launch=if a.oldWind>.45 and a.oldDrive==0 then .085 else .41
    end
    if a.code=="EC02" and a.visualTier=="Legendary" and (not a.casting or a.castRole=="bind") then
        -- Start the forward sweep in time for the 170 ms staff trace.
        launch=.35
        lead=math.min(1,lead*1.42)
    end
    if WolfBinder.active(a) and not a.casting then
        launch=if a.oldWind>.40 and a.oldDrive==0 then .14 else .44
        gather=ease(lead/launch)
    end
    if axe and Warren.active(a) then
        -- Allocate the repeat's extra frames to the downward cut.
        launch=if a.oldWind>.42 and a.oldDrive==0 then .12 else .43
        gather=ease(lead/math.min(.34,launch))
    end
    if a.code=="Ulic" and Scribe.active(a) then
        local primed=not a.casting and a.oldWind>.5 and a.oldDrive==0
        gather=ease(lead/(primed and .12 or .32))
        launch=if primed then .16 elseif a.casting then .38 else .42
    end
    if Cinder.active(a) and (cut or a.castRole=="rift" or a.castRole=="fire") then
        local loaded=cut and a.oldWind>.45 and a.oldDrive==0 and a.oldFollow==0
        gather=ease(lead/(loaded and .1 or .36))
        launch=if loaded then .1 elseif cut then .45 else .39
    end
    if Silk.active(a) then
        local loaded=not a.casting and a.oldWind>.44 and a.oldDrive==0
        launch=if loaded then .12 elseif a.castRole=="storm" then .48 else .36
        gather=ease(lead/(loaded and .12 or .33))
    end
    -- Preserve authored Legendary envelopes and every contact deadline.
    -- On repeat attacks spend the preload on travel rather than another hold.
    local standard=a.wasHero and a.visualTier~="Legendary"
    local ranged=standard and not a.casting and shooter[a.style]
    if standard and a.code~="EC11" then
        local ready=not a.casting and a.oldWind>.45 and a.oldDrive==0 and a.oldFollow==0
        launch=if ready then .14 elseif a.casting then .44 elseif ranged then .61
            elseif axe or a.style=="hammer" then .50 else .36
        gather=ease(lead/math.min(launch,if ranged then .45 else .34))
    end
    local release=ease((lead-launch)/(1-launch))
    local impact=release*(1-ease((after-(axe and .16 or .12))/(cut and .31 or .39)))
    local follow=ease((after-(cut and .015 or .055))/(axe and .40 or .34))*(1-ease((after-.45)/.55))
    local recoil=ease(after/.125)*(1-ease((after-.125)/.28))
    if ranged then
        -- A short kick with a slower reset. The draw hand trails the shaft.
        local snap=if a.style=="gun" or a.style=="crossbow" then .076 else .109
        recoil=ease(after/snap)*(1-ease((after-snap)/.24))
        follow=ease((after-.025)/.23)*(1-ease((after-.32)/.68))
    elseif standard and a.casting then
        -- Carry the offering palm beyond contact, relax after the staff.
        impact=release*(1-ease((after-.19)/.38))
        follow=ease((after-.13)/.35)*(1-ease((after-.48)/.52))
        recoil=.72*ease(after/.18)*(1-ease((after-.18)/.31))
    elseif standard and (cut or axe) then
        -- Shoulder crosses first, weapon completes its arc before the return.
        follow=ease(after/(axe and .34 or .27))*(1-ease((after-.39)/.61))
    end
    a.wind=a.oldWind*(1-gather)+gather*(1-release)
    a.drive=a.oldDrive*(1-gather)+impact
    a.follow=a.oldFollow*(1-gather)+follow
    a.engage=(a.oldEngage+(1-a.oldEngage)*gather)*(1-ease((after-.47)/.53))
    a.kick=(a.oldKick or 0)*(1-gather)+recoil
end

-- z is distance through the stride from mid-stance. The contact point
-- has constant ground velocity. Match that derivative at both ends of
-- the airborne return while keeping the pitch inside a rigid hip's arc.
local function foot(phase,span,weight)
    local z = (phase < .5 and phase or phase-1)*span
    if abs(z) > .5 then
        local f = (phase*span-.5)/(span-1)
        local w = (span-1)*f*(1-f)
        z = .5-f*f*(3-2*f) + (1-2*f)*w/(1+5*w)
    end
    local sine = -z*weight
    return math.asin(sine),sine
end

-- hfoo and hmil share a flat boot. The toe and heel are .819 and
-- .519 studs from a hip axis 1.98 studs above the sole at unit scale.
-- Project the lower corner of each turning foot into the ground plane.
local function bootLift(sine)
    return math.sqrt(1-sine*sine)-1+math.max(-.819*sine,.519*sine)/1.98
end

-- Confirmed visible HP loss only. Do not attribute a hit to an attacker.
function Motion.hit(a,now,fraction,critical)
    if not a.legs or not a.legs.torso or a.retired or a.style=="cart" or a.style=="fixed"
        or (a.hitTime and now-a.hitTime<.18) then return end
    a.hitTime,a.hitForce=now,clamp(.32+fraction*3.2,.32,1)
    a.criticalHit=critical==true
    a.motionActive=true
end

-- Return a root for the existing model pivot. No horizontal attack lunge.
-- Battle models contain a single rigid group per limb. Sample the actual
-- R15 run, then project each two-link chain onto its hip-to-ankle or
-- shoulder-to-wrist axis. The driver never participates in targeting.
local function lobbyDriver(a)
    local model=Instance.new("Model")
    model.Name="LobbyRun_"..a.code
    local joints={}
    local function link(name,parent,key)
        local part=Instance.new("Part")
        part.Name=name
        part.Size=Vector3.new(.1,.1,.1)
        part.Transparency=1
        part.CanCollide,part.CanQuery,part.CanTouch=false,false,false
        part.CastShadow=false
        part.Anchored=not parent
        part.CFrame=a.now
        part.Parent=model
        if parent then
            local motor=Instance.new("Motor6D")
            motor.Name=key
            motor.Part0,motor.Part1=parent,part
            motor.Parent=part
            joints[key]=motor
        end
        return part
    end
    local root=link("HumanoidRootPart")
    model.PrimaryPart=root
    local pelvis=link("LowerTorso",root,"Root")
    local ribs=link("UpperTorso",pelvis,"Waist")
    link("Head",ribs,"Neck")
    for _,s in {"Left","Right"} do
        local thigh=link(s.."UpperLeg",pelvis,s.."Hip")
        local calf=link(s.."LowerLeg",thigh,s.."Knee")
        link(s.."Foot",calf,s.."Ankle")
        local arm=link(s.."UpperArm",ribs,s.."Shoulder")
        local fore=link(s.."LowerArm",arm,s.."Elbow")
        link(s.."Hand",fore,s.."Wrist")
    end
    local controller=Instance.new("AnimationController",model)
    local animator=Instance.new("Animator",controller)
    local clip=Instance.new("Animation",controller)
    clip.AnimationId="rbxassetid://507767714"
    model.Parent=workspace
    a.m.Destroying:Once(function() model:Destroy() end)
    local ok,track=pcall(animator.LoadAnimation,animator,clip)
    if not ok then model:Destroy() return false end
    track.Looped=true
    track.Priority=Enum.AnimationPriority.Movement
    return {track=track,j=joints,root=root}
end

local function sampleRun(a,now,distance)
    local dt=math.max(.001,now-(a.runTime or now-.016))
    a.runTime=now
    if a.weight==0 then
        if a.driver then a.driver.track:Stop(0) end
        if a.runPose then a.m:SetAttribute("LobbyRunSource","Idle") end
        a.runPose=nil
        a.runSpeed=0
        return
    end
    if a.driver==nil then a.driver=lobbyDriver(a) end
    local driver=a.driver
    if not driver then return end
    local track,j=driver.track,driver.j
    if distance>0 then
        a.runSpeed=(a.runSpeed or 0)+(math.min(distance/dt,36)-(a.runSpeed or 0))*(1-math.exp(-24*dt))
    end
    local rate=clamp((a.runSpeed or 0)/16,.65,2)
    if not track.IsPlaying then track:Play(0,1,rate) else track:AdjustSpeed(rate) end
    if (driver.root.Position-a.now.Position).Magnitude>12 then driver.root.CFrame=a.now end
    local root=j.Root.Transform
    local left,right=j.LeftHip.Transform,j.RightHip.Transform
    if track.Length<=0 or (left==F() and right==F()) then
        a.runPose=nil
        a.m:SetAttribute("LobbyRunSource","Fallback")
        return
    end
    local runSample=driver
    a.runPose=runSample
    runSample.chest=root.Rotation*j.Waist.Transform.Rotation
    runSample.neck=j.Neck.Transform.Rotation
    local weight=a.weight
    local function limb(side,hip,knee,shoulder,elbow)
        local axis=(root.Rotation*hip.Rotation)
        local line=(axis.UpVector+(axis*knee).UpVector)*.5
        local angle=math.atan2(line.Z,line.Y)
        local arm=shoulder.Rotation*F():Lerp(elbow.Rotation,.5)
        runSample[side]=arm
        local lift=clamp(1-line.Magnitude,0,.34)*weight*a.hip
        return angle*weight,lift
    end
    a.left,runSample.leftLift=limb(-1,left,j.LeftKnee.Transform,j.LeftShoulder.Transform,j.LeftElbow.Transform)
    a.right,runSample.rightLift=limb(1,right,j.RightKnee.Transform,j.RightShoulder.Transform,j.RightElbow.Transform)
    a.m:SetAttribute("LobbyRunSource","507767714")
    a.m:SetAttribute("LobbyRunPhase",track.TimePosition)
    a.m:SetAttribute("LobbyRunKnee",(j.RightKnee.Transform:ToOrientation()))
end

function Motion.advance(a,now)
    if not a.motionActive then return nil end
    local age = math.max(0,now-(a.time or now))
    local alpha = if a.travelTime > 0 then math.min(age/a.travelTime,1) else 1
    local spin = ease((now-a.turnStart)/.10)
    local pos = if alpha >= 1 then a.to.Position
        else a.from.Position + (a.to.Position-a.from.Position)*alpha
    local distance = vector.magnitude(pos-a.now.Position)
    if spin < 1 and a.turn ~= 0 then
        a.now = a.from.Rotation * R(0,a.turn*spin,0) + pos
    elseif alpha < 1 then
        a.now = a.to.Rotation + pos
    else
        a.now = a.to
    end
    a.bank = (a.startBank or 0)*(1-spin) + clamp(a.turn,-1,1)*4*spin*(1-spin)
    if distance > .000001 then
        if a.style == "cart" then
            a.wheel = ((a.wheel or 0)-distance/a.hip)%tau
        elseif a.style ~= "fixed" then
            local stride=a.stride
            if a.wasHero then
                local blend=a.runBlend or 0
                blend+=((a.runTarget or 0)-blend)*(1-math.exp(-distance/a.hip*2))
                a.runBlend=blend
                stride*=1+.37*blend
            end
            a.cycle = (a.cycle + distance/stride) % 1
            a.weight = math.min(1,a.weight+distance/(.27*a.hip))
            a.lastMove, a.release = now, a.weight
        end
    elseif a.lastMove and alpha >= 1 then
        a.weight = a.release * (1-ease((now-a.lastMove-.022)/.085))
        if a.weight == 0 then a.lastMove = nil end
    end
    attack(a,now)
    if a.hitTime then
        local u=(now-a.hitTime)/.27
        local peak=if a.criticalHit then .16 else .22
        local force=if a.criticalHit then 1.13 else a.hitForce
        a.flinch=force*ease(u/peak)*(1-ease((u-peak)/(1-peak)))
        if u>=1 then a.hitTime,a.flinch=nil,0 end
    end
    a.motionActive = a.hitTime~=nil or alpha < 1 or (spin < 1 and (a.turn ~= 0 or a.bank ~= 0))
        or a.primeUntil~=nil or a.weight > 0 or (a.pulse ~= nil and now-a.pulse < a.duration)
    if a.regentSpin then Regent.advance(a,now) end
    if a.weight == 0 then
        a.right, a.left = 0, 0
        if a.wasHero and a.driver then sampleRun(a,now,distance) end
        a.runBlend,a.stepLift=0,0
        return a.now
    end
    local span = a.stride/a.hip
    -- Scale the contact arc with stride length so stance speed stays
    -- matched to travel. Rigid boots tuck under the coat on recovery.
    if a.wasHero then
        local blend=a.runBlend or 0
        local reach=1+.23*blend
        local arc=span*(1+.37*blend)/reach
        local amount=a.weight*reach
        a.right=foot(a.cycle,arc,amount)
        a.left=foot((a.cycle+.5)%1,arc,amount)
        local support=math.cos(tau*a.cycle)
        a.stepLift=(.066+.091*blend)*a.weight*a.hip*support*math.abs(support)
        sampleRun(a,now,distance)
        if a.runPose then
            local height=a.runPose.j.Root.Transform.Y*a.hip/2
            return a.now*F(0,clamp(height,-.09,.22)*a.weight,0)
        end
        local load=if a.guard or a.style=="hammer" or a.style=="axe" then .81 else 1
        local bounce=(.045+.043*blend)*(1-support*support)*load
        return a.now*F(0,bounce*a.weight*a.hip,0)
    end
    local rightSine,leftSine
    a.right,rightSine = foot(a.cycle,span,a.weight)
    a.left,leftSine = foot((a.cycle+.5)%1,span,a.weight)
    if (a.code=="hmil" or a.code=="hfoo") and a.legs and a.legs.head and a.legs[1] and a.legs[-1] then
        -- Move only the returned visual pivot. Never alter a.now or the step clock.
        local lift=math.max(0,bootLift(rightSine),bootLift(leftSine))*a.hip
        return if lift==0 then a.now else a.now*F(0,lift,0)
    end
    local style = a.style
    if style == "cart" or style == "fixed" or style == "none" then return a.now end
    local rise = if style=="wing" or style=="glider" or style=="tide" or style=="trident"
        then .065*math.sin(tau*a.cycle) else .053*(1-math.cos(2*tau*a.cycle))
    local height = rise*a.weight*a.hip
    return if height == 0 then a.now else a.now * F(0,height,0)
end

-- Free roster. Carry values are pitch, step swing, off-hand lift and roll.
local carryByHero={
    EC29={.19,-.17,.10,.09}, OC03={-.09,.18,.12,-.12},
    UC13={.17,.16,-.09,.08}, UC09={.23,-.14,.13,-.10},
    HC06={.16,-.08,.07,.07}, H00S={.08,.12,.16,-.08},
    UC07={.14,.09,-.10,.11}, O00A={.19,-.16,.06,-.08},
    E00A={.12,-.085,0,0}, HC08={.23,.08,0,0}, O009={.18,-.16,.10,.07},
}
local freeGestures={
-- Rift Slayer. Tall left blade, compact draw and prompt return to guard.
    EC29=function(cast,w,d,t,q,run)
        local back=t*(1-d)
        if cast then
            return .035*w-.05*d, -.055*w+.04*t, .025*q,
                .07*w-.04*t, .045*w-.035*d, -.06*w+.04*t,
                -.08*w+.045*d, .055*d-.04*t, .05*w
        end
        return .06*w-.035*d+.05*q, -.11*w+.09*back, -.045*w+.03*t,
            .115*w-.035*d+.095*back, .09*w-.07*t, .055*w-.07*back,
            -.065*w+.085*back, .055*w-.04*q, -.045*t
    end,
    -- Ruin Blade. Let the long tip trail a wider shoulder turn.
    OC03=function(cast,w,d,t,q,run)
        local turn=w*(1-d)-t
        if cast then
            return -.04*w+.035*q, .065*turn, -.035*t,
                -.055*w+.06*d, -.07*turn, .045*d-.04*t,
                -.06*d+.035*t, -.045*w, .07*t
        end
        return -.045*w+.04*q, .09*turn-.045*d, .055*turn,
            -.09*w+.035*d-.07*t, -.085*w+.06*t, -.095*w+.065*t,
            .09*w-.075*d, -.06*turn, -.065*w+.045*q
    end,
    -- Oath Breaker. Impact sits outboard of Hammer. Check the lateral arc
    -- and let the elbow settle after the strike.
    UC13=function(cast,w,d,t,q,run)
        local settle=t*(1-q)
        if cast then
            return .04*w-.06*d, .04*w-.03*t, .035*w,
                .065*w-.05*settle, .035*t, -.06*d,
                -.08*w-.045*d, .055*settle, .04*w
        end
        return .075*w-.06*d-.055*settle, -.075*w+.08*t, .04*w-.035*d,
            .12*w-.075*settle, .085*w-.09*d, .07*w-.05*t,
            .085*w-.09*d, .055*w-.045*t, -.07*settle
    end,
    -- Siege Prince. Strike projects ahead of Maul. Brace with the right
    -- hand and catch the rebound below the horns.
    UC09=function(cast,w,d,t,q,run)
        local catch=q*(1-t)
        if cast then
            return -.035*w-.045*t, -.05*w+.04*d, .035*catch,
                -.055*w+.065*catch, .05*d-.04*t, .055*w,
                -.075*d+.05*t, .055*w, -.04*t
        end
        return -.055*w+.065*catch, .08*w-.075*t, .065*w-.05*t,
            -.075*w+.11*catch+.06*t, -.07*w+.055*t, -.09*w+.065*catch,
            -.095*w+.075*d+.05*t, -.065*w+.055*catch, .06*w-.045*t
    end,
-- Sun Prelate. Brace for a short headpiece strike, then lift the left
-- shoulder as the long foot of the staff comes back beneath the grip.
HC06=function(cast,w,d,t,q,run)
    local lift=(1-(1-t)^6)*(1-d)
    if cast then
        return -.11*w+.09*d-.06*q, .13*w+.09*d+.08*t, -.08*w-.21*lift,
            -.14*w+.17*d-.09*t, .09*w-.07*d, -.13*w-.11*d-.13*t,
            -.16*w+.12*d+.11*t, .08*w-.12*d, .14*w-.09*t
    end
    return -.14*w-.09*d+.06*q, .15*w-.17*d-.07*t, -.09*w-.24*lift+.02*run*w,
        -.19*w-.13*d+.08*q-.14*t, -.08*w+.13*d+.11*t, -.09*w-.12*d-.10*t,
        -.20*w-.13*d+.12*t, .12*w+.07*d-.09*t, .14*w+.08*d-.12*q
end,
-- Sky Marshal. Bank the mantle into a ranged salute. Keep the pole
-- outboard until the right hand has dropped from its guiding gesture.
H00S=function(cast,w,d,t,q,run)
    local lower=(1-(1-t)^6)*(1-d)
    if cast then
        return -.07*w+.13*d+.04*t, -.12*w+.16*d+.09*t, -.07*w-.23*lower,
            .08*w+.14*d-.11*q-.13*t, -.13*w+.08*d, -.09*w-.15*d-.17*t,
            -.12*w+.15*d+.08*t, -.12*w+.08*t, .11*w-.14*d
    end
    return -.09*w+.14*d-.09*q, -.14*w+.15*d+.16*t, -.14*w+.04*d-.26*lower+.02*run*w,
        .08*w+.09*d-.14*q-.18*t, -.13*w+.07*d-.12*t, -.08*w-.17*d-.14*t,
        -.13*w+.09*d+.15*t, -.11*w+.14*d-.06*t, .13*w-.08*q-.11*t
end,
-- Dream Eater. Curl the star beyond the moon crest and unwind the palm late.
UC07=function(cast,w,d,t,q,run)
    local curl=4*t*(1-t)
    if cast then
        return -.12*w+.06*d-.05*q, .12*w-.07*d+.11*t, -.09*w+.05*d-.15*t,
            -.09*w+.12*d-.10*t, -.12*w+.08*d-.13*t, -.14*w-.09*d-.19*t,
            -.15*w+.09*d+.11*curl, .11*w-.13*d+.06*t, -.08*w+.09*d-.14*t
    end
    return -.13*w+.08*d-.07*q, -.14*w+.15*d+.12*curl, -.10*w+.08*d-.17*t+.02*run*t,
        -.17*w+.12*d-.09*q-.11*t, -.13*w+.15*d-.16*t, -.17*w-.13*d-.23*t,
        -.15*w-.11*d+.17*curl, -.12*w+.16*d-.07*t, .12*w-.13*q+.09*t
end,
-- Briar Axe. Cut with the outer edge, check the haft, then bring the
-- root around as the empty hand closes back toward the chest.
O00A=function(cast,w,d,t,q,run)
    local check=q*(1-t)
    if cast then
        return -.13*w+.07*d-.05*t, .13*w-.12*d+.09*t, -.08*w-.13*t,
            -.09*w+.13*d-.07*q-.08*t, .11*w-.12*d, .12*w+.08*d-.09*t,
            -.17*w+.12*d+.06*t, .09*w-.13*t, .14*w-.08*d
    end
    return -.15*w+.12*d+.09*t, .16*w-.17*d+.11*check, -.09*w-.06*d-.08*t+.02*run*w,
        -.18*w+.36*d+.21*check+.17*t, -.13*w+.16*d-.11*t, .16*w+.13*d-.09*check,
        -.12*w+.17*d+.14*check-.08*t, .12*w-.15*d+.07*t, .09*w-.13*t
end,
-- Dusk Ranger. Bring the vertical bow up from a low draw. Both shoulders
-- share pitch and all offsets vanish at the original arrow release.
E00A=function(cast,w,d,t,q,run)
    if cast then
        local veil=.072*w-.049*t
        return -.041*w+.035*t,-.068*w+.057*t,.039*w-.028*t,
            veil,0,0,veil,0,0
    end
    local draw=-.102*w+.048*q+.034*t
    return -.055*w+.029*t,.076*w-.045*t,.049*w-.034*q,
        draw,0,0,draw,0,0
end,

-- Quill Hunter. Hold the canted bow high, then lower it as the torso
-- unwinds. The grip, nock and arrow remain on the original left arm.
HC08=function(cast,w,d,t,q,run)
    if cast then
        local turn=-.055*w+.015*t
        return .037*w-.044*t,.052*w-.031*t,-.062*w-.21*t,
            turn,0,0,turn,0,0
    end
    local aim=.074*w*w+.085*t+.028*q
    return .042*w-.023*q,-.049*w+.068*t,-.082*w+.041*t,
        aim,0,0,aim,0,0
end,

-- Star Marauder. Brace the left pistol and let the free palm check
-- the recoil. Lower the muzzle into the longer recovery.
O009=function(cast,w,d,t,q,run)
    if cast then
        return -.036*w+.025*t,.064*w-.044*t,.028*w-.04*t,
            .061*w-.055*t,-.043*w+.024*t,.03*w,
            .092*w-.076*t,.061*w-.039*t,-.045*w+.029*t
    end
    return -.061*w+.056*q-.022*t,.047*w-.043*q+.024*t,.045*w-.051*q,
        -.092*w+.11*q-.087*t,.048*w-.057*t,-.042*w+.033*q,
        .085*w-.071*q+.045*t,-.063*w+.038*t,.058*w-.04*t
end,
}
local function joint(j,b,pitch,yaw,roll)
    if j then j.group:PivotTo(b*j.at*R(pitch,yaw,roll)) end
end

-- Reuse the exact rig already built for this selection stand, including
-- fallback outfits. No actor registration, asset request or extra model.
function Motion.stand(p,rig,origin)
    if not rig or not rig.arms then return nil end
    local a={legs=rig,now=origin,wasHero=true,code=p.code,artTeam=p.t,
        stand=true,motionId=(p.modelX+3*p.modelY)/16}
    init(a)
    a.motionActive=false
    return a
end

-- Slow breathing only on near, motionless hero silhouettes. Sample it on the
-- existing state clock. Do not wake the render loop or move the root or feet.
function Motion.idle(a,now,center)
    local r=a.legs
    if not a.wasHero or not r or not r.arms or a.motionActive or not a.style then return end
    local near=vector.magnitude(center-a.now.Position)<62
    if not near and not a.idling then return end
    if near and a.idleDue and now<a.idleDue then return end
    a.idling=near
    a.idleDue=now+.112
    local phase=(a.motionId or 0)*2.39996
    local breath=near and math.sin(now*(2.18+.18*math.sin(phase))+phase) or 0
    local focus=near and math.sin(now*1.24+phase)*.098 or 0
    local h=a.hand
    local k=a.style
    local poised=near and 1 or 0
    local leftGuard=a.artTeam==2
    local guard=poised*(leftGuard and .14 or .24)
    local set=poised*(leftGuard and .22 or .12)
    local pitch=breath*.048
    joint(r.head,a.now,-pitch*.65,focus,focus*.27)
    -- Static bow strings are separate meshes in the pen. Keep both grips fixed.
    if a.stand and r.head and k=="bow" then return end
    if k=="bow" or k=="gun" or k=="crossbow" then
        -- Paired grips share their shoulder axis at rest.
        joint(r.arms[h],a.now,pitch,0,0)
        joint(r.arms[-h],a.now,pitch,0,0)
    elseif k=="staff" or k=="spell" then
        joint(r.arms[h],a.now,pitch-.36*set,focus*.55,-h*(.056*breath+set))
        joint(r.arms[-h],a.now,guard+.09*breath,focus,-h*guard*.55)
    elseif k=="fists" or k=="piston" then
        joint(r.arms[h],a.now,set+pitch,focus*.7,h*(set+.045*breath))
        joint(r.arms[-h],a.now,guard*1.45-pitch,focus,-h*(guard*.72+.034*breath))
    else
        joint(r.arms[h],a.now,pitch-.55*set,focus,-h*(set+.023*breath))
        joint(r.arms[-h],a.now,guard-pitch,-focus,-h*(a.guard and .72*guard or .09*poised))
    end
end

-- The server has already retired these units. Keep at most two existing
-- visual models for a short collapse. A missing or hidden unit is not a death.
local falls = {}
function Motion.retire(a,id,s,center,now)
    if not a.wasHero or s.phase~="fight" or not s.heroes or not a.legs
        or vector.magnitude(a.now.Position-center)>80 then return false end
    for _,hero in s.heroes do
        if hero.uid~=id then continue end
        if hero.alive~=false or hero.code~=a.code then return false end
        if #falls==2 then table.remove(falls,1).model:Destroy() end
        local pieces={}
        for _,obj in a.m:GetDescendants() do
            if obj:IsA("BasePart") and obj.Transparency<1 then
                obj.CanQuery=false
                table.insert(pieces,obj)
            elseif obj:IsA("BillboardGui") or obj:IsA("Beam") then
                obj.Enabled=false
            end
        end
        a.retired=true
        local base=a.m:GetPivot()
        local limbs={}
        local r=a.legs
        for side=-1,1 do
            local limb=if side==0 then r.head elseif r.arms then r.arms[side] else nil
            if limb then
                local at=base:ToObjectSpace(limb.group:GetPivot())
                table.insert(limbs,{group=limb.group,localFrame=at,side=side})
            end
        end
        table.insert(falls,{model=a.m,base=base,parts=pieces,limbs=limbs,id=id,
            side=if id%2==0 then 1 else -1,hip=a.hip,start=now})
        return true
    end
    return false
end

function Motion.clean(visible,phase)
    for i=#falls,1,-1 do
        local j=falls[i]
        if phase~="fight" or visible[j.id] then
            table.remove(falls,i)
            j.model:Destroy()
        end
    end
end

function Motion.falls(now)
    for i=#falls,1,-1 do
        local j=falls[i]
        local t=(now-j.start)/.39
        if t>=1 or not j.model.Parent then
            table.remove(falls,i)
            j.model:Destroy()
        else
            -- Buckle, tip off the planted foot, settle, then fade. Use the
            -- captured joint transforms, even for a death in mid-swing.
            local fold=ease(t/.34)
            local tip=ease((t-.18)/.56)
            -- Carry momentum into one short rebound. The limbs trail the hip.
            local settle=ease((t-.74)/.095)*(1-ease((t-.835)/.165))
            local trail=ease((t-.28)/.57)
            local sink=(.53*fold-.11*tip-.085*settle)*j.hip
            local f=j.base*F(0,-sink,0)*R(-.59*fold+1.04*tip,.24*tip,j.side*(1.42*tip-.12*settle))
            j.model:PivotTo(f)
            for _,limb in j.limbs do
                local side=limb.side
                local pitch=if side==0 then -.43*fold+.17*trail-.11*settle else -.32*fold+.61*trail
                local roll=if side==0 then j.side*(trail-tip)*.38 else side*(.35*fold+.24*trail)
                limb.group:PivotTo(f*limb.localFrame*R(pitch,0,roll))
            end
            local fade=ease((t-.62)/.38)
            if fade>0 then
                for _,part in j.parts do part.LocalTransparencyModifier=fade end
            end
        end
    end
end

-- The camera sees little pitch along a vertical blade. Wind the shoulders
-- across the screen and arc the tool out of the torso silhouette.
-- Radians relative to the rig's weapon hand. Existing contact curves drive every pose.
local signaturePose={
    -- Right blade, left shield. Keep the edge outside the shield boss.
    Hmkg=function(cast,w,d,t,q,run)
        local brace=w*(1-d)
        local lift=q*(1-t)
        if cast then
            -- Open the sword arm, present the shield, settle behind it.
            return .09*brace-.08*d+.06*lift, -.13*w+.10*t, -.05*w+.06*t,
                .19*w-.07*d+.12*lift, -.15*w+.13*t, -.22*w-.16*d-.09*t,
                -.43*w-.35*d+.15*t, .22*w-.13*d+.09*t, .29*w+.13*d-.09*t
        end
        return .04*brace-.08*d+.085*lift, -.09*w+.075*d-.05*t, -.045*brace+.035*run*t,
            .13*w-.055*d+.13*lift+.06*t, -.115*w+.09*d-.06*t, -.12*w-.08*d-.14*t,
            .16*brace+.21*d-.10*t, -.095*w+.14*d-.11*t, -.12*w+.07*d-.06*t
    end,
    -- Left axe. Wind out over the mantle and let the heel trail the turn.
    OC25=function(cast,w,d,t,q,run)
        local drag=t*(1-d)
        local turn=w*(1-d)-drag
        if cast then
            return .11*w-.13*d+.08*q, .24*turn-.16*d, .12*w-.07*d+.04*run*t,
                .26*w-.12*d+.17*q, -.23*w+.18*d+.22*drag, -.27*w+.11*d+.24*t,
                -.29*w+.16*d-.21*t, -.12*w+.23*drag, .16*w-.19*d+.11*t
        end
        return -.05*w+.055*d+.085*q, .15*turn-.08*d, .09*w-.11*d+.06*q,
            .17*w+.08*d+.15*q-.07*drag, -.19*w+.17*d+.15*drag, -.16*w+.10*d+.19*drag,
            .14*w-.16*d+.17*t, .13*w-.18*d+.07*t, -.14*w-.17*drag
    end,
    -- Right hammer. Short vertical stroke, then spring back under the crest.
    H00P=function(cast,w,d,t,q,run)
        local snap=q*(1-t)
        local recover=t*(1-d)
        if cast then
            return .15*w-.09*d+.12*snap, -.08*w+.09*recover, -.11*w+.06*d,
                .31*w+.14*d+.16*recover, .12*w-.17*d, -.19*w-.24*d+.07*t,
                -.21*w+.22*d-.12*t, .19*w-.15*d, .24*w-.12*d+.14*recover
        end
        return .12*w-.11*d+.095*snap, .17*w-.12*d-.19*t, .065*w-.07*t+.035*run*w,
            .21*w-.08*d+.24*snap+.15*recover, .16*w-.20*d-.14*t, .13*w-.14*d-.12*t,
            -.08*w+.18*d+.13*recover, -.13*w+.12*t, -.11*d+.08*recover
    end,
    -- Left maul. Counterbalance with the free palm and let the weight settle.
    Otch=function(cast,w,d,t,q,run)
        local load=w*(1-d)
        local fall=t*(1-q)
        if cast then
            return -.09*load-.18*d-.08*fall, .16*w-.17*d+.12*t, .13*w-.12*d-.07*fall,
                -.14*w-.24*d+.09*q-.17*fall, -.18*w+.21*d-.14*t, .16*w-.13*d-.18*t,
                -.34*w-.22*d-.16*fall, -.19*load+.18*d+.12*t, .21*w-.17*d-.15*t
        end
        return .075*load-.16*d-.11*fall, .09*w-.16*d-.12*fall, .11*w-.08*d-.09*t+.03*run*load,
            .12*w+.09*d-.15*fall, -.14*w+.13*d+.17*fall, -.20*w+.09*d+.13*t,
            .19*load-.24*d+.08*q-.11*t, .15*w-.17*d+.10*t, -.18*load-.12*fall
    end,

-- Glass Magus. A tight forward jab, or a raised ward with the palm held open.
Hamg=function(cast,w,d,t,q,run)
    local lift=w*(1-w)*4
    if cast then
        return -.12*w+.14*d+.06*t, .23*w+.15*d+.18*t, .09*w-.08*d,
            -.18*w+.39*d+.16*t-.09*q, .13*w-.14*d, .12*w-.22*d-.08*t,
            -.28*w+.31*d+.26*t-.15*q, .16*w-.14*d-.16*t, .21*w-.18*d-.09*t
    end
    return -.09*w-.08*d+.06*q, .18*w-.09*d+.24*t, .05*w-.05*t+.024*run*w,
        -.25*w-.13*d+.14*q+.17*t, .14*w-.09*d+.08*t, .23*w-.09*lift-.06*d,
        -.31*w-.17*d+.11*t, .18*w-.11*t, .18*w+.10*d-.12*q
end,
-- Mire Oracle. Sweep the lotus outside the wide hat and spiral the free hand back.
HC30=function(cast,w,d,t,q,run)
    local turn=4*d*(1-d)
    if cast then
        return -.21*w+.08*d-.09*t, -.23*w+.27*d+.21*t-.11*q, -.15*w+.18*d+.12*t,
            .09*w+.22*d-.18*t-.16*q, -.24*w+.27*d-.18*t, -.12*w-.27*d-.19*turn,
            -.44*w+.16*d+.34*t, -.21*w+.19*d+.23*t, .17*w-.26*d+.13*t
    end
    return -.14*w+.10*d-.06*q, -.16*w+.19*d-.09*t, -.09*w+.11*d+.055*run*t,
        -.06*w+.15*d-.12*q, -.19*w+.16*d+.21*t, -.08*w-.21*d-.13*t,
        -.15*w+.08*d-.16*t, -.11*w+.17*d-.10*t, .12*w-.17*d+.12*t
end,
-- Frost Regent. Keep the crown level through a measured point. Cast with a downward beat.
U008=function(cast,w,d,t,q,run)
    local beat=d*(1-t)
    if cast then
        return .08*w-.17*beat-.12*t-.09*q, .14*w+.22*d-.12*t, .11*w-.09*d,
            .16*w-.27*beat-.20*t-.16*q, .16*w-.18*d+.10*t, -.05*w-.16*d-.31*t,
            .13*w-.34*beat-.27*t-.14*q, .21*w-.17*d+.14*t, -.14*w+.24*d+.12*t
    end
    return -.23*w+.18*d-.11*q, .16*w+.21*d+.09*t, .11*w-.08*d+.026*run*w,
        -.30*w+.24*beat+.13*t-.15*q, .15*w-.12*d-.14*t, .17*w-.12*d-.28*t,
        -.21*w-.27*d+.19*t, .17*w+.11*d-.14*t, .12*w+.10*d-.11*t
end,

-- Comet Archer lifts into a high draw, then lets the bow dip past release.
-- Rotate both shoulders equally so the authored draw and rest stay aligned.
Emoo=function(cast,w,d,t,q,run)
    if cast then
        local lift=.19*w+.055*d-.13*t+.05*q
        return .085*w-.095*d+.048*t, -.14*w+.115*t, -.12*w+.085*d-.045*t,
            lift,0,0,lift,0,0
    end
    local draw=.105*w-.075*t+.042*q
    return -.043*w+.065*q-.03*t, -.065*w+.073*t, -.072*w+.055*q+.018*run*t,
        draw,0,0,draw,0,0
end,

-- Storm Rider braces the stock, absorbs the kick and lowers it to reset.
O00C=function(cast,w,d,t,q,run)
    if cast then
        local sweep=-.115*w+.16*d-.085*t+.055*q
        return -.09*w+.11*d-.08*t, .155*w-.135*d-.052*t, .105*w-.14*d+.06*q,
            sweep,0,0,sweep,0,0
    end
    local recoil=-.08*w+.145*q-.085*t
    return -.078*w+.115*q-.052*t, .052*w-.084*q+.043*t, .038*w+.092*q-.042*t+.015*run*w,
        recoil,0,0,recoil,0,0
end,

-- Iron Belly loads both gauntlets for a spell. In a punch the free fist
-- stays high until the striking shoulder recoils, then returns to guard.
UC00=function(cast,w,d,t,q,run)
    if cast then
        return .117*w-.155*d+.096*q-.036*t, -.105*w+.082*t, .062*w-.08*d,
            .24*w-.215*d+.09*q,.095*w-.14*d,.135*w-.095*t,
            .18*w-.19*d+.11*q,-.122*w+.105*d,-.15*w+.09*t
    end
    return .062*w-.088*d+.07*q-.024*t, .028*run*w, -.038*w+.03*t,
        -.145*w+.148*d-.125*q+.065*t,.12*d-.073*t,.074*w-.068*d,
        .116*w+.138*d-.072*t,-.09*d+.066*t,-.081*w-.057*d+.055*t
end,
}

function Motion.pose(a,b)
    local r = a.legs
    if not r then return end
    -- Merge once on first pose, after all motion tables have loaded.
    if freeGestures then
        for id,fn in freeGestures do signaturePose[id]=fn end
        freeGestures=nil
    end
    local k, h = a.style, a.hand
    local d,t,w,e = a.drive,a.follow,a.wind or 0,a.engage or 0
    if a.regentTurn then
        b*=R(0,a.regentTurn,0)
        e=1
    end
    local bank,l,p = a.bank,a.left,a.right
    local run = (p-l)*.5
    local arms = r.arms
    if k=="cart" then
        joint(r.head,b,-.12*w+.42*d-.14*t,.10*w,0)
        local angle = a.wheel or 0
        joint(r[-1],b,angle,0,0)
        joint(r[1],b,angle,0,0)
        joint(arms[-1],b,angle,0,0)
        joint(arms[1],b,angle,0,0)
        return
    end
    if k=="fixed" then
        joint(r.head,b,.23*w-.28*d,.53*t,0)
        if arms then
            joint(arms[1],b,0,0,.45*d)
            joint(arms[-1],b,0,0,-.45*d)
        end
        return
    end
    local beast = k=="wing" or k=="beast" or k=="spider"
    local magic = a.casting or k=="staff" or k=="spell"
    local bow = k=="bow" or k=="glider"
    local rifle = k=="gun" or k=="crossbow"
    local heavy = k=="hammer" or k=="axe" or k=="anchor" or k=="mace"
    local glacier = a.code=="EC11" and k=="fists"
    local iron = a.code=="UC00" and k=="fists"
    local punch = k=="fists" or k=="piston"
    if punch and a.reverse then h=-h end
    local q=a.kick or 0
    local v=a.variant or 0
    local moon=a.artTeam==2
    local plant=d+(1-d)*t
    local plated=a.guard or iron or k=="piston" or heavy
    local upper=b
    local pitch,yaw,roll=0,0,0
    local shift=0
    local blade=k=="sword" or k=="sunblade"
    local stagger=(a.flinch or 0)*(1-e)
    local runSample=a.runPose
    local locomotion=if runSample then a.weight*(1-e) else 0
    local moving=(a.wasHero or a.closeMotion) and (r.torso or runSample) and not beast and k~="glider" and k~="tide"
        and (a.weight>0 or bank~=0)
    if e>0 then
        if glacier and not magic then
            pitch=.10*w-.52*plant-.061*q
            yaw=.045*(t-w)
            roll=.024*(d-w)
        elseif iron and not magic then
            -- Plant the chassis. Let the piston drive and spring back.
            pitch=.052*w-.148*d+.089*q-.012*t
            yaw=h*(-.085*w+.179*d-.044*q)
            roll=h*(.022*d-.014*t)
        elseif beast then
            pitch=.19*w-.23*d-.09*t
            yaw=.15*w-.18*t
        elseif magic then
            pitch=.37*w-.31*d-.04*t+.24*q
            yaw=h*((moon and .28 or .49)*w+(moon and .62 or .52)*d+(moon and .28 or .74)*t-.10*q)
            roll=h*(.16*w-.12*d+.07*q)
            shift=h*(-.076*w+.044*t)
        elseif bow or rifle then
            -- Bows and long guns were authored across the chest. Turn the
            -- shoulders broadside and leave the head looking downrange.
            local across = (bow and r.head) or a.code=="nhea" or r.pairedGrip or k=="crossbow"
            yaw=(across and -1.28 or bow and -.50 or -.34)*e + .33*t-.12*d
            pitch=-.14*w+(rifle and .21 or .04)*d+.16*q-.13*t
            roll=-.15*w+.025*d+.18*q
        elseif blade then
            -- Slash across the open side then peel the shoulder back.
            yaw=h*((-.89+v*.29)*w+.47*d+.90*t-.20*q)
            pitch=.12*w-.21*d-.11*t+.14*q
            roll=h*(-.19*w+.09*d+.28*t)
            shift=h*(.105*w-.091*t)
            if a.code=="Hmkg" then
                yaw=h*(-.43*w-.22*d-.18*t+.045*q)
                roll=h*(-.10*w+.06*d+.085*t)
            end
        elseif k=="axe" then
            pitch=.43*w-.52*d-.37*t+.08*q
            yaw=h*(-.52*w+.37*d+.83*t)
            roll=h*(-.27*w+.16*d+.10*t)
            shift=h*(.094*w-.085*t)
        elseif punch then
            pitch=.24*w-.32*d-.10*t+.16*q
            yaw=h*(-.50*w+.53*d+.26*t-.17*q)
            roll=h*(-.16*w+.18*d-.10*q)
        else
            yaw=h*((-.70+v*.38)*w+.42*d+(moon and .69 or .54)*t-.12*q)
            pitch=(heavy and .27 or .17)*w-(heavy and .31 or .24)*d-.15*t+.09*q
            roll=h*(-.13*w+.10*d+.16*t)
            shift=h*(.085*w-.06*t)
        end
    end
    local pose=e>0 and Profiles.motion(a)
    if pose then
        -- Preserve the two-handed release plane by changing the common
        -- torso frame only during draw and recovery for bows and rifles.
        local twist=pose[3]
        yaw+=h*twist*(w-.63*t)
        pitch+=pose[4]*(.53*w+.61*q)-pose[1]*.28*d
        roll+=h*pose[2]*(.49*w-.36*t)
        if a.code=="HC24" or a.code=="OC27" then pitch-=.09*plant end
    end
    -- Use the same contact / recovery envelopes as the normal attack.
    -- Rotate around the hip, leaving the root and both planted feet alone.
    local rich=pose and a.visualTier=="Legendary"
    local role=a.castRole
    local slam=role=="quake" or role=="plate"
    local summon=role=="bone" or role=="star" or role=="pack" or role=="storm" or role=="bloom"
    if rich then
        if magic then
            pitch+=if slam then .13*w-.28*plant elseif summon then .15*w+.17*d else .09*w-.11*d
            yaw+=h*(.19*d-.15*w+.12*t)*pose[2]*4
        elseif bow then
            pitch+=.16*q-.12*t
            roll+=h*(.14*w-.15*t)
        else
            yaw+=h*(-.21*w+.15*d+.17*t)
            roll+=h*(.15*t-.10*w)
        end
    end
    -- The sword, glove and forearm share the left shoulder pivot. Lead
    -- with that shoulder, cross at drive, then peel toward the open side.
    local tyrant=rich and Night.active(a) and h==-1 and blade and (not a.casting or role=="gale")
    local load,drive,finish=w,d*(1-t),t
    if tyrant then
        local gale=role=="gale"
        if gale then
            -- Open the wings, raise the left grip, then thrust palm-out.
            pitch=.21*load-.126*drive-.067*finish
            yaw=-.19*load-.44*drive+.18*finish
            roll=-.24*load+.18*drive+.08*finish
            shift=-.088*load+.122*drive+.072*finish
        else
            -- Wind across the rear hip and let the near shoulder close.
            pitch=.18*load-.24*drive-.245*finish+.042*q
            yaw=.88*load-.78*drive-1.18*finish
            roll=.24*load-.05*drive-.31*finish
            shift=.126*load-.052*drive-.122*finish
        end
    end
    local regent=rich and h==1 and blade and Regent.active(a)
    if regent then
        pitch,yaw,roll,shift=Regent.chest(a,load,drive,finish,q)
    end
    local elder=rich and a.code=="EC02" and k=="staff" and h==-1 and e>0
    if elder and not a.casting then role=nil end
    if elder then pitch,yaw,roll,shift=RootElder.chest(role,load,drive,finish,q) end
    local binder=rich and WolfBinder.active(a) and (k=="staff" or k=="fists")
    if binder then
        pitch,yaw,roll,shift=WolfBinder.torso(a,h,load,drive,finish,q)
    end
    local chief=rich and Warren.active(a) and h==-1 and k=="axe" and e>0
    if chief then pitch,yaw,roll,shift=Warren.chest(a,load,drive,finish,q) end
    local veil=rich and h==-1 and k=="staff" and Veil.active(a)
    local veilRole=veil and a.casting and role
    if veil then
        pitch,yaw,roll,shift=Veil.chest(veilRole,load,drive,finish,q)
    end
    local scribe=rich and a.code=="Ulic" and h==-1 and Scribe.gesture(a)
    if scribe then pitch,yaw,roll,shift=Scribe.chest(scribe,load,drive,finish,q) end
    local cinder=rich and blade and h==-1 and Cinder.active(a)
    local cinderRole=a.casting and role or nil
    if cinder then pitch,yaw,roll,shift=Cinder.chest(cinderRole,load,drive,finish,q) end
    local winter=Hawk.active(a) and h==-1 and k=="bow" and r.bowRest
    if winter and e>0 then
        pitch,yaw,roll,shift=Hawk.chest(a,load,drive,finish,q)
    end
    local matron=rich and h==-1 and k=="staff" and Silk.active(a)
    local pole,palm,turnPole,tiltPole,turnPalm,tiltPalm
    if matron then
        pitch,yaw,roll,pole,palm,turnPole,tiltPole,turnPalm,tiltPalm=Silk.pose(a,load,drive,finish,q)
    end
    local gesture=e>0 and a.wasHero and signaturePose[a.code]
    local mix,grip,turn,tilt,palmAngle,open,fan
    if gesture then
        local lean,twist,bankAngle
        lean,twist,bankAngle,grip,turn,tilt,palmAngle,open,fan=gesture(a.casting,w,d,t,q,run)
        -- Keep the stride under the load, plant at release and free the arms on recovery.
        mix=ease(e)*(1-.30*a.weight*(1-clamp(d,0,1)))
        pitch+=mix*lean
        yaw+=mix*twist
        roll+=mix*bankAngle
    end
    local bend=e>0 or moving or stagger>0
    if bend then
        -- Shoulder counter-rotation follows distance. Bank smoothly through
        -- turns without rotating planted feet or adding horizontal root drift.
        if moving then
            local free=1-e
            if a.wasHero then
                -- Transfer weight across the belt at mid-stance. Pitch
                -- and shoulder turn trail the planted foot toward toe-off.
                local support=math.cos(tau*a.cycle)*a.weight
                local compact=bow or rifle or k=="staff"
                local lean=if compact then .105 elseif plated then .18 else .157
                pitch-=(lean*(.66+.62*(a.runBlend or 0))*a.weight+.048*run*run)*free
                yaw+=((compact and .16 or .32)*run+.058*support+.105*bank)*free
                roll+=(.14*bank-.061*support-.042*run)*free
                shift+=(plated and .061 or .043)*support*free
            else
                pitch-=.087*a.weight*free
                yaw+=(.24*run+.12*bank)*free
                roll+=(.15*bank-.052*run)*free
            end
        end
        if stagger>0 then
            -- Brief shoulder twist, then unwind as the torso rights itself.
            pitch+=.32*stagger
            local twist=if a.criticalHit then .29 else .12
            yaw+=h*twist*stagger*stagger
            roll+=h*.13*stagger
        end
        -- Lift the staff shoulder through the last part of the return.
        -- Follow decays to zero with the gesture, including an interrupted cast.
        if t>0 and a.wasHero and k=="staff" then
            local clearance=if a.code=="O00D" then .45 elseif a.code=="OC04" then .23 elseif a.code=="H00U" then .18 else 0
            roll-=clearance*t*(1-clamp(d,0,1))
        end
        local hip=a.hip
        -- Chest compression, confined to the overlap between coat and belt.
        -- Never move the root, projected UI, tracking ring, or foot pivots.
        if a.wasHero and k=="staff" and t>0 and (a.code=="HC06" or a.code=="H00S" or a.code=="UC07") then
            roll-=.155*t*(1-clamp(d,0,1))
            -- The two long ferrules need a final shoulder lift as the
            -- main recovery fades. Vanishes at contact and at rest.
            if a.code=="HC06" or a.code=="H00S" then
                roll-=.14*t*(1-t)^4*(1-clamp(d,0,1))
            end
        end
        local load=if plated or glacier then .092*w+.055*q else .038*w+.036*q
        if not magic and glacier then load=.046*w+.135*plant+.090*q
        elseif not magic and iron then load=.014*w+.018*q end
        if runSample then
            local x,y,z=runSample.chest:ToOrientation()
            pitch=pitch*e+x*locomotion
            yaw=yaw*e+y*locomotion
            roll=roll*e+z*locomotion
            shift=shift*e+runSample.j.Root.Transform.X*.5*locomotion
        end
        upper=b*F(shift*hip,hip*(1-load),0)*R(pitch,yaw,roll)*F(0,-hip,0)
    end
    if r.torso then
        if bend or a.restoreChest then r.torso.group:PivotTo(upper*r.torso.at) end
        a.restoreChest=bend
    elseif (e>0 or runSample) and a.m then
        -- Procedural fallbacks have a rigid trunk. Legs below still use b.
        a.m:PivotTo(upper)
    end
    if runSample and r.head and e==0 then
        r.head.group:PivotTo(upper*r.head.at*F():Lerp(runSample.neck,locomotion))
    else
    joint(r.head,upper,-.56*pitch+(beast and -.43 or -.08)*d+.045*run+.27*stagger,
        -.78*yaw+.22*bank,-.54*roll+.036*bank)
    end
    joint(r.tail,upper,.39*d-.26*w,.65*run-.33*bank+.52*t,0)
    joint(r.surge,b,0,.56*run+1.26*t,0)
    joint(r.cape,upper,-.28*a.weight-.39*t,.15*run-.33*yaw,.15*bank)
    if k=="spider" then
        for i,j in ipairs(r) do
            local odd=(i%2==1)~=(i>#r/2)
            joint(j,b,(odd and l or p)*.81+(i<=2 and .81*d-.47*w or 0),
                odd and -.29*t or .29*t,0)
        end
        return
    end
    if k=="wing" then
        local flap=.44*math.sin(tau*a.cycle)*a.weight+.61*t-.53*w
        -- A brisk downstroke and longer recovery, easing out on attacks.
        if not a.wasHero then flap+=.095*math.sin(2*tau*a.cycle)*a.weight*(1-e) end
        joint(arms[-1],upper,0,-.42*d,-flap+.14*bank)
        joint(arms[1],upper,0,.42*d,flap+.14*bank)
        joint(r[-1],b,l*.35+.91*d,0,0)
        joint(r[1],b,p*.35+.91*d,0,0)
        return
    end
    if k=="beast" then
        joint(r[-1],b,l,0,0)
        joint(r[1],b,p,0,0)
        joint(arms[-1],b,p+.70*d-.29*w,0,0)
        joint(arms[1],b,l+.68*d-.20*w,0,0)
        return
    end
    local float = k=="glider" or k=="tide" or k=="trident" or a.code=="uaco"
    local lift=a.stepLift or 0
    if runSample then
        joint(r[-1],b*F(0,runSample.leftLift,0),l,0,0)
        joint(r[1],b*F(0,runSample.rightLift,0),p,0,0)
    else
    joint(r[-1],if lift>0 then b*F(0,lift,0) else b,float and .28*l or l,0,0)
    joint(r[1],if lift<0 then b*F(0,-lift,0) else b,float and .28*p or p,0,0)
    end
    if not arms then return end
    local main,off,sweep,arc,guardYaw,guardRoll=0,0,0,0,0,0
    local gait = (bow or rifle) and .12 or magic and .39 or k=="lance" and .36 or .75
    if e>0 then
        if magic then
            -- Sun presents the pole outboard. Moon sweeps across the body.
            -- The casting palm opens after the pole has come forward.
            main=(moon and .77 or .63)*w-(moon and .93 or 1.02)*d+.34*q-.38*t
            off=(moon and 1.94 or 1.69)*w+1.44*d+.28*q+.59*t
            sweep=-.25*w+.12*d+(moon and .43 or -.23)*t
            arc=-(moon and .67 or .84)*w-.16*d-.30*q+(moon and .37 or -.59)*t
            guardYaw=-.65*w-.29*d+.18*t
            guardRoll=-.96*w-.31*d-.61*t
        elseif bow then
            -- Aim across the chest. At release the shaft and the rest use
            -- the same rotation about the two collinear shoulder pivots.
            main=.35*w-.07*d+.23*q+.12*t
            off=main-.63*w+.46*t+.14*q
            sweep=.12*w-.12*t
            arc=-.21*w+.20*t
            guardYaw=-.64*w+.18*t
            guardRoll=.48*w-.79*t
        elseif rifle then
            main=-.13*w+.32*d+.17*q-.13*t
            off=main
            sweep=r.pairedGrip and 0 or .19*w-.13*d
            arc=r.pairedGrip and 0 or .10*d
        elseif k=="tide" or k=="trident" then
            main,off=1.63*w+1.20*d+.29*t,1.54*w+1.12*d+.45*t
            sweep,arc,guardRoll=.45*d,.81*w+.23*d,-.81*w-.23*d
            if k=="trident" then h,main=-1,.34*w-.86*d-.42*t end
        elseif k=="lance" then
            main,off=.41*w-1.09*d-.41*t,-.34*w+.46*d
            sweep,arc=.25*d,-.42*w+.12*d
        elseif glacier then
            -- Paired raised gauntlets drop together over the braced legs.
            main,off=1.18*w+.43*plant-.065*q,1.15*w+.43*plant-.055*q
            sweep,guardYaw=.10*plant,-.10*plant
            arc,guardRoll=.19*w-.045*plant,-.19*w+.045*plant
        elseif iron then
            main,off=-.39*w+.84*d+.25*t-.31*q,.43*w-.24*d+.33*t
            sweep,arc,guardRoll=.62*d,.12*w-.23*d+.045*t,-.14*e
        elseif blade then
            -- Retain the left or right weapon socket for every alternate cut.
            local high=a.reverse
            main=(high and .97 or .48)*w-1.19*d-.81*t+.22*q
            sweep=(-.67+v*.42)*w+.56*d+.71*t
            arc=-(high and .44 or 1.07)*w+.36*d+(high and .76 or .41)*t
            off=.96*w-.29*d+.73*t
            guardRoll=-.38*e
            if a.code=="Hmkg" then
                -- Keep the blade on the open side, beyond the cloak.
                main=.34*w-1.24*d-.93*t+.24*q
                sweep=-.31*w+.12*d+.17*t
                arc=-.74*w-.36*d-.29*t
            elseif a.code=="hfoo" then
                -- The infantry blade already lies diagonally across the chest.
                sweep=-.45*w-.86*d-.29*t
                arc=-.26*w+.09*d+.22*t
            end
        elseif k=="axe" then
            main=1.32*w-1.68*d-1.13*t+.17*q
            sweep=-.26*w+.18*d+.58*t
            arc=-.66*w+.03*d+.48*t
            off=1.23*w-.51*d+.63*t
            guardRoll=-.49*e
        elseif punch or k=="mace" then
            main=-.79*w+(k=="piston" and 1.21 or 1.00)*d+.53*t-.23*q
            off=1.01*w-.59*d+.39*t
            sweep,arc,guardRoll=-.21*w+.38*d,.46*w+.12*t,-.30*e
        else
            local down=k=="hook" or a.code=="uC20" or a.code=="nass" or a.code=="esen"
            local sign=down and 1 or -1
            local cross=a.reverse and not heavy and k~="dual"
            main=sign*(-(cross and .31 or .75)*w+(heavy and 1.31 or .95)*d+.82*t-.18*q)
            sweep=(-.41+v*.48)*w+.29*d+.31*t
            arc=sign*(((cross and .93 or .55)+v*.77)*w-.04*d-(cross and .61 or .30)*t)
            off=.76*w-.45*d+.34*t
            guardRoll=-.31*e
            if k=="dual" then
                off=(a.code=="uC20" and 1 or -1)*(-.36*d+1.15*t)
                guardYaw=.28*d-.61*t
                guardRoll=-.55*d+.16*t
            elseif k=="wrench" then
                main=.18*w-.89*d+.19*t
            end
        end
        if a.guard and not magic then
            off,guardRoll=.88*w-.14*d+.49*t,-(.33*e+.18*w)
            guardYaw=.35*w-.41*d
        end
    end
    if e>0 and a.wasHero and a.visualTier~="Legendary" and not r.pairedGrip then
        if a.casting and not bow and not rifle then
            off+=.19*w-.14*t
            guardRoll-=.16*w+.12*t
        elseif bow and not magic then
            off+=.22*q
            guardYaw-=.16*q
        elseif (blade or k=="axe") and not magic and a.code~="Hmkg" then
            sweep+=.14*t
            arc+=.12*t-.07*w
        end
    end
    if pose then
        local lift,fan,twist,kick=pose[1],pose[2],pose[3],pose[4]
        if bow and not magic then
            -- The shaft and bow rest share a pivot plane at release.
            off-=lift*w
            guardRoll+=fan*(w-t)
        elseif rifle and not magic then
            main+=kick*q
            off+=kick*q
        elseif glacier and not magic then
            main+=lift*w-.08*plant+kick*q
            off+=lift*w-.08*plant+kick*q
            arc+=fan*w
            guardRoll-=fan*w
        else
            main+=lift*w+kick*q-.53*lift*d
            arc+=fan*(w-.59*t)
            sweep+=twist*(d-.39*t)
            guardRoll-=fan*(w+.62*d)
            if a.code=="Udre" then off+=.32*w-.21*t sweep+=.23*d end
            if a.code=="OC04" then arc+=.23*d-.16*q end
            if a.code=="HC24" then sweep-=.22*w main+=.12*q end
        end
    end
    if rich then
        if magic then
            main+=if slam then .21*w-.32*d elseif summon then .19*w+.66*d+.41*t else .18*w-.12*d+.16*q
            off+=if slam then -.71*plant else .26*w+.28*t
            arc+=pose[2]*(1.1*w-.97*t)
            guardRoll-=.25*w+.14*t
        elseif bow then
            -- Both grips rotate together at release.
            main+=.18*w+.21*q
            off+=.18*w+.21*q
        elseif blade then
            main+=.26*w+.18*q-.12*t
            sweep+=.17*(t-w)
            arc+=pose[2]*(w-d)
        elseif heavy then
            arc-=.25*w
            sweep+=.21*t
            main+=.21*q
        end
    end
    if tyrant then
        local gale=role=="gale"
        if gale then
            main=.82*load-.62*drive+.18*finish
            sweep=-.73*load+.47*drive-.34*finish
            arc=.97*load+.46*drive+.93*finish
            off=-.51*load+1.42*drive+.52*finish
            guardYaw=.21*load-.24*drive-.66*finish
            guardRoll=-1.04*load-.19*drive-.77*finish
        else
            main=(a.reverse and -.19 or .25)*load-.88*drive-.43*finish+.10*q
            sweep=-.38*load+.46*drive+1.43*finish
            arc=(a.reverse and .65 or .19)*load+.30*drive-.51*finish
            off=.97*load-.42*drive+.44*finish
            guardYaw=.44*load-.47*drive-.38*finish
            guardRoll=-.68*load-.23*drive-1.16*finish
        end
    end
    if regent then
        main,sweep,arc,off,guardYaw,guardRoll=Regent.arms(a,load,drive,finish,q)
    end
    if elder then main,off,sweep,arc,guardYaw,guardRoll=RootElder.arms(role,load,drive,finish,q) end
    if binder then
        main,off,sweep,arc,guardYaw,guardRoll=WolfBinder.arms(a,load,drive,finish,q)
    end
    if chief then main,sweep,arc,off,guardYaw,guardRoll=Warren.arms(a,load,drive,finish,q) end
    if veil then
        main,off,sweep,arc,guardYaw,guardRoll=Veil.arms(veilRole,load,drive,finish,q)
    end
    if scribe then main,off,sweep,arc,guardYaw,guardRoll=Scribe.arms(scribe,load,drive,finish,q) end
    if cinder then
        main,sweep,arc,off,guardYaw,guardRoll=Cinder.arms(cinderRole,load,drive,finish,q)
    end
    if winter then
        main,off,sweep,arc,guardYaw,guardRoll=Hawk.arms(a,load,drive,finish,q)
    end
    if gesture then
        main+=mix*grip
        sweep+=mix*turn
        arc+=mix*tilt
        off+=mix*palmAngle
        guardYaw+=mix*open
        guardRoll+=mix*fan
        -- The stock spans both shoulders. Avoid the generic open-palm spell pose.
        if r.pairedGrip and a.casting then
            main=.31*w-.18*d+.14*q+.11*t+mix*grip
            off=main
            sweep,arc,guardYaw,guardRoll=0,0,0,0
        end
    end
    if matron then main,off,sweep,arc,guardYaw,guardRoll=pole,palm,turnPole,tiltPole,turnPalm,tiltPalm end
    -- Blend out every carry offset before the authored attack takes over.
    -- Use the actual grip side, including the right-handed H00P and HC22.
    if a.wasHero and a.weight>0 and e<1 then
        local free=1-e
        local amount=a.weight*free
        local swing=h*run*free
        gait=0
        if bow or r.pairedGrip then
            -- Collinear shoulders allow only common pitch. A separate
            -- bank or arm flinch would pull the support hand off the stock.
            local carry=(bow and .135 or .19)*amount+.063*swing
            main+=carry
            off+=carry
            bank*=e
            stagger*=e
        elseif k=="staff" or r.staffTip then
            -- Lift the lower end clear of the ground, particularly on
            -- HC06 and H00S. The pole stays on the authored arm.
            main+=.235*amount-.102*swing
            arc-=.074*amount
            off+=.17*amount+.86*swing
            guardRoll-=.115*amount
        elseif rifle then
            main+=.17*amount-.21*swing
            off+=.14*amount+.68*swing
            guardRoll-=.095*amount
        elseif punch then
            main+=.35*amount-.80*swing
            off+=.35*amount+.80*swing
            arc+=.105*amount
            guardRoll-=.105*amount
        else
            main+=(heavy and .21 or .115)*amount-(heavy and .29 or .53)*swing
            arc-=(heavy and .13 or .085)*amount
            off+=(a.guard and .31 or .14)*amount+(a.guard and .235 or .88)*swing
            guardRoll-=(a.guard and .18 or .11)*amount
        end
    end
    local counter=h*run*gait*(1-.9*e)
    -- The Crypt Weaver nock rides the opposite arm. Cast on their shared axis.
    if gesture and a.code=="E00C" and a.casting then
        local carry=.135*a.weight*(1-e)+.063*h*run*(1-e)
        main=.34*w-.10*d+.17*q+.15*t+mix*grip+carry
        off=main
        sweep,arc,guardYaw,guardRoll=0,0,0,0
        counter,bank,stagger=0,0,0
    end
    if r.pairedGrip and not magic then counter=0 end
    if a.wasHero and a.weight>0 and e<1 then
        local carry=carryByHero[a.code]
        if carry then
            local easeOut=1-e
            local lift=(carry[1]*a.weight+carry[2]*run)*easeOut
            main+=lift
            if bow then
                off+=lift
            else
                off+=carry[3]*a.weight*easeOut
                arc+=carry[4]*a.weight*easeOut
            end
        end
    end
    if bow and not magic then
        counter*=1-e
        bank*=1-e
    end
    if not a.wasHero and a.weight>0 and e<1 then
        local free=1-e
        local carryWeight=a.weight*free
        if r.pairedGrip then
            -- Shared pitch about the shoulder line keeps both grips together.
            local lift=(.10*a.weight-.055*math.abs(run))*free
            main+=lift
            off+=lift
        elseif a.code=="opeo" or a.code=="o006" or a.code=="n009" then
            -- Keep the tool near its authored shoulder and pump the free arm.
            main+=.63*counter*free
            arc+=.085*carryWeight
        elseif a.guard then
            off-=.70*counter*free
            guardRoll-=.10*carryWeight
        end
    end
    -- Carry both grips together in motion. Flinch still moves the chest.
    if winter then counter,bank,stagger=0,0,0 end
    if a.code=="O00C" and r.pairedGrip then
        counter,bank,stagger=0,0,0
    end
    if runSample and locomotion>0 then
        local shared=bow or r.pairedGrip
        local function driveArm(side,x,y,z)
            local arm=arms[side]
            if not arm then return end
            local target=runSample[side]
            if shared then
                local angle=runSample[h]:ToOrientation()
                target=R(.15+.26*angle,0,0)
            end
            arm.group:PivotTo(upper*arm.at*R(x,y,z):Lerp(target,locomotion))
        end
        driveArm(h,main-counter-.23*stagger,h*sweep,h*arc+.075*bank)
        driveArm(-h,off+counter+.38*stagger,h*guardYaw,h*guardRoll+.075*bank)
        return
    end
    joint(arms[h],upper,main-counter-.23*stagger,h*sweep,h*arc+.075*bank)
    joint(arms[-h],upper,off+counter+.38*stagger,h*guardYaw,h*guardRoll+.075*bank)
end

-- Remaining Pass profiles. Rime Trapper keeps its authored strike.
-- Gale Warden. The long BladeTip is 4.304 above the grip. Lead the
    -- cut from the ribs, keep the wrist quiet and turn around the Vortex.
signaturePose.Edem=function(cast,w,d,t,q,run)
        local trail=t*(1-d)
        local arc=w*(1-d)-trail
        if cast then
            return -.095*w+.11*d-.06*trail, .28*arc-.16*d, .12*arc-.07*q,
                -.14*w+.18*d+.09*trail, -.19*w+.18*t, -.18*w+.16*q+.12*t,
                -.29*w+.15*d-.12*t, -.24*arc+.09*d, .17*w-.19*trail
        end
        return -.075*w+.095*d-.045*q, .105*w-.14*d-.11*trail, .085*arc+.032*run*w,
            -.055*w+.12*d-.07*trail, -.065*w+.09*d+.08*trail, -.14*w+.065*d-.09*t,
            .12*w-.21*d+.11*q, .18*w-.21*trail, -.16*w-.095*t
    end
    -- Hollow Sprite. Short left blade below the wing roots. The separate
    -- right Cast socket rises first, reaches through release, then folds in.
signaturePose.E00D=function(cast,w,d,t,q,run)
        local flick=q*(1-t)
        local fold=t*(1-q)
        if cast then
            return .075*w-.15*d+.075*fold, -.14*w+.19*d-.08*fold, -.11*w+.13*fold,
                -.24*w+.29*d+.13*t, .21*w-.16*fold, .23*w-.14*d+.11*fold,
                .13*w-.24*d-.27*fold, .22*w-.19*d+.15*t, .29*w+.16*d-.11*fold
        end
        return -.11*w-.08*d+.14*flick, -.19*w+.17*d+.23*fold, -.09*w+.12*d-.05*run*fold,
            .22*w-.18*d+.20*flick+.18*fold, .19*w-.24*d-.16*fold, .18*w-.16*d+.12*flick,
            -.17*w+.21*d-.19*fold, -.14*w+.18*t, .13*w-.14*flick
    end
    -- Road Baron. Edge and Tip almost align vertically. Drop the entire
    -- edge like a cleaver, let it hang, and pull back behind the free arm.
signaturePose.OC35=function(cast,w,d,t,q,run)
        local drop=d*(1-t)
        local hang=t*(1-q)
        if cast then
            return .14*w-.19*drop-.105*hang, .10*w-.12*d+.16*t, .09*w-.12*hang,
                .24*w-.18*drop+.12*q-.16*hang, -.18*w+.15*d-.08*t, -.14*w+.17*drop-.12*hang,
                -.34*w-.21*d+.13*t, -.16*w+.16*hang, .19*w-.14*d+.12*t
        end
        return .16*w-.16*drop-.12*hang, -.22*w+.14*d+.19*hang, .06*w-.08*d+.032*run*t,
            .27*w-.09*d-.13*hang, .22*w-.23*d-.18*t, .15*w-.13*d-.16*hang,
            .19*w-.21*drop+.09*q, .18*w-.17*t, -.15*w+.12*d-.07*t
    end
    -- Silent Fang. Tip flares outward beyond Edge. Draw the point back
    -- low, whip across the open side, and recoil clear of the cowl.
signaturePose.EC36=function(cast,w,d,t,q,run)
        local coil=w*(1-d)
        local snap=q*(1-t)
        local returnStroke=t*(1-d)
        if cast then
            return -.14*coil+.09*d+.09*snap, -.22*w+.17*d+.10*t, -.13*w+.11*d+.05*returnStroke,
                -.23*w+.12*d+.21*returnStroke, .24*w-.21*d+.14*t, .17*w-.22*d+.12*snap,
                -.19*w+.18*d-.26*t, .19*coil-.23*returnStroke, .21*w+.13*d-.17*t
        end
        return -.15*coil+.12*snap+.06*t, -.08*w-.15*d+.21*returnStroke, .13*w-.14*d+.08*snap+.026*run*w,
            -.18*w+.095*d+.17*snap+.14*returnStroke, -.19*w+.23*d-.21*returnStroke, -.17*coil+.12*d-.16*t,
            -.21*w+.19*d-.13*t, -.15*w+.19*snap, .11*w-.17*returnStroke
    end

-- Grove Beast. The left AxeEdge sits far beyond the grip. Clear the
-- twin crown points with a lateral cut and catch the returning haft high.
signaturePose.H00R=function(cast,w,d,t,q,run)
    local catch=t*(1-d)
    local snap=q*(1-t)
    if cast then
        -- Open the branches from a tucked guard, palm leading the release.
        return -.24*w+.21*d-.12*snap, .34*w+.18*d+.22*catch, .14*w-.13*d+.07*t,
            -.26*w+.43*d-.13*q+.22*catch, .17*w-.24*d+.19*t, .24*w+.26*d-.12*snap,
            -.41*w+.31*d+.27*t, .25*w-.22*d+.12*catch, .33*w-.24*d+.13*snap
    end
    return -.23*w+.21*d+.15*t-.09*snap, .22*w-.25*d-.08*t+.19*catch, -.12*w+.024*d+.037*run*w,
        -.31*w+.26*d+.22*catch-.13*q, -.27*w+.19*d+.21*t-.17*catch, .16*w+.18*d+.09*snap,
        -.21*w+.24*d+.17*snap-.24*t, .19*w-.26*d+.11*t, .23*w-.21*d+.14*t
end
-- Rot Giant. Pull the axe close for a vertical chop. The long right fist
-- braces before the drop and swings through after the blade checks.
signaturePose.U006=function(cast,w,d,t,q,run)
    local brace=w*(1-d)
    local lag=t*(1-q)
    if cast then
        -- Fold around the belt, then thrust the fist out under the brow.
        return -.36*w-.13*d+.17*lag-.16*q, .27*w+.39*d-.18*lag, -.13*w+.21*d-.10*q,
            -.29*w+.32*d-.11*q+.15*t, .18*w-.17*d-.22*lag, .27*w+.19*d-.14*lag,
            -.54*w-.37*d+.23*q+.13*lag, .37*w+.22*d-.26*t, .35*w+.24*d-.19*t
    end
    return -.10*w+.10*d-.12*q+.04*lag, -.25*brace+.29*d+.34*t, -.17*brace-.10*d+.09*t+.03*run*t,
        .18*brace-.08*d+.21*q+.17*lag, .22*w-.26*d-.31*t, .24*w+.13*d-.14*lag,
        .27*brace+.38*d-.21*q+.23*lag, -.15*w+.18*d-.23*lag, -.21*w+.18*d-.11*t
end
-- Crypt Weaver. The arrow and nock are on the opposite shoulder from
-- the bow. Cant the chest, leaving both arms on the same pitch axis.
signaturePose.E00C=function(cast,w,d,t,q,run)
    local thread=4*t*(1-t)
    if cast then
        local pull=.13*w-.12*d-.09*q+.16*thread
        return -.17*w+.09*d-.08*t, -.21*w-.27*d+.14*t, -.08*w-.41*d-.15*thread-.21*t,
            pull,0,0,pull,0,0
    end
    local draw=.068*w-.13*q+.097*thread-.06*t
    return .096*w-.08*q+.057*t, .13*w-.14*thread, -.18*w-.10*q-.09*t-.095*d+.024*run*w,
        draw,0,0,draw,0,0
end

-- Stonepaw. Drive up from a low guard with the leading fist while the
-- other returns to the ribs. UnitMotion mirrors these sockets on repeats.
signaturePose.E00B=function(cast,w,d,t,q,run)
    if cast then
        -- Heave both paws up, then compress over the ground strike.
        return .115*w-.185*d+.062*q-.074*t, -.105*w-.115*d+.068*t, .065*w-.071*d,
            .24*w-.128*d+.114*q-.064*t,-.122*w+.093*d,.195*w-.114*d+.065*t,
            -.079*w-.29*d+.086*q-.112*t,.103*w-.076*d,.127*w-.089*t
    end
    local rise=4*w*d
    return -.142*w+.113*rise+.085*d-.058*t, .031*run*w, -.025*run*t,
        -.109*w+.186*d-.135*q+.067*t,.091*w-.116*d+.069*t,-.155*w-.121*rise+.065*q,
        -.133*w+.214*d+.086*t,.115*w-.118*d,.08*w-.117*d+.053*t
end
-- Rime Trapper. Keep the original paired Glacier slam intact. For spells,
-- gather at the chest and fan the two fists out, with a delayed wrist return.
signaturePose.EC11=function(cast,w,d,t,q,run)
    if not cast then return 0,0,0,0,0,0,0,0,0 end
    local thaw=4*t*(1-t)
    return -.119*w+.085*d-.072*q+.049*t, .123*w-.087*d-.09*t, -.064*w+.101*d-.07*t,
        .098*w+.235*d-.083*q+.075*t,.165*w-.218*d+.071*t,.222*w+.124*d-.082*thaw,
        -.24*w+.127*d-.092*t,.21*w+.144*d-.089*t,.175*w-.177*d+.092*thaw
end

-- Additional Pass gestures use the existing contact clock and movement blend.
-- Alehouse Adept. The outer Strike socket sits well past HammerHead.
    -- Rock out of the way, roll the head around, catch it on the return.
signaturePose.OC27=function(cast,w,d,t,q,run)
        local sway=w*(1-d)-t*(1-q)
        local catch=q*(1-t)
        if cast then
            return -.11*w+.13*catch-.09*t, .23*sway-.09*d, .19*sway-.07*d,
                -.18*w+.14*d-.17*t, -.29*sway+.12*catch, -.16*w+.24*d+.08*t,
                -.33*w-.15*d+.19*t, .21*sway-.12*d, .18*w-.26*t
        end
        return -.12*w+.07*d-.11*catch, -.14*w-.12*d+.16*t, .18*sway+.055*run*w,
            -.14*w+.16*d-.10*catch, -.21*w+.24*d+.13*t, -.27*sway+.12*catch,
            .23*w-.18*d+.16*catch, .12*w-.21*t, -.19*w+.14*d-.09*t
    end
    -- Dawn Herald. The Star already projects forward of the pommel.
    -- Raise it vertically for a cast and lead a short downward hit with the wrist.
signaturePose.HC23=function(cast,w,d,t,q,run)
        local light=t*(1-d)
        local flick=q*(1-t)
        if cast then
            return .065*w+.13*d-.07*light, .11*w+.18*d-.09*t, -.055*w+.06*flick,
                .21*w+.34*d+.16*light, .16*w-.13*light, -.15*w-.22*d+.08*t,
                -.18*w+.21*d-.12*light, .26*w+.13*d-.16*t, .16*w+.21*d-.09*t
        end
        return .085*w-.09*d+.075*flick, -.21*w+.15*d+.22*t, -.08*w+.09*t+.026*run*light,
            .18*w-.075*d+.23*flick+.105*light, .19*w-.24*d-.17*t, .13*w-.12*d+.08*light,
            -.13*w+.19*d+.09*t, -.09*w+.14*light, -.12*d+.07*flick
    end
    -- Grave Marshal. Long Tip above AxeCore: hold the haft high for the
    -- command gesture, then rake across and unwind instead of adding more dive.
signaturePose.UC31=function(cast,w,d,t,q,run)
        local drag=t*(1-q)
        local cross=d*(1-t)
        if cast then
            return -.12*w+.15*cross+.10*drag, .16*w-.14*d-.08*t, .09*w-.07*drag,
                .12*w+.29*d+.22*t, -.11*w+.17*cross-.17*drag, -.24*w-.12*d+.09*t,
                -.39*w-.25*d+.22*drag, -.21*w+.18*d+.16*drag, .24*w-.12*cross+.11*t
        end
        return -.13*w+.17*d+.085*drag, .18*w-.20*cross-.105*t, -.12*w+.14*d-.08*drag,
            -.17*w+.39*cross+.31*drag, -.27*w+.23*d+.18*drag, -.15*w+.32*cross+.29*t,
            .11*w-.21*d-.13*t, .16*w-.19*cross+.035*run*drag, -.17*w-.15*drag
    end
    -- Hoof Reaver. Compact left hammer and low pommel. Punch down with
    -- the shoulder, check the rebound, then haul the elbow back under the mane.
signaturePose.OC26=function(cast,w,d,t,q,run)
        local plant=d*(1-t)
        local recoil=q*(1-t)
        local pull=t*(1-d)
        if cast then
            return .09*w-.19*plant-.15*t, -.21*w+.23*d-.12*pull, -.14*w+.14*d-.07*t,
                -.21*w-.16*d+.19*recoil, .22*w-.24*plant+.16*t, .18*w-.23*d-.13*pull,
                -.31*w-.14*d-.17*t, .14*w-.22*d+.13*pull, .25*w+.15*d-.18*t
        end
        return .16*w-.17*plant-.10*t, -.12*w+.09*d+.20*pull, .095*w-.075*d+.04*run*pull,
            .29*w-.11*plant+.14*recoil-.12*t, .13*w-.18*d+.19*pull, -.19*w+.09*recoil-.13*t,
            .19*w-.23*plant+.19*pull, -.12*w+.17*recoil-.11*t, .12*w-.17*d+.17*pull
    end

-- Pearl Mystic. Cup the right hand below the pearl, then lift both hands
-- apart for the summon. A normal bolt rolls off the staff in a smaller circle.
signaturePose.H00U=function(cast,w,d,t,q,run)
    local cradle=4*w*(1-w)
    local open=d*(1-t)
    if cast then
        return -.31*w+.26*open+.13*t-.10*q, .32*w+.23*d+.34*t, .12*w-.11*open+.05*t,
            -.44*w+.53*open+.25*t-.12*q, .21*w-.17*open+.22*t, .24*w-.26*d-.16*cradle,
            -.57*w+.32*d+.39*t-.12*q, .34*w-.25*open-.15*t, .38*w-.28*d-.18*t
    end
    return -.18*w+.13*d-.07*q, .26*w-.10*open+.31*t, .10*w-.08*d+.035*run*t,
        -.39*w+.12*open+.23*t-.19*q, -.12*cradle+.17*w-.16*d+.26*t, .19*w-.22*cradle-.08*d+.16*t,
        -.35*w-.19*open+.16*t, .23*w-.09*d+.11*t, .23*w-.14*q+.14*t
end
-- Mirror Imp is a melee unit. Turn the short mirror pole across the
-- target, brace the other arm, and let the rim rebound after contact.
signaturePose.O00D=function(cast,w,d,t,q,run)
    local cross=d*(1-t)
    local recoil=q*(1-t)
    if cast then
        -- Present the mirror upright as the empty hand fans away from it.
        return -.24*w+.19*d-.09*q, .34*w+.42*d-.12*t, .02*w-.39*d+.08*t,
            -.53*w+.58*d-.31*t-.26*q, .24*w-.22*d-.32*t, -.15*w-.24*d-.45*t,
            -.49*w+.18*cross+.29*t, .31*w-.28*d+.14*t, .37*w-.34*d-.15*t
    end
    return -.17*w+.08*cross-.05*t+.05*recoil, .46*w-.19*cross-.38*t+.14*q, -.25*w-.20*cross+.14*t+.04*run*w,
        -.18*w+.25*cross-.44*t+.14*recoil, -.25*w+.23*cross+.16*t, -.24*w+.08*cross-.14*t-.14*q,
        -.48*w*(1-d)-.61*cross-.29*t-.19*q, .17*w+.31*cross-.26*t, .15*w+.26*d-.19*t
end
-- Pitch Magus. Draw a broad hook beyond the collar. Offset the existing
-- positive impact arc to hold the long tip outboard as the chest turns.
signaturePose.OC04=function(cast,w,d,t,q,run)
    local hook=4*w*(1-w)
    local trail=4*t*(1-t)
    if cast then
        return -.10*w-.11*d+.17*q+.12*t, -.37*w+.26*d+.18*t, -.16*w+.24*d-.13*t,
            -.22*w+.22*d-.17*q+.29*t, -.26*w+.39*d-.35*t, -(.22*w+.17*hook)*(1-d)-.41*d-.37*t,
            -.41*w+.24*d-.19*q+.14*trail, -.24*w+.31*d-.21*t, .28*w-.27*d+.19*t
    end
    return -.25*w+.07*d-.13*q, -.22*w+.18*d-.26*t, -.12*w+.12*d+.04*run*t,
        -.38*w-.12*d-.21*q-.16*t, -.18*w+.26*d-.27*t, -.14*hook-.29*d-.28*t+.12*q,
        -.29*w-.22*d+.19*trail, -.15*w+.17*d-.18*t, .14*w+.17*d-.19*t
end

-- Thorn Dancer. Sweep the bow through a low crescent and let the quiver
-- follow. The existing draw owns the nock, so both shoulders get one pitch.
signaturePose.EC34=function(cast,w,d,t,q,run)
    if cast then
        local crescent=-.16*w+.18*d+.065*q-.095*t
        return -.085*w+.105*d-.046*t, .145*w-.092*d-.135*t, .17*w-.125*d+.073*t,
            crescent,0,0,crescent,0,0
    end
    local bow=-.105*w+.057*q+.115*t
    return .048*w-.052*q+.024*t, .098*w-.105*t, .132*w-.079*q-.095*t+.02*run*w,
        bow,0,0,bow,0,0
end
-- Powder Saint. The right arm carries the pistol. Its existing profile
-- supplies muzzle kick, while the free palm balances the backward rock.
signaturePose.EC01=function(cast,w,d,t,q,run)
    if cast then
        return .067*w-.113*d+.054*q, -.136*w+.092*d+.065*t, -.08*w+.116*d-.055*t,
            .112*w-.145*d-.09*t,-.098*w+.14*t,.133*w-.081*q,
            -.175*w+.17*d+.105*t,.128*w-.16*d,-.195*w+.083*t
    end
    return -.085*w+.08*q-.037*t, -.072*w+.085*q+.041*t, -.048*w-.097*q+.054*t,
        -.145*w-.12*t,.073*w-.09*t,.09*w-.06*q,
        .18*w-.14*d+.078*t,-.128*w+.096*t,-.16*w-.095*q+.048*t
end
-- Spirit Maw. Gather both fists inward before throwing them apart to
-- summon. On alternating hooks the striking and guarding arms trade roles.
signaturePose.U005=function(cast,w,d,t,q,run)
    if cast then
        return -.143*w+.139*d-.067*t, .087*w-.082*t, -.069*w+.043*q,
            .195*w-.133*d+.075*t,.164*w-.205*d+.079*t,-.19*w+.147*d,
            .23*w-.152*d+.092*t,-.164*w+.205*d-.079*t,.19*w-.147*d
    end
    local hook=4*w*d
    return .09*w-.093*d+.043*q, .03*run*w, .039*w-.032*t,
        -.19*w+.148*d+.075*hook-.135*t,-.13*w+.168*d+.093*t,.14*w-.132*hook-.098*t,
        .205*w+.12*d-.112*t,-.141*w+.094*t,-.113*w-.095*d+.081*t
end

return Motion
