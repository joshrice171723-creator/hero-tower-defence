-- Separate field sessions. Practice persistence is place-restricted and unavailable in Studio.
local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local Run=game:GetService("RunService")
local S=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C=require(S.Catalog)
local CombatMath=require(S.CombatMath)
local Frame=require(S.Frame)
local Engine=require(script.Parent.Engine)
local Motion=require(script.Parent.Motion)
local Path=require(script.Parent.Path)
local Room=require(script.Parent.Room)
local Economy=require(script.Parent.Economy)
local UnitOrders=require(script.Parent.UnitOrders)
local Ground=require(script.Parent.GroundSignals)
local Spells=require(script.Parent.Spells)
local Arena=Run:IsStudio() and require(script.Parent.TrainingArena) or nil
local Tokens=(Run:IsStudio() or require(script.Parent.Commerce).enabled) and require(script.Parent.RepickTokens) or nil
local bus=Instance.new("RemoteEvent")
bus.Name="Play"
local Terrain=require(S.TerrainData)
local queue=require(script.Parent.LocalQueue).new(bus)
local cluster=require(script.Parent.Cluster).new(queue,bus)
local Store=require(script.Parent.PracticeStore)
local Mastery=require(script.Parent.Mastery)
local deployment=require(S.Deployment)
local mastery=Mastery.new(Store.new(deployment.enabled,deployment.universe,game.PlaceId))
if not cluster or not cluster.battle then queue.hub=require(script.Parent.SocialHub).new(queue,bus,mastery) end
local Warm=require(script.Parent.Warmup)
-- Studio may host one local field per ten visitors. Give each field
-- disjoint epochs so stale orders cannot follow a player across rooms.
local count=cluster and (cluster.battle and 1 or 0) or (Run:IsStudio() and 10 or 2)
local stride=queue.hub and count or 2
-- Alternate completed match starts. New reserved servers use the queue bell.
local nextVerdant=game:GetService("RunService"):IsStudio() or math.floor(os.time()/30)%2==0
local function makeSession(id)
local session={epoch=id,withdrawn={}}
local room=Room.new()
local owners,limits,connected,votes={},{},{},{}
local E,practice,warm,recorded,category
local preparation
local function recordResult()
    if not E or E.practice or E.phase~="ended" or recorded then return end
    if not mastery:finish(practice,E,owners) then return end
    recorded=true
    for p,hero in owners do
        local user=queue.users[p]
        if user and hero.t==E.winner then user[category]=(user[category] or 0)+1 end
    end
end
local acc,out,rematch=0,0,0
function session.state() return room,E,owners end
local function broadcast(...)
    for p in connected do bus:FireClient(p,...) end
end
local function say(text,u)
    if u then
        if u.player then bus:FireClient(u.player,"note",text) end
    else broadcast("note",text) end
end
local flashes={}
local function fx(key,x,y,x2,y2,t,flight)
    if #flashes<36 then table.insert(flashes,{key,x,y,x2 or x,y2 or y,t or 0,flight}) end
end
local function reset()
    if cluster and cluster.battle then cluster:finish() end
    preparation,session.preparing=nil,nil
    E,practice,warm,recorded,category=nil,nil,nil,nil,nil
    table.clear(session.withdrawn)
    owners={} votes={} flashes={}
    room=Room.new()
    rematch=0
    session.epoch+=stride
    queue.dirty=true
end
local function allVoted()
    for p in owners do if not votes[p] then return false end end
    return true
end
-- Until lock, team choices, ready flags and bot vacancies can still change.
-- Keep the only entitlement-checked roll private. The client sees design IDs only.
local function prepare()
    if preparation or E or not room:lock() then return end
    warm=nil
    local roster=room:roster(function(id) return Players:GetPlayerByUserId(id) end)
    local designs,members={},{}
    for i,seat in roster do
        designs[i]=seat.code
        if seat.player and connected[seat.player] then members[seat.player]=true end
        table.freeze(seat)
    end
    if not next(members) then reset() return end
    preparation={token=game:GetService("HttpService"):GenerateGUID(false),deadline=os.clock()+4,
        designs=table.freeze(designs),roster=table.freeze(roster),mode=room.mode,
        members=members,pending=table.clone(members)}
    session.preparing=true
    session.epoch+=stride
    room.remaining=4
    queue.dirty=true
    acc,out=0,.08
