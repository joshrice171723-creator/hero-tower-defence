-- No remote accepts a hero id. A choice requires a server-simulated circle entry.
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local D=require(S.Selection)
local Path=require(script.Parent.Path)
local Terrain=require(S.TerrainData)
local Access=require(script.Parent.HeroAccess)
local Tiers=require(S.HeroTiers)
local Room={}
Room.__index=Room
local function bounded(t,x,y)
    return y>=3020 and y<=5210 and x>=(t==1 and -4960 or -1312) and x<=(t==1 and -2144 or 1520)
end
function Room.new()
    return setmetatable({players={},walkers={},mode="Regular",phase="lobby",remaining=0},Room)
end
function Room:count(t)
    local n=0
    for _,p in self.players do if p.t==t then n+=1 end end
    return n
end
function Room:available(t,code,except)
    local team=self.mode=="Enemy" and 3-t or t
    if not except or not Access.allowed(except.id,code,team,self.mode=="Enemy") then return false end
    for _,p in self.players do if p~=except and p.code==code then return false end end
    return true
end
function Room:random(p)
    local codes={}
    for _,code in C.heroes[p.pen] do
        if self:available(p.t,code,p) then table.insert(codes,code) end
    end
    return codes[math.random(#codes)]
end
function Room:find(id)
    for i,p in self.players do if p.id==id then return p,i end end
end
function Room:cancel()
    self.phase="lobby" self.remaining=0
end
function Room:begin(p)
    p.warming=nil
    p.ready=false p.selecting=true p.code=nil p.random=false
    p.pen=self.mode=="Enemy" and 3-p.t or p.t
    local used={}
    for _,q in self.players do if q~=p and q.t==p.t and q.spawn then used[q.spawn]=true end end
    for i=1,5 do if not used[i] then p.spawn=i break end end
    local at=D.starts[p.pen][p.spawn]
    p.x,p.y,p.angle=at.x,at.y,at.angle
    self.walkers[p.id]={}
    self:cancel()
    if self.mode=="Random" then
        p.code=self:random(p) p.random=true p.selecting=false
        p.x,p.y=D.home(p.t)
    end
end
function Room:add(player)
    if #self.players>=10 or self:find(player.UserId) then return end
    local p={id=player.UserId,name=player.DisplayName,t=self:count(1)<=self:count(2) and 1 or 2,mode="Regular",handicap=0}
    table.insert(self.players,p)
    local countdown=self.phase=="countdown" and self.remaining
    self:begin(p)
    if countdown then self.phase="countdown" self.remaining=countdown end
end
function Room:vote()
    local votes={Regular=0,Enemy=0,Random=0}
    for _,p in self.players do votes[p.mode]+=1 end
    local nextMode="Regular"
    for _,m in {"Random","Enemy"} do if votes[m]>votes[nextMode] then nextMode=m end end
    if nextMode~=self.mode then
        self.mode=nextMode
        for _,p in self.players do self:begin(p) end
    end
end
function Room:leave(id)
    local p,i=self:find(id)
    if not p then return end
    self.walkers[id]=nil
    table.remove(self.players,i)
    local wasCounting=self.phase=="countdown"
    self:vote()
    self:tryStart(wasCounting)
end
-- Draft positions are provisional until Sun, Moon or Auto is confirmed.
function Room:choose(p,choice)
    if choice~=0 and choice~=1 and choice~=2 then return "Choose Sun, Moon or Auto." end
    local counts={0,0}
    for _,seat in self.players do
        if seat~=p and seat.choice~=nil then counts[seat.t]+=1 end
    end
    local t=choice==0 and (counts[1]<=counts[2] and 1 or 2) or choice
    local time=self.phase=="countdown" and self.remaining
    if counts[t]>=5 then
        p.choice=nil
        p.blocked=t
        self:begin(p)
        if time then self.phase="countdown" self.remaining=time end
        return t==1 and "Sun full. Choose Moon or wait for Sun." or "Moon full. Choose Sun or wait for Moon."
    end
    if t~=p.t then
        local old=p.t
        if self:count(t)==5 then
            for _,other in self.players do
                if other.t==t and other.choice==nil then
                    p.t,other.t=t,old
                    self:begin(other)
                    break
                end
            end
        end
        p.t=t
        self:begin(p)
    end
    p.blocked=nil
    p.choice=choice
    if time then self.phase="countdown" self.remaining=time end
end
-- Picking and committing to a mode are separate server decisions.
function Room:hasPick(seat)
    return seat and seat.choice~=nil and not seat.selecting and seat.code~=nil
        and self:available(seat.t,seat.code,seat)
end
function Room:plan()
    local count={0,0}
    local ready=0
    for _,seat in self.players do
        seat.inRound=seat.ready and self:hasPick(seat) or false
        if seat.inRound then
            count[seat.t]+=1
            ready+=1
        end
    end
    return count[1],count[2],ready
end
function Room:quick(seat)
    if not self:hasPick(seat) then return false end
    seat.warming=true
    seat.ready=true
    return true
end
function Room:tryStart(short)
    local sun,moon,ready=self:plan()
    local n=sun+moon
    if n==0 then self:cancel() return false end
    if self.phase=="countdown" then return true end
    if short or (#self.players>=6 and ready==#self.players) then
        self.phase="countdown"
        self.remaining=ready==#self.players and .1 or 12
        return true
    end
    return false
end
function Room:lock()
    local s,m=self:plan()
    if s+m==0 then self:cancel() return false end
    for i=#self.players,1,-1 do
        local p=self.players[i]
        if not p.inRound then
            self.walkers[p.id]=nil
            table.remove(self.players,i)
        end
    end
    self.locked=true -- The next selection here is an in-match repick.
    return true
end

function Room:request(id,action,a,b)
    local p=self:find(id)
    if not p then return "All seats are taken." end
    if action=="team" then
        return self:choose(p,a)
    elseif p.choice==nil then return "Choose Sun, Moon or Auto first."
    elseif action=="mode" and (a=="Regular" or a=="Random" or a=="Enemy") then
        p.mode=a self:vote()
    elseif action=="handicap" and (a==0 or a==1 or a==2) then
        p.handicap=a
    elseif action=="unpick" and self.mode~="Random" and not p.selecting then
        self:begin(p)
    elseif action=="ready" or action=="start" then
        if not self:hasPick(p) then return "Choose a hero first." end
        p.ready=action=="start" or a==true
        p.warming=true
        if not p.ready then self:tryStart(false) return end
        if not self:tryStart(true) then return "Waiting for everyone to choose a hero." end
    end
end
function Room:order(p,action,x,y)
    if not p or not p.selecting or p.choice==nil then return end
    local w=self.walkers[p.id]
    if action=="walk" and x*x+y*y<=2 and x%1==0 and y%1==0 then
        w.dx=x w.dy=y w.left=.45 w.nodes=nil w.destination=nil
    elseif action=="move" and bounded(p.pen,x,y) then
        local a,b=Path.closest(x,y)
        if a and bounded(p.pen,a,b) then
            w.nodes=Path.find(p.x,p.y,a,b)
            w.destination=D.contact(p.pen,x,y,not self.locked) or false
            -- A locked pad can already be underfoot when Studio unlocks it.
            -- Only a new explicit walk to that pad may retry the ordinary selection.
            if w.destination and w.destination==w.last and w.last.code and not self.locked
                and Tiers.byCode[w.last.code]~="Free" and game:GetService("RunService"):IsStudio()
                and self:available(p.t,w.last.code,p) then w.last=nil end
            w.i=1 w.left=0
        end
    end
end
local function walk(p,w,dt)
    local stride=C.units.efon.speed*dt
    local x,y=p.x,p.y
    if (w.left or 0)>0 then
        w.left-=dt
        local n=math.max(1,math.sqrt(w.dx*w.dx+w.dy*w.dy))
        x+=stride*w.dx/n y+=stride*w.dy/n
    elseif w.nodes and w.nodes[w.i] then
        local a=w.nodes[w.i]
        local dx,dy=a.x-x,a.y-y
        local len=math.sqrt(dx*dx+dy*dy)
        if len<=stride then x=a.x y=a.y w.i+=1
        else x+=stride*dx/len y+=stride*dy/len end
    else return end
    if bounded(p.pen,x,y) and Terrain.walkable(x,y) then
        if x~=p.x or y~=p.y then p.angle=math.atan2(y-p.y,x-p.x) end
        p.x=x p.y=y
    end
end
function Room:step(dt,reassign)
    local chosen=false
    for _,p in self.players do
        if not p.selecting or p.choice==nil then continue end
        local w=self.walkers[p.id]
        walk(p,w,dt)
        local pad=D.contact(p.pen,p.x,p.y,not self.locked)
        -- Crossing an inner stand on a click path to an outer hero is not a pick.
        if pad and w.destination~=nil and w.destination~=pad
            and (pad.legendary or (not self.locked and w.destination)) then pad=nil end
        if pad and w.last~=pad then
            local code=pad.code or self:random(p)
            if self:available(p.t,code,p) and (not reassign or reassign(p,code)) then
                p.code=code p.random=pad.code==nil p.ready=true p.selecting=false
                p.x,p.y=D.home(p.t)
                p.angle=-math.pi*.5
                if not reassign then chosen=true p.warming=nil p.ready=false end
            end
        end
        w.last=pad
    end
    return chosen
end
function Room:roster(lookup)
    local result={}
    for t=1,2 do
        local humans,selected,free={},{},table.clone(Tiers.groups[t].Free)
        for _,p in self.players do
            if p.t==t then table.insert(humans,p) end
            if p.pen==t then
                table.insert(selected,p.code)

            end
        end
        -- Validate the actual recipient. Enemy picks may be handed to a different player.
        -- Reserve all valid picks before filling vacancies so a bot cannot steal a selection.
        local reserved={}
        for i=1,5 do
            local seat,code=humans[i],selected[i]
            if code and not reserved[code] and Access.allowed(seat and seat.id,code,t,self.mode=="Enemy") then
                reserved[code]=true
                local j=table.find(free,code)
                if j then table.remove(free,j) end
            else selected[i]=nil end
        end
        for i=1,5 do
            local seat=humans[i]
            local code=selected[i] or table.remove(free,math.random(#free))
            table.insert(result,{t=t,code=code,player=seat and lookup(seat.id),handicap=seat and seat.handicap,name=seat and seat.name,random=seat and seat.random})
        end
    end
    return result
end
return Room
