-- The match GUID is a fencing token. Only a journal transition can release it.
local Ledger={}
Ledger.__index=Ledger
function Ledger.new(db,clock,rating)
    return setmetatable({db=db,clock=clock,rating=rating},Ledger)
end

function Ledger:user(id,transform)
    return self.db:UpdateAsync("user_"..id,function(old)
        local p=table.clone(old or {level=1,peak=1,rating=1500,results={},played=0})
        return transform(p)
    end)
end

-- All terminal decisions serialize on this key, including expiry vs settlement.
function Ledger:transition(key,action,payload)
    return self.db:UpdateAsync("duel_"..key,function(old)
        local now=self.clock()
        if not old then
            assert(action=="open","missing journal")
            return {state="open",expires=now+120,ids=payload}
        end
        if old.state~="open" then return old end
        local j=table.clone(old)
        if now>=j.expires or action=="cancel" then
            j.state="void"
        elseif action=="renew" then
            j.expires=now+120
        elseif action=="commit" then
            assert(#payload==#j.ids)
            for i,op in payload do assert(op.id==j.ids[i] and op.key==key) end
            j.state,j.ops="committed",payload
        end
        return j
    end)
end

function Ledger:resolve(key,action,ops)
    local j=self:transition(key,action,ops)
    if j.state=="open" then return false end
    local profiles={}
    if j.state=="committed" then
        for _,op in j.ops do
            self:user(op.id,function(p)
                if p.duelOwner~=key or p.duelApplied==key then return p end
                -- Journal is immutable. Recovery can outlive the ordinary retry horizon.
                local updated=self.rating.apply(p,op,op.at)
                updated.duelApplied=key
                return updated
            end)
        end
    end
    -- No participant is released until every write above has returned.
    for _,id in j.ids do
        profiles[id]=self:user(id,function(p)
            if p.duelOwner==key then p.duelOwner=nil end
            return p
        end)
    end
    return j.state,profiles
end

function Ledger:recover(id)
    local p=self:user(id,function(r) return r end)
    if not p.duelOwner then return p end
    local state,profiles=self:resolve(p.duelOwner,"inspect")
    if state then return profiles[id] end
    return p
end

function Ledger:claim(key,ids,window)
    if #ids~=2 or ids[1]==ids[2] then return end
    local j=self:transition(key,"open",ids)
    if j.state~="open" then return end
    local profiles={}
    for i,id in ids do
        assert(j.ids[i]==id)
        local p=self:user(id,function(r)
            if not r.duelOwner and (r.lockUntil or 0)<=self.clock() then r.duelOwner=key end
            return r
        end)
        if p.duelOwner~=key then
            self:resolve(key,"cancel")
            if p.duelOwner then self:recover(id) end
            return
        end
        profiles[id]=p
    end
    -- Never start a match on a stale cache decision after yielding to storage.
    local gap=math.abs(profiles[ids[1]].rating-profiles[ids[2]].rating)
    if not (gap<=math.clamp(window or 300,50,300)) then
        self:resolve(key,"cancel")
        return
    end
    for i,id in ids do
        local p=profiles[id]
        if #ids==2 and p.rivals and (p.rivals[tostring(ids[3-i])] or 0)>self.clock() then
            self:resolve(key,"cancel")
            return
        end
    end
    j=self:transition(key,"renew")
    if j.state~="open" then self:resolve(key,"inspect") return end
    return profiles,j.expires
end
return Ledger
