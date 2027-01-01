-- Match rules for the ten illustrated stages. Positions are world studs. The
-- simulator advances in fixed ticks. Only scalar state and flipAt go on the wire.
return function(Stage,Hero,enter,leaveFloor,land,event)
    local Rules={}
    local abs,max,min,sign,clamp,sqrt=math.abs,math.max,math.min,math.sign,math.clamp,math.sqrt
    local function live(p)
        return p.stocks>0 and p.respawn==0
    end
    local function pinned(s,p)
        local k=p.status
        return p.stun>0 or p.hitstop>0 or p.travel or p.gale or p.ledge or p.edgeRise
            or s.grip or p.grabbed or p.grabbing or p.action=="downed"
            or k and (k.root or k.freeze or k.stun or k.sleep or k.vortex)
    end
    local function mark(s,p,action,point,index)
        local e=event(s,"ringAction",p)
        e.action,e.index=action,index
        if point then e.x,e.y=point.x,point.y end
        return e
    end
    local function close(p,z,r)
        return (p.x-z.x)^2+(p.y+4*p.gravity-z.y)^2<=r*r
    end
    local function ease(u)
        return u*u*(3-2*u)
    end

    function Rules.new(id)
        if Stage.regional(id) then
            local hp=Stage.regional(id).mechanicConfig.targetHP
            return {id=id,crumbleAt={},brokenAt={},breakHP={},regionalHits={},targetHP={hp,hp,hp}}
        end
        if id<8 or id>17 then return nil end
        local m={id=id}
        if id==13 then m.tilt=0 end
        if id==17 then m.flipAt={-100,-100} end
        return m
    end

    -- Preserve the previous sampled shape for carry(). Change the next shape
    -- only after recording that contact. Weight vanishes when a rider jumps.
    function Rules.advance(s)
        local m=s.ringMap
        if Stage.regional(s.id) then
            local region=Stage.regional(s.id)
            for _,v in region.segments do
                local key=tostring(v.id)
                local at=m.crumbleAt[key]
                if at and s.time-at>=6 then m.crumbleAt[key]=nil end
                local broken=m.brokenAt[key]
                if broken and s.time-broken>=6 then
                    m.brokenAt[key],m.breakHP[key],m.regionalHits["deck"..key]=nil,nil,nil
                end
                if v.kind=="falling" and not m.crumbleAt[key] then
                    for _,p in s.players do
                        if live(p) and p.ground==v.id then m.crumbleAt[key]=s.time break end
                    end
                end
            end
        end
        if s.id==13 then
            local pivot=(Stage.design(s.id).parts.pivot[1]-836)*160/1672
            local torque=0
            for _,p in s.players do
                if live(p) and p.ground then torque+=p.x-pivot end
            end
            local target=clamp(torque*.16,-9,9)
            m.tilt+=clamp((target-m.tilt)*.046,-.14,.14)
            if abs(m.tilt)<.001 then m.tilt=0 end
        end
        local f=Stage.frame(s.id,s.time,m)
        if f.ball and m.icePass~=f.ball.pass then
            m.icePass=f.ball.pass
            m.passNumber=(m.passNumber or 0)+1
        end
        -- This derived table exists for one simulation tick only. In
        -- particular, replicated state never contains the segment meshes.
        s.ringFrame=f
        return f
    end

    -- Rivergate channels are local stage velocities; no global wind.
    -- Only grounded fighters in shallow channels receive horizontal flow.
    -- The waterfall affects airborne bodies inside its marked rectangle.
    function Rules.current(frame,p)
        local vx,vy=0,0
        if not frame or not frame.channels then return vx,vy end
        for _,z in frame.channels do
            if p.x<z.a or p.x>z.b or p.y<z.c-.2 or p.y>z.d then continue end
            if p.ground then vx+=z.vx else vy+=z.vy end
        end
        return vx,vy
    end
    local function operateValve(s,p,z)
        local m=s.ringMap
        if s.time<(m.waterLock or 0) then return end
        m.waterLock=s.time+2.5
        if s.id==24 then
            m.waterPrevious=m.waterBranch or 1
            m.waterBranch=3-m.waterPrevious
            m.waterReady=s.time+.45
        else
            m.waterPressure=if z.id==1 then 10 else -10
            m.waterChanged=s.time
        end
        mark(s,p,"regionValve",z,z.id)
    end

    -- Crown Meadow: persistent local cover. Trellises are shot-only;
    -- fortified barriers also stop body crossings. Hits never damage a
    -- cover twice during the same cast.
    local function coverDamage(s,p,z,token)
        local m=s.ringMap
        m.coverHP=m.coverHP or {}
        m.coverHits=m.coverHits or {}
        local slotKey=tostring(z.id)..":"..tostring(p.slot)
        local key=token or tostring(p.castId or s.tick)
        if m.coverHits[slotKey]==key or (m.coverHP[z.id] or z.hp)<=0 then return end
        m.coverHits[slotKey]=key
        local hp=max(0,(m.coverHP[z.id] or z.hp)-1)
        m.coverHP[z.id]=hp
        z.hp=hp
        mark(s,p,if hp==0 then "regionBreak" else "regionCrack",{x=(z.a+z.b)/2,y=(z.c+z.d)/2},z.id)
    end
    function Rules.coverRay(s,p,x,y,nx,ny,radius,limit,token)
        local f=s.ringFrame
        if not f or not f.covers then return false end
        local function slab(origin,delta,lo,hi,first,last)
            if abs(delta)<.00001 then
                if origin<lo or origin>hi then return 1,0 end
                return first,last
            end
            local a,b=(lo-origin)/delta,(hi-origin)/delta
            return max(first,min(a,b)),min(last,max(a,b))
        end
        local best,first=nil,limit
        for _,z in f.covers do
            if z.hp<=0 then continue end
            local a,b=slab(x,nx-x,z.a-radius,z.b+radius,0,first)
            a,b=slab(y,ny-y,z.c-radius,z.d+radius,a,b)
            if a<=b and a<=first then best,first=z,a end
        end
        if not best then return false end
        if best.solid then coverDamage(s,p,best,token) end
        return true
    end
    function Rules.coverBody(s,p,oldX,oldY)
        for _,z in s.ringFrame.covers do
            if not z.solid or z.hp<=0 then continue end
            local bottom,top=min(p.y,oldY),max(p.y,oldY)+6.6
            if bottom>=z.d or top<=z.c then continue end
            local left,right=z.a-2,z.b+2
            local dx=p.x-oldX
            if dx>0 and oldX<=left and p.x>left then p.x,p.vx=left,0
            elseif dx<0 and oldX>=right and p.x<right then p.x,p.vx=right,0 end
            if p.ground then
                local floor=s.ringFrame.byID[p.ground]
                if floor and floor.a<=p.x and p.x<=floor.b then
                    p.y=floor.c+(floor.d-floor.c)*(p.x-floor.a)/(floor.b-floor.a)
                elseif p.x~=oldX+dx then leaveFloor(p) end
            end
        end
    end

    -- Resolve switches against an active attack shape. It is safe to call
    -- this multiple times for a swing because each switch latches on contact.
    function Rules.strike(s,p,touches,ranged)
        local f,m=s.ringFrame,s.ringMap
        if not f or not live(p) then return end
        if Stage.regional(s.id) then
            if f.waterValves then
                for _,z in f.waterValves do
                    if z.ready and touches(z,z.r) then operateValve(s,p,z);break end
                end
            end
            if f.covers and not ranged then
                for _,z in f.covers do
                    if z.hp<=0 then continue end
                    local x=(z.a+z.b)/2
                    local r=(z.b-z.a)/2
                    for _,y in {z.c+1,(z.c+z.d)/2,z.d-1} do
                        if touches({x=x,y=y},r) then coverDamage(s,p,z);break end
                    end
                end
            end
            -- One persistent contact per distinct active cast. Both melee and
            -- projectile ray tests use the existing strike path.
            local cast=tostring(p.slot)..":"..tostring(p.castId or s.tick)
            for _,seg in f.segments do
                if seg.mechanic=="breakable" then
                    local key=tostring(seg.id)
                    local z={x=(seg.a+seg.b)/2,y=(seg.c+seg.d)/2}
                    if not m.brokenAt[key] and m.regionalHits["deck"..key]~=cast and touches(z,3.8) then
                        m.regionalHits["deck"..key]=cast
                        m.breakHP[key]=(m.breakHP[key] or 2)-1
                        if m.breakHP[key]<=0 then
                            m.brokenAt[key]=s.time
                            mark(s,p,"regionBreak",z,seg.id)
                        else mark(s,p,"regionCrack",z,seg.id) end
                    end
                end
            end
            for _,z in f.targets or {} do
                local key="target"..z.index
                if z.hp>0 and m.regionalHits[key]~=cast and touches(z,z.r) then
                    m.regionalHits[key]=cast
                    m.targetHP[z.index]=math.max(0,m.targetHP[z.index]-1)
                    z.hp=m.targetHP[z.index]
                    mark(s,p,if z.hp==0 then "targetBreak" else "targetHit",z,z.index)
                end
            end
            return
        end
        if f.brakeOpen and touches(f.wheel,f.wheel.r) then
            m.brakeCycle,f.brakeOpen=f.cycle,false
            mark(s,p,"brake",f.wheel)
        elseif f.ball and f.reverseAllowed and touches(f.ball,3.5) then
            -- Reflect the virtual clock. Cosine keeps exactly the same
            -- position at contact while reversing the rolling direction.
            m.iceBias=-2*s.time-(m.iceBias or 0)
            m.iceReversed=math.floor((s.time+m.iceBias)/4)
            m.icePass,m.passNumber=m.iceReversed,m.passNumber+1
            f.reverseAllowed,f.returned=false,true
            p.iceMark=m.passNumber
            mark(s,p,"return",f.ball)
        elseif f.drainOpen then
            for i,z in f.valves do
                if touches(z,z.r) then
                    m.drainCycle,m.drainAt,f.drainOpen=f.cycle,s.time,false
                    mark(s,p,"drain",z,i)
                    break
                end
            end
        elseif f.inkReady then
            for i,z in f.rings do
                if touches(z,z.r) then
                    m.inkAt,m.inkSide,f.inkReady=s.time,i,false
                    mark(s,p,"ink",z,i)
                    break
                end
            end
        elseif f.starReady and touches(f.star,f.star.r) then
            m.reverseAt,m.reverseCount,f.starReady=s.time,(m.reverseCount or 0)+1,false
            mark(s,p,"reverse",f.star)
        elseif f.flips then
            for i,z in f.pivots do
                -- The hinges sit below the end of each paddle. Their striking
                -- rim reaches the deck and accepts a normal low weapon sweep.
                local rim={x=z.x,y=z.y+z.r*.90}
                if f.flips[i].ready and (touches(z,z.r) or touches(rim,z.r)) then
                    m.flipAt[i],f.flips[i].ready=s.time,false
                    mark(s,p,"pivot",z,i)
                end
            end
        end
    end
    function Rules.ray(s,p,x,y,tx,ty,width)
        local dx,dy=tx-x,ty-y
        local length=max(.00001,dx*dx+dy*dy)
        Rules.strike(s,p,function(z,r)
            local u=clamp(((z.x-x)*dx+(z.y-y)*dy)/length,0,1)
            return (x+u*dx-z.x)^2+(y+u*dy-z.y)^2<=(r+width)^2
        end,true)
    end
    function Rules.unarmed(s,p,m)
        if not m or p.frame<m.first or p.frame>m.last or p.stun>0 or p.hitstop>0 then return end
        Rules.strike(s,p,function(z,r)
            local x,y=(z.x-p.x)*p.face,(z.y-p.y)*p.gravity
            return (x-clamp(x,-m.back,m.reach))^2+(y-clamp(y,m.lower,m.upper))^2<=r*r
        end)
    end

    -- Use the discrete flight equation of the engine, which applies gravity
    -- before advancing position. A player can still steer away, jump or dodge.
    local function flight(p,target,seconds,dy)
        local ticks=max(1,math.floor(seconds*60+.5))
        local t=ticks/60
        leaveFloor(p)
        p.vx=(target.x-p.x)/t
        p.vy=(target.y-p.y+dy)/t+1.25*(ticks+1)
        p.ringDrift,p.ringAim=ticks,sign(p.vx)
        p.hopAt,p.jumpBuffer,p.launch=nil,0,false
    end
    local function release(s,p,f,direction)
        local a,b=f.landings[1],f.landings[2]
        local i=if direction<0 then 1 elseif direction>0 then 2
            elseif (p.x-a.x)^2+(p.y-a.y)^2<=(p.x-b.x)^2+(p.y-b.y)^2 then 1 else 2
        local z=f.landings[i]
        s.ringMap.hookSlot,p.hookAt=nil,nil
        local rise=max(0,z.y-p.y)
        local t=max(.57,sqrt(2*(rise+5)/150)+sqrt(2*5/150),abs(z.x-p.x)/73)
        -- Aim one step below the line so the swept contact catches it.
        flight(p,z,t,-.5)
        enter(p,"jump")
        local e=mark(s,p,"release",f.hook,i)
        e.vx,e.vy,e.targetX,e.targetY=p.vx,p.vy,z.x,z.y
    end
    local function abandon(s,p)
        if p.hookAt then s.ringMap.hookSlot,p.hookAt=nil,nil end
        if p.gateAt then
            s.ringMap.gateSlot,s.ringMap.gateExit=nil,nil
            p.gateAt,p.gateX,p.gateY,p.gateFrom=nil,nil,nil,nil
        end
    end
    local function hook(s,p,f,x,jump)
        if p.hookAt then
            p.x,p.y,p.vx,p.vy=f.hook.x,f.hook.y-4,0,0
            p.jumpBuffer,p.specialBuffer=0,0
            if jump or s.time-p.hookAt>=1.2-1e-6 then
                release(s,p,f,if jump and abs(x)>.15 then sign(x) else 0)
            end
            return true
        end
        if not jump or p.ground or p.vy>=0 or p.hookSpent or s.ringMap.hookSlot
            or not close(p,f.hook,5) then return false end
        leaveFloor(p)
        p.hookAt,p.hookSpent,s.ringMap.hookSlot=s.time,true,p.slot
        p.x,p.y,p.vx,p.vy=f.hook.x,f.hook.y-4,0,0
        p.ringDrift,p.hopAt,p.launch=nil,nil,false
        p.jumpBuffer,p.specialBuffer=0,0
        enter(p,"fall")
        mark(s,p,"hook",f.hook)
        return true
    end
    local function gate(s,p,f,jump)
        local m=s.ringMap
        if not p.gateAt then
            local start=if p.gravity==1 then 1 else 2
            local gate=f.gates[start]
            if not jump or not p.ground or m.gateSlot or p.gateSpent
                or (p.gateReady or 0)>s.tick or not close(p,gate,gate.r) then return false end
            m.gateSlot,m.gateExit=p.slot,3-start
            p.gateAt,p.gateX,p.gateY,p.gateFrom=s.time,p.x,p.y,p.gravity
            p.gateSpent,p.hopAt,p.launch=true,nil,false
            leaveFloor(p)
            enter(p,"jump")
            mark(s,p,"cross",gate,m.gateExit)
        end
        p.jumpBuffer,p.specialBuffer,p.vx,p.vy=0,0,0,0
        local age=s.time-p.gateAt
        if age<.5-1e-6 then return true end
        local exit=m.gateExit
        local z=f.landings[exit]
        local dest=f.byID[if exit==2 then 4 else 3]
        local t=clamp(age-.5,0,1)
        local blend=ease(t)
        local start=p.gateFrom
        local cy=p.gateY+4*start
        -- Interpolate the body center, so switching the sole at the midpoint
        -- cannot snap the hurtbox through an incoming attack.
        p.gravity=-start
        p.x=p.gateX+(z.x-p.gateX)*blend+start*3.5*math.sin(math.pi*t)
        p.y=cy+(dest.c+4*p.gravity-cy)*blend-4*p.gravity
        if t>=1-1e-6 then
            p.x=z.x
            land(p,dest)
            enter(p,"idle")
            mark(s,p,"arrive",f.gates[exit],exit)
            abandon(s,p)
        end
        return true
    end
    function Rules.ride(s,p,x)
        local f=s.ringFrame
        if not f or not (f.hook or f.gates) then return false end
        if pinned(s,p) or p.moveKey or p.action=="dodge" or p.action=="attack" or p.action=="heavy"
            or p.action=="heavyCharge" or p.action=="special" or p.shieldLag>0 then
            abandon(s,p)
            return false
        end
        if f.hook then return hook(s,p,f,x,p.jumpBuffer==7) end
        return gate(s,p,f,p.jumpBuffer==7)
    end

    local function shove(s,p,f)
        local z,m=f.ball,s.ringMap
        if not p.ground or s.time<2 or f.returned or p.iceMark==m.passNumber then return end
        -- Measure from the rolling disk to the fighter's entire standing
        -- segment, including on the high banks where the contact tilts.
        if (z.x-p.x)^2+(z.y-clamp(z.y,p.y,p.y+8))^2>(z.r+1.5)^2 then return end
        p.iceMark,p.vx,p.iceDrift=m.passNumber,z.dir*51,12
        mark(s,p,"shove",z).vx=p.vx
    end
    local function magma(s,p,f)
        if f.ascent then
            if p.y>f.lavaY or abs(p.x)>80 or s.tick<(p.magmaReady or 0) then return end
            p.magmaReady=s.tick+48
            local damage,vy=Hero.ascentMagma(s,p)
            local e=mark(s,p,"magma")
            e.y,e.damage,e.vy=f.lavaY,damage,vy
            return
        end
        if p.y>f.lavaY or abs(p.x)>80 or p.magmaCycle==f.cycle then return end
        p.magmaCycle=f.cycle
        p.pct+=5
        if p.code then Hero.interrupt(s,p) end
        leaveFloor(p)
        p.hopAt,p.launch,p.vy,p.vx=nil,false,86,clamp(p.vx,-24,24)
        enter(p,"jump")
        local e=mark(s,p,"magma")
        e.y,e.damage,e.vy=f.lavaY,5,p.vy
    end
    local function flick(s,p,f)
        local deck=f.byID[p.ground]
        if not deck or deck.surface~=1 or not f.flick or p.flickCycle==f.cycle then return end
        local weight=clamp((f.tailRoot.x-p.x)/(f.tailRoot.x-f.tail.x),0,1)
        p.flickCycle=f.cycle
        leaveFloor(p)
        p.vx,p.vy=15+44*weight,40+43*weight
        p.ringDrift,p.ringAim,p.launch,p.hopAt=24,1,false,nil
        if not p.moveKey then enter(p,"jump") end
        local e=mark(s,p,"flick")
        e.vx,e.vy=p.vx,p.vy
    end

    local function ricochet(s,p,f)
        if not p.launch or (p.bumps or 0)>=2 then return end
        for i,z in f.bumpers do
            local dx,dy=p.x-z.x,p.y+4-z.y
            local distance=sqrt(dx*dx+dy*dy)
            if distance>z.r+2 then
                if p.lastBumper==i then p.lastBumper=nil end
                continue
            end
            if p.lastBumper==i or distance<.001 then continue end
            local nx,ny=dx/distance,dy/distance
            local approach=p.vx*nx+p.vy*ny
            if approach>=0 then continue end
            -- v' = v - 2(v·n)n. No radial magnetism, damage or stun.
            p.vx,p.vy=p.vx-2*approach*nx,p.vy-2*approach*ny
            p.ringDrift,p.ringAim=10,sign(p.vx)
            p.lastBumper,p.bumps=i,(p.bumps or 0)+1
            local e=mark(s,p,"bumper",z,i)
            e.vx,e.vy=p.vx,p.vy
            break
        end
    end
    local function pinball(s,p,f)
        local deck=f.byID[p.ground]
        if not deck then ricochet(s,p,f) return end
        p.bumps,p.lastBumper=nil,nil
        if deck.surface<3 then return end
        local i=deck.surface-2
        local start=s.ringMap.flipAt[i]
        if not f.flips[i].fire or (if i==1 then p.westAt else p.eastAt)==start then return end
        if i==1 then p.westAt=start else p.eastAt=start end
        local target=f.bumpers[if abs(p.x)<22 then 2 elseif i==1 then 1 else 3]
        flight(p,target,max(.40,abs(target.x-p.x)/84),-4)
        p.launch=true
        if not p.moveKey then enter(p,"jump") end
        local e=mark(s,p,"flip",f.pivots[i],i)
        e.vx,e.vy,e.targetX,e.targetY=p.vx,p.vy,target.x,target.y
    end
    function Rules.finish(s)
        local f=s.ringFrame
        for _,p in s.players do
            if not live(p) then
                abandon(s,p)
                continue
            end
            if p.ground then
                p.hookSpent,p.ringDrift=nil,nil
                if p.gateSpent then p.gateReady,p.gateSpent=s.tick+150,nil end
            end
            if p.stun>0 then
                abandon(s,p)
                p.ringDrift,p.iceDrift=nil,nil
            end
            if p.hitstop>0 or p.travel or p.gale or s.grip then continue end
            if Stage.regional(s.id) then
                local deck=f.byID[p.ground]
                if f.mechanic=="slippery" and deck and p.stun<=0 then p.iceDrift=2 end
                if f.wind and f.wind~=0 and not p.ground and not pinned(s,p) then
                    p.vx=clamp(p.vx+f.wind/60,-110,110)
                end
                if deck and deck.mechanic=="bounce" and not pinned(s,p) then
                    leaveFloor(p)
                    p.vy=f.config.bounce
                    p.launch,p.hopAt=false,nil
                    enter(p,"jump")
                    local e=mark(s,p,"regionBounce",{x=p.x,y=p.y},deck.id)
                    e.vy=p.vy
                end
            end
            if f.lavaY and p.invuln<=0 then
                magma(s,p,f)
            elseif f.ball and p.invuln<=0 then
                shove(s,p,f)
            elseif f.flick and not pinned(s,p) then
                flick(s,p,f)
            elseif f.flips and (not p.ground or not pinned(s,p)) then
                pinball(s,p,f)
            end
        end
        s.ringFrame=nil
    end

    -- Ordinary braking would erase a long arc within a few frames. Preserve
    -- the initial speed unless the player steers against it or spends a move.
    function Rules.sail(p,x,accel)
        if p.ground and p.iceDrift then
            p.iceDrift-=1
            if p.iceDrift<=0 then p.iceDrift=nil end
            return min(accel,if x*p.vx<0 then 150 else 36)
        end
        p.iceDrift=nil
        if p.ringDrift then
            if p.ground or p.stun>0 or p.action=="special" or p.action=="dodge" or x*p.ringAim<-.25 then
                p.ringDrift=nil
                return accel
            end
            p.ringDrift-=1
            if p.ringDrift<=0 then p.ringDrift=nil end
            return 0
        end
        return accel
    end

    -- City movement and ledge probes use gravity-relative coordinates.
    -- This view is never used for weapon targeting or projectile travel.
    function Rules.lanes(segments,gravity)
        local out,byID={},{}
        for _,seg in segments do
            if seg.gravity~=gravity then continue end
            local lane=seg
            if gravity==-1 then
                lane=table.clone(seg)
                lane.c,lane.d,lane.gravity=-seg.c,-seg.d,1
            end
            out[#out+1],byID[lane.id]=lane,lane
        end
        return out,byID
    end
    function Rules.edge(fn,s,p,u,segments,byID)
        if s.id~=15 then return fn(s,p,u,segments,byID) end
        local lanes,lookup=Rules.lanes(segments,p.gravity)
        if p.gravity==1 then return fn(s,p,u,lanes,lookup) end
        local first=#s.events+1
        local oldMove=p.moveKey
        p.y,p.vy,p.gravity=-p.y,-p.vy,1
        local held=fn(s,p,u,lanes,lookup)
        p.y,p.vy,p.gravity=-p.y,-p.vy,-1
        if p.moveKey and not oldMove then
            if p.aimY then p.aimY=-p.aimY end
            if p.targetY then p.targetY=-p.targetY end
        end
        for i=first,#s.events do
            local e=s.events[i]
            e.y=-e.y
            if e.targetY then e.targetY=-e.targetY end
        end
        return held
    end
    function Rules.botLane(p,q,segments)
        local view=Rules.lanes(segments,p.gravity)
        if p.gravity==-1 then
            p,q=table.clone(p),table.clone(q)
            p.y,p.vy,p.gravity=-p.y,-p.vy,1
            q.y,q.vy=-q.y,-q.vy
        end
        return p,q,view
    end
    local function tap(p)
        return not bit32.btest(p.buttons,1)
    end
    local function aimAt(s,p,z)
        local dx=z.x-p.x
        p.switchAim={x=z.x,y=z.y,tick=s.tick}
        return {x=sign(dx)*.27,attack=not bit32.btest(p.buttons,2),aimWorldX=z.x,aimWorldY=z.y}
    end
    local function approachGate(p,z,f,u)
        local dx=z.x-p.x
        local x=clamp((dx-p.vx*abs(p.vx)/(p.ground and 670 or 436))/6,-1,1)
        local deck=f.byID[p.ground]
        if not deck then
            return {x=x,jump=u.jump,special=u.special}
        end
        local tip=if dx>0 then deck.b else deck.a
        local transfer=(z.x-tip)*sign(dx)>0 and abs(tip-p.x)<6
        return {x=x,jump=(close(p,z,z.r-.4) or transfer) and tap(p)}
    end
    function Rules.bot(s,slot,u)
        local p,q=s.players[slot],s.players[3-slot]
        if s.winner~=nil or not live(p) or pinned(s,p) then return u end
        if p.moveKey or p.held then
            if p.switchAim and s.tick-p.switchAim.tick<24 and p.action=="attackCharge" then
                u.aimWorldX,u.aimWorldY=p.switchAim.x,p.switchAim.y
                u.attack=nil
            end
            return u
        end
        p.switchAim=nil
        local f=Stage.frame(s.id,s.time,s.ringMap)
        local m=s.ringMap
        if f.covers and p.ground and live(q) and not u.edgeReturn then
            local direction=sign(q.x-p.x)
            for _,z in f.covers do
                local edge=if direction>0 then z.a else z.b
                local gap=(edge-p.x)*direction
                if gap>=0 and gap<12 and (q.x-edge)*direction>0 and p.y<z.d and p.y+6.6>z.c then
                    return {x=direction,jump=tap(p)}
                end
            end
        end
        if f.gates then
            if p.gateAt then return {} end
            if live(q) and p.gravity~=q.gravity and not m.gateSlot and not p.gateSpent
                and (p.gateReady or 0)<=s.tick then
                return approachGate(p,f.gates[if p.gravity==1 then 1 else 2],f,u)
            end
        elseif f.hook then
            if p.hookAt then
                local side=if q.x<0 then -1 else 1
                return {x=side,jump=s.time-p.hookAt>.22 and tap(p)}
            elseif not m.hookSlot and not p.ground and not p.hookSpent and p.vy<0 and close(p,f.hook,5) then
                return {jump=tap(p)}
            end
        elseif f.ball and s.time>=1.7 and p.ground and (p.x-f.ball.x)*f.ball.dir>0
            and abs(p.x-f.ball.x)<21 and abs(p.y+4-f.ball.y)<16 then
            if f.reverseAllowed and abs(p.x-f.ball.x)<12 and math.floor(s.time/4)%3==slot then
                return aimAt(s,p,f.ball)
            end
            return {x=-f.ball.dir,jump=tap(p)}
        elseif f.ascent then
            -- An already committed legal edge rescue takes priority over climbing.
            if p.ledge or p.edgeRise or u.edgeReturn then return u end
            -- Look ahead for an overlapping higher landing within the normal
            -- shortest-jump envelope. The CPU jumps or recovers like a player.
            if p.y<f.lavaY+17 or p.ground and p.y<f.lavaY+24 then
                local best,goal=math.huge,nil
                for _,deck in f.segments do
                    local dy=deck.c-p.y
                    if dy>3 and dy<=14 then
                        local x=clamp(p.x,deck.a+2,deck.b-2)
                        local gap=abs(x-p.x)
                        if gap<=20 then
                            local score=gap*2+abs(dy-9)
                            if score<best then best,goal=score,x end
                        end
                    end
                end
                if goal then
                    local jump=p.ground or p.airJump
                    return {x=clamp((goal-p.x)/9,-1,1),jump=jump and tap(p),special=not jump and p.recovery}
                end
                return {x=clamp(-p.x/30,-1,1),jump=(p.ground or p.airJump) and tap(p),special=not p.ground and not p.airJump and p.recovery}
            end
        elseif f.lavaY and f.phase>=4 and f.phase<13 then
            if f.drainOpen then
                local z=f.valves[if p.x<0 then 1 else 2]
                if close(p,z,9) then return aimAt(s,p,z) end
            end
            local high=if f.drained then -12.4 else 8.7
            if p.y<high+3 and (p.ground or p.vy<5) and (p.ground or p.airJump or p.recovery) then
                local x=if p.x<0 then -32 else 30
                local jump=p.ground or p.airJump
                return {x=clamp((x-p.x)/12,-1,1),jump=jump and tap(p),special=not jump}
            end
        elseif f.flips and p.ground then
            local deck=f.byID[p.ground]
            if deck and deck.surface>2 then
                local i=deck.surface-2
                if f.flips[i].ready and close(p,f.pivots[i],11) then return aimAt(s,p,f.pivots[i]) end
                if f.flips[i].age<.78 then return {} end
            end
        elseif f.inkReady and p.ground and s.time<1.8 and slot==2 then
            local z=f.rings[if p.x<0 then 1 else 2]
            if abs(z.x-p.x)<8 then return aimAt(s,p,z) end
            return {x=sign(z.x-p.x)}
        elseif f.brakeOpen and p.ground and close(p,f.wheel,10) then
            return aimAt(s,p,f.wheel)
        elseif f.starReady and p.ground and close(p,f.star,9) and abs(q.x-p.x)>10 then
            return aimAt(s,p,f.star)
        end
        return u
    end
    return Rules
end
