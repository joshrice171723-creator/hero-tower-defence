-- Resources, inventories, reinforcement orders and the arena are server-owned.
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Catalog)
local Layout=require(Shared.Layout)
local Terrain = require(Shared.TerrainData)
local Path = require(script.Parent.Path)
local Rules = require(Shared.ShopRules)
local Orders=require(script.Parent.UnitOrders)
local Sites=require(Shared.BuildSites)
local Economy = {}
local town = {{-4960,-5280,-1408,-1728},{-4928,-1056,-1376,2496}}
local outskirts = {{-1440,-5312,5440,-3168},{-1408,352,5440,2528}}
local frontier = {{2048,-3200,5440,-1344},{2048,-1344,5440,384}}
local longRespawn = {
    Edem=true,HC10=true,HC33=true,EC34=true,EC29=true,EC01=true,EC11=true,
    HC08=true,OC03=true,OC26=true,OC35=true,O009=true,EC36=true,
}
local share = {10,7,6,5,4}
-- Scheduled two-second releases strictly before each gate. A wave arriving on a
-- boundary belongs to the new phase. Never bank extra rewards for skipped waves.
local function slots(t) return math.ceil(t/2)-1 end
-- Restore the fast schedule's regular drops plus half its deficit vs the
-- original. Full restoration made the final pre-siege burst exceed 4x.
local function target(fast,original) return (fast+original)/2 end
local firstBudget=target(slots(720),slots(1080))
local siegeBudget=target(slots(900),slots(1260))
local lateBudget=target(slots(1080),slots(1800))
local early=firstBudget/slots(Rules.first)
local middle=(siegeBudget-firstBudget)/(slots(Rules.siege)-slots(Rules.first))
local push=(lateBudget-siegeBudget)/(slots(Rules.late)-slots(Rules.siege))
function Economy.laneRate(t)
    if t<Rules.first then return early end
    if t<Rules.siege then return middle end
    if t<Rules.late then return push end
    return 1
end
-- Scale only ordinary, naturally spawned lane troops. Keep per-owner fractions
-- private and separate for gold and XP. Never round each small payout up.
function Economy.laneReward(E,v,h,kind,base)
    if not v.wave or not v.laneRate or v.laneRate==1 or base<=0 or v.owner or v.summoner or v.hero or v.building then return base end
    local amounts=E.laneRemainders[h.uid]
    if not amounts then amounts={} E.laneRemainders[h.uid]=amounts end
    local exact=base*v.laneRate+(amounts[kind] or 0)
    local grant=math.floor(exact+1e-8)
    amounts[kind]=exact-grant
    return grant
end
local bags = Rules.bags
local tomes = Rules.tomes
local equipment = Rules.equipment
local unique = {evasion=true,leech=true,speed=true,flames=true,thorns=true,sobi=true}
local function add(a,b)
    for key,value in pairs(b) do
        a[key] = if unique[key] then math.max(a[key] or 0,value) else (a[key] or 0)+value
    end
end
local function gear(E,u)
    local total = table.clone(u.tomes or {})
    for i=1,6 do
        local item = u.items[i]
        if item and equipment[item.code] then add(total,equipment[item.code]) end
    end
    if total.sobi then
        local d = C.units[u.code]
        total.manaRegen = total.manaRegen or 0
        total.manaRegen += 0.5*((d.manaRegen or 0)+0.05*((d.int or 0)+(u.level-1)*(d.intGain or 0)+(total.int or 0)))
    end
    if u.hornAura then add(total,{armor=1}) end
    u.bonus = total
    E.recalc(u)
end
Economy.gear = gear

local function inside(u,r)
    return u.x>=r[1] and u.y>=r[2] and u.x<=r[3] and u.y<=r[4]
end
local function close(a,b,d)
    return (a.x-b.x)^2+(a.y-b.y)^2 <= d*d
end
local function deny(E,u,msg)
    if u and u.player then E.say(msg,u) end
    return false
end
local function usable(E,u)
    return u and u.hero and u.alive and E.phase=="fight" and u.frozenUntil<=E.time
        and u.stunUntil<=E.time and (not E.duel or u.inDuel)
end
-- Local version only. personal() copies this primitive to the owning player.
-- Change it even on a partial use or a swap of two copies of the same item.
local function changed(u)
    u.bagVersion=game:GetService("HttpService"):GenerateGUID(false)
end
local function spendCharge(E,u,slot)
    changed(u)
    local it = u.items[slot]
    it.charges -= 1
    if it.charges <= 0 then
        u.items[slot]=nil
        u.itemCds[slot]=0
        if equipment[it.code] then gear(E,u) end
    end
