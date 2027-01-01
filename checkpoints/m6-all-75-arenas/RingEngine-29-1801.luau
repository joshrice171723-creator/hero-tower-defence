-- Pure fixed-step platform combat. No clock, instances, hero geometry or random stream.
-- The host injects RingStage. Keep server and prediction on the same 60 Hz input ticks.
return function(Stage,Kits)
    local Hero={}
    local Gear={}
    local Sky={}
    local byCode=Kits and Kits.byCode or {}
    local Engine = {}
    local Rules
    local abs, min, max, clamp, sign = math.abs, math.min, math.max, math.clamp, math.sign
    local DT, GRAVITY, RUN, AIR = 1/60, 150, 46.5, 46.5
    local JUMP, DOUBLE, RECOVER = 78, 69, 82
    -- Shared Smash roster profiles. Advanced-mode fighters
    -- retain the exact original physics. Ground/air multipliers layer over
    -- authored passives, forms, haste and slow instead of replacing them.
    Engine.movementProfiles = table.freeze({
        Assassin=table.freeze({speed=1.20,accel=1.30,jump=1.15,mass=.75,brake=1.20,turn=1.25,air=1.13,fall=.93,recover=1.04}),
        Archer=table.freeze({speed=1.10,accel=1.15,jump=1.10,mass=.85,brake=1.12,turn=1.12,air=1.09,fall=.96,recover=1.03}),
        Fighter=table.freeze({speed=1,accel=1,jump=1,mass=1,brake=1,turn=1,air=1,fall=1,recover=1}),
        Mage=table.freeze({speed=.95,accel=.90,jump=1.05,mass=.85,brake=1,turn=1,air=1.12,fall=.88,recover=1.06}),
        Berserker=table.freeze({speed=1.05,accel=.90,jump=.90,mass=1.20,brake=.92,turn=.96,air=.96,fall=1.07,recover=1}),
        Tank=table.freeze({speed=.85,accel=.75,jump=.85,mass=1.40,brake=.90,turn=.92,air=.90,fall=1.12,recover=.98}),
        Colossus=table.freeze({speed=.75,accel=.65,jump=.75,mass=1.60,brake=.86,turn=.88,air=.84,fall=1.16,recover=.96}),
    })
    Engine.movementRoles=table.freeze({
        Hmkg="Fighter",
        H00P="Tank",
        Emoo="Archer",
        Hamg="Mage",
        Otch="Berserker",
        E00A="Archer",
        U008="Mage",
        H00S="Mage",
        O00A="Berserker",
        UC00="Tank",
        UC07="Mage",
        EC29="Assassin",
        HC08="Archer",
        HC06="Mage",
        HC30="Mage",
        OC03="Fighter",
        UC13="Colossus",
        UC09="Colossus",
        O00C="Archer",
        O009="Archer",
        OC27="Berserker",
        Edem="Assassin",
        H00U="Mage",
        OC26="Berserker",
        H00R="Berserker",
        OC04="Mage",
        EC01="Archer",
        E00C="Archer",
        E00D="Assassin",
        EC11="Fighter",
        U005="Fighter",
        OC35="Fighter",
        HC23="Berserker",
        E00B="Fighter",
        EC34="Archer",
        O00D="Mage",
        UC31="Berserker",
        U006="Colossus",
        EC36="Assassin",
        OC25="Berserker",
        HC10="Assassin",
        EC14="Mage",
        HC24="Colossus",
        HC22="Assassin",
        EC02="Mage",
        HC33="Archer",
        Ulic="Mage",
        UC28="Mage",
        OC32="Mage",
        Udre="Fighter",
        Vesp="Mage",
    })
    function Engine.movementProfile(p)
        local role=p.cooldownsOnly and Engine.movementRoles[p.code]
        return if role then Engine.movementProfiles[role] else Engine.movementProfiles.Fighter
    end
    function Engine.jumpVelocity(p,base)
        -- With unchanged rising gravity, apex height = v²/(2g).
        return base*math.sqrt(Engine.movementProfile(p).jump)
    end
    function Engine.fallGravity(p)
        return (p.fast and 315 or GRAVITY)*(if p.vy*(p.gravity or 1)<=0 then Engine.movementProfile(p).fall else 1)
    end
    -- Provisional basic-weapon timing expressed in 60 Hz frames. Existing
    -- per-hero directional offsets, charge conversions and skill timings remain
    -- authoritative; the established release clock consumes the new period.
    Engine.weaponProfiles=table.freeze({
        fists=table.freeze({start=4,period=13,kb=.82,radius=.92,active=3,speed=1}),
        sword=table.freeze({start=6,period=18,kb=1,radius=1,active=4,speed=1}),
        axe=table.freeze({start=9,period=25,kb=1.15,radius=1.08,active=5,speed=1}),
        hammer=table.freeze({start=12,period=33,kb=1.25,radius=1.12,active=5,speed=1}),
        bow=table.freeze({start=8,period=23,kb=1,radius=1,active=1,speed=1.10}),
        gun=table.freeze({start=5,period=16,kb=.85,radius=1,active=1,speed=1.10}),
        staff=table.freeze({start=10,period=27,kb=1,radius=1.04,active=1,speed=.94}),
        sunblade=table.freeze({start=7,period=21,kb=1.12,radius=1.04,active=4,speed=1}),
    })
    function Engine.weaponProfile(p)
        -- A transformed hero retains the authored alternate form timing.
        if not p.cooldownsOnly or not Engine.movementRoles[p.code] or p.form then return nil end
        local kit=byCode[p.code]
        return if kit then Engine.weaponProfiles[kit.weapon] else nil
    end
    local FLOOR_EPS = 0.001
    -- Both maps use the same 160 x 90 illustrated fight plane. Leave a 19-stud
    -- lateral return lane and about one air jump (16 studs) beyond either rim.
    -- Projectiles and summons retain their original reach and retirement rules.
    local BLAST_X, BLAST_DOWN, BLAST_UP = 112, -68, 65
    local EFFECT_X, EFFECT_DOWN, EFFECT_UP = 84, -52, 48
    local HURT_WIDTH, HURT_HEIGHT = 2.0, 8.0

    local Floor = {}
    local TUMBLE_POWER, TECH_WINDOW = 64, 11
    local function hurtHeight(p)
        return if p.crouching then 4.5 elseif p.action=="downed" then 3 else HURT_HEIGHT
    end
    local function centerY(p)
        return p.y+4*(p.gravity or 1)
    end
    local SHIELD_MAX, CHARGE_TICKS = 100, 45
    local PARRY_WINDOW, PARRY_COOLDOWN = 5, 36
    local RESPAWN_TICKS, RESPAWN_PROTECT = 30, 60
    local DI_MAX_ANGLE = math.rad(12)
    local MOVES = {
        attack = {first=4, last=7, total=18, reach=9.2, back=.15, lower=1, upper=7.8},
        heavy = {first=7, last=11, total=31, reach=11.2, back=.1, lower=.8, upper=8.9},
        special = {first=2, last=12, total=30, reach=6.0, back=4.2, lower=-1.3, upper=11.8},
    }
    Engine.HZ = 60
    Engine.blast = table.freeze({left=-BLAST_X, right=BLAST_X, bottom=BLAST_DOWN, top=BLAST_UP})

    local function axis(n)
        if type(n) ~= "number" or n ~= n then return 0 end
        return abs(n) < .13 and 0 or clamp(n, -1, 1)
    end

    local function approach(x, target, delta)
        return x + clamp(target - x, -delta, delta)
    end

    local function floorY(s, x)
        return s.c + (s.d - s.c) * ((x - s.a) / (s.b - s.a))
    end

    local function atX(s, x)
        return s.a-FLOOR_EPS <= x and x <= s.b+FLOOR_EPS
    end

    local function indexSegments(segments)
        local out = {}
        for _,s in ipairs(segments) do out[s.id] = s end
        return out
    end

    local function fresh(stageID, slot, code,time,ringMap)
        -- Both maps spawn a few studs overhead. A first-frame jump uses the
        -- ground jump, preserving the aerial jump during the brief descent.
        local x, y, gravity = Stage.spawn(stageID, slot,time,ringMap)
        local p = {
            gravity=gravity,
            slot=slot, x=x, y=y, vx=0, vy=0, face=slot==1 and 1 or -1,
            pct=0, stocks=3, ground=nil, action="fall", frame=0, charge=0,
            airJump=true, recovery=true, airDodge=true, invuln=0, stun=0,
            hitstop=0, respawn=0, shield=SHIELD_MAX, shieldLag=0, dodgeLag=0,
            jumpBuffer=0, attackBuffer=0, specialBuffer=0, guardBuffer=0,
            heavyBuffer=0, coyote=15, dropTime=0, dropID=nil,
            fast=false, connected=false, buttons=0,
            shieldDelay=0, launch=false, dropIntent=false,
            crouching=false,
        }
        if code and byCode[code] then Hero.init(p,code) end
        return p
    end

    function Engine.equip(p,build)
        if not build then return end
        assert(p.code==build.code)
        p.equipped=build
        p.mp,p.maxMp,p.manaRegen=build.maxMp,build.maxMp,build.manaRegen+(p.kitManaBonus or 0)
        p.inventory=Gear.new(build)
    end
    function Engine.new(stageID,codes,useV3,legacyLavaHigh)
        codes=codes or {}
        local map=Rules.new(stageID)
        if map and useV3 and Stage.supportsV3(stageID) then map.v3=true end
        if map and useV3==false and stageID==71 then map.legacyAscent=true end
        if map and legacyLavaHigh~=nil then map.lavaHigh=legacyLavaHigh end
        return {
            id=stageID, tick=0, time=0, serial=0, shots={}, fields={}, pets={},
            ringMap=map,players={fresh(stageID,1,codes[1],0,map),fresh(stageID,2,codes[2],0,map)}, events={}, winner=nil,
        }
    end

    local function event(state, kind, p, target)
        local e = {kind=kind, slot=p.slot, target=target, tick=state.tick, x=p.x, y=p.y}
        table.insert(state.events, e)
        return e
    end

    local function enter(p, action)
        if p.action == action then return end
        p.crouching,p.quickLanding=false,nil
        if action~="shield" then p.parryUntil=nil end
        if action~="dodge" then p.floorOption=nil end
        if action~="attack" and p.standStrike=="Floor" then p.standStrike=nil end
        if action~="hit" and action~="jump" and action~="fall" then p.floorTumble=nil end
        p.action = action
        p.frame = 1
        p.connected = false
        if action ~= "heavy" and action ~= "heavyCharge" and (not p.code or action~="attackCharge" and action~="attack" and action~="skillCharge" and action~="skill") then p.charge = 0 end
    end

    -- Button edges are captured even in hitstop. Hold attack to chain successive swings.
    local function buffer(p, u)
        local bits = (u.jump==true and 1 or 0) + (u.attack==true and 2 or 0)
            + (u.heavy==true and 4 or 0) + (u.special==true and 8 or 0)
            + (u.guard==true and 16 or 0)
        local pressed = bit32.band(bits, bit32.bnot(p.buttons))
        -- A queued tap may finish before its weapon can prime. Keep that
        -- button's release point through recovery and hitstop, separately
        -- from the live cursor and from the other hand.
        if p.code and u.manual and bits~=p.buttons then
            local up=bit32.band(p.buttons,bit32.bnot(bits))
            if bit32.btest(pressed,2) then p.bufferedLeftUp=nil end
            if bit32.btest(pressed,4) then p.bufferedRightUp=nil end
            if bit32.btest(up,2) and (p.attackBuffer>0 or p.hitstop>0 and p.action=="attackCharge") then
                p.bufferedLeftUp=table.clone(u)
            end
            if bit32.btest(up,4) and (p.heavyBuffer>0 or p.hitstop>0 and p.action=="heavyCharge") then
                p.bufferedRightUp=table.clone(u)
            end
        end
        p.buttons = bits
        if bit32.btest(pressed, 1) then
            p.jumpBuffer = 7
        end
        if bit32.btest(pressed, 2) then p.attackBuffer = if p.code then 12 else 6 end
        if bit32.btest(pressed, 4) then p.heavyBuffer = if p.code then 12 else 6 end
        if bit32.btest(pressed, 8) then p.specialBuffer = 8 end
        if bit32.btest(pressed, 16) then p.guardBuffer = 5 end
        if p.code then Hero.buffer(p,u) end
    end

    local function ageBuffers(p)
        p.jumpBuffer = max(0,p.jumpBuffer-1)
        p.attackBuffer = max(0,p.attackBuffer-1)
        p.heavyBuffer = max(0,p.heavyBuffer-1)
        if p.bufferedLeftUp and p.attackBuffer==0 and p.action~="attackCharge" then p.bufferedLeftUp=nil end
        if p.bufferedRightUp and p.heavyBuffer==0 and p.action~="heavyCharge" then p.bufferedRightUp=nil end
        p.specialBuffer = max(0,p.specialBuffer-1)
        p.guardBuffer = max(0,p.guardBuffer-1)
        if p.code then p.skillBuffer=max(0,p.skillBuffer-1) end
    end

    local function leaveFloor(p)
        p.walkedFrom=nil
        p.crouching,p.floorTumble,p.floorTap,p.floorDir=false,nil,nil,nil
        p.ground = nil
        p.coyote = 0
        p.fast = false
    end

    local function land(p, s)
        if s.mechanic=="slickSlope" then p.vx+=-sign(s.d-s.c)*clamp(abs(p.vy)*.22,0,19) end
        p.edgeSpent,p.walkedFrom=nil,nil
        p.recoiled,p.airFacing=nil,nil
        p.ground = s.id
        p.dropping=nil
        p.y = floorY(s,p.x)
        p.vy = 0
        p.coyote = p.groundGrace or 6
        if p.eclipseLanding then
            if p.stun>0 then p.vx=0 end
            p.eclipseLanding=nil
        end
        p.airJump, p.airDodge, p.recovery = true, true, true
        if p.jumpStyle then p.spareJump=true end
        p.fast = false
        p.launch = false
        p.diPending=nil
    end

    Rules=require(script.Parent.RingMechanics)(Stage,Hero,enter,leaveFloor,land,event)

    -- A point on the moving surface keeps its local position along that segment.
    local function carry(p, oldByID, nowByID)
        if not p.ground then return end
        local old, now = oldByID[p.ground], nowByID[p.ground]
        if not old or not now then p.ground = nil return end
        -- Ink extends from one end. It never stretches under an existing rider.
        if now.ink then
            if not atX(now,p.x) then p.ground=nil else p.y=floorY(now,p.x) end
            return
        end
        local u = clamp((p.x-old.a)/(old.b-old.a), 0, 1)
        p.x, p.y = now.a + (now.b-now.a)*u, now.c + (now.d-now.c)*u
    end

    -- The reverse brush can leave gaps between stable segment IDs.
    local function segmentByID(segments,id)
        if not id then return nil end
        local s=segments[id]
        if s and s.id==id then return s end
        for _,other in ipairs(segments) do
            if other.id==id then return other end
        end
        return nil
    end

    -- Continuous joins are traversable in both directions, even where slopes change.
    local function adjacent(segments, s, direction)
        if s.surface then
            local dock=if direction>0 then s.rightDock else s.leftDock
            if dock then return segmentByID(segments,dock) end
            local link=segmentByID(segments,if s.reversed then s.id-direction else s.id+direction)
            return if link and link.surface==s.surface then link else nil
        end
        local edge = direction > 0 and s.b or s.a
        local y = direction > 0 and s.d or s.c
        local choice, gap = nil, math.huge
        for _,other in ipairs(segments) do
            if other.id ~= s.id then
                local delta = direction * ((direction > 0 and other.a or other.b) - edge)
                local dx = abs(delta)
                local dy = abs((direction > 0 and other.c or other.d) - y)
                if delta>=-1.25 and delta<=.09 and dy <= .4 and dx+dy < gap then
                    choice, gap = other, dx+dy
                end
            end
        end
        return choice
    end

    local function walk(p, segments, nowByID, steer)
        local s = nowByID[p.ground]
        if not s then return false end
        local x = p.x + p.vx*DT
        for _=1,4 do
            if atX(s,x) then
                p.x = clamp(x,s.a,s.b)
                p.ground, p.y, p.vy, p.coyote = s.id, floorY(s,p.x), 0, p.groundGrace or 6
                return true
            end
            local direction = x>s.b and 1 or -1
            local link = adjacent(segments, s, direction)
            if not link then
                -- Braking and lunging stop at the lip. Holding run or jumping can leave it.
                if (p.dashPhase=="brake" or p.rushStrike) and p.stun and p.stun<=0 then
                    p.x,p.y,p.ground=if direction>0 then s.b else s.a,if direction>0 then s.d else s.c,s.id
                    p.vx,p.vy=0,0
                    return true
                end
                -- A released stick can leave one last small braking step.
                -- Never stop an intentional exit, a slide, a dodge or knockback.
                if steer and steer*direction<=0 and abs(p.vx)<=10 and not p.iceDrift and not p.ringDrift
                    and Hero.canBalance(p) and Hero.openLip(segments,s,direction) then
                    p.x,p.y=if direction>0 then s.b else s.a,if direction>0 then s.d else s.c
                    p.ground,p.vx,p.vy,p.coyote=s.id,0,0,p.groundGrace or 6
                    return true
                end
                -- Only a walk-off can turn back against this exact lip.
                p.walkedFrom=if steer and Hero.canBalance(p) then s.id else nil
                p.y = direction>0 and s.d or s.c
                p.ground = nil
                return false
            end
            s = link
        end
        p.ground = nil
        return false
    end

    -- Sweep the feet relative to each ledge over the tick. Select the first crossing.
    local function crossing(p, x0, y0, segments, oldByID, walkedOff)
        local dir=p.gravity or 1
        local toe=if p.stocks and not walkedOff and not p.launch and p.vy*dir<0 then .55 else 0
        local best, tBest = nil, math.huge
        local drop=if p.dropTime>0 then segmentByID(segments,p.dropID) else nil
        for _,s in ipairs(segments) do
            if s.gravity and s.gravity~=dir then continue end
            -- Only outer tips can catch a foot. A bend in a continuous
            -- surface is neither a drop target nor a second platform.
            local left=if s.leftJoin then 0 else toe
            local right=if s.rightJoin then 0 else toe
            local dropping=p.dropTime>0 and (p.dropID==s.id or
                s.surface and drop and drop.surface==s.surface)
            if p.x>=s.a-left-FLOOR_EPS and p.x<=s.b+right+FLOOR_EPS and not dropping then
                local before = oldByID[s.id] or s
                local d0 = (y0 - floorY(before,if toe>0 then clamp(x0,before.a,before.b) else x0))*dir
                local d1 = (p.y - floorY(s,if toe>0 then clamp(p.x,s.a,s.b) else p.x))*dir
                if d0 >= -FLOOR_EPS and d1 <= FLOOR_EPS and d0-d1 > FLOOR_EPS then
                    local t = clamp(d0/(d0-d1), 0, 1)
                    local x = x0 + (p.x-x0)*t
                    local a = before.a + (s.a-before.a)*t
                    local b = before.b + (s.b-before.b)*t
                    if x>=a-.04-left and x<=b+.04+right and t<tBest then
                        best,tBest = s,t
                    end
                end
            end
        end
        return best
    end

    local function nearLanding(p, segments, allowance)
        local dir=p.gravity or 1
        if p.vy*dir>0 then return false end
        local probe=p.x+p.vx*DT*2
        for _,s in ipairs(segments) do
            if (not s.gravity or s.gravity==dir) and atX(s,p.x) and atX(s,probe) and s.id~=p.dropID then
                local altitude=(p.y-floorY(s,p.x))*dir
                if altitude>=-FLOOR_EPS and altitude<=allowance then return true end
            end
        end
        return false
    end

    -- Reserve an air guard tap only for an aerial or a possible hard landing.
    -- Probe the approach lane once on the button edge. The actual collision
    -- comes exclusively from the moving-platform sweep in motion().
    local function closeToFloor(p,segments)
        local dir=p.gravity or 1
        if p.vy*dir>GRAVITY*DT*TECH_WINDOW then return false end
        local duration=(TECH_WINDOW+1)*DT
        local travel=p.vx*duration
        local low=(p.y+p.vy*duration)*dir-.5*Engine.fallGravity(p)*duration*(duration+DT)
        for _,s in segments do
            if s.gravity and s.gravity~=dir then continue end
            local a=max(s.a,p.x+min(0,travel)-3)
            local b=min(s.b,p.x+max(0,travel)+3)
            if a>b or s.id==p.dropID then continue end
            local y1,y2=floorY(s,a)*dir,floorY(s,b)*dir
            if min(y1,y2)<=p.y*dir+3 and max(y1,y2)>=low-3 then return true end
        end
        return false
    end

    function Floor.sample(s,p,u,segments)
        if u.cancelledButton=="all" then
            p.floorTap,p.floorDir=nil,nil
        elseif u.guard==true and not p.floorHeld and not p.ground and not p.ledge
            and (p.airStrike or p.floorTumble and p.launch and closeToFloor(p,segments)) then
            p.floorTap,p.floorDir=s.tick,axis(u.x)
            p.guardBuffer=0
        end
        p.floorHeld=u.guard==true
    end

    local function clearFloorInput(p)
        p.guardBuffer,p.attackBuffer,p.heavyBuffer,p.skillBuffer,p.jumpBuffer,p.specialBuffer=0,0,0,0,0,0
        p.downAt,p.downFloor,p.dropIntent=nil,nil,false
    end

    local function floorDodge(s,p,option,dir,protection)
        clearFloorInput(p)
        enter(p,"dodge")
        p.floorOption=option
        p.vx=dir*54
        p.invuln=max(p.invuln,protection)
        p.dodgeLag=max(p.dodgeLag,if dir==0 then 18 else 30)
        event(s,"dodge",p).floorOption=option
    end

    function Floor.landed(s,p,x)
        local timed=p.floorTap and s.tick-p.floorTap<=TECH_WINDOW
        local dir=if abs(x)>.55 then sign(x) elseif abs(p.floorDir or 0)>.55 then sign(p.floorDir) else 0
        local hard=p.floorTumble
        p.floorTap,p.floorDir,p.floorTumble=nil,nil,nil
        if p.ledge or p.travel or p.gale or p.status.freeze or p.status.stun or p.status.sleep or p.status.vortex then return end
        if p.airStrike and p.moveKey and timed then
            -- Keep wind-up, active frames, mana payment and nextWeapon intact.
            local m=byCode[p.code][p.moveKey]
            local profile=Engine.weaponProfile(p)
            local activeEnd=p.wind+max(1,if profile then profile.active else m.active or 1)-1
            local rest=p.total-max(p.frame,activeEnd)
            if rest>=2 then
                p.total-=math.floor(rest*.5)
                p.quickLanding=true
            end
            return
        end
        if not hard or p.moveKey or s.tick<(p.floorSafeUntil or 0) then return end
        -- Replace only ordinary launch stun. A real disabling spell still runs
        -- its full timer. A follow-up cannot restart the same knockdown loop.
        p.stun,p.vx,p.floorSafeUntil=0,0,s.tick+54
        if timed then
            if p.status.root then dir=0 end
            floorDodge(s,p,if dir==0 then "Tech" else "TechRoll",dir,if dir==0 then 9 else 13)
        else
            clearFloorInput(p)
            enter(p,"downed")
            p.invuln=max(p.invuln,5)
        end
    end

    -- Down uses separate press and release thresholds for noisy sticks.
    -- Two distinct presses on the same deck, at most one third second apart.
    local function downIntent(state,p,u)
        local y=axis(u.y)
        local pressed=u.downPressed==true or (y<=-.72 and not p.downHeld)
        if y<=-.72 then p.downHeld=true elseif y>=-.28 then p.downHeld=false end
        p.dropIntent=false
        if y>=-.28 or p.ground then p.airDown=nil end
        if u.manual and (u.attack or u.heavy or p.action=="attackCharge" or p.action=="heavyCharge")
            and (p.ground or Engine.facingOnly(p,"basic") or (not p.ground and (u.attack or p.action=="attackCharge"))) and p.stun<=0 and u.cancelledButton~="all" then
            p.downAt,p.downFloor=nil,nil
            local vertical=axis(u.strikeY or u.y)
            if not p.ground and vertical<=-.55 then
                p.airDown=true
                -- Do not turn a prior frame of stick travel into a dive.
                -- Leave existing launches and terminal falls alone.
                if not p.launch and p.vy>=-78 then p.fast=false end
            end
            return
        end
        if u.cancelledButton=="all" or not p.ground or p.stun>0 or p.hitstop>0
            or u.jump or u.special or u.guard or p.jumpBuffer>0 or p.shieldLag>0
            or p.action=="dodge" or p.travel or p.drive and p.drive>0 or p.gale
            or p.status and (p.status.root or p.status.freeze or p.status.vortex) then
            p.downAt,p.downFloor=nil,nil
            return
        end
        local support=Stage.surfaceOf(state.id,p.ground)
        if p.downAt and (state.tick-p.downAt>20 or support~=p.downFloor) then
            p.downAt,p.downFloor=nil,nil
        end
        -- Bot commands are generated on the server and never read off the wire.
        if u.botDrop==true or pressed and p.downAt then
            p.dropIntent=abs(axis(u.x))<=.25
            p.downAt,p.downFloor=nil,nil
        elseif pressed then
            p.downAt,p.downFloor=state.tick,support
        end
    end

    -- Require a stable lower floor under the whole stance, including
    -- continuous ramps. Moving surfaces alone cannot guarantee a landing.
    local function safeBelow(segments,p)
        local deck,lower,top=nil,nil,-math.huge
        for _,s in segments do
            if s.id==p.ground then deck=s
            elseif s.stable and atX(s,p.x) then
                local h=floorY(s,p.x)
                if h<p.y-.1 and h>top then top,lower=h,s end
            end
        end
        if not deck or not deck.oneWay or not lower or lower.hazard or top< -40 or top>p.y-2.5 then return false end
        for _,dir in {-1,1} do
            local target=p.x+dir*(HURT_WIDTH+.15+(lower.driftPad or 0))
            local seg=lower
            for _=1,4 do
                if atX(seg,target) then break end
                seg=adjacent(segments,seg,dir)
                if not seg or not seg.stable or seg.hazard then return false end
            end
            if not atX(seg,target) or floorY(seg,target)< -40 then return false end
        end
        return true
    end
    local function takeJump(state, p, segments)
        if p.jumpBuffer <= 0 then return false end
        local dir=p.gravity or 1
        if p.ground or p.coyote > 0 then
            leaveFloor(p)
            p.vy = dir*Engine.jumpVelocity(p,if p.code and p.attackBuffer>=9 then JUMP*.7 else JUMP)
            p.hopAt=if p.code and p.manualStride and p.vy*dir==Engine.jumpVelocity(p,JUMP) and bit32.btest(p.buttons,1) then state.tick else nil
            event(state,"jump",p)
        elseif p.airJump then
            p.hopAt=nil
            -- Preserve a double jump when a player queues the next ground jump.
            if nearLanding(p,segments,.25+max(0,-p.vy*dir)*DT*3) then return false end
            leaveFloor(p)
            p.vy = Engine.jumpVelocity(p,DOUBLE)*dir
            if p.spareJump then
                p.spareJump=false
                event(state,"doubleJump",p)
            else
                p.airJump=false
                if p.jumpStyle then
                    local e=event(state,"thirdJump",p)
                    e.jumpStyle=p.jumpStyle
                else
                    event(state,"doubleJump",p)
                end
            end
        else
            return false
        end
        p.launch = false
        p.ringDrift,p.iceDrift=nil,nil
        p.jumpBuffer = 0
        return true
    end

    local function release(state,p)
        enter(p,"heavy")
        local e = event(state,"heavy",p)
        e.charge = p.charge
    end

    -- A keyboard tap is a signed press edge separated by a release. Sample the
    -- edges in the trusted receiver so a fast release cannot vanish between ticks.
    local dashWindow,burstTicks,slideTicks=18,11,9
    function Engine.strideEdge(t,tick,x,analog,blocked)
        x=axis(x)
        local now=if abs(x)>=.48 then sign(x) else 0
        local last=t.walkEdge or 0
        if blocked then
            t.walkEdge,t.walkSign,t.walkAt,t.stickStill=now,nil,nil,nil
            return nil
        end
        if analog then
            if abs(x)<.32 then t.stickStill=tick end
            t.walkEdge=now
            t.walkSign,t.walkAt=nil,nil
            if abs(x)>=.8 and (t.stickStill and tick-t.stickStill<=6 or last==0 and t.stickStill==nil) then
                t.stickStill=-100
                return now
            end
            return nil
        end
        t.stickStill=nil
        if now==last then return nil end
        t.walkEdge=now
        if now==0 then return nil end
        if last==0 and t.walkSign==now and t.walkAt and tick-t.walkAt<=dashWindow then
            t.walkSign,t.walkAt=nil,nil
            return now
        end
        t.walkSign,t.walkAt=now,tick
        return nil
    end
    local function stopRush(p)
        p.dashPhase,p.dashAge,p.rushDir,p.rushTurn,p.brakeSpeed=nil,nil,nil,nil,nil
        p.rushPrimed=nil
    end
    local function startRush(p,dir)
        p.dashPhase,p.dashAge,p.rushDir="dash",1,dir
        p.rushTurn,p.brakeSpeed=nil,nil
        p.face=dir
    end
    function Hero.stride(s,p,u,x)
        if not p.code then return end
        local blocked=not p.ground or p.stun>0 or p.shieldLag>0 or p.launch or p.travel
            or p.status.root or p.status.freeze or p.status.gale or p.ledge or p.action=="downed"
            or p.grabbing or p.grabbed or s.grip or p.action=="dodge" or p.action=="special"
            or u.guard==true or u.cancelledButton=="all" or p.dropIntent or p.standStrike
        p.manualStride=u.manual==true
        local pulse=u.dashPulse
        if not u.strideChecked then pulse=Engine.strideEdge(p,s.tick,x,u.analog,blocked) end
        if blocked then
            stopRush(p)
            p.rushStrike=nil
            return
        end
        if p.rushStrike then return end
        if p.action=="attackCharge" then
            if p.frame>(byCode[p.code].holdDelay or 15) then stopRush(p) end
            return
        end
        if p.moveKey or u.heavy or p.skillBuffer>0 or p.jumpBuffer>0 or p.specialBuffer>0 then
            stopRush(p)
            return
        end
        local dir=if abs(x)>=.48 then sign(x) else 0
        local phase=p.dashPhase
        if phase=="brake" then
            p.dashAge+=1
            if dir~=0 then p.rushTurn=dir end
            if dir==p.rushDir and not (u.analog and abs(x)<.6) then
                p.dashPhase,p.dashAge="run",burstTicks+1
            elseif p.dashAge>slideTicks then
                if dir~=0 and p.rushTurn==dir and not (u.analog and abs(x)<.6) then startRush(p,dir) else stopRush(p) end
            end
        elseif phase=="dash" or phase=="run" then
            if dir~=0 and dir~=p.rushDir and phase=="dash" and p.dashAge<=7 then
                startRush(p,dir)
            elseif dir~=p.rushDir or u.analog and abs(x)<.6 then
                p.dashPhase,p.dashAge="brake",1
                p.rushTurn=if dir~=0 then dir else nil
                p.brakeSpeed=math.max(0,p.vx*p.rushDir)
            else
                p.dashAge+=1
                if p.dashAge>burstTicks then p.dashPhase="run" end
            end
        elseif pulse and dir~=0 and dir==pulse then
            startRush(p,dir)
        end
    end
    local function groundPace(p,x,target,accel)
        if not p.code or not p.ground or p.stun>0 or p.grabbing or p.grabbed then return target,accel end
        if p.rushStrike then
            local age=p.frame
            local speed=if age<=4 then 1.17 elseif age<=7 then .82 elseif age<=10 then .45 else 0
            if age<=10 then
                return p.rushDir*math.min(80,RUN*speed*Hero.pace(p,1,true)),2950
            end
        elseif p.dashPhase=="brake" then
            local t=math.clamp(1-p.dashAge/slideTicks,0,1)
            return p.rushDir*p.brakeSpeed*t,4600
        elseif p.dashPhase=="dash" or p.dashPhase=="run" then
            local k=if p.dashPhase=="run" then 1 else 1+.43*(1-(p.dashAge-1)/burstTicks)
            local burst=math.min(84,RUN*k*Hero.pace(p,1,true))
            return p.rushDir*burst,if p.dashAge==1 then 12000 else 1000
        elseif (p.action=="idle" or p.action=="run" or p.action=="jump" or p.action=="fall") and p.manualStride then
            return target*.61,accel
        end
        return target,accel
    end

    local function controls(state, p, u, x, segments)
        if p.stun>0 then return end
        if p.action=="downed" then Floor.rise(state,p,u,x) return end
        if (p.floorOption=="Tech" or p.floorOption=="Rise") and p.frame>9 then enter(p,p.ground and "idle" or "fall") end
        if p.action=="hit" then enter(p,p.ground and "idle" or "fall") end
        if p.code and Hero.busy(state,p,u,x,segments) then return end
        local move = MOVES[p.action]
        if (move and p.frame>move.total) or (p.action=="dodge" and p.frame>18) then
            enter(p,p.ground and "idle" or "fall")
        end
        if p.action=="heavyCharge" then
            if u.heavy ~= true or p.frame>=CHARGE_TICKS then
                if p.frame>=CHARGE_TICKS then p.charge=1 end
                release(state,p)
            else
                p.charge = clamp(p.frame/CHARGE_TICKS,0,1)
            end
            return
        end
        if MOVES[p.action] or p.action=="dodge" or p.shieldLag>0 then return end
        local guarding = u.guard==true
        if state.grip then
            p.vx=0
            p.guardBuffer,p.jumpBuffer,p.heavyBuffer,p.specialBuffer,p.skillBuffer=0,0,0,0,0
            return
        end
        if guarding and p.ground and p.code and p.shield>0 and p.attackBuffer==12 then
            p.askGrab=state.tick
            p.attackBuffer,p.guardBuffer=0,0
            return
        end
        local wantsRoll = abs(x)>.55
        if p.guardBuffer>0 and p.dodgeLag==0 and ((p.ground and wantsRoll) or (not p.ground and p.airDodge)) then
            p.guardBuffer = 0
            p.dodgeLag = 32
            if not p.ground then p.airDodge=false end
            p.invuln=max(p.invuln,11)
            p.vx=wantsRoll and sign(x)*60 or 0
            if not p.ground then p.vy=clamp(axis(u.y)*36,-36,22)*(p.gravity or 1) end
            enter(p,"dodge")
            event(state,"dodge",p)
            return
        end
        if p.ground and guarding and p.jumpBuffer==0 and p.shield>0 then
            -- A fresh, grounded guard can parry one contact. The cooldown
            -- persists through releases and shield pressure; holding does not rearm.
            if p.action~="shield" and p.guardBuffer==5 and state.tick>=(p.nextParry or 0) then
                p.parryUntil=state.tick+PARRY_WINDOW-1
                p.nextParry=state.tick+PARRY_COOLDOWN
            end
            enter(p,"shield")
            p.shield = max(0,p.shield-.33)
            p.shieldDelay=45
            if p.shield==0 then
                enter(p,"hit")
                p.stun=48
                p.channel=nil
                p.shieldDelay=20
                p.parryUntil=nil
                event(state,"shieldBreak",p)
            end
            return
        elseif p.action=="shield" then
            p.parryUntil=nil
            enter(p,p.ground and "idle" or "fall")
        end
        if not p.ground and p.code then p.airFacing=p.airFacing or p.face end
        if x~=0 and (not p.code or p.ground or p.heavyBuffer>0 or p.skillBuffer>0) then p.face=sign(x) end
        -- A simultaneous jump and recovery spends only the recovery.
        if p.specialBuffer>0 and p.recovery then
            leaveFloor(p)
            p.recovery,p.launch=false,false
            p.vy,p.vx=RECOVER*Engine.movementProfile(p).recover*(p.gravity or 1),clamp(p.vx*.3+x*28*Engine.movementProfile(p).air,-40,40)
            p.jumpBuffer,p.specialBuffer=0,0
            enter(p,"special")
            event(state,"special",p)
            return
        end
        if p.dropIntent and safeBelow(segments,p) then
            p.dropID,p.dropTime=p.ground,13
            leaveFloor(p)
            p.y-=.65
            p.vx,p.vy=0,-12
            p.dropping=true
            event(state,"drop",p)
        else
            takeJump(state,p,segments)
        end
        if p.code then Hero.input(state,p,u) return end
        if p.heavyBuffer>0 then
            p.heavyBuffer=0
            enter(p,"heavyCharge")
            p.charge=1/CHARGE_TICKS
        elseif p.attackBuffer>0 or u.attack==true then
            p.attackBuffer=0
            enter(p,"attack")
            event(state,"attack",p)
        end
    end

    -- Directional influence rotates the actual launch vector once, after the
    -- confirmed hit-stop. The stick's perpendicular component determines angle.
    -- Its length is preserved; it cannot increase or cancel knockback energy.
    local function influence(p,x,y)
        if not p.diPending then return end
        p.diPending=nil
        if not p.launch or p.ground or p.stun<=0 then return end
        local vx,vy=p.vx,p.vy
        local speed=math.sqrt(vx*vx+vy*vy)
        if speed<.01 then return end
        local stickLength=math.sqrt(x*x+y*y)
        if stickLength<.13 then return end
        y*=p.gravity or 1
        local perpendicular=(vx*y-vy*x)/(speed*max(1,stickLength))
        local turn=DI_MAX_ANGLE*clamp(perpendicular,-1,1)
        local c,si=math.cos(turn),math.sin(turn)
        p.vx,p.vy=vx*c-vy*si,vx*si+vy*c
    end

    local function motion(p,x,y,segments,oldByID,nowByID,frame)
        if p.gale then
            local lift=p.gale
            if p.status.gale then
                local u=1-p.status.gale/lift.duration
                p.x,p.y=lift.x,lift.y+lift.height*math.sin(math.pi*u)
                p.vx,p.vy=0,0
                return
            end
            p.gale=nil
        end
        if p.travel and Hero.advanceTravel(p,segments) then return end
        local action = p.action
        local ground = p.ground ~= nil
        if p.stun>0 then
            if ground then p.vx=approach(p.vx,0,300*DT)
            else p.vx=approach(p.vx,0,5*DT) end
        elseif action=="dodge" then
            if p.frame>=11 then p.vx=approach(p.vx,0,400*DT) end
        elseif action=="shield" or action=="downed" then
            p.vx=approach(p.vx,0,420*DT)
        else
            local scale = 1
            if action=="heavyCharge" or action=="heavy" then
                scale = ground and .03 or .48
            elseif action=="attack" then
                scale = ground and .42 or .84
            elseif action=="special" and p.frame<=12 then
                scale = .75
            end
            if p.code then scale=Hero.pace(p,scale,ground) end
            local target = x*(ground and RUN or AIR)*scale
            local current=Rules.current(frame,p)
            if ground then target=target*Rules.groundFactor(frame,p)+current else target*=Rules.airFactor(frame,p) end
            local accel = ground and (x==0 and 370 or 335) or (x==0 and 94 or 218)
            if action=="heavyCharge" and not (p.code and Hero.mobileSpell(p)) then accel=ground and 460 or 112 end
            if p.launch and not ground then accel=min(accel,112) end
            local profile=Engine.movementProfile(p)
            target,accel=groundPace(p,x,target,accel)
            if ground then
                if p.skyGlaze and (x==0 or x*p.vx<0) then accel*=.25 end
                accel*=if x==0 or p.dashPhase=="brake" then profile.brake
                    elseif x*p.vx<0 then profile.turn else profile.accel
            else
                accel*=if x==0 then profile.brake else profile.air
            end
            if p.ringDrift or p.iceDrift then accel=Rules.sail(p,x,accel) end
            if ground then accel*=Rules.friction(frame,p,x) end
            p.vx=approach(p.vx,target,accel*DT)
            if p.drive and p.drive>0 then p.vx=p.driveX p.drive-=1 end
        end
        if p.ground and walk(p,segments,nowByID,x) then return end
        -- Launches may cross the upper blast plane. Ordinary jumps stay in camera.
        local x0,y0=p.x,p.y
        local dir=p.gravity or 1
        p.x += p.vx*DT
        if p.stun<=0 and p.vy*dir<=0 and y<-.6 and action~="dodge" and not p.airDown then p.fast=true end
        local g = Engine.fallGravity(p)
        local _,verticalCurrent=Rules.current(frame,p)
        p.vy+=verticalCurrent*DT
        local terminal=(p.fast and -105 or -78)*Engine.movementProfile(p).fall
        p.vy = dir*max(terminal,p.vy*dir-g*DT)
        p.y += p.vy*DT
        local ceiling=if frame and frame.jumpCeiling then frame.jumpCeiling elseif frame and frame.ascent then 43 elseif p.gravity then 41 else 36
        if not p.launch and p.y*dir>ceiling and p.vy*dir>0 then
            p.y,p.vy=dir*max(y0*dir,ceiling),0
        end
        local surface=crossing(p,x0,y0,segments,oldByID,ground)
        if surface then
            p.x=clamp(p.x,surface.a,surface.b)
            land(p,surface)
        end
    end

    -- On a bright cap, fire at most once per pulse, on contact or while
    -- standing. This is a jump, not launch knockback. Keep air recovery.
    local function rebound(state,p,byID)
        if p.action=="downed" then return end
        if state.id~=7 or not p.ground or p.stun>0 or p.hitstop>0 or p.travel or p.gale
            or p.action=="dodge" or p.status and (p.status.root or p.status.freeze or p.status.vortex) then return end
        local floor=byID[p.ground]
        if not floor then return end
        local mode,_,pulse=Stage.spring(state.id,state.time,floor.surface)
        if mode~="active" or p.springPulse==pulse then return end
        p.springPulse=pulse
        leaveFloor(p)
        p.vy,p.launch,p.jumpBuffer=108,false,0
        if p.action=="shield" then enter(p,"jump") end
        local e=event(state,"spring",p)
        e.surface,e.pulse,e.vy=floor.surface,pulse,p.vy
    end
    local function playerTick(state,p,u,segments,oldByID,nowByID)
        p.edgeLean=nil
        if p.stocks==0 then return end
        if p.inventory then p.inventory.time+=1 end
        if p.respawn>0 then
            p.respawn-=1
            p.frame+=1
            if p.respawn==0 then
                local stocks=p.stocks
                local protection=if p.stockRespawn then RESPAWN_PROTECT else 90
                local spawn=fresh(state.id,p.slot,p.code,state.time,state.ringMap)
                if p.code then Hero.respawn(p,spawn) Engine.equip(spawn,p.equipped) end
                spawn.inventory=p.inventory
                -- Keep table identity stable for the views that hold a player reference.
                table.clear(p)
                for k,v in pairs(spawn) do p[k]=v end
                p.stocks,p.invuln,p.frame=stocks,protection,1
                event(state,"respawn",p)
            end
            return
        end
        carry(p,oldByID,nowByID)
        if p.status then Hero.timers(state,p) end
        downIntent(state,p,u)
        buffer(p,u)
        if p.code then Floor.sample(state,p,u,segments) end
        if p.code and u.cancelledButton then Hero.cancelInput(state,p,u.cancelledButton) end
        if p.hitstop>0 then
            p.hitstop-=1
            return
        end
        p.frame+=1
        p.invuln=max(0,p.invuln-1)
        p.stun=max(0,p.stun-1)
        p.shieldLag=max(0,p.shieldLag-1)
        p.dodgeLag=max(0,p.dodgeLag-1)
        p.shieldDelay=max(0,p.shieldDelay-1)
        if p.shieldDelay==0 and p.action~="shield" then p.shield=min(SHIELD_MAX,p.shield+.62) end
        p.dropTime=max(0,p.dropTime-1)
        if p.dropTime==0 then p.dropID=nil end
        if not p.ground then p.coyote=max(0,p.coyote-1) end
        local x,y=axis(u.x),axis(u.y)
        if p.status and p.status.root then x=0 p.jumpBuffer=0 p.specialBuffer=0 p.guardBuffer=0 end
        if p.status and (p.status.root or p.status.freeze or p.status.sleep or p.status.vortex) then
            p.diPending=nil
        else influence(p,x,y) end
        if state.ringMap and Rules.ride(state,p,x) then
            stopRush(p)
            p.rushStrike=nil
            ageBuffers(p)
            return
        end
        if p.code and (p.ledge or p.edgeRise) and Rules.edge(Hero.ledgeStep,state,p,u,segments,nowByID) then
            stopRush(p)
            p.rushStrike=nil
            ageBuffers(p)
            return
        end
        Hero.stride(state,p,u,x)
        controls(state,p,u,x,segments)
        if p.dashPhase=="brake" and not p.moveKey and p.ground then p.face=p.rushDir end
        if not p.ground and (p.dashPhase or p.rushPrimed) then stopRush(p) end
        if p.hopAt then
            local age=state.tick-p.hopAt
            local dir=p.gravity or 1
            if p.ground or p.launch or p.stun>0 or p.action=="special" or age>3 or p.vy*dir>Engine.jumpVelocity(p,JUMP)+.01 or p.vy*dir<=0 then
                p.hopAt=nil
            elseif age>0 and not u.jump then
                p.vy=dir*math.min(p.vy*dir,Engine.jumpVelocity(p,JUMP*.7)-GRAVITY*DT*age)
                p.hopAt=nil
            end
        end
        if MOVES[p.action] or p.action=="heavyCharge" or p.moveKey then p.invuln=0 end
        if y<=-.72 and abs(x)<=.25 then x=0 end
        if p.dropping then
            -- Ignore slight sideways stick drift. A deliberate move, jump,
            -- recovery or knockback still gives immediate control to combat.
            if abs(x)>.25 or p.launch or p.vy>0 or p.stun>0 then p.dropping=nil
            else x=0 end
        end
        local beforeX,beforeY=p.x,p.y
        motion(p,if state.grip then 0 else x,y,segments,oldByID,nowByID,state.ringFrame)
        if state.ringFrame and state.ringFrame.covers then Rules.coverBody(state,p,beforeX,beforeY) end
        if p.code and not p.ground then Rules.edge(Hero.catchEdge,state,p,u,segments,nowByID) end
        if p.code and p.ground and (p.floorTumble or p.floorTap) then Floor.landed(state,p,x) end
        if state.id==7 then rebound(state,p,nowByID) end
        local a=p.action
        if a=="idle" or a=="run" or a=="jump" or a=="fall" then
            if p.ground then
                enter(p,abs(p.vx)>1 and "run" or "idle")
            else
                enter(p,p.vy*(p.gravity or 1)>0 and "jump" or "fall")
            end
        end
        p.crouching=p.code~=nil and p.ground~=nil and (a=="idle" or a=="run")
            and y<=-.72 and abs(x)<=.25 and not p.ledge and not state.grip and not p.moveKey
            and p.stun==0 and p.shieldLag==0 and not p.travel and not p.gale and u.cancelledButton~="all"
        if p.ground and not state.grip and Hero.canBalance(p) then
            p.edgeLean=Hero.balance(p,segments,nowByID[p.ground])
        end
        ageBuffers(p)
    end

    local function active(p)
        return p.stocks>0 and p.respawn==0
    end

    -- Snapshot both contacts before applying either. Trades cannot depend on slot order.
    local function roll(p,lo,hi)
        p.seed=(p.seed*48271)%2147483647
        return lo+math.floor(((p.seed-1)/2147483646)*(hi-lo+1))
    end
    local function damageScale(s,source,target)
        if source==target or not source or not s.opponent then return 1 end
        if source==s.opponent then return .85 end
        if target==s.opponent and s.starter then return 1.20 end
        return 1
    end
    -- A starter critical can add over 75% by itself. Check the accumulated
    -- damage before contact so even a large first hit stays recoverable.
    local function restrained(s,q,prior)
        return s.opponent and (s.opponent==q.slot or s.starter) and prior<=75
    end
    local function launchVelocity(s,q,vx,vy,prior)
        if not restrained(s,q,prior) then return vx,vy end
        -- Keep the original direction and a short hop. On the last few
        -- studs of a platform, taper outward speed to allow a landing.
        local speed=26
        if vx*q.x>0 and abs(q.x)>42 then
            if q.ground then
                for _,deck in Stage.sample(s.id,s.time,s.ringMap) do
                    if deck.id==q.ground then
                        local room=if vx>0 then deck.b-q.x else q.x-deck.a
                        speed=math.min(speed,math.max(0,room-.5)*1.85)
                        break
                    end
                end
            end
            speed=min(speed,max(0,(80-abs(q.x))*.9))
        end
        return clamp(vx,-speed,speed),clamp(vy,-15,32)
    end
    local function outwardPower(s,q,dir,power,prior)
        if restrained(s,q,prior) then return min(power,38) end
        -- High-damage finishers: boost both players in PvP, but only the
        -- bot's received knockback in solo matches. Never buff bot attacks.
        if prior>=100 and (not s.opponent or s.opponent==q.slot) then
            power*=1.40+.15*clamp((prior-100)/50,0,1)
        end
        if s.opponent~=q.slot or dir*q.x<=0 then return power end
        local edge=clamp((abs(q.x)-31)/32,0,1)
        return power+min(48,power*1.15)*edge
    end
    local function contact(p,q)
        if p.code and p.action~="special" then return nil end
        local m=MOVES[p.action]
        if not m or p.connected or p.frame<m.first or p.frame>m.last then return nil end
        if not active(p) or not active(q) or q.invuln>0 or q.status and q.status.immune then return nil end
        local dx,dy=(q.x-p.x)*p.face,(q.y-p.y)*(p.gravity or 1)
        if (p.gravity or 1)~=(q.gravity or 1) then dy-=hurtHeight(q) end
        if dx < -HURT_WIDTH-m.back or dx > m.reach+HURT_WIDTH then return nil end
        if dy>m.upper or dy+hurtHeight(q)<m.lower then return nil end
        local move,charge=p.action,p.charge
        local damage,base,growth,angle,stop=8,34,.55,.59,4
        if move=="heavy" then
            damage,base,growth,angle,stop=15+math.floor(12*charge+.5),45+17*charge,.76+.25*charge,.64,7
        elseif move=="special" then
            damage,base,growth,angle,stop=11,38,.62,1.02,5
        end
        local power=base+(q.pct+damage)*growth
        local direction=move=="special" and (q.x~=p.x) and sign(q.x-p.x) or p.face
        return {move=move,charge=charge,damage=damage,stop=stop,power=power,
            vx=direction*math.cos(angle)*power,vy=math.sin(angle)*power,
            blocked=q.action=="shield" and q.shield>0}
    end

    -- Only a live shield in its short, unspent window can parry. No remote
    -- attacker stun (projectile, field or pet); consumed contacts still block.
    local function tryParry(state,p,q,remote)
        if q.action~="shield" or not q.parryUntil or state.tick>q.parryUntil then return false end
        q.parryUntil=nil
        q.shieldLag=3
        q.shieldDelay=45
        if not remote and p~=q and not (p.status and p.status.unstoppable) then
            p.stun=max(p.stun,12)
            if p.code then Hero.interrupt(state,p) end
            enter(p,"hit")
        end
        return true
    end

    local function apply(state,p,q,hit)
        if not hit then return end
        p.connected=true
        local stop=hit.blocked and 3 or hit.stop
        p.hitstop=max(p.hitstop,stop)
        q.hitstop=max(q.hitstop,stop)
        local e=event(state,hit.blocked and "block" or "hit",p,q.slot)
        e.move,e.charge=hit.move,hit.charge
        e.x,e.y=q.x,q.y+HURT_HEIGHT*.52*(q.gravity or 1)
        if hit.blocked then
            if tryParry(state,p,q,false) then
                e.parry=true
                e.damage,e.vx,e.vy=0,0,0
                return
            end
            q.shield=max(0,q.shield-hit.damage*1.6)
            q.shieldLag=7
            q.shieldDelay=45
            q.vx=hit.vx*.17
            if q.shield==0 then
                enter(q,"hit")
                q.stun=48
                q.channel=nil
                q.shieldDelay=20
                q.parryUntil=nil
                event(state,"shieldBreak",q)
            end
            e.damage,e.vx,e.vy=0,q.vx,0
            return
        end
        hit.damage*=damageScale(state,p.slot,q.slot)
        if state.opponent==q.slot then
            if p.seed and roll(p,1,10000)<=1000 then hit.damage*=2 end
        end
        local scaled=outwardPower(state,q,sign(hit.vx),hit.power,q.pct)
        hit.vx,hit.vy=hit.vx*scaled/hit.power,hit.vy*scaled/hit.power
        hit.power=scaled
        hit.vx,hit.vy=launchVelocity(state,q,hit.vx,hit.vy,q.pct)
        q.pct+=hit.damage
        leaveFloor(q)
        q.launch,q.diPending=true,true
        q.vx,q.vy=hit.vx,hit.vy*(q.gravity or 1)
        q.stun=clamp(math.floor(9+hit.power*.225),12,70)
        if q.code and hit.power>=TUMBLE_POWER then q.floorTumble=true end
        q.shieldLag=0
        if q.code then Hero.interrupt(state,q) end
        enter(q,"hit")
        q.frame=1
        e.damage,e.vx,e.vy=hit.damage,hit.vx,hit.vy
    end

    function Hero.localHazard(state,p,damage,vx,vy)
        p.pct+=damage
        if p.code then Hero.interrupt(state,p) end
        leaveFloor(p)
        p.hopAt,p.launch,p.diPending=nil,true,true
        p.vx,p.vy=vx,vy
        p.stun=max(p.stun,8)
        enter(p,"hit")
        p.frame=1
    end

    function Hero.ascentMagma(state,p)
        local prior=p.pct
        p.pct+=8
        local growth=84+p.pct*1.25
        local power=clamp(growth/math.sqrt(Engine.movementProfile(p).mass),82,240)
        if p.code then Hero.interrupt(state,p) end
        leaveFloor(p)
        p.hopAt,p.launch,p.diPending=nil,true,true
        p.vy,p.vx=power,clamp(p.vx,-24,24)
        p.stun=max(p.stun,clamp(math.floor(7+power*.10),9,28))
        p.shieldLag=0
        p.hitstop=max(p.hitstop,2)
        -- Resolve the physical contact at the visible surface; no teleport back
        -- to the stage, no extra air jumps, no arbitrary damage-threshold KO.
        p.y=max(p.y,state.ringFrame.lavaY+.05)
        enter(p,"hit")
        return p.pct-prior,p.vy
    end

    local function checkBlast(state,p)
        if not active(p) then return end
        -- Crossing the camera edge is recoverable. Count it for presentation
        -- only; only the real, stage-authoritative blast planes cost a stock.
        local f=state.ringFrame
        local hx,hy=f and f.viewHalfX or 80,f and f.viewHalfY or 45
        local outside=abs(p.x)>hx or abs(centerY(p))>hy
        if state.ringMap and p.ground and abs(p.x)<=hx and abs(p.y)<=hy then outside=false end
        p.offscreenTicks=if outside then math.min(3600,(p.offscreenTicks or 0)+1) else 0
        local bound=f and f.blastX or BLAST_X
        local bottom=f and f.blastDown or BLAST_DOWN
        local top=f and f.blastUp or BLAST_UP
        if abs(p.x)<=bound and p.y>=bottom and p.y<=top then return end
        if (p.code and Hero.rescue(state,p)) or Gear.revive(state,p) then
            p.carryFrom=if p.x==0 then (if p.slot==1 then -1 else 1) else math.sign(p.x)
            p.carryTicks=p.respawn
            p.offscreenTicks=0
            return
        end
        p.stocks-=1
        if p.code then Hero.clear(state,p) end
        local e=event(state,"ko",p)
        e.stocks,e.pct=p.stocks,p.pct
        e.vx,e.vy=p.vx,p.vy
        p.vx,p.vy,p.stun,p.hitstop,p.invuln=0,0,0,0,0
        p.ground=nil
        if p.stocks>0 then
            p.respawn,p.stockRespawn=RESPAWN_TICKS,true
            enter(p,"respawn")
        else enter(p,"out") end
    end

    local EMPTY=table.freeze({})
    function Engine.objectiveTargets(state)
        if not state.ringMap then return {} end
        local f=Stage.frame(state.id,state.time,state.ringMap)
        return f.targets or {}
    end
    -- The complete fight stays in the original camera-local coordinate plane.
    -- A scrolling stage carries grounded entities by stable segment IDs.
    -- Free entities and persistent world targets are rebased exactly once.
    local function rebaseAscent(s,delta)
        if delta<=0 then return end
        local seen={}
        local function shift(o,includeY)
            if type(o)~="table" or seen[o] then return end
            seen[o]=true
            if includeY and type(o.y)=="number" then o.y-=delta end
            for _,key in {"targetY","originY","fromY","toY","pinY","prevY","ty","oy","startY","endY","gateY"} do
                if type(o[key])=="number" then o[key]-=delta end
            end
        end
        for _,p in s.players do
            shift(p,not p.ground and not p.ledge and not p.edgeRise)
            shift(p.castOrigin,true)
            shift(p.travel,true)
            shift(p.gale,true)
            for _,grave in p.graves or {} do shift(grave,true) end
        end
        for _,pool in {s.shots or {},s.fields or {},s.pets or {},s.vesper or {}} do
            for _,o in pool do shift(o,not o.ground) end
        end
        -- Sky effects and their temporary seed surfaces store camera-local
        -- centers, unlike free drops which follow the actual chosen deck ID.
        if s.sky then for _,effect in s.sky.effects do shift(effect,true) end end
    end
    function Engine.step(state,inputs)
        state.events={}
        if state.winner~=nil then return state end
        local before=Stage.sample(state.id,state.time,state.ringMap)
        local previousTime=state.time
        before=Sky.augment(state,before)
        local equipped=state.players[1].code or state.players[2].code
        if equipped then Hero.begin(state) end
        state.tick+=1
        state.time=state.tick/60
        local frame=if state.ringMap then Rules.advance(state) else nil
        if frame and frame.ascent then
            frame.scrollDelta=frame.scrollY-Stage.ascentScroll(state.id,previousTime,state.ringMap)
            rebaseAscent(state,frame.scrollDelta)
        end
        local now=if frame then frame.segments else Stage.sample(state.id,state.time)
        local oldByID,nowByID=indexSegments(before),if frame then frame.byID else indexSegments(now)
        now,nowByID=Sky.augment(state,now,nowByID)
        Sky.tick(state,now)
        inputs=type(inputs)=="table" and inputs or EMPTY
        Sky.claim(state,inputs)
        for slot,p in ipairs(state.players) do
            p.groundGrace=if state.starter and state.opponent and state.opponent~=slot then 12 else 6
            local u=type(inputs[slot])=="table" and inputs[slot] or EMPTY
            u=Sky.input(state,p,u,now)
            if state.sky then
                p.skyPriorAir,p.skyPriorSpare,p.skyPriorRecovery=p.airJump,p.spareJump,p.recovery
                p.skyGlaze=Sky.glazed(state,p)
            end
            playerTick(state,p,u,now,oldByID,nowByID)
            checkBlast(state,p)
            if frame and (not p.code or p.action=="special") then Rules.unarmed(state,p,MOVES[p.action]) end
        end
        local first,second=state.players[1],state.players[2]
        if equipped then Hero.grapple(state,inputs) end
        if first.stocks==0 or second.stocks==0 then
            state.winner=first.stocks==second.stocks and 0 or (first.stocks==0 and 2 or 1)
            table.insert(state.events,{kind="win",slot=state.winner,tick=state.tick,x=0,y=0})
        else
            local a,b=contact(first,second),contact(second,first)
            if equipped then
                Hero.world(state,now,oldByID,nowByID)
                Sky.world(state,now)
                for i,p in state.players do
                    local u=inputs[i]
                    if type(u)=="table" and u.itemOrder then Gear.use(state,p,u.itemOrder,now) end
                end
                Gear.reveal(state)
            end
            apply(state,first,second,a)
            apply(state,second,first,b)
            if equipped then Hero.resolve(state) end
        end
        if frame then Rules.finish(state) end
        return state
    end

    local function lip(segments,seg,direction)
        local s=seg
        for _=1,#segments do
            local link=adjacent(segments,s,direction)
            if not link then break end
            if direction>0 and link.b<=s.b or direction<0 and link.a>=s.a then break end
            s=link
        end
        return direction>0 and s.b or s.a
    end

    -- Select a reachable foothold, with a preference for one near the opponent.
    -- This scores the current platform geometry; it never teleports the fighter.
    local function landingGoal(segments,p,tx,ty)
        local apex=p.y + max(0,p.vy)^2/(2*GRAVITY)
        local limit=if p.gravity then 41 else 36
        for _,seg in segments do if seg.jumpCeiling then limit=max(limit,seg.jumpCeiling) end end
        local ceiling=min(limit,apex+(p.spareJump and 30 or p.airJump and 15 or 0)*Engine.movementProfile(p).jump+(p.recovery and 21 or 0)*Engine.movementProfile(p).recover^2)
        local score,gx,gy,edge=math.huge,tx,ty,math.huge
        for _,s in ipairs(segments) do
            local margin=min(2,(s.b-s.a)*.25)
            local x=clamp(tx,s.a+margin,s.b-margin)
            local y=floorY(s,x)
            local gap=abs(clamp(p.x,s.a+margin,s.b-margin)-p.x)
            local descend=math.sqrt(max(0,2*(ceiling-y)/GRAVITY))
            local airtime=max(0,p.vy)/GRAVITY + descend + (p.spareJump and .84 or p.airJump and .42 or 0) + (p.recovery and .5 or 0)
            if not p.airJump and not p.recovery then
                airtime=max(0,(p.vy+math.sqrt(max(0,p.vy*p.vy+2*GRAVITY*(p.y-y))))/GRAVITY)
            end
            local overreach=max(0,gap-AIR*Engine.movementProfile(p).air*airtime)
            local cost=abs(x-tx)+abs(y-ty)*.88 + gap*.27 + 10*max(0,y-ceiling) + 6*overreach
            if p.y<-26 and p.vy<0 then cost+=gap*2+max(0,y-apex)*1.4 end
            if cost<score then score,gx,gy,edge=cost,x,y,gap end
        end
        return gx,gy,edge
    end

    local function lowerSurface(segments,p)
        for _,s in ipairs(segments) do
            if s.id~=p.ground and p.x>s.a+1 and p.x<s.b-1 and floorY(s,p.x)<p.y-2 then return true end
        end
        return false
    end

    local function defaultBot(state,slot)
        local p,q=state.players[slot],state.players[3-slot]
        if state.winner~=nil or not active(p) then return {} end
        local u={}
        if p.stun>0 or p.hitstop>0 then return u end
        local segments=Stage.sample(state.id,state.time,state.ringMap)
        if state.id==15 then p,q,segments=Rules.botLane(p,q,segments) end
        local sx,sy=q.x,q.y
        local engaged=active(q)
        if not engaged then
            if p.ground then return {} end
            sx,sy=clamp(p.x,-52,52),-1
        end
        local dx,dy=sx-p.x,sy-p.y
        local dir=dx==0 and p.face or sign(dx)
        local near=abs(dx)<9.5 and dy>-5.9 and dy<6.5
        local period=math.floor((state.tick+slot*37)/51)
        if p.action=="heavyCharge" then
            return {heavy=engaged and p.frame < (q.pct>50 and 12 or 7) and abs(dx)<11}
        end
        local ready=not p.moveKey and not MOVES[p.action] and p.action~="dodge" and p.shieldLag==0
        -- Occasionally read a wind-up; phase offsets prevent mirror bots locking forever.
        if ready and engaged and p.ground and p.shield>23 and abs(dx)<12 and abs(dy)<7 then
            local attack=MOVES[q.action]
            if attack and q.frame<attack.last and not q.connected and period%5<=1 then return {guard=true} end
        end
        if ready and engaged and near and q.invuln<3 and (p.ground or p.y>-23) then
            local strike={x=.22*dir}
            if p.ground and (q.pct>=34 or period%3==0) and not bit32.btest(p.buttons,4) then
                strike.heavy=true
            else strike.attack=true end
            return strike
        end
        if p.ground then
            local current=nil
            for _,s in ipairs(segments) do if s.id==p.ground then current=s break end end
            if not current then return {} end
            local endX=lip(segments,current,dir)
            local beforeEdge=dir*(endX-p.x)
            local above=dy>7 and abs(dx)<29
            local descend=dy<-7 and abs(dx)<12
            local below=descend and safeBelow(segments,p)
            if ready and not bit32.btest(p.buttons,1) then
                if below then
                    if abs(p.vx)>20 then return {} end
                    return {x=0,y=-1,botDrop=true}
                end
                -- An enemy on a narrow ledge can be directly under a seam.
                -- Approach that ledge before dropping, even within melee distance.
                if descend and q.ground and beforeEdge>1.25 then
                    return {x=clamp(dx/8,-.75,.75)}
                end
                if above or (beforeEdge<4.8 and dir*(sx-endX)>.5) then u.jump=true end
            end
            if abs(dx)>6 or u.jump then u.x=dir end
            if not u.jump and beforeEdge<3 and (not ready or dir*(sx-endX)<=.5) then u.x=0 end
        else
            local gx,gy,gap=landingGoal(segments,p,sx,sy)
            local distance=gx-p.x
            local brake=p.vx*abs(p.vx)/(2*218*Engine.movementProfile(p).air)
            u.x=clamp((distance-brake)/6,-1,1)
            local apex=p.y+max(0,p.vy)^2/(2*GRAVITY)
            local short=gy>apex-.5
            local tFall=(p.vy+math.sqrt(max(0,p.vy*p.vy+2*GRAVITY*(p.y-gy))))/GRAVITY
            local late=gap>max(0,tFall)*AIR*Engine.movementProfile(p).air-1.5
            if ready and p.vy<=5 and not nearLanding(p,segments,4.1) and (short or (gap>1.8 and late) or p.y<-38) then
                if p.airJump and not bit32.btest(p.buttons,1) then
                    u.jump=true
                elseif not p.airJump and p.recovery and not bit32.btest(p.buttons,8) then
                    u.special=true
                    u.y=1
                end
            elseif p.vy<0 and p.y>gy+10 and gap<1.5 and abs(distance)<8 then
                u.y=-1
            end
        end
        return u
    end
    -- Kit state has only numbers, strings and tables. A frame can be replayed
    -- without Instances, callbacks, mutable kit data or a shared random generator.
    local KEYS={"Q","E","R","T","extra1"}
    local SQRT=math.sqrt
    local function length(x,y) return SQRT(x*x+y*y) end
    local function finite(n) return type(n)=="number" and n==n and abs(n)<1e6 end
    local function normal(x,y,fallback)
        local d=length(x,y)
        if d<1e-7 then return fallback or 1,0 end
        return x/d,y/d
    end
    local function spec(p,key)
        local k=byCode[p.code]
        if not k then return nil end
        if key=="basic" or key=="secondary" then return k[key] end
        if key=="item" then return Gear.spell end
        if key=="itemPet" then return Gear.pet end
        if key=="extra1" then return k.extraSkills and k.extraSkills[1] end
        return k.skills[key]
    end
    -- Only a move that steers the body owns locomotion.
    function Hero.mobileSpell(p)
        local key=if p.action=="heavyCharge" then p.alt
            elseif p.action=="skill" or p.action=="skillCharge" then p.moveKey else nil
        if not key then return false end
        local m=spec(p,key)
        return m and ((m.bodyTicks or 0)==0 or m.variant=="EclipseWheel")
    end
    -- All shot lengths include the muzzle offset. These are Ringout-only limits.
    local RANGES=table.freeze({quick=36,power=48,sweep=24,burst=32,bloom=40,
        bloomRadius=10,point=32,support=36,gale=33,default=36,maximum=48})
    Engine.ranges=RANGES
    local function limit(p,m,style,fraction)
        style=style or p.moveStyle
        if p.code=="Vesp" then
            if style=="burst" and (fraction or p.charge or 0)>=.99999 then return 75 end
            if style=="power" then return 48 end
            return m.reach
        end
        if p.code=="UC28" then
            if m.id=="ANfb" then return RANGES.bloom end
            if m.id=="AUcs" then return RANGES.gale end
            if m.id=="AHbz" or m.id=="ANdp" then return RANGES.point end
        end
        local span=if p.code=="UC28" then RANGES[style] or RANGES.default else RANGES.default
        if style=="power" then span=36+12*clamp(fraction or p.charge or 0,0,1) end
        if p.code=="UC28" then return span end
        local sourceReach=(m.key=="basic" or m.key=="secondary") and p.formRange and p.formRange+2 or m.reach
        return min(span,sourceReach and sourceReach>0 and sourceReach or span)
    end
    -- The HUD can call this for the current gesture without simulation state.
    function Engine.range(p,key,style,charge)
        if key=="attack" then key="basic" elseif key=="heavy" then key="secondary" end
        local m=spec(p,key)
        if not m then return nil end
        local amount=charge or p.charge or 0
        if key=="basic" then style=style or (amount>0 and "power" or "quick")
        elseif key=="secondary" then
            if p.alt and amount>0 and not style then
                m=spec(p,p.alt) or m
                style="spell"
            else style=style or (amount>0 and "burst" or "sweep") end
        end
        return limit(p,m,style or "cast",amount)
    end
    local function onFloor(m)
        return m and m.target=="point" and not m.legendary and
            (m.kind=="field" or m.kind=="summon" or m.kind=="burst")
    end
    local function support(segments,p,x,y,forward,reach)
        -- Project into the chosen half. Never jump across a gap to the rear.
        local dir=if x==p.x then p.face else sign(x-p.x)
        local left,right=if dir>0 then p.x+.02 else p.x-reach,if dir>0 then p.x+reach else p.x-.02
        local bx,by,bid,score=nil,nil,nil,math.huge
        for _,g in segments do
            local a,b=max(g.a,left),min(g.b,right)
            if a>b then continue end
            local px=clamp(x,a,b)
            local py=floorY(g,px)
            local cost=(px-x)^2*(if forward then 10000 else 1)+(py-y)^2
            if cost<score then bx,by,bid,score=px,py,g.id,cost end
        end
        return bx,by,bid
    end
    local function pointTarget(segments,p,m,x,y,forward)
        local d=limit(p,m,"cast")
        local reach=if p.code=="UC28" then RANGES.support else d
        if forward then x,y=p.x+p.face*d,p.y
        else
            x,y=p.x+clamp(x-p.x,-reach,reach),clamp(y,-51,47)
        end
        return support(segments,p,x,y,forward,reach)
    end
    function Engine.preview(stageId,time,p,key,aimWorldX,aimWorldY,ringMap)
        local m=spec(p,key)
        if p.code=="Vesp" and (key=="secondary" or key=="heavy") and (p.charge or 0)>=.99999 then
            local forward=not (finite(aimWorldX) and finite(aimWorldY))
            local x=if forward then p.x+p.face*75 else clamp(aimWorldX,-83,83)
            local y=if forward then p.y else clamp(aimWorldY,-51,47)
            return support(Stage.sample(stageId,time,ringMap),p,x,y,forward,75)
        end
        if not onFloor(m) then return nil,nil end
        local f=not (finite(aimWorldX) and finite(aimWorldY))
        return pointTarget(Stage.sample(stageId,time,ringMap),p,m,aimWorldX,aimWorldY,f)
    end
    local function signal(s,kind,p,key,x,y,target)
        local e=event(s,kind,p,target)
        local m=spec(p,key)
        e.key,e.moveId,e.theme=key,m and m.id or p.moveId,m and m.theme or p.moveTheme
        e.x,e.y=x or p.x,y or p.y
        e.code,e.parentId=p.code,p.castId
        if m then e.variant,e.art=m.variant,m.art end
        return e
    end
    local function idle(p)
        return p.ground and "idle" or (p.vy*(p.gravity or 1)>0 and "jump" or "fall")
    end
    function Hero.init(p,code)
        local k=byCode[code]
        p.code=code
        -- The first jump belongs to the ground. An eligible hero has one
        -- more airborne press before the standard last air jump is spent.
        if k.jumps==3 then
            p.jumpStyle,p.spareJump=k.jumpStyle,true
        end
        p.mp,p.maxMp,p.manaRegen=k.maxMp or 0,k.maxMp or 0,k.manaRegen or 0
        p.cd={Q=0,E=0,R=0,T=0,basic=0,secondary=0}
        p.status,p.power,p.toggle,p.passives,p.once={},{},{},{},{}
        p.seed=10691
        p.skillBits,p.skillBuffer,p.skillIndex,p.skillReady=0,0,0,0
        p.readyAt,p.basicCount=0,0
        p.lastCasts={}
        Hero.passives(p)
        p.kitManaBonus=p.manaRegen-(k.manaRegen or 0)
    end
    function Hero.respawn(p,freshPlayer)
        freshPlayer.cooldownsOnly,freshPlayer.noRevive=p.cooldownsOnly,p.noRevive
        freshPlayer.seed=p.seed
        freshPlayer.once=p.once
        freshPlayer.skillIndex=p.skillIndex
    end
    function Hero.begin(s)
        s.hits={}
        for _,p in s.players do
            p.prevX,p.prevY=p.x,p.y
            p.prevGravity=p.gravity
            p.freezeFrame=p.hitstop>0
        end
    end
    local function releaseMove(p)
        if p.standStrike=="Ledge" then p.standStrike=nil end
        p.floorMove,p.floorReach=nil,nil
        if p.rushStrike or p.rushPrimed then stopRush(p) end
        p.rushStrike=nil
        p.airStrike,p.airReach=nil,nil
        p.moveKey,p.moveId,p.moveTheme,p.moveKind,p.moveStyle=nil,nil,nil,nil,nil
        p.started,p.fired,p.wind,p.total,p.held,p.charge=0,false,0,0,nil,0
        p.targetX,p.targetY,p.aimX,p.aimY,p.autoAim=nil,nil,nil,nil,nil
        p.manual,p.chargeManual,p.chargeAim,p.castId=nil,nil,nil,nil
        p.castOrigin,p.pinX,p.pinY,p.pressPeriod,p.alt=nil,nil,nil,nil,nil
    end
    -- Abandoning a new input must not end a field that already fired.
    local function cancelMove(s,p)
        p.jabLast,p.jabUntil=nil,nil
        if p.moveKey and not p.fired then
            signal(s,"cancel",p,p.moveKey)
        end
        releaseMove(p)
        p.drive,p.driveX=nil,nil
        p.travel,p.arc,p.ambush=nil,nil,nil
    end
    function Hero.interrupt(s,p)
        if p.ledge or p.edgeRise then
            p.ledge,p.edgeRise,p.edgeReady=nil,nil,s.tick+45
        end
        cancelMove(s,p)
        p.channel=nil
    end
    function Hero.clear(s,p)
        Hero.interrupt(s,p)
        p.skyHeld,p.skyBarrier,p.skyFeather,p.skyFrost,p.skyDash,p.skyWard=nil,nil,nil,nil,nil,nil
        p.status,p.power,p.toggle={},{},{}
        p.tickOwner=nil
        p.hidden,p.returning,p.form,p.channel=false,nil,nil,nil
        for _,pool in {s.shots,s.fields,s.pets} do
            for i=#pool,1,-1 do
                if pool[i].slot==p.slot then
                    if pool==s.shots then Hero.cleanupShot(s,p,pool[i]) end
                    table.remove(pool,i)
                end
            end
        end
    end
    function Hero.buffer(p,input)
        -- Read the movement stick, never a cursor or an opponent. A strong
        -- direction during a hold may change the original strike choice.
        if input.manual then
            local vertical=axis(input.strikeY or input.y)
            if input.attack and p.attackBuffer==12 or input.heavy and p.heavyBuffer==12 then
                p.strikeY=vertical
                p.strikeX=axis(input.x)
                p.strikeFace=p.airFacing or p.face
            elseif (p.action=="attackCharge" or p.action=="heavyCharge") and abs(vertical)>=.55 then
                p.strikeY=vertical
            end
        end
        if input.attack==true or input.heavy==true or p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then
            if input.manual==true then
                if input.attack and p.attackBuffer==12 or input.heavy and p.heavyBuffer==12 then
                    p.bufferFace=if finite(input.x) and abs(input.x)>.1 then sign(input.x) else p.face
                end
                p.chargeManual=true
                if finite(input.aimWorldX) and finite(input.aimWorldY)
                    or finite(input.aimX) and finite(input.aimY) then
                    p.chargeAim={manual=true,aimWorldX=input.aimWorldX,aimWorldY=input.aimWorldY,
                        aimX=input.aimX,aimY=input.aimY}
                end
            end
        end
        local bits=0
        for i,key in KEYS do
            local bit=2^(i-1)
            if input[key]==true then
                bits+=bit
                if not bit32.btest(p.skillBits,bit) then
                    p.queuedKey,p.skillBuffer,p.queuedManual=key,9,input.manual==true
                    p.queuedFace=if finite(input.x) and abs(input.x)>.1 then sign(input.x) else p.face
                    p.queuedX,p.queuedY=input.aimX,input.aimY
                    p.queuedWorldX,p.queuedWorldY=input.aimWorldX,input.aimWorldY
                end
            end
        end
        p.skillBits=bits
    end
    -- A system cancellation can arrive between server frames. Consume the
    -- buffered press before controls inspect the released state. A committed
    -- attack keeps its recovery and cost even if the device loses focus.
    function Hero.cancelInput(s,p,button)
        local all=button=="all"
        if all then p.jumpBuffer,p.guardBuffer,p.specialBuffer=0,0,0 end
        if all or button=="attack" then p.attackBuffer=0 end
        if all or button=="heavy" then p.heavyBuffer=0 end
        if all or button=="attack" then p.bufferedLeftUp=nil end
        if all or button=="heavy" then p.bufferedRightUp=nil end
        if all or p.queuedKey==button then
            p.skillBuffer,p.queuedKey,p.queuedManual,p.queuedFace=0,nil,nil,nil
            p.queuedX,p.queuedY,p.queuedWorldX,p.queuedWorldY=nil,nil,nil,nil
        end
        local charging=p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge"
        if charging and (all or p.held==button) then
            signal(s,"cancel",p,p.moveKey).button=p.held
            releaseMove(p)
            p.alt,p.ambush,p.bufferFace=nil,nil,nil
            enter(p,idle(p))
        elseif not charging and (all or button=="attack" or button=="heavy") then
            p.chargeManual,p.chargeAim,p.bufferFace=nil,nil,nil
        end
    end
    local function ranged(p)
        if p.form=="E002" then return false end
        return p.form=="ranged" or byCode[p.code].ranged
    end
    -- Shared by input, preview and authoritative release. Use live body form.
    function Engine.facingOnly(p,key)
        if not p or not byCode[p.code] or not key then return false end
        if key=="attack" or key=="basic" or key=="heavy" or key=="secondary" then
            return not ranged(p)
        end
        local m=spec(p,key)
        return m~=nil and m.kind=="melee" and not ranged(p)
    end
    local function aim(s,p,input,style,charge)
        -- A player's explicit ray is independent of the opponent. Only geometric
        -- contact checks and autonomous minions can acquire an enemy in manual mode.
        local manual=input.manual==true or p.chargeManual==true
        -- An up packet may be followed immediately by a no-drag heartbeat.
        -- Keep the last measured aim through release for held skills too.
        if p.chargeManual and p.chargeAim and not (
            finite(input.aimWorldX) and finite(input.aimWorldY) or
            finite(input.aimX) and finite(input.aimY) and input.aimX^2+input.aimY^2>.01) then
            input=p.chargeAim
        end
        p.manual,p.chargeManual,p.chargeAim=manual,nil,nil
        local x,y=input.aimWorldX,input.aimWorldY
        local a,b=input.aimX,input.aimY
        -- Discard even a cached drag angle when the live weapon is melee.
        if manual and Engine.facingOnly(p,p.moveKey) and (p.moveKey=="basic" or p.moveKey=="secondary") then
            x,y,a,b=nil,nil,nil,nil
        end
        local q=if manual then nil else s.players[3-p.slot]
        local ox,oy=p.x,centerY(p)
        local m=spec(p,p.moveKey)
        local range=limit(p,m,style,charge)
        p.forward=manual and not (finite(x) and finite(y) or finite(a) and finite(b) and a*a+b*b>.01)
        p.autoAim=false
        if finite(x) and finite(y) then
            x,y=clamp(x,-83,83),clamp(y,-51,47)
            a,b=x-ox,y-oy
            -- Preserve the actual release point through a step, skid, recoil
            -- or moving platform. Never follow a rival after the click.
            if manual and not onFloor(m) and m.target~="self" and
                (p.moveKey~="basic" and p.moveKey~="secondary" or ranged(p)) then
                p.pinX,p.pinY=x,y
            end
        elseif finite(a) and finite(b) and a*a+b*b>.01 then
            a,b=normal(a,b,p.face)
            local d=range
            if q then
                d=clamp((q.x-ox)*a+(centerY(q)-oy)*b,10,100)
                if d<=10 then d=42 end
            end
            x,y=ox+a*d,oy+b*d
        elseif q and active(q) and not (q.status and q.status.stealth) then
            x,y=q.prevX or q.x,(q.prevY or q.y)+4*(q.prevGravity or q.gravity or 1)
            a,b=x-ox,y-oy
            p.autoAim=true
        else
            a,b=p.face,0
            x,y=ox+range*a,oy
        end
        if not manual and s.opponent==p.slot and m and m.target~="self" and m.kind~="heal"
            and m.kind~="buff" and m.kind~="summon" and m.kind~="self" then
            -- Commit to a fallible ray once per attack. Deliberately keep
            -- movement, recovery and the actual hit volumes unchanged.
            s.aimSeed=((s.aimSeed or 15173)*48271)%2147483647
            if s.aimSeed<(if s.botTier==1 then .35 else .095)*2147483647 then
                local side=if s.aimSeed%2<1 then -1 else 1
                if onFloor(m) then
                    x+=side*max(12,(m.radius or 0)+4)
                elseif not ranged(p) and (p.moveKey=="basic" or p.moveKey=="secondary") then
                    -- Mistime an overhead swing without turning the model around.
                    x,y=ox-p.face*.16,oy+12
                else
                    y+=side*max(12,abs(x-ox)*.65)
                end
                a,b=x-ox,y-oy
            end
        end
        p.aimX,p.aimY=normal(a,b,p.face)
        local d=min(range,length(x-ox,y-oy))
        p.targetX,p.targetY=ox+p.aimX*d,oy+p.aimY*d
        if onFloor(m) then
            p.targetX,p.targetY=x,y
        end
        if abs(p.aimX)>.03 then p.face=sign(p.aimX) end
    end
    -- Ring kits use fixed ticks. Source ranks use seconds. Keep tuned
    -- overrides, alternate forms, passives, weapons and toggles intact.
    local MAX_RESTORED_SECONDS, VOID_GATE_SECONDS = 15, 15
    local function castTicks(m)
        local ticks=m.cd or 0
        if ticks>0 or m.mode~="active" or m.legendary or m.alternate
            or m.manualRazor or not m.sourceRank then return ticks end
        local limit=if m.id=="ANdp" then VOID_GATE_SECONDS else MAX_RESTORED_SECONDS
        local seconds=clamp(m.sourceRank.cd or 0,0,limit)
        return math.ceil(seconds*Engine.HZ)
    end
    local function unavailable(p,m,key)
        if not m or m.mode=="passive" or m.mode=="empty" then return "Unavailable" end
        if m.disabled then return m.disabled end
        -- Each current kit has at most one sustained field. The live field
        -- owns this lock until interruption or expiry, independent of cooldown.
        if m.channel and p.channel then return "Already active" end
        if p.form=="E002" and key~="basic" and key~="secondary" then return "Wolf form" end
        if p.status.vortex then return "Steel Vortex" end
        if m.requiresGrave and not Hero.hasGrave(p,m) then return "No fallen troops" end
        if m.boomerang and p.returning then return "Returning" end
        if p.status.root and (m.kind=="dash" or m.kind=="leap") then return "Rooted" end
        if p.status.silence and key~="basic" and key~="secondary" then return "Silenced" end
        if (p.cd[key] or 0)>0 then return "Cooling down" end
        if not p.cooldownsOnly and p.mp+.0001<(m.mana or 0) and not p.toggle[key] then return "Low mana" end
        return nil
    end
    -- Effective cadence in fixed ticks. Preserve fractions across successive
    -- releases: at 60 Hz a .414-second right tap takes 24.84 ticks on average.
    local function weaponTicks(p,key)
        local profile=Engine.weaponProfile(p)
        local left=if profile then profile.period else byCode[p.code].basic.total
        return left*(if key=="secondary" then 1.38 else 1)/(1+clamp(p.haste or 0,-.43,.85))
    end
    local function setMove(p,key,m)
        p.moveKey,p.moveId,p.moveTheme,p.moveKind=key,m.id,m.theme,m.kind
        p.fired,p.connected,p.started,p.castGround=false,false,0,nil
    end
    -- Decide once at release. No position or AI information enters the
    -- selection. Never reclassify an existing attack when the next tap arrives.
    local function groundMove(s,p,key,held)
        local x,y=p.strikeX or 0,p.strikeY or 0
        local light=key=="basic"
        if y>=.55 then return if light then "UpTilt" else "UpFinish" end
        if y<=-.55 then return if light then "DownTilt" else "DownFinish" end
        if abs(x)>.35 then return if light then "SideTilt" else "SideFinish" end
        if not light or held then return nil end
        if (p.jabUntil or -1)>=s.tick then
            if p.jabLast=="Jab" then return "Jab2" end
            if p.jabLast=="Jab2" then return "Jab3" end
            if p.jabLast=="Jab3" then return "Rapid" end
        end
        return "Jab"
    end
    local function chooseGround(p,m,style,charge)
        local tune=Kits.ground[p.code][p.floorMove]
        local shot=ranged(p)
        -- The manual ray stays pinned through the wind-up. Preserve the full
        -- straight-line range too, including the Matron's own shot limits.
        -- Directional ground attacks retain their authored tilt/finish/jab geometry.
        p.pinX,p.pinY=nil,nil
        local face=p.bufferFace or p.face
        local reach=if shot then limit(p,m,style,charge)
            else (p.formRange and p.formRange+2 or byCode[p.code].duelRange)*tune.reach
        local y=0
        if tune.axis=="U" then
            y=if shot then .985 else .95
        elseif tune.axis=="D" then
            y=if shot then -math.min(.18,3.4/reach) else -.28
        elseif not shot and tune.axis=="J" then
            y=if p.floorMove=="Jab2" then -.11 elseif p.floorMove=="Jab3" then .17 else 0
        end
        p.face,p.floorReach=face,reach
        p.aimX,p.aimY=face*SQRT(1-y*y),y*(p.gravity or 1)
        p.targetX,p.targetY=p.x+p.aimX*reach,centerY(p)+p.aimY*reach
    end
    local function armGroundShot(p,o)
        local tune=Kits.ground[p.code][p.floorMove]
        o.floorMove,o.floorAngle=p.floorMove,tune.angle
        o.kb*=tune.push
        o.growth*=tune.growth
    end
    -- A narrow steering cone helps digital eight-direction inputs without
    -- turning a miss into a guaranteed hit. No correction outside 14 degrees,
    -- and never more than eight degrees inside the cone.
    local function assistDirection(ax,ay,dx,dy)
        local distance=length(dx,dy)
        if distance<.15 then return ax,ay,false end
        dx,dy=dx/distance,dy/distance
        local angle=math.atan2(ax*dy-ay*dx,ax*dx+ay*dy)
        if abs(angle)>math.rad(14) then return ax,ay,false end
        local turn=clamp(angle*.60,-math.rad(8),math.rad(8))
        local c,d=math.cos(turn),math.sin(turn)
        return ax*c-ay*d,ay*c+ax*d,true
    end
    local function applyAimAssist(s,p,m,key)
        if not p.manual or s.opponent==p.slot or p.pinX or p.pinY or onFloor(m)
            or m.target=="self" or m.canHeal then return end
        local shot=(key=="basic" or key=="secondary") and ranged(p)
            or m.kind=="projectile" or m.kind=="beam"
        if not shot then return end
        local q=s.players[3-p.slot]
        if not active(q) or q.invuln>0 or q.status and q.status.stealth then return end
        local ox,oy=p.x,centerY(p)
        local dx,dy=q.x-ox,centerY(q)-oy
        local reach=p.floorReach or p.airReach or length(p.targetX-ox,p.targetY-oy)
        if reach<=0 or length(dx,dy)>reach then return end
        local ax,ay,changed=assistDirection(p.aimX,p.aimY,dx,dy)
        if not changed then return end
        p.aimX,p.aimY=ax,ay
        if abs(ax)>.03 and p.airStrike~="Backstrike" then p.face=sign(ax) end
        p.targetX,p.targetY=ox+ax*reach,oy+ay*reach
        p.forward=false
    end
    local function commit(s,p,u,key,style,charge,held)
        local m=spec(p,key)
        local why=unavailable(p,m,key)
        if why then
            signal(s,"denied",p,key).reason=why
            releaseMove(p)
            enter(p,idle(p))
            return false
        end
        local basic=key=="basic" or key=="secondary"
        local action=if key=="basic" then "attack" elseif key=="secondary" then "heavy" else "skill"
        setMove(p,key,m)
        s.serial+=1
        p.castId=s.serial
        local wasSpecial=p.rushPrimed or p.rushStrike or p.standStrike
        aim(s,p,u,style,charge)
        if p.rushPrimed and p.ground and key=="basic" and not held and not p.standStrike and not p.ledge then
            p.rushDir,p.rushStrike,p.rushPrimed=p.rushPrimed,true,nil
            p.dashPhase,p.dashAge=nil,nil
            if not ranged(p) then
                p.face,p.aimX,p.aimY=p.rushDir,p.rushDir,0
            end
        elseif p.rushPrimed then stopRush(p) end
        if basic and p.manual and not p.ground and (key=="basic" or not ranged(p)) then
            local y=p.strikeY or 0
            local vertical=if y>=.55 then 1 elseif y<=-.55 then -1 else 0
            p.airStrike=if vertical>0 then "Launcher" elseif vertical<0 then "Spike" else "Sweep"
            p.airReach=p.formRange and p.formRange+2 or byCode[p.code].duelRange
            if key=="basic" then
                local face=p.strikeFace or p.face
                local x=p.strikeX or 0
                if vertical==0 and abs(x)>.35 then
                    p.airStrike=if x*face>0 then "Reach" else "Backstrike"
                end
                p.face=face
                p.aimX=if vertical~=0 then 0 elseif p.airStrike=="Backstrike" then -face else face
                p.aimY=vertical*(p.gravity or 1)
                local tune=Kits.airTuning(p.code,ranged(p))
                if ranged(p) then
                    p.airReach=limit(p,m,style,charge)
                    local lane=Kits.lanes[Kits.air[p.code].glyph]
                    if lane and p.airStrike=="Launcher" then p.airReach=lane[2] end
                    -- A rear shot ends at its kit range. For a pulse this is the center offset.
                    if p.airStrike=="Backstrike" then p.airReach=min(p.airReach,tune[5]) end
                else
                    p.airReach*=if p.airStrike=="Reach" then 1.2*tune[5]/100 elseif p.airStrike=="Backstrike" then .9 elseif p.airStrike=="Sweep" then .8*tune[1]/100 else 1
                end
                p.forward=false
                p.targetX,p.targetY=p.x+p.aimX*p.airReach,centerY(p)+p.aimY*p.airReach
            elseif vertical~=0 then
                p.aimX,p.aimY=.28*p.face,.96*vertical*(p.gravity or 1)
                p.forward=false
                p.targetX,p.targetY=p.x+p.aimX*p.airReach,centerY(p)+p.aimY*p.airReach
            end
        end
        if basic and p.manual and p.ground and not wasSpecial
            and not (p.rushStrike or p.rushPrimed or p.standStrike) then
            p.floorMove=groundMove(s,p,key,held)
            if p.floorMove then chooseGround(p,m,style,charge) end
        end
        applyAimAssist(s,p,m,key)
        -- A canceled wind-up cannot earn a combo step. The *next* step
        -- becomes available only after this attack has actually fired.
        p.jabLast,p.jabUntil=nil,nil
        -- Preserve the chosen floor point or self target through a moving
        -- wind-up. Sample live surfaces at release, as before.
        if onFloor(m) or (p.manual and not p.forward and (m.canHeal or m.id=="Alsh")) then
            p.castOrigin={x=p.x,y=p.y,face=p.face,code=p.code}
        end
        enter(p,action)
        p.frame,p.charge,p.moveStyle,p.held=1,charge or 0,style,held
        p.wind=max(1,if held and not basic then m.heldStart or 3 else m.start or 6)
        p.total=max(p.wind,m.total or p.wind+8)
        if held then
            if basic then p.wind,p.total=1,12
            else p.total=max(p.wind+1,p.total-(m.start or p.wind)+p.wind) end
        end
        p.started=s.tick
        if basic then
            local speed=1+clamp(p.haste or 0,-.43,.85)
            local profile=Engine.weaponProfile(p)
            if profile and not held then
                p.wind=math.max(1,p.wind+profile.start-6)
            end
            if p.floorMove and not held then
                p.wind=max(1,p.wind+Kits.ground[p.code][p.floorMove].wind)
            end
            p.weaponPeriod=p.pressPeriod or weaponTicks(p,key)
            -- At very high haste, fit the tap windup between the preceding
            -- hit's four contact frames and the next permitted release.
            -- Reserve two input frames and alternate fractional periods.
            if not held then p.wind=min(p.wind,max(1,math.floor(p.weaponPeriod)-6)) end
            -- The next queued press primes for one tick. Leave that tick free.
            -- The shared release clock below still owns the exact next hit.
            local recovery=if held then math.floor(p.total/speed+.5)
                else math.floor(p.weaponPeriod+.000001)-1
            p.total=max(p.wind+1,recovery)
            -- A buffered tap after a short hold can otherwise fire early.
            -- Only delay the next strike if it overlaps the last tap interval.
            local delay=max(0,(p.nextWeapon or 0)-s.tick+1-p.wind)
            p.wind+=delay
            p.total+=delay
            if p.rushStrike then
                -- One moving strike. Never bypass a previous weapon's period.
                p.total=math.max(p.total,p.wind+9)
            end
            if p.airStrike and key=="basic" and not held then
                -- Never shorten the weapon cooldown or charged release.
                local lag=math.clamp(math.round(6/Kits.air[p.code].tempo)-6,-2,2)
                p.wind=max(1,p.wind+lag)
                p.wind=max(p.wind,(p.nextWeapon or 0)-s.tick+1)
                p.total=max(p.total,p.wind+1)
            end
        end
        -- Only the weapon being readied can take the stealth bonus.
        if not basic and not m.manualRazor then p.ambush=nil end
        p.status.stealth=nil
        if basic then
            local ev=signal(s,action,p,key)
            ev.charge,ev.style=p.charge,style
            ev.floorMove=p.floorMove
        else
            local ev=signal(s,"windup",p,key)
            ev.targetX,ev.targetY,ev.duration=p.targetX,p.targetY,p.wind
        end
        return true
    end
    function Floor.rise(s,p,u,x)
        if not p.ground then enter(p,"fall") return end
        if p.frame<7 then return end
        if p.attackBuffer>0 then
            clearFloorInput(p)
            p.chargeAim,p.chargeManual,p.bufferFace=nil,nil,nil
            if abs(x)>.55 then p.face=sign(x) end
            -- Let the normal weapon pipeline authorize, pay and time the attack.
            -- Don't pin the player to an extended wind-up if the weapon is busy.
            if (p.nextWeapon or 0)<=s.tick+10 then
                p.standStrike="Floor"
                if commit(s,p,{manual=true},"basic","quick",0,false) then return end
            end
            floorDodge(s,p,"Rise",0,6)
        elseif abs(x)>.55 and not p.status.root then
            floorDodge(s,p,"Roll",sign(x),11)
        elseif p.frame>=20 or p.jumpBuffer>0 or p.guardBuffer>0 or u.guard then
            floorDodge(s,p,"Rise",0,6)
        end
    end

    local function prime(s,p,key)
        local m=spec(p,key)
        if not m or p.status.vortex then return false end
        local skill=key~="basic" and key~="secondary"
        if p.ground and key=="basic" and (p.dashPhase=="dash" or p.dashPhase=="run") and not p.standStrike then
            p.rushPrimed=p.rushDir
        else stopRush(p) end
        local action=if key=="basic" then "attackCharge" elseif key=="secondary" then "heavyCharge" else "skillCharge"
        setMove(p,key,m)
        enter(p,action)
        p.held=if skill then key elseif key=="basic" then "attack" else "heavy"
        -- Select the learned move on press. If it is unavailable, keep the
        -- charged weapon and its current haste, timing and damage scaling.
        local bound=key=="secondary" and byCode[p.code].secondaryKey
        p.alt=if bound and not unavailable(p,spec(p,bound),bound) then bound else nil
        p.pressPeriod=if not skill then weaponTicks(p,key) else nil
        -- Preserve the established hold/charge threshold and full-charge
        -- duration rather than accidentally scaling specialized charged abilities.
        p.limit=if skill or p.alt then m.charge or 63 elseif Engine.weaponProfile(p) then 4*(byCode[p.code].basic.total*(if key=="secondary" then 1.38 else 1)/(1+clamp(p.haste or 0,-.43,.85))) else 4*p.pressPeriod
        p.limit=max(1,p.limit)
        p.charge,p.started=0,s.tick
        p.ambush=if p.status.stealth then p.power.stealth else nil
        p.status.stealth=nil
        return true
    end
    -- A grip is a moving surface ID and an inward direction, never a painted pixel.
    -- Measure from the feet. A 2-stud half-width leaves the torso outside the lip.
    local HAND, STEP_IN, PROTECT, HANG, REGRAB = 6.6, 2.35, 16, 120, 45
    local function edgeBlocked(s,p)
        local st=p.status
        return not active(p) or p.stun>0 or p.hitstop>0 or p.shieldLag>0 or s.grip
            or p.travel or p.gale or p.drive and p.drive>0 or p.moveKey or p.arc
            or st and (st.root or st.sleep or st.freeze or st.vortex or st.gale)
    end

    -- Intersect the actual line, including short sloped obstructions between samples.
    local function crossesBox(seg,left,right,low,high)
        local a,b=max(left,seg.a),min(right,seg.b)
        if a>=b then return false end
        local y,z=floorY(seg,a),floorY(seg,b)
        return min(y,z)<high and max(y,z)>low
    end

    function Hero.canBalance(p)
        return p.code and (p.action=="idle" or p.action=="run") and abs(p.vx)<19
            and not (p.crouching or p.dashPhase or p.launch or p.moveKey or p.held or p.standStrike
            or p.rushStrike or p.dropIntent or p.dropping or p.grabbing or p.grabbed or p.travel or p.gale
            or p.gateAt or p.hookAt or p.status.root or p.status.freeze or p.status.sleep or p.status.vortex)
            and p.stun==0 and p.hitstop==0 and p.shieldLag==0 and (p.drive or 0)<=0
    end

    -- A decorative seam, a dock and a floor overlapping this end are not cliffs.
    function Hero.openLip(segments,seg,dir)
        if seg.hazard or adjacent(segments,seg,dir) then return false end
        local x=if dir>0 then seg.b else seg.a
        local y=if dir>0 then seg.d else seg.c
        local probe=x+dir*.12
        for _,other in segments do
            if other~=seg and other.gravity==seg.gravity and atX(other,probe)
                and abs(floorY(other,probe)-y)<1 then return false end
        end
        return true
    end

    -- Signed distance cue. Follow short contour pieces to the exposed end,
    -- including reversed brush segments. Nothing here alters the hurtbox.
    function Hero.balance(p,segments,deck)
        if not deck then return end
        local weight,best=0,nil
        for _,dir in {-1,1} do
            local seg=deck
            for _=1,#segments do
                local dist=if dir>0 then seg.b-p.x else p.x-seg.a
                if dist>=HURT_WIDTH or dist< -FLOOR_EPS then break end
                local link=adjacent(segments,seg,dir)
                if not link then
                    local amount=clamp(1-dist/HURT_WIDTH,0,1)
                    if amount>weight and Hero.openLip(segments,seg,dir) then
                        weight,best=amount,dir
                    end
                    break
                end
                if (dir>0 and link.b<=seg.b) or (dir<0 and link.a>=seg.a) then break end
                seg=link
            end
        end
        if best then return best*weight*weight*(3-2*weight)*(1-clamp((abs(p.vx)-9)/10,0,1)) end
    end

    local function edgeSeat(segments,seg,dir,x,y,state)
        -- Match checkBlast's midpoint test. The old extra half-width
        -- excluded one entire side of Oathbreaker and Titan Migration.
        local f=state and state.ringFrame
        local ascent=f and f.ascent
        local low=if ascent then f.lavaY+.25 elseif f and f.v3 then -f.viewHalfY else -44.5
        local high=if ascent then 43 elseif f and f.v3 then f.jumpCeiling else 36.5
        if abs(x-dir*HURT_WIDTH)>(f and f.viewHalfX or 80) or y-HAND<low or y>high then return end
        if seg.hazard or adjacent(segments,seg,-dir) then return end
        local tx=x+dir*STEP_IN
        local floor=seg
        for _=1,4 do
            if atX(floor,tx) then break end
            floor=adjacent(segments,floor,dir)
            if not floor or floor.hazard then return end
        end
        if not atX(floor,tx) then return end
        local ty=floorY(floor,tx)
        if abs(ty-y)>3.5 or ty>high then return end
        local near,far=x-dir*.015,x-dir*(HURT_WIDTH*2)
        local l,r=min(near,far),max(near,far)
        for _,other in segments do
            if other==seg or other==floor then continue end
            -- Reject an overlap, a blocked approach or an obscured landing.
            if crossesBox(other,l,r,y-HAND-.1,y+HURT_HEIGHT*.82) then return end
            if floor.surface and other.surface==floor.surface then continue end
            if crossesBox(other,tx-HURT_WIDTH,tx+HURT_WIDTH,ty+.4,ty+HURT_HEIGHT-.2) then return end
        end
        return floor,tx,ty
    end

    local function edgeClearInput(s,p)
        Hero.cancelInput(s,p,"all")
        p.strikeX,p.strikeY,p.strikeFace=nil,nil,nil
        p.downAt,p.downFloor,p.airDown,p.dropIntent=nil,nil,nil,false
    end

    local function edgeDetach(s,p,e)
        p.ledge,p.edgeRise=nil,nil
        p.edgeReady=s.tick+REGRAB
        -- Remove only the protection granted by this grip.
        if p.invuln<=PROTECT-(s.tick-e.start) then p.invuln=max(0,e.prior-s.tick) end
        if p.action=="ledge" or p.action=="jump" then enter(p,"fall") end
    end

    function Hero.catchEdge(s,p,u,segments,nowByID)
        if not p.code or p.ground or p.vy>=0 or p.ledge or p.edgeRise or p.edgeSpent
            or p.edgeReady and s.tick<p.edgeReady or p.dropTime>0 or p.dropping or p.dropIntent
            or p.fast or p.action~="fall" and p.action~="jump" or edgeBlocked(s,p) then return end
        -- Air combat preserves takeoff facing for reverse attacks. Read the
        -- return stick for this probe only, and turn only on a successful grab.
        local stick=axis(u.x)
        local dir=if abs(stick)>.45 then sign(stick) else p.face
        local toward=stick*dir
        if toward<-.22 or axis(u.y)<-.28 or u.downPressed or p.vx*dir< -20 then return end
        local choice,score=nil,math.huge
        for _,seg in segments do
            local x=if dir>0 then seg.a else seg.b
            local dx=(x-p.x)*dir
            if dx>3.45 or ((p.prevX or p.x)-x)*dir>.15 then continue end
            local y=if dir>0 then seg.c else seg.d
            local dy=y-p.y
            -- Reversing in the first few ticks used to send a hero straight
            -- through the platform before the hands reached the catch band.
            local skim=p.walkedFrom==seg.id and toward>.45 and dx>=-.85 and dx<=.02 and p.frame<=18
            if (dx<=.02 and not skim) or (dy<4 and not skim) or dy<0 or dy>HURT_HEIGHT+.35 then continue end
            if s.ringFrame and s.ringFrame.blastX and abs(x-dir*HURT_WIDTH)>s.ringFrame.blastX then continue end
            local occupied=false
            for _,other in s.players do
                local hold=other.ledge or other.edgeRise
                if other~=p and hold and active(other) and hold.id==seg.id and hold.dir==dir then
                    occupied=true
                    break
                end
            end
            if occupied then continue end
            local d=(dx-HURT_WIDTH)^2+(dy-HAND)^2
            if d>=score or not edgeSeat(segments,seg,dir,x,y,s) then continue end
            if skim and dy<4 then
                -- Same toe allowance as landing. No input lock, no forced
                -- climb. Deeper slips keep falling under normal gravity.
                p.vx=0
                if dy<=.55 and p.coyote>0 then
                    p.x,p.face=x,dir
                    land(p,seg)
                else
                    p.x=x-dir*.06
                end
                return
            end
            score=d
            choice={id=seg.id,dir=dir,x=x,y=y,start=s.tick,prior=s.tick+p.invuln,inward=toward>.45}
        end
        if not choice then return end
        edgeClearInput(s,p)
        leaveFloor(p)
        p.ledge,p.edgeSpent,p.face=choice,true,dir
        p.x,p.y=choice.x-dir*HURT_WIDTH,choice.y-HAND
        p.vx,p.vy,p.launch,p.airFacing=0,0,false,nil
        p.invuln=max(p.invuln,PROTECT)
        enter(p,"ledge")
    end

    -- A short mantle lifts the hands before the feet cross onto the floor.
    -- Every tick retests the landing. Never restore air actions until land().
    local function edgeMantle(s,p,e,segments,seat,tx,ty)
        local dir=e.dir
        local t=(s.tick-e.riseAt+1)/e.duration
        if t<1 then
            local a=clamp((t-.2)/.8,0,1)
            local h=(1-t)^3
            p.x=e.x+dir*((STEP_IN+HURT_WIDTH)*a*a*(3-2*a)-HURT_WIDTH)
            p.y=ty+(e.y-HAND-ty)*h+math.sin(math.pi*t)*(1.55+max(0,e.y-ty))
            return
        end
        p.edgeRise=nil
        p.x=tx
        land(p,seat)
        enter(p,"idle")
        if e.option=="roll" and p.dodgeLag==0 and p.shield>0 then
            local runway=dir*(lip(segments,seat,dir)-tx)-HURT_WIDTH*.5
            p.vx=dir*clamp(4*runway,0,60)
            p.dodgeLag,p.invuln=32,max(p.invuln,11)
            enter(p,"dodge")
            event(s,"dodge",p)
        elseif e.option=="basic" or e.option=="secondary" then
            local key=e.option
            if unavailable(p,spec(p,key),key) or not prime(s,p,key) then return end
            p.standStrike="Ledge"
            local style=if key=="basic" then "quick" else "sweep"
            commit(s,p,{manual=true,x=dir,y=0,aimX=dir,aimY=0},key,style,0,false)
            p.invuln=0
        end
    end

    function Hero.ledgeStep(s,p,u,segments,nowByID)
        local e=p.ledge or p.edgeRise
        if not e then return false end
        local seg=nowByID[e.id]
        local dir=e.dir
        local seat,tx,ty
        if seg and not edgeBlocked(s,p) and not p.ground and not p.launch then
            e.x,e.y=if dir>0 then seg.a else seg.b,if dir>0 then seg.c else seg.d
            seat,tx,ty=edgeSeat(segments,seg,dir,e.x,e.y,s)
        end
        if not seat then
            edgeDetach(s,p,e)
            edgeClearInput(s,p)
            return false
        end
        p.face,p.vx,p.vy=dir,0,0
        if p.edgeRise then
            edgeClearInput(s,p)
            edgeMantle(s,p,e,segments,seat,tx,ty)
            return true
        end
        p.x,p.y=e.x-dir*HURT_WIDTH,e.y-HAND
        local x,y=axis(u.x)*dir,axis(u.y)
        local age=s.tick-e.start
        local jump,guard=p.jumpBuffer>0,p.guardBuffer>0
        local key=if p.heavyBuffer>0 then "secondary" elseif p.attackBuffer>0 then "basic" else nil
        edgeClearInput(s,p)
        if age>=HANG or x<-.42 or y<-.52 or u.downPressed then
            edgeDetach(s,p,e)
            p.vx,p.vy=if x<-.42 then -dir*14 else 0,-8
            return true
        end
        if u.cancelledButton=="all" then return true end
        if jump then
            edgeDetach(s,p,e)
            p.jumpBuffer,p.coyote=1,1
            takeJump(s,p,segments)
            p.vx=dir*16
            enter(p,"jump")
            return true
        end
        local option
        if guard then
            if p.dodgeLag==0 and p.shield>0 then option="roll" end
        elseif key then
            if not unavailable(p,spec(p,key),key) then option=key end
        elseif y>.5 or x>.45 and (not e.inward or age>=5) then option="climb" end
        if x<=.45 then e.inward=nil end
        if not option then return true end
        edgeDetach(s,p,e)
        e.option,e.riseAt,e.duration=option,s.tick,if option=="climb" then 9 else 7
        p.edgeRise=e
        enter(p,"jump")
        edgeMantle(s,p,e,segments,seat,tx,ty)
        return true
    end

    -- A wind-up remains steerable until release. Movement and the upper-body
    -- pose share this direction, including a neutral return to current facing.
    local function steerCharge(p,u)
        if not u.manual then return end
        local x,y=axis(u.aimX or u.x),axis(u.aimY or u.y)
        if p.cooldownsOnly and p.moveKey=="basic" and not p.ground then
            -- Measure the live stick against the facing at takeoff. Turning
            -- with it here would classify every backward input as Reach.
            p.strikeFace=p.airFacing or p.face
        elseif abs(x)>.14 then
            local face=sign(x)
            if p.rushPrimed and p.rushPrimed~=face then stopRush(p) end
            p.face,p.bufferFace,p.strikeFace=face,face,face
            if not p.ground then p.airFacing=face end
        else
            p.bufferFace,p.strikeFace=p.face,p.face
        end
        p.strikeX,p.strikeY=x,y
        p.aimX,p.aimY=normal(x,y,p.face)
        p.chargeManual=true
        p.chargeAim={manual=true,aimX=x,aimY=y}
    end
    function Hero.busy(s,p,u,x,segments)
        -- A released field advances in Hero.world. After normal recovery
        -- the caster can defend, recover, attack or use a different skill.
        if not p.moveKey then return false end
        if p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then
            if u.guard==true or p.specialBuffer>0 and p.recovery then
                cancelMove(s,p)
                enter(p,idle(p))
                return false
            end
            local elapsed=p.frame-1
            local threshold=byCode[p.code].holdDelay or 15
            local fraction=clamp(elapsed/p.limit,0,1)
            p.charge=if elapsed>=threshold then fraction else 0
            if u[p.held]~=true then
                local key,alt=p.moveKey,p.alt
                p.alt=nil
                if key=="basic" and p.bufferedLeftUp then u,p.bufferedLeftUp=p.bufferedLeftUp,nil end
                if key=="secondary" and p.bufferedRightUp then u,p.bufferedRightUp=p.bufferedRightUp,nil end
                steerCharge(p,u)
                -- Original client labels a gesture at .24 s. Only a labeled
                -- release receives the source server's .20 s jitter allowance.
                local charged=u.gesture~="tap" and elapsed>=(if u.gesture=="release" then 12 else threshold)
                if charged then p.charge=fraction end
                if key~="basic" and key~="secondary" then
                    if charged then commit(s,p,u,key,"hold",p.charge,true)
                    else cancelMove(s,p) enter(p,idle(p)) end
                elseif charged and alt then
                    commit(s,p,u,alt,"spell",p.charge,true)
                else
                    local style=if key=="basic" then (charged and "power" or "quick") else (charged and "burst" or "sweep")
                    commit(s,p,u,key,style,charged and p.charge or 0,charged)
                end
                if Hero.mobileSpell(p) then takeJump(s,p,segments) end
            else
                steerCharge(p,u)
                takeJump(s,p,segments)
            end
            return true
        end
        -- Windups differ between successive jabs. Start a queued weapon
        -- inside the old recovery only after contact has finished. The
        -- release clock above still prohibits a hit before its exact time.
        local chain=p.fired and not p.arc and not p.standStrike and not p.rushStrike
            and (p.moveKey=="basic" or p.moveKey=="secondary")
            and (p.attackBuffer>0 or p.heavyBuffer>0) and p.skillBuffer==0
            and p.guardBuffer==0 and p.specialBuffer==0 and p.jumpBuffer==0 and not u.guard
            and (p.nextWeapon or 0)<=s.tick+9 and p.frame>p.wind
        if p.frame<=p.total and not chain then
            if p.jumpBuffer>0 and Hero.mobileSpell(p) then takeJump(s,p,segments) end
            return true
        end
        releaseMove(p)
        enter(p,idle(p))
        return false
    end
    function Hero.input(s,p,u)
        if p.skillBuffer>0 then
            local key=p.queuedKey
            if p.queuedManual then p.face=p.queuedFace or p.face end
            p.skillBuffer=0
            local m=spec(p,key)
            if m and m.mode=="hold" then prime(s,p,key) return end
            if commit(s,p,{manual=p.queuedManual,aimWorldX=p.queuedWorldX,aimWorldY=p.queuedWorldY,aimX=p.queuedX,aimY=p.queuedY},key,"cast",0,false) then
                return
            end
        end
        if (p.heavyBuffer>0 or p.attackBuffer>0) and p.bufferFace and p.chargeManual then
            -- Keep the same facing on the press frame and during the wind-up.
            if p.ground or p.heavyBuffer>0 or not p.cooldownsOnly then p.face=p.bufferFace end
        end
        if p.heavyBuffer>0 then
            p.heavyBuffer=0
            prime(s,p,"secondary")
        elseif p.attackBuffer>0 then
            p.attackBuffer=0
            prime(s,p,"basic")
        end
    end
    function Hero.pace(p,base,ground)
        local scale=base
        if Hero.mobileSpell(p) then scale=1
        elseif p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then scale=if p.charge>0 then .8 else 1
        elseif p.action=="skill" then scale=.68
        elseif p.action=="heavy" then scale=ground and .42 or .84 end
        if p.status.slow then scale*=1-clamp(p.power.slow or .35,0,.85) end
        if p.status.haste then scale*=1+clamp(p.power.haste or .20,0,.5) end
        if p.equipped then scale*=p.equipped.runScale or 1 end
        if p.passiveSpeed then scale*=1+p.passiveSpeed end
        -- Clear Mind grants movement while the resource system is off.
        if p.cooldownsOnly and p.passives and p.passives.AHab then scale*=1.06 end
        if p.form=="E002" then scale*=1.30 end
        if p.status.stealth then scale*=1+clamp(p.cloakPace or 0,0,.45) end
        local profile=Engine.movementProfile(p)
        return scale*(if ground then profile.speed else profile.air)
    end

    -- Damage is expressed in percentage points. A fighter loses a stock only
    -- outside the blast planes. Projectiles and pulses use a detached hit list
    -- so simultaneous releases still trade on the same simulation tick.
    local function canHit(q)
        return active(q) and q.invuln<=0 and not (q.status and q.status.immune)
    end
    local function pointDistance(x,y,p)
        local h=p.y+hurtHeight(p)*(p.gravity or 1)
        return length(x-p.x,y-clamp(y,min(p.y,h),max(p.y,h)))
    end
    -- Ring kits already count volleys, aftershocks, boomerangs, body
    -- strikes and fields. Burning Sky also ticks BEFORE each refresh and
    -- keeps one burn tail. Briar Grasp already counts its bleed in hits.
    local function spellShare(p,m,againstPet)
        if not p.equipped or m.manualRazor or m.mode~="active"
            or (m.damageType~="spell" and m.damageType~="pure") then return 0 end
        local contacts=max(1,m.hits or 1)
        if not againstPet and m.id=="ANrf" and m.status=="burn" then
            contacts+=contacts-1+math.ceil(m.duration/60)
        end
        return (p.equipped.spellPoints or 0)/contacts
    end
    local function versusSummon(p,m,raw)
        if (raw or 0)<=0 then return raw end
        return raw+spellShare(p,m,true)
    end
    local function castBonus(p,m,h)
        if h.pet or h.proc or h.key=="item" or h.key=="itemPet" or h.key=="basic"
            or h.key=="secondary" or h.source==h.target then return 0 end
        local share=spellShare(p,m,false)
        -- Preserve a move's authored conversion when its damage is compressed.
        local scale=if (m.rawDamage or 0)>0 and (m.pct or 0)>0 then m.pct/m.rawDamage else .1
        return share*scale
    end
    local function effect(s,p,q,key,name,ticks,power,tickBonus)
        if not name or name=="none" or not ticks or ticks<=0 then return end
        if name=="stun" and key~="item" and p.code~="UC28" then
            -- Move a long Duel stun into a bounded combo window. An aerial
            -- fighter must retain a chance to get back to a one-way platform.
            ticks=clamp(math.ceil(ticks*.3),12,48)
            if (q.controlUntil or -1)>s.tick then ticks=min(12,ticks) end
            q.controlUntil=s.tick+ticks+36
        end
        q.status=q.status or {}
        q.power=q.power or {}
        q.status[name]=max(q.status[name] or 0,math.ceil(ticks))
        q.power[name]=power or 1
        if name=="burn" or name=="poison" or name=="bleed" then
            q.tickOwner=q.tickOwner or {}
            q.tickOwner[name]=p.slot
            q.tickBonus=q.tickBonus or {}
            q.tickBonus[name]=tickBonus
        end
        local e=signal(s,"status",p,key,q.x,centerY(q),q.slot)
        e.status,e.duration,e.power=name,ticks,power
        if name=="freeze" or name=="stun" or name=="sleep" then
            q.stun=max(q.stun,ticks)
            if q.code then Hero.interrupt(s,q) end
            enter(q,"hit")
            if name=="freeze" then
                q.vx=0
            if q.vy*(q.gravity or 1)>0 then q.vy=0 end
            end
        elseif name=="root" then q.vx=0
        elseif name=="silence" and q.code then
            q.channel=nil
            if q.action=="skill" then
                Hero.interrupt(s,q)
                enter(q,idle(q))
            end
        end
    end
    local function heal(s,p,key,value)
        local gained=min(p.pct,value)
        if gained<=0 then return end
        p.pct-=gained
        signal(s,"heal",p,key,p.x,centerY(p),p.slot).amount=gained
    end
    local function ageStatus(s,p)
        if not p.status then return end
        for name,left in p.status do
            if (name=="burn" or name=="poison" or name=="bleed") and left%60==1 and p.invuln==0 then
                local amount=clamp(p.power[name] or 1,.1,8)+(p.tickBonus and p.tickBonus[name] or 0)
                amount*=damageScale(s,p.tickOwner and p.tickOwner[name],p.slot)
                p.pct+=amount
                local e=event(s,"tick",p,p.slot)
                e.status,e.damage=name,amount
                e.source=p.tickOwner and p.tickOwner[name]
            elseif name=="spring" and left%60==1 then heal(s,p,"item",40/12)
            elseif name=="regen" and left%60==1 then heal(s,p,nil,min(p.power[name] or 1,8)) end
            if left<=1 then p.status[name],p.power[name]=nil,nil else p.status[name]=left-1 end
        end
    end
    function Hero.timers(s,p)
        if p.status and p.status.reveal then p.status.stealth=nil end
        local frozen=p.status and p.status.freeze
        ageStatus(s,p)
        if not p.code then return end
        for key,n in p.cd do if n>0 then p.cd[key]=n-1 end end
        if not frozen then p.mp=min(p.maxMp,p.mp+p.manaRegen*DT) end
        Hero.upkeep(s,p)
    end
    local function hit(s,p,q,key,opts)
        if not canHit(q) then return false end
        local m=spec(p,key)
        if m and (q.status and (q.status.shield or q.status.magic) and m.damageType=="spell") then
            signal(s,"immune",p,key,q.x,centerY(q),q.slot)
            return false
        end
        if not m then return false end
        local amount=opts.damage or m.pct or 0
        if amount<=0 and not (opts.status or m.status) then return false end
        local direction=opts.dir or sign(q.x-p.x)
        if direction==0 then direction=p.face end
        local blocked=q.action=="shield" and q.shield>0 and not opts.unblockable
        local record={
            source=p.slot,target=q.slot,key=key,damage=amount,sun=opts.sun,
            floorMove=opts.floorMove,floorCast=opts.floorCast,
            airStrike=opts.kind=="melee" and p.airStrike or nil,signature=opts.signature or (opts.kind=="melee" and p.airStrike or nil),
            direction=direction,charge=opts.charge or 0,pet=opts.pet,
            kb=opts.kb or m.kb or 36,growth=opts.growth or m.growth or .65,
            angle=opts.angle or m.angle or 36,stop=opts.stop or m.hitstop or 4,
            status=if opts.ignoreStatus then nil else opts.status or m.status,
            duration=opts.duration or m.duration,power=opts.power or m.power,
            blocked=blocked,soft=opts.soft,remote=opts.remote or opts.pet,
            kind=opts.kind or m.kind,raw=opts.raw,field=opts.field,
            ambush=opts.ambush,flame=opts.flame,forcedCrit=opts.forcedCrit,spell=m.damageType=="spell",
            leech=opts.leech,proc=opts.proc,returnShot=opts.returnShot,
        }
        table.insert(s.hits,record)
        return not blocked
    end
    local function statusGuard(p,n)
        return p.status and (p.status[n] or 0)>0
    end
    -- Resolve both requests together so player order cannot decide a grab trade.
    function Hero.grapple(s,inputs)
        local a,b=s.players[1],s.players[2]
        local g=s.grip
        if not g then
            local left,right=a.askGrab==s.tick,b.askGrab==s.tick
            if not left and not right then return end
            if left and right then a.shieldLag,b.shieldLag=12,12 return end
            local p,q=if left then a else b,if left then b else a
            local dx=(q.x-p.x)*p.face
            if not active(p) or not p.ground or not q.ground or not canHit(q) or dx<0 or dx>7
                or abs(q.y-p.y)>3.5 or statusGuard(q,"unstoppable") or q.grabSafe and s.tick<q.grabSafe then
                p.shieldLag=15
                enter(p,"idle")
                return
            end
            for _,v in s.players do
                Hero.interrupt(s,v)
                v.vx,v.attackBuffer,v.guardBuffer,v.jumpBuffer,v.skillBuffer,v.specialBuffer,v.heavyBuffer=0,0,0,0,0,0,0
                enter(v,"idle")
            end
            s.grip={slot=p.slot,start=s.tick,untilTick=s.tick+54,nextHit=s.tick+5,last=q.buttons}
            p.grabbing,q.grabbed=true,true
            signal(s,"pulse",p,"basic",q.x,centerY(q)).radius=4
            return
        end
        local p,q=s.players[g.slot],s.players[3-g.slot]
        local u=inputs[g.slot] or {}
        local function release()
            p.grabbing,q.grabbed,s.grip=nil,nil,nil
            p.attackBuffer,q.attackBuffer=0,0
            p.shieldLag=max(10,p.shieldLag)
            q.grabSafe=s.tick+42
        end
        if not p.ground or not q.ground or not active(p) or not canHit(q) or p.stun>0 or q.stun>0
            or abs(q.x-p.x)>8 or abs(q.y-p.y)>4 or u.cancelledButton=="all" then release() return end
        if q.buttons~=0 and q.buttons~=g.last then g.untilTick-=4 end
        g.last=q.buttons
        if s.tick>=g.untilTick then release() return end
        local x,y=axis(u.x),axis(u.y)
        if s.tick-g.start>=3 and max(abs(x),abs(y))>.55 then
            local vertical=abs(y)>=abs(x)
            local dir=if vertical then p.face else sign(x)
            local angle=if vertical then (if y>0 then 84 else 64) elseif dir==p.face then 31 else 41
            local low=vertical and y<0
            release()
            hit(s,p,q,"basic",{damage=if low then 4 else 6,angle=angle,dir=dir,kb=if low then 32 else 48,
                growth=if low then .26 else .72,kind="throw",unblockable=true,ignoreStatus=true})
        elseif p.attackBuffer==11 and s.tick>=g.nextHit then
            hit(s,p,q,"basic",{damage=1.5,soft=true,unblockable=true,kind="pummel",ignoreStatus=true})
            g.nextHit=s.tick+13
        end
        p.attackBuffer,q.attackBuffer=0,0
    end
    local function mitigation(q,h)
        local b=q.equipped
        if not b then return 0 end
        return b.health+(h.physical and b.armor or 0)
    end
    local function resolveOne(s,h)
        local p,q=s.players[h.source],s.players[h.target]
        local m=spec(p,h.key)
        local amount=h.damage
        if not h.blocked then
            if not h.sky then amount=Hero.modify(s,p,q,h,amount) end
            if amount<=0 and not h.status then return end
        end
        -- Keep the original base rounding while carrying fractional book
        -- shares through long fields. Wards can absorb part or all of a share.
        local share=min(amount,h.tomeShare or 0)
        amount=math.floor((amount-share)*100+.5)/100+share
        local e=signal(s,h.blocked and "block" or "hit",p,h.key,q.x,centerY(q),q.slot)
        e.airStrike=h.airStrike
        e.floorMove=h.floorMove
        if h.floorCast then e.parentId=h.floorCast end
        e.signature=h.signature
        e.sweet=if h.airStrike=="Spike" and not h.blocked and h.angle<0 then true else nil
        e.move=if h.key=="basic" then "attack" elseif h.key=="secondary" then "heavy" else "skill"
        e.charge,e.damage,e.vx,e.vy,e.pet=h.charge,0,0,0,h.pet
        if h.blocked then
            if tryParry(s,p,q,h.remote) then
                e.parry=true
                return
            end
            q.shield=max(0,q.shield-max(1,amount*1.6))
            q.shieldLag,q.shieldDelay=7,45
            q.vx=h.direction*min(16,h.kb*.17)
            q.hitstop=max(q.hitstop,2)
            if not h.remote then p.hitstop=max(p.hitstop,3) end
            if q.shield<=0 then
                q.stun=48
                q.channel=nil
                enter(q,"hit")
                q.shieldDelay=20
                q.parryUntil=nil
                event(s,"shieldBreak",q)
            end
            e.vx=q.vx
            return
        end
        if amount>0 and statusGuard(q,"sleep") then
            q.stun=0
            q.status.sleep,q.power.sleep=nil,nil
        end
        local prior=q.pct
        q.pct+=amount
        if amount>0 and p~=q then q.lastDamage=s.tick end
        e.damage=amount
        local multiplier=h.forcedCrit or h.critical
        if amount>0 and multiplier then
            e.critical=true
            signal(s,"critical",p,h.key,q.x,centerY(q),q.slot).power=multiplier
        end
        local soft=h.soft or statusGuard(q,"freeze")
        if h.pet then
            if (q.petWake or -1)>s.tick then soft=true
            else q.petWake=s.tick+20 end
        end
        if not soft and amount>0 then
            local power=max(0,h.kb+q.pct*h.growth)
            if q.equipped then power*=1-mitigation(q,h) end
            -- Bounded square-root mass scaling preserves high-percent ringouts.
            power/=math.sqrt(Engine.movementProfile(q).mass)
            if not h.pet and h.status~="pull" then power=outwardPower(s,q,h.direction,power,prior) end
            local a=math.rad(h.angle)
            if h.status=="pull" then
                h.direction=sign(p.x-q.x)
                power=min(46,abs(q.x-p.x)*5)
                a=math.rad(15)
            end
            local vx,vy=h.direction*math.cos(a)*power,math.sin(a)*power
            -- 36 steps under Ring gravity (150) and launch drag (5). On a
            -- flat lane the base impulse travels 15 studs. Respect mitigation
            -- and let accumulated percentage increase launch as usual.
            if h.signature=="Totality" and p.code=="Vesp" then
                local factor=power/max(1,h.kb+min(q.pct,60)*h.growth)
                vx,vy=h.direction*(25+5*37/120)*factor,46.25*factor
            end
            vx,vy=launchVelocity(s,q,vx,vy,prior)
            vy*=(q.gravity or 1)
            if not statusGuard(q,"unstoppable") then
                if q.lastLaunchTick~=s.tick or power>(q.lastPower or 0) then
                    leaveFloor(q)
                    q.launch,q.diPending,q.vx,q.vy=true,true,vx,vy
                    q.lastLaunchTick,q.lastPower=s.tick,power
                    q.eclipseLanding=nil
                    if h.signature=="Totality" and p.code=="Vesp" then
                        q.stun=max(q.stun,37)
                        q.eclipseLanding=s.tick+42
                    end
                    if q.code and not h.pet and power>=TUMBLE_POWER then q.floorTumble=true end
                    q.stun=max(q.stun,if h.pet then 6 else clamp(math.floor(7+power*.195),9,66))
                    q.shieldLag=0
                    if q.code then Hero.interrupt(s,q) end
                    enter(q,"hit")
                    q.frame=1
                end
                q.hitstop=max(q.hitstop,h.stop)
                if not h.remote then p.hitstop=max(p.hitstop,h.stop) end
                e.vx,e.vy=vx,vy
            end
        end
        if h.status and h.status~="manaBurn" and h.status~="lifesteal"
            and (not h.field or not h.field.bound) then
            if h.field then h.field.bound=true end
            local ticking=h.status=="burn" or h.status=="poison" or h.status=="bleed"
            local bonus=if ticking and (h.power or 0)>0 then castBonus(p,m,h) else nil
            effect(s,p,q,h.key,h.status,h.duration,h.power,bonus)
        end
        if not h.sky then Hero.onHit(s,p,q,h,amount) end
    end
    function Hero.resolve(s)
        for _,h in s.hits do resolveOne(s,h) end
        s.hits=nil
    end
    -- A horizontal or vertical ray can cross a fighter between two snapshots.
    -- Clip both axes against the swept body at the current stance height.
    local function clip(pos,velocity,lo,hi,a,b)
        if abs(velocity)<1e-8 then
            if pos<lo or pos>hi then return 1,0 end
            return a,b
        end
        local i,j=(lo-pos)/velocity,(hi-pos)/velocity
        return max(a,min(i,j)),min(b,max(i,j))
    end
    local function sweep(x,y,tx,ty,q,width,height,static)
        local a,b=if static then q.x else q.prevX or q.x,if static then q.y else q.prevY or q.y
        local dir=q.gravity or 1
        if not static and q.prevGravity and q.prevGravity~=dir then
            b+=4*(q.prevGravity-dir)
        end
        local dx,dy=tx-x-(q.x-a),ty-y-(q.y-b)
        local w,h=HURT_WIDTH+(width or 0),height or width or 0
        local lo,hi=clip(x-a,dx,-w,w,0,1)
        if lo>hi then return nil end
        lo,hi=clip((y-b)*dir,dy*dir,-h,hurtHeight(q)+h,lo,hi)
        if lo<=hi then return lo end
        return nil
    end
    local function endOfRay(x,y,dx,dy)
        local t=200
        if abs(dx)>.001 then t=min(t,(sign(dx)*(EFFECT_X+3)-x)/dx) end
        if abs(dy)>.001 then t=min(t,((dy>0 and EFFECT_UP+5 or EFFECT_DOWN-3)-y)/dy) end
        return max(.01,t)
    end
    local function groundPoint(segments,x,y,preferBelow)
        local best,chosen,point=math.huge,nil,nil
        for _,seg in segments do
            local px=clamp(x,seg.a,seg.b)
            local py=floorY(seg,px)
            local diff=abs(px-x)*3+abs(py-y)
            if preferBelow and py>y+.5 then diff+=50 end
            if diff<best then best,chosen,point=diff,seg,px end
        end
        if chosen then return point,floorY(chosen,point),chosen.id end
        return x,y,nil
    end

    -- The frame arrays are dense and carry geometry only. All immutable
    -- definitions remain in RingKits, including the original per-hero names.
    local function object(s,p,key,pool,kind,x,y,life,radius)
        local m=spec(p,key)
        s.serial+=1
        local o={id=s.serial,parentId=p.castId,slot=p.slot,key=key,moveId=m.id,kind=kind,theme=m.theme,
            x=x,y=y,vx=0,vy=0,born=s.tick,life=life,radius=radius or m.radius or 0}
        table.insert(pool,o)
        return o
    end
    local function terminal(s,p,o,result)
        local e=signal(s,"stop",p,o.key,o.x,o.y)
        e.id,e.style,e.result,e.charge=o.id,o.style,result,o.charge
        e.parentId=o.parentId
    end
    function Hero.cleanupShot(s,p,o)
        terminal(s,p,o,"cancelled")
    end
    local function fire(s,p,key,x,y,tx,ty,ticks,radius,kind)
        local life=max(1,math.ceil(ticks))
        local o=object(s,p,key,s.shots,kind or "projectile",x,y,life,radius)
        o.targetX,o.targetY=tx,ty
        o.vx,o.vy=(tx-x)*60/life,(ty-y)*60/life
        o.charge,o.style=p.charge,p.moveStyle
        local e=signal(s,"shot",p,key,x,y)
        if kind=="weapon" or kind=="needle" then e.floorMove=p.floorMove end
        e.id,e.style,e.charge,e.radius=o.id,o.style,o.charge,o.radius
        e.vx,e.vy,e.targetX,e.targetY,e.life=o.vx,o.vy,tx,ty,life
        e.duration=life
        if key=="basic" and p.airStrike=="Reach" and Kits.airTuning(p.code,true)[4]~=0 then e.airCurve=true end
        return o
    end
    local function field(s,p,key,x,y,ticks,kind,radius,ground)
        local o=object(s,p,key,s.fields,kind,x,y,ticks,radius)
        o.ground,o.pulse=ground,0
        local e=signal(s,"field",p,key,x,y)
        e.id,e.radius,e.life,e.fieldKind=o.id,o.radius,ticks,kind
        return o
    end
    local function companion(s,p,key,def,x,y,ground,duration,i)
        local o=object(s,p,key,s.pets,"companion",x,y,duration,def.radius or 1.8)
        o.code=def.id or def.code or "echo"
        o.face,o.ground,o.dropTime,o.strike=p.face,ground,0,0
        o.nextHit,o.index,o.airJump=s.tick,i,true
        o.seed=(p.seed+o.id*51)%2147483646+1
        o.speed=def.speed or 32
        o.reach=min(36,(def.reach or 7)+2)
        o.interval=def.interval or 76
        o.low,o.high=def.low or 33,def.high or 46
        o.durability=def.hp or (o.code=="nbal" and 450 or 250)
        o.ranged,o.missileSpeed,o.minFlight=def.ranged,def.missileSpeed,def.minFlight
        o.maxDurability,o.noAttack=o.durability,def.noAttack
        o.armor=def.armor or (Kits.companions[o.code] and Kits.companions[o.code].armor) or 0
        local e=signal(s,"summon",p,key,x,y)
        e.id,e.petCode,e.life,e.index=o.id,o.code,duration,i
        return o
    end
    local function injure(pet,amount,physical)
        if pet.immune or pet.durability<=0 or (not physical and pet.shell) then return end
        if pet.illusion then amount*=2 end
        if physical then
            if pet.boundSpirit and roll(pet,1,100)<=30 then return end
            amount/=1+max(0,(pet.armor or 0)+(pet.horn or 0))*.06
        end
        pet.durability-=amount
    end
    local function woundPets(s,p,x,y,radius,amount)
        for _,pet in s.pets do
            if pet.slot==p.slot or pet.durability<=0 or pet.immune then continue end
            if length(pet.x-x,pet.y+2-y)<=radius+1.6 then injure(pet,amount,false) end
        end
    end
    local function seek(p,q,segments,old,now,s)
        -- Companions run and jump on the same one-way surfaces as their owner.
        -- A transfer between decks uses one controlled mid-air correction.
        carry(p,old,now)
        p.dropTime=max(0,p.dropTime-1)
        if p.dropTime<=0 then p.dropID=nil end
        local dx,dy=q.x-p.x,q.y-p.y
        local d=length(dx,dy)
        if abs(dx)>.05 then p.face=sign(dx) end
        local close=d<=p.reach and abs(dy)<=max(6.1,p.reach*.65)
        local step=if close then 0 else sign(dx)
        if p.ground then
            local deck=now[p.ground]
            local edge=lip(segments,deck,p.face)
            if dy< -8 and abs(dx)<11 and lowerSurface(segments,p) then
                p.dropID,p.dropTime=p.ground,14
                p.ground=nil
                p.vy,p.y=-12,p.y-.65
            elseif (dy>6 and abs(dx)<29) or (not close and (edge-p.x)*p.face<3.5 and (q.x-edge)*p.face>1) then
                p.ground=nil
                p.vy=78
            end
        end
        if not p.ground then
            local gx,gy,gap=landingGoal(segments,p,q.x,q.y)
            step=clamp((gx-p.x-p.vx*abs(p.vx)/440)/5,-1,1)
            if p.airJump and p.vy<=4 and (p.y<gy or gap>9 or p.y<-36) then p.airJump,p.vy=false,69 end
        end
        p.vx=approach(p.vx,step*p.speed,330*DT)
        if p.ground and walk(p,segments,now) then return close end
        local x0,y0=p.x,p.y
        p.x+=p.vx*DT
        p.vy=max(-78,p.vy-GRAVITY*DT)
        p.y+=p.vy*DT
        local floor=crossing(p,x0,y0,segments,old)
        if floor then land(p,floor) end
        return close
    end
    local function advancePet(s,p,q,o,segments,old,now)
        if o.durability<=0 then Hero.fallen(s,p,q,o) return true end
        if o.shell and s.tick>=o.shell then o.shell=nil end
        if o.veiled and (s.tick>=o.veiled or (q.equipped and q.equipped.detect and length(q.x-o.x,q.y-o.y)<=75)) then o.veiled=nil end
        if o.spring and (o.spring-s.tick)%60==0 then
            o.durability=min(o.maxDurability,o.durability+400/12)
            if s.tick>=o.spring then o.spring=nil end
        end
        if o.hexUntil and s.tick<o.hexUntil then
            carry(o,old,now)
            return false
        end
        o.horn=if p.equipped and p.equipped.horn and length(o.x-p.x,o.y-p.y)<=75 then 1 else 0
        if o.beacon and (s.tick-o.born)%60==0 then Gear.beacon(s,p,o) end
        if o.scout then
            o.x,o.y,o.face=p.x,p.y+6*(p.gravity or 1),p.face
            if q.status and length(p.x-q.x,p.y-q.y)<=75 then q.status.stealth=nil end
            return false
        end
        if o.boundSpirit then
            o.mp=min(125,o.mp+.2*DT)
            if length(o.x-p.x,o.y-p.y)>=800/12 then
                o.x,o.y,o.vx,o.vy,o.ground=p.x,p.y,0,0,p.ground
                signal(s,"blink",p,o.key,o.x,o.y).id=o.id
            end
            if o.mp>=50 and s.tick>=o.nextBurn and canHit(q) and (q.mp or 0)>0
                and length(q.x-o.x,q.y-o.y)<=25 and not statusGuard(q,"stealth") then
                local e=signal(s,"beam",p,o.key,o.x,o.y+2,q.slot)
                e.targetX,e.targetY,e.moveId,e.pet,e.parentId=q.x,centerY(q),"AEmb",o.id,o.parentId
                o.veiled=nil
                o.mp-=50
                o.nextBurn=s.tick+300
                if not (q.status and (q.status.shield or q.status.magic)) then
                    hit(s,p,q,o.key,{damage=15,dir=o.face,kb=16,growth=.25,angle=30,
                        pet=o.id,stop=1,status="manaBurn",power=150,kind="spell"})
                end
            end
        end
        if o.sentry then
            carry(o,old,now)
        elseif active(q) and not statusGuard(q,"stealth") then
            seek(o,q,segments,old,now,s)
        else
            seek(o,p,segments,old,now,s)
        end
        if abs(o.x)>EFFECT_X or o.y<EFFECT_DOWN then return true end
        if o.noAttack or s.tick<o.nextHit or not canHit(q) or statusGuard(q,"stealth") then return false end
        if length(q.x-o.x,q.y-o.y)>o.reach or o.ranged and length(q.x-o.x,q.y+2*(q.gravity or 1)-o.y)>36 then return false end
        o.veiled=nil
        o.nextHit=s.tick+o.interval
        o.strike+=1
        local e=signal(s,"strike",p,o.key,o.x,o.y+2,q.slot)
        e.id,e.petCode,e.targetX,e.targetY=o.id,o.code,q.x,centerY(q)
        e.parentId=o.parentId
        if not o.illusion then
            local raw=roll(p,o.low,o.high)
            if o.ranged then
                local distance=length(q.x-o.x,q.y+2*(q.gravity or 1)-o.y)
                local flight=max(o.minFlight or 18,if (o.missileSpeed or 0)>0 then math.ceil(distance*60/o.missileSpeed) else 18)
                local bolt=fire(s,p,o.key,o.x,o.y+2,q.x,centerY(q),flight,.55,"companion")
                bolt.raw,bolt.damage,bolt.pet=raw,raw*.1,o.id
                bolt.parentId,bolt.style=o.parentId,"companion"
                local e=s.events[#s.events]
                e.parentId,e.style,e.pet=o.parentId,"companion",o.id
            else
                hit(s,p,q,o.key,{damage=raw*.1,raw=raw,dir=o.face,kb=13,growth=.23,angle=28,
                    pet=o.id,stop=1,ignoreStatus=true,kind="companion"})
            end
        end
        return false
    end
    -- One cast, multiple moving contact points. Damage is resolved once even
    -- when both jaws or all three shards touch a fighter in the same tick.
    local function skyCast(s,p,key,raw,petRaw,damage,kb,growth,tier,bonus)
        local cfg=Kits.lanes[Kits.air[p.code].glyph]
        local o=object(s,p,key,s.shots,"sky",p.x,centerY(p),cfg[1],cfg[3])
        o.code,o.face,o.charge=p.code,p.face,p.charge
        o.raw,o.petRaw,o.damage,o.kb,o.growth=raw,petRaw,damage,kb,growth
        o.tier,o.ambush,o.air=tier,bonus,"Launcher"
        o.touched={}
    end
    local function skyTick(s,p,q,o)
        local cfg=Kits.lanes[Kits.air[o.code].glyph]
        local ticks=cfg[1]
        local t=(ticks-o.life)/ticks
        for i=1,cfg[4] do
            local x,y=Kits.sky(o.code,t-1/ticks,i)
            local tx,ty=Kits.sky(o.code,t,i)
            x,y=o.x+o.face*x,o.y+y
            tx,ty=o.x+o.face*tx,o.y+ty
            local r=o.radius
            if not o.connected and canHit(q) and not statusGuard(q,"stealth") and sweep(x,y,tx,ty,q,r,r) then
                o.connected=true
                hit(s,p,q,o.key,{damage=o.damage,raw=o.raw,kb=o.kb,growth=o.growth,angle=82,
                    charge=o.charge,dir=o.face,kind=if o.code=="UC28" then "needle" else "weapon",remote=true,
                    forcedCrit=(o.tier or 0)>1 and o.tier or nil,ambush=o.ambush,signature="Launcher"})
            end
            for _,pet in s.pets do
                if pet.slot~=p.slot and not pet.immune and pet.durability>0 and not o.touched[pet.id]
                    and length(tx-pet.x,ty-pet.y-2)<=r+2 then
                    o.touched[pet.id]=true
                    injure(pet,o.petRaw or o.raw,true)
                end
            end
        end
        return o.life<=0
    end

    local function advanceShot(s,p,q,o,segments)
        if o.kind=="sky" then return skyTick(s,p,q,o) end
        if o.kind=="return" then
            local dx,dy=p.x-o.x,centerY(p)-o.y
            local d=length(dx,dy)
            local mag=spec(p,o.key).returnSpeed
            if d<mag*DT+1 then p.returning=nil terminal(s,p,o,"caught") return true end
            local step=min(o.remaining,mag*DT)
            o.vx,o.vy=dx*step*60/d,dy*step*60/d
            o.remaining-=step
        end
        local nx,ny=o.x+o.vx*DT,o.y+o.vy*DT
        if o.bend then
            local age=s.tick-o.born
            local span=age+o.life
            ny+=o.bend*(math.sin(math.pi*age/span)-math.sin(math.pi*(age-1)/span))
        end
        if o.kind=="bloom" then
            o.x,o.y=nx,ny
            if o.life>0 then return false end
            o.x,o.y=o.targetX,o.targetY
            local didHit=Hero.bloom(s,p,q,o)
            terminal(s,p,o,didHit and "hit" or "miss")
            return true
        end
        local f=canHit(q) and not statusGuard(q,"stealth")
            and sweep(o.x,o.y,nx,ny,q,o.width or .25,o.height or .25) or nil
        if f and o.distance then
            local dx,dy=normal(o.vx,o.vy,1)
            local along=(q.x-o.originX)*dx+(centerY(q)-o.originY)*dy
            if along<0 or along>o.distance+.0001 then f=nil end
        end
        if Sky.intercept(s,p,q,o,nx,ny,f) then terminal(s,p,o,"blocked"); return true end
        local barrier=Rules.coverRay(s,p,o.x,o.y,nx,ny,o.width or o.radius or .25,f or 1)
        if barrier then terminal(s,p,o,"blocked"); return true end
        if s.ringFrame and o.kind~="companion" then
            local endT=f or 1
            Rules.ray(s,p,o.x,o.y,o.x+(nx-o.x)*endT,o.y+(ny-o.y)*endT,o.width or o.radius or .25)
        end
        -- Ordinary moving attacks can clip a summon once without silently
        -- redirecting the shot or shielding a fighter standing behind it.
        if (o.kind=="needle" or o.kind=="weapon") and #s.pets>0 then
            local dx,dy=nx-o.x,ny-o.y
            local endT=f or 1
            for _,pet in s.pets do
                if pet.slot==o.slot or pet.immune or pet.durability<=0 or (o.touched and o.touched[pet.id]) then continue end
                local w,h=1.45+(o.width or 0),2.1+(o.height or 0)
                local a,b=clip(o.x-pet.x,dx,-w,w,0,endT)
                a,b=clip(o.y-pet.y-2,dy,-h,h,a,b)
                if a<=b then
                    o.touched=o.touched or {}
                    o.touched[pet.id]=true
                    injure(pet,o.petRaw or o.raw,true)
                end
            end
        end
        if o.lance then
            local t=Hero.floorHit(segments,o.x,o.y,nx,ny)
            local direct=f and (not t or f<=t)
            if direct or t or o.life<=0 then
                local frac=if direct then f else t or 1
                o.x,o.y=o.x+(nx-o.x)*frac,o.y+(ny-o.y)*frac
                local e=signal(s,"vesper",p,o.key,o.x,o.y)
                e.phase,e.index,e.parentId,e.key,e.radius="impact",1,o.parentId,"Hold L",4
                e.originX,e.originY,e.targetX,e.targetY=o.originX,o.originY,o.x,o.y
                if direct or pointDistance(o.x,o.y,q)<=4 then
                    -- Direct plus burst uses one crit check. A near miss earns only the splash.
                    local share=if direct then 1 else 10/31
                    hit(s,p,q,o.key,{damage=o.damage*share,raw=o.raw*share,dir=sign(o.vx),
                        angle=42,kb=o.kb,growth=o.growth,charge=o.charge,kind=o.kind,remote=true})
                end
                terminal(s,p,o,if direct then "hit" else "ground")
                return true
            end
        end
        if o.burst then
            local t=Hero.floorHit(segments,o.x,o.y,nx,ny)
            if t and (not f or t<=f) or (not f and o.life<=0) then
                o.x,o.y=o.x+(nx-o.x)*(t or 1),o.y+(ny-o.y)*(t or 1)
                local e=signal(s,"impact",p,o.key,o.x,o.y)
                e.radius=Kits.air[p.code].tune[3]
                if pointDistance(o.x,o.y,q)<=e.radius then
                    hit(s,p,q,o.key,{damage=o.damage,raw=o.raw,dir=sign(q.x-o.x),angle=48,kb=o.kb,growth=o.growth,charge=o.charge,kind=o.kind,remote=true,ambush=o.ambush,forcedCrit=(o.tier or 0)>1 and o.tier or nil})
                end
                terminal(s,p,o,"ground")
                return true
            end
        end
        local floorT=o.landBurst and Hero.floorHit(segments,o.x,o.y,nx,ny) or nil
        if floorT and (not f or floorT<f) then
            o.x,o.y=o.x+(nx-o.x)*floorT,o.y+(ny-o.y)*floorT
            Hero.impactLegend(s,p,q,o)
            terminal(s,p,o,"ground")
            return true
        end
        if f and not o.pierced then
            if o.fan then
                for _,other in s.shots do
                    if other.fan and other.parentId==o.parentId then other.pierced=true end
                end
            end
            o.x,o.y=o.x+(nx-o.x)*f,o.y+(ny-o.y)*f
            Hero.projectileContact(s,p,q,o)
            if o.kind=="return" then o.pierced=true return false end
            terminal(s,p,o,"hit")
            return true
        end
        o.x,o.y=nx,ny
        if o.life<=0 then
            if o.kind=="return" then p.returning=nil
            elseif o.boomerang then Hero.turn(s,p,o,false) end
            terminal(s,p,o,"miss")
            return true
        end
        return false
    end

    -- These records never leave the authoritative simulation. Only cues do.
    function Hero.sunCue(s,p,c,phase,x,y,radius)
        local e=event(s,"vesper",p)
        e.code,e.key,e.phase,e.index,e.parentId=p.code,c.name,phase,c.index,c.id
        e.x,e.y,e.radius=x,y,radius
        e.originX,e.originY,e.targetX,e.targetY=c.ox,c.oy,c.x,c.y
        e.face=c.face
        return e
    end
    function Hero.sunPhase(s,p,q,c)
        local n,key,m=c.index,c.key,c.move
        local x,y=c.x,c.y
        if key=="secondary" then
            if n==1 then
                Hero.sunCue(s,p,c,"pull",x,y,12)
                if canHit(q) and pointDistance(x,y,q)<=12 and q.action~="shield"
                    and not q.status.unstoppable and not q.ledge and not q.grabbed and not q.grabbing then
                    c.caught=q.stocks
                    c.fromX,c.fromY=q.x,q.y
                    c.dir=if abs(q.x-x)<.001 then c.face else sign(q.x-x)
                    c.toX=x+c.dir*min(abs(q.x-x),1.35)
                    Hero.interrupt(s,q)
                    leaveFloor(q)
                    enter(q,"hit")
                    q.vx,q.vy,q.stun=0,0,max(q.stun,30)
                end
            else
                Hero.sunCue(s,p,c,"blast",x,y,9)
                if c.caught==q.stocks and pointDistance(x,y,q)<=9 then
                    hit(s,p,q,key,{damage=c.damage,raw=c.raw,kb=49,growth=.64,angle=59,
                        charge=1,dir=c.dir,remote=true,kind="weapon",signature="Totality"})
                end
            end
            return
        end
        local radius=m.radius
        if key=="Q" then
            x+=c.face*(if n==1 then -.65 else .65)
        elseif key=="E" and n>1 then
            x+=c.face*({-1.7,1.7,0,-.85,.85})[n-1]
            radius=2
        elseif key=="R" and n==1 then radius=1.6 end
        Hero.sunCue(s,p,c,"impact",x,y,radius)
        if key=="T" then
            for i=-1,1,2 do
                local d=8/math.sqrt(2)
                if sweep(x-d,y-i*d,x+d,y+i*d,q,1.25,1.25,true) then
                    hit(s,p,q,key,{damage=m.pct*.5,remote=true,dir=c.face,stop=3,sun=c})
                end
            end
            return
        end
        if n==1 and (key=="E" or key=="R") then
            if not sweep(c.ox,c.oy,x,y,q,radius,radius,true) then return end
        elseif pointDistance(x,y,q)>radius then return end
        local share=if key=="Q" then .5 elseif key=="E" then (if n==1 then .4 else .12)
            else (if n==1 then .6 else .4)
        local ender=n==#c.ticks
        hit(s,p,q,key,{damage=m.pct*share,soft=not ender,remote=true,stop=3,
            sun=c,dir=c.face,status=if key=="E" and n==1 then "slow" else nil,power=.18,duration=48})
    end
    function Hero.sunStep(s)
        local work=s.vesper
        if not work then return end
        for i=#work,1,-1 do
            local c=work[i]
            local p,q=s.players[c.slot],s.players[3-c.slot]
            if not active(p) or p.stocks~=c.stocks then table.remove(work,i) continue end
            local age=s.tick-c.at
            if c.caught then
                if not canHit(q) or q.stocks~=c.caught or q.status.unstoppable or q.action=="shield" then
                    c.caught=nil
                else
                    local f=clamp((age-14)/30,0,1)
                    leaveFloor(q)
                    q.x,q.y=c.fromX+(c.toX-c.fromX)*f,c.fromY+(c.y-c.fromY)*f
                    q.vx,q.vy=0,0
                    q.stun=max(q.stun,2)
                end
            end
            if age>=c.ticks[c.index+1] then
                c.index+=1
                Hero.sunPhase(s,p,q,c)
                if c.index==#c.ticks then table.remove(work,i) end
            end
        end
    end

    function Hero.world(s,segments,old,now)
        Hero.sunStep(s)
        -- Resolve old objects first. Never advance a projectile, gate or pet
        -- during its birth tick, including on a multi-step server heartbeat.
        for _,pool in {s.shots,s.pets,s.fields} do
            for i=#pool,1,-1 do
                local o=pool[i]
                if o.born==s.tick then continue end
                local p,q=s.players[o.slot],s.players[3-o.slot]
                local ended=not active(p)
                o.life-=1
                if not ended then
                    if pool==s.shots then ended=advanceShot(s,p,q,o,segments)
                    elseif pool==s.pets then ended=advancePet(s,p,q,o,segments,old,now)
                    else
                        if o.ground then carry(o,old,now) end
                        ended=Hero.advanceField(s,p,q,o,segments)
                    end
                end
                if ended or o.life<=0 then
                    if pool~=s.shots then
                        local e=signal(s,"expire",p,o.key,o.x,o.y)
                        e.id,e.objectKind,e.petCode=o.id,o.kind,o.code
                    end
                    table.remove(pool,i)
                end
            end
        end
        for _,p in s.players do
            if not p.code or not active(p) or p.freezeFrame then continue end
            if p.travel then Hero.finishTravel(s,p,s.players[3-p.slot],segments) end
            if p.arc then Hero.arc(s,p,s.players[3-p.slot]) end
            if not p.moveKey or p.fired then continue end
            if p.action~="attack" and p.action~="heavy" and p.action~="skill" then continue end
            if p.frame<p.wind then continue end
            local key=p.moveKey
            local m=spec(p,key)
            if unavailable(p,m,key) then
                cancelMove(s,p)
                enter(p,idle(p))
                continue
            end
            if onFloor(m) then
                p.targetX,p.targetY,p.castGround=pointTarget(segments,p.castOrigin or p,m,p.targetX,p.targetY,p.forward)
                if not p.castGround then
                    signal(s,"denied",p,key).reason="No landing"
                    cancelMove(s,p)
                    enter(p,idle(p))
                    continue
                end
            end
            if p.pinX and p.pinY and not p.airStrike and not p.castGround then
                local dx,dy=p.pinX-p.x,p.pinY-(centerY(p))
                if dx*dx+dy*dy>.0001 then
                    p.aimX,p.aimY=normal(dx,dy,p.face)
                    local distance=min(limit(p,m),length(dx,dy))
                    p.targetX,p.targetY=p.x+p.aimX*distance,centerY(p)+p.aimY*distance
                    if abs(p.aimX)>.03 then p.face=sign(p.aimX) end
                end
            end
            if p.forward and not p.castGround then
                if p.floorReach then
                    p.targetX,p.targetY=p.x+p.aimX*p.floorReach,centerY(p)+p.aimY*p.floorReach
                else p.targetX,p.targetY=p.x+p.face*limit(p,m),centerY(p) end
            end
            p.fired=true
            p.lastCasts[key]=s.tick
            if key=="basic" or key=="secondary" then
                local last=p.weaponDue
                local start=if last and math.ceil(last-1e-7)==s.tick then last else s.tick
                p.weaponDue=start+p.weaponPeriod
                p.nextWeapon=math.ceil(p.weaponDue-1e-7)
            end
            if p.floorMove=="Jab" or p.floorMove=="Jab2" or p.floorMove=="Jab3" then
                -- Allow two relaxed taps, then require a deliberate fourth input.
                -- Measure from the actual weapon period, including haste and slow.
                p.jabLast=p.floorMove
                p.jabUntil=p.nextWeapon+(p.floorMove=="Jab3" and 9 or 24)
            end
            p.cd[key]=castTicks(m)
            if not p.cooldownsOnly and not p.toggle[key] then p.mp=max(0,p.mp-(m.mana or 0)) end
            local q=s.players[3-p.slot]
            if key~="basic" and key~="secondary" then
                local e=signal(s,"cast",p,key,p.x,centerY(p))
                e.duration,e.targetX,e.targetY=p.wind,p.targetX,p.targetY
                p.skillReady=s.tick+45
                p.skillIndex=table.find(KEYS,key) or 0
            end
            if p.airStrike and key=="basic" then
                local ev=signal(s,"signature",p,key,p.x,centerY(p))
                ev.strike,ev.face,ev.reach,ev.ranged,ev.charge=p.airStrike,p.face,p.airReach,ranged(p),p.charge
            end
            if p.standStrike=="Floor" and key=="basic" then
                Floor.sweep(s,p,q,m)
                p.castOrigin=nil
                continue
            end
            if p.code=="UC28" then Hero.silk(s,p,q,key,m,segments)
            else Hero.dispatch(s,p,q,key,m,segments) end
            p.castOrigin=nil
        end
    end

    -- The server equips the primary tome points in weaponBase before the roll.
    -- A scaled hand gets the entire roll once. Only then apply the hold and crit.
    local function basicRoll(p,m)
        local build=p.equipped
        local base=m.baseDamage or byCode[p.code].baseDamage or 0
        local dice=0
        for _=1,m.dice or 0 do dice+=roll(p,1,max(1,m.sides or 1)) end
        local value=(build and build.weaponBase or base)+dice
        if m.key=="secondary" then value*=1.38 end
        local weapon=value*(if p.held then clamp(4*p.charge,1,4) else 1)
        -- Pets retain the legacy unmodified roll, with no second die or proc.
        local scale=m.weight or 1
        if m.manualRazor then scale=1
        elseif p.held then scale=(m.chargeBase or .45)+p.charge*(m.chargeScale or 1.43) end
        return weapon,(base+dice)*scale
    end
    -- One low, two-sided contact for every weapon, including ranged forms.
    -- Use the common hit queue so a shield or invulnerability prevents procs.
    function Floor.sweep(s,p,q,m)
        local raw=basicRoll(p,m)
        local radius=6
        local e=signal(s,"swing",p,"basic",p.x,p.y+2.25*(p.gravity or 1))
        if s.ringFrame then Rules.ray(s,p,p.x-radius,p.y+2.25*(p.gravity or 1),p.x+radius,p.y+2.25*(p.gravity or 1),2.25) end
        e.standStrike,e.radius,e.charge,e.style="Floor",radius,0,"quick"
        e.targetX,e.targetY=p.x+p.face*radius,p.y+2.25*(p.gravity or 1)
        p.basicCount+=1
        p.ambush=nil
        if not sweep(p.x-radius,p.y+2.25*(p.gravity or 1),p.x+radius,p.y+2.25*(p.gravity or 1),q,0,2.25,true) then return end
        p.connected=hit(s,p,q,"basic",{kind="melee",damage=.75*m.pct*raw/max(.001,m.rawDamage),
            raw=raw,angle=30,kb=32,growth=.25,stop=4,ignoreStatus=true})
    end

    local function floorHit(segments,x,y,tx,ty)
        local t=nil
        for _,a in segments do
            local start=y-floorY(a,x)
            local finish=ty-floorY(a,tx)
            if start<-.001 or finish>0 or start-finish<.001 then continue end
            local f=start/(start-finish)
            if f>=0 and f<=1 and (not t or f<t) and atX(a,x+(tx-x)*f) then t=f end
        end
        return t
    end
    Hero.floorHit=floorHit
    local function bloomRay(s,p,q,m,segments)
        local x,y=p.x,centerY(p)
        local dx,dy=p.aimX,p.aimY
        local d=min(endOfRay(x,y,dx,dy),RANGES.bloom)
        local tx,ty=x+dx*d,y+dy*d
        local f=floorHit(segments,x,y,tx,ty)
        local t=active(q) and not statusGuard(q,"stealth") and sweep(x,y,tx,ty,q,0,0,true)
        local detonate=false
        local projection=(q.x-x)*dx+(centerY(q)-y)*dy
        if t and projection>=0 and projection<=d and (not f or t<=f) then
            tx,ty=x+dx*projection,y+dy*projection
            if q.ground and not p.manual and length(q.x-x,q.y-y)<=d then tx,ty=q.x,q.y end
            detonate=true
        elseif f then
            tx,ty=x+(tx-x)*f,y+(ty-y)*f
            detonate=true
        end
        local travel=m.travelStep*max(1,math.ceil(length(tx-x,ty-y)/(m.speed*m.travelStep/60)-.00001))
        local o=fire(s,p,"R",x,y,tx,ty,travel,m.radius,"bloom")
        o.detonate=detonate
        s.events[#s.events].detonate=detonate
    end
    function Hero.bloom(s,p,q,o)
        if not o.detonate then return false end
        local m=spec(p,"R")
        local ev=signal(s,"impact",p,"R",o.x,o.y)
        ev.id,ev.radius,ev.parentId=o.id,m.radius,o.parentId
        woundPets(s,p,o.x,o.y,m.radius,versusSummon(p,m,m.pct*10))
        local distance=pointDistance(o.x,o.y,q)
        if distance>m.radius then return false end
        local weight=clamp((m.radius-distance)/(m.radius-m.fullRadius),0,1)
        local amount=m.pct*(m.minFactor+(1-m.minFactor)*weight)
        local duration=math.floor((m.minStunSeconds+m.stunScaleSeconds*weight)*60+.5)
        local dir=abs(q.x-o.x)<.65 and sign(o.vx) or sign(q.x-o.x)
        if dir==0 then dir=p.face end
        return hit(s,p,q,"R",{damage=amount,raw=amount*10,dir=dir,status="stun",duration=duration,
            remote=true,kb=m.kb*(.4+.6*weight),growth=m.growth*(.5+.5*weight),stop=3})
    end
    local function airPulse(s,p,q,key,raw,petRaw,damage,kb,growth,tier,bonus)
        local back=p.airStrike=="Backstrike"
        local tune=Kits.airTuning(p.code,ranged(p))
        local x,y=p.x+(back and p.aimX*tune[5] or 0),centerY(p)
        local radius=if back then 6 else tune[1]
        local e=signal(s,"pulse",p,key,x,y)
        e.radius,e.style=radius,"burst"
        woundPets(s,p,x,y,radius,petRaw or raw)
        if pointDistance(x,y,q)<=radius and (not back or (q.x-p.x)*p.aimX>=0) then
            hit(s,p,q,key,{damage=damage,raw=raw,dir=sign(q.x-p.x),kb=kb,growth=growth,angle=if back then tune[6] else 35,charge=p.charge,ambush=bonus,signature=p.airStrike,kind="weapon",forcedCrit=(tier or 0)>1 and tier or nil})
        end
    end
    local function silkNeedle(s,p,q,key,m)
        if p.airStrike=="Launcher" then
            local raw,petRaw=basicRoll(p,m)
            skyCast(s,p,key,raw,petRaw,raw/10,m.kb+20*p.charge,m.growth+.32*p.charge)
            return
        end
        if p.airStrike=="Sweep" or p.airStrike=="Backstrike" then
            local raw,petRaw=basicRoll(p,m)
            airPulse(s,p,q,key,raw,petRaw,raw/10,m.kb+20*p.charge,m.growth+.32*p.charge)
            return
        end
        local dx,dy=p.aimX,p.aimY
        local x,y=p.x+dx*1.3,centerY(p)+dy*1.3
        local speed=m.speed
        local width,height=0,0
        if p.moveStyle=="sweep" then width,height=m.width,m.height
        elseif p.moveStyle=="power" then
            width,height=m.powerWidth,m.powerHeight
            speed=(48+12*p.charge)/.3
        elseif p.moveStyle=="burst" then speed=160 end
        if p.floorMove then speed*=Kits.ground[p.code][p.floorMove].speed end
        local reach=min(endOfRay(x,y,dx,dy),limit(p,m)-1.3)
        local o=fire(s,p,key,x,y,x+dx*reach,y+dy*reach,reach*60/speed,m.radius,"needle")
        o.width,o.height=width,height
        o.air,o.burst=p.airStrike,p.airStrike=="Spike"
        if o.air=="Reach" then o.bend=Kits.airTuning(p.code,true)[4]*.1 end
        o.originX,o.originY,o.distance=p.x,centerY(p),reach+1.3
        o.raw,o.petRaw=basicRoll(p,m)
        o.damage=o.raw/10
        o.kb=(m.kb+(p.held and 20*p.charge or 0))*(if p.rushStrike then 1.08 else 1)
        o.growth=m.growth+(p.held and .32*p.charge or 0)
        if p.floorMove then armGroundShot(p,o) end
    end
    local function wave(s,p,q,key,m)
        local x,y=p.x,centerY(p)
        local dx,dy=p.aimX,p.aimY
        local reach=min(endOfRay(x,y,dx,dy),limit(p,m))
        local e=signal(s,"wave",p,key,x,y)
        e.targetX,e.targetY=x+dx*reach,y+dy*reach
        e.radius,e.length=m.radius,reach
        e.endRadius=m.radius+clamp(reach/max(.01,m.fanLength or reach),0,1)*((m.endRadius or m.radius)-m.radius)
        local list={}
        local function test(target,px,py,height)
            local longitudinal=(px-x)*dx+(py-y)*dy
            local lateral=abs((px-x)*dy-(py-y)*dx)
            local width=m.radius+clamp(longitudinal/max(.01,m.fanLength or reach),0,1)*((m.endRadius or m.radius)-m.radius)
            if longitudinal>=0 and longitudinal<=reach and lateral<=width+height then
                table.insert(list,{target=target,d=length(px-x,py-y)})
            end
        end
        if canHit(q) then test(q,q.x,centerY(q),0) end
        for _,pet in s.pets do
            if pet.slot~=p.slot and pet.durability>0 and not pet.immune then test(pet,pet.x,pet.y+2,0) end
        end
        table.sort(list,function(a,b)
            if a.d==b.d then return (a.target.id or 0)<(b.target.id or 0) end
            return a.d<b.d
        end)
        local budget=m.budget or math.huge
        for _,entry in list do
            if budget<=0 then break end
            local target=entry.target
            local raw=min(budget,m.rawDamage or m.pct*10)
            local percent=raw/max(.001,m.rawDamage or 0)*m.pct
            if target==q then hit(s,p,q,key,{damage=percent,raw=raw,remote=true,dir=sign(dx)})
            else injure(target,versusSummon(p,m,raw),false) end
            budget-=raw
        end
    end
    function Hero.silk(s,p,q,key,m,segments)
        if key=="basic" or key=="secondary" then silkNeedle(s,p,q,key,m)
        elseif key=="Q" or key=="E" then
            local x,y,ground=p.targetX,p.targetY,p.castGround
            if key=="Q" then
                -- A confirmed Q replaces this Matron's previous wave without
                -- damage, grave creation, knockouts or score changes.
                for i=#s.pets,1,-1 do
                    local pet=s.pets[i]
                    if pet.slot==p.slot and pet.key==key and pet.moveId==m.id and pet.durability>0 then
                        local e=signal(s,"expire",p,key,pet.x,pet.y)
                        e.id,e.objectKind,e.petCode=pet.id,pet.kind,pet.code
                        table.remove(s.pets,i)
                    end
                end
                local o=field(s,p,key,x,y,m.hatch,"gate",m.radius,ground)
                o.count=roll(p,m.minCount,m.maxCount)
            else
                field(s,p,key,x,y,m.fieldDuration,"ice",m.radius,ground)
            end
        elseif key=="R" then bloomRay(s,p,q,m,segments)
        elseif key=="T" then wave(s,p,q,key,m) end
    end
    local function silkField(s,p,q,o,m,segments)
        if o.kind=="gate" then
            if o.life>0 then return false end
            local ev=signal(s,"hatch",p,o.key,o.x,o.y)
            ev.id,ev.count=o.id,o.count
            for i=1,o.count do
                local x=o.x+6.25*math.cos(2*math.pi*i/o.count)
                local px,py,ground=groundPoint(segments,x,o.y+1.5,true)
                local def=i==1 and m.leader or m.follower
                companion(s,p,o.key,def,px,py,ground,m.duration,i)
            end
            return true
        end
        local age=s.tick-o.born
        if o.pulse>=m.hits or age<m.delay+o.pulse*m.interval then return false end
        o.pulse+=1
        local ev=signal(s,"pulse",p,o.key,o.x,o.y)
        ev.id,ev.radius,ev.pulse=o.id,m.radius,o.pulse
        local count=0
        local reaches=canHit(q) and pointDistance(o.x,o.y,q)<=m.radius
        if reaches then count=1 end
        for _,pet in s.pets do
            if pet.slot~=p.slot and pet.durability>0 and not pet.immune and length(pet.x-o.x,pet.y+2-o.y)<=m.radius+1.6 then count+=1 end
        end
        local portion=min(1,m.budget/(max(1,count)*m.rawDamage))
        woundPets(s,p,o.x,o.y,m.radius,versusSummon(p,m,m.rawDamage*portion))
        if reaches then
            hit(s,p,q,o.key,{damage=m.pct*portion,raw=m.rawDamage*portion,remote=true,
                field=o,soft=true,status="freeze",duration=m.duration})
        end
        return false
    end

    -- Innates are looked up once by their source ID. A displayed innate never
    -- stacks with the same trait learned in a hidden source slot.
    local function trait(p,id)
        local i=p.passives and p.passives[id]
        return i and byCode[p.code].passives[i] or nil
    end
    local function potency(p,name)
        return statusGuard(p,name) and (p.power[name] or 0) or 0
    end
    local function procs(p,prob)
        return prob and prob>0 and roll(p,1,10000)<=prob*10000
    end
    function Hero.passives(p)
        local k=byCode[p.code]
        p.passives={}
        p.graves={}
        p.armor,p.passiveSpeed,p.bonusAttack,p.passiveHaste=0,0,0,0
        p.haste,p.hidden=0,false
        for i,m in k.passives or {} do
            if p.passives[m.id] then continue end
            p.passives[m.id]=i
            if m.status=="armor" then p.armor+=m.power
            elseif m.status=="power" and (not m.rangedOnly or k.ranged) then p.bonusAttack+=m.power
            elseif m.status=="haste" then
                p.passiveSpeed+=m.power or 0
                p.passiveHaste+=m.haste or 0
            elseif m.status=="manaRegen" then p.manaRegen+=m.power end
        end
        if k.extraSkills and k.extraSkills[1] then p.cd.extra1=0 end
        for _,key in KEYS do
            local m=spec(p,key)
            if m and m.mode=="toggle" and m.enabled then p.toggle[key]=true end
        end
    end
    function Hero.rescue(s,p)
        local m=trait(p,"AOre")
        if p.noRevive or not m or (p.once.AOre or 0)>s.tick then return false end
        -- Second Dawn is a non-scoring revive. Keep the stock and the cooldown
        -- through the fresh-state copy. The passive also catches an unassisted fall.
        p.once.AOre=s.tick+m.cd
        Hero.clear(s,p)
        p.respawn,p.vx,p.vy,p.stun,p.hitstop,p.invuln=m.duration,0,0,0,0,0
        p.ground=nil
        enter(p,"respawn")
        local ev=signal(s,"revive",p,m.key)
        ev.duration,ev.moveId=m.duration,m.id
        return true
    end
    function Hero.hasGrave(p,m)
        for _,g in p.graves or {} do if not m.ownGraves or g.slot==p.slot then return true end end
        return false
    end
    function Hero.fallen(s,p,q,o)
        if o.illusion or o.scout then return end
        if o.boundSpirit and active(p) then
            -- Share the fate of the Glass Double using a punishable launch.
            -- KO is still determined exclusively at the ring boundary.
            p.pct+=30
            leaveFloor(p)
        p.stun,p.vx,p.vy,p.launch=33,sign(p.x-q.x)*68,53*(p.gravity or 1),true
            Hero.interrupt(s,p)
            enter(p,"hit")
        end
        for _,who in s.players do
            if not who.graves then continue end
            if #who.graves>=18 then table.remove(who.graves,1) end
            table.insert(who.graves,{x=o.x,y=o.y,slot=o.slot,code=o.code,untilTick=s.tick+1800})
        end
    end
    function Hero.upkeep(s,p)
        while p.graves[1] and p.graves[1].untilTick<=s.tick do table.remove(p.graves,1) end
        local q=s.players[3-p.slot]
        local detect=trait(q,"Ault")
        if detect and length(p.x-q.x,p.y-q.y)<=max(detect.radius,75) then p.status.stealth=nil end
        p.hidden=statusGuard(p,"stealth")
        p.haste=p.passiveHaste+potency(p,"attackHaste")-potency(p,"attackSlow")
        if p.equipped then p.haste+=p.equipped.haste or 0 end
        Gear.upkeep(s,p,q)
        if p.form and not p.status.form then
            if p.form=="E002" then p.mp/=5 end
            p.form,p.formBonus,p.formRange=nil,nil,nil
        end
        local revive=trait(p,"AOre")
        if revive and revive.key~="innate" and p.once.AOre then p.cd[revive.key]=max(0,p.once.AOre-s.tick) end
        if s.tick%60==0 then
            local aura=trait(p,"AUau")
            if aura and aura.regen then heal(s,p,aura.key,aura.regen) end
            if p.status.frenzy then p.pct+=p.power.frenzy end
            for key,enabled in p.toggle do
                local m=spec(p,key)
                if enabled and m.id=="AEim" then
                    if not p.cooldownsOnly then
                        if p.mp<m.drain then p.toggle[key]=nil continue end
                        p.mp-=m.drain
                    end
                    local e=signal(s,"pulse",p,key,p.x,centerY(p))
                    e.radius=m.radius
                    if pointDistance(p.x,centerY(p),q)<=m.radius then
                        hit(s,p,q,key,{damage=m.pct,soft=true,remote=true,ignoreStatus=true})
                    end
                    woundPets(s,p,p.x,centerY(p),m.radius,m.rawDamage)
                end
            end
        end
    end
    local function weaponHit(m,h)
        return not h.pet and (m.key=="basic" or m.key=="secondary" or m.manualRazor)
    end
    -- Rank-three Razor Edge is innate while in wolf form.
    local wolfCritical=table.freeze({chance=.15,power=4})
    function Hero.modify(s,p,q,h,damage)
        local m=spec(p,h.key)
        local physical=weaponHit(m,h)
        h.physical=physical or (h.pet and h.kind~="spell")
        if physical then
            local evasion=trait(q,"ACev") or trait(q,"AEev")
            -- Roll one dodge using the strongest passive plus purchased AGI.
            -- Blind is an independent accuracy check, never a defender dodge.
            local defense=q.equipped or {}
            local chance=max(evasion and evasion.chance or 0,defense.evasion or 0)+(defense.agiChance or 0)
            local dodged=procs(q,min(1,chance)*(if s.opponent==q.slot then .70 else 1))
            if dodged or procs(p,potency(p,"blind")) then
                if dodged then signal(s,"evade",p,h.key,q.x,centerY(q),q.slot).dodge=true end
                h.status=nil
                return 0
            end
            local crit=if p.form=="E002" then wolfCritical else trait(p,"AOcr") or trait(p,"ACct")
            -- Manual Razor resolves only its held tier, even on a tier-one release.
            local chance=(crit and crit.chance or 0)+(p.equipped and p.equipped.agiChance or 0)
            if not (m.manualRazor and h.key~="secondary") then
                local extra=if s.opponent==q.slot then .10 else 0
                local result=if chance+extra>0 then roll(p,1,10000) else math.huge
                if result<=chance*10000 then
                    h.critical=clamp(crit and crit.power or 2,2,4)
                    damage*=h.critical
                elseif result<=(chance+extra)*10000 then
                    h.extraDouble=true
                end
            end
            local bash=trait(p,"ACbh") or trait(p,"ANbh")
            if h.kind~="pummel" and bash and procs(p,bash.chance) then
                h.status,h.duration="stun",bash.duration
                damage+=bash.bonusPct
            end
            damage=(damage+(h.ambush or 0)+(p.formBonus or 0))*
                (1+(p.bonusAttack or 0)+potency(p,"power")+potency(p,"inspire"))*
                (1-clamp(potency(p,"weaken"),0,.85))
            for key,enabled in p.toggle do
                local a=spec(p,key)
                if enabled and a.procMana and (p.cooldownsOnly or p.mp>=a.procMana) then
                    if not p.cooldownsOnly then p.mp-=a.procMana end
                    damage+=a.bonusPct
                    if a.id=="AHca" and not (q.status and (q.status.shield or q.status.magic)) then
                        effect(s,p,q,key,"slow",a.duration,a.power)
                        effect(s,p,q,key,"attackSlow",a.duration,a.power)
                    end
                end
            end
        end
        if h.status=="manaBurn" then
            local removed=if p.cooldownsOnly or q.cooldownsOnly then h.power or 0 else min(q.mp or 0,h.power or 0)
            if not (p.cooldownsOnly or q.cooldownsOnly) and q.mp then q.mp-=removed end
            damage=removed/10
        end
        -- Apply once after mana burn establishes damage and before wards.
        -- Never boost a pet, item, weapon proc or an active toggle.
        if not physical and damage>0 then
            h.tomeShare=castBonus(p,m,h)
            damage+=h.tomeShare
        end
        -- Percentage weapon gear applies once to the finished offensive hit,
        -- including the critical roll and on-hit additions, before any ward.
        if physical and damage>0 then damage*=1+potency(p,"warCry") end
        damage*=damageScale(s,p.slot,q.slot)
        if s.opponent==q.slot and p~=q and damage>0 then
            if h.extraDouble or (not physical and not h.forcedCrit and procs(p,.10)) then damage*=2 end
        end
        if q.status and q.status.ward and damage>0 then
            local absorbed=min(damage,q.power.ward)
            damage-=absorbed
            q.power.ward-=absorbed
            if q.power.ward<=0 then q.status.ward=nil end
        end
        if physical or h.pet and h.kind~="spell" then
            local armor=(q.armor or 0)+potency(q,"armor")
            if q.equipped and q.equipped.horn then armor+=1 end
            armor+=q.equipped and q.equipped.purchasedArmor or 0
            if s.opponent==q.slot then armor*=.70 end
            damage/=1+max(0,armor)*.08
        end
        return max(0,damage)
    end
    function Hero.onHit(s,p,q,h,damage)
        if p.code=="Vesp" and damage>0 and not h.pet then
            if h.key=="basic" and h.charge==0 then
                effect(s,p,q,h.key,"slow",15,.08)
            elseif (h.key=="secondary" and h.charge==0) or h.key=="T" then
                q.status.stealth=nil
                effect(s,p,q,h.key,"reveal",if h.key=="T" then 75 else 48,1)
            end
            local c=h.sun
            if c then
                c.contacts=(c.contacts or 0)+1
                if h.key=="Q" then
                    effect(s,p,q,h.key,"stun",45,1)
                    if c.contacts==2 and (p.power.ward or 0)<1.2 then
                        effect(s,p,p,h.key,"ward",90,1.2)
                    end
                elseif h.key=="T" and c.contacts==2 then
                    effect(s,p,p,h.key,"haste",45,.12)
                elseif h.key=="R" and c.index==1 and not q.status.unstoppable then
                    q.vx=clamp((c.x-q.x)*10,-15,15)
                end
            end
        end
        local m=spec(p,h.key)
        if m.attackSlow and not h.pet then effect(s,p,q,h.key,"attackSlow",m.duration,m.attackSlow) end
        if m.weaken and m.weaken>0 then effect(s,p,q,h.key,"weaken",m.duration,m.weaken) end
        if damage<=0 then return end
        if weaponHit(m,h) then Gear.contact(s,p,q,h,damage) end
        if m.variant=="SoulLance" then heal(s,p,h.key,min(m.maxHeal,damage*m.power)) end
        if weaponHit(m,h) and h.kind=="melee" then
            local vamp=trait(p,"AUav")
            if vamp then heal(s,p,vamp.key,damage*vamp.power) end
            local thorns=trait(q,"AEah")
            if thorns then
                local amount=damage*thorns.power*damageScale(s,q.slot,p.slot)
                p.pct+=amount
                signal(s,"reflect",q,thorns.key,p.x,centerY(p),p.slot).damage=amount
            end
            if statusGuard(q,"frostArmor") then effect(s,q,p,q.frostKey,"slow",q.chill,.5) end
        end
        if m.id=="AEer" and not m.legendary then effect(s,p,q,h.key,"bleed",max(1,m.hits-1)*60,m.dotPct,castBonus(p,m,h)) end
    end

    local function weaponReach(p)
        return p.formRange and p.formRange+2 or byCode[p.code].duelRange
    end
    local function launch(s,p,key,m,x,y,dx,dy,speed,reach,kind,spread)
        dx,dy=normal(dx,dy,p.face)
        local offset=if kind=="weapon" then 1.3 else 0
        local cap=limit(p,m)
        if kind=="weapon" and p.airStrike then cap=min(cap,reach) end
        local extent=min(endOfRay(x,y,dx,dy),max(.01,cap-offset))
        local o=fire(s,p,key,x,y,x+dx*extent,y+dy*extent,extent*60/max(1,speed),m.radius,kind)
        o.width,o.height=spread or .35,spread or .35
        o.originX,o.originY,o.distance=x-dx*offset,y-dy*offset,extent+offset
        o.damage,o.kb,o.growth=m.pct,m.kb,m.growth
        o.raw,o.angle=m.rawDamage,m.angle
        return o
    end
    local function manualTier(s,p,key,m)
        local k=byCode[p.code]
        local tier=clamp(math.floor(p.charge*(m.tiers or 4)+.00001),1,m.tiers or 4)
        -- Roll the equipped weapon once. Tier multiplies the whole strike.
        -- Keep the authored Razor Edge percentage conversion below.
        local rollBase=(p.equipped and p.equipped.weaponBase) or k.baseDamage
        for _=1,k.dice do rollBase+=roll(p,1,k.sides) end
        local raw=rollBase*tier
        return raw,raw/10,tier
    end
    local function bladeRange(p,arc,x,y,h)
        local dx,dy=x-p.x,y-centerY(p)
        local dir=p.gravity or 1
        if arc.floorMove then
            local reach=arc.reach
            local front=dx*arc.face
            local width=.43*h
            -- Three advancing beats, one shared arc id. A hit or block closes
            -- the entire flurry. Every summon may also be contacted only once.
            if arc.floorMove=="Rapid" then
                local age=4-arc.life
                if age%2~=0 then return false end
                reach*=.8+.05*age
            end
            if arc.lane=="U" then
                -- Overhead fan catches a jumper directly above the hilt.
                local high=dy*dir+h
                return high>=1 and dy*dir-h<=reach and front>=-width-.65
                    and front<=min(.60*reach,3.1+high*.20)+width
            elseif arc.lane=="D" then
                -- Sweep the shins and catch a nearby lower platform.
                return front>=-width*.25 and front<=reach and dy*dir-h<=-1.1 and dy*dir+h>=-4.2
            end
            -- The advancing weapon tip has no damaging wake behind the hand.
            return front>=0 and front<=reach and abs(dy-front*arc.dy)<=h+arc.radius*.55
        end
        if arc.airStrike=="Launcher" or arc.airStrike=="Spike" then
            -- Each cone opens slightly toward the facing side. It also
            -- covers a target directly above or below the weapon hand.
            local depth=if arc.airStrike=="Launcher" then dy*dir else -dy*dir
            local offset=abs(dx-.16*arc.face*depth)
            return depth>=1.25 and depth<=arc.reach+.35*h
                and offset<=min(.50*arc.reach+.4*h,1.85+.38*depth+.25*h)*(arc.cone or 1)
        end
        if arc.airStrike=="Sweep" and arc.key=="basic" then return dx*dx+dy*dy<=(arc.reach+.45*h)^2 end
        local along=dx*arc.dx+dy*arc.dy
        local separation=abs(dx*arc.dy-dy*arc.dx)
        return along>=0 and along<=arc.reach and separation<=arc.radius+h and
            dx*dx+dy*dy<=arc.reach^2+(h*.7)^2
    end
    function Hero.arc(s,p,q)
        local a=p.arc
        if not a then return end
        a.life-=1
        local half=hurtHeight(q)*.5
        if s.ringFrame then
            Rules.strike(s,p,function(z,r)
                return bladeRange(p,a,z.x,z.y,r)
            end)
        end
        local strike=canHit(q) and bladeRange(p,a,q.x,q.y+half*(q.gravity or 1),half)
        if strike then
            local angle=a.counter
            if a.airStrike=="Launcher" then
                angle=a.rise or 73
            elseif a.airStrike=="Spike" and not q.ground and s.tick-a.opened<2
                and (p.y-q.y)*(p.gravity or 1)>=3.75 and (p.y-q.y)*(p.gravity or 1)<=a.reach*.92 and abs(q.x-p.x)<=2.35 then
                angle=-(a.spike or 73)
            end
            local connected=hit(s,p,q,a.key,{damage=a.damage,raw=a.raw,dir=if a.airStrike=="Sweep" and a.key=="basic" then sign(q.x-p.x) else a.face or p.face,angle=angle,kb=a.kb,forcedCrit=(a.tier or 0)>1 and a.tier or nil,
                growth=a.growth,charge=a.charge,kind="melee",floorMove=a.floorMove,ambush=a.ambush,stop=a.stop,ignoreStatus=true})
            p.connected=true
            if connected then p.combo,p.chainUntil=a.beat,s.tick+84 end
        end
        for _,pet in s.pets do
            if pet.slot==p.slot or pet.immune or pet.durability<=0 or pet.lastArc==a.id then continue end
            if bladeRange(p,a,pet.x,pet.y+2,2) then
                injure(pet,a.petRaw or a.raw,true)
                pet.lastArc=a.id
            end
        end
        if strike or a.life<=0 then
            local span=({HC10=7.2,HC24=8,Udre=6.5,HC22=5.7})[p.code]
            if a.airStrike=="Spike" and not strike then
                -- Four simulation ticks on the weapon only. No extra action lock.
                p.nextWeapon=max(s.tick,p.nextWeapon or 0)+4
            end
            if not a.airStrike and a.lane~="U" and span and a.charge>=.22 and p.ground and a.key=="basic" then
                local x=p.x+p.face*min(4.8,a.reach*.66)
                local radius=span*(.62+.38*a.charge)
                local e=signal(s,"impact",p,a.key,x,p.y)
                e.radius,e.art=radius,"GroundCut"
                if not strike and (q.x-p.x)*p.face>0 and abs(q.y-p.y)<2.7 and pointDistance(x,p.y,q)<=radius then
                    hit(s,p,q,a.key,{damage=(19+28*a.charge)/10,dir=p.face,kb=26,growth=.5,angle=20})
                end
            end
            p.arc=nil
        end
    end
    function Hero.weapon(s,p,q,key,m)
        local raw,amount,tier,petRaw
        if m.manualRazor and key~="secondary" then
            raw,amount,tier=manualTier(s,p,key,m)
        else
            raw,petRaw=basicRoll(p,m)
            -- Keep the kit's tap conversion for the entire charge curve.
            local base=if key=="secondary" then byCode[p.code].basic else m
            amount=base.pct*raw/max(.001,base.rawDamage)
        end
        local rapid=not p.held and not ranged(p)
        local beat=if rapid and (p.chainUntil or -1)>=s.tick then (p.combo or 0)%3+1 else 1
        local charge=p.charge
        if beat==3 then
            raw*=1.15
            amount*=1.15
            if petRaw then petRaw*=1.15 end
        end
        local kb=m.kb+charge*(if ranged(p) then 18 else 28)+(beat==3 and 8 or 0)
        local growth=m.growth+charge*.33+(beat==3 and .12 or 0)
        local profile=if key=="basic" or key=="secondary" then Engine.weaponProfile(p) else nil
        if profile then kb*=profile.kb;growth*=profile.kb end
        local bonus=p.ambush
        p.ambush=nil
        p.basicCount+=1
        if ranged(p) then
            local dx,dy=p.aimX,p.aimY
            local launchX,launchY=p.x+dx*1.3,centerY(p)+dy*1.3
            local speed=(m.speed>0 and m.speed or 155)*(if profile then profile.speed else 1)
            local air=p.airStrike
            local mage=byCode[p.code].form=="staff" or p.code=="HC33"
            local tune=Kits.airTuning(p.code,ranged(p))
            if air=="Launcher" and mage then
                skyCast(s,p,key,raw,petRaw,amount,kb,growth,tier,bonus)
                return
            end
            if air then speed*=tune[7]*.01 end
            if p.floorMove then speed*=Kits.ground[p.code][p.floorMove].speed end
            if mage and (air=="Sweep" or air=="Backstrike") then
                airPulse(s,p,q,key,raw,petRaw,amount,kb,growth,tier,bonus)
                return
            end
            if air=="Spike" and not mage and not p.recoiled and not p.ground then
                p.recoiled=true
                local dir=p.gravity or 1
                p.vy=dir*min(82,p.vy*dir+tune[3])
            end
            local fan=air=="Sweep" or (air=="Launcher" and not mage)
            local n=if fan then 1 else 0
            for i=-n,n do
                local theta=if fan then i*math.rad(if air=="Launcher" then tune[2] else tune[1]) else 0
                local ax,ay=dx*math.cos(theta)-dy*math.sin(theta),dy*math.cos(theta)+dx*math.sin(theta)
                local reach=if air=="Sweep" then 18 elseif air=="Backstrike" then tune[5] else weaponReach(p)
                local o=launch(s,p,key,m,launchX,launchY,ax,ay,speed,reach,"weapon",p.held and .7 or .18)
                if p.code=="Vesp" then
                    o.width,o.height=m.radius,m.radius
                    if key=="basic" and charge>=.99999 then
                        o.width,o.height,o.lance=1.3,1.3,true
                    end
                end
                o.damage,o.raw,o.kb,o.growth=amount,raw,kb,growth
                o.tier,o.ambush,o.petRaw=tier,bonus,petRaw
                if p.rushStrike then o.kb*=1.08 end
                o.air,o.fan,o.burst=air,fan,mage and air=="Spike"
                if p.floorMove then armGroundShot(p,o) end
                if air=="Reach" then o.bend=tune[4]*.1 end
            end
        else
            local stop=if p.held then 6 elseif profile then math.clamp(math.round(4*profile.kb),3,5) else 4
            s.serial+=1
            p.arc={key=key,id=s.serial,dx=p.aimX,dy=p.aimY,reach=weaponReach(p),
                airStrike=p.airStrike,face=if p.airStrike=="Backstrike" then -p.face elseif p.airStrike then p.face else nil,opened=s.tick,
                radius=if m.manualRazor then 3.8 else m.radius*(if profile then profile.radius else 1),life=max(1,if profile then profile.active else m.active),damage=amount,
                raw=raw,petRaw=petRaw,kb=kb,growth=growth,charge=charge,tier=tier,beat=beat,ambush=bonus,stop=stop}
            if p.rushStrike then
                p.arc.face,p.arc.kb=p.rushDir,p.arc.kb*1.08
            end
            if p.airStrike then
                p.arc.reach=p.airReach
                if key=="basic" then
                    local tune=Kits.airTuning(p.code,ranged(p))
                    p.arc.cone=tune[3]/100
                    p.arc.rise,p.arc.spike=tune[2],tune[4]
                    if p.airStrike=="Backstrike" then p.arc.counter=tune[6] p.arc.kb*=tune[7]/100 end
                end
            end
            if p.floorMove then
                local a,t=p.arc,Kits.ground[p.code][p.floorMove]
                a.floorMove,a.lane,a.counter=p.floorMove,t.axis,t.angle
                a.face,a.reach,a.kb=p.face,p.floorReach or a.reach*t.reach,a.kb*t.push
                a.growth*=t.growth
                if p.floorMove=="Rapid" then a.life=5 end
            end
            local e=signal(s,"swing",p,key,p.x,centerY(p))
            e.airStrike=p.airStrike
            e.floorMove=p.floorMove
            e.targetX,e.targetY=p.x+p.aimX*p.arc.reach,centerY(p)+p.aimY*p.arc.reach
            e.radius,e.tier,e.charge,e.style,e.beat=p.arc.radius,tier,charge,p.moveStyle,beat
            Hero.arc(s,p,q)
        end
    end
    function Hero.projectileContact(s,p,q,o)
        local m=spec(p,o.key)
        if o.kind=="companion" then
            hit(s,p,q,o.key,{damage=o.damage,raw=o.raw,dir=sign(o.vx),kb=13,growth=.23,
                angle=26,pet=o.pet,stop=1,ignoreStatus=true,kind="companion"})
        elseif o.kind=="return" then
            hit(s,p,q,o.key,{damage=m.returnPct,dir=sign(o.vx),remote=true,
                kb=28,ignoreStatus=true,returnShot=true})
            local e=signal(s,"pulse",p,o.key,o.x,o.y)
            e.radius,e.id,e.parentId,e.style=m.returnRadius,o.id,o.parentId,"return"
        elseif m.legendary then Hero.impactLegend(s,p,q,o)
        else
            hit(s,p,q,o.key,{damage=o.damage,raw=o.raw,kb=o.kb,growth=o.growth,forcedCrit=(o.tier or 0)>1 and o.tier or nil,
                charge=o.charge,dir=sign(o.vx),remote=true,kind=o.kind,
                angle=if o.air=="Launcher" then 82 elseif o.air=="Spike" then (if q.ground then 42 else -64) elseif o.air=="Backstrike" then Kits.airTuning(p.code,true)[6] else o.floorAngle,signature=o.air,floorMove=o.floorMove,floorCast=o.floorMove and o.parentId,
                ambush=o.ambush,ignoreStatus=m.manualRazor or false})
        end
    end

    local function eruption(s,p,q,key,x,y,amount,radius,phase,control,index,id,parentId)
        local m=spec(p,key)
        local ev=signal(s,phase,p,key,x,y)
        ev.radius,ev.pulse,ev.id=radius,index,id
        ev.index,ev.parentId=index,parentId or p.castId
        woundPets(s,p,x,y,radius,versusSummon(p,m,amount*10))
        local distance=pointDistance(x,y,q)
        if distance>radius then return end
        local weight=1-.42*clamp((distance-3)/max(.5,radius-3),0,1)
        local launchUp=control=="launch" or control=="lift"
        local direction=abs(q.x-x)<1.2 and p.face or sign(q.x-x)
        hit(s,p,q,key,{damage=amount*weight,remote=true,dir=direction,
            ignoreStatus=phase=="pulse",kb=m.kb*(phase=="pulse" and .74 or 1),
            angle=if launchUp then 70 elseif control=="low" then 24 else m.angle})
    end
    local function legendImpact(s,p,q,key,x,y,id,parentId)
        local m=spec(p,key)
        local art=m.variant
        local control=if art=="Sunbreaker" then "launch" elseif art=="FaultLine" then "lift"
            elseif art=="FlareLance" or art=="Stampede" then "low" else nil
        eruption(s,p,q,key,x,y,m.pct,m.impactRadius or m.radius,"impact",control,1,id,parentId)
        for i,after in m.aftershocks or {} do
            local o=object(s,p,key,s.fields,"aftershock",x,y,after.delay,after.radius)
            o.index,o.parentId=i,parentId or p.castId
        end
    end
    function Hero.turn(s,p,o,contact)
        local m=spec(p,o.key)
        local delay=if contact then m.returnDelay else m.missDelay
        object(s,p,o.key,s.fields,"turn",o.x,o.y,delay,m.returnRadius).parentId=o.parentId
        p.returning=true
    end
    function Hero.impactLegend(s,p,q,o)
        legendImpact(s,p,q,o.key,o.x,o.y,o.id,o.parentId)
        if o.boomerang then Hero.turn(s,p,o,true) end
    end
    local function launchLegend(s,p,key,m,x,y,dx,dy)
        if m.variant=="FaultLine" then
            dx,dy=p.face,0
            y=p.y+.68*(p.gravity or 1)
        end
        local spread=if m.variant=="EclipseWheel" or m.variant=="MoonHunt" or m.variant=="PetalStorm" then 1.65 else .55
        local o=launch(s,p,key,m,x,y,dx,dy,max(45,m.speed),m.reach,"legend",spread)
        o.height=.45
        o.boomerang=m.boomerang
        if o.boomerang then p.returning=true end
        o.landBurst=m.variant~="FaultLine" and dy<-.01
        return o
    end
    function Hero.legendField(s,p,q,o,m)
        if o.kind=="aftershock" then
            if o.life<=0 then
                local a=m.aftershocks[o.index]
                eruption(s,p,q,o.key,o.x,o.y,a.pct,a.radius,"pulse",a.control,o.index,o.id,o.parentId)
                return true
            end
        elseif o.kind=="turn" then
            if o.life<=0 then
                local dx,dy=normal(p.x-o.x,centerY(p)-o.y,p.face)
                local d=min(RANGES.default,length(p.x-o.x,centerY(p)-o.y))
                local t=max(1,math.ceil(d*60/m.returnSpeed))
                local r=fire(s,p,o.key,o.x,o.y,o.x+dx*d,o.y+dy*d,t,m.returnRadius,"return")
                r.width,r.height,r.remaining=.55,.45,d
                r.style,r.parentId="return",o.parentId
                local e=s.events[#s.events]
                e.style,e.parentId="return",o.parentId
                return true
            end
        elseif o.kind=="volley" then
            local age=s.tick-o.born
            if age%m.interval==0 and p.stun==0 and not p.status.silence then
                local b=launchLegend(s,p,o.key,m,p.x,centerY(p),o.dx,o.dy)
                b.parentId=o.parentId
                s.events[#s.events].parentId=o.parentId
            end
        end
        return false
    end
    -- Commit the approach once. A manual dash only stops early when its own
    -- swept body intersects a fighter. Wind-up never reads an enemy position.
    function Hero.startLegend(s,p,q,key,m,segments)
        if (m.bodyTicks or 0)==0 then
            launchLegend(s,p,key,m,p.x,centerY(p),p.aimX,p.aimY)
            if m.variant=="BriarVolley" then
                local o=object(s,p,key,s.fields,"volley",p.x,centerY(p),m.interval*(m.hits-1),0)
                o.dx,o.dy=p.aimX,p.aimY
            end
            return
        end
        local lengthX=min(m.reach,abs(p.targetX-p.x))
        if m.variant=="EclipseWheel" then lengthX=0 end
        local toX=clamp(p.x+p.face*lengthX,-79,79)
        local toY=p.y
        if p.ground and lengthX>0 then
            -- A grounded rush should stop on the near lip if its requested end
            -- is in open air. Predict the sling and collapsing bridges at arrival.
            -- Air casts remain free to cross a gap, including for recovery.
            local arrival=Stage.sample(s.id,s.time+m.bodyTicks/60,s.ringMap)
            local goal=toX
            local best=math.huge
            toX=p.x
            for _,seg in arrival do
                if seg.gravity and seg.gravity~=(p.gravity or 1) then continue end
                local x=clamp(goal,seg.a,seg.b)
                if x~=goal then
                    local inset=min(.35,(seg.b-seg.a)*.25)
                    x=clamp(x,seg.a+inset,seg.b-inset)
                end
                if (x-p.x)*p.face<0 or abs(x-p.x)>lengthX+.0001 then continue end
                local y=floorY(seg,x)
                if abs(y-p.y)>11 then continue end
                local score=abs(x-goal)*8+abs(y-p.y)
                if score<best then toX,toY,best=x,y,score end
            end
        end
        p.travel={key=key,age=0,x=p.x,y=p.y,tx=toX,ty=toY,dx=p.aimX,dy=p.aimY,
            direction=p.face,time=m.bodyTicks,art=m.variant}
        local e=signal(s,"travel",p,key,p.x,p.y)
        e.targetX,e.targetY,e.duration=toX,toY,m.bodyTicks
        if m.variant~="EclipseWheel" then leaveFloor(p) p.launch=false end
        if m.variant=="MirrorStep" then
            local a=m.pulses[1]
            eruption(s,p,q,key,p.x,p.y+2*(p.gravity or 1),a.pct,a.radius,"pulse",nil,1)
        end
    end
    function Hero.advanceTravel(p,segments)
        local t=p.travel
        if not t then return false end
        if p.stun>0 or p.status.root or p.status.freeze then p.travel=nil return false end
        t.age+=1
        if t.art=="EclipseWheel" then return false end
        local u=clamp(t.age/t.time,0,1)
        local f,h=u,0
        if t.art=="Sunbreaker" then
            f=u*u*(3-2*u)
            h=48*u*(1-u)
        elseif t.art=="CrimsonAscent" then
            f=1-(1-min(1,t.age/18))^2
            local lift=clamp((t.age-18)/30,0,1)
            h=21.2*lift*(1-lift)
        elseif t.art=="MirrorStep" then
            f=u*u*(3-2*u)
            h=.65*math.sin(u*math.pi)
        else f=math.sin(u*math.pi*.5) end
        local dir=p.gravity or 1
        local x,y=t.x+(t.tx-t.x)*f,t.y+(t.ty-t.y)*f+h*dir
        p.vx,p.vy=(x-p.x)*60,(y-p.y)*60
        p.x,p.y=x,dir*min(40,y*dir)
        return true
    end
    function Hero.finishTravel(s,p,q,segments)
        local t=p.travel
        local m=spec(p,t.key)
        local art=t.art
        if t.age==0 then return end
        if not t.blocked and (art=="Stampede" or art=="MirrorStep" or art=="Sunbreaker" or art=="CrimsonAscent") then
            -- Reject a drive-through after direct body contact. A dodging enemy
            -- remains intangible, and a high leaping fighter can clear the rival.
            local a=canHit(q) and sweep(p.prevX,p.prevY+4*(p.prevGravity or p.gravity or 1),p.x,centerY(p),q,2.1,1.1)
            if a and (q.x-p.prevX)*t.direction>0 then
                local x=p.prevX+(p.x-p.prevX)*a
                t.tx,p.x,t.x,t.blocked=x,x,x,true
                if art=="Stampede" then t.age=t.time end
            end
        end
        if art=="EclipseWheel" or art=="CrimsonAscent" then
            for i,b in m.pulses or {} do
                if b.delay==t.age then
                    local x=p.x+(art=="CrimsonAscent" and p.face*1.8 or 0)
                    eruption(s,p,q,t.key,x,p.y+2*(p.gravity or 1),b.pct,b.radius,"pulse",b.control,i)
                end
            end
            if t.age==m.release then launchLegend(s,p,t.key,m,p.x,centerY(p),t.dx,t.dy) end
        end
        if t.age<t.time then return end
        if art~="EclipseWheel" then
            local best,which=2.51,nil
            for _,seg in segments do
                if seg.gravity and seg.gravity~=(p.gravity or 1) then continue end
                if not atX(seg,p.x) then continue end
                local gap=abs(floorY(seg,p.x)-p.y)
                if gap<best then best,which=gap,seg end
            end
            p.vx,p.vy=0,0
            if which then land(p,which) end
        end
        if art=="Sunbreaker" or art=="Stampede" or art=="MirrorStep" then
            legendImpact(s,p,q,t.key,p.x,p.y+1*(p.gravity or 1))
        end
        p.travel=nil
    end

    local function burst(s,p,q,key,m,x,y)
        local e=signal(s,"impact",p,key,x,y)
        e.radius=m.radius
        if m.id=="Adis" then
            -- Dispel removes hostile summons and cleanses the caster. It
            -- never converts its summon-only damage to a hero strike.
            woundPets(s,p,x,y,m.radius,m.rawDamage)
            for _,status in {"slow","root","silence","blind","burn","bleed","poison","weaken","attackSlow"} do
                p.status[status],p.power[status]=nil,nil
            end
            return
        end
        woundPets(s,p,x,y,m.radius,versusSummon(p,m,m.areaDamage or m.rawDamage))
        if pointDistance(x,y,q)<=m.radius then
            hit(s,p,q,key,{dir=sign(q.x-x),remote=true})
        end
    end
    local function chain(s,p,q,key,m)
        local x,y=q.x,centerY(q)
        local budget=m.rawDamage
        local touched={}
        for _=2,m.chain do
            local best,found=min(m.chainRadius,RANGES.default),nil
            for _,pet in s.pets do
                if pet.slot==p.slot or touched[pet.id] or pet.durability<=0 or pet.immune then continue end
                local d=length(pet.x-x,pet.y+2-y)
                if d<best and length(pet.x-p.x,pet.y-p.y)<=RANGES.default then best,found=d,pet end
            end
            if not found then break end
            touched[found.id]=true
            budget*=1-m.decay
            injure(found,versusSummon(p,m,budget),false)
            local e=signal(s,"beam",p,key,x,y)
            x,y=found.x,found.y+2
            e.targetX,e.targetY=x,y
        end
    end
    local function beam(s,p,q,key,m)
        local x,y=p.x,centerY(p)
        -- A heal can be deliberately aimed at the caster's body. An empty
        -- offensive ray stays empty, rather than acquiring a nearby enemy.
        if m.canHeal and ((p.manual and pointDistance(p.targetX,p.targetY,p.castOrigin or p)<2.3)
            or (not p.manual and p.pct>75 and p.pct>q.pct+30)) then
            heal(s,p,key,m.heal)
            p.cd[key]=m.selfCd
            return
        end
        local span=min(endOfRay(x,y,p.aimX,p.aimY),limit(p,m))
        local tx,ty=x+p.aimX*span,y+p.aimY*span
        local f=canHit(q) and not statusGuard(q,"stealth") and sweep(x,y,tx,ty,q,.25,.25,true)
        local ev=signal(s,"beam",p,key,x,y)
        ev.targetX,ev.targetY=tx,ty
        ev.radius=m.radius
        local projected=(q.x-x)*p.aimX+(centerY(q)-y)*p.aimY
        if not f or projected<0 or projected>span then return end
        ev.targetX,ev.targetY=x+(tx-x)*f,y+(ty-y)*f
        if m.id=="ACcy" or m.id=="AUsl" then
            if q.action=="shield" or q.status and (q.status.shield or q.status.magic) then return end
            local duration=min(m.duration,90)
            effect(s,p,q,key,if m.id=="AUsl" then "sleep" else "stun",duration,1)
            if m.id=="ACcy" then
                leaveFloor(q)
                q.vy,q.vx=61*(q.gravity or 1),0
                q.invuln=max(q.invuln,35)
            else q.invuln=max(q.invuln,12) end
            return
        end
        hit(s,p,q,key,{remote=true,dir=sign(p.aimX)})
        if m.chain and m.chain>1 then chain(s,p,q,key,m) end
    end
    local function enchant(s,p,key,m)
        local duration=m.duration
        if m.form then
            p.form,p.formBonus,p.formRange=m.form,(m.bonusDamage or 0)/10,m.formRange
            effect(s,p,p,key,"form",duration,1)
            if m.shield and m.shield>0 then effect(s,p,p,key,"ward",duration,m.shield) end
            if m.magicImmune then effect(s,p,p,key,"magic",duration,1) end
            if m.form=="E002" then
                local k=byCode[p.code]
                -- Fen Alpha trades casting for melee speed, short claws and crit.
                local delta=k.agility-math.floor((k.agility+k.intellect)/15)+8
                p.formBonus=delta/10
            elseif m.form=="colossus" then
                -- Iron Colossus never grants the ranged form's weapon.
                p.formRange=nil
            end
        end
        if m.id=="ACds" then
            effect(s,p,p,key,"immune",duration,1)
        elseif m.id=="AOwk" then
            p.cloakPace=m.power
            -- Only Veil Walker's R lasts ten seconds in Ringout.
            local cloakTicks=if p.code=="OC32" and key=="R" then 10*Engine.HZ else duration
            effect(s,p,p,key,"stealth",cloakTicks,m.bonusPct or 0)
            p.hidden=true
        elseif m.status then effect(s,p,p,key,m.status,duration,m.power) end
        if m.haste then effect(s,p,p,key,"attackHaste",duration,m.haste) end
        if m.bonus then effect(s,p,p,key,"inspire",duration,m.bonus) end
        if m.costPerSecond then effect(s,p,p,key,"frenzy",duration,m.costPerSecond) end
        if m.retaliateSlow then
            p.chill,p.frostKey=m.chill,key
            effect(s,p,p,key,"frostArmor",duration,m.retaliateSlow)
        end
    end
    local function summon(s,p,q,key,m,segments)
        local old={}
        if m.replace then
            for i=#s.pets,1,-1 do
                local pet=s.pets[i]
                if pet.slot==p.slot and pet.key==key then
                    table.insert(old,1,pet)
                    table.remove(s.pets,i)
                end
            end
        end
        local x,y=p.x,p.y
        if m.target=="point" then x,y=p.targetX,p.targetY end
        if m.id=="AUin" then burst(s,p,q,key,m,x,y) end
        if m.invuln then effect(s,p,p,key,"immune",m.invuln,1) end
        local count=m.count
        for i=1,count do
            local posX=x+6.25*math.cos(2*math.pi*i/count)
            local posY=y+1.6
            local code=if m.troops then m.troops[i] else m.unit
            local previous=old[i]
            if m.requiresGrave then
                local chosen
                for index=#p.graves,1,-1 do
                    local g=p.graves[index]
                    if not m.ownGraves or g.slot==p.slot then chosen=table.remove(p.graves,index) break end
                end
                if not chosen then break end
                code,posX,posY=chosen.code,chosen.x,chosen.y
            end
            local duration=if m.persistent or m.duration==0 then 216000 else m.summonDuration or m.duration
            if m.alternate and previous then
                code=if previous.code==m.unit then m.alternate else m.unit
                posX,posY,duration=previous.x,previous.y,previous.life
            end
            local def=assert(Kits.companions[code],"No companion profile for "..tostring(code))
            local px,py,g=groundPoint(segments,posX,posY,true)
            local o=companion(s,p,key,def,px,py,g,duration,i)
            o.immune,o.sentry=m.invulnerable,def.speed<=0
            if m.alternate and previous then o.durability*=previous.durability/previous.maxDurability end
            if m.noAttack then o.noAttack=true end
            if m.id=="AEst" then o.scout=true end
            if m.illusion then
                o.illusion,o.form,o.speed,o.reach=true,p.code,RUN,min(36,weaponReach(p))
                o.armor=p.armor
                o.durability,o.maxDurability=300,300
            end
            if m.boundSpirit then
                o.boundSpirit=true
                o.mp,o.nextBurn=125,0
                o.armor+=.3*m.spiritPower
                o.low+=m.spiritPower
                o.high+=m.spiritPower
                o.durability+=25*m.spiritPower
                o.maxDurability=o.durability
                o.interval=math.floor(o.interval/(1+.02*(m.spiritPower-1))+.5)
            end
        end
    end
    local function startField(s,p,q,key,m,segments)
        local x,y,g=p.x,p.y,p.ground
        if m.target=="point" then x,y,g=p.targetX,p.targetY,p.castGround end
        local bearer=nil
        if m.id=="Alsh" then
            -- Arc Cloak can be placed on oneself or on a contacted enemy.
            -- The bearer is the one unit excluded from its pulses.
            bearer=p.slot
            if p.manual and pointDistance(p.targetX,p.targetY,p.castOrigin or p)>2.3 then
                local ox,oy=p.x,centerY(p)
                local span=limit(p,m)
                local along=(q.x-ox)*p.aimX+(centerY(q)-oy)*p.aimY
                if not canHit(q) or statusGuard(q,"magic") or statusGuard(q,"shield")
                    or along<0 or along>span or not sweep(ox,oy,ox+p.aimX*span,oy+p.aimY*span,q,.1,.1,true) then return end
                x,y,g,bearer=q.x,q.y,q.ground,q.slot
            end
        end
        local o=field(s,p,key,x,y,m.fieldDuration or m.duration,"aura",min(m.radius,36),g)
        o.bearer=bearer
        if m.channel then p.channel=o.id end
        if m.id=="AOww" then effect(s,p,p,key,"vortex",o.life,1) end
        if m.magicImmune then effect(s,p,p,key,"magic",o.life,1) end
    end
    function Hero.advanceField(s,p,q,o,segments)
        local m=spec(p,o.key)
        if p.code=="UC28" then return silkField(s,p,q,o,m,segments) end
        if m.legendary then return Hero.legendField(s,p,q,o,m) end
        if m.channel and p.channel~=o.id then return true end
        if m.mobile then
            local who=s.players[o.bearer or p.slot]
            if not active(who) then return true end
            o.x,o.y=who.x,who.y
        end
        local interval=max(1,m.interval)
        if o.pulse<m.hits and s.tick-o.born>=(m.delay or interval)+o.pulse*interval then
            o.pulse+=1
            local ev=signal(s,"pulse",p,o.key,o.x,o.y)
            ev.id,ev.index,ev.pulse,ev.radius,ev.parentId=o.id,o.pulse,o.pulse,o.radius,o.parentId
            if m.heal then
                if pointDistance(o.x,o.y,p)<=o.radius then heal(s,p,o.key,m.power) end
                for _,pet in s.pets do
                    if pet.slot==p.slot and pet.durability>0 and length(pet.x-o.x,pet.y-o.y)<=o.radius then
                        pet.durability=min(pet.maxDurability,pet.durability+m.power*10)
                    end
                end
            elseif o.bearer then
                for _,pet in s.pets do
                    if length(pet.x-o.x,pet.y+2-o.y)<=o.radius+1.6 then injure(pet,if pet.slot==p.slot then m.rawDamage else versusSummon(p,m,m.rawDamage),false) end
                end
                local target=s.players[3-o.bearer]
                if pointDistance(o.x,o.y,target)<=o.radius then
                    hit(s,p,target,o.key,{damage=m.pct,soft=true,remote=true,ignoreStatus=true})
                end
            else
                local inside=canHit(q) and pointDistance(o.x,o.y,q)<=o.radius
                local share=1
                if m.budget and m.rawDamage>0 then
                    local count=if inside then 1 else 0
                    for _,pet in s.pets do
                        if pet.slot~=p.slot and pet.durability>0 and not pet.immune
                            and length(pet.x-o.x,pet.y+2-o.y)<=o.radius+1.6 then count+=1 end
                    end
                    share=min(1,m.budget/(max(1,count)*m.rawDamage))
                end
                if m.percentMax then
                    for _,pet in s.pets do
                        if pet.slot~=p.slot and length(pet.x-o.x,pet.y+2-o.y)<=o.radius+1.6 then
                            injure(pet,versusSummon(p,m,pet.maxDurability*m.percentMax),false)
                        end
                    end
                else woundPets(s,p,o.x,o.y,o.radius,versusSummon(p,m,(m.rawDamage or 0)*share)) end
                if inside then
                    local soft=m.id=="AOeq" or m.id=="AUdd"
                    hit(s,p,q,o.key,{damage=m.pct*share,remote=true,soft=soft,
                        ignoreStatus=m.id=="AUdd",power=m.dotPct and m.dotPct>0 and m.dotPct or m.power,duration=m.duration})
                end
            end
        end
        if o.life<=0 and p.channel==o.id then p.channel=nil end
        return false
    end

    function Hero.vesper(s,p,q,key,m,segments)
        local full=p.held and p.charge>=.99999
        local name=if key=="basic" then (if full then "Hold L" else "L")
            elseif key=="secondary" then (if full then "Hold R" else "R tap") else key
        local c={slot=p.slot,id=p.castId,at=s.tick,stocks=p.stocks,key=key,name=name,
            move=m,x=p.targetX,y=p.targetY,ox=p.x,oy=centerY(p),face=p.face,index=0}
        if name=="Hold R" then
            local x,y=support(segments,p,c.x,c.y,p.forward,75)
            if not x then signal(s,"denied",p,key).reason="No landing" return end
            c.x,c.y=x,y
            c.raw=basicRoll(p,m)
            c.damage=c.raw*byCode.Vesp.basic.pct/byCode.Vesp.basic.rawDamage
            c.ticks={14,44}
            p.basicCount+=1
        elseif key=="basic" or key=="secondary" then
            Hero.sunCue(s,p,c,"fire",c.ox,c.oy,m.radius)
            Hero.weapon(s,p,q,key,m)
            return
        else
            c.ticks=if key=="Q" then {1,4} elseif key=="E" then {1,9,12,15,17,20}
                elseif key=="R" then {1,7} else {1}
        end
        Hero.sunCue(s,p,c,"fire",c.ox,c.oy,m.radius)
        s.vesper=s.vesper or {}
        table.insert(s.vesper,c)
    end

    function Hero.dispatch(s,p,q,key,m,segments)
        if p.code=="Vesp" then return Hero.vesper(s,p,q,key,m,segments) end
        if key=="basic" or key=="secondary" or m.manualRazor then Hero.weapon(s,p,q,key,m)
        elseif m.legendary then Hero.startLegend(s,p,q,key,m,segments)
        elseif m.mode=="toggle" then
            p.toggle[key]=not p.toggle[key]
            local e=signal(s,"toggle",p,key)
            e.enabled=p.toggle[key]
        elseif m.kind=="wave" then wave(s,p,q,key,m)
        elseif m.kind=="projectile" then launch(s,p,key,m,p.x,centerY(p),p.aimX,p.aimY,m.speed,m.reach,"spell",.55)
        elseif m.kind=="beam" then beam(s,p,q,key,m)
        elseif m.kind=="summon" then summon(s,p,q,key,m,segments)
        elseif m.kind=="field" or m.channel then startField(s,p,q,key,m,segments)
        elseif m.kind=="burst" then
            local x,y=p.x,centerY(p)
            if m.target=="enemy" then
                local d=min(endOfRay(x,y,p.aimX,p.aimY),limit(p,m))
                local t=sweep(x,y,x+p.aimX*d,y+p.aimY*d,q,.25,.25,true)
                local along=(q.x-x)*p.aimX+(centerY(q)-y)*p.aimY
                if not t or along<0 or along>d or length(q.x-x,centerY(q)-y)>d then return end
                x,y=q.x,centerY(q)
            elseif m.target=="point" then x,y=p.targetX,p.targetY end
            burst(s,p,q,key,m,x,y)
        elseif m.kind=="heal" or m.kind=="buff" or m.kind=="self" then enchant(s,p,key,m)
        else error("Unknown move kind "..tostring(m.kind)) end
    end

    -- Ringout equipment is a private copy of the server-captured draft.
    -- Timers run in simulation ticks and stay with the hero across stocks.
    Gear.spell={id="item",key="item",theme="arcane",kind="item",damageType="spell",pct=0}
    Gear.pet={id="AUin",key="itemPet",theme="fire",kind="companion",damageType="attack",pct=0}
    Gear.bonds={I00J=15,I00I=30,I00V=45}
    Gear.casts={pghe=true,pgma=true,whwd=true,wneg=true,I00X=true,I00D=true,I00Q=true,
        I00G=true,I00M=true,I00P=true,I00A=true,I00T=true,I00O=true,I00R=true,I00E=true,
        I00K=true,I00W=true,I00B=true,I00U=true}
    function Gear.new(build)
        if not build.items then return nil end
        local inv={slots={},ready={},time=0}
        for i=1,6 do
            local d=build.items[i]
            if not d then continue end
            local id=d.code
            if id=="I00Z" then
                if inv.seal then continue end
                inv.seal=i
            end
            local cast=if Gear.casts[id] or Gear.bonds[id] then d.cast else nil
            inv.slots[i]={code=id,charges=d.charges,cast=cast}
        end
        return inv
    end
    local function remaining(inv,item)
        return max(0,(inv.ready[item.code] or 0)-inv.time)
    end
    local function reason(p,item)
        if p.ledge or p.edgeRise then return "Recovering" end
        if not item then return "Empty" end
        if not item.cast then
            if item.code=="I00Z" then return if item.charges>0 then "Automatic" else "Spent" end
            return "Passive"
        end
        if item.charges<=0 then return "Spent" end
        if not active(p) then return "Respawning" end
        if p.stun>0 or p.hitstop>0 or p.status.freeze or p.action=="dodge" or p.action=="downed" then return "Recovering" end
        if p.status.silence then return "Silenced" end
        if remaining(p.inventory,item)>0 then return "Cooling down" end
        if p.mp+.0001<item.cast.mana then return "Low mana" end
        if item.code=="pghe" and p.pct<=0 then return "Full health" end
        if item.code=="pgma" and p.mp>=p.maxMp then return "Full mana" end
    end
    function Engine.itemFrame(p)
        local rows=table.create(6,false)
        local inv=p.inventory
        if not inv then return rows end
        for i,item in inv.slots do
            local cd=remaining(inv,item)
            local a=item.cast
            rows[i]={slot=i,id=item.code,code=item.code,charges=item.charges,
                active=a~=nil,cost=a and a.mana or 0,maxCd=a and a.cd or 0,
                cd=cd,cooldown=cd/60,blocked=reason(p,item)}
        end
        return rows
    end
    function Gear.revive(s,p)
        local inv=p.inventory
        local seal=inv and inv.seal and inv.slots[inv.seal]
        if not seal or seal.charges<=0 then return false end
        seal.charges=0
        Hero.clear(s,p)
        p.respawn,p.vx,p.vy,p.stun,p.hitstop,p.invuln=420,0,0,0,0,0
        p.ground,p.offscreenTicks=nil,0
        enter(p,"respawn")
        local e=event(s,"revive",p)
        e.duration=420
        p.itemNotice={seq=0,id="I00Z",slot=inv.seal,ok=true,reason="Dawn Seal"}
        return true
    end
    local function magicTarget(q)
        return canHit(q) and not (q.status.magic or q.status.shield or q.action=="shield")
    end
    local function itemHit(s,p,q,power,control,duration)
        return hit(s,p,q,"item",{damage=power*.1,soft=true,remote=true,status=control,duration=duration})
    end
    function Gear.reveal(s)
        -- Resolve after both players act, before the first concealed frame.
        for i,p in s.players do
            local q=s.players[3-i]
            if active(p) and p.equipped and p.equipped.detect and q.status and q.status.stealth
                and length(p.x-q.x,p.y-q.y)<=75 then
                q.status.stealth,q.power.stealth,q.hidden=nil,nil,false
            end
        end
    end
    function Gear.upkeep(s,p,q)
        local b=p.equipped
        if not b then return end
        if s.tick%60~=0 then return end
        if (b.regen or 0)>0 then heal(s,p,"item",b.regen*.1) end
        if b.flames then
            if magicTarget(q) and pointDistance(p.x,centerY(p),q)<=160/12 then itemHit(s,p,q,b.flames) end
            woundPets(s,p,p.x,centerY(p),160/12,b.flames)
        end
    end
    function Gear.contact(s,p,q,h,damage)
        local b,d=p.equipped,q.equipped
        if b then
            if (b.leech or 0)>0 then heal(s,p,"item",damage*b.leech) end
            if b.frost and not q.status.magic and not q.status.shield then
                effect(s,p,q,"item","slow",60,.5)
                effect(s,p,q,"item","attackSlow",60,.25)
            end
            -- Cinder Pearl splashes secondary units, never the primary victim.
            if b.fire then woundPets(s,p,q.x,centerY(q),140/12,5) end
        end
        if d and (d.thorns or 0)>0 and h.kind=="melee" then
            local reflected=damage*d.thorns*damageScale(s,q.slot,p.slot)
            p.pct+=reflected
            signal(s,"reflect",q,"item",p.x,centerY(p),p.slot).damage=reflected
        end
    end
    function Gear.beacon(s,p,o)
        if active(p) and pointDistance(o.x,o.y,p)<=500/12 then
            heal(s,p,"item",p.equipped.maxHp*.002)
        end
        for _,pet in s.pets do
            if pet.slot==p.slot and pet.durability>0 and length(pet.x-o.x,pet.y-o.y)<=500/12 then
                pet.durability=min(pet.maxDurability,pet.durability+pet.maxDurability*.02)
            end
        end
    end
    local function aimItem(p,order,range)
        local x,y=p.x,centerY(p)
        if finite(order.aimWorldX) and finite(order.aimWorldY) then
            local a,b=order.aimWorldX,order.aimWorldY
            return a,b,normal(a-x,b-y,p.face)
        end
        local dx,dy=p.face,0
        if finite(order.aimX) and finite(order.aimY) then dx,dy=normal(order.aimX,order.aimY,p.face) end
        local distance=min(range,16)
        return x+dx*distance,y+dy*distance,dx,dy
    end
    local function clearStatuses(p,names)
        for _,id in names do p.status[id],p.power[id]=nil,nil end
    end
    local function purge(s,p,q,x,y,r)
        if pointDistance(x,y,p)<=r then
            clearStatuses(p,{"slow","silence","root","weaken","attackSlow","blind","bleed","burn","poison"})
        end
        if active(q) and pointDistance(x,y,q)<=r then
            clearStatuses(q,{"stealth","magic","spring","warCry","regen"})
            q.hidden=false
        end
        for _,o in s.pets do
            if length(x-o.x,y-o.y)>r then continue end
            if o.slot==p.slot then o.hexUntil=nil
            else
                o.shell,o.veiled,o.spring=nil,nil,nil
                injure(o,200,false)
            end
        end
    end
    local function itemGround(segments,p,x,y,range)
        if length(x-p.x,y-centerY(p))>range+.001 then return end
        local tx,ty,g=groundPoint(segments,x,y,true)
        if not g or length(tx-p.x,ty-centerY(p))>range+.001 then return end
        return tx,ty,g
    end
    local function wool(s,p,x,y,dx,dy,range,life)
        local best,score=nil,math.huge
        for _,pet in s.pets do
            if pet.slot==p.slot or pet.durability<=0 or pet.immune or pet.shell or pet.veiled or pet.illusion
                or pet.code=="ninf" or pet.code=="nbal" or pet.code=="nrvi" or pet.beacon then continue end
            local ax,ay=pet.x-p.x,pet.y+2-centerY(p)
            local ahead=ax*dx+ay*dy
            if ahead<0 or length(ax,ay)>range or abs(ax*dy-ay*dx)>3.5 then continue end
            local d=length(x-pet.x,y-pet.y-2)
            if d<score then score,best=d,pet end
        end
        if not best then return "Aim at a troop level 5 or lower" end
        best.hexUntil=s.tick+life*60
        best.vx,best.vy=0,0
    end
    local function activate(s,p,q,item,order,segments)
        local id,a=item.code,item.cast
        local range=(a.range or 0)/12
        local radius=(a.area or 0)/12
        local x,y,dx,dy=aimItem(p,order,range)
        -- A deliberate click on an allied summon can redirect a friendly
        -- cast. Without such a click the player keeps the self-cast default.
        if (id=="I00M" or id=="I00D" or id=="I00P" or id=="I00Q") and finite(order.aimWorldX)
            and pointDistance(x,y,p)>2.3 then
            for _,pet in s.pets do
                if pet.slot~=p.slot or pet.durability<=0 or length(x-pet.x,y-pet.y-2)>2.2 then continue end
                if length(pet.x-p.x,pet.y-p.y)>range then return "Out of range" end
                if id=="I00M" then
                    if pet.durability>=pet.maxDurability then return "Full health" end
                    pet.durability=min(pet.maxDurability,pet.durability+a.power)
                elseif id=="I00D" then pet.shell=s.tick+60*a.life
                elseif id=="I00P" then pet.spring=s.tick+60*a.life
                else pet.veiled=s.tick+60*a.life end
                return
            end
        end
        if Gear.bonds[id] then
            -- One War Cry. A new order refreshes at most the longer time.
            effect(s,p,p,"item","warCry",Gear.bonds[id]*60,.25)
        elseif id=="pghe" then heal(s,p,"item",a.power*.1)
        elseif id=="pgma" then p.mp=min(p.maxMp,p.mp+a.power)
        elseif id=="I00D" then effect(s,p,p,"item","magic",a.life*60,1)
        elseif id=="I00P" then effect(s,p,p,"item","spring",a.life*60,1)
        elseif id=="I00Q" then
            p.cloakPace=0
            effect(s,p,p,"item","stealth",a.life*60,0)
            p.hidden=true
        elseif id=="whwd" or id=="I00X" then
            local tx,ty,g=itemGround(segments,p,x,y,range)
            if not g then return "Aim at ground in range" end
            local ward=id=="whwd"
            local def=Kits.companions[if ward then "ohwd" else "ninf"]
            local pet=companion(s,p,"itemPet",def,tx,ty,g,(if ward then a.life else 180)*60,1)
            pet.beacon,pet.sentry=ward,ward
            if not ward then
                if magicTarget(q) and pointDistance(tx,ty,q)<=radius then itemHit(s,p,q,a.power,"stun",a.heroLife*60) end
                woundPets(s,p,tx,ty,radius,a.power)
            end
        elseif id=="wneg" then
            if length(x-p.x,y-centerY(p))>range+.001 then return "Out of range" end
            purge(s,p,q,x,y,radius)
        elseif id=="I00B" or id=="I00U" then
            if magicTarget(q) and pointDistance(p.x,centerY(p),q)<=radius then
                if id=="I00B" then itemHit(s,p,q,a.power,"stun",a.heroLife*60)
                else
                    itemHit(s,p,q,a.power)
                    effect(s,p,q,"item","slow",a.heroLife*60,.25)
                    effect(s,p,q,"item","attackSlow",a.heroLife*60,.25)
                end
            end
            woundPets(s,p,p.x,centerY(p),radius,a.power)
        elseif id=="I00O" then
            return wool(s,p,x,y,dx,dy,range,a.life)
        elseif id=="I00M" and pointDistance(x,y,p)<=2.3 then
            if p.pct<=0 then return "Full health" end
            heal(s,p,"item",a.power*.1)
        else
            if not active(q) or q.status.stealth or not sweep(p.x,centerY(p),p.x+dx*range,centerY(p)+dy*range,q,.25,.25,true) then
                return "Aim at a rival in range"
            end
            if not magicTarget(q) then return "Protected" end
            local ticks=(a.heroLife or a.life or 0)*60
            if id=="I00M" then itemHit(s,p,q,a.power*.5)
            elseif id=="I00R" or id=="I00E" then itemHit(s,p,q,a.power,"stun",ticks)
            elseif id=="I00K" then
                local drained=min(q.mp,a.power)
                if drained<=0 then return "Target has no mana" end
                q.mp-=drained
                itemHit(s,p,q,drained)
            elseif id=="I00G" then effect(s,p,q,"item","root",ticks,1)
            elseif id=="I00T" then effect(s,p,q,"item","sleep",ticks,1)
            elseif id=="I00A" then
                effect(s,p,q,"item","stun",ticks,1)
                effect(s,p,q,"item","immune",ticks,1)
                effect(s,p,q,"item","gale",ticks,1)
            local dir=q.gravity or 1
            q.gale={x=q.x,y=q.y,height=dir*clamp(36-q.y*dir,0,8),duration=ticks}
                leaveFloor(q)
                q.vx,q.vy=0,0
            elseif id=="I00W" then
                effect(s,p,q,"item","slow",ticks,a.power)
                effect(s,p,q,"item","attackSlow",ticks,.5)
                effect(s,p,q,"item","weaken",ticks,.5)
            else return "Unavailable" end
        end
    end
    function Gear.use(s,p,order,segments)
        local inv=p.inventory
        local item=inv and inv.slots[order.slot]
        if not item or item.code~=order.code then return end
        local failure=reason(p,item)
        if not failure then failure=activate(s,p,s.players[3-p.slot],item,order,segments) end
        if not failure then
            local id=item.code
            item.charges-=1
            inv.ready[id]=inv.time+item.cast.cd*60
            p.mp=max(0,p.mp-item.cast.mana)
            if id~="I00Q" then
                p.status.stealth,p.hidden,p.ambush=nil,false,nil
            end
        end
        p.itemNotice={seq=order.seq,id=item.code,slot=order.slot,ok=not failure,reason=failure or "Used"}
    end


    local function available(p,key)
        local m=spec(p,key)
        return m and not unavailable(p,m,key)
    end
    local function markTarget(q)
        return {aimWorldX=q.x,aimWorldY=centerY(q)}
    end
    local function silkBot(s,p,q,u,d)
        if d>36 then return nil end
        local a=markTarget(q)
        if p.skillReady<=s.tick then
            local lastGate=p.lastCasts.Q or -1000
            local key
            if available(p,"Q") and s.tick-lastGate>515 and q.ground then key="Q"
            elseif available(p,"E") and q.ground then key="E"
            elseif available(p,"R") and (statusGuard(q,"freeze") or abs(q.vy)<12) then key="R"
            elseif available(p,"T") and q.pct>34 and abs(q.vy)<24 then key="T" end
            if key then a[key]=true return a end
        end
        if not p.lastCasts.basic or (s.tick-p.lastCasts.basic)>=20 then
            a.attack=true
        else a.heavy=true end
        return a
    end
    -- Pick a ready source skill that has a useful outcome at this distance.
    -- Rotate the start index only on successful casts, so a rejected spell
    -- never steals the rest of a bot's turn.
    local function worthwhile(s,p,q,key,m,d)
        if not available(p,key) then return false end
        if m.mode=="toggle" then return not p.toggle[key] and d<=m.radius+6 end
        if m.mode=="hold" and not (q.stun>40 or d<7) then return false end
        if m.channel then
            if m.heal then return p.pct>38 and d>20 end
            if m.pct<=0 then return d<24 and abs(q.vx)>5 end
            return d<min(36,m.radius+12) and q.ground
        end
        if m.kind=="summon" then
            if m.id=="AEst" and not statusGuard(q,"stealth") then return false end
            return d<=36 and s.tick-(p.lastCasts[key] or -1000)>=420
        end
        if m.kind=="buff" or m.kind=="self" or m.kind=="heal" then
            if m.kind=="heal" and p.pct<16 then return false end
            if m.form and p.form then return false end
            if m.status and p.status[m.status] then return false end
            return d<=38 and s.tick-(p.lastCasts[key] or -1000)>180
        end
        if m.summonsOnly and #s.pets==0 then return false end
        if m.target=="self" then return d<=min(36,m.radius+.5) end
        if (m.kind=="leap" or m.kind=="dash") and abs(q.y-p.y)>9 then return false end
        if m.status=="manaBurn" and not q.cooldownsOnly and (q.mp or 0)<25 then return false end
        if m.status and m.pct==0 and statusGuard(q,m.status) then return false end
        return d<=limit(p,m,"cast")+.1
    end
    function Hero.choose(s,p,q,move,d)
        if d>38 then return nil end
        local a=markTarget(q)
        if p.skillReady<=s.tick and not p.status.stealth then
            for i=1,#KEYS do
                local key=KEYS[(p.skillIndex+i-1)%#KEYS+1]
                local m=spec(p,key)
                if not m or not worthwhile(s,p,q,key,m,d) then continue end
                if m.canHeal and p.pct>=72 and p.pct>q.pct+30 then a.aimWorldX,a.aimWorldY=p.x,centerY(p) end
                a[key]=true
                return a
            end
        end
        local range=if ranged(p) then min(35.5,weaponReach(p)) else weaponReach(p)
        if d>range or not ranged(p) and abs(q.y-p.y)>9 then return nil end
        local beat=math.floor((s.tick+p.slot*17)/38)%5
        if (beat==1 or beat==3 or q.pct>62) and not bit32.btest(p.buttons,4) then a.heavy=true
        else a.attack=true end
        return a
    end

    -- A fighter chasing a moving target can misread the lip and react late.
    -- Hold only a real movement input, once per approach. No position edits,
    -- stock edits or recovery resource changes. A hit cancels the pursuit.
    local function pursuit(s,p,q)
        if s.opponent~=p.slot then return nil end
        if p.launch or p.stun>0 or p.hitstop>0 or p.ledge or p.edgeRise or p.moveKey
            or p.held or not active(p) or not active(q) then
            p.chaseUntil=nil
            return nil
        end
        if p.chaseUntil and s.tick<p.chaseUntil then
            return {x=p.chaseDir}
        end
        if not p.ground or (p.nextApproach or 0)>s.tick or abs(q.y-p.y)>25 then return nil end
        local dir=sign(q.x-p.x)
        if dir==0 or abs(q.x-p.x)>38 or (dir*q.vx<9 and q.ground) then return nil end
        local decks=Stage.sample(s.id,s.time,s.ringMap)
        for _,deck in decks do
            if deck.id~=p.ground then continue end
            local edge=lip(decks,deck,dir)
            if dir*(edge-p.x)>6 or dir*(q.x+q.vx*.22-edge)<1 then return nil end
            p.nextApproach=s.tick+120
            s.readSeed=((s.readSeed or s.aimSeed or 19313)*48271)%2147483647
            if s.readSeed<.28*2147483647 then
                p.chaseUntil=s.tick+21+s.readSeed%15
                p.chaseDir=dir
                return {x=dir}
            end
            break
        end
        return nil
    end
    -- Use the same inputs as a player. A threatened bot can roll behind
    -- a guard or jump a short landing. A clear ledge needs only a climb.
    local function ledgeInput(s,p,q)
        local e=p.ledge
        local age=s.tick-e.start
        local read=if s.botTier==1 then 9 elseif s.botTier==2 then 6 else 4
        -- Leave before a moving platform sweeps through the occupied handhold.
        -- The sample uses the public motion curve, without mutating the map.
        local region=Stage.regional(s.id)
        if age==3 and region and region.mechanic=="moving" then
            local future=Stage.frame(s.id,s.time+9/60,s.ringMap)
            local seg=future.byID[e.id]
            if seg then
                local x=if e.dir>0 then seg.a else seg.b
                local y=if e.dir>0 then seg.c else seg.d
                if not edgeSeat(future.segments,seg,e.dir,x,y) then return {jump=true} end
            end
        end
        if age<read then return {} end
        local g=p.gravity or 1
        local gap=(q.x-e.x)*e.dir
        local danger=active(q) and not (q.status and q.status.stealth) and (q.gravity or 1)==g
            and gap>=-1 and gap<11 and abs(q.y*g-e.y)<6
        local frame=s.ringMap and Stage.frame(s.id,s.time,s.ringMap)
        local deck=frame and frame.byID[e.id]
        if (deck and deck.warning) or (frame and frame.lavaY and e.y-HAND<frame.lavaY+2) then
            return {jump=true}
        end
        if danger then
            local segments=if frame then frame.segments else Stage.sample(s.id,s.time)
            deck=deck or segmentByID(segments,e.id)
            local room=deck and e.dir*(lip(segments,deck,e.dir)-e.x) or 0
            local windup=q.moveKey or q.held or q.action=="attack" or q.action=="heavy"
            if windup and room>=16 and p.shield>0 and p.dodgeLag==0 then return {guard=true} end
            if windup or gap<3 or room<7 then return {jump=true} end
            -- Let ordinary reaction time, cooldowns and attack budgets apply.
            if s.botTier~=1 and q.invuln==0 and age<25 and gap<=8 and not unavailable(p,spec(p,"basic"),"basic") then
                return {attack=true,aimX=e.dir,aimY=0}
            end
        end
        return {y=1}
    end

    -- Last-chance steering after the air resources are spent. Aim at a
    -- reachable handhold, never at a hidden rival or an authored screen pixel.
    local function reachLip(s,p)
        if p.ground or p.airJump or p.recovery or p.edgeSpent or p.fast or p.dropTime>0 or p.dropping
            or p.dropIntent or p.action~="fall" or p.edgeReady and s.tick<p.edgeReady or edgeBlocked(s,p) then return end
        local g=p.gravity or 1
        if p.vy*g>=0 then return end
        local segments=Stage.sample(s.id,s.time,s.ringMap)
        if s.id==15 then segments=Rules.lanes(segments,g) end
        local score,steer=math.huge,nil
        local f=Stage.frame(s.id,s.time,s.ringMap)
        for _,seg in segments do
            local dir=if p.x<seg.a then 1 elseif p.x>seg.b then -1 else 0
            if dir==0 then continue end
            local x=if dir>0 then seg.a else seg.b
            local y=if dir>0 then seg.c else seg.d
            local dx,dy=(x-p.x)*dir,y-p.y*g
            if dx>5 or dy<0 or dy>HURT_HEIGHT+.35 or not edgeSeat(segments,seg,dir,x,y,{ringFrame=f}) then continue end
            local cost=abs(dx-HURT_WIDTH)+abs(dy-HAND)
            if cost<score then
                score=cost
                steer=if p.face==dir and dx<=2.4 and p.vx*dir>=0 then 0 else dir
            end
        end
        if steer then return {x=steer,edgeReturn=true} end
    end

    local function planBot(s,slot)
        local chase=pursuit(s,s.players[slot],s.players[3-slot])
        if chase then return chase end
        if s.players[slot].ledge then return ledgeInput(s,s.players[slot],s.players[3-slot]) end
        if s.players[slot].edgeRise then return {} end
        local p,q=s.players[slot],s.players[3-slot]
        if not p.code then return defaultBot(s,slot) end
        if not active(p) or s.winner~=nil or p.stun>0 or p.hitstop>0 then return {} end
        local returnInput=reachLip(s,p)
        if returnInput then return returnInput end
        local dx,dy=q.x-p.x,q.y-p.y
        local d=length(dx,dy)
        local footwork=not ranged(p) and not q.ground and not p.moveKey
        if footwork and active(q) and p.ground and abs(dx)<14 and dy*(p.gravity or 1)>5 and q.y*(p.gravity or 1)<36 then
            -- When someone is descending onto this deck, wait for the landing.
            -- Jumping after them every time can trap mirrored bots in a loop.
            if q.vy*(p.gravity or 1)<0 and (dy+q.vy*.12)*(p.gravity or 1)<weaponReach(p)-1 and abs(dx)<weaponReach(p)-1 then
                return {attack=true,aimWorldX=q.x,aimWorldY=centerY(q)}
            end
            return {}
        end
        if p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then
            local hold=if p.action=="skillCharge" then p.limit elseif p.action=="heavyCharge" and p.alt then 15
                elseif p.action=="attackCharge" and q.pct>46 and math.floor(s.tick/67)%3==1 then 24 else 1
            local a=markTarget(q)
            if not ranged(p) and not q.ground and p.action=="attackCharge" then
                local lead=(spec(p,"basic").start-1)/60
                local dx=(q.vx-p.vx)*lead
                local dy=(q.vy-p.vy)*lead-(p.ground and 75*(q.gravity or 1)*lead^2 or 0)
                a.aimWorldX=q.x+dx
                a.aimWorldY=centerY(q)+dy
                hold=1
            end
            if p.frame<hold and active(q) and (p.ground or p.y*(p.gravity or 1)>-13) then a[p.held]=true end
            return a
        end
        if p.channel and p.ground and d>12 and d<=34 then
            local age=0
            for _,o in s.fields do
                if o.id==p.channel then age=s.tick-o.born break end
            end
            if age<135 then return {} end
        end
        local move=defaultBot(s,slot)
        if p.moveKey and p.ground then return {} end
        if p.moveKey or p.action=="dodge" or p.shieldLag>0 or p.action=="special" then return move end
        if not active(q) or q.invuln>2 or statusGuard(q,"stealth") then return move end
        if move.special or move.guard or not p.ground then return move end
        if p.shield>22 and math.floor((s.tick+slot*23)/55)%4<=1 then
            for _,o in s.shots do
                if o.slot~=slot and (o.x-p.x)*o.vx<0 and abs(o.x-p.x)<10 and abs(o.y-centerY(p))<7 then return {guard=true} end
            end
        end
        local chosen=if p.code=="UC28" then silkBot(s,p,q,move,d) else Hero.choose(s,p,q,move,d)
        return chosen or move
    end

    -- Choose one of eight stick directions. A bot reads a proposed direction,
    -- not an enemy world point. The same directional cast path drives its pose
    -- and attack volume. No continuous target tracking through a charge.
    local function botDirection(p,u,key)
        local dx,dy
        if finite(u.aimWorldX) and finite(u.aimWorldY) then
            dx,dy=u.aimWorldX-p.x,u.aimWorldY-centerY(p)
        else
            dx,dy=axis(u.aimX or u.x),axis(u.aimY or u.y)
            if dx*dx+dy*dy<.01 then dx=p.face end
        end
        local selfTarget=dx*dx+dy*dy<.01
        if selfTarget then
            -- Only correct an overlapping weapon read facing away from the rival.
            -- Neutral swings already cover the front. Preserve self-casts and switches.
            if p.cooldownsOnly and dx*p.face<0 and not p.switchAim and (key=="basic" or key=="secondary") then
                return sign(dx),0,false
            end
            return 0,0,true
        end
        local angle=math.atan2(dy,dx)/(math.pi/4)
        local sector=math.floor(angle+.5)
        local radians=sector*math.pi/4
        local x,y=math.cos(radians),math.sin(radians)
        return if abs(x)>.25 then sign(x) else 0,
            if abs(y)>.25 then sign(y) else 0,false
    end
    local function botDirectional(p,u)
        if p.botAimX==nil then
            p.botAimX,p.botAimY,p.botSelfTarget=botDirection(p,u)
        end
        local x,y=p.botAimX,p.botAimY
        u.manual=true
        u.aimWorldX,u.aimWorldY=nil,nil
        u.aimX,u.aimY,u.strikeY=x,y,y*(p.gravity or 1)
        if x~=0 then u.x=x end
        -- Preserve an explicitly self-directed support cast, not a rival point.
        if p.botSelfTarget then u.aimWorldX,u.aimWorldY=p.x,centerY(p) end
        return u
    end

    -- Bot difficulty budgets decisions, not combat stats. Hard retains the
    -- existing fast read. Easy pauses after a committed weapon or skill, and
    -- sometimes commits to a plausible wrong direction. Independent PRNG
    -- state cannot change damage/critical rolls or the other fighter.
    local botDifficulty=table.freeze({
        [1]=table.freeze({read=36,rest=18,misread=.35}),
        [2]=table.freeze({read=14,rest=7,misread=.10}),
        [3]=table.freeze({read=5,rest=0,misread=0}),
    })
    local function botRoll(s,p)
        local seed=p.botDecisionSeed or (((s.aimSeed or 15173)+p.slot*19313+s.tick*75573)%2147483646+1)
        seed=(seed*48271)%2147483647
        p.botDecisionSeed=seed
        return seed/2147483647,if seed%2==0 then 1 else -1
    end
    local function proposedAttack(u)
        for _,key in KEYS do if u[key] then return key end end
        if u.heavy then return "secondary" end
        if u.attack then return "basic" end
    end
    local function offensiveRead(p,key)
        if p.switchAim or p.botSelfTarget then return false end
        if key=="basic" or key=="secondary" then return true end
        local m=spec(p,key)
        return m and m.target~="self" and not m.canHeal
            and (m.kind=="projectile" or m.kind=="beam" or m.kind=="wave" or m.kind=="burst" or m.kind=="melee")
    end
    local function readAttack(s,p,u,key,policy)
        p.botRead=s.tick
        p.botAimX,p.botAimY,p.botSelfTarget=botDirection(p,u,key)
        if not policy or policy.misread<=0 or not offensiveRead(p,key) then return end
        local chance,side=botRoll(s,p)
        if chance>=policy.misread then return end
        local x,y=p.botAimX,p.botAimY
        -- A melee fighter guesses the wrong side, or a shooter reads the
        -- wrong height. These are actual eight-direction inputs, held for
        -- the same charge/release pipeline as an ordinary attack. No hit is
        -- discarded. Close-range movement or splash may still connect.
        if Engine.facingOnly(p,key) then
            p.botAimX,p.botAimY=if x~=0 then -x else -p.face,0
        else
            p.botAimX,p.botAimY=-y*side,x*side
        end
    end
    local function clearBotRead(p)
        p.botRead,p.botAimX,p.botAimY,p.botSelfTarget=nil,nil,nil,nil
    end
    local function holdAttack(u)
        u.attack,u.heavy,u.Q,u.E,u.R,u.T,u.extra1=nil,nil,nil,nil,nil,nil,nil
        u.aimWorldX,u.aimWorldY=nil,nil
        return u
    end

    -- Only the server requests these decisions for an unoccupied fighter.
    -- Movement, ledges and recovery keep their original inputs. Once a move
    -- is committed, its selected direction and release are never interrupted.
    function Engine.bot(s,slot)
        local p=s.players[slot]
        if p.ledge and s.tick==p.ledge.start then clearBotRead(p) end
        local u=planBot(s,slot)
        if s.ringMap then u=Rules.bot(s,slot,u) end
        if s.sky and Sky.available(p) and not s.grip and not u.guard and not u.special and not u.edgeReturn
            and s.tick>=(p.skyNext or 0) then
            if p.skyRawAttack and p.skyHeld then
                u.attack,u.heavy=nil,nil
                return u
            end
            local target=s.players[3-slot]
            if p.skyHeld then
                local d=Sky.catalog[p.skyHeld.item]
                local mode=d[2]
                local ready=if mode=="heal" then p.pct>=15
                    elseif mode=="feather" then not p.ground and p.vy < -18
                    elseif mode=="ward" then p.shield<SHIELD_MAX*.55
                    elseif mode=="seed" or mode=="spring" or mode=="beacon" or mode=="glaze" or mode=="pulse" or mode=="ember" then p.ground~=nil
                    else abs(target.x-p.x)<max(10,d[6]) and abs(target.y-p.y)<max(9,d[6]*.7)
                if ready and not p.skyRawAttack then
                    u.attack,u.heavy=true,nil
                    if d[4]>0 then u.x=sign(target.x-p.x) end
                    return u
                end
            elseif not p.skyRawAttack then
                for _,drop in s.sky.drops do
                    if s.tick>=drop.ready and length(drop.x-p.x,drop.y-centerY(p))<7 then
                        u.attack,u.heavy=true,nil
                        return u
                    end
                end
            end
        end
        if s.botTier==1 and u.guard and p.ground and s.tick%180<125 then u.guard=nil end
        if not p.code then return u end
        local policy=botDifficulty[s.botTier]
        if p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then
            if policy then p.botLastMove=s.tick end
            p.botRead=nil
            return botDirectional(p,u)
        end
        if p.moveKey or p.held or p.stun>0 or p.hitstop>0 or not active(p) then
            if policy and (p.moveKey or p.held) then p.botLastMove=s.tick end
            clearBotRead(p)
            return u
        end
        local key=proposedAttack(u)
        if not key then
            if p.botRead and s.tick-p.botRead>41 then clearBotRead(p) end
            return u
        end
        if policy and p.botLastMove and s.tick-p.botLastMove<policy.rest and not p.switchAim then
            -- The fighter can still reposition, jump, recover or defend.
            -- Only a fresh offensive request waits. No action is canceled.
            clearBotRead(p)
            return holdAttack(u)
        end
        if not p.botRead then readAttack(s,p,u,key,policy) end
        local delay=if policy then policy.read else 5
        if s.tick-p.botRead>=delay then return botDirectional(p,u) end
        return holdAttack(u)
    end

    -- Server-authoritative casual drops; the engine remains deterministic and
    -- the pre-existing advanced inventory/commerce subsystem is not consulted.
    Sky.catalog={
        {"Prism Blade","melee",4,8,38,12,18},
        {"Comet Raycaster","bolt",5,5,26,42,23},
        {"Thunder Lute","cone",3,6,34,16,28},
        {"Pop Orb","pop",1,10,45,12,40},
        {"Meteor Mallet","melee",2,12,54,13,37},
        {"Gilded Lance","melee",3,7,36,17,24},
        {"Echo Disc","return",1,5,28,38,40},
        {"Frost Scepter","frost",3,5,24,14,28},
        {"Star Sling","arc",3,7,33,36,31},
        {"Bubble Wand","bubble",3,2,26,22,30},
        {"Gale Fan","cone",2,2,35,16,30},
        {"Shock Drum","pulse",1,7,37,13,45},
        {"Prism Parasol","parasol",1,0,0,0,0},
        {"Mirror Badge","mirror",1,0,0,0,0},
        {"Ward Crest","ward",1,0,0,0,0},
        {"Patch Flask","heal",1,0,0,0,0},
        {"Feather Mantle","feather",1,0,0,0,0},
        {"Dash Ribbon","dash",1,0,0,0,0},
        {"Spring Totem","spring",1,0,0,5,0},
        {"Root Seed","seed",1,0,0,7,0},
        {"Beacon Decoy","beacon",1,0,0,5,0},
        {"Gravity Pebble","gravity",1,3,0,12,0},
        {"Glaze Pod","glaze",1,0,0,10,0},
        {"Ember Lantern","ember",1,8,43,6,50},
    }
    Engine.skyCatalog=Sky.catalog
    function Engine.enableSky(s,enabled,seed)
        if enabled then
            s.sky={seed=math.floor(abs(seed or s.id))%2147483646+1,next=480,drops={},effects={},serial=0}
        else s.sky=nil end
    end
    function Sky.random(s,n)
        local v=s.sky
        v.seed=(v.seed*48271)%2147483647
        return 1+v.seed%n
    end
    function Sky.add(s,p,id,kind,x,y,life,r,dx,dy)
        local v=s.sky
        v.serial+=1
        local e={serial=v.serial,item=id,kind=kind,slot=p.slot,x=x,y=y,life=s.tick+life,start=s.tick,
            radius=r or 1,dx=dx or 0,dy=dy or 0}
        table.insert(v.effects,e)
        return e
    end
    function Sky.floor(s,segments,x,ground)
        local best=nil
        for _,r in segments do
            local ascent=s.ringFrame and s.ringFrame.ascent
            -- Unlike an independently swinging deck, a Lava Ascent shelf
            -- moves only with the shared camera. Its ID remains authoritative.
            if r.stable~=false and not r.warning and not r.hazard and (r.gravity or 1)==1 and (not r.moving or ascent)
                and r.b-r.a>=8 and x>=r.a+3 and x<=r.b-3 and (not ground or r.id==ground) then
                local y=floorY(r,x)
                local lava=s.ringFrame and s.ringFrame.lavaY or (s.ringMap and s.ringMap.lavaY)
                local blocked=false
                local f=s.ringFrame
                for _,z in f and f.covers or {} do
                    if z.solid and x>=z.a-3 and x<=z.b+3 and y<z.d and y+3>z.c then blocked=true;break end
                end
                if f and f.v3 then
                    if f.id==74 and abs(x)<=16 and y<=-10 then blocked=true end
                    if f.id==72 and ((x>=-66 and x<=-49 and y<12) or (x>=-44 and x<=-29 and y<12)
                        or (abs(x)<=8 and y>=10 and y<28) or (x>=29 and x<=44 and y<12) or (x>=49 and x<=66 and y<12)) then blocked=true end
                end
                if not blocked and (not lava or y>lava+14) and (not ascent or y<=35) and (not best or y>best.y) then best={id=r.id,y=y,x=x} end
            end
        end
        return best
    end
    function Sky.spawn(s,segments)
        local v=s.sky
        local ascent=s.ringFrame and s.ringFrame.ascent
        local choices={}
        for _,r in segments do
            for _,fraction in {0.2,0.5,0.8} do
                local x=r.a+(r.b-r.a)*fraction
                local spot=Sky.floor(s,segments,x,r.id)
                if spot then
                    local blocked=false
                    for _,p in s.players do
                        if active(p) and abs(p.x-x)<11 and abs(p.y-spot.y)<12 then blocked=true end
                    end
                    if not blocked then
                        -- Do not drop through an overhead platform. On the
                        -- continuous ascent also allow time for the entire
                        -- 1.9-second drop before the deck approaches lava.
                        local top=Sky.floor(s,segments,x)
                        if ascent then
                            if spot.y<s.ringFrame.lavaY+22 then blocked=true end
                            for _,other in segments do
                                if other.id~=spot.id and atX(other,x) then
                                    local y=floorY(other,x)
                                    if y>spot.y+1 and y<=spot.y+29 then blocked=true break end
                                end
                            end
                            if not blocked then table.insert(choices,spot) end
                        elseif top and top.id==spot.id then table.insert(choices,spot) end
                    end
                end
            end
        end
        if #choices==0 then return end
        local spot=choices[Sky.random(s,#choices)]
        v.serial+=1
        local id=Sky.random(s,#Sky.catalog)
        table.insert(v.drops,{serial=v.serial,item=id,x=spot.x,y=spot.y+2,land=spot.y+2,
            born=s.tick,fall=s.tick+72,ready=s.tick+114,expires=s.tick+834,ground=spot.id})
    end
    function Sky.available(p)
        return active(p) and p.stun<=0 and p.hitstop<=0 and not p.ledge and not p.edgeRise
            and not p.moveKey and not p.held and not p.launch and not p.channel and not p.grabbed and not p.grabbing
            and not (p.status and (p.status.freeze or p.status.stun or p.status.sleep or p.status.vortex))
            and (p.action=="idle" or p.action=="jump" or p.action=="fall" or p.action=="run" or p.action=="walk"
                or p.action=="dash" or p.action=="crouch")
    end
    function Sky.aim(p,u)
        local x,y=axis(u.x),axis(u.y)
        if abs(x)<.25 and abs(y)<.5 then x,y=p.face,0 end
        if abs(x)<.25 and abs(y)>=.5 then x=0 end
        local n=max(.001,length(x,y))
        return x/n,y/n
    end
    function Sky.use(s,p,u,throw,segments)
        local h=p.skyHeld
        local row=Sky.catalog[h.item]
        local x,y=Sky.aim(p,u)
        local deploy=not throw and (row[2]=="spring" or row[2]=="seed" or row[2]=="beacon" or row[2]=="glaze" or row[2]=="pulse" or row[2]=="ember")
        local anchor=if deploy then Sky.floor(s,segments,p.x,p.ground) else nil
        if deploy and (not p.ground or not anchor) then return false end
        if row[2]=="feather" and not throw and p.ground then return false end
        h.uses-=1
        p.skyNext=s.tick+max(18,row[7])
        local mode=if throw then "toss" else row[2]
        local g=p.gravity or 1
        local cx,cy=p.x,centerY(p)
        local fx=Sky.add(s,p,h.item,mode,cx,cy,30,row[6],x,y)
        if mode=="heal" then
            p.pct=max(0,p.pct-14)
        elseif mode=="feather" then p.skyFeather=s.tick+135
        elseif mode=="ward" then p.shield=min(SHIELD_MAX,p.shield+25);p.skyWard=s.tick+90
        elseif mode=="dash" then
            p.skyDash=s.tick+9;p.skyDashX=if x==0 then p.face else sign(x)
            p.vx=p.skyDashX*57
        elseif mode=="parasol" or mode=="mirror" then
            p.skyBarrier={kind=mode,expires=s.tick+45,face=if x==0 then p.face else sign(x)}
        elseif mode=="melee" or mode=="cone" or mode=="frost" then
            fx.life=s.tick+max(16,row[7])
            fx.activate=s.tick+if h.item==5 then 14 else 6
            fx.radius=row[6]
        elseif mode=="bolt" or mode=="return" or mode=="arc" or mode=="bubble" or mode=="toss" then
            fx.life=s.tick+if mode=="return" then 90 else 65
            fx.radius=if mode=="bubble" then 2.8 else 1.6
            local speed=if mode=="bolt" then 78 elseif mode=="return" then 52 elseif mode=="bubble" then 20 else 45
            fx.dx=x*speed;fx.dy=y*speed+(if mode=="arc" then 22 elseif mode=="toss" then 18 else 0)
            fx.travel=0
        elseif mode=="pop" then
            fx.life=s.tick+58
            fx.activate=s.tick+37
            fx.dx=x*32;fx.dy=y*26+15*g
        else
            fx.life=s.tick+if mode=="glaze" or mode=="spring" or mode=="seed" then 300 elseif mode=="beacon" or mode=="gravity" then 150 else 52
            fx.activate=s.tick+if mode=="pulse" or mode=="ember" then 33 else 0
            fx.x=if anchor then anchor.x else p.x+x*3
            fx.y=if anchor then anchor.y+1 else p.y+1
            fx.ground=anchor and anchor.id
            if mode=="gravity" then
                fx.y=cy
                fx.activate=s.tick+28
                fx.dx=x*28;fx.dy=18+y*12
            elseif mode=="glaze" then
                local landing=Sky.floor(s,segments,p.x+x*12)
                if landing and abs(landing.y-anchor.y)<10 then
                    fx.x,fx.y,fx.ground=landing.x,landing.y+1,landing.id
                end
                fx.activate=s.tick+24
            elseif mode=="seed" then
                fx.y=anchor.y+9
                fx.radius=7
                fx.platformID=1000000+fx.serial
            end
        end
        if h.uses<=0 or throw then p.skyHeld=nil end
        event(s,"skyUse",p).item=h.item
        return true
    end
    function Sky.input(s,p,u,segments)
        if not s.sky then return u end
        local a,b=u.attack==true,u.heavy==true
        local edgeA,edgeB=a and not p.skyRawAttack,b and not p.skyRawHeavy
        p.skyRawAttack,p.skyRawHeavy=a,b
        if not a then p.skyMaskAttack=nil end
        if not b then p.skyMaskHeavy=nil end
        if p.skyHeld and s.tick>=p.skyHeld.expires then p.skyHeld=nil end
        if Sky.available(p) and not s.grip and not u.guard and not u.special and s.tick>=(p.skyNext or 0) then
            if p.skyHeld and (edgeA or edgeB) then
                -- Existing heavy input throws, existing primary input activates.
                Sky.use(s,p,u,edgeB,segments)
                if edgeA then p.skyMaskAttack=true;p.attackBuffer=0;p.bufferedLeftUp=nil end
                if edgeB then p.skyMaskHeavy=true;p.heavyBuffer=0;p.bufferedRightUp=nil end
            elseif edgeA and not p.skyHeld then
                local chosen=s.sky.claims and s.sky.claims[p.slot]
                local nearest=nil
                for i,d in s.sky.drops do if d.serial==chosen then nearest=i;break end end
                if nearest then
                    local d=table.remove(s.sky.drops,nearest)
                    p.skyHeld={item=d.item,uses=Sky.catalog[d.item][3],expires=s.tick+900}
                    p.skyMaskAttack=true;p.attackBuffer=0;p.bufferedLeftUp=nil
                    p.skyNext=s.tick+12
                    event(s,"skyPickup",p).item=d.item
                end
            end
        elseif p.skyHeld and not p.ledge and not p.edgeRise and not u.guard and not u.special and not p.moveKey and not p.held then
            -- A tap during the item's cadence never leaks a hero basic attack.
            if edgeA then p.skyMaskAttack=true end
            if edgeB then p.skyMaskHeavy=true end
        end
        if p.skyMaskAttack or p.skyMaskHeavy then
            local masked=table.clone(u)
            if p.skyMaskAttack then masked.attack=false end
            if p.skyMaskHeavy then masked.heavy=false end
            return masked
        end
        return u
    end
    function Sky.claim(s,inputs)
        if not s.sky then return end
        local v=s.sky
        v.claims={}
        if s.grip then return end
        for _,d in v.drops do
            if s.tick<d.ready then continue end
            local best=nil
            local distance=7
            for slot,p in s.players do
                local u=inputs[slot]
                if type(u)~="table" or not u.attack or p.skyRawAttack or u.guard or u.special or p.skyHeld
                    or not Sky.available(p) or s.tick<(p.skyNext or 0) or v.claims[slot] then continue end
                local gap=length(p.x-d.x,centerY(p)-d.y)
                if gap<distance or best and abs(gap-distance)<.001 and (d.serial%2+1)==slot then
                    best,distance=slot,gap
                end
            end
            if best then v.claims[best]=d.serial end
        end
    end
    function Sky.hit(s,p,q,e,mode)
        local row=Sky.catalog[e.item]
        local damage=if mode=="toss" then 4 else row[4]
        local direction=sign(e.dx)
        if direction==0 then direction=if q.x>=e.x then 1 else -1 end
        if canHit(q) and damage>0 then
            local before=#s.hits
            hit(s,p,q,"item",{damage=damage,kb=if mode=="toss" then 23 else row[5],growth=.43,
                angle=if mode=="ember" then 76 else 31,dir=direction,stop=3,remote=true,ignoreStatus=true})
            if #s.hits>before then s.hits[#s.hits].sky=true end
        end
        if mode=="frost" and canHit(q) and q.action~="shield" then q.skyFrost=s.tick+90 end
    end
    function Sky.tick(s,segments)
        local v=s.sky
        if not v then return end
        for i=#v.drops,1,-1 do
            local d=v.drops[i]
            local spot=Sky.floor(s,segments,d.x,d.ground)
            if not spot or s.tick>=d.expires then table.remove(v.drops,i)
            else
                d.land=spot.y+2
                d.y=d.land+if s.tick<d.fall then 0 elseif s.tick<d.ready then (d.ready-s.tick)/42*27 else 0
            end
        end
        if s.tick>=v.next then
            if #v.drops < (if #s.players>2 then 2 else 1) then Sky.spawn(s,segments) end
            v.next=s.tick+480+Sky.random(s,241)
        end
    end
    function Sky.world(s,segments)
        local v=s.sky
        if not v then return end
        for _,p in s.players do
            if p.skyDash and p.skyDash>=s.tick and not p.launch and not p.ledge and p.stun<=0 and p.action~="shield" then
                p.vx=p.skyDashX*57
            end
            if p.skyFeather and s.tick<=p.skyFeather and not p.ground and not p.launch and not p.ledge then
                local g=p.gravity or 1
                if g*p.vy < -15 then p.vy+=g*min(5.5,-15-g*p.vy) end
            end
            if p.skyBarrier and p.skyBarrier.expires<s.tick then p.skyBarrier=nil end
            if p.skyFrost and p.skyFrost>=s.tick and p.ground and not p.launch then p.vx*=.92 end
        end
        for i=#v.effects,1,-1 do
            local e=v.effects[i]
            local p=s.players[e.slot]
            local mode=e.kind
            if s.tick>=e.life or not active(p) then table.remove(v.effects,i);continue end
            if mode=="melee" or mode=="cone" or mode=="frost" then
                e.x,e.y=p.x,centerY(p)
                if s.tick>=e.activate and not e.used then
                    e.used=true
                    for _,q in s.players do
                        local dx,dy=q.x-e.x,centerY(q)-e.y
                        local along=dx*e.dx+dy*e.dy
                        if q~=p and along>=0 and along<=e.radius and abs(dx*e.dy-dy*e.dx)<(if mode=="melee" then 5 else 9) then Sky.hit(s,p,q,e,mode) end
                    end
                end
            elseif mode=="bolt" or mode=="return" or mode=="arc" or mode=="bubble" or mode=="toss" then
                if mode=="return" and s.tick-e.start>=34 then
                    local dx,dy=p.x-e.x,centerY(p)-e.y
                    local n=length(dx,dy)
                    if n<4 then table.remove(v.effects,i);continue end
                    e.dx,e.dy=dx/n*62,dy/n*62
                elseif mode=="arc" or mode=="toss" then e.dy-=1.2 end
                local nx,ny=e.x+e.dx*DT,e.y+e.dy*DT
                local first=1
                for _,q in s.players do
                    if q~=p and canHit(q) then first=min(first,sweep(e.x,e.y,nx,ny,q,e.radius,e.radius,false) or 1) end
                end
                if Rules.coverRay(s,p,e.x,e.y,nx,ny,e.radius,first,"sky:"..e.serial) then table.remove(v.effects,i);continue end
                local spent=false
                for _,deflect in v.effects do
                    if deflect.kind=="beacon" and deflect.slot~=p.slot and deflect.life>s.tick then
                        local lo,hi=clip(e.x-deflect.x,nx-e.x,-2,2,0,1)
                        lo,hi=clip(e.y-deflect.y,ny-e.y,-3,3,lo,hi)
                        if lo<=hi then deflect.life=s.tick+1;spent=true;break end
                    end
                end
                if spent then table.remove(v.effects,i);continue end
                for _,q in s.players do
                    if q~=p and canHit(q) and sweep(e.x,e.y,nx,ny,q,e.radius,e.radius,false) then
                        local pass=if mode=="return" and s.tick-e.start>=34 then 2 else 1
                        if e.pass~=pass then
                            e.pass=pass
                            if q.skyBarrier and q.skyBarrier.expires>=s.tick and (e.x-q.x)*q.skyBarrier.face>=-.1 then
                                local reflect=q.skyBarrier.kind=="mirror"
                                q.skyBarrier=nil
                                if reflect then
                                    e.slot=q.slot;e.dx=-e.dx;e.dy=-e.dy;e.pass=nil
                                else spent=true end
                            else
                                Sky.hit(s,p,q,e,mode)
                                if mode~="return" then spent=true end
                            end
                        end
                    end
                end
                if mode=="bubble" then
                    for _,q in s.players do
                        if q~=p and q.moveKey and q.wind and q.frame>=q.wind and pointDistance(nx,ny,q)<6 then spent=true end
                    end
                end
                e.x,e.y=nx,ny
                if spent or abs(nx)>120 or abs(ny)>110 then table.remove(v.effects,i) end
            elseif mode=="pop" then
                if s.tick<e.activate then
                    e.x+=e.dx*DT;e.y+=e.dy*DT;e.dy-=1.7
                    local floor=Sky.floor(s,segments,e.x)
                    if floor and e.y<floor.y+2 then e.y=floor.y+2;e.dy=0;e.dx=0 end
                elseif not e.used then
                    e.used=true
                    for _,q in s.players do if p~=q and pointDistance(e.x,e.y,q)<e.radius then Sky.hit(s,p,q,e,mode) end end
                end
            elseif mode=="pulse" or mode=="ember" then
                if s.tick>=e.activate and not e.used then
                    e.used=true
                    for _,q in s.players do
                        if q~=p and (if mode=="ember" then abs(q.x-e.x)<4 and centerY(q)>e.y-2 and centerY(q)<e.y+18 else pointDistance(e.x,e.y,q)<e.radius) then Sky.hit(s,p,q,e,mode) end
                    end
                end
            elseif mode=="gravity" then
                if s.tick<e.activate then
                    e.x+=e.dx*DT;e.y+=e.dy*DT;e.dy-=1.5
                    local floor=Sky.floor(s,segments,e.x)
                    if floor and e.y<floor.y+2 then e.y=floor.y+2;e.dx,e.dy=0,0 end
                    continue
                end
                for _,q in s.players do
                    if active(q) and not q.ledge and not q.launch and pointDistance(e.x,e.y,q)<e.radius then
                        q.vx=clamp(q.vx+sign(e.x-q.x)*.75,-50,50)
                    end
                end
            elseif mode=="glaze" then
                -- Braking is modified in the locomotion integrator only when
                -- current feet contact the visibly marked, valid ground.
                if s.tick>=e.activate then e.used=true end
            elseif mode=="spring" then
                for _,q in s.players do
                    if active(q) and q.ground and not e.used and abs(q.x-e.x)<e.radius and abs(q.y-e.y)<3 and (q.prevY or q.y)>q.y+.2 then
                        leaveFloor(q);q.vy=68;enter(q,"jump")
                        q.airJump,q.spareJump,q.recovery=q.skyPriorAir,q.skyPriorSpare,q.skyPriorRecovery
                        e.used=true;e.life=s.tick+10
                    end
                end
            elseif mode=="beacon" then
                for _,q in s.players do
                    if q~=p and q.moveKey and q.wind and q.frame>=q.wind and pointDistance(e.x,e.y,q)<5 then e.life=s.tick+1 end
                end
            end
            if e.ground and not Sky.floor(s,segments,e.x,e.ground) then e.life=s.tick+1 end
        end
    end
    function Sky.augment(s,segments,byID)
        if not s.sky then return segments,byID end
        local out=segments
        local lookup=byID
        for _,e in s.sky.effects do
            if e.kind=="seed" and e.platformID and s.tick<e.life and Sky.floor(s,segments,e.x,e.ground) then
                if out==segments then out=table.clone(segments);lookup=table.clone(byID or indexSegments(segments)) end
                local r={id=e.platformID,a=e.x-7,b=e.x+7,c=e.y,d=e.y,oneWay=true,stable=false}
                table.insert(out,r);lookup[r.id]=r
            end
        end
        return out,lookup
    end
    function Sky.glazed(s,p)
        if not s.sky or not p.ground then return false end
        for _,e in s.sky.effects do
            if e.kind=="glaze" and s.tick>=e.activate and s.tick<e.life and p.ground==e.ground
                and abs(p.x-e.x)<e.radius and abs(p.y-e.y)<3 then return true end
        end
        return false
    end
    function Sky.intercept(s,p,q,o,nx,ny,contact)
        if not s.sky or o.burst or o.landBurst or o.lance or o.boomerang or o.pierced
            or not (o.kind=="projectile" or o.kind=="needle" or o.kind=="weapon") then return false end
        local dx,dy=nx-o.x,ny-o.y
        for _,e in s.sky.effects do
            if e.kind=="beacon" and e.slot~=p.slot and e.life>s.tick then
                local a,b=clip(o.x-e.x,dx,-2,2,0,contact or 1)
                a,b=clip(o.y-e.y,dy,-3,3,a,b)
                if a<=b then e.life=s.tick+1;return true end
            end
        end
        local barrier=q.skyBarrier
        if contact and barrier and barrier.expires>=s.tick and (o.x-q.x)*barrier.face>=-.1 then
            q.skyBarrier=nil
            if barrier.kind=="mirror" then
                local e=Sky.add(s,q,2,"bolt",q.x,centerY(q),50,1.6,-o.vx,-o.vy)
                local speed=max(1,length(e.dx,e.dy))
                e.dx,e.dy=e.dx/speed*63,e.dy/speed*63
            end
            return true
        end
        return false
    end
    function Engine.skyFrame(s,viewer)
        if not s.sky then return nil end
        local v=s.sky
        local out={drops={},effects={},held={false,false},utility={false,false}}
        for _,d in v.drops do table.insert(out.drops,table.clone(d)) end
        for _,e in v.effects do
            if e.slot==viewer or not s.players[e.slot].hidden then table.insert(out.effects,table.clone(e)) end
        end
        for i,p in s.players do
            if i==viewer or not p.hidden then
                if p.skyHeld then out.held[i]={item=p.skyHeld.item,uses=p.skyHeld.uses,expires=p.skyHeld.expires} end
                if p.skyBarrier then out.utility[i]={item=if p.skyBarrier.kind=="mirror" then 14 else 13,expires=p.skyBarrier.expires}
                elseif p.skyFeather and p.skyFeather>s.tick then out.utility[i]={item=17,expires=p.skyFeather}
                elseif p.skyWard and p.skyWard>s.tick then out.utility[i]={item=15,expires=p.skyWard}
                elseif p.skyDash and p.skyDash>s.tick then out.utility[i]={item=18,expires=p.skyDash}
                elseif p.skyFrost and p.skyFrost>s.tick then out.utility[i]={item=8,expires=p.skyFrost} end
            end
        end
        return out
    end

    return Engine
end
