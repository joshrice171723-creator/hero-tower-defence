-- Local social staging. Never manages live cross-server reservations.
local Shared=game:GetService("ReplicatedStorage").Shared
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Plaza=require(Shared.HubLayout)
local Access=require(script.Parent.HeroAccess)
local Engine=require(script.Parent.Engine)
local speed=require(Shared.Catalog).units.efon.speed
local Hub={}
local COUNTDOWN=30
local MAX_NEIGHBORS=12

local function number(n)
    return type(n)=="number" and n==n and math.abs(n)<20000
end

-- An isolated exhibition runs the real basic attack loop against one stationary
-- target. No kills, rewards or player objects migrate into the social simulation.
local function practice(a,station)
    local seat=a.seat
    local world=Engine.new({},"Warmup",function() end,function() end)
    local hero=world.spawn(seat.t==1 and "hfoo" or "ugho",seat.t,180,-1440)
    hero.player=a.player
    local target=world.spawn(seat.t==1 and "ugho" or "hfoo",3-seat.t,245,-1440)
    target.noLane,target.noAttack=true,true
    target.bonus.hp=5000
    world.recalc(target)
    target.hp=target.maxHp
    world.attack(hero,target)
    a.trial={world=world,target=target,station=station}
end

local function approach(a,s)
    a.dx,a.dy=0,0
    a.trial=nil
    a.goal={x=s.x,y=s.y,station=s}
end

local function stepActor(a)
    local s=a.seat
    local dx,dy=a.dx,a.dy
    if a.goal then dx,dy=a.goal.x-s.x,a.goal.y-s.y
    elseif os.clock()>=a.untilTime then dx,dy=0,0 end
    local len=math.sqrt(dx*dx+dy*dy)
    if len>0 then
        local stride=math.min(speed*.1,a.goal and len or math.huge)
        s.x=math.clamp(s.x+dx*stride/len,-Plaza.halfWidth,Plaza.halfWidth)
        s.y=math.clamp(s.y+dy*stride/len,Plaza.center-Plaza.halfDepth,Plaza.center+Plaza.northLimit)
        s.angle=math.atan2(dy,dx)
    end
    if a.trial then
        local t=a.trial
        if not Plaza.near(s.x,s.y,t.station) or t.world.time>=8 then a.trial=nil
        else t.world.step() end
    end
end

local function cancel(a)
    a.ticket=nil
end

local function clearPick(a,side)
    local s=a.seat
    s.t,s.pen,s.choice=side,side,side
    s.code,s.selecting=nil,true
    a.trial,a.goal=nil,nil
end

local function neighbors(a,all)
    local nearest={}
    for _,b in all do
        if b==a then continue end
        local dx,dy=b.seat.x-a.seat.x,b.seat.y-a.seat.y
        local d=dx*dx+dy*dy
        if d>1600^2 then continue end
        local i=#nearest+1
        if i>MAX_NEIGHBORS and d>=nearest[MAX_NEIGHBORS].d then continue end
        while i>1 and d<nearest[i-1].d do i-=1 end
        table.insert(nearest,i,{actor=b,d=d})
        if #nearest>MAX_NEIGHBORS then table.remove(nearest) end
    end
    local units={}
    local function add(b,name)
        local s=b.seat
        local t=b.jump and math.clamp((os.clock()-b.jump)/.6,0,1) or 0
        table.insert(units,{uid=b.uid,userId=b.player.UserId,height=16*t*(1-t),
            x=s.x,y=s.y,angle=s.angle,mine=b==a,name=name})
    end
    add(a,"YOU")
    for i,peer in nearest do add(peer.actor,i<=3 and peer.actor.player.DisplayName or "") end
    return units
end