end
function Economy.preventDeath(E,u)
    if not u.hero then return false end
    for i=1,6 do
        local it = u.items[i]
        if it and (it.code=="ankh" or it.code=="I00Z") then
            spendCharge(E,u,i)
            u.hp = math.min(u.maxHp,500)
            u.invulnUntil = E.time+7
            u.stunUntil = E.time+7
            u.target,u.goal = nil,nil
            u.frozenUntil = E.time+7
            E.say(u.name.." returned to life with "..C.items[it.code].name..".")
            E.fx("heal",u.x,u.y,nil,nil,u.t)
            return true
        end
    end
    return false
end

function Economy.onDamage(E,source,u,amount,kind)
    if E.duel and not u.inDuel then return 0 end
    if source and E.duel and not source.inDuel then return 0 end
    if kind=="attack" and source and amount>0 then
        if (source.roarUntil or 0)>E.time then amount*=1.25 end
        if (source.itemChill or 0)>E.time then source.nextHit=math.max(source.nextHit,E.time+source.cooldown/0.75) end
        if (source.crippledUntil or 0)>E.time then
            amount*=0.5
            source.nextHit=math.max(source.nextHit or 0,E.time+source.cooldown*2)
        end
        if source.range<=160 and not u.buff.thorns and (u.thornAura or (u.bonus and u.bonus.thorns)) and source.alive then
            E.hit(u,source,amount*0.1,"pure")
        end
    end
    return amount
end
function Economy.onAttack(E,u,v)
    local b = u.bonus
    if not b then return end
    if (b.leech or (u.leechAura and u.range<=160)) and not u.buff.vamp and u.alive and not v.building then
        E.heal(u,u.damage*0.2)
    end
    if b.fire then
        for _,other in ipairs(E.near(v.x,v.y,140)) do
            if other~=v and other.t~=u.t and other.t>0 and not other.building then E.hit(u,other,5,"spell") end
        end
    end
    if not v.alive or v.building then return end
    if b.frost then
        v.slowUntil=math.max(v.slowUntil,E.time+(v.hero and 1 or 3))
        v.itemChill=v.slowUntil
        v.slow=math.max(v.slow,0.5)
    end
    if b.lightning and math.random()<=0.35 then v.rootUntil=math.max(v.rootUntil,E.time+(v.hero and 0.3 or 3)) end
end

