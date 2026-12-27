-- Same server code in both places. Keep disabled until private deployment.
local config=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Deployment"))
local Cluster={}
Cluster.__index=Cluster
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Access=require(script.Parent.HeroAccess)
local function guid() return game:GetService("HttpService"):GenerateGUID(false) end
local function localPlayer(p) return Players:GetPlayerByUserId(p.UserId)==p end
local function later(fn,...) task.spawn(pcall,fn,...) end
function Cluster.new(queue,bus)
    if not config.enabled or Run:IsStudio() then return end
    assert(config.universe>0 and game.GameId==config.universe and config.lobby>0 and config.battle>0
        and config.lobby~=config.battle and (game.PlaceId==config.lobby or game.PlaceId==config.battle))
    local ms=game:GetService("MemoryStoreService")
    local tp=game:GetService("TeleportService")
    local prefix="HTD.plaza2."..config.battle
    local pool=require(script.Parent.Pool).new(ms:GetHashMap(prefix..".leases"),ms:GetQueue(prefix,25),os.time,guid)
    local self=setmetatable({pool=pool,tp=tp,queue=queue,bus=bus,battle=game.PlaceId==config.battle,
        tickets={},arrivals={},returns={},joining={},job=game.JobId},Cluster)
    queue.cluster=self
    tp.TeleportInitFailed:Connect(function(p,_,_,place,opt)
        local s=self.tickets[p]
        if place==config.battle and s and s.sent and opt and opt.ReservedServerAccessCode==s.sent.code then
            self:retry(s,p)
        elseif place==config.lobby and self.returns[p] then self.returns[p].failed=true end
    end)
    return self
end
function Cluster:cancel(g)
    if g.closed then return end
    g.closed=true
    for _,a in g.actors do
        if self.tickets[a.player]==g then self.tickets[a.player]=nil end
    end
    g.reset()
    for _,s in g.seats do later(self.pool.release,self.pool,s) end
end
function Cluster:submit(actors,reset)
    local g={actors=actors,reset=reset,source=self.job,seats={},team=actors[1].team,
        deadline=os.time()+70,busy=true,retries={}}
    for _,a in actors do
        if not localPlayer(a.player) or self.tickets[a.player] then reset() return end
        table.insert(g.seats,{id=a.player.UserId,token=guid()})
    end
    if not next(self.tickets) then self.readAfter=os.time()+2 end
    for _,a in actors do self.tickets[a.player]=g end
    task.spawn(function()
        local ok,added=pcall(self.pool.enter,self.pool,g)
        if g.closed then
            for _,s in g.seats do later(self.pool.release,self.pool,s) end
        elseif not ok or not added then self:cancel(g)
        else g.busy=false end
    end)
end
function Cluster:teleport(g,list)
    if g.closed then return end
    local ok=pcall(function()
        local opt=Instance.new("TeleportOptions")
        opt.ReservedServerAccessCode=g.sent.code
        self.tp:TeleportAsync(config.battle,list,opt)
    end)
    if not ok then for _,p in list do self:retry(g,p) end end
end
function Cluster:retry(g,p)
    if g.closed or self.tickets[p]~=g or not localPlayer(p) then return end
    if g.retries[p] or os.time()+5>=g.sent.deadline then self:cancel(g) return end
    g.retries[p]=true
    task.delay(1,function()
        if self.tickets[p]==g and localPlayer(p) then self:teleport(g,{p}) end
    end)
end
function Cluster:poll(g)
    local first=g.seats[1]
    local v=self.pool:get(first.id)
    if not v or v.token~=first.token then self:cancel(g) return end
    if not v.mid then return end
    local r=self.pool.map:GetAsync("r"..v.mid)
    if not r then return end
    for _,s in g.seats do
        if g.closed or not self.pool:send(s,v.mid,self.job) then self:cancel(g) return end
    end
    if g.closed then return end
    local list={}
    for _,a in g.actors do
        if self.tickets[a.player]~=g or not localPlayer(a.player) then self:cancel(g) return end
        table.insert(list,a.player)
    end
    g.sent,g.deadline=r,math.min(r.deadline,os.time()+30)
    self:teleport(g,list)
