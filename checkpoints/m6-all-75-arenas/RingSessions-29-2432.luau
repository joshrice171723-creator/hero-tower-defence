-- Private side-view match authority. This module owns no characters or persistent data.
-- All timing, contacts, knockback and stocks run through the same fixed-step simulation.
return function(Engine,roster,emit,complete,serial,clock,Kits)
    local api={}
    local rooms,joined={},{}
    local counter=serial or 0
    local dt=1/Engine.HZ
    local lessonSeconds=45
    local introSeconds,reserveSeconds,reserveProtection=3,.65,60
    local keys={"jump","attack","heavy","special","guard","Q","E","R","T","extra1"}
    local skill={Q=true,E=true,R=true,T=true,extra1=true}
    local function attack(key) return key=="attack" or key=="heavy" or skill[key] end
    local function integer(n,bound)
        return type(n)=="number" and n>=1 and n<=bound and math.floor(n)==n
    end
    local function axis(n)
        if type(n)~="number" or n~=n then return 0 end
        return math.clamp(n,-1,1)
    end
    local function relay(room,...)
        for _,person in room.members do emit(person,...) end
    end
-- Private series only. One stock count per hero. A new pair is staged after each elimination.
    local indices={}
    for i,row in roster do indices[row.code]=i end
    -- The series loadout is frozen and shared with the next round. Project
    -- the lower HP through SeriesBook's launch curve only for this seat.
    local function tuneOpponent(state,slot)
        state.opponent=slot
        local p=state.players[slot]
        if p.equipped then
            local b=table.clone(p.equipped)
            b.maxHp=(b.maxHp or 0)*.85
            b.health=.18*b.maxHp/(b.maxHp+2600)
            -- Launch mitigation is already projected. The engine scales
            -- raw armor and passive evasion once when resolving each hit.
            b.armor=(b.armor or 0)*.70
            p.equipped=table.freeze(b)
        end
    end
    -- Watch Moves is an explicitly selected no-progression training demo.
    -- Only ordinary engine inputs are generated; no teleport, score, damage,
    -- cooldown, cast, or event is fabricated. Target and camera remain real.
    local function makeShowcase(code)
        local kit=assert(Kits.byCode[code],"Missing showcase kit")
        local moves={}
        local function add(key,label,x,y,air,expected,hold,moveId)
            table.insert(moves,{key=key,label=label,x=x or 0,y=y or 0,air=air,
                expected=expected,hold=hold or 1,moveId=moveId})
        end
        local ground=Kits.ground[code]
        add("attack",ground.Jab.name or "Neutral attack",0,0,false,"Jab")
        add("attack",ground.SideTilt.name or "Side attack",1,0,false,"SideTilt")
        add("attack",ground.UpTilt.name or "Up attack",0,1,false,"UpTilt")
        add("attack",ground.DownTilt.name or "Down attack",0,-1,false,"DownTilt")
        add("heavy",kit.secondary.name,0,0,false,"secondary")
        add("heavy",ground.SideFinish.name,1,0,false,"SideFinish")
        add("heavy",ground.UpFinish.name,0,1,false,"UpFinish")
        add("heavy",ground.DownFinish.name,0,-1,false,"DownFinish")
        add("heavy",if code=="Vesp" then "Hold R (full charge)" else "Charged heavy attack",0,0,false,
            if code=="Vesp" then "Hold R" else kit.secondaryKey or "secondary",
            if code=="Vesp" then 410 else math.max(22,kit.holdDelay or 15)+12)
        add("attack",if code=="Vesp" then "Hold L (full charge)" else "Charged attack",0,0,false,
            if code=="Vesp" then "Hold L" else "basic",
            if code=="Vesp" then 410 else math.max(22,kit.holdDelay or 15)+12)
        add("attack","Air sweep",0,0,true,"Sweep")
        add("attack","Air reach",1,0,true,"Reach")
        add("attack","Air backstrike",-1,0,true,"Backstrike")
        add("attack","Air launcher",0,1,true,"Launcher")
        add("attack","Air spike",0,-1,true,"Spike")
        add("jump","Ground jump",0,0,false,"jump")
        add("jump","Air jump",0,0,true,"doubleJump")
        add("special","Up-special recovery",0,0,true,"special")
        add("guard","Shield",0,0,false,"shield",45)
        add("guard","Parry timing",0,0,false,"parry",10)
        for _,key in {"Q","E","R","T","extra1"} do
            local m=if key=="extra1" then kit.extraSkills and kit.extraSkills[1] else kit.skills[key]
            if m and not m.passive and m.mode~="passive" then
                add(key,m.name,1,0,false,key,if m.mode=="hold" then math.max(22,kit.holdDelay or 15)+12 else 1,m.id)
            end
        end
        return {moves=moves,index=1,phase="ready",elapsed=0,stage="wait",confirmed=false}
    end
    local function showcaseFrame(room)
        local demo=room.showcase
        if not demo then return nil end
        local move=demo.moves[demo.index]
        return {index=math.min(demo.index,#demo.moves),total=#demo.moves,label=move and move.label or "Showcase complete",
            key=move and move.key,moveId=move and move.moveId,status=demo.phase}
    end
    local function available(p)
        return p.respawn==0 and p.stun==0 and p.hitstop==0 and not p.moveKey
            and not p.held and not p.launch and not p.ledge and not p.grabbed
            and (p.shieldLag or 0)==0
    end
    local function showInput(room,i)
        local d=room.showcase
        local s=room.state
        local p,q=s.players[i],s.players[3-i]
        local move=d.moves[d.index]
        local u={manual=true,x=0,y=0,aimX=0,aimY=0}
        if not move then return u end
        if i==2 then
            -- A passive sparring partner walks toward the middle after a hit.
            -- For parry it uses the same real melee input; recovery is genuine.
            if not p.ground and (math.abs(p.x)>55 or p.y<-12) then
                return Engine.bot(s,i)
            end
            if not p.ground or math.abs(q.x-p.x)>15 then
                local approach=Engine.bot(s,i)
                u.x,u.y,u.jump,u.special=approach.x,approach.y,approach.jump,approach.special
            end
            if move.expected=="parry" and d.stage=="parry" and available(p) and p.ground then
                local dx=q.x-p.x
                if math.abs(dx)>9 then u.x=if dx>0 then 1 else -1
                elseif d.actionAge%90==1 then u.attack=true end
            end
            return u
        end
        d.elapsed+=1
        if d.phase=="demonstrated" or d.phase=="unavailable" then return u end
        d.phase="playing"
        local toward=if q.x>=p.x then 1 else -1
        if d.stage=="wait" then
            if not available(p) or not p.ground then
                if not p.ground and (math.abs(p.x)>55 or p.y<-12) then return Engine.bot(s,i) end
                return u
            end
            -- A directional run may prime a dash attack. Let the genuine
            -- locomotion state settle before attempting an ordinary tilt.
            if math.abs(p.vx)>2 or p.dashPhase or p.rushPrimed then
                d.settle=0;return u
            end
            d.settle=(d.settle or 0)+1
            if d.settle<10 then return u end
            if move.expected=="parry" then
                if math.abs(q.x-p.x)>9 then
                    local approach=Engine.bot(s,i)
                    u.x,u.y,u.jump,u.special=approach.x,approach.y,approach.jump,approach.special
                    return u
                end
                d.stage="parry";d.actionAge=0
                return u
            end
            if move.air then d.stage="jump" d.jumpAt=s.tick;u.jump=true return u end
            d.stage="press";d.actionAge=0
        elseif d.stage=="jump" then
            if not p.ground and available(p) and s.tick-d.jumpAt>=8 then d.stage="press";d.actionAge=0 else return u end
        end
        if d.stage=="parry" then
            d.actionAge+=1
            -- Start shield just before the observed opponent attack reaches
            -- its active frames; never fabricate parry or extend its window.
            if q.moveKey=="basic" and q.action=="attack" and q.frame>=math.max(1,(q.wind or 6)-4) and q.frame<=(q.wind or 6)+1 then
                u.guard=true
            end
            return u
        end
        if d.stage=="press" then
            d.actionAge+=1
            u.x=if move.air then move.x*(p.airFacing or p.face) else move.x*toward
            u.y=move.y
            u.aimX,u.aimY=u.x,u.y
            if d.actionAge<=move.hold and not ((move.expected=="Hold R" or move.expected=="Hold L") and (p.charge or 0)>=.99999) then u[move.key]=true
            else
                if move.key=="attack" or move.key=="heavy" or move.key=="Q" or move.key=="E" or move.key=="R" or move.key=="T" or move.key=="extra1" then
                    u.gesture=if move.hold==1 then "tap" else "release"
                end
                d.stage="observe"
            end
        end
        return u
    end
    local function showcaseInput(room,i) return showInput(room,i) end
    local function showcaseObserve(room)
        local d=room.showcase
        local move=d.moves[d.index]
        if not move then return end
        local p=room.state.players[1]
        if d.phase=="demonstrated" or d.phase=="unavailable" then
            d.rest=(d.rest or 0)+1
            if d.rest>=90 then
                d.index+=1;d.elapsed=0;d.rest=0;d.stage="wait";d.confirmed=false;d.settle=0
                d.phase=if d.moves[d.index] then "ready" else "complete"
            end
            return
        end
        -- Only an actual active action or emitted engine event may certify a
        -- move. A requested button press alone is never a demonstration.
        local expected=move.expected
        if expected=="shield" and p.action=="shield" then d.confirmed=true end
        for _,e in room.state.events do
            if e.slot==1 and (expected=="special" and e.kind=="special"
                or expected=="jump" and e.kind=="jump"
                or expected=="doubleJump" and (e.kind=="doubleJump" or e.kind=="thirdJump")
                or e.kind=="vesper" and e.key==expected and e.phase=="fire"
                or (e.kind=="swing" or e.kind=="shot" or e.kind=="signature" or e.kind=="cast")
                    and ((expected==p.floorMove or expected==p.airStrike)
                        or (e.key==expected and (not move.moveId or e.moveId==move.moveId)
                            and (move.hold==1 or move.key~="attack" and move.key~="heavy" or (p.charge or 0)>0)))) then
                d.confirmed=true
            elseif expected=="parry" and e.target==1 and e.kind=="block" and e.parry==true then
                d.confirmed=true
            end
        end
        if d.confirmed and d.elapsed>=35 then
            d.phase="demonstrated";d.rest=0
        elseif d.elapsed>=math.max(480,move.hold+240) then
            d.phase="unavailable";d.rest=0
        end
    end

    local function open(pair,cursor,prior,elapsed)
        counter+=1
        local members,stage=pair.players,pair.stage
        local active,ids,codes={},{},{}
        for i=1,2 do
            active[i]=pair.rows[i][cursor[i]]
            codes[i]=active[i].code
            ids[i]=assert(indices[codes[i]])
        end
        local legacyLava=pair.scenario and pair.scenario.kind=="survive" and pair.scenario.lavaHigh or nil
        local state=Engine.new(stage,codes,not pair.lesson and not pair.onboarding and not pair.scenario and not pair.mastery,legacyLava)
        Engine.enableSky(state,pair.skyDrops==true,counter*58013+stage*75573)
        state.starter=pair.starter==true
        state.aimSeed=(counter*58013+stage*75573)%2147483646+1
        pair.ringReview=pair.ringReview or {{},{}}
        if pair.endgame then
            pair.soloProof=pair.soloProof or {clears=0,total=0}
        end
        -- Independent, server-only quest proof. Never alters fighting rules.
        pair.progressSeats=pair.progressSeats or {{windows=0,lastWindow=-60,hit=false,ringouts=0,damage=0,resultRingouts=0,lostToRival=0},
            {windows=0,lastWindow=-60,hit=false,ringouts=0,damage=0,resultRingouts=0,lostToRival=0}}
        for i=1,2 do
            local rows=pair.ringReview[i]
            rows[cursor[i]]=rows[cursor[i]] or {left=if pair.ringTrio or pair.lesson or pair.onboarding or pair.scenario then 1 else 3,ko=0,used=true}
        end
        local room={key=counter,id=stage,heroes=ids,members=members,
            itemSeq={0,0},nextUse={0,0},pendingUse={},
            ready={},pressed={{},{}},inputs={{manual=true},{manual=true}},edgeAim={{},{}},firstAxis={{},{}},lastSeen={},seen={},wait=0,
            state=state,phase="loading",acc=0,events={},elapsed=elapsed or 0,cursor=cursor,pair=pair,
            intro=prior==nil,countSeconds=if prior then reserveSeconds elseif pair.onboarding or pair.scenario then 1.5 else introSeconds,questHitAt={},resultHitAt={}}
        if pair.lesson then room.lesson={jump=false,recovery=false,step=1} end
        if pair.onboarding then room.onboarding={hit=false,jump=false,recovery=false};pair.onboardingTiming={} end
        if pair.scenario and not prior then pair.scenarioTiming={} end
        if pair.mastery and not prior then
            pair.masteryProof={hits={},combo=0,signature=false,jumpChain=0,tripleJump=false,waypoint=1,damage=0}
            if pair.mastery.targetXs and state.ringMap then state.ringMap.targetXs=pair.mastery.targetXs end
            if pair.mastery.waypoints and state.ringMap then
                state.ringMap.waypoints=pair.mastery.waypoints
                state.ringMap.waypointIndex=1
            end
        end
        if pair.scenario and pair.scenario.kind=="survive" and state.ringMap then
            local d=Kits and pair.scenario.lavaHigh
            if d then state.ringMap.lavaHigh=d end
        end
        if pair.scenario and pair.scenario.kind=="targets" then
            assert(state.ringMap and state.ringMap.targetHP,"target scenario requires actual targets")
            local hp=pair.scenario.targetHP or 1
            state.ringMap.targetHP={hp,hp,hp}
            state.ringMap.targetMaxHP=hp
        end
        if pair.showcase then room.showcase=makeShowcase(codes[1]) end
        for i=1,2 do
            local p=state.players[i]
            Engine.equip(p,active[i].ring)
            if pair.ringTrio or pair.lesson or pair.onboarding or pair.scenario then p.stocks=1 end
            if pair.scenario and i==2 and (not prior or prior.players[2].stocks==0) then
                p.pct=pair.scenario.rivalPct or 0
                if pair.scenario.kind~="ringout" and pair.scenario.kind~="combo" and pair.scenario.kind~="signature" then p.invuln=Engine.HZ*(pair.scenario.limit+5) end
            end
            if pair.onboarding and i==2 and not prior then
                -- Visible starting damage is the beginner scenario's explicit
                -- assist, not an automatic KO or changed weapon damage.
                p.pct=65
            end
            p.cooldownsOnly=pair.campaign or pair.simpleRing
            p.noRevive=pair.arenaV2 and not members[i]
            if pair.arenaV2 then
                state.botTier=pair.tier
            elseif not members[i] and members[3-i] then tuneOpponent(state,i) end
            local last=prior and prior.players[i]
            if last and last.stocks>0 then
                p.pct,p.stocks,p.mp=last.pct,last.stocks,last.mp
                p.cd,p.once,p.seed=last.cd,table.clone(last.once or {}),last.seed
                if p.once.AOre then
                    -- The next room starts at tick zero. Copy the time still owed.
                    p.once.AOre=math.max(0,p.once.AOre-prior.tick)
                end
                if (last.respawn or 0)>0 then
                    p.respawn,p.action,p.frame=last.respawn,"respawn",last.frame
                    p.carryFrom,p.carryTicks=last.carryFrom,last.carryTicks
                    p.x,p.y,p.ground=last.x,last.y,nil
                    p.vx,p.vy=0,0
                end
                -- The opponent changed. Keep the survivor's spent charges.
                if p.code==last.code then p.inventory=last.inventory end
            elseif last and last.stocks==0 then
                -- A selected reserve arrives protected briefly at GO. The
                -- engine's existing attack rule cancels that protection.
                p.invuln=reserveProtection
            end
        end
        rooms[room]=true
        pair.room=room
        for _,p in members do joined[p]=room end
        for i,p in members do
            emit(p,"prep",room.key,stage,ids,i,false,false,cursor)
        end
        return room
    end
    function api.start(pair)
        if pair.room then return end
        open(pair,{1,1},nil,0)
    end
    function api.drop(pair)
        local room=pair.room
        if not room then return end
        for _,p in room.members do
            if joined[p]==room then joined[p]=nil end
        end
        rooms[room]=nil
        pair.room=nil
    end
    function api.disconnect(player)
        local room=joined[player]
        joined[player]=nil
        if room then
            room.pendingUse[if room.members[1]==player then 1 else 2]=nil
            for i,p in room.members do
                if p==player then
                    room.members[i]=nil
                    if room.members[3-i] then tuneOpponent(room.state,i) end
                end
            end
            if not next(room.members) then api.drop(room.pair) end
        end
    end
    local function total(room,i)
        local n=room.state.players[i].stocks
        if room.pair.ringTrio then return #room.pair.rows[i]-room.cursor[i]+n end
        if room.pair.arenaV2 then return n end
        return (3-room.cursor[i])*3+n
    end
    local function advance(room)
        local a,b=total(room,1),total(room,2)
        local s=room.state
        local objective=room.pair.scenario
        if objective then
            local participated=room.pair.progressSeats[1].hit or room.pair.progressSeats[1].windows>=3
            local win=false
            if objective.kind=="survive" then win=a>0 and room.elapsed>=objective.limit*Engine.HZ and participated
            elseif objective.kind=="targets" then
                local hp=s.ringMap and s.ringMap.targetHP
                win=a>0 and hp and hp[1]==0 and hp[2]==0 and hp[3]==0 and participated
            elseif objective.kind=="ringout" then win=a>0 and b==0 and participated
            elseif room.pair.masteryProof then
                local proof=room.pair.masteryProof
                if objective.kind=="combo" then win=a>0 and proof.combo>=objective.goal
                elseif objective.kind=="signature" then win=a>0 and proof.signature
                elseif objective.kind=="traverse" then win=a>0 and proof.waypoint>#objective.waypoints
                elseif objective.kind=="triplejump" then win=a>0 and proof.tripleJump end
            end
            if win then room.pair.scenarioSucceeded=true;s.winner=1;return "done" end
            if a==0 or (b==0 and (objective.kind~="ringout" or not participated))
                or room.elapsed>=objective.limit*Engine.HZ then
                room.pair.scenarioSucceeded=false;s.winner=2;return "done"
            end
        end
        if a==0 or b==0 then
            s.winner=if a==b then 0 elseif a>b then 1 else 2
            return "done"
        end
        if room.pair.endgame and room.elapsed>=room.pair.endgameTimeLimit*Engine.HZ then
            -- An elapsed solo challenge ends as a timed draw. Existing real
            -- stock outcome takes precedence above; no fictitious KO/winner.
            room.pair.soloTimedOut=true
            s.winner=0
            return "done"
        end
        if room.lesson and room.wait>=lessonSeconds then
            -- An unfinished lesson ends as a practice draw, not a fictitious KO.
            s.winner=0
            return "done"
        end
        if s.winner==nil then return "live" end
        local cursor=table.clone(room.cursor)
        for i=1,2 do if s.players[i].stocks==0 then cursor[i]+=1 end end
        rooms[room]=nil
        open(room.pair,cursor,s,room.elapsed)
        return "next"
    end
    function api.receive(player,op,key,a,b,c)
        local room=joined[player]
        if not room or key~=room.key then return end
        local i=if room.members[1]==player then 1 else 2
        if op=="ready" and room.phase=="loading" then
            room.ready[i]=true
            if (room.ready[1] or not room.members[1]) and (room.ready[2] or not room.members[2]) then
                room.phase="count"
                if room.onboarding then room.pair.onboardingTiming.readySeconds=room.wait end
                if room.pair.scenario and not room.pair.scenarioTiming.readySeconds then room.pair.scenarioTiming.readySeconds=room.wait end
                room.wait=0
                room.goAt=clock and clock()+room.countSeconds or nil
                relay(room,"count",key,room.countSeconds,room.intro,room.goAt)
            end
        elseif op=="use" and not room.pair.campaign and not room.pair.simpleRing and room.phase=="fight" then
            -- Only intent crosses the wire. Never accept item stats or targets.
            if room.members[i]~=player or not integer(a,6) or not integer(b,2147483647)
                or type(c)~="string" or #c~=4 or b<=room.itemSeq[i] then return end
            room.itemSeq[i]=b
            if room.pendingUse[i] or room.state.tick<room.nextUse[i] then return end
            room.nextUse[i]=room.state.tick+6
            local held=room.inputs[i]
            local recent=room.state.tick-(room.seen[i] or -100)<=32
            room.pendingUse[i]={slot=a,seq=b,code=c,
                aimWorldX=recent and held.aimWorldX or nil,aimWorldY=recent and held.aimWorldY or nil,
                aimX=recent and held.aimX or nil,aimY=recent and held.aimY or nil}
        elseif op=="input" and room.phase=="fight" and type(a)=="table" then
            if room.showcase or room.pair.capture then return end
            local held=room.inputs[i]
            -- The trusted receiver, never the client, selects human targeting.
            held.manual=true
            held.x,held.y=axis(a.x),axis(a.y)
            local who=room.state.players[i]
            local analog=a.analog==true
            local blocked=not who.ground or who.stun>0 or who.respawn>0 or who.grabbed
                or who.grabbing or who.ledge or who.action=="downed" or a.cancelledButton=="all" or a.guard==true
            local pulse=Engine.strideEdge(held,room.state.tick,held.x,analog,blocked)
            if blocked then held.dashPulse=nil elseif pulse then held.dashPulse=pulse end
            held.analog,held.strideChecked=analog,true
            if held.y<=-.72 and not held.downHeld then
                held.downPressed=true
                held.downHeld=true
            elseif held.y>=-.28 then
                held.downHeld=false
            end
            held.aimX,held.aimY=held.x,held.y
            held.aimWorldX,held.aimWorldY=nil,nil
            local cancel=a.cancelledButton
            if cancel=="all" or (type(cancel)=="string" and attack(cancel)) then
                held.cancelledButton=cancel
                if cancel=="all" then
                    table.clear(room.pressed[i])
                    table.clear(room.firstAxis[i])
                    held.x,held.y=0,0
                    held.aimX,held.aimY=0,0
                    held.downPressed,held.downHeld=nil,false
                else
                    room.pressed[i][cancel]=nil
                    room.firstAxis[i][cancel]=nil
                end
                if cancel=="all" or held.released==cancel then held.released,held.gesture=nil,nil end
                if cancel=="all" or room.edgeAim[i].button==cancel then room.edgeAim[i]={} end
            end
            for _,button in keys do
                local down=a[button]==true and cancel~="all" and cancel~=button
                if attack(button) then
                    if down and not held[button] then
                        held.gesture,held.released=nil,nil
                    elseif held[button] and not down and not cancel and (a.gesture=="tap" or a.gesture=="release") then
                        held.gesture,held.released=a.gesture,button
                    end
                end
                if down and not held[button] then
                    room.pressed[i][button]=true
                    if attack(button) then room.firstAxis[i][button]={x=held.x,y=held.y} end
                    if skill[button] then
                        room.edgeAim[i]={button=button,aimWorldX=held.aimWorldX,aimWorldY=held.aimWorldY,aimX=held.aimX,aimY=held.aimY,valid=true}
                    end
                elseif held[button] and not down and not cancel and attack(button)
                    and (not skill[button] or room.state.players[i].held==button) then
                    room.edgeAim[i]={button=button,aimWorldX=held.aimWorldX,aimWorldY=held.aimWorldY,aimX=held.aimX,aimY=held.aimY,valid=true,up=button}
                end
                held[button]=down
            end
            room.seen[i]=room.state.tick
            if room.pair.arenaV2 and (math.abs(held.x)>.15 or held.jump or held.attack or held.heavy
                or held.Q or held.E or held.R or held.T or held.extra1 or held.special) then
                room.pair.active[i]=true
            end
        end
    end
    -- Easy bots occasionally hesitate or read a fall late. These are normal
    -- movement inputs, not forced knockouts, and do not interrupt active moves.
    local function botInput(room,i)
        if room.idle or (room.lesson and room.wait<8) or (room.onboarding and room.wait<2)
            or (room.pair.scenario and (room.pair.scenario.kind~="ringout" or room.wait<2)) then return {} end
        local state=room.state
        local u=Engine.bot(state,i)
        if not room.pair.arenaV2 or room.pair.tier~=1 or room.pair.training then return u end
        local p=state.players[i]
        if p.ground then
            if room.easyRecovery then room.easyRecovery[i]=nil end
        end
        if p.moveKey or p.held or p.stun>0 or p.hitstop>0 or p.respawn>0 or p.ledge
            or p.action=="attackCharge" or p.action=="heavyCharge" or p.action=="skillCharge" then
            return u
        end
        if p.ground then
            -- Short hesitation windows leave openings without changing damage or speed.
            if (state.tick+room.key*29+i*37)%149<20 then
                u.x,u.y=0,0
                u.attack,u.heavy,u.Q,u.E,u.R,u.T,u.extra1=nil,nil,nil,nil,nil,nil,nil
                u.guard=nil
            end
        elseif math.abs(p.x)>62 or p.y*(p.gravity or 1)<-35 then
            room.easyRecovery=room.easyRecovery or {}
            local read=room.easyRecovery[i]
            if not read then
                local seed=((room.key*58013+state.tick*75573+i*19313)%2147483646+1)*48271%2147483647
                local delay=if seed%3==0 then 23+seed%10 else 2+seed%6
                read={at=state.tick,delay=delay}
                room.easyRecovery[i]=read
            end
            if state.tick-read.at<read.delay then
                -- Late jump/special input allows a naturally missed recovery.
                u.jump,u.special=nil,nil
            end
        end
        return u
    end
    -- Studio-only automated capture uses the same directional controls and
    -- physics as a real match. No position edits, forged hits, forced victory,
    -- accelerated timers or client-authored reward claims.
    local function scenarioDemoInput(room)
        local state=room.state
        local p,q=state.players[1],state.players[2]
        local def=room.pair.scenario
        local frame=state.tick+1
        local u={manual=true}
        if def.kind=="ringout" then
            local dx,dy=q.x-p.x,q.y-p.y
            if p.ledge then u.y=1
            elseif not p.ground and math.abs(p.x)>45 then
                u.x=if p.x>0 then -1 else 1;u.jump=p.airJump and p.buttons%2==0;u.special=not p.airJump and p.recovery
            elseif math.abs(dx)<11 and math.abs(dy)<7 then u.x=if dx>0 then 1 else -1;u.heavy=frame%2==1;u.gesture="tap"
            else u.x=if dx>0 then 1 else -1;u.jump=dy>7 and p.buttons%2==0 end
        elseif def.kind=="survive" then
            local dx=-p.x
            u.x=if math.abs(dx)>7 then math.sign(dx) else 0
            u.jump=frame%90==3 or (not p.ground and p.vy<12 and p.airJump and p.buttons%2==0)
            if p.ledge then u.y=1 end
        elseif def.kind=="targets" then
            -- Derive the exact target geometry using the current server frame
            -- from the previous tick. At tick zero, wait until it exists.
            local target
            for _,z in Engine.objectiveTargets(state) do
                if state.ringMap.targetHP[z.index]>0 then target=z;break end
            end
            if target then
                local dx,dy=target.x-p.x,target.y-p.y-4
                if p.ledge then u.y=1
                elseif math.abs(dx)>8 and math.abs(dy)>8 then u.x=math.sign(dx);u.jump=dy>12 and p.buttons%2==0
                elseif math.abs(dx)>8 then u.x=math.sign(dx);if math.abs(dx)<30 then u.attack=frame%2==1;u.gesture="tap" end
                elseif math.abs(dy)>5 then u.x=if math.abs(dx)>2 then math.sign(dx) else 0;u.y=math.sign(dy);u.attack=frame%2==1;u.gesture="tap"
                else u.x=if math.abs(dx)>2 then math.sign(dx) else 0;u.attack=frame%2==1;u.gesture="tap" end
                if not p.ground and math.abs(p.x)>50 then u.x=if p.x>0 then -1 else 1;u.special=not p.airJump and p.recovery end
            end
        end
        if math.abs(u.x or 0)>.15 or u.jump or u.attack or u.heavy or u.special then room.pair.active[1]=true end
        return u
    end

    local function input(room,i)
        if room.pair.capture and room.pair.scenario and i==1 then return scenarioDemoInput(room) end
        if room.showcase then return showcaseInput(room,i) end
        if not room.members[i] then return botInput(room,i) end
        if room.state.tick-(room.seen[i] or 0)>32 then
            room.inputs[i]={manual=true}
            table.clear(room.pressed[i])
            table.clear(room.firstAxis[i])
            room.edgeAim[i]={}
            return {manual=true,cancelledButton="all"}
        end
        local a=table.clone(room.inputs[i])
        room.inputs[i].dashPulse=nil
        room.inputs[i].downPressed=nil
        room.inputs[i].cancelledButton=nil
        for _,key in keys do
            if room.pressed[i][key] then
                a[key]=true
                local first=room.firstAxis[i][key]
                if first then
                    a.x=first.x
                    if key=="attack" or key=="heavy" then a.strikeY=first.y end
                end
            end
        end
        table.clear(room.firstAxis[i])
        table.clear(room.pressed[i])
        if a.released and not a[a.released] then
            room.inputs[i].gesture,room.inputs[i].released=nil,nil
        else a.gesture=nil end
        local edge=room.edgeAim[i]
        if edge.valid and (not edge.up or not a[edge.up]) then
            a.aimWorldX,a.aimWorldY,a.aimX,a.aimY=edge.aimWorldX,edge.aimWorldY,edge.aimX,edge.aimY
            edge.valid=false
        end
        a.released=nil
        return a
    end
    local function frame(p,ringMap)
        local lip=p.ledge or p.edgeRise
        local hasGrave,ownGrave=false,false
        for _,grave in p.graves or {} do
            hasGrave=true
            if grave.slot==p.slot then ownGrave=true break end
        end
        return {x=p.x,y=p.y,vx=p.vx,vy=p.vy,face=p.face,action=p.action,frame=p.frame,
            gravity=ringMap and p.gravity,gateAt=ringMap and p.gateAt,hookAt=ringMap and p.hookAt,
            charge=p.charge,pct=p.pct,stocks=p.stocks,invuln=p.invuln,stun=p.stun,
            respawn=p.respawn,carryFrom=p.carryFrom,carryTicks=p.carryTicks,ground=p.ground,airJump=p.airJump,recovery=p.recovery,
            shield=p.shield,hitstop=p.hitstop,code=p.code,mp=p.mp,maxMp=p.maxMp,cd=table.clone(p.cd or {}),status=table.clone(p.status or {}),
            hidden=p.status and p.status.stealth~=nil or false,form=p.form,formRange=p.formRange,
            toggle=table.clone(p.toggle or {}),channel=p.channel,hasGrave=hasGrave,ownGrave=ownGrave,
            castId=p.castId,moveKind=p.moveKind,
            dashPhase=p.dashPhase,rushStrike=p.rushStrike,rushDir=p.rushDir,
            floorMove=p.floorMove,crouching=p.crouching,standStrike=p.standStrike,
            floorOption=p.floorOption,quickLanding=p.quickLanding,
            edgeLean=p.ground and p.edgeLean,ledgeX=lip and lip.x,ledgeY=lip and lip.y*(p.gravity or 1),
            mantle=p.edgeRise and math.clamp(p.frame/p.edgeRise.duration,0,1),
            airStrike=p.airStrike,airReach=p.airReach,grabbing=p.grabbing,grabbed=p.grabbed,
            moveKey=p.moveKey,moveId=p.moveId,alt=p.alt,manual=p.manual,moveTheme=p.moveTheme,moveStyle=p.moveStyle,wind=p.wind,total=p.total,targetX=p.targetX,targetY=p.targetY,aimX=p.aimX,aimY=p.aimY,castLeft=p.castLeft,castTotal=p.castTotal}
    end
    -- Send only presentation fields. Simulation tables may hold private references.
    local function visible(list,concealed,viewer)
        local result={}
        for _,q in list or {} do
            if q.kind=="companion" and (q.slot==concealed or q.veiled and q.slot~=viewer) then continue end
            table.insert(result,{parentId=q.parentId,form=q.form,illusion=q.illusion,immune=q.immune,
                id=q.id,slot=q.slot,code=q.code,owner=q.owner,kind=q.kind,side=q.side,
                x=q.x,y=q.y,vx=q.vx,vy=q.vy,face=q.face,moveId=q.moveId,key=q.key,theme=q.theme,
                radius=q.radius,life=q.life,hp=q.hp,maxHp=q.maxHp,strike=q.strike,action=q.action,
                targetX=q.targetX,targetY=q.targetY,style=q.style,power=q.power,charge=q.charge})
        end
        return result
    end
    local function snapshot(room)
        local s=room.state
        local lesson=room.lesson
        local remaining
        if lesson then
            -- These are authored cues, not physics changes or client claims.
            lesson.step=if room.wait>=20 or (lesson.recovery and room.wait>=4) then 3
                elseif room.wait>=8 or (lesson.jump and room.wait>=1) then 2 else 1
            remaining=math.max(0,lessonSeconds-room.wait)
        end
        local objective
        if room.pair.scenario then
            local def=room.pair.scenario
            local targets=0
            if def.kind=="targets" and s.ringMap and s.ringMap.targetHP then
                for _,hp in s.ringMap.targetHP do if hp<=0 then targets+=1 end end
            end
            objective={kind=def.kind,headline=def.headline,remaining=math.max(0,math.ceil(def.limit-room.elapsed/Engine.HZ)),targets=targets,rivals=total(room,2)}
            if room.pair.masteryProof then
                local m=room.pair.masteryProof
                objective.current=if def.kind=="combo" then m.combo elseif def.kind=="traverse" then math.min(m.waypoint-1,#def.waypoints) elseif def.kind=="triplejump" then m.jumpChain elseif m.signature then 1 else 0
                objective.goal=def.goal or (def.waypoints and #def.waypoints) or 1
                objective.tip=def.tip
                objective.damage=math.round(m.damage*10)/10
            end
        end
        local coaching=if room.onboarding then
            (if room.wait>20 then 0 elseif room.onboarding.hit then 3 elseif room.onboarding.jump then 2 else 1) else nil
        -- The new stages share their mechanism state with both fighters.
        -- Per-fighter values stay in the visible frame so stealth still masks them.
        local ringMap=if room.id>=8 then s.ringMap else nil
        local players={frame(s.players[1],ringMap),frame(s.players[2],ringMap)}
        for i,p in players do
            p.chatOwner=room.members[i] and room.members[i].UserId
            if not p.hidden then room.lastSeen[i]={x=p.x,y=p.y,face=p.face} end
        end
        local shots,fields=visible(s.shots),visible(s.fields)
        for i,person in room.members do
            local rival=3-i
            local others,events,companions=players,room.events,visible(s.pets,nil,i)
            if players[rival].hidden then
                -- Keep public stocks and damage. Withhold movement and aim from
                -- the rival until reveal, even between two 30 Hz snapshots.
                local last=room.lastSeen[rival] or {x=0,y=0,face=1}
                local hidden=players[rival]
                others=table.clone(players)
                others[rival]={code=hidden.code,x=last.x,y=last.y,face=last.face,vx=0,vy=0,
                    action="out",frame=1,concealed=true,hidden=true,charge=0,shield=0,
                    stocks=hidden.stocks,pct=hidden.pct,invuln=0,respawn=0,stun=0,hitstop=0,status={}}
                events={}
                for _,e in room.events do
                    if (e.slot~=rival and e.target~=rival) or e.kind=="stop" then table.insert(events,e) end
                end
                companions=visible(s.pets,rival,i)
            end
            local owner=s.players[i]
            emit(person,"frame",room.key,{id=s.id,time=s.time,tick=s.tick,winner=s.winner,events=events,ringMap=ringMap,
                sky=Engine.skyFrame(s,i),items=Engine.itemFrame(owner),itemSeq=room.itemSeq[i],itemNotice=owner.itemNotice,
                shots=shots,pets=companions,fields=fields,players=others,total={total(room,1),total(room,2)},
                lesson=lesson and lesson.step,coaching=coaching,objective=objective,remaining=remaining,showcase=showcaseFrame(room),
                endgame=room.pair.endgame,soloTotal=room.pair.soloProof and room.pair.soloProof.total,
                soloClears=room.pair.soloProof and room.pair.soloProof.clears,soloSecondsRemaining=room.pair.endgame and math.max(0,math.ceil(room.pair.endgameTimeLimit-room.elapsed/Engine.HZ))})
            owner.itemNotice=nil
        end
        room.events={}
    end
    function api.update(elapsed)
        for room in rooms do
            room.wait+=elapsed
            if room.phase=="loading" then
                if room.wait>100 then
                    rooms[room]=nil
                    complete(room.pair,0,"timeout")
                end
            elseif room.phase=="count" then
                -- The timer starts only at the last matching ready packet.
                -- The first frame is sent before any authoritative input tick.
                local due=if room.goAt then clock()>=room.goAt else room.wait>=room.countSeconds
                if due then
                    room.phase="fight"
                    room.wait=0
                    snapshot(room)
                end
            elseif room.phase=="fight" then
                room.acc+=math.min(elapsed,.15)
                while room.acc>=dt do
                    room.acc-=dt
                    local controls={input(room,1),input(room,2)}
                    if room.pair.scenario and not room.pair.scenarioTiming.firstAttackSeconds then
                        local u=controls[1]
                        if u.attack or u.heavy or u.Q or u.E or u.R or u.T or u.extra1 then room.pair.scenarioTiming.firstAttackSeconds=room.elapsed/Engine.HZ end
                    end
                    if room.onboarding and not room.pair.onboardingTiming.firstAttackSeconds then
                        local u=controls[1]
                        if u.attack or u.heavy or u.Q or u.E or u.R or u.T or u.extra1 then
                            room.pair.onboardingTiming.firstAttackSeconds=room.elapsed/Engine.HZ
                        end
                    end
                    for i,order in room.pendingUse do controls[i].itemOrder=order end
                    table.clear(room.pendingUse)
                    local stockBefore={room.state.players[1].stocks,room.state.players[2].stocks}
                    local rivalStocksBefore=if room.pair.endgame then stockBefore[2] else nil
                    Engine.step(room.state,controls)
                    if room.showcase then showcaseObserve(room) end
                    -- Meaningful participation requires a real damaging contact
                    -- or three active human simulation windows separated by >=60 ticks.
                    -- Stale inputs already return a neutral control in input().
                    for i=1,2 do
                        local u=controls[i]
                        local proof=room.pair.progressSeats[i]
                        if room.members[i] and proof.windows<3 and (room.elapsed-proof.lastWindow)>=60
                            and (math.abs(u.x or 0)>.15 or u.jump or u.attack or u.heavy or u.Q or u.E
                                or u.R or u.T or u.extra1 or u.special) then
                            proof.windows+=1
                            proof.lastWindow=room.elapsed
                        end
                    end
                    -- A rescue leaves the count unchanged. The active rival
                    -- receives credit only when a stock has been consumed.
                    local book=room.pair.ringReview
                    for i=1,2 do
                        local current=book[i][room.cursor[i]]
                        local remaining=room.state.players[i].stocks
                        if remaining<current.left then
                            local opponent=book[3-i][room.cursor[3-i]]
                            opponent.ko+=current.left-remaining
                            current.left=remaining
                        end
                    end
                    local rivalConsumed=if rivalStocksBefore then rivalStocksBefore-room.state.players[2].stocks else 0
                    local soloProof=room.pair.soloProof
                    local proof=room.pair.masteryProof
                    if proof then
                        local def=room.pair.mastery
                        if def.kind=="traverse" then
                            local marker=def.waypoints[proof.waypoint]
                            local fighter=room.state.players[1]
                            if marker and fighter.stocks>0 and (fighter.x-marker.x)^2+(fighter.y-marker.y)^2<=marker.r^2 then
                                proof.waypoint+=1
                                room.state.ringMap.waypointIndex=proof.waypoint
                            end
                        end
                    end
                    for _,event in room.state.events do
                        if proof then
                            local def=room.pair.mastery
                            if event.kind=="hit" and event.target==1 and (event.damage or 0)>0 then proof.damage+=event.damage end
                            if event.kind=="ringAction" and event.slot==1 and event.action=="magma" then proof.damage+=event.damage or 0 end
                            if event.kind=="hit" and event.slot==1 and event.target==2 and (event.damage or 0)>0 then
                                if def.kind=="combo" then
                                    table.insert(proof.hits,room.elapsed+1)
                                    while proof.hits[1] and room.elapsed+1-proof.hits[1]>def.window do table.remove(proof.hits,1) end
                                    proof.combo=math.max(proof.combo,#proof.hits)
                                elseif def.kind=="signature" and event.key==def.skillKey then proof.signature=true end
                            end
                            if def.kind=="triplejump" and event.slot==1 then
                                if event.kind=="jump" then proof.jumpChain=1
                                elseif event.kind=="doubleJump" and proof.jumpChain==1 then proof.jumpChain=2
                                elseif event.kind=="thirdJump" and proof.jumpChain==2 then proof.jumpChain=3;proof.tripleJump=true end
                            end
                        end
                        if room.pair.scenario then
                            local timing=room.pair.scenarioTiming
                            if event.kind=="hit" and event.slot==1 and event.target==2 and (event.damage or 0)>0 then
                                timing.firstHitSeconds=timing.firstHitSeconds or (room.elapsed+1)/Engine.HZ
                            elseif event.kind=="ko" and event.slot==2 then
                                timing.firstKOSeconds=timing.firstKOSeconds or (room.elapsed+1)/Engine.HZ
                            elseif event.kind=="ringAction" and event.slot==1 and event.action=="targetBreak" then
                                timing.firstTargetSeconds=timing.firstTargetSeconds or (room.elapsed+1)/Engine.HZ
                            end
                        end
                        if room.pair.scenario and room.pair.scenario.kind=="targets" and event.kind=="ringAction" and event.slot==1
                            and (event.action=="targetHit" or event.action=="targetBreak") then
                            room.pair.progressSeats[1].hit=true
                        end
                        -- Separate endgame proof: real player launch + actual
                        -- enemy stock consumed. Each reserve starts fresh.
                        if soloProof and room.members[1] then
                            if event.kind=="hit" and event.slot==1 and event.target==2
                                and (event.damage or 0)>0 and math.abs(event.vx or 0)+math.abs(event.vy or 0)>0 then
                                room.soloHitAt=room.state.tick
                            elseif event.kind=="ko" and event.slot==2 and rivalConsumed>0
                                and event.stocks==room.state.players[2].stocks then
                                local limit=#room.pair.rows[2]
                                soloProof.total=math.min(limit,soloProof.total+rivalConsumed)
                                if room.soloHitAt and room.state.tick-room.soloHitAt<=300 then
                                    soloProof.clears=math.min(soloProof.total,soloProof.clears+rivalConsumed)
                                end
                                rivalConsumed=0
                                room.soloHitAt=nil
                            end
                        end
                        -- Result/defeat proof includes actual bot attacks as well as
                        -- human attacks; it is independent of the human quest counter.
                        if event.kind=="hit" and (event.slot==1 or event.slot==2)
                            and event.target==3-event.slot and (event.damage or 0)>0
                            and math.abs(event.vx or 0)+math.abs(event.vy or 0)>0 then
                            room.resultHitAt[event.target]=room.state.tick
                        end
                        -- Count only an authoritative rival-hit launch followed
                        -- by a real ringout within five seconds; self-falls do not count.
                        if event.kind=="hit" and (event.slot==1 or event.slot==2)
                            and event.target==3-event.slot and (event.damage or 0)>0
                            and room.members[event.slot] then
                            local proof=room.pair.progressSeats[event.slot]
                            proof.hit=true
                            -- Source damage is Smash percent, not HP. Use only
                            -- authoritative resolved positive rival hits.
                            if event.damage<1000000 and event.damage==event.damage then
                                proof.damage=math.min(1000000,proof.damage+event.damage)
                            end
                            if math.abs(event.vx or 0)+math.abs(event.vy or 0)>0 then
                                room.questHitAt[event.target]=room.state.tick
                            end
                        elseif event.kind=="ko" and (event.slot==1 or event.slot==2) then
                            local rival=3-event.slot
                            local at=room.questHitAt[event.slot]
                            if room.members[rival] and at and room.state.tick-at<=300 then
                                local proof=room.pair.progressSeats[rival]
                                proof.ringouts=math.min(3,proof.ringouts+1)
                            end
                            room.questHitAt[event.slot]=nil
                            local resultAt=room.resultHitAt[event.slot]
                            local remaining=room.state.players[event.slot].stocks
                            if resultAt and room.state.tick-resultAt<=300
                                and stockBefore[event.slot]>remaining and event.stocks==remaining then
                                local consumed=stockBefore[event.slot]-remaining
                                if room.members[rival] then
                                    local proof=room.pair.progressSeats[rival]
                                    proof.resultRingouts=math.min(10,proof.resultRingouts+consumed)
                                end
                                if room.members[event.slot] then
                                    local proof=room.pair.progressSeats[event.slot]
                                    proof.lostToRival=math.min(3,proof.lostToRival+consumed)
                                end
                            end
                            room.resultHitAt[event.slot]=nil
                        end
                        table.insert(room.events,event)
                        if room.onboarding and event.kind=="ko" and event.slot==2 then
                            local timing=room.pair.onboardingTiming
                            timing.firstKOSeconds=timing.firstKOSeconds or room.state.tick/Engine.HZ
                        end
                        if room.onboarding and event.slot==1 then
                            if event.kind=="hit" and event.target==2 and (event.damage or 0)>0 then
                                room.onboarding.hit=true
                                local timing=room.pair.onboardingTiming
                                timing.firstHitSeconds=timing.firstHitSeconds or room.state.tick/Engine.HZ
                            end
                            if event.kind=="jump" then room.onboarding.jump=true end
                            if event.kind=="doubleJump" or event.kind=="thirdJump" or event.kind=="special" then room.onboarding.recovery=true end
                        end
                        if room.lesson and event.slot==1 then
                            if event.kind=="jump" then room.lesson.jump=true end
                            if event.kind=="doubleJump" or event.kind=="thirdJump" or event.kind=="special" then
                                room.lesson.recovery=true
                            end
                        end
                    end
                    -- A rival that reached a safe platform and recovered is
                    -- no longer a launch victim. Later self-falls get no credit.
                    if soloProof then
                        local rival=room.state.players[2]
                        if rival.ground and rival.stun<=0 and (rival.hitstop or 0)<=0 then
                            room.soloHitAt=nil
                        end
                    end
                    for i,player in room.state.players do
                        if player.ground and player.stun<=0 and (player.hitstop or 0)<=0 then room.resultHitAt[i]=nil end
                    end
                    if proof and room.pair.mastery.kind=="triplejump" and room.state.players[1].ground and not proof.tripleJump then proof.jumpChain=0 end
                    room.elapsed+=1
                    room.pair.matchSeconds=room.elapsed/Engine.HZ
                    local result=advance(room)
                    if result=="next" then break end
                    local won=result=="done"
                    if won or room.state.tick%2==0 then snapshot(room) end
                    if won then
                        room.phase="ended"
                        room.wait=0
                        break
                    end
                end
            elseif room.phase=="ended" then
                rooms[room]=nil
                room.pair.room=nil
                for _,p in room.members do joined[p]=nil end
                complete(room.pair,room.state.winner)
            end
        end
    end
    return api
end