-- Orders in the source are dummy units entering their team's hiring region.
local waves = Rules.waves
local function sendWave(E,u,code)
    local w=waves[code]
    -- Caster composition is fixed at entry. Archer tiers are read on each release.
    local archers=(code=="e000" or code=="e006")
    local casters=(code=="n00D")
    local batches=if archers then 10 elseif casters then 15 else w[3]
    local gap=if archers then 2 elseif casters then 1 else w[4]
    local ids=if casters then w[math.min(2,Rules.stage(E))] else {w[u.t]}
    local t=u.t
    local function release(i)
        if E.phase~="fight" then return end
        if E.duel then E.after(1,function() release(i) end) return end
        local id=if archers then w[Rules.stage(E)] else ids[1+(i-1)%#ids]
        -- JASS 21415–21981 credits a whole order or one caster trio at its first spawn.
        local side=E.teams[t]
        if casters and (i-1)%3==0 then side.waveOffset+=3
        elseif i==1 then side.waveOffset+=2*batches end
        for _=1,(casters and 1 or 2) do
            local x = math.random(-4864,-3872)
            local y = if t==1 then math.random(-3200,-2336) else math.random(-512,352)
            if archers then
                x,y=if t==1 then -5216 else -5184,if t==1 then -3776 else 1088
            end
            x,y=Path.closest(x,y)
            local soldier=E.spawn(id,t,x,y)
            if soldier then soldier.wave=true side.waveOffset-=1 end
        end
        if i<batches then E.after(gap,function() release(i+1) end) end
    end
    release(1)
end

local function costFood(d)
    return d and d.building and math.max(0,d.food or 0) or 0
end
local function shopAllowed(E,u,shop,buildOrder)
    if not shop or not shop.alive or shop.readyAt then return false end
    local remoteBuilder=buildOrder and shop.hireRole=="builder" and shop.owner==u.uid
        and E.owned[shop.uid]==shop and not shop.transit and not shop.wave
    if not remoteBuilder and not close(u,shop,Rules.radius) then return false end
    local zone=Layout.zone(shop.x,shop.y)
    if (not remoteBuilder and zone~=Layout.zone(u.x,u.y)) or (zone~=0 and zone~=u.t) then return false end
    local d=C.units[shop.code]
    if not d or not d.shop or #d.shop==0 then return false end
    if shop.t~=0 and shop.t~=u.t then return false end
    if shop.owner and shop.owner~=u.uid then return false end
    if ((d.builds and #d.builds>0) or (d.upgrades and #d.upgrades>0)) and not shop.owner then return false end
    return true
end
-- Travel uses the purchase gate without charging or reserving anything.
Economy.shopAllowed=shopAllowed
local function workerSpawn(u)
    for ring=1,4 do
        for i=0,15 do
            local angle=i*math.pi/8
            local x,y=u.x+math.cos(angle)*96*ring,u.y+math.sin(angle)*96*ring
            if Terrain.walkable(x,y) then return x,y end
        end
    end
end
local function registerOwned(E,v,u)
    v.owner=u.uid
    E.owned[v.uid]=v
end
local function recruit(E,u,code,shop,d,siteX,siteY)
    local team=E.teams[u.t]
    if code=="o00B" then
        if shop.owner~=u.uid or not shop.building then return false end
        E.kill(shop,nil)
    elseif code=="hpea" or code=="hsor" then
        if team.tier>=10 then return deny(E,u,"Your army has reached the final rank.") end
        team.tier+=1
        E.say(u.name.." advanced the army to rank "..team.tier..".")
    elseif waves[code] then
        sendWave(E,u,code)
        E.say(u.name.." ordered "..d.name..".")
    elseif code=="e001" or code=="u001" then
        if team.guardians<=0 or team.guardian then return deny(E,u,"No guardian available.") end
        local late=Rules.stage(E)==3
        local id=if u.t==1 then (late and "e003" or "eC17") else (late and "u003" or "uC18")
        local g=E.spawn(id,u.t,-2624,u.t==1 and -4480 or 1664)
        if not g then return deny(E,u,"Unable to summon here.") end
        registerOwned(E,g,u)
        g.guardianLeft=120
        Orders.enroll(g)
        team.guardian=g.uid
        team.guardians-=1
        E.say(u.name.." summoned "..C.units[id].name.." for two minutes. "..team.guardians.." calls remain.")
    else
        local old=C.units[shop.code]
        local upgrading=table.find(old.upgrades or {},code)~=nil
        local food=costFood(d)-(upgrading and costFood(old) or 0)
        if u.food+food>Rules.foodLimit then return deny(E,u,"Insufficient supply. Limit 15.") end
        local x,y=shop.x,shop.y
        local worker=code=="opeo" or code=="o006" or code=="n009"
        if not upgrading then
            if d.building then
                -- Never let a legacy buy or arbitrary code place a structure.
                if shop.hireRole~="builder" or E.owned[shop.uid]~=shop or shop.owner~=u.uid
                    or shop.transit or shop.stunUntil>E.time or shop.frozenUntil>E.time
                    or not table.find(old.builds,code) then return false end
                x,y=Sites.point(siteX,siteY)
                if not x then return deny(E,u,"Choose a construction site.") end
                local reason=Sites.blocked(shop,x,y,E.near(x,y,Sites.clearance))
                if reason then return deny(E,u,reason) end
                if not Path.clear(shop.x,shop.y,x,y) then return deny(E,u,"Move the builder past the obstacle.") end
            elseif worker then
                x,y=workerSpawn(u)
            else
                x,y=Path.closest(-4368,u.t==1 and -2768 or -80)
            end
        end
        if not x then return deny(E,u,"Move to clear ground first.") end
        local v=E.spawn(code,u.t,x,y)
        if not v then return deny(E,u,"Cannot place this order here.") end
        registerOwned(E,v,u)
        Orders.enroll(v)
        u.food+=food
        if upgrading then
            E.owned[shop.uid]=nil
            E.remove(shop)
        end
        if d.building or worker then
            v.noLane=true
            v.noAttack=not d.building
            v.goal=nil
        end
        if d.building and (d.buildTime or 0)>0 then
            v.readyAt=E.time+d.buildTime
            v.frozenUntil=v.readyAt
            E.say(d.name.." will be ready in "..d.buildTime.."s.",u)
        end
    end
    return true
end

local function reserveStock(E,shop,d)
    -- The muster hall trains units via utra. Their neutral-stock delays do not apply.
    if shop.code=="nC05" or d.id=="n000" then return true end
    if (d.stock or 0)<=0 or (d.restock or 0)<=0 then return true end
    if E.time<(d.stockStart or 0) then return false end
    shop.stockTimers=shop.stockTimers or {}
    local timers=shop.stockTimers[d.id] or {}
    shop.stockTimers[d.id]=timers
    while #timers>0 and timers[1]<=E.time do table.remove(timers,1) end
    if #timers>=d.stock then return false end
    return true,timers
end
function Economy.buy(E,u,code,shopUid,siteX,siteY)
    if not usable(E,u) or E.duel or type(code)~="string" or type(shopUid)~="number" then return false end
    local shop=E.units[shopUid]
    local dShop=shop and C.units[shop.code]
    local buildOrder=siteX~=nil and siteY~=nil and dShop and table.find(dShop.builds or {},code)
    if not shopAllowed(E,u,shop,buildOrder) then return deny(E,u,"Shop unavailable. Select your builder or move closer.") end
    if not table.find(C.units[shop.code].shop,code) then return false end
    local item=C.items[code]
    if item and (u.formCode=="E002" or u.formCode=="U002" or u.formCode=="H00I") then
        return deny(E,u,"Return to your normal form before buying items.")
    end
    local d=item or C.units[code]
    if not d then return false end
    if shop.code=="nC05" and E.nextDuel-E.time<=2 then return deny(E,u,"Hiring resumes after the duel.") end
    local unlock,retire=Rules.unlock,Rules.retire
    if unlock[code] and E.time<unlock[code] then return deny(E,u,string.format("Unlocks at %d:%02d.",math.floor(unlock[code]/60),unlock[code]%60)) end
    if retire[code] and E.time>=retire[code] then return deny(E,u,"That order has retired.") end
    local gold,wood = d.cost or 0,d.wood or 0
    if u.gold<gold or u.wood<wood then return deny(E,u,"Insufficient gold or lumber.") end
    local available,timers=reserveStock(E,shop,d)
    if not available then
        local timersForOrder=shop.stockTimers and shop.stockTimers[code]
        local readyAt=(timersForOrder and timersForOrder[1]) or d.stockStart
        return deny(E,u,"Back in stock in "..math.ceil(readyAt-E.time).."s.")
    end
    if item then
        if tomes[code] then
            if code=="tgxp" then E.xp(u,100)
            else
                add(u.tomes,tomes[code])
                if E.recordTome then E.recordTome(u,tomes[code]) end
                gear(E,u)
            end
            E.fx("heal",u.x,u.y,nil,nil,u.t)
        else
            local slot
            for i=1,6 do if not u.items[i] then slot=i break end end
            if not slot then return deny(E,u,"All six slots are full.") end
            changed(u)
            u.items[slot]={code=code,charges=d.charges or 0}
            u.itemCds[slot]=u.itemTimers[code] or 0
            gear(E,u)
        end
    elseif not recruit(E,u,code,shop,d,siteX,siteY) then return false end
    u.gold-=gold
    u.wood-=wood
    if timers then table.insert(timers,(timers[#timers] or E.time)+d.restock) end
    return true
end
function Economy.reorder(E,u,a,b)
    if type(a)~="number" or type(b)~="number" or a%1~=0 or b%1~=0 or a<1 or a>6 or b<1 or b>6 then return false end
    if not usable(E,u) or E.duel or a==b or not u.items[a] then return false end
    u.items[a],u.items[b]=u.items[b],u.items[a]
    u.itemCds[a],u.itemCds[b]=u.itemCds[b] or 0,u.itemCds[a] or 0
    changed(u)
    return true
end
function Economy.sell(E,u,slot)
    if not usable(E,u) or E.duel or type(slot)~="number" then return false end
    local it=u.items[slot]
    if not it then return false end
    for _,shop in ipairs(E.near(u.x,u.y,300)) do
        if shopAllowed(E,u,shop) and C.items[C.units[shop.code].shop[1]] then
            local d=C.items[it.code]
            if d.pawnable==false then return deny(E,u,"This item cannot be sold.") end
            local fraction=if (d.charges or 0)>0 then it.charges/d.charges else 1
            local refund=math.floor(d.cost*0.5*fraction)
            changed(u)
            u.gold+=refund
            u.items[slot]=nil
            u.itemCds[slot]=0
            gear(E,u)
            E.say("Sold "..d.name.." for "..refund.." gold.",u)
            return true
        end
    end
    return deny(E,u,"Move within 300 of an item shop to sell.")
end
function Economy.give(E,u,uid,amount)
    if not usable(E,u) or E.duel or type(uid)~="number" or type(amount)~="number" then return false end
    local v=E.units[uid]
    if not v or not v.hero or v.t~=u.t or v==u or not (amount>=1 and amount<=u.gold and amount%1==0) then return false end
    u.gold-=amount
    v.gold+=amount
    E.say(u.name.." gave you "..amount.." gold.",v)
    E.say("Sent "..amount.." gold to "..v.name..".",u)
    return true
end

-- Numeric defaults from Custom_V0 AbilityData. Map overrides take precedence.
-- Each item validates its target and resources before committing the charge.
local enemyCast = {I00L=true,I00M=true,I00O=true,I00R=true,I00T=true,I00A=true,I00E=true,I00G=true,I00K=true,I00W=true}
local allyCast = {I00P=true,I00Q=true,I00D=true}
local pointCast = {I00S=true,I00H=true,I00N=true,I00X=true,wneg=true}
local casts = Rules.casts
local function disable(E,v,duration,sleep)
    local untilTime=E.time+(v.inDuel and math.min(4,duration) or duration)
    v.stunUntil=math.max(v.stunUntil,untilTime)
    if sleep then v.sleepUntil=untilTime end
end
local function area(E,u,x,y,r,amount,stun,heroStun,slam)
    for _,v in ipairs(E.near(x,y,r)) do
        if v.t>0 and v.t~=u.t and not v.building and (v.magicImmuneUntil or 0)<=E.time then
            E.hit(u,v,amount,"spell")
            if stun and v.alive then
                local duration=v.hero and heroStun or stun
                if slam then
                    v.slow,v.slowUntil=0.25,E.time+duration
                    v.itemChill=v.slowUntil
                else disable(E,v,duration,false) end
            end
        end
    end
end
function Economy.use(E,u,slot,x,y,target)
    if not usable(E,u) or type(slot)~="number" then return false end
    local it=u.items[slot]
    if not it then return false end
    local code=it.code
    if equipment[code] or code=="ankh" or code=="I00Z" then return deny(E,u,"This item works automatically.") end
    local spec=casts[code]
    if not spec or it.charges<1 then return false end
    if u.mp<spec.mana then return deny(E,u,"Requires "..spec.mana.." mana.") end
    if (u.itemTimers[code] or 0)>E.time then
        return deny(E,u,"Ready in "..math.ceil(u.itemTimers[code]-E.time).."s.")
    end
    local v=target
    if allyCast[code] and not v then v=u end
    if enemyCast[code] or allyCast[code] then
        if not v or not v.alive or v.building or v.t==0 or not close(u,v,spec.range) or (E.duel and not v.inDuel) then
            return deny(E,u,"Select a living target within "..spec.range..".")
        end
        if Layout.zone(v.x,v.y)~=Layout.zone(u.x,u.y) then return false end
        if code~="I00M" and (enemyCast[code] and v.t==u.t or allyCast[code] and v.t~=u.t) then
            return deny(E,u,enemyCast[code] and "Select an enemy." or "Select an ally.")
        end
        if v.t~=u.t and ((v.magicImmuneUntil or 0)>E.time or v.invulnUntil>E.time) then return deny(E,u,"That target is immune.") end
        x,y=v.x,v.y
    elseif pointCast[code] then
        if type(x)~="number" or type(y)~="number" or not ((u.x-x)^2+(u.y-y)^2<=spec.range^2) then
            return deny(E,u,"Choose a point within "..spec.range..".")
        end
        if Layout.zone(x,y)~=Layout.zone(u.x,u.y) then return false end
    else
        x,y=u.x,u.y
    end
    if bags[code] then
        for _,ally in ipairs(E.near(u.x,u.y,spec.area)) do
            if ally.t==u.t and not ally.building then ally.roarUntil=E.time+spec.life end
        end
        u.gold+=bags[code]
        E.say("Recovered "..bags[code].." gold.",u)
    elseif code=="pghe" then
        if u.hp==u.maxHp then return deny(E,u,"Health is full.") end
        E.heal(u,spec.power)
    elseif code=="pgma" or code=="pman" then
        if u.mp==u.maxMp then return deny(E,u,"Mana is full.") end
        u.mp=math.min(u.maxMp,u.mp+spec.power)
    elseif code=="I00Y" then
        u.invulnUntil=math.max(u.invulnUntil,E.time+spec.life)
    elseif code=="whwd" or code=="I00X" then
        local ward=(code=="whwd")
        if E.duel and ward then return deny(E,u,"Healing wards are sealed in the arena.") end
        if not Terrain.walkable(x,y) then return deny(E,u,"Choose open ground.") end
        local pet=E.spawn(ward and "ohwd" or "ninf",u.t,x,y)
        if not pet then return false end
        registerOwned(E,pet,u)
        pet.noLane=true
        pet.noAttack=ward
        pet.inDuel=u.inDuel
        pet.temporaryLife=ward and spec.life or 180
        if not ward then area(E,u,x,y,spec.area,spec.power,spec.life,spec.heroLife) end
    elseif code=="I00D" then
        v.magicImmuneUntil=E.time+spec.life
    elseif code=="I00Q" then
        v.hiddenUntil=E.time+spec.life
    elseif code=="I00G" then
        v.rootUntil=math.max(v.rootUntil,E.time+(v.hero and spec.heroLife or spec.life))
    elseif code=="I00M" then
        if v.t==u.t then E.heal(v,spec.power) else E.hit(u,v,spec.power/2,"spell") end
    elseif code=="I00P" then
        v.rejuvenationUntil=E.time+spec.life
    elseif code=="I00A" then
        disable(E,v,v.hero and spec.heroLife or spec.life)
        v.invulnUntil=math.max(v.invulnUntil,v.stunUntil)
    elseif code=="I00T" then disable(E,v,v.hero and spec.heroLife or spec.life,true)
    elseif code=="I00O" then
        if v.hero or v.level>spec.power then return deny(E,u,"Select a troop up to level 5.") end
        disable(E,v,spec.life)
    elseif code=="I00R" or code=="I00E" then
        E.hit(u,v,spec.power,"spell")
        if v.alive then disable(E,v,v.hero and spec.heroLife or spec.life) end
    elseif code=="I00K" then
        local burn=math.min(spec.power,v.mp)
        v.mp-=burn
        E.hit(u,v,burn,"spell")
    elseif code=="I00W" then
        v.slow,v.slowUntil=spec.power,E.time+(v.hero and spec.heroLife or spec.life)
        v.crippledUntil=v.slowUntil
    elseif code=="I00L" then
        local seen={}
        for jump=1,4 do
            if not v then break end
            seen[v]=true
            E.hit(u,v,spec.power*0.75^(jump-1),"spell")
            local nextUnit
            for _,other in ipairs(E.near(v.x,v.y,500)) do
                if other.t>0 and other.t~=u.t and not other.building and not seen[other] then nextUnit=other break end
            end
            if nextUnit then E.fx("bolt",v.x,v.y,nextUnit.x,nextUnit.y,u.t) end
            v=nextUnit
        end
    elseif code=="I00H" or code=="I00N" then
        local dueling=E.duel
        for i=1,spec.power do
            E.after(i,function()
                if dueling==E.duel and u.alive then
                    area(E,u,x,y,spec.area,code=="I00H" and 15 or 50)
                    if code=="I00N" then
                        for _,other in ipairs(E.near(x,y,spec.area)) do
                            if other.t~=u.t and other.t>0 and not other.building then
                                other.rainUntil,other.rainSource=E.time+spec.life,u
                            end
                        end
                    end
                    E.fx("blast",x,y,nil,nil,u.t)
                end
            end)
        end
    elseif code=="I00S" then
        local dx,dy=x-u.x,y-u.y
        local dist=math.max(1,math.sqrt(dx*dx+dy*dy))
        for _,other in ipairs(E.near(u.x,u.y,800)) do
            local a,b=other.x-u.x,other.y-u.y
            if other.t>0 and other.t~=u.t and a*dx+b*dy>=0 and math.abs(a*dy-b*dx)<150*dist then
                E.hit(u,other,spec.power,"spell")
            end
        end
    elseif code=="I00B" or code=="I00U" then
        area(E,u,x,y,spec.area,spec.power,spec.life,spec.heroLife,code=="I00U")
    elseif code=="wneg" then
        for _,other in ipairs(E.near(x,y,200)) do
            if other.t==u.t then
                other.stunUntil,other.sleepUntil,other.slowUntil,other.silenceUntil,other.crippledUntil,other.rootUntil=0,0,0,0,0,0
            else
                other.hiddenUntil,other.magicImmuneUntil,other.rejuvenationUntil,other.roarUntil=0,0,0,0
                if other.temporaryLife or other.summoned then E.hit(u,other,200,"spell") end
            end
        end
    else return false end
    E.fx((code=="pghe" or allyCast[code]) and "heal" or "cast",u.x,u.y,x,y,u.t)
    u.mp=math.max(0,u.mp-spec.mana)
    u.itemTimers[code]=E.time+spec.cd
    for i=1,6 do
        if u.items[i] and u.items[i].code==code then u.itemCds[i]=u.itemTimers[code] end
    end
    spendCharge(E,u,slot)
    return true
end
local starts={Layout.regions.LightDuelStart,Layout.regions.DarkDuelStart}
local jail={{-912,-3008},{-912,192}}
local function startDuel(E)
    local candidates={{},{}}
    local leaders={}
    for _,u in ipairs(E.heroes) do
        if u.alive then table.insert(candidates[u.t],u) end
        local other=leaders[u.t]
        if not other or u.roundScore>other.roundScore then leaders[u.t]=u end
    end
    if #candidates[1]==0 or #candidates[2]==0 then return end
    E.duelWin=nil
    E.duel=true
    for _,side in E.teams do side.waveOffset=0 end
    E.duelEnd=E.time+(E.time>=1080 and 120 or 90)
    E.contestants={}
    Terrain.setDuel(true)
    for t=1,2 do
        local list=candidates[t]
        if #list>=3 then
            local eligible={}
            for _,hero in ipairs(list) do
                if hero.duelCount<=1 then table.insert(eligible,hero) end
            end
            if #eligible>0 then list=eligible end
        end
        local u=list[math.random(#list)]
        E.contestants[t]=u
        leaders[t].gold+=100
        E.say("Round lead earned you 100 gold.",leaders[t])
        u.duelCount+=2
        u.returnPoint={u.x,u.y}
        u.returnStage=u.stage
        u.inDuel=true
        u.hp,u.mp=u.maxHp,u.maxMp
        u.stunUntil,u.sleepUntil,u.channelUntil,u.rootUntil=0,0,0,0
        E.warp(u,Layout.center(starts[t]))
        E.fx("heal",u.x,u.y,u.x,u.y,t)
    end
    for _,u in ipairs(E.heroes) do
        u.duelCount=math.max(0,u.duelCount-1)
    end
    E.say("Arena duel!  "..E.contestants[1].name.." vs "..E.contestants[2].name)
end
local function finishDuel(E,loser)
    local a,b=E.contestants[1],E.contestants[2]
    E.duel=false
    E.duelEnd=0
    E.nextDuel=E.time+300
    E.duelWarned=false
    Terrain.setDuel(false)
    for _,u in ipairs(E.heroes) do u.roundScore=0 end
    for t,u in ipairs(E.contestants) do
        u.inDuel=false
        if loser then
            if u~=loser then
                local n=#E.heroes
                local prize=if n>=9 then 800 elseif n>=6 then 650 else 500
                u.gold+=prize
                -- Resolved on the same branch as the actual award. No coordinates,
                -- sampled HP or player-supplied victory flag are sent.
                E.duelWin={at=E.time,uid=u.uid,code=u.code,t=u.t,name=u.name,prize=prize}
                E.say(u.name.." won the arena and earned "..prize.." gold.")
                E.warp(u,u.returnPoint[1],u.returnPoint[2])
                u.stage=u.returnStage
            end
        else
            E.warp(u,jail[t][1],jail[t][2])
            u.frozenUntil=E.time+20
            u.invulnUntil=u.frozenUntil
        end
        -- A pending Second Dawn must resume at the resolved destination.
        -- Its old arena coordinates cease to be valid as soon as the duel ends.
        if u.revivePos then u.revivePos={u.x,u.y} end
        u.returnPoint,u.returnStage=nil,nil
    end
    if not loser then
        E.say("Duel drawn. Both contestants serve 20 seconds in jail.")
        E.after(20,function()
            for _,u in ipairs(E.heroes) do
                if u~=a and u~=b then u.gold+=100 end
            end
            E.say("The jail gates opened. Spectators earned 100 gold.")
        end)
    end
    for _,v in pairs(E.units) do
        if not v.hero and not v.building and (v.inDuel or (v.summoner and Layout.inArena(v.x,v.y))) then
            E.owned[v.uid]=nil
            E.remove(v)
        end
    end
    E.contestants=nil
end
local function handicap(E,u)
    local lead=u.kills-u.deaths
    local value=if lead>=9 then 2 elseif lead>=4 then math.max(1,u.handicap) elseif lead<=-4 then 0 else u.handicap
    if value~=u.handicap then
        u.handicap=value
        E.say("Your income handicap is now "..value.." base gold per troop.",u)
    end
end
local function cleanupOwned(E,u)
    E.owned[u.uid]=nil
    local owner=E.units[u.owner]
    if owner and u.building then owner.food=math.max(0,owner.food-costFood(C.units[u.code])) end
    if u.guardianLeft then E.teams[u.t].guardian=nil end
end
function Economy.onDeath(E,u,killer)
    if u.hero then Orders.release(E,u,false) end
    if E.owned[u.uid] then cleanupOwned(E,u) end
    if u.t==0 then return end
    local enemy=3-u.t
    local team=E.teams[enemy]
    local credited=killer and killer.t==enemy and (killer.hero and killer or E.units[killer.owner or killer.summoner])
    if u.hero then
        local base=u.level>=6 and 18 or 12
        local delay=base+(longRespawn[u.code] and 5 or 0)
        u.respawnAt=E.time+delay
        u.deaths+=1
        local goodZone=u.inDuel or Layout.zone(u.x,u.y)==u.t or inside(u,town[u.t]) or inside(u,outskirts[u.t])
        local divisor=if goodZone then 2 elseif inside(u,frontier[u.t]) then 3 else 0
        local kept=if divisor>0 then math.floor(u.gold/divisor) else 0
        E.say("Fell in battle. Lost "..(u.gold-kept).." gold. Return in "..delay.."s.",u)
        u.gold=kept
        team.score+=40
        team.kills+=1
        if credited then
            credited.kills+=1
            credited.roundScore+=40
            -- The source grants an extra 50 only on death of a Sun hero.
            local award=if u.t==1 then 50 else 0
            if killer.hero then
                local health=killer.hp/killer.maxHp
                award+=50+(health>=0.99 and 50 or health<=0.1 and 150 or 0)
            end
            credited.gold+=award
            handicap(E,credited)
            E.say(credited.name.." defeated "..u.name.."  +"..award.." gold.")
        end
        handicap(E,u)
        if u.inDuel and E.duel then finishDuel(E,u) end
    elseif not u.owner and not u.summoner then
        -- Only the lane computer's units cause shared payouts.
        team.score+=1
        if credited then
            credited.roundScore+=1
            credited.unitKills+=1
        end
        local count=0
        for _,h in ipairs(E.heroes) do if h.t==enemy then count+=1 end end
        for _,h in ipairs(E.heroes) do
            if h.t==enemy then
                local cameraBonus=if h.cameraLocked and Layout.zone(h.x,h.y)~=h.t and not inside(h,town[h.t]) then 1 else 0
                local earned=math.max(0,(share[count] or 4)-h.handicap)
                h.gold+=Economy.laneReward(E,u,h,"gold",earned)+cameraBonus
            end
        end
    end
end

local function pulseAuras(E)
    local horn,thorns,leech={},{},{}
    for _,u in ipairs(E.heroes) do
        local b=u.bonus
        if u.alive and (not E.duel or u.inDuel) and (b.flames or b.horn or b.thorns or b.leech) then
            for _,v in ipairs(E.near(u.x,u.y,900)) do
                if not v.building and v.t>0 then
                    if v.t==u.t then
                        if b.horn then horn[v]=true end
                        if b.thorns then thorns[v]=true end
                        if b.leech then leech[v]=true end
                    elseif b.flames and close(u,v,160) then E.hit(u,v,b.flames,"spell") end
                end
            end
        end
    end
    for _,v in pairs(E.units) do
        if v.alive and not v.building and (not E.duel or v.inDuel) then
            v.thornAura=thorns[v]
            v.leechAura=leech[v]
            if horn[v]~=v.hornAura then
                v.hornAura=horn[v]
                if v.hero then gear(E,v) else
                    local n=if v.hornAura then 1 else -1
                    v.bonus.armor=(v.bonus.armor or 0)+n
                    E.recalc(v)
                end
            end
            if (v.rejuvenationUntil or 0)>=E.time then E.heal(v,400/12) end
            if (v.rainUntil or 0)>=E.time then E.hit(v.rainSource,v,20,"spell") end
        end
    end
end
local function ownedStep(E,dt,pulse,bank)
    for _,v in pairs(E.owned) do
        if not v.alive then cleanupOwned(E,v) continue end
        if E.duel and not v.inDuel then
            if v.readyAt then v.readyAt+=dt v.frozenUntil=v.readyAt end
            continue
        end
        if v.readyAt then
            if v.readyAt>E.time then continue end
            v.readyAt=nil
            E.fx("level",v.x,v.y,v.x,v.y,v.t)
        end
        local u=E.units[v.owner]
        if not u then continue end
        if v.hireRole then Orders.step(E,u,v,pulse) end
        local expire=false
        if v.guardianLeft then
            v.guardianLeft-=dt
            if v.guardianLeft<=30 and not v.guardianWarned then
                v.guardianWarned=true
                E.say("Your guardian departs in 30 seconds.",u)
            end
            expire=v.guardianLeft<=0 or (v.x>=2400 and v.x<=5248 and (v.t==1 and v.y>=-1472 or v.t==2 and v.y<=-1216))
        elseif v.temporaryLife then
            v.temporaryLife-=dt
            expire=v.temporaryLife<=0
        end
        if expire then
            cleanupOwned(E,v)
            E.remove(v)
        elseif v.code=="n008" and bank then
            u.gold+=3
        elseif v.code=="ohwd" and pulse then
            for _,ally in ipairs(E.near(v.x,v.y,500)) do
                if ally.t==v.t and not ally.building then E.heal(ally,ally.maxHp*0.02) end
            end
        elseif pulse and (v.code=="n009" or v.code=="opeo" or v.code=="o006") then
            Orders.repair(E,v)
        end
    end
end
function Economy.init(E)
    E.owned={}
    E.nextDuel=180
    E.duelEnd=0
    E.duel=false
    E.laneRemainders={}
    E.incomeTick=0
    E.nextAura=1
    for t=1,2 do E.teams[t].guardians=3 end
end
function Economy.spawned(E,u)
    u.gold=u.gold or 0
    u.wood,u.food=3500,0
    changed(u)
    u.tomes,u.itemTimers,u.itemCds={},{},{}
    u.roundScore,u.unitKills,u.duelCount=0,0,0
    u.inDuel=false
end
function Economy.step(E,dt)
    if E.phase~="fight" then return end
    if E.duel then
        if E.time>=E.duelEnd then finishDuel(E,nil) end
    elseif E.time>=E.nextDuel then
        local ready=true
        for _,u in ipairs(E.heroes) do if not u.alive then ready=false break end end
        if ready or E.time>=E.nextDuel+60 then startDuel(E) end
    elseif E.time>=E.nextDuel-30 and not E.duelWarned then
        E.duelWarned=true
        E.say("Arena opens in 30 seconds.")
    end
    local pulse=E.time>=E.nextAura
    if pulse then
        E.nextAura=math.floor(E.time)+1
        pulseAuras(E)
    end
    local tick=math.floor(E.time/2)
    local bank=tick>E.incomeTick and not E.duel
    E.incomeTick=tick
    ownedStep(E,dt,pulse,bank)
end
return Economy
