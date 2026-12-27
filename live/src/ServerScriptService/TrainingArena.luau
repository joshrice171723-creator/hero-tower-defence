-- Solo Studio only. This module has no listeners and never touches an existing match.
local Run=game:GetService("RunService")
assert(Run:IsStudio(),"Training is Studio-only")
local Shared=game:GetService("ReplicatedStorage").Shared
local C=require(Shared.Catalog)
local roster=require(Shared.TrainingRoster)
local Engine=require(script.Parent.Engine)
local Spells=require(script.Parent.Spells)
local Arena={}
local generation=0
local allowed={move=true,attack=true,steer=true,stop=true,hold=true,advance=true,
    cast=true,warCryAuto=true,warCryAim=true}
local function faction(code)
    if type(code)~="string" or #code~=4 then return end
    for t,list in ipairs(C.heroes) do
        if table.find(list,code) then return t end
    end
end

local function troop(t)
    return t==1 and "hfoo" or "ugho"
end
local function target(E,key,x,y)
    local u=E.heroes[1]
    local ally=key=="ally"
    local t=ally and u.t or 3-u.t
    local v=E.spawn(troop(t),t,x,y)
    v.noAttack,v.noLane=true,true
    v.bonus.hp,v.bonus.mp=5000,1500
    E.recalc(v)
    v.hp,v.mp=v.maxHp*(ally and .45 or 1),v.maxMp
    E.practice[key]=v.uid
    return v
end

local function refill(E)
    local u=E.heroes[1]
    u.hp,u.mp,u.nextHit=u.maxHp,u.maxMp,0
    for i in ipairs(u.abilityCodes) do u.cds[i]=0 end
    -- Use the same corpse rules as combat for raise and resurrection skills.
    if u.ranks.AHre or u.ranks.AUan or u.ranks.Arai then
        local body=E.spawn(troop(u.t),u.t,u.x-100,u.y)
        E.kill(body,nil)
    end
end

local function exhibit(E)
    local a=E.practice
    local u=E.heroes[1]
    local v=E.spawn(a.enemy,3-u.t,590,-1440)
    v.noLane=true
    v.noAttack=not a.firing
    if not a.firing then v.nextSupport=math.huge end
    a.still=v.uid
    if C.units[v.code].structureOnly then
        local wall=E.spawn("owtw",u.t,320,-1240)
        wall.noAttack,wall.noLane=true,true
        a.wall=wall.uid
    end
end

function Arena.step(E)
    local a=E.practice
    -- One damage bucket per fixed engine tick. Only the aggregate goes over the wire.
    local tick=math.round(E.time*10)
    local history=E.trainingHistory
    history[tick]=history[tick] or 0
    E.windowDamage-=history[tick-50] or 0
    history[tick-50]=nil
    a.dps=math.max(0,E.windowDamage)/5
    -- Repeated refreshes must not leave an unlimited summon army on the field.
    local count=0
    for _,v in E.units do
        count+=1
        if v~=E.heroes[1] then v.noLane=true end
    end
    if count>32 then
        local ids={}
        for id,v in E.units do
            if v~=E.heroes[1] and id~=a.still and id~=a.moving and id~=a.ally and id~=a.wall then
                table.insert(ids,id)
            end
        end
        for _,id in ids do E.remove(E.units[id]) end
        E.say("Summons cleared. Reset for a clean test.")
    end
    if a.enemy then
        if not E.units[a.still] or (a.wall and not E.units[a.wall]) then
            if E.units[a.still] then E.remove(E.units[a.still]) end
            if E.units[a.wall] then E.remove(E.units[a.wall]) end
            exhibit(E)
        end
        return
    end
    if not E.units[a.still] then target(E,"still",360,-1440) end
    if not E.units[a.ally] then target(E,"ally",60,-1190) end
    local runner=E.units[a.moving] or target(E,"moving",540,-1380)
    if not runner.goal then
        E.move(runner,540,runner.y>=-1440 and -1720 or -1160)
    end
end

local function open(p,code,t,say,fx,enemy,firing)
    generation+=1
    -- Fresh ids prevent cached models and old target orders crossing a switch.
    local E=Engine.new({{t=t,code=code,player=p,name=p.DisplayName}},
        "Training",say,fx,(generation%128+1)*65536)
    E.practice={session=generation,total=0,enemy=enemy,firing=firing}
    E.trainingHistory,E.windowDamage={},0
    E.nextDuel=nil
    local u=E.heroes[1]
    E.warp(u,180,-1440)
    u.level=10
    E.recalc(u)
    for i,id in ipairs(u.abilityCodes) do
        u.skillPoints=C.spells[id].max
        while Spells.learn(E,u,i) do end
    end
    u.skillPoints=0
    refill(E)
    Arena.step(E)
    -- Observe resolved HP loss. Keep the engine's mitigation, procs and hit return value.
    local kill=E.kill
    function E.kill(v,source)
        if v==u then
            v.hp,v.mp=v.maxHp,v.maxMp
            E.say("Lethal hit • restored",u)
            return
        end
        kill(v,source)
    end
    local hit=E.hit
    function E.hit(src,dst,amount,kind,...)
        local n=hit(src,dst,amount,kind,...)
        local a=E.practice
        if n>0 and src and src.uid==a.still then a.incoming=n end
        if n>0 and (dst.uid==a.still or dst.uid==a.moving) then
            a.last,a.kind,a.total=n,kind or "hit",a.total+n
            a.victim=if a.enemy then "Enemy" elseif dst.uid==a.still then "Still" else "Moving"
            local tick=math.round(E.time*10)
            E.trainingHistory[tick]=(E.trainingHistory[tick] or 0)+n
            E.windowDamage+=n
            a.dps=E.windowDamage/5
        end
        return n
    end
    return E
end

function Arena.allows(action) return allowed[action]==true end
function Arena.command(E,room,p,op,code,session,say,fx)
    if not Run:IsStudio() or room.phase~="lobby" then return E end
    local seat=room:find(p.UserId)
    if not seat then return E end
    local enemy,firing
    if E then
        local u=E.heroes[1]
        if not E.practice or u.player~=p or session~=E.practice.session then return E end
        if op=="exit" then return nil end
        if op=="refill" and u.alive then refill(E) return E end
        enemy,firing=E.practice.enemy,E.practice.firing
        if op=="enemy" then
            if code~="" and (type(code)~="string" or not roster.index[code]) then return E end
            enemy,firing=code~="" and code or nil,false
            code=u.code
        elseif op=="toggle" and enemy then
            firing=not firing
            code=u.code
        elseif op=="reset" or op=="refill" then code=u.code
        elseif op~="switch" then return E end
    elseif op~="start" then return nil end
    local t=faction(code)
    if not t then return E end
    local fresh=open(p,code,t,say,fx,enemy,firing)
    seat.t,seat.pen,seat.code,seat.random,seat.selecting=t,t,code,true,false
    room.walkers[seat.id]=nil
    return fresh
end

return Arena
