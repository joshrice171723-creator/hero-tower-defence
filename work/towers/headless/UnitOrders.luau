-- Only Economy.recruit can enroll a hire. E.owned alone also includes
-- structures, wards and consumable summons, which never receive move orders.
local C=require("./Catalog")
local Layout=require("./Layout")
local Terrain=require("./TerrainData")
local Combat=require("./CombatMath")
local Motion=require("./Motion")
local Path=require("./Path")
local n=0; local Http={GenerateGUID=function() n+=1 return tostring(n) end}
local Orders={}
local REPAIR_RANGE=220
local function worker(v)
    return v.hireRole=="builder" or v.hireRole=="repair"
end
local function repairable(v,target)
    return target and target.alive and target.building and target.t==v.t
        and not target.readyAt and target.hp<target.maxHp
        and Layout.zone(v.x,v.y)==Layout.zone(target.x,target.y)
        and not Layout.contains(Layout.regions.DuelArea,target.x,target.y)
end
local roles={
    opeo="builder",o006="builder",n009="repair",
    n007="fighter",hmtm="fighter",h009="fighter",ogru="fighter",nhea="fighter",
    eC17="guardian",e003="guardian",uC18="guardian",u003="guardian",
}
local function advanceKey(v)
    v.orderKey=Http:GenerateGUID(false)
end
function Orders.enroll(v)
    local role=roles[v.code]
    if not role or v.building or v.hero then return end
    v.hireRole=role
    v.noLane=true
    v.hireMode=role=="guardian" and "Defend" or "Follow"
    v.hold={}
    advanceKey(v)
end
local function owned(E,u,v)
    return v and v.hireRole and v.hireRole==roles[v.code] and v.owner==u.uid and v.t==u.t
        and E.units[v.uid]==v and E.owned[v.uid]==v and v.alive and not v.building and not v.hero
        and not v.wave and not v.summoner and not v.temporaryLife
end
function Orders.view(E,u)
    if not E.owned or not u.alive or u.selecting or u.bot or not u.player or E.duel or E.phase~="fight" then return end
    local list={}
    for _,v in E.owned do
        if not owned(E,u,v) then continue end
        local row={uid=v.uid,key=v.orderKey,mode=v.hireMode,repairUid=v.repairUid,role=v.hireRole,armor=v.armor,hp=v.hp,maxHp=v.maxHp}
        if not v.noAttack and v.range>0 then
            row.low,row.high=Combat.damageBounds(C.units[v.code],v.damage)
            row.range=v.range
        end
        table.insert(list,row)
    end
    if #list==0 then return end
    table.sort(list,function(a,b) return a.uid>b.uid end)
    return list
end
local function reset(v,mode)
    Motion.reset(v)
    v.transit=nil
    v.hireMode=mode
    v.repairUid=nil
    if mode=="Defend" or mode=="Follow" then v.hold={} end
end
function Orders.release(E,u,leaving)
    for _,v in E.owned or {} do
        if not owned(E,u,v) then continue end
        reset(v,v.hireRole=="guardian" and "Defend" or "Follow")
        if leaving or u.bot then
            v.orderKey=nil
            if v.hireRole=="fighter" then v.noLane=false v.hireMode=nil v.hold=nil end
        else advanceKey(v) end
    end
end
function Orders.step(E,u,v,pulse)
    if not v.hireMode or v.transit or v.frozenUntil>E.time or v.stunUntil>E.time then return end
    if v.hireMode=="Repair" then
        local target=E.units[v.repairUid]
        if not u.alive or not repairable(v,target) then
            reset(v,"Defend")
        elseif (v.x-target.x)^2+(v.y-target.y)^2<=REPAIR_RANGE^2 then
            -- Keep the repair target while stopping navigation.
            if v.goal then Motion.reset(v) v.hold={} end
        elseif not v.goal then
            reset(v,"Defend")
            E.say("Repair route blocked. Move closer and try again.",u)
        end
        return
    end
    if v.hireMode=="Move" and not v.gate and not v.goal then reset(v,"Defend") end
    if v.hireMode=="Attack" and not v.manual then reset(v,"Defend") end
    if v.hireMode~="Follow" or not u.alive or u.selecting or u.transit then return end
    if v.guardianLeft and Layout.zone(u.x,u.y)~=0 then return end
    -- The owner can return before this escort reaches its outbound pad.
    -- Drop the stale cross-field route before Motion.teleport starts transit.
    if v.gate and Layout.zone(v.x,v.y)==Layout.zone(u.x,u.y) then
        reset(v,"Follow")
    end
    local distance=(v.x-u.x)^2+(v.y-u.y)^2
    -- Stop short instead of stacking a non-colliding worker on its owner.
    if v.goal and not v.gate and distance<=112^2 then reset(v,"Follow") return end
    if not pulse then return end
    if distance>160^2 and not v.followGoal then
        E.move(v,u.x,u.y)
    elseif distance<=160^2 and not v.hold then
        -- Guard the moving hero without chasing targets down a lane.
        reset(v,"Follow")
    end