end
function Cluster:home(p)
    if not localPlayer(p) or self.returns[p] then return end
    local flag={}
    self.returns[p]=flag
    task.spawn(function()
        for attempt=1,3 do
            if not localPlayer(p) then return end
            flag.failed=false
            local ok=pcall(self.tp.TeleportAsync,self.tp,config.lobby,{p})
            if ok then
                for _=1,20 do
                    task.wait(1)
                    if not localPlayer(p) then return end
                    if flag.failed then break end
                end
            end
            task.wait(attempt)
        end
        if localPlayer(p) then p:Kick("Lobby transfer unavailable. Rejoin through the start place.") end
    end)
end
function Cluster:finish()
    if self.closed then return end
    self.closed=true
    for _,p in Players:GetPlayers() do self:home(p) end
end
function Cluster:arrive(p)
    if self.joining[p] or not localPlayer(p) then return end
    self.joining[p]=true
    if self.started or self.closed or game.PrivateServerId=="" or game.PrivateServerOwnerId~=0
        or p:GetJoinData().SourcePlaceId~=config.lobby then self:home(p) return end
    Access.join(p,true)
    if not localPlayer(p) or self.closed or self.started then self:home(p) return end
    local ok,s,n=pcall(self.pool.admit,self.pool,p.UserId,game.PrivateServerId,self.job)
    if not ok or not s then self:home(p) return end
    if self.started or self.closed or not localPlayer(p) then
        later(self.pool.release,self.pool,s,self.job)
        self:home(p)
        return
    end
    self.arrivals[p]=s
    self.expected=n
    self.deadline=self.deadline or os.time()+18
    self:check()
end
function Cluster:check()
    if self.started or self.closed or not self.deadline then return end
    local list={}
    for p,s in self.arrivals do
        if localPlayer(p) then table.insert(list,{p=p,s=s}) end
    end
    if #list<self.expected and os.time()<self.deadline then return end
    if #list~=self.expected or #list==0 then self:finish() return end
    self.started=true
    table.sort(list,function(a,b) return a.s.id<b.s.id end)
    self.queue.matches[1].launch(list)
end
function Cluster:leave(p)
    if self.joining then self.joining[p]=nil end
    local s=self.tickets[p]
    if s and not s.sent then self:cancel(s) end
    local a=self.arrivals[p]
    if a then later(self.pool.release,self.pool,a,self.job) end
    self.arrivals[p],self.tickets[p],self.returns[p]=nil,nil,nil
    Access.leave(p)
end
function Cluster:tick()
    local now=os.time()
    if self.battle then
        self:check()
        if self.closed then return end
        for p,s in self.arrivals do
            if now>=s.untilAt-10 then self:finish() return end
            if not s.busy and now>=s.untilAt-45 then
                s.busy=true
                task.spawn(function()
                    local ok,v=pcall(self.pool.renew,self.pool,s,self.job)
                    if ok and v then s.untilAt=v.untilAt end
                    s.busy=false
                end)
            end
        end
        return
    end
    if not next(self.tickets) then return end
    -- Let other sources publish their group hints after the shared bell.
    if not self.working and now>=(self.readAfter or 0) then
        self.working=true
        task.spawn(function()
            pcall(self.pool.work,self.pool,function() return self.tp:ReserveServerAsync(config.battle) end)
            self.working=false
        end)
    end
    local seen={}
    for _,g in self.tickets do
        if seen[g] then continue end
        seen[g]=true
        if now>=g.deadline then self:cancel(g)
        elseif not g.sent and not g.busy then
            g.busy=true
            task.spawn(function()
                local ok=pcall(self.poll,self,g)
                g.busy=false
                g.errors=ok and 0 or (g.errors or 0)+1
                if g.errors>=4 then self:cancel(g) end
            end)
        end
    end
end
return Cluster