function Hub.new(queue,bus,mastery)
    local hub={epoch=-1}
    local members={}
    local empty={players={},find=function() return nil end}
    local serial,clock=0,0
    function hub.state() return empty,nil,{} end
    function hub.finish() end
    local Party=require(script.Parent.PlazaParty)
    local parties
    function hub.canSearch(p)
        local a=members[p]
        return a and not a.ticket and not a.trial and not a.committing and not (a.party and a.ready)
    end
    function hub.gate(p)
        local a=members[p]
        if a and not a.ticket and not a.trial then return Plaza.gateAt(a.seat.x,a.seat.y) end
    end
    function hub.leave(p)
        local a=members[p]
        local g=queue.cluster and queue.cluster.tickets[p]
        if g and not g.sent then queue.cluster:cancel(g) end
        if a and not a.committing and not (g and g.sent) then parties.leave(a,false) end
        members[p]=nil
    end
    local function note(a,text) bus:FireClient(a.player,"note",text) end
    function hub.join(p)
        local u=queue.users[p]
        serial+=1
        local slot=(u.join-1)%100
        local x,y=Plaza.spawn(slot)
        local side=u.hubSide or 1
        local seat={id=p.UserId,name=p.DisplayName,t=side,pen=side,choice=side,mode="Regular",handicap=0,
            x=x,y=y,angle=math.pi/2,selecting=true}
        members[p]={seat=seat,player=p,preference=u.hubSide,uid=700000+u.join,epoch=-serial,dx=0,dy=0,untilTime=0,
            budget=20,updated=os.clock(),serial=0}
        u.match,u.inLobby,u.ticket,u.exit=hub,true,nil,nil
    end

    local function visit(a,station)
        if queue.users[a.player].duelSearching then return end
        if station.kind=="scores" then
            a.serial+=1
            a.offer="scores"
            return
        end
        if station.kind=="target" then
            if a.trial then return end
            local busy=0
            for _,other in members do if other.trial then busy+=1 end end
            if busy>=8 then note(a,"Targets busy · try again shortly.") return end
            practice(a,station)
            return
        end
        if station.kind=="portal" then
            if not queue.cluster or not queue.cluster.tickets[a.player] then parties.preference(a,station.side) end
        elseif station.code and not a.ticket then
            clearPick(a,station.side)
            a.serial+=1
            a.offer=station.code
        end
    end

    local function advance(a)
        stepActor(a)
        local s,goal=a.seat,a.goal
        if goal then
            if (goal.x-s.x)^2+(goal.y-s.y)^2<=16^2 then
                a.goal=nil
                if goal.station then
                    a.last=goal.station
                    visit(a,goal.station)
                end
            end
            return
        end
        local near
        for _,station in Plaza.stations do
            if Plaza.near(s.x,s.y,station) then near=station break end
        end
        if near and near~=a.last then visit(a,near) end
        a.last=near
    end

    local function freeSession()
        for _,m in queue.matches do
            local room,E=m.state()
            if not E and not m.preparing and #room.players==0 then return m end
        end
    end

    local function seatPlayer(a,m)
        local p,s=a.player,a.seat
        local u=queue.users[p]
        u.hubSide=s.t
        u.inLobby=nil
        queue:move(p,m)
        local room=m.state()
        local seat=room:find(p.UserId)
        if not seat or room:choose(seat,s.t) then
            m.leave(p)
            hub.join(p)
            return
        end
        return seat
    end

    local round,deadline=1,nil

    local function reserve(a,team)
        if queue.users[a.player].duelSearching then return end
        a.team=team
        if a.ticket then return end
        serial+=1
        a.ticket=serial
        a.goal=nil
    end

    parties=Party.new(members,function(a)
        serial+=1
        a.epoch=-serial
    end,reserve)
    function hub.request(p,action,x,y,z)
        local a=members[p]
        if not a then return end
        local now=os.clock()
        a.budget=math.min(20,a.budget+(now-a.updated)*12)
        a.updated=now
        if a.budget<1 then return end
        a.budget-=1
        local s=a.seat
        local g=queue.cluster and queue.cluster.tickets[p]
        if g then
            if not g.sent and action=="queue" and x=="cancel" and y==a.epoch then queue.cluster:cancel(g) end
            if action~="walk" and action~="hubMove" and action~="jump" then return end
        end
        if action=="party" and z==a.epoch then
            if x=="browse" then a.browsing=y==true
            else parties.command(a,x,y) end
        elseif action=="jump" and x==a.epoch then
            -- Presentation only. Vertical movement never changes station reach.
            if not a.jump or now-a.jump>=.7 then a.jump=now end
        elseif action=="walk" then
            if number(x) and number(y) and x%1==0 and y%1==0 and x*x+y*y<=2 then
                a.goal,a.dx,a.dy,a.untilTime=nil,x,y,now+.45
            end
        elseif action=="hubMove" and z==a.epoch and number(x) and number(y) then
            if math.abs(x)>Plaza.halfWidth or y<Plaza.center-Plaza.halfDepth or y>Plaza.center+Plaza.northLimit then return end
            for _,station in Plaza.stations do
                if Plaza.near(x,y,station) then approach(a,station) return end
            end
            a.goal={x=x,y=y}
            a.dx,a.dy=0,0
        elseif action=="training" and Run:IsStudio() and x=="start" and not a.ticket and #Players:GetPlayers()==1 then
            local m=freeSession()
            if not m then return end
            queue:move(p,m)
            m.request(p,action,x,y,z)
            local _,E=m.state()
            if not E then m.leave(p) hub.join(p) end
        elseif action=="preference" and y==a.epoch and z==round and (x==0 or x==1 or x==2) then
            local team=if x==0 then nil else x
            parties.preference(a,team)
        elseif action=="queue" and y==a.epoch then
            if a.party then
                if x=="cancel" or x=="ready" and z==round then parties.command(a,x) end
                return
            end
            if x=="cancel" then cancel(a) return end
            if a.ticket then return end
            if x=="ready" and z==round then
                reserve(a,a.team)
            end
        end
    end

    function hub.ready(p,op)
        local a=members[p]
        if a and not a.party and (op=="quick" or op=="wait") then
            a.team=a.seat.t
            reserve(a,a.team)
        end
    end

    -- Partition the entire ready list at the bell. Only idle simulations
    -- participate. If capacity is temporarily short the whole batch waits.
    local function launch(list,rooms)
        for _,a in list do
            if a.party then
                local plan=Party.plan(list)
                if #plan>#rooms then return false end
                for _,b in plan do
                    for _,entry in b.players do entry.actor.committing=true end
                end
                for i,b in plan do
                    local m=rooms[i]
                    local room=m.state()
                    room.pickDeadline=os.clock()+60
                    for _,entry in b.players do
                        clearPick(entry.actor,entry.side)
                        if not seatPlayer(entry.actor,m) then
                            -- Roll the full batch back before another heartbeat can start a court.
                            for _,row in list do
                                local user=queue.users[row.player]
                                if user.match~=hub then queue:move(row.player,hub) end
                                members[row.player]=row
                                row.committing=nil
                            end
                            for j=1,#plan do rooms[j].state().pickDeadline=nil end
                            return false
                        end
                    end
                end
                return true
            end
        end
        local n=#list
        local k=math.ceil(n/10)
        local base=math.floor(n/k)
        local batches,requests={},{0,0}
        local low,high=0,0
        for i=1,k do
            local size=base+(i<=n%k and 1 or 0)
            low+=math.floor(size/2)
            high+=math.ceil(size/2)
            batches[i]={size=size,players={}}
        end
        for _,a in list do
            if a.team then requests[a.team]+=1 end
        end
        -- Give the odd seat to the more requested side, while keeping
        -- the total balanced when uncommitted players can fill either.
        local light=math.clamp(math.clamp(math.ceil(n/2),requests[1],n-requests[2]),low,high)
        local extra=light-low
        for _,batch in batches do
            local slots=math.floor(batch.size/2)
            if extra>0 and batch.size%2==1 then slots+=1 extra-=1 end
            batch.left={slots,batch.size-slots}
        end
        local remaining={light,n-light}
        local function assign(a,side)
            local best
            for _,b in batches do
                if b.left[side]>0 then best=b break end
            end
            best.left[side]-=1
            remaining[side]-=1
            table.insert(best.players,{actor=a,side=side})
        end
        local overflow={}
        for _,a in list do
            if a.team and remaining[a.team]>0 then assign(a,a.team)
            else table.insert(overflow,a) end
        end
        for _,a in overflow do
            local side=if remaining[1]==remaining[2] then a.seat.t
                elseif remaining[1]>remaining[2] then 1 else 2
            assign(a,remaining[side]>0 and side or 3-side)
        end
        for i,b in batches do
            local m=rooms[i]
            local room=m.state()
            -- The allocated room owns the faction court. Never seed a hero.
            room.pickDeadline=os.clock()+60
            for _,entry in b.players do
                clearPick(entry.actor,entry.side)
                seatPlayer(entry.actor,m)
            end
        end
    end

    function hub.step(dt)
        clock+=dt
        if clock<.1 then return end
        clock=math.min(.1,clock-.1)
        local list={}
        for _,a in members do
            advance(a)
            if a.ticket then table.insert(list,a) end
        end
        table.sort(list,function(a,b)return a.ticket<b.ticket end)
        local now=os.clock()
        -- Align reserved lobbies to the same UTC bell without changing local practice.
        deadline=deadline or now+COUNTDOWN-(queue.cluster and os.time()%COUNTDOWN or 0)
        local busy=false
        if queue.cluster and now>=deadline then
            for _,a in list do
                if queue.cluster.tickets[a.player] or not a.ticket then continue end
                local g=a.party
                if g and (not g.locked or g.list[1]~=a) then continue end
                local group=g and g.list or {a}
                queue.cluster:submit(group,function()
                    if g then
                        local remaining={}
                        for _,b in group do
                            if members[b.player]==b then table.insert(remaining,b) end
                        end
                        parties.restore(remaining,g.team)
                    elseif members[a.player]==a then
                        parties.restore({a},a.team)
                    end
                end)
            end
            round+=1
            deadline=now+COUNTDOWN-os.time()%COUNTDOWN
        elseif now>=deadline then
            local rooms={}
            for _,m in queue.matches do
                local room,E=m.state()
                if not E and not m.preparing and #room.players==0 then table.insert(rooms,m) end
            end
            busy=#rooms*10<#list
            -- More than ten fields may be required by indivisible groups of three.
            -- Keep excess groups queued with their original tickets for the next bell.
            local carry={}
            if not busy and #list>0 then
                while #Party.plan(list)>#queue.matches do
                    local last=list[#list]
                    local count=last.party and #last.party.list or 1
                    for _=1,count do table.insert(carry,1,table.remove(list)) end
                end
                busy=launch(list,rooms)==false
                if busy then for _,b in carry do table.insert(list,b) end end
            end
            if not busy then
                list=carry
                round+=1
                deadline=now+COUNTDOWN
            end
        end
        for i,a in list do a.position=i end
        for p,a in members do
            local trial=a.trial
            local north=a.seat.y-Plaza.center
            -- Load the display row only beyond the arcade. Hysteresis protects the renderer.
            if north>26*16 then a.gallery=true elseif north<17*16 then a.gallery=false end
            local g=queue.cluster and queue.cluster.tickets[p]
            local status={gate=Plaza.gateAt(a.seat.x,a.seat.y),transfer=g and (g.sent and "Joining battle" or "Matching"),gallery=a.gallery==true,people=neighbors(a,members),side=a.preference,serial=a.serial,offer=a.offer,uid=a.uid,walking=a.goal~=nil,
                round=round,team=a.team,party=parties.view(a),
                left=not busy and math.max(1,math.ceil(deadline-now)),dummy=trial and trial.station.side,
                damage=trial and math.round(trial.target.maxHp-trial.target.hp)}
            bus:FireClient(p,"state",{hub=status,phase="lobby",mode="Regular",time=0,remaining=0,
                players={a.seat},units={},heroes={},teams={},shops={},mastery=mastery:view(p),
                trainingAvailable=Run:IsStudio() and #Players:GetPlayers()==1 and not a.ticket,
                queue={epoch=a.epoch,collection=Access.view(p),waiting=#list,position=a.ticket and a.position or 0,ready=#list}})
        end
    end
    return hub
end
return Hub

