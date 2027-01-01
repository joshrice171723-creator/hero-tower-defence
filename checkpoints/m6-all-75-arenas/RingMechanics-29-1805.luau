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
            local region=Stage.layout(s.id,m) or Stage.regional(s.id)
            if m.v3 and s.id==75 then
                local x,v,aim=m.cargoX or 0,m.cargoV or 14,m.cargoAim or 1
                v+=clamp(aim*14-v,-.45,.45)
                x=clamp(x+v/60,-26,26)
                if x*aim>=26 then aim=-aim end
                m.cargoX,m.cargoV,m.cargoAim=x,v,aim
            elseif m.v3 and s.id==82 then
                m.strain=m.strain or {};m.strainAt=m.strainAt or {};m.strainRiders=m.strainRiders or {}
                for _,p in s.players do
                    local deck=if live(p) then p.ground else nil
                    if (deck==4 or deck==5) and m.strainRiders[p.slot]~=deck and not m.strainAt[deck] then
                        m.strain[deck]=(m.strain[deck] or 0)+1
                        if m.strain[deck]>=3 then m.strainAt[deck]=s.time;mark(s,p,"regionStrain",{x=p.x,y=p.y},deck) end
                    end
                    m.strainRiders[p.slot]=deck
                end
            elseif m.v3 and s.id==63 then
                local riders=0
                for _,p in s.players do if live(p) and p.ground==3 then riders+=1 end end
                local target=-math.min(10,riders*6)
                local prior=m.pontoonOffset or 0
                m.pontoonOffset=prior+clamp((target-prior)*.045,-.12,.12)
            elseif m.v3 and s.id==64 then
                local weight=0
                for _,p in s.players do
                    if live(p) and p.ground and p.ground>=501 and p.ground<=506 then weight+=math.max(.35,1-math.abs(p.x)/45) end
                end
                local target=math.min(12,weight*8)
                local prior=m.ropeSag or 0
                m.ropeSag=prior+clamp((target-prior)*.065,-.15,.15)
            elseif m.v3 and s.id==59 then
                m.glyphContacts=m.glyphContacts or {}
                for _,p in s.players do
                    local on=if live(p) and p.ground==1 and p.x>=-51 and p.x<=-39 then 1 elseif live(p) and p.ground==2 and p.x>=39 and p.x<=51 then 2 else 0
                    if on~=0 and m.glyphContacts[p.slot]~=on then
                        if m.glyphFirst and m.glyphAt and s.time-m.glyphAt<6 and m.glyphFirst~=on then
                            m.glyphOpen=s.time+6;m.glyphFirst=nil;m.glyphAt=nil
                            mark(s,p,"regionGlyphGate",{x=0,y=11})
                        else m.glyphFirst=on;m.glyphAt=s.time;mark(s,p,"regionGlyph",{x=p.x,y=p.y},on) end
                    end
                    m.glyphContacts[p.slot]=on
                end
            elseif m.v3 and s.id==60 then
                local y=m.liftY or -7
                if m.liftTarget then
                    y+=clamp(m.liftTarget-y,-16/60,16/60)
                    if abs(y-m.liftTarget)<.001 then
                        if m.liftTarget==-7 then m.liftTarget=nil;m.liftDwell=nil
                        elseif not m.liftDwell then m.liftDwell=s.time+3
                        elseif s.time>=m.liftDwell then m.liftTarget=-7;m.liftDwell=nil end
                    end
                end
                m.liftY=y
            elseif m.v3 and s.id==53 then
                m.heat=m.heat or {0,0}
                for _,p in s.players do
                    local exposed=live(p) and p.ground==1 and math.abs(p.x)<=23
                    local delta=if exposed then 1/(60*3) else -1/(60*1.1)
                    m.heat[p.slot]=clamp((m.heat[p.slot] or 0)+delta,0,1)
                end
            elseif m.v3 and s.id==55 then
                local occupied=false
                for _,p in s.players do if live(p) and p.ground==3 and math.abs(p.x)<=18 then occupied=true;break end end
                local progress=m.sandProgress or 0
                if progress<1 then m.sandProgress=clamp(progress+(if occupied then 1/(60*2.8) else -1/(60*1.3)),0,1) end
            elseif m.v3 and s.id==50 then
                if s.time>=(m.cablePause or 0) then m.cableTime=(m.cableTime or 0)+1/60 end
            elseif m.v3 and s.id==52 then
                local torque=0
                for _,p in s.players do
                    if live(p) and p.ground==5 then torque+=clamp(p.x/38,-1,1) end
                end
                local target=clamp(torque*16,-16,16)
                local prior=m.bladeTilt or 0
                m.bladeTilt=prior+clamp((target-prior)*.05,-.23,.23)
            elseif m.v3 and s.id==40 then
                m.floeX=m.floeX or {[3]=0,[4]=0}
                m.floeV=m.floeV or {[3]=0,[4]=0}
                m.floeRiders=m.floeRiders or {}
                for _,p in s.players do
                    local deck=live(p) and p.ground or nil
                    if (deck==3 or deck==4) and m.floeRiders[p.slot]~=deck then
                        m.floeV[deck]=clamp(m.floeV[deck]+p.vx*.26,-14,14)
                    end
                    m.floeRiders[p.slot]=deck
                end
                for _,i in {3,4} do
                    m.floeV[i]*=.985
                    local x=clamp(m.floeX[i]+m.floeV[i]/60,-7,7)
                    if abs(x)>=7 then m.floeV[i]=0 end
                    m.floeX[i]=x
                end
                local gap=4+m.floeX[4]-m.floeX[3]
                if gap<0 then
                    m.floeX[3]+=gap/2;m.floeX[4]-=gap/2
                    m.floeV[3],m.floeV[4]=0,0
                end
            elseif m.v3 and s.id==41 then
                local v=m.sphereV or 25
                local x=(m.sphereX or 0)+v/60
                if abs(x)>=61 then x=clamp(x,-61,61);v=-v end
                m.sphereX,m.sphereV=x,v
            end
            for _,v in region.segments do
                if v.kind=="raft" then
                    local dir=m.raftDir or 1
                    local position=m.raftX or 0
                    local driving=false
                    for _,p in s.players do
                        if live(p) and p.ground==v.id and dir*(p.x-position)>=6 then driving=true;break end
                    end
                    local target=if driving then dir*13 else 0
                    local velocity=m.raftV or 0
                    velocity+=clamp(target-velocity,-.65,.65)
                    position=clamp(position+velocity/60,-17,17)
                    if position*dir>=17 then dir=-dir;velocity=0 end
                    m.raftDir,m.raftX,m.raftV=dir,position,velocity
                elseif v.kind=="leaf" then
                    m.leafTilt=m.leafTilt or {}
                    local torque=0
                    local mid=(v.a+v.b)/2
                    for _,p in s.players do
                        if live(p) and p.ground==v.id then torque+=clamp((p.x-mid)/((v.b-v.a)/2),-1,1) end
                    end
                    local prior=m.leafTilt[v.id] or 0
                    local target=clamp(torque*6,-6,6)
                    m.leafTilt[v.id]=prior+clamp((target-prior)*.08,-.2,.2)
                end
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
        if frame and frame.byID then
            local deck=frame.byID[p.ground]
            if frame.beltSpeed and p.ground==2 then vx=frame.beltSpeed end
            if deck and deck.mechanic=="downhill" then
                vx=-math.sign(deck.d-deck.c)*math.min(19,math.abs((deck.d-deck.c)/(deck.b-deck.a))*26)
            end
        end
        if frame and frame.aetherRings and not p.ground then
            for _,z in frame.aetherRings do
                if p.x>=z.a and p.x<=z.b and p.y>=z.c and p.y<=z.d then vy=198;break end
            end
        end
        if frame and frame.thermal and not p.ground and math.abs(p.x)<=8 and p.y>=-27 and p.y<=57 then vy=205 end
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
    local function plantAction(s,p,z)
        local m=s.ringMap
        if s.id==30 and not m.vineAt then
            m.vineAt=s.time
            m.vineSide=if p.x<z.x then -1 else 1
        elseif s.id==31 then
            m.pollenReady=m.pollenReady or {}
            m.pollenUntil=m.pollenUntil or {}
            if s.time<(m.pollenReady[z.id] or 0) then return end
            m.pollenReady[z.id]=s.time+8
            m.pollenUntil[z.id]=s.time+5
        elseif s.id==32 then
            local current=m.thornSide or 1
            if m.thornAt and s.time>=m.thornAt then current=m.thornNext or current end
            if z.id~=current or m.thornAt and s.time<m.thornAt+.8 then return end
            m.thornSide=current;m.thornNext=3-current;m.thornAt=s.time+1.5
        else return end
        mark(s,p,"regionPlant",z,z.id)
    end
    function Rules.friction(frame,p,x)
        local deck=frame and frame.byID[p.ground]
        if not deck then return 1 end
        if deck.mechanic=="slick" or deck.mechanic=="slickSlope" then return if x==0 or p.vx*x<0 then .18 else .65 end
        if deck.mechanic=="rough" then return if x==0 or p.vx*x<0 then 1.55 else 1 end
        return 1
    end
    function Rules.airFactor(frame,p)
        if frame and frame.petalActive and not p.ground and abs(p.x)<=13 and p.y>=-2 and p.y<=40 then return .68 end
        return 1
    end
    function Rules.groundFactor(frame,p)
        if frame and frame.shadows and p.ground and p.y>-9 then
            for _,z in frame.shadows do if p.x>=z.a and p.x<=z.b and p.y<=z.d then return 1 end end
            return .76
        end
        if not frame or not frame.pollen or not p.ground then return 1 end
        for _,z in frame.pollen do
            if p.x>=z.a and p.x<=z.b and p.y>=z.c-.2 and p.y<=z.d then return .6 end
        end
        return 1
    end
    local function doorAction(s,p,z)
        local m=s.ringMap
        local open=m.doorOpen or 1
        if m.doorAt and s.time>=m.doorAt then open=m.doorNext or open end
        if z.id==open or m.doorAt and s.time<m.doorAt+.8 then return end
        m.doorOpen=open;m.doorNext=z.id;m.doorAt=s.time+1
        mark(s,p,"regionDoor",{x=z.x,y=z.y},z.id)
    end
    local function coverDamage(s,p,z,token)
        if z.doorLink then doorAction(s,p,{id=z.id,x=(z.a+z.b)/2,y=(z.c+z.d)/2});return end
        if z.fixed then return end
        if z.linked then
            plantAction(s,p,{id=z.id,x=(z.a+z.b)/2,y=(z.c+z.d)/2})
            return
        end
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
        for _,roof in f.shelterRoof or {} do
            local slope=(roof.d-roof.c)/(roof.b-roof.a)
            local y0=y-roof.c-(x-roof.a)*slope
            local dy=(ny-y)-(nx-x)*slope
            if abs(dy)>.00001 then
                local t=-y0/dy
                local at=x+(nx-x)*t
                if t>=0 and t<=limit and at>=roof.a-radius and at<=roof.b+radius then return true end
            end
        end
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
            if f.wardCrystals then
                for _,z in f.wardCrystals do
                    if z.ready and touches(z,z.r) and (not m.wardAt or (m.wardSide~=z.id and s.time<m.wardAt+1.8)) then
                        m.wardSide=z.id;m.wardAt=s.time
                        mark(s,p,"regionWardBridge",z,z.id);break
                    end
                end
            end
            if f.cargoSwitch and f.cargoSwitch.ready and touches(f.cargoSwitch,f.cargoSwitch.r) then
                m.cargoAim=-(m.cargoAim or 1);m.cargoReady=s.time+3;f.cargoSwitch.ready=false
                mark(s,p,"regionCargoReverse",f.cargoSwitch)
            end
            if f.drainValve and f.drainValve.ready and touches(f.drainValve,f.drainValve.r) then
                m.furnaceDrainAt=s.time;m.furnaceReady=s.time+8;f.drainValve.ready=false
                mark(s,p,"regionDrain",f.drainValve)
            end
            for _,z in f.crucibleControls or {} do
                if z.ready and touches(z,z.r) then
                    if z.id==1 then m.cruciblePrimeAt=s.time
                    else m.cruciblePourAt=s.time;m.cruciblePrimeAt=nil;m.crucibleReady=s.time+6;m.crucibleSerial=(m.crucibleSerial or 0)+1 end
                    z.ready=false;mark(s,p,if z.id==1 then "regionPrime" else "regionPour",z,z.id)
                end
            end
            if f.sailWinch and f.sailWinch.ready and touches(f.sailWinch,f.sailWinch.r) then
                local open=m.sailDeckOpen==true
                if m.sailDeckAt and s.time>=m.sailDeckAt then open=m.sailDeckNext==true end
                m.sailDeckOpen=open;m.sailDeckNext=not open;m.sailDeckAt=s.time+.65;m.sailDeckReady=s.time+2.5
                f.sailWinch.ready=false
                mark(s,p,"regionWinch",f.sailWinch)
            end
            if f.liftCalls then
                for _,z in f.liftCalls do
                    if z.ready and not m.liftTarget and touches(z,z.r) then
                        m.liftTarget=if z.id==1 then 17 else 20;m.liftDwell=nil
                        mark(s,p,"regionLift",z,z.id);break
                    end
                end
            end
            for _,z in f.doorGlyphs or {} do
                if z.ready and touches(z,z.r) then doorAction(s,p,z);break end
            end
            for _,z in f.flipperControls or {} do
                if z.ready and touches(z,z.r) then
                    m.flipperAt=m.flipperAt or {};m.flipperSerial=m.flipperSerial or {}
                    m.flipperAt[z.id]=s.time;m.flipperSerial[z.id]=(m.flipperSerial[z.id] or 0)+1
                    z.ready=false
                    mark(s,p,"regionFlipper",z,z.id)
                end
            end
            if f.mirrors then
                for _,z in f.mirrors do
                    if z.ready and touches(z,z.r) then
                        m.mirrorSide=z.id;m.mirrorAt=s.time;m.mirrorReady=s.time+3.2;m.mirrorSerial=(m.mirrorSerial or 0)+1
                        for _,mirror in f.mirrors do mirror.ready=false end
                        mark(s,p,"regionMirror",z,z.id);break
                    end
                end
            end
            if f.cableBrake and f.cableBrake.ready and touches(f.cableBrake,f.cableBrake.r) then
                m.cablePause=s.time+2;m.cableReady=s.time+5;f.cableBrake.ready=false
                mark(s,p,"regionCableBrake",f.cableBrake)
            end
            if f.sailLatch and f.sailLatch.ready and touches(f.sailLatch,f.sailLatch.r) then
                m.sailSide=3-(m.sailSide or 1);m.sailReady=s.time+2.5;f.sailLatch.ready=false
                mark(s,p,"regionSail",f.sailLatch)
            end
            if f.cornice and f.cornice.ready and touches(f.cornice,f.cornice.r) then
                m.corniceAt=s.time;f.cornice.ready=false
                mark(s,p,"regionCornice",f.cornice)
            end
            if f.sphere and f.sphere.ready and touches(f.sphere,f.sphere.r) then
                m.sphereV=-math.sign(m.sphereV or 25)*32
                m.sphereReady=s.time+1.4;f.sphere.ready=false
                mark(s,p,"regionSphere",f.sphere)
            end
            if f.fractureSeams and (p.action=="heavy" or p.moveKey=="heavy") then
                m.fractureAt=m.fractureAt or {}
                for _,z in f.fractureSeams do
                    if not m.fractureAt[z.id] and touches(z,z.r) then
                        m.fractureAt[z.id]=s.time
                        mark(s,p,"regionFracture",z,z.id)
                    end
                end
            end
            if f.bell and f.bell.ready and touches(f.bell,f.bell.r) then
                m.bellAt=s.time;m.bellReady=s.time+5;m.bellHits={}
                f.bell.ready=false
                mark(s,p,"regionChime",f.bell)
            end
            if f.plantControls then
                for _,z in f.plantControls do
                    if z.ready and touches(z,z.r) then plantAction(s,p,z);break end
                end
            end
            if f.waterValves then
                for _,z in f.waterValves do
                    if z.ready and touches(z,z.r) then operateValve(s,p,z);break end
                end
            end
            if f.covers and not ranged then
                for _,z in f.covers do
                    if z.hp<=0 or z.linked or z.doorLink then continue end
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
    local function arcaneTransfer(s,p,f,jump)
        local m=s.ringMap
        if not p.gateAt then
            if not jump or not p.ground or m.gateSlot or p.gateSpent or (p.gateReady or 0)>s.tick then return false end
            local start
            for i,z in f.arcaneGates do if close(p,z,z.r) then start=i;break end end
            if not start then return false end
            m.gateSlot,m.gateExit=p.slot,3-start
            p.gateAt,p.gateX,p.gateY,p.gateFrom=s.time,p.x,p.y,p.gravity
            p.gateSpent,p.hopAt,p.launch=true,nil,false
            leaveFloor(p);enter(p,"jump");mark(s,p,"cross",f.arcaneGates[start],m.gateExit)
        end
        p.jumpBuffer,p.specialBuffer,p.vx,p.vy=0,0,0,0
        local exit=m.gateExit
        local z=f.arcaneGates[exit]
        local dest=f.byID[if exit==1 then 3 else 4]
        local u=math.clamp((s.time-p.gateAt)/.42,0,1)
        p.x=p.gateX+(z.x-p.gateX)*ease(u)
        p.y=p.gateY+(dest.c-p.gateY)*ease(u)+3*math.sin(math.pi*u)
        if u>=1 then p.x=z.x;land(p,dest);enter(p,"idle");mark(s,p,"arrive",z,exit);abandon(s,p) end
        return true
    end
    function Rules.ride(s,p,x)
        local f=s.ringFrame
        if not f or not (f.hook or f.gates or f.arcaneGates) then return false end
        if pinned(s,p) or p.moveKey or p.action=="dodge" or p.action=="attack" or p.action=="heavy"
            or p.action=="heavyCharge" or p.action=="special" or p.shieldLag>0 then
            abandon(s,p)
            return false
        end
        if f.hook then return hook(s,p,f,x,p.jumpBuffer==7) end
        if f.arcaneGates then return arcaneTransfer(s,p,f,p.jumpBuffer==7) end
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
                if f.galeCircuit and not p.ground and not pinned(s,p) and math.abs(p.x)<=46 and p.y>=9 and p.y<=43
                    and not (math.abs(p.x)>=17 and math.abs(p.x)<=28 and p.y>=15 and p.y<=24) then
                    local dx,dy=p.x/34,(p.y-27)/14
                    local norm=math.max(.2,math.sqrt(dx*dx+dy*dy))
                    local tx,ty=-dy/norm*23,dx/norm*16
                    -- Soft tangential guidance, not a position lock. Normal
                    -- player steering can leave the circuit at any time.
                    p.vx+=clamp((tx-p.vx)*.035,-.55,.55)
                    p.vy+=clamp((ty-p.vy)*.035,-.65,.65)
                end
                if f.hotFissures and p.invuln<=0 and s.tick>=(p.heatContact or 0) then
                    for _,z in f.hotFissures do
                        if p.ground and p.x>=z.a and p.x<=z.b and p.y>=z.c-.2 and p.y<=z.d then
                            p.heatContact=s.tick+65
                            Hero.localHazard(s,p,3,if p.x<0 then 17 else -17,33)
                            mark(s,p,"regionFissure",{x=p.x,y=p.y});break
                        end
                    end
                end
                if f.fumarole and f.fumarole.active and not pinned(s,p) and p.fumaroleCycle~=f.fumarole.cycle
                    and math.abs(p.x)<=7 and p.y>=-25 and p.y<=45 then
                    p.fumaroleCycle=f.fumarole.cycle
                    leaveFloor(p);p.vy=math.max(p.vy,85);p.launch=false;enter(p,"jump")
                    mark(s,p,"regionFumarole",{x=p.x,y=p.y})
                end
                if f.vent and f.vent.active and p.invuln<=0 and p.ventCycle~=f.vent.cycle
                    and p.x>=f.vent.a and p.x<=f.vent.b and p.y>=f.vent.c-.2 and p.y<=f.vent.d then
                    p.ventCycle=f.vent.cycle
                    Hero.localHazard(s,p,2,if p.x<(f.vent.a+f.vent.b)/2 then -18 else 18,35)
                    mark(s,p,"regionVent",{x=p.x,y=p.y})
                end
                if f.spillY and p.invuln<=0 and math.abs(p.x)<=36 and p.y<f.spillY and s.tick>=(p.spillContact or 0) then
                    p.spillContact=s.tick+48
                    Hero.localHazard(s,p,5,0,58)
                    mark(s,p,"regionSpill",{x=p.x,y=p.y})
                end
                if f.pour and not f.pour.warning and p.invuln<=0 and p.pourSerial~=f.pour.serial
                    and math.abs(p.x)<=15 and p.y>=-12 and p.y<=15 then
                    p.pourSerial=f.pour.serial
                    Hero.localHazard(s,p,4,if p.x<0 then -22 else 22,39)
                    mark(s,p,"regionPourHit",{x=p.x,y=p.y})
                end
                if f.steam and f.steam.active and not pinned(s,p) and p.steamCycle~=f.steam.cycle and p.x>=-65 and p.x<=-15 and p.y>=-13 and p.y<=1 then
                    p.steamCycle=f.steam.cycle
                    leaveFloor(p);p.vx,p.vy=26,24;p.launch=false;enter(p,"jump")
                    mark(s,p,"regionSteam",{x=p.x,y=p.y})
                end
                if f.flipperControls and p.ground and not pinned(s,p) then
                    for _,z in f.flipperControls do
                        if z.active and p.ground==z.id+5 then
                            p.flipperUse=p.flipperUse or {}
                            if p.flipperUse[z.id]~=z.serial then
                                p.flipperUse[z.id]=z.serial
                                leaveFloor(p)
                                p.vx,p.vy=if z.id==1 then 27 else -27,76
                                p.launch=false;enter(p,"jump")
                                mark(s,p,"regionFlipperLaunch",z,z.id)
                            end
                        end
                    end
                end
                if f.heat and (f.heat[p.slot] or 0)>=1 and not pinned(s,p) then
                    f.heat[p.slot]=0
                    p.vx=if p.x<0 then -29 else 29
                    mark(s,p,"regionHeat",{x=p.x,y=p.y})
                end
                if f.sunSweep and not f.sunSweep.warning and p.ground==1 and not pinned(s,p)
                    and p.sweepCycle~=f.sunSweep.cycle and abs(p.x-f.sunSweep.x)<5 then
                    p.sweepCycle=f.sunSweep.cycle;p.vx=f.sunSweep.dir*35
                    mark(s,p,"regionSunSweep",{x=p.x,y=p.y})
                end
                if f.sunRay and not f.sunRay.warning and not pinned(s,p) and p.sunRaySerial~=f.sunRay.serial
                    and p.x>=f.sunRay.a and p.x<=f.sunRay.b and p.y>=f.sunRay.c and p.y<=f.sunRay.d then
                    p.sunRaySerial=f.sunRay.serial
                    p.vx=if p.x<0 then -31 else 31
                    mark(s,p,"regionSunRay",{x=p.x,y=p.y})
                end
                if f.avalanche and not pinned(s,p) and p.avalancheCycle~=f.avalanche.cycle
                    and abs(p.x-f.avalanche.x)<f.avalanche.r and abs(p.y+3-f.avalanche.y)<7 then
                    p.avalancheCycle=f.avalanche.cycle
                    p.vx=clamp(p.vx+27,-70,70)
                    if not p.ground then p.vy=clamp(p.vy-24,-90,90) end
                    mark(s,p,"regionSnowSlide",f.avalanche)
                end
                if f.sailSide and not p.ground and not pinned(s,p) then
                    if f.sailSide==1 and p.y>=17 and p.y<=45 and abs(p.x)<=61 then p.vx=clamp(p.vx+25/60,-105,105)
                    elseif f.sailSide==2 and p.y>=-7 and p.y<=4 and abs(p.x)<=40 then p.vx=clamp(p.vx-25/60,-105,105) end
                end
                if f.saddleWind and not p.ground and not pinned(s,p) and p.y>=2 and p.y<=39 and abs(p.x)<=79
                    and not (p.x>=-65 and p.x<=-40 and p.y<=12) and not (p.x>=42 and p.x<=67 and p.y<=12) then
                    p.vx=clamp(p.vx+18/60,-105,105)
                end
                if f.sphere and p.ground==1 and not pinned(s,p) and s.tick>=(p.sphereContact or 0)
                    and abs(p.x-f.sphere.x)<8 then
                    p.sphereContact=s.tick+55
                    p.vx=f.sphere.dir*37;p.iceDrift=12
                    mark(s,p,"regionSpherePush",f.sphere)
                end
                if f.sonicDistance and f.sonicDistance>0 and p.ground==1 and not pinned(s,p)
                    and abs(p.x)<=58 and abs(abs(p.x)-f.sonicDistance)<3 and not s.ringMap.bellHits[p.slot] then
                    s.ringMap.bellHits[p.slot]=true
                    local side=if p.x<0 then -1 else 1
                    leaveFloor(p)
                    p.vx,p.vy=side*15,25
                    p.launch=false
                    enter(p,"jump")
                    mark(s,p,"regionPulse",{x=p.x,y=p.y})
                end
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
        if f.arcaneGates then
            if p.gateAt then return {} end
            if p.ground and not p.gateSpent and (p.gateReady or 0)<=s.tick and live(q) and p.x*q.x<0 then
                for _,z in f.arcaneGates do
                    if close(p,z,z.r) then return {jump=tap(p)} end
                end
            end
        elseif f.gates then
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