end
local function startPrepared()
    local prep=preparation
    if not prep then return end
    if not next(prep.members) then reset() return end
    if next(prep.pending) and os.clock()<prep.deadline then return end
    if cluster and cluster.battle and cluster.closed then return end
    preparation,session.preparing=nil,nil
    local roster=table.clone(prep.roster)
    for i,seat in roster do
        if seat.player and not prep.members[seat.player] then
            -- Same committed hero, ordinary AI takeover. Never transfer a departed player's ownership.
            local bot=table.clone(seat)
            bot.player,bot.name=nil,nil
            roster[i]=bot
        end
    end
    category=#room.players==1 and "soloWins" or "casualWins"
    session.epoch+=stride
    queue.dirty=true
    room.remaining=0
    acc,out=0,.125
    Terrain.setDuel(false)
    E=Engine.new(roster,prep.mode,say,fx)
    E.verdant=nextVerdant
    nextVerdant=not nextVerdant
    practice=mastery:begin(E)
    if Tokens then Tokens.attach(E) end
    for _,u in E.heroes do
        if u.player then owners[u.player]=u queue.users[u.player].ticket=nil end
    end
    print("Frostbound match started",room.mode,#E.heroes)
end
local function number(n) return type(n)=="number" and n==n and math.abs(n)<=1e7 end
local Layout=require(S.Layout)
-- Opt in on Workspace before Studio Play. Read only, once per server.
if Run:IsStudio() and workspace:GetAttribute("ValidateBattlefield")==true then
    task.defer(function()
        local ok,reason=pcall(function()
            local function site(code,x,y)
                local record=Layout.sites[x] and Layout.sites[x][y]
                assert(record and record[1]==code, ("%s missing at (%d,%d)"):format(code,x,y))
            end
            for team,cx in {-2688,384} do
                local x,y=Layout.start(team)
                assert(x==cx and y==-1504 and Layout.zone(x,y)==team and Terrain.walkable(x,y),"home spawn "..team)
                for dx=-640,640,256 do site("nC05",cx+dx,-2080) end
                site("ngme",cx-544,-1328)
                site(team==1 and "nC15" or "nC16",cx+544,-1328)
                site("n001",cx+288,-1632)
                site("n002",cx-288,-1632)
                local key=team==1 and "LightDuelStart" or "DarkDuelStart"
                local sx,sy=Layout.center(Layout.regions[key])
                assert(sx==(team==1 and 4320 or 3104) and sy==(team==1 and 3296 or 4384)
                    and Layout.inArena(sx,sy) and Terrain.baseWalkable(sx,sy),key)
            end
            for code,x in {n00B=2304,nC12=2752,n006=4800,n00C=5248} do site(code,x,-1344) end
            local seen,outbound,returns={},{0,0},{0,0}
            for _,gate in Layout.gates do
                local team,source,target=table.unpack(gate)
                local x,y=Layout.center(Layout.regions[source])
                local dx,dy=Layout.center(Layout.regions[target])
                local key=x..","..y
                assert(not seen[key] and Terrain.walkable(x,y) and Terrain.walkable(dx,dy),"portal "..source.." at "..key)
                seen[key]=true
                if Layout.zone(x,y)==team then
                    assert(Layout.zone(dx,dy)==0,target)
                    outbound[team]+=1
                else
                    local hx,hy=Layout.start(team)
                    assert(Layout.zone(x,y)==0 and dx==hx and dy==hy,source)
                    returns[team]+=1
                end
            end
            for team=1,2 do assert(outbound[team]==4 and returns[team]==3,"portal count "..team) end
        end)
        if ok then
            print("[v03.24] Anchors OK: 2 homes, 4 wells, 20 shops, 14 portals, 2 duel starts")
        else
            warn("[v03.24] Anchor check failed",reason)
        end
    end)
end

local function point(x,y)
    if not number(x) or not number(y) then return false end
    return (math.abs(x)<6144 and math.abs(y)<6144) or Layout.zone(x,y)~=nil
end
local function slot(i) return number(i) and i%1==0 and i>=1 and i<=6 end
-- Keyboard intent owns only its short goal. A late release must never erase a newer click.
local function releaseSteer(u)
    if u.goal and u.goal.steerUntil then Motion.reset(u) end
end
local function steer(u,dx,dy)
    if not number(dx) or not number(dy) then return end
    local length=math.sqrt(dx*dx+dy*dy)
    if length<.001 or length>1.415 or (u.channelUntil or 0)>E.time or (u.rootUntil or 0)>E.time then return end
    -- A direct segment only. Engine.actor still uses Motion.move, teleport and separation.
    local distance=128
    while distance>=4 do
        local x,y=u.x+dx/length*distance,u.y+dy/length*distance
        if Path.clear(u.x,u.y,x,y) then
            Motion.reset(u)
            u.goal={x=x,y=y,steerUntil=E.time+.4}
            u.manual=true
            return
        end
        distance*=.5
    end
    releaseSteer(u)
end
-- Tag just this movement goal. Reorders, death and warps discard the goal.
local function moveTo(E,u,x,y,shopId,trip)
    E.move(u,x,y)
    if not u.goal or u.followGoal or not number(shopId) or not number(trip) then return end
    local v=E.units[shopId]
    if v and v.x==x and v.y==y and u.goal.x==x and u.goal.y==y then
        u.goal.vendor=shopId
        u.goal.trip=trip
    end
end
local function request(p,action,a,b,c,d,version,extra)
    if action=="ArtReady" then
        local prep=preparation
        if prep and connected[p] and prep.pending[p] and type(a)=="string" and a==prep.token then
            prep.pending[p]=nil
            startPrepared()
        end
        return
    end
    if preparation then
        if preparation.members[p] and action=="queue" and a=="cancel" and b==session.epoch then
            session.leave(p,true)
            queue:home(p)
        end
        return
    end
    Terrain.setDuel(E and E.duel or false)
    local limit=limits[p]
    if not limit or type(action)~="string" or #action>16 then return end
    local now=os.clock()
    -- Read-only inspection has its own throttle so combat input keeps its budget.
    if action=="inspect" then
        local me=owners[p]
        if not me or not E then return end
        if a==0 then me.inspecting=nil return end
        if now<(limit.nextInspect or 0) then return end
        limit.nextInspect=now+.12
        me.inspecting=nil
        if E.phase~="fight" or not me.alive or me.selecting or c~=me.uid
            or not number(d) or d>E.time or E.time-d>2 or not number(b) or b%1~=0
            or not number(a) or a%1~=0 then return end
        local v=E.units[a]
        if v and v~=me and v.alive and not v.selecting and E.visible(me,v) then
            me.inspecting={uid=a,seq=b,code=v.formCode or v.code,team=v.t,untilTime=E.time+8}
        end
        return
    end
    limit.budget=math.min(16,limit.budget+12*(now-limit.time))
    limit.time=now
    if limit.budget<1 then return end
    limit.budget-=1
    if cluster and cluster.battle and (cluster.closed or (not E and not room.pickDeadline)) then return end
    if not E and room.pickDeadline then
        if action=="queue" and a=="leaveCourt" and b==session.epoch then
            session.leave(p,true)
            queue:home(p)
            return
        end
        -- The queue has already allocated teams. Only ordinary court movement
        -- and the existing ownership-checked preview route are valid here.
        if action~="move" and action~="walk" and action~="previewUnlock" then return end
    end
    if action=="previewUnlock" then
        if not Run:IsStudio() or E or not connected[p] or room.phase~="lobby" or room.mode~="Regular" then return end
        local user,seat=queue.users[p],room:find(p.UserId)
        if not user or user.match~=session or user.ticket or c~=session.epoch then return end
        if not seat or not seat.selecting or seat.choice==nil or seat.warming or seat.reserved then return end
        if seat.pen~=seat.t or type(a)~="string" or #a~=4 then return end
        for _,other in room.players do if other.code==a then return end end
        require(script.Parent.HeroAccess).preview(p,a,seat.pen,b)
        return -- The normal private collection snapshot is the sole acknowledgement.
    end
    if action=="training" then
        if not Arena or not connected[p] then return end
        -- A later social arrival must not strand a solo tester in the arena.
        if #Players:GetPlayers()~=1 and not (queue.hub and E and E.practice and a=="exit") then return end
        if E and (not E.practice or not owners[p]) then return end
        if not E and (warm or queue.users[p].ticket) then return end
        local nextEngine=Arena.command(E,room,p,a,b,c,say,fx)
        if nextEngine~=E then
            if not nextEngine then reset() return end
            if not E then session.epoch+=stride end
            E,owners,flashes=nextEngine,{[p]=nextEngine.heroes[1]},{}
        end
        return
    end
    if E and E.practice and not Arena.allows(action) then return end
    if action=="spar" then
        if not E and warm then warm:order(p,a,b,c,d,version,extra) end
        return
    end
    if action=="queue" then
        if a=="returnWarm" then
            if E or b~=session.epoch or not warm or not warm.actors[p] or warm.actors[p].token~=c then return end
            local seat=room:find(p.UserId)
            if not seat or not seat.warming then return end
            queue:command(p,"cancel",b)
            if queue.hub then
                session.leave(p,true)
                queue:home(p)
                return
            end
            warm:remove(p)
            local left=room.remaining
            room:begin(seat)
            seat.choice,seat.blocked=nil,nil
            local user=queue.users[p]
            user.inLobby,user.preference=true,nil
            if left>0 then room.phase="countdown" room.remaining=left end
            return
        end
        if a=="askExit" or a=="stay" or a=="confirmExit" or a=="returnIdle" then
            if not E or b~=session.epoch then return end
            local user=queue.users[p]
            local hero=owners[p]
            if E.phase=="fight" and hero then
                if c~=hero.uid then return end
                if a=="stay" then user.exit=nil return end
                if a=="askExit" then
                    user.exit={epoch=b,untilTime=os.clock()+25,token=game:GetService("HttpService"):GenerateGUID(false)}
                    return
                end
                local ticket=user.exit
                if a~="confirmExit" or not ticket or ticket.epoch~=b or ticket.token~=d
                    or ticket.untilTime<os.clock() then return end
                session.withdrawn[p.UserId]=true
            elseif a~="returnIdle" then return
            elseif E.phase=="ended" then recordResult() end
            session.leave(p,true)
            queue:home(p)
            return
        end
        if queue.hub and warm and not E and b==session.epoch and warm.actors[p]
            and (a=="wait" or a=="quick") then
            session.leave(p,true)
            queue:home(p)
            queue.hub.ready(p,a)
            return
        end
        if a=="warm" or a=="draft" then
            if E or b~=session.epoch then return end
            local seat=room:find(p.UserId)
            if not seat or seat.choice==nil then return end
            if a=="draft" and queue.hub then
                session.leave(p,true)
                queue:home(p)
                queue.hub.request(p,"unpick")
                return
            end
            if a=="warm" and not room:hasPick(seat) then
                bus:FireClient(p,"note","Choose a hero first.")
                return
            end
            queue:command(p,"cancel",b)
            if a=="warm" then
                room:quick(seat)
                seat.ready=false
            else
                local left=room.remaining
                room:begin(seat)
                if left>0 then room.phase="countdown" room.remaining=left end
            end
            return
        end
        queue:command(p,a,b)
        return
    end
    if queue.hub and not E and warm and warm.actors[p] and action=="team" and (a==1 or a==2) then
        session.leave(p,true)
        queue:home(p)
        queue.hub.request(p,"team",a)
        return
    end
    if not E and action=="team" then
        if a~=0 and a~=1 and a~=2 then return end
        local seat=room:find(p.UserId)
        if not seat then return end
        local msg=room:choose(seat,a)
        queue.users[p].inLobby=nil
        local user=queue.users[p]
        user.preference=a
        if user.ticket then
            user.ticket=nil
            seat.reserved=nil
            seat.ready=false
        end
        if msg then bus:FireClient(p,"note",msg) end
        queue.dirty=true
        return
    end
    if (action=="move" or action=="walk") and point(a,b) then
        local seat=room:find(p.UserId)
        if seat and seat.selecting then
            room:order(seat,action,a,b)
            return
        end
    end
    if not E then
        if type(a)=="table" or type(b)=="table" then return end
        if queue.users[p].ticket and (action=="ready" or action=="start" or action=="unpick" or action=="mode" or action=="team") then
            bus:FireClient(p,"note","Cancel the human queue before changing the draft.")
            return
        end
        if room.phase=="countdown" and (action=="mode" or action=="team" or action=="unpick") then
            bus:FireClient(p,"note","Draft locked during countdown. You can still cancel.")
            return
        end
        local message=room:request(p.UserId,action,a,b)
        if action=="ready" or action=="start" then queue.dirty=true end
        if message then bus:FireClient(p,"note",message) end
        return
    end
    if E.phase=="ended" then
        recordResult()
        if action=="again" and owners[p] then
            if cluster and cluster.battle then cluster:finish() return end
            votes[p]=true
            if not allVoted() then bus:FireClient(p,"note","Waiting for other players to return.") return end
            reset()
        end
        return
    end
    local u=owners[p]
    if not u or u.selecting then return end
    if Tokens and Tokens.input(E,u,action,a,b,c) then return end
    if Tokens and action=="tokenRepick" then
        if b=="court" then say(Tokens.open(E,p,u,a),u) return end
        if b~="pack" then return end
        local current=E
        local function here() return E==current and connected[p] and owners[p]==u end
        local reply=Tokens.request(current,room,p,u,a,b,here)
        if here() then say(reply,u) end
        return
    end
    if action=="ping" then
        if u.t~=1 and u.t~=2 then return end
        -- Only the player-picked map point, never a server lookup or an entity reference.
        if E.phase~="fight" or c~=u.uid or not point(a,b) or not number(d) or d>E.time or E.time-d>2 then return end
        if now<(limit.nextPing or 0) then return end
        limit.nextPing=now+3
        for peer,ally in owners do
            if ally.t==u.t then bus:FireClient(peer,"ping",a,b) end
        end
        return
    end
    if action=="duelAuto" then
        Engine.setDuel(E,u,a,b,c,d)
        return
    end
    if action=="warCryAuto" and u.warCrySlot and type(a)=="boolean" then
        u.autoWarCry=a
        return
    end
    if action=="warCryAim" and (u.warCrySlot or u.inDuel) and type(a)=="boolean" then
        if u.warCrySlot then u.autoAiming=a or nil end
        u.duelAim=a and u.inDuel and E.duelEnd or nil
        return
    end
    if action=="steer" and a==0 and b==0 then releaseSteer(u) return end
    if action=="learn" and slot(a) then Spells.learn(E,u,a) return end
    if action=="route" and (a==1 or a==2 or a==3) then
        if u.handicap==2 then E.teams[u.t].route=a else say("Route control requires the highest handicap.",u) end
        return
    end
    if not u.alive or u.stunUntil>E.time or u.frozenUntil>E.time or u.transit or (E.duel and not u.inDuel) then return end
    if action=="unitOrder" then
        if UnitOrders.request(E,p,u,a,b,c,d,version,extra,Economy.buy) and c=="Build" then
            bus:FireClient(p,"receipt",extra,a)
        end
        return
    end
    -- A request refers to the exact bag the owner saw. A swap, new item,
    -- partial charge or removal invalidates pending gestures before any cast.
    if action=="sell" or action=="reorder" or action=="use" then
        if type(version)~="string" or version~=u.bagVersion then
            say("Inventory changed. Select the item again.",u)
            return
        end
    end
    if action=="hold" or action=="advance" then
        -- Reject a stale owner snapshot before replacing a live order.
        if not u.hero or E.phase~="fight" or c~=u.uid or not number(d) or d>E.time or E.time-d>2 then return end
        if action=="hold" and a==0 and b==0 then
            Motion.reset(u)
            u.channelUntil=0
            u.hold={}
        elseif action=="advance" and point(a,b) then
            E.move(u,a,b)
            if u.goal then u.goal.advance=true end
            if u.followGoal then u.followGoal.advance=true end
        end
    elseif action=="steer" then steer(u,a,b)
    elseif action=="move" and point(a,b) then moveTo(E,u,a,b,c,d)
    elseif action=="attack" and number(a) then
        local v=E.units[a]
        if E.phase=="fight" and u.hero and not u.noAttack and v and not v.selecting and E.canAttack(u,v) then
            E.attack(u,v)
            Mastery.attack(practice,u,v)
        end
    elseif action=="stop" then
        Motion.reset(u) u.channelUntil=0
    elseif action=="buy" and type(a)=="string" and #a==4 and number(b) then
        if Economy.buy(E,u,a,b) then bus:FireClient(p,"receipt",a,b) end
    elseif action=="sell" and slot(a) then Economy.sell(E,u,a)
    elseif action=="reorder" and slot(a) and slot(b) then Economy.reorder(E,u,a,b)
    elseif action=="give" and number(a) and number(b) and b>0 and b%1==0 then Economy.give(E,u,a,b)
    elseif (action=="use" or action=="cast") and slot(a) and point(b,c) then
        if u.warCrySlot then
            u.autoAiming=nil
            if u.autoWarCry and u.manual and u.target then u.skipCry=true end
        end
        local target=number(d) and E.units[d] or nil
        if target and not E.visible(u,target) then return end
        if Tokens and E.tokens and E.tokens[u] then E.tokens[u].safeAt=E.time+6 end
        if action=="use" then Economy.use(E,u,a,b,c,target)
        else Mastery.cast(practice,Spells.cast,E,u,a,b,c,target) end
    elseif action=="repick" then
        local seat=room:find(p.UserId)
        if not seat or seat.random or E.time>=150 or u.repicked or E.mode~="Regular" or E.duel then
            say("Repick is closed.",u) return
        end
        u.repickOrigin={u.x,u.y}
        u.repicked=true
        u.selecting=true
        u.protected=true
        u.pickUntil=math.min(159,E.time+50)
        room:begin(seat)
        E.warp(u,seat.x,seat.y)
    end
end
local function repick(seat,code)
    local p=Players:GetPlayerByUserId(seat.id)
    local u=p and owners[p]
    if not u or not u.selecting then return false end
    for _,other in E.heroes do
        if other~=u and other.code==code then
            say("That hero is already in the field.",u)
            return false
        end
    end
    u.selecting=false u.protected=false u.repickOrigin=nil
    E.replaceHero(u,code)
    return true
end
local function walkDraft()
    room:step(.1,repick)
    if Tokens and E.tokens then
        local match=E
        for player,hero in owners do
            Tokens.walk(match,room,player,hero,function()
                return E==match and connected[player] and owners[player]==hero
            end,say)
        end
    end
    for p,u in owners do
        if u.goal and u.goal.steerUntil and (E.time>=u.goal.steerUntil or not u.alive or u.transit
            or (u.rootUntil or 0)>E.time or u.stunUntil>E.time or u.frozenUntil>E.time or (E.duel and not u.inDuel)) then releaseSteer(u) end
        if u.selecting then
            local seat=room:find(p.UserId)
            if E.time>=u.pickUntil then
                repick(seat,u.code)
                seat.selecting=false seat.code=u.code
            else
                u.x,u.y,u.angle=seat.x,seat.y,seat.angle
            end
        end
    end
end
local function join(p)
    if connected[p] then return end
    connected[p]=p.Chatted:Connect(function(msg)
        local route=({["-inside"]=1,["-middle"]=2,["-outside"]=3})[string.lower(msg)]
        if route then request(p,"route",route) end
        local uid,n=string.match(msg,"^%-give (%d+) (%d+)$")
        if n then request(p,"give",tonumber(uid),tonumber(n)) end
    end)
    limits[p]={time=os.clock(),budget=16}
    if E and E.practice then reset() elseif not E and not preparation then room:add(p) end
end
session.join=join
session.request=request
function session.leave(p,voluntary)
    Terrain.setDuel(E and E.duel or false)
    if warm then warm:remove(p) end
    if connected[p] then connected[p]:Disconnect() end
    connected[p]=nil limits[p]=nil votes[p]=nil
    if cluster and cluster.battle and not E then cluster:finish() return end
    if queue.hub and warm and not next(connected) then warm=nil end
    if preparation then
        if preparation.members[p] then
            preparation.members[p],preparation.pending[p]=nil,nil
            session.withdrawn[p.UserId]=true
            local _,index=room:find(p.UserId)
            if index then table.remove(room.players,index) end
            room.walkers[p.UserId]=nil
            queue.dirty=true
            startPrepared()
        end
        return
    end
    if owners[p] then
        local u=owners[p]
        if Tokens then Tokens.cancel(E,u) end
        if u.selecting then
            -- Keep the bot's original hero reserved and close the abandoned draft.
            local seat=room:find(p.UserId)
            seat.selecting=false seat.code=u.code
            room.walkers[seat.id]=nil
            u.selecting=false u.protected=false
            if voluntary and u.repickOrigin then
                E.warp(u,table.unpack(u.repickOrigin))
                u.repickOrigin=nil
            else E.replaceHero(u,u.code) end
        end
        if voluntary then
            Motion.reset(u)
            u.inspecting=nil
            local _,index=room:find(p.UserId)
            if index then table.remove(room.players,index) end
            room.walkers[p.UserId]=nil
        end
        releaseSteer(u)
        if u.hold or (u.goal and u.goal.advance) or (u.followGoal and u.followGoal.advance) then Motion.reset(u) end
        UnitOrders.release(E,u,true)
        u.bot=true u.player=nil u.name=C.units[u.code].name owners[p]=nil
    end
    if E and (not next(owners) or (E.phase=="ended" and allVoted())) then reset()
    elseif not E then
        room:leave(p.UserId)
        if #room.players==0 then room.pickDeadline=nil end
        queue.dirty=true
    end
end
local critBook=require(S.SpellBook)
-- Conditional chance per landed ordinary hit on a non-building. Mirror
-- Spells.onDamage precedence without rolling or sending ranks to observers.
local function critPercent(u)
    if not u.hero or u.selecting or u.noAttack then return nil end
    if u.illusion or (u.effects and u.effects.AOww) then return 0 end
    local ranks=u.ranks or {}
    local rank=math.max(ranks.AOcr or 0,u.formCode=="E002" and 3 or 0)
    if rank>0 then return critBook.AOcr.stats[rank].a end
    return (ranks.ACct or 0)>0 and critBook.ACct.stats[1].a or 0
end
local function personal(u)
    if not u then return nil end
    local view={}
    for k,v in u do
        if type(v)=="string" or type(v)=="number" or type(v)=="boolean" then view[k]=v end
    end
    local route=u.followGoal or u.goal
    view.orderMode=u.hold and "hold" or route and route.advance and "advance" or nil
    if view.orderMode then view.target=nil end
    view.critPercent=critPercent(u)
    view.abilityCodes=u.abilityCodes view.skills=u.skills view.cds=u.cds
    view.bonus=u.bonus view.items={} view.itemCds={}
    for i=1,6 do
        view.items[tostring(i)]=u.items[i]
        view.itemCds[i]=(u.itemCds and u.itemCds[i]) or (u.items[i] and u.items[i].readyAt) or 0
    end
    return view
end
-- One short read-only selection per owner. No actor tables, hidden timers,
-- inventory, commands, effects, coordinates or absent scoreboard heroes.
local function inspection(me,excluded)
    local pick=me and me.inspecting
    if not pick then return end
    local v=E.units[pick.uid]
    if E.phase~="fight" or not me.alive or me.selecting or E.time>=pick.untilTime
        or not v or v==me or v.selecting or not v.alive or v.hp<=0 or excluded[pick.uid]
        or (v.formCode or v.code)~=pick.code or v.t~=pick.team or not E.visible(me,v) then
        me.inspecting=nil
        return
    end
    local row={uid=v.uid,seq=pick.seq,hp=v.hp,maxHp=v.maxHp,armor=v.armor}
    if v.maxMp>0 then row.mp,row.maxMp=v.mp,v.maxMp end
    if not v.noAttack and v.range>0 and (not v.building or v.damage>0) then
        local d=C.units[v.code]
        row.low,row.high=CombatMath.damageBounds(d,v.damage)
        row.range=v.range
    end
    return row
end
-- The shared frame and global FX list never carry damage receipts.
local function ownerStats(view,u,E)
    -- Engine.recalc already includes gear, buffs and the speed cap.
    local now=E.time
    local stopped=not u.alive or u.selecting or u.transit or (E.duel and not u.inDuel)
        or u.stunUntil>now or u.frozenUntil>now or u.channelUntil>now or u.rootUntil>now
    local factor=if u.slowUntil>now then math.clamp(1-u.slow,0,1) else 1
    view.moveSpeed=if stopped then 0 else u.speed*factor
    -- Spells processes melee vamp first. Economy.onAttack suppresses item
    -- leech while that effect is active. Their percentages never add.
    if u.alive then
        if u.buff.vamp then
            if u.range<=160 then view.lifeSteal=u.buff.vamp*100 end
        elseif u.bonus.leech or (u.leechAura and u.range<=160) then
            view.lifeSteal=20
        end
    end
    local goal=u.goal
    if goal and goal.vendor and u.manual and u.alive and not u.transit and not u.selecting
        and E.phase=="fight" and not E.duel and Economy.shopAllowed(E,u,E.units[goal.vendor]) then
        view.shopArrival=goal.trip
    end
end
local function ownerView(me,visible,E)
    local view=personal(me)
    if not view then return end
    ownerStats(view,me,E)
    view.hires=UnitOrders.view(E,me)
    if Tokens then view.tokenPack=Tokens.view(E,me) Tokens.project(E,me,view) end
    view.artCasts=Ground.casts(E,me,visible)
    view.ground=Ground.read(E,me,visible)
    local hits=me.pendingHits
    me.pendingHits=nil
    me.lastVisible=visible
    view.duelAuto=Engine.duelSettings(E,me)
    if hits and E.phase=="fight" and me.alive and not me.selecting then
        for _,row in hits do
            local v=E.units[row[1]]
            local gone=row[4] and (not v or not v.alive)
            if gone or (visible[row[1]] and E.visible(me,v)) then
                row[4]=gone==true
                view.hits=view.hits or {}
                table.insert(view.hits,row)
            end
        end
    end
    return view
end
local function sync()
    if not E then
        local sun,moon,ready=room:plan()
        for p in connected do
            local info=queue:view(p,rematch)
            if room.pickDeadline then info.pickSeconds=math.max(0,math.ceil(room.pickDeadline-os.clock())) end
            info.sun,info.moon,info.ready=sun,moon,ready
            if warm and warm.actors[p] then
                local view,blob=warm:view(p,room,info,ownerView,Frame)
                if view then bus:FireClient(p,"state",view,blob,warm.fx) continue end
            end
            local art
            if preparation and preparation.members[p] then
                art={token=preparation.token,designs=preparation.designs,secondsLeft=room.remaining}
            end
            bus:FireClient(p,"state",{preparation=art,mastery=mastery:view(p),players=room.players,phase=room.phase,remaining=math.ceil(room.remaining),time=0,
                trainingAvailable=Arena and not room.pickDeadline and not warm and not queue.users[p].ticket and room.phase=="lobby" and #Players:GetPlayers()==1 or nil,
                mode=room.mode,heroes={},teams={},shops={},units={},queue=info})
        end
        if warm then warm.fx={} end
        return
    end
    local shops={}
    for _,u in E.units do
        if u.alive and #(C.units[u.code].shop or {})>0 and (u.owner or u.code:sub(1,1)=="n") then
            -- Send only sold-out deadlines. Expired entries stay in the server queue until the next order.
            local refill
            for id,q in u.stockTimers or {} do
                local d=C.items[id] or C.units[id]
                local first=#q-d.stock+1
                if first>0 and q[first]>E.time then
                    refill=refill or {}
                    refill[id]=q[first]
                end
            end
            table.insert(shops,{uid=u.uid,code=u.code,t=u.t,x=u.x,y=u.y,owner=u.owner,readyAt=u.readyAt,refill=refill})
        end
    end
    local cache={}
    local teams={}
    for i,t in E.teams do teams[i]={tier=t.tier,route=t.route,kills=t.kills,score=t.score,guardians=t.guardians,guardian=t.guardian} end
    for p in connected do
        local me=owners[p]
        local t=me and me.t or 0
        if not cache[t] then
            local invisible,heroes,visible,art={},{},{},{}
            for _,u in E.units do
                if t>0 and not E.visible(me,u) then invisible[u.uid]=true
                elseif t>0 and u.t~=t and u.alive and not u.selecting then visible[u.uid]=true end
                if t>0 and u.t==t and not invisible[u.uid] and E.phase=="fight" and (not E.duel or u.inDuel) then
                    local mask=Spells.artMask(u,E.time,art)
                    if mask~=0 then art[tostring(u.uid)]=mask end
                end
                if u.hero then
                    table.insert(heroes,{uid=u.uid,name=u.bot and C.units[u.code].name or u.name,code=u.code,t=u.t,level=u.level,
                        wellUntil=not invisible[u.uid] and u.alive and not u.selecting and E.wellUntil(u) or nil,
                        hp=not invisible[u.uid] and u.hp or nil,maxHp=not invisible[u.uid] and u.maxHp or nil,
                        kills=u.kills,matchPoints=40*(u.kills or 0)+(u.unitKills or 0),deaths=u.deaths,bot=u.bot,alive=u.alive})
                end
            end
            cache[t]={art=art,visible=visible,excluded=invisible,heroes=heroes,blob=Frame.encode(E.units,invisible)}
        end
        bus:FireClient(p,"state",{mastery=E.phase=="ended" and mastery:view(p) or nil,players=room.players,heroes=cache[t].heroes,phase=E.phase,mode=E.mode,verdant=E.verdant,
            waveAt=E.teams[t] and E.teams[t].waveAt,record=category,remaining=0,time=E.time,teams=teams,winner=E.winner,self=ownerView(me,cache[t].visible,E),shops=shops,
            inspection=inspection(me,cache[t].excluded),artFlags=cache[t].art,
            training=E.practice,queue=not E.practice and queue:view(p,rematch) or nil,
            duelWin=E.phase=="fight" and not E.duel and E.duelWin and E.time-E.duelWin.at<2.8 and E.duelWin or nil,
            duel=E.duel,nextDuel=E.nextDuel,duelEnd=E.duelEnd},cache[t].blob,flashes)
    end
    flashes={}
end
session.sync=sync
function session.finish() recordResult() end
function session.step(dt)
    if cluster and cluster.closed then return end
    if not next(connected) then return end
    if preparation then
        room.remaining=math.clamp(math.ceil(preparation.deadline-os.clock()),0,4)
        startPrepared()
        return -- discard preparation time, even after a long server frame
    end
    Terrain.setDuel(E and E.duel or false)
    acc+=math.min(dt,.4)
    while acc>=.1 do
        acc-=.1
        if E then
            if E.phase=="ended" then
                recordResult()
                rematch+=.1
                if rematch>24 then reset() rematch=0 end
            else
                if not E.practice then walkDraft() end
                E.step()
                if E.practice then Arena.step(E) else recordResult() end
                rematch=0
            end
        elseif room.phase=="lobby" then
            if room:step(.1) then queue.dirty=true end
            if room.pickDeadline then
                -- Do not hold an entire field for an absent player or pick for them.
                local expired=os.clock()>=room.pickDeadline
                local waiting=false
                for i=#room.players,1,-1 do
                    local seat=room.players[i]
                    if room:hasPick(seat) then
                        seat.ready=true
                    elseif expired then
                        if cluster and cluster.battle then cluster:finish() return end
                        local player=Players:GetPlayerByUserId(seat.id)
                        if player then
                            session.leave(player,true)
                            queue:home(player)
                        else room:leave(seat.id) end
                    else waiting=true end
                end
                if not waiting then
                    room.pickDeadline=nil
                    if #room.players>0 then room:tryStart(true) end
                end
            end
        elseif room.phase=="countdown" then
            room:step(.1)
            queue:guard(room)
            if room.phase~="countdown" then continue end
            local _,_,ready=room:plan()
            if ready==#room.players then room.remaining=0 else room.remaining-=.1 end
            if room.remaining<=.00001 then prepare() return end
        end
        if not E then
            if not warm then
                for _,seat in room.players do
                    if seat.warming then
                        warm=Warm.new()
                        warm.note=function(p,msg) if connected[p] then bus:FireClient(p,"note",msg) end end
                        break
                    end
                end
            end
            if warm and not warm:step(room) then warm=nil end
        end
    end
end
function session.flush(dt)
    if not next(connected) then return end
    out+=dt
    if out>=(E and .125 or .08) then out=0 sync() end
end
function session.launch(list)
    -- All leases admitted before any court controls become available.
    if #list<1 or #list>10 then cluster:finish() return end
    for _,entry in list do
        local p,s=entry.p,entry.s
        queue:join(p)
        local seat=room:find(p.UserId)
        if not seat or (s.t~=1 and s.t~=2) or room:choose(seat,s.t) then
            cluster:finish()
            return
        end
    end
    room.pickDeadline=os.clock()+60
end
return session
end
for id=1,count do queue.matches[id]=makeSession(id) end
local duelEvent=Instance.new("RemoteEvent")
duelEvent.Name="DuelEvent"
local duel=require(script.Parent:WaitForChild("DuelServer")).new(queue,duelEvent)
duelEvent.OnServerEvent:Connect(function(p,a,b,c)
    duel:input(p,a,b,c)
end)
duelEvent.Parent=S
Run.Heartbeat:Connect(function(dt) duel:step(dt) end)
local function enter(p)
    if cluster and cluster.battle then
        mastery:join(p)
        task.spawn(function()
            if not pcall(cluster.arrive,cluster,p) then cluster:home(p) end
        end)
        return
    end
    queue:join(p)
    mastery:join(p)
end
Players.PlayerAdded:Connect(enter)
Players.PlayerRemoving:Connect(function(p)
    duel:leave(p)
    local user=queue.users[p]
    if user then user.match.finish() end
    queue:leave(p)
    if cluster then cluster:leave(p) end
    mastery:leave(p)
end)
for _,p in Players:GetPlayers() do enter(p) end
game:BindToClose(function() mastery:close() end)
bus.OnServerEvent:Connect(function(p,...)
    if duel:contains(p) then return end
    local user=queue.users[p]
    if user then user.match.request(p,...) end
end)
bus.Parent=S
if cluster then
    task.spawn(function()
        while true do
            task.wait(2)
            cluster:tick()
        end
    end)
end
Run.Heartbeat:Connect(function(dt) queue:step(dt) end)
print("Frostbound ready for hero selection")

