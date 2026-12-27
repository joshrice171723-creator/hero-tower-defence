-- One lobby per simulation, two simultaneous matches at most. No live owner changes rooms.
local Players=game:GetService("Players")
-- Safe waiting state when both simulations are occupied. No match input or field data.
local waitingRoom={players={},find=function() return nil end}
local waiting={epoch=0,leave=function() end,request=function() end,finish=function() end,
    state=function() return waitingRoom,nil,{} end}
local Access=require(script.Parent.HeroAccess)
local Queue={}
Queue.__index=Queue
function Queue.new(bus)
    return setmetatable({bus=bus,users={},matches={},serial=0},Queue)
end
function Queue:ordered()
    local list={}
    for p in self.users do table.insert(list,p) end
    table.sort(list,function(a,b)
        local x,y=self.users[a],self.users[b]
        return (x.ticket or math.huge)<(y.ticket or math.huge)
            or x.ticket==y.ticket and x.join<y.join
    end)
    return list
end
function Queue:open()
    local empty
    for _,m in self.matches do
        local room,E=m.state()
        if not E and not m.preparing and #room.players<10 then
            if #room.players>0 then return m end
            empty=empty or m
        end
    end
    return empty
end
function Queue:move(p,m)
    local user=self.users[p]
    if user.match==m then return end
    if user.match then
        user.exit=nil
        local _,_,owners=user.match.state()
        if owners[p] then return end
        user.match.leave(p)
    end
    user.match=m
    m.join(p)
end
-- A reconnect may precede the client listener. Resend only the empty lobby.
function Queue:showWaiting(p)
    self.users[p].resend=os.clock()+1
    self.bus:FireClient(p,"state",{phase="lobby",mode="Regular",time=0,remaining=0,
            players={},heroes={},teams={},shops={},units={},queue={parked=true,epoch=0,
            position=0,waiting=0,sun=0,moon=0,ready=0}})
end
function Queue:home(p)
    if self.cluster and self.cluster.battle then self.cluster:home(p) return end
    local user=self.users[p]
    user.ticket,user.preference,user.exit=nil,nil,nil
    if self.hub then self.hub.join(p) return end
    user.match=waiting
    user.inLobby=true
    self.dirty=true
    local dest=self:open()
    if dest then self:move(p,dest)
    else
        self:showWaiting(p)
    end
end
function Queue:join(p)
    if self.users[p] then return end
    self.serial+=1
    if not self.cluster or not self.cluster.battle then Access.join(p) end
    self.users[p]={join=self.serial}
    if self.hub then self.hub.join(p) return end
    for _,m in self.matches do
        if m.withdrawn[p.UserId] then self:home(p) return end
    end
    local m=self:open()
    -- Watch the current game first if no populated draft exists.
    if not m or #m.state().players==0 then
        for _,gameRoom in self.matches do
            local _,E=gameRoom.state()
            if E then m=gameRoom break end
        end
    end
    if not m and self.matches[1].preparing then self:home(p) return end
    self:move(p,m or self.matches[1])
end
function Queue:leave(p)
    local user=self.users[p]
    if not user then return end
    Access.leave(p)
    self.users[p]=nil
    user.match.leave(p)
    self.dirty=true
end
function Queue:command(p,op,epoch)
    local user=self.users[p]
    if not user or epoch~=user.match.epoch then return end
    local room,E,owners=user.match.state()
    if op=="wait" then
        if user.ticket then return end
        if not E and (room==waitingRoom or not room:hasPick(room:find(p.UserId))) then
            self.bus:FireClient(p,"note","Choose a hero first.")
            return
        end
        self.serial+=1
        user.ticket=self.serial
        local oldSeat=room:find(p.UserId)
        if oldSeat then user.preference=oldSeat.blocked or oldSeat.choice end
        local seat=not E and room:find(p.UserId)
        if seat then seat.ready=false seat.reserved=true end
        self.dirty=true
    elseif op=="cancel" then
        user.ticket=nil
        local seat=not E and room:find(p.UserId)
        if seat then
            seat.ready=false
            seat.reserved=nil
            room:tryStart(false)
        end
        self.dirty=true
    elseif op=="quick" and not owners[p] then
        local seat=not E and room:find(p.UserId)
        if not seat then
            local dest=self:open()
            if not dest then
                self.bus:FireClient(p,"note","Both fields are busy. Join the next human match.")
                return
            end
            self:move(p,dest)
            room=dest.state()
            seat=room:find(p.UserId)
        end
        if seat and seat.choice==nil then
            self.bus:FireClient(p,"note","Choose Sun, Moon or Auto first.")
            return
        end
        if seat then
            if not room:quick(seat) then
                self.bus:FireClient(p,"note","Choose a hero first.")
                return
            end
            user.ticket=nil
            seat.reserved=nil
            room:tryStart(true)
            self.dirty=true
        end
    end
