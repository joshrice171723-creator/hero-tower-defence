-- One serialized worker per account. Storage and board reads never stall a match.
local Mastery={}
Mastery.__index=Mastery
local Http=game:GetService("HttpService")
local function guid() return (Http:GenerateGUID(false):gsub("-","")) end
local function today() return math.floor(os.time()/86400) end
local function retry(fn)
    for i=1,3 do
        local ok,value=pcall(fn)
        if ok then return true,value end
        if i<3 then task.wait(i) end
    end
    return false
end
function Mastery.new(store)
    return setmetatable({store=store,users={},rows={},nextRefresh=0,matches=setmetatable({},{__mode="k"})},Mastery)
end
function Mastery:refresh()
    if self.refreshing or self.closing or os.clock()<self.nextRefresh then return end
    self.refreshing=true
    task.defer(function()
        local ok,rows=retry(function() return self.store:top() end)
        if ok then self.rows=rows end
        self.boardDown=not ok
        self.nextRefresh=os.clock()+(self.store.live and 30 or 0)
        self.refreshing=false
    end)
end
function Mastery:work(u)
    if u.busy then return end
    u.busy=true
    task.defer(function()
        if not u.profile and #u.pending==0 then
            local ok,p=retry(function() return self.store:read(u.key,u.tag) end)
            if ok then u.profile=p end
        end
        while #u.pending>0 do
            local r=u.pending[1]
            local ok,p=retry(function() return self.store:save(u.key,r,today(),u.tag) end)
            if not ok or not p then break end
            u.profile=p
            local day=p.days[tostring(r.day)]
            local award=day and day.receipts[r.id]
            if award==nil then u.result="Result expired"
            elseif award>0 then u.result="+"..award.." mastery XP"
            elseif r.category=="casual" then u.result="Casual match recorded"
            elseif not r.windows then u.result="More active play needed for XP"
            else u.result="Daily XP limit reached" end
            table.remove(u.pending,1)
        end
        local profile=u.profile
        if profile and profile.best>(u.indexed or 0) and #u.pending==0 then
            local ok=retry(function() self.store:index(profile.tag,profile.best) end)
            if ok then u.indexed=profile.best self:refresh() end
        end
        u.busy=false
        if #u.pending>0 or u.online and (not profile or profile.best>(u.indexed or 0)) then
            if not self.closing then
                task.delay(30,function()
                    if not self.closing and self.users[u.key]==u then self:work(u) end
                end)
            end
        elseif not u.online then self.users[u.key]=nil end
    end)
end
function Mastery:join(p)
    local key="u"..p.UserId
    local u=self.users[key] or {key=key,tag=guid(),pending={}}
    self.users[key]=u
    u.online=p
    self:work(u)
    self:refresh()
end
function Mastery:leave(p)
    local u=self.users["u"..p.UserId]
    if not u or u.online~=p then return end
    u.online=nil
    if #u.pending>0 then self:work(u)
    elseif not u.busy then self.users[u.key]=nil end
end
function Mastery:close()
    self.closing=true
    local deadline=os.clock()+22
    repeat
        local dirty=false
        for _,u in self.users do
            if #u.pending>0 then dirty=true self:work(u) end
        end
        if not dirty then return true end
        task.wait(.25)
    until os.clock()>=deadline
    warn("Practice storage unavailable at shutdown. Unconfirmed results may be lost.")
    return false
end
function Mastery:view(p)
    local u=self.users["u"..p.UserId]
    if not u or u.online~=p then return end
    local profile=u.profile
    if self.store.live and not self.closing and os.clock()>=self.nextRefresh then self:refresh() end
    local status=if #u.pending>0 then (u.busy and "Saving" or "Save pending")
        elseif not profile then (u.busy and "Loading" or "Profile unavailable")
        else u.result or ""
    local view={status=status,localOnly=not self.store.live,top=self.rows,stale=self.boardDown}
    if profile then
        view.played=profile.soloWins~=nil or profile.casualWins~=nil
        -- This personal view goes to the owner only. The shared scoreboard stays per session.
        view.soloWins,view.soloKills=profile.soloWins or 0,profile.soloKills or 0
        view.casualWins,view.casualKills=profile.casualWins or 0,profile.casualKills or 0
        view.xp=profile.xp
        view.best=profile.best
        view.tag=profile.tag:sub(1,8)
        local day=profile.days[tostring(today())]
        view.used=day and day.earned or 0
    end
    return view
