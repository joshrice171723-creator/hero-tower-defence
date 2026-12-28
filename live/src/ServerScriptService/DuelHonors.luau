-- Server-only. One versioned record per user, never mixed with entitlement or rank records.
local Store={}
Store.__index=Store
local function integer(n,max)
    return type(n)=="number" and n>=0 and n<=max and n%1==0
end
local function owns(mask,id)
    return integer(id,4) and id>=1 and bit32.btest(mask,2^(id-1))
end
local function decode(v)
    if v==nil then return {version=1,mask=1,wear=1,seq=0,writer=""} end
    assert(type(v)=="table" and v.version==1 and integer(v.mask,15) and owns(v.mask,1)
        and owns(v.mask,v.wear) and integer(v.seq,1e14)
        and type(v.writer)=="string" and #v.writer<=100,"Invalid duel honors")
    return table.clone(v)
end
-- Grow-only milestone bits. Highest observed logical clock wins equip conflicts.
-- Writer id and then cosmetic id give a stable order even on simultaneous choices.
local function merge(old,delta)
    local out=decode(old)
    out.mask=bit32.bor(out.mask,delta.mask)
    if delta.seq>out.seq or delta.seq==out.seq and (delta.writer>out.writer
        or delta.writer==out.writer and delta.wear>out.wear) then
        out.seq,out.writer,out.wear=delta.seq,delta.writer,delta.wear
    end
    return out
end
function Store.new(db,writer,clock,spawn,memory)
    return setmetatable({db=db,writer=writer,clock=clock,spawn=spawn,rows={},memory=memory},Store)
end
function Store:join(id)
    local r=self.rows[id]
    if r then r.left=nil return end
    self.rows[id]={key="u:"..id,data=decode(nil),loaded=false,dirty=false,due=0,failures=0}
    self:tick()
end
function Store:award(id,block,finish,course)
    local r=self.rows[id]
    if not r or r.left then return end
    local mask=bit32.bor(r.data.mask,block and 2 or 0,finish and 4 or 0,course and 8 or 0)
    if mask~=r.data.mask then r.data.mask=mask r.dirty=true end
end
function Store:equip(id,index)
    local r=self.rows[id]
    if not r or r.left or not r.loaded or not owns(r.data.mask,index) or index==r.data.wear then return false end
    if r.data.seq>=1e14 then return false end
    r.data.seq+=1
    r.data.writer=self.writer
    r.data.wear=index
    r.dirty=true
    return true
end
function Store:view(id)
    local r=self.rows[id]
    local d=r.data
    local owned,count={},0
    for i=1,4 do
        owned[i]=owns(d.mask,i)
        if i>1 and owned[i] then count+=1 end
    end
    local status=if not r.loaded then (if r.failures>0 then "Load failed • retrying" else "Loading")
        elseif r.failures>0 then "Unsaved • retrying"
        elseif self.memory then "Server memory only"
        elseif r.dirty then "Saving" else "Synced"
    return {owned=owned,count=count,wear=d.wear,status=status,loaded=r.loaded}
end
function Store:run(r)
    local loading=not r.loaded
    local sent=table.clone(r.data)
    local ok,result=pcall(function()
        if loading then return decode(self.db:GetAsync(r.key)) end
        local ack=self.db:UpdateAsync(r.key,function(old)
            return merge(old,sent)
        end)
        assert(ack~=nil)
        local saved=decode(ack)
        local expected=merge(saved,sent)
        assert(saved.mask==expected.mask and saved.seq==expected.seq
            and saved.writer==expected.writer and saved.wear==expected.wear,"Incomplete acknowledgement")
        return saved
    end)
    r.busy=false
    if not ok then
        r.failures+=1
        r.due=self.clock()+math.min(30,2^(math.min(6,r.failures)-1))
        return
    end
    r.loaded=true
    r.failures=0
    r.data=merge(result,r.data)
    r.dirty=r.data.mask~=result.mask or r.data.seq~=result.seq
        or r.data.writer~=result.writer or r.data.wear~=result.wear
    r.due=self.clock()+(if loading or r.left or self.closing then 0 else 2)
end
function Store:tick()
    local pending=0
    local now=self.clock()
    for id,r in self.rows do
        if r.left and not r.busy and (not r.dirty or now-r.left>120 and not self.closing) then
            if r.dirty then warn("Duel honors retry window exhausted") end
            self.rows[id]=nil
        elseif r.busy or not r.loaded or r.dirty then
            pending+=1
            if not r.busy and now>=r.due then
                r.busy=true
                self.spawn(function() self:run(r) end)
            end
        end
    end
    return pending
end
function Store:leave(id)
    local r=self.rows[id]
    if not r then return end
    r.left=self.clock()
    if r.dirty then r.due=0 end
    self:tick()
end
function Store:close(wait)
    self.closing=true
    local deadline=self.clock()+22
    for _,r in self.rows do r.left=self.clock() r.due=0 end
    while self.clock()<deadline do
        if self:tick()==0 then return true end
        wait(.1)
    end
    return false
end
function Store.memory()
    local values={}
    return {
        GetAsync=function(_,k) return values[k] end,
        UpdateAsync=function(_,k,f) values[k]=f(values[k]) return values[k] end,
    }
end
function Store.open(enabled)
    if not enabled then
        return Store.new(Store.memory(),"memory",os.clock,function(f) f() end,true)
    end
    -- Lazy acquisition keeps the disabled branch entirely offline. Failures retry normally.
    local db
    local function connect()
        db=db or game:GetService("DataStoreService"):GetDataStore("HTD_DuelHonors_v1")
        return db
    end
    local adapter={}
    function adapter:GetAsync(k) return connect():GetAsync(k) end
    function adapter:UpdateAsync(k,f) return connect():UpdateAsync(k,f) end
    return Store.new(adapter,game.JobId,os.clock,task.spawn,false)
end
return Store
