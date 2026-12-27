-- Queue items are disposable hints. Only conditional writes confer a seat.
local Pool={}
Pool.__index=Pool
function Pool.new(map,q,clock,guid)
    return setmetatable({map=map,q=q,now=clock,guid=guid},Pool)
end
local function key(id) return "u"..id end
function Pool:get(id) return self.map:GetAsync(key(id)) end
function Pool:enter(g)
    local hint={}
    for _,s in g.seats do
        local v=self.map:UpdateAsync(key(s.id),function(old)
            if old and old.untilAt>self.now() then return nil end
            return {id=s.id,token=s.token,source=g.source,team=g.team,state="open",untilAt=self.now()+90}
        end,100)
        if not v or v.token~=s.token then return false end
        table.insert(hint,s)
    end
    self.q:AddAsync(hint,70)
    return true
end
function Pool:change(s,fn)
    return self.map:UpdateAsync(key(s.id),function(v)
        if v and v.token==s.token and v.untilAt>self.now() then return fn(v) end
        return nil
    end,110)
end
function Pool:release(s,active)
    self:change(s,function(v)
        if v.state=="in" and (not active or v.job~=active) then return nil end
        return {untilAt=0}
    end)
end
local Party=require(script.Parent.PlazaParty)
function Pool:work(reserve)
    local hints,receipt=self.q:ReadAsync(100,false,0)
    if not hints or #hints==0 then return end
    local list,seen={},{}
    for _,hint in hints do
        local group={list={}}
        for _,s in hint do
            local v=self:get(s.id)
            if seen[s.id] or not v or v.state~="open" or v.token~=s.token or v.untilAt<=self.now()+10 then break end
            seen[s.id]=true
            table.insert(group.list,{ticket=#list+#group.list+1,team=v.team,party=group,seat=v})
        end
        if #group.list==#hint then
            for _,a in group.list do table.insert(list,a) end
        end
    end
    for _,batch in Party.plan(list) do
        local mid=self.guid()
        local seats={}
        local deadline=self.now()+45
        for _,entry in batch.players do
            local s=entry.actor.seat
            local held=self:change(s,function(v)
                if v.state~="open" then return nil end
                v.t=entry.side
                v.mid,v.state,v.lease,v.untilAt=mid,"held",deadline,deadline+45
                return v
            end)
            if held and held.mid==mid then table.insert(seats,held) end
        end
        -- Publish only complete batches. A partial claim can never dispatch.
        if #seats==#batch.players then
            local ok,code,private=pcall(reserve)
            if ok and code and private and private~="" and self.now()<deadline-10 then
                self.map:SetAsync("m"..private,{mid=mid,seats=seats,deadline=deadline},65)
                self.map:SetAsync("r"..mid,{code=code,deadline=deadline},60)
                continue
            end
        end
        for _,v in seats do self:release(v) end
    end
    self.q:RemoveAsync(receipt)
end
function Pool:send(s,mid,source)
    local m=self.map:GetAsync("r"..mid)
    if not m or m.deadline<=self.now()+5 then return end
    return self:change(s,function(v)
        if v.mid~=mid or v.source~=source or (v.state~="held" and v.state~="sent") then return nil end
        v.state="sent"
        return v
    end)
end
function Pool:admit(id,private,job)
    local v=self:get(id)
    if not v or v.state~="sent" or v.lease<=self.now() then return end
    local mid=v.mid
    local m=self.map:UpdateAsync("m"..private,function(row)
        if not row or row.mid~=mid or row.deadline<=self.now() or row.job and row.job~=job then return nil end
        for _,s in row.seats do
            if s.id==id and s.token==v.token and s.t==v.t and s.source==v.source then
                row.job=job
                return row
            end
        end
        return nil
    end,65)
    if not m or m.job~=job then return end
    local seat=self:change(v,function(x)
        if x.mid~=mid or x.state~="sent" or x.lease<=self.now() then return nil end
        x.state,x.job,x.untilAt="in",job,self.now()+90
        return x
    end)
    return seat,#m.seats
end
function Pool:renew(s,job)
    return self:change(s,function(v)
        if v.state~="in" or v.job~=job then return nil end
        v.untilAt=self.now()+90
        return v
    end)
end
return Pool