end

-- Count only effective damage following a real attack order or a successful cast.
-- Consecutive hits on one target credit once per 30s window, at most two targets.
local function credit(r,v)
    local window=math.floor(r.engine.time/30)
    if r.window~=window then r.window=window r.targets={} r.count=0 end
    if r.count>=2 or r.targets[v.uid] then return end
    if r.count==0 then r.windows+=1 end
    r.targets[v.uid]=true
    r.count+=1
    r.events+=1
end
function Mastery:begin(E)
    if E.practice or E.mode=="Warmup" or E.mode=="Training" or #E.heroes~=10 then return end
    for _,u in E.heroes do
        local profile=u.player and self.users["u"..u.player.UserId]
        if profile then profile.result=nil end
    end
    local result={id=guid(),hearts={},participants={}}
    local count,hero=0,nil
    for _,u in E.heroes do
        if u.player and not u.bot then
            result.participants[u.player]=u
            count+=1
            hero=u
        elseif not u.bot then return end
    end
    if count==0 then return end
    result.category=count==1 and "solo" or "casual"
    for _,v in E.units do
        if v.code=="hhou" or v.code=="uzig" then result.hearts[v.t]=v end
    end
    self.matches[E]=result
    if count~=1 then return end
    local r={engine=E,hero=hero,owner=hero.player,windows=0,events=0}
    local hit,heal=E.hit,E.heal
    function E.hit(src,dst,amount,kind,...)
        local n=hit(src,dst,amount,kind,...)
        if n>0 and src==hero and dst.t==3-hero.t and not hero.bot then
            if r.casting then r.casting[dst]=true
            elseif (r.attack==dst and E.time<=r.untilTime) or (kind=="spell" and (r.spellUntil or -1)>=E.time) then credit(r,dst) end
        end
        return n
    end
    function E.heal(dst,n)
        local hp=dst.hp
        heal(dst,n)
        if r.casting and dst.t==hero.t and dst.hp>hp then r.casting[dst]=true end
    end
    return r
end
function Mastery.attack(r,u,v)
    if r and r.hero==u and u.target==v.uid and v.alive and u.t~=v.t then
        r.attack=v
        r.untilTime=r.engine.time+8
    end
end
function Mastery.cast(r,cast,E,u,...)
    if not r or r.hero~=u then return cast(E,u,...) end
    local targets={}
    r.casting=targets
    local ok=cast(E,u,...)
    r.casting=nil
    if ok then
        for v in targets do credit(r,v) end
        r.spellUntil=E.time+5
    end
    return ok
end
-- The launch roster determines the category even if every opponent later disconnects.
function Mastery:finish(r,E,owners)
    local result=self.matches[E]
    if not result or E.phase~="ended" or E.practice or (E.winner~=1 and E.winner~=2) then return false end
    local heart=result.hearts[3-E.winner]
    if not heart or heart.alive or heart.hp>0 then return false end
    self.matches[E]=nil
    local stamp=today()
    for p,hero in result.participants do
        local u=self.users["u"..p.UserId]
        if not u or u.online~=p or owners[p]~=hero or hero.player~=p or hero.bot then continue end
        local receipt={id=result.id,day=stamp,category=result.category,won=E.winner==hero.t,kills=hero.kills}
        if result.category=="solo" and r and r.hero==hero and r.engine==E
            and E.time>=120 and r.windows>=4 and r.events>=3 then
            receipt.windows,receipt.events=r.windows,r.events
        end
        table.insert(u.pending,receipt)
        self:work(u)
    end
    return true
end
return Mastery
