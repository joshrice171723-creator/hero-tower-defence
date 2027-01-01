-- Server-local pairing. A duel reserves two opposing positions. Delayed pairs never split.
local Pool={}
Pool.__index=Pool
function Pool.new(cap)
    assert(cap==5000 or cap==7500)
    return setmetatable({cap=cap,serial=0,pending={},reservations={},users={},now=0},Pool)
end
function Pool:register(p)
    if not p or self.users[p] then return false end
    self.users[p]="waiting"
    table.insert(self.pending,{p=p,due=self.now+(self.cap==7500 and 0 or 6)})
    return true
end
-- Close admissions before the last VS window without shortening the actual warm-up.
-- Already invited pairs stay together. Uninvited pairs keep their place in the next row.
Pool.VS_SECONDS=10
local function closed(row,dt)
    local lobby=row.lobby
    return lobby and (lobby:locked() or
        (lobby.phase=="warmup" and lobby.remaining<=Pool.VS_SECONDS+dt))
end
local function reserve(self,pair,dt)
    local row=self.reservations[#self.reservations]
    if self.cap==7500 or not row or #row.pairs>=4 or closed(row,dt) then
        row={pairs={},ready=0}
        table.insert(self.reservations,row)
    end
    table.insert(row.pairs,pair)
    pair.row=row
    if pair.phase=="travel" then
        row.ready+=1
        
    end
end
function Pool:step(dt,onPair,onFinale)
    self.now+=dt
    while self.pending[1] and (self.pending[2] or self.now>=self.pending[1].due) do
        local west=table.remove(self.pending,1)
        local east=if self.cap~=7500 and self.pending[1] then table.remove(self.pending,1) else nil
        self.serial+=1
        local pair={id=self.serial,starter=self.cap==7500,pool=self,players={west.p,east and east.p},cap=self.cap,
            phase="duel",arena=math.random(3),stage=math.random(7),scores={0,0}}
        for _,p in pair.players do self.users[p]=pair end
        reserve(self,pair,dt)
        onPair(pair)
    end
    for i=#self.reservations,1,-1 do
        local row=self.reservations[i]
        if #row.pairs==0 then table.remove(self.reservations,i)
        elseif closed(row,dt) then
            table.remove(self.reservations,i)
            local group={}
            for _,pair in row.pairs do
                if pair.phase=="travel" and pair.invited then
                    pair.phase="finale"
                    table.insert(group,pair)
                    pair.lane=#group
                elseif pair.phase~="closed" then reserve(self,pair,dt) end
            end
            if #group>0 then onFinale(group) end
        end
    end
end
function Pool:finish(pair,phase,side)
    if pair.phase~=phase or (side~=0 and side~=1 and side~=2) then return false end
    if side>0 then pair.scores[side]+=1 end
    if phase=="duel" then pair.phase="ring"
    elseif phase=="ring" then
        pair.phase="travel"
        local row=pair.row
        row.ready+=1
    elseif phase=="finale" then pair.phase="finished" end
    return true
end
function Pool:remove(p)
    local pair=self.users[p]
    self.users[p]=nil
    if pair=="waiting" then
        for i,t in self.pending do if t.p==p then table.remove(self.pending,i) break end end
        return
    end
    if not pair then return end
    for slot,who in pair.players do if who==p then pair.players[slot]=nil end end
    if not next(pair.players) then
        local row=pair.row
        if pair.phase=="travel" then row.ready-=1 end
        pair.phase="closed"
        for i,x in row.pairs do if x==pair then table.remove(row.pairs,i) break end end
    end
    return pair
end
return Pool
