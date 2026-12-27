local M=require(script.Parent.Commerce)
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local Layout=require(S.Layout)
local Access=require(script.Parent.HeroAccess)
local Economy=require(script.Parent.Economy)
local Tokens={}
local function nonce() return Http:GenerateGUID(false) end
local function record(u,grant)
    local stat=C.units[u.code].primary
    local amount=grant[stat] or 0
    if amount<=0 then return end
    -- Keep contributions by their current location, even across a legacy free repick.
    u.primaryGrants=u.primaryGrants or {}
    u.primaryGrants[stat]=(u.primaryGrants[stat] or 0)+amount
end
local function remap(u,nextStat)
    local total=0
    local tomes=table.clone(u.tomes)
    for stat,n in u.primaryGrants or {} do
        assert((stat=="str" or stat=="int" or stat=="agi") and n>=0 and n%1==0 and n<=(tomes[stat] or 0))
        tomes[stat]-=n
        total+=n
    end
    tomes[nextStat]=(tomes[nextStat] or 0)+total
    u.primaryGrants={[nextStat]=total}
    u.tomes=tomes
end
local function valid(E,u)
    return E.tokens and E.tokens[u] and E.phase=="fight" and u.player and not u.bot
        and E.units[u.uid]==u and u.alive and u.hp>0 and not u.selecting and not E.duel and not u.inDuel
end
function Tokens.attach(E)
    if not (Run:IsStudio() or M.enabled) or E.tokens or E.practice or E.mode~="Regular" then return end
    E.tokens={}
    E.recordTome=record
    for _,h in E.heroes do
        if h.player and not h.bot then E.tokens[h]={key=nonce(),left=0,spent=false,safeAt=0} end
    end
    local hit=E.hit
    function E.hit(a,b,n,kind)
        if n>0 then
            for _,v in {a,b} do
                local owner=v and (E.units[v.summoner or v.owner] or v)
                local state=E.tokens[owner]
                if state then state.safeAt=E.time+6 end
            end
        end
        return hit(a,b,n,kind)
    end
end
local function blocked(E,u,state)
    local now=E.time
    if now<state.safeAt or (u.nextHit>0 and u.nextHit+6>now) then return "Wait six seconds out of combat." end
    if u.goal or u.target or u.followGoal or u.gate or u.transit or u.formCode or u.burn or u.autoAiming
        or u.protected or u.revivePos then return "Stop moving and finish active actions." end
    for k,v in u do
        if type(v)=="number" and string.sub(k,-5)=="Until" and v>now then return "Wait for active effects to end." end
    end
    for id in u.effects do if id~="aura" then return "Wait for active effects to end." end end
    for i,id in u.abilityCodes do
        if id=="ANdp" and u.cds[i]>now then return "Wait for the summon to finish." end
    end
    for _,id in {"I00H","I00N"} do
        if (u.itemTimers[id] or 0)>now then return "Wait for the area effect to end." end
    end
    local home=false
    for _,v in E.units do
        if not v.alive then continue end
        if v.summoner==u.uid or v.rainSource==u and (v.rainUntil or 0)>now then return "Wait for summons or spells to expire." end
        if v.target==u.uid and v.t~=u.t then return "An enemy is targeting you." end
        for _,effect in v.effects or {} do if effect.source==u then return "Wait for active spells to end." end end
        -- Both camps have a neutral donor. Check the actual server-side island.
        local donor=(v.code=="n001" and v.t==u.t) or (v.code=="n002" and v.t==0)
        if donor and Layout.zone(v.x,v.y)==u.t and Layout.zone(u.x,u.y)==u.t
            and (v.x-u.x)^2+(v.y-u.y)^2<=500^2 then home=true end
    end
    if not home then return "Stand inside your home healing pool." end
end
function Tokens.view(E,u)
    if not E.tokens or not E.tokens[u] or not u.player then return end
    local s=E.tokens[u]
    if M.enabled then
        local count=M.wallet.balance(u.player)
        if count==nil then return end
        s.left=count
    end
    local choices,occupied={},{}
    for _,h in E.heroes do occupied[h.code]=true end
    for _,id in C.heroes[u.t] do
        if not occupied[id] and Access.allowed(u.player.UserId,id,u.t,false) then table.insert(choices,id) end
    end
    return {key=s.key,left=s.left,product=M.product,live=M.enabled,claimed=s.spent or s.left>0,choices=choices}
end
local function stage(E,u,code)
    -- Build a candidate off the live actor. replaceHero resets motion and initializes source skills.
    local nextHero=table.clone(u)
    remap(nextHero,C.units[code].primary)
    E.replaceHero(nextHero,code)
    Economy.gear(E,nextHero)
    nextHero.x,nextHero.y=u.x,u.y
    nextHero.hp=math.min(u.hp,nextHero.maxHp,u.hp/u.maxHp*nextHero.maxHp)
    nextHero.mp=math.min(u.mp,nextHero.maxMp,u.maxMp>0 and u.mp/u.maxMp*nextHero.maxMp or 0)
    local lock=0
    for _,untilTime in u.cds do lock=math.max(lock,untilTime) end
    for i in nextHero.cds do nextHero.cds[i]=lock end
    return nextHero