end
local function finite(n)
    return type(n)=="number" and math.abs(n)<6144
end
local function move(E,v,x,y)
    if not finite(x) or not finite(y) or not Terrain.walkable(x,y) then return false end
    local zone=Layout.zone(x,y)
    if zone~=0 and (zone~=v.t or v.guardianLeft) then return false end
    if Layout.contains(Layout.regions.DuelArea,x,y) then return false end
    -- Validate a route on a copy before replacing a current valid order.
    local probe=table.clone(v)
    E.move(probe,x,y)
    local goal=probe.goal
    if not goal or not Path.find(v.x,v.y,goal.x,goal.y) then return false end
    if probe.gate then
        local gx,gy=Layout.center(Layout.regions[probe.gate[3]])
        if not Path.find(gx,gy,x,y) then return false end
    end
    reset(v,"Move")
    E.move(v,x,y)
    return true
end
-- Preserve the existing one-percent-per-pulse repair rate; an explicit order
-- prioritizes its chosen target, while idle/following workers retain auto repair.
function Orders.repair(E,v)
    if not worker(v) or v.hireMode=="Stop" or v.readyAt or v.transit
        or v.stunUntil>E.time or v.frozenUntil>E.time then return end
    local function nearby(target)
        return repairable(v,target) and (v.x-target.x)^2+(v.y-target.y)^2<=REPAIR_RANGE^2
    end
    if v.hireMode=="Repair" then
        local target=E.units[v.repairUid]
        if nearby(target) then
            E.heal(target,target.maxHp*0.01)
            E.fx("heal",target.x,target.y,target.x,target.y,v.t)
        end
        return
    end
    for _,target in ipairs(E.near(v.x,v.y,REPAIR_RANGE)) do
        if nearby(target) then
            E.heal(target,target.maxHp*0.01)
            E.fx("heal",target.x,target.y,target.x,target.y,v.t)
            return
        end
    end
end

local function orderRepair(E,u,v,uid)
    if not worker(v) or type(uid)~="number" or uid%1~=0 then return false end
    local target=E.units[uid]
    if not repairable(v,target) then
        E.say("Choose a damaged friendly building on the same field.",u)
        return false
    end
    if (v.x-target.x)^2+(v.y-target.y)^2<=REPAIR_RANGE^2 then
        reset(v,"Repair")
    else
        -- Approach walkable ground next to the building, not its blocked footprint.
        local heading=math.atan2(v.y-target.y,v.x-target.x)
        local found=false
        for _,offset in {0,1,-1,2,-2,3,-3,4} do
            local a=heading+offset*math.pi/4
            local px,py=target.x+160*math.cos(a),target.y+160*math.sin(a)
            local gx,gy=Path.closest(px,py)
            if gx and (gx-target.x)^2+(gy-target.y)^2<=REPAIR_RANGE^2
                and move(E,v,gx,gy) then found=true break end
        end
        if not found then E.say("No route to repair. Move closer.",u) return false end
        v.hireMode="Repair"
    end
    v.repairUid=uid
    return true
end
function Orders.request(E,p,u,uid,key,op,x,y,code,buy)
    if E.phase~="fight" or E.practice or not E.owned or E.duel or not u or u.player~=p or u.bot
        or E.units[u.uid]~=u or not u.hero or not u.alive or u.selecting or u.transit
        or u.stunUntil>E.time or u.frozenUntil>E.time or type(uid)~="number" or uid%1~=0
        or type(key)~="string" or type(op)~="string" then return false end
    local v=E.owned[uid]
    if not owned(E,u,v) or key~=v.orderKey or v.transit or v.stunUntil>E.time
        or v.frozenUntil>E.time or v.readyAt or v.protected then return false end
    if op=="Build" then
        if v.hireRole~="builder" or type(code)~="string" or not table.find(C.units[v.code].builds,code) then return false end
        if not buy(E,u,code,v.uid,x,y) then return false end
        reset(v,"Defend")
    elseif op=="Repair" then
        if not orderRepair(E,u,v,x) then return false end
    elseif op=="Move" then
        if not move(E,v,x,y) then E.say("No route. Choose clear ground.",u) return false end
    elseif op=="Attack" then
        local enemy=type(x)=="number" and x%1==0 and E.units[x]
        if v.noAttack or not enemy or enemy.selecting or not E.canAttack(v,enemy) or not E.visible(u,enemy)
            or Layout.zone(v.x,v.y)~=Layout.zone(enemy.x,enemy.y) then
            E.say("Choose a visible enemy on the same field.",u)
            return false
        end
        reset(v,"Attack")
        E.attack(v,enemy)
    elseif op=="Follow" or op=="Defend" or op=="Stop" then
        reset(v,op)
    else return false end
    advanceKey(v)
    return true
end
return Orders