end
function Queue:reconcile()
    if self.cluster then return end
    -- Re-seat returning players in a stable order, with waiting tickets first.
    local list=self:ordered()
    for _,p in list do
        local user=self.users[p]
        local m=user.match
        local r,E,owners=m.state()
        if m==self.hub or m.preparing then continue end
        if self.hub and not E and not r:find(p.UserId) then
            m.leave(p)
            self:home(p)
            continue
        end
        if user.inLobby and E and not owners[p] then
            m.leave(p)
            self:home(p)
            continue
        end
        if not owners[p] and ((not E and not r:find(p.UserId)) or (E and user.ticket)) then
            local dest=self:open()
            if dest then
                if dest==m then r:add(p) else self:move(p,dest) end
            end
        end
    end
    for _,m in self.matches do
        local r,E=m.state()
        if E or m.preparing then continue end
        local waiting={}
        for _,p in list do
            local user=self.users[p]
            if user.match==m and user.ticket then
                local seat=r:find(p.UserId)
                if seat and seat.choice==nil and user.preference~=nil then
                    r:choose(seat,user.preference)
                end
                -- A spectator ticket can get a seat, never a hero.
                if seat and not r:hasPick(seat) then
                    user.ticket=nil
                    seat.reserved=nil
                    self.bus:FireClient(p,"note","Choose a hero first.")
                elseif seat then
                    if not seat.warming then
                        r:quick(seat)
                        seat.ready=false
                        seat.reserved=true
                    end
                    table.insert(waiting,seat)
                end
            end
        end
        local b=waiting[2]
        if not b and waiting[1] then
            for _,seat in r.players do
                if seat~=waiting[1] and seat.ready and not seat.reserved then b=seat break end
            end
        end
        if b then
            for _,seat in waiting do
                r:quick(seat)
                seat.reserved=true
            end
            r:tryStart(true)
        end
        self:guard(r)
    end
end
function Queue:guard(r)
    for _,seat in r.players do
        if seat.ready then
            local p=Players:GetPlayerByUserId(seat.id)
            if self.users[p] and self.users[p].ticket then seat.reserved=true end
        end
    end
    local sun,moon=r:plan()
    if sun+moon<2 then
        for _,seat in r.players do
            if seat.reserved then seat.ready=false seat.reserved=nil end
        end
        if r.phase=="countdown" then r:tryStart(false) end
    end
end
function Queue:view(p,rematch)
    local user=self.users[p]
    local r,E,owners=user.match.state()
    local count,position=0,0
    for _,v in self.users do
        if v.ticket then
            count+=1
            if user.ticket and v.ticket<=user.ticket then position+=1 end
        end
    end
    local challenge=user.exit
    local token=challenge and challenge.epoch==user.match.epoch and challenge.untilTime>=os.clock() and challenge.token or nil
    local choosing=not E or (owners[p] and owners[p].selecting)
    local shared=self.cluster
    local ticket=shared and shared.tickets[p]
    return {pool=shared and (shared.battle and "battle" or "lobby"),
        transfer=ticket and (ticket.sent and "Joining battle" or ticket.wait and "Waiting for players" or "Quick Match"),
        collection=choosing and Access.view(p) or nil,exitToken=token,waiting=count,position=position,epoch=user.match.epoch,canPlay=not owners[p] and self:open()~=nil,
        reset=E and E.phase=="ended" and math.max(0,math.ceil(24-rematch)) or nil}
end
function Queue:step(dt)
    if self.hub then self.hub.step(dt) end
    if self.dirty then self.dirty=false self:reconcile() end
    for _,m in self.matches do m.step(dt) end
    if self.dirty then
        self.dirty=false
        self:reconcile()
    end
    for p,user in self.users do
        if user.match==waiting and os.clock()>=user.resend then self:showWaiting(p) end
    end
    for _,m in self.matches do m.flush(dt) end
end
return Queue