end
local function swap(E,room,p,u,key,code,commit)
    if not (Run:IsStudio() or M.enabled) or not valid(E,u) or u.player~=p then return "Repick unavailable." end
    local state=E.tokens[u]
    if state.key~=key then return "Selection expired." end
    local seat=room:find(p.UserId)
    if not seat or seat.t~=u.t or seat.code~=u.code or seat.selecting then return "Draft unavailable." end
    if code=="pack" then
        if M.enabled then
            if state.left>0 or os.clock()<(state.promptAt or 0) then return "Check your token balance." end
            state.promptAt=os.clock()+5
            state.key=nonce()
            if not M.prompt(p) then return "Checkout unavailable." end
            return "Only a confirmed receipt adds tokens."
        end
        if state.spent then return "Test pack already granted." end
        state.key,state.left,state.spent=nonce(),10,true
        return "Studio test pack granted. No charge."
    end
    if ((not M.enabled or not commit) and state.left<1) or type(code)~="string" or #code~=4 or code==u.code
        or not room:available(u.t,code,seat) then return "Choose a different unlocked hero." end
    for _,h in E.heroes do if h.code==code then return "Hero already in play." end end
    local reason=blocked(E,u,state)
    if reason then return reason end
    if M.enabled and not commit then return nil end
    local ok,candidate=pcall(stage,E,u,code)
    if not ok then return "Swap failed. Token kept." end
    -- Entire transaction is non-yielding. Preserve actor identity, owner and match references.
    local nextKey=nonce()
    table.clear(u)
    for k,v in candidate do u[k]=v end
    seat.code=code
    state.left,state.key,state.safeAt=math.max(0,state.left-1),nextKey,E.time+1
    return C.units[code].name.." selected. Assign your skills."
end
function Tokens.request(E,room,p,u,key,code,here)
    if not M.enabled then return swap(E,room,p,u,key,code,true) end
    if not valid(E,u) or u.player~=p or not here() then return "Repick unavailable." end
    local state=E.tokens[u]
    if state.busy then return "Repick pending." end
    state.left=M.wallet.balance(p) or 0
    local problem=swap(E,room,p,u,key,code,false)
    if problem then return problem end
    state.busy=true
    local prior=u.code
    local id=nonce()
    local reserved=M.wallet.reserve(p,id)
    local delivered=false
    local message="Could not reserve a token. Check your balance."
    if reserved and here() and u.code==prior and E.tokens[u]==state and state.key==key then
        -- The match, collision, combat, and ownership checks must run again after yielding.
        local ok,result=pcall(swap,E,room,p,u,key,code,true)
        delivered=ok and state.key~=key and u.code==code
        message=ok and result or "Swap failed."
    end
    if state.key==key then state.key=nonce() end
    state.busy=false
    task.spawn(M.wallet.finish,p.UserId,id,delivered)
    return message
end
-- Walk a private Room with the owner's current hero. The combat actor stays
-- vulnerable at the well. No global room reset, immunity or delayed combat orders.
local Room=require(script.Parent.Room)
local function eligible(E,u,s)
    return valid(E,u) and not blocked(E,u,s)
end
function Tokens.open(E,p,u,key)
    if not valid(E,u) or u.player~=p then return "Repick unavailable." end
    local s=E.tokens[u]
    if s.busy or s.draft or s.key~=key or s.left<1 then return "Check your token balance." end
    local reason=blocked(E,u,s)
    if reason then return reason end
    local room=Room.new()
    local seat={id=p.UserId,t=u.t,choice=u.t}
    room.players={seat}
    room:begin(seat)
    -- Random is not a paid choice. Keep the current hero reserved.
    room.random=function() return u.code end
    s.key=nonce()
    s.draft={room=room,seat=seat,untilTime=E.time+50}
    return "Click an unlocked hero to spend one token. X cancels."
end
function Tokens.cancel(E,u)
    local s=E and E.tokens and E.tokens[u]
    if s and s.draft then s.draft=nil s.key=nonce() end
end
function Tokens.input(E,u,action,key,x,y)
    local s=E and E.tokens and E.tokens[u]
    if not s or not s.draft then return false end
    if key==s.key then
        local d=s.draft
        if action=="cancelPick" then Tokens.cancel(E,u)
        elseif action=="pickMove" or action=="pickWalk" then
            if type(x)=="number" and type(y)=="number" and math.abs(x)<8192 and math.abs(y)<8192 then
                if action=="pickMove" then d.room.walkers[d.seat.id].last=nil end
                d.room:order(d.seat,action=="pickMove" and "move" or "walk",x,y)
            end
        end
    end
    return true
end
function Tokens.walk(E,room,p,u,here,notify)
    local s=E and E.tokens and E.tokens[u]
    local d=s and s.draft
    if not d then return end
    if E.time>=d.untilTime or not eligible(E,u,s) then
        Tokens.cancel(E,u)
        notify("Repick cancelled. Token kept.",u)
        return
    end
    if d.pending then return end
    d.room:step(.1,function(seat,code)
        local target=d.room.walkers[p.UserId].destination
        if not target or target.code~=code or code==u.code then return false end
        d.pending=true
        local key=s.key
        -- The wallet can yield. Never suspend the match heartbeat.
        task.defer(function()
            local function current()
                return here() and s.draft==d and s.key==key and E.time<d.untilTime
            end
            if not current() then return end
            local msg=Tokens.request(E,room,p,u,key,code,current)
            if s.draft==d then
                Tokens.cancel(E,u)
                if here() then notify(msg,u) end
            end
        end)
        return false
    end)
end
function Tokens.project(E,u,view)
    local s=E and E.tokens and E.tokens[u]
    local d=s and s.draft
    if not d or E.phase~="fight" then return end
    view.selecting,view.pickUntil,view.pickKey=true,d.untilTime,s.key
    view.x,view.y,view.angle=d.seat.x,d.seat.y,d.seat.angle
end
return Tokens
