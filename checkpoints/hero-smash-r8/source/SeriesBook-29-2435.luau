-- Private session bridge. Only the owning shop is allowed to create a loadout.
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Rules=require(game:GetService("ReplicatedStorage").Shared.ShopRules)
local Book={}
-- Use the original hero's primary stat and the server-validated book ledger.
-- Neither equipment nor temporary forms can grant extra spell points.
local MAX_RESTORED_SECONDS, VOID_GATE_SECONDS = 15, 15
local function spellPoints(u)
    local def=C.units[u.code]
    return math.max(0,def and u.tomes and u.tomes[def.primary] or 0)
end

-- Costed purchases include tomes and equipped stats, never natural gains,
-- temporary forms, pet stats or the same primary point a second time.
local function secondary(u)
    local b,d=u.bonus,C.units[u.code]
    if not u.hero or not b or not d or not d.primary or u.summoner or u.illusion then return 0 end
    return .25*((d.primary~="str" and b.str or 0)+(d.primary~="agi" and b.agi or 0))
end
function Book.agilityChance(u)
    if not u.hero or u.summoner or u.illusion then return 0 end
    return math.clamp((u.bonus and u.bonus.agi or 0)*.0005,0,.10)
end
function Book.critical(u,learned,manual)
    -- A genuine Razor action reserves its tier. On an ordinary swing, a
    -- converted Razor owner has no random innate, but can buy AGI.
    if u.manualRazor or manual then learned=nil end
    local chance=math.clamp((learned and learned.a/100 or 0)+Book.agilityChance(u),0,1)
    return chance,math.clamp(learned and learned.b or 2,2,4)
end
function Book.bindStats(E)
    if E.duelStats then return end
    E.duelStats=Book
    local recalc=E.recalc
    function E.recalc(u)
        recalc(u)
        u.damage+=secondary(u)
    end
end

-- TD still applies its native factor inside the engine. Cancel only the
-- positive armor factor on a physical duel hit and replace it once.
function Book.physical(amount,a,b,kind)
    if a and b and b.hero and kind=="attack" and b.armor>0 then
        return amount*(1+.06*b.armor)/(1+.08*b.armor)
    end
    return amount
end
-- Add flat gear to the equipped roll in recalc. War Cry applies to the
-- resolved attack, after charge and the one critical roll, before defense.
function Book.weaponDamage(amount,u,now)
    if (u.roarUntil or 0)>now then return amount*(1+(u.roarPower or .25)) end
    return amount
end
function Book.reduction(armor)
    return 100*(1-(if armor>=0 then 1/(1+.08*armor) else 2-.94^(-armor)))
end

-- One point adds one raw damage over a complete cast per target. Allocate
-- by scheduled contacts. Evaded or interrupted hits forfeit their shares.
function Book.bindSpells(E)
    Book.bindStats(E)
    function E.abilityHit(u,v,amount,kind,contacts)
        if E.duel and u and u.hero and u.duelSlot and u.inDuel and not u.summoner
            and not u.illusion and v and u.t~=v.t and amount>0 then
            amount+=spellPoints(u)/math.max(1,contacts or 1)
        end
        return E.hit(u,v,amount,kind or "spell")
    end
end

function Book.nativeRecovery(u,code,nativeSeconds)
    -- The winged sentry command swaps forms. It must remain a recast.
    if code=="AHca" or code=="AHfa" or code=="AEim"
        or (code=="AIfs" and u.code=="U006") then return 0 end
    local limit=if code=="ANdp" then VOID_GATE_SECONDS else MAX_RESTORED_SECONDS
    return math.clamp(nativeSeconds or 0,0,limit)
end

-- Only equipped items sold by a real vendor travel to this round. This
-- projection never mutates item charges shared with the other two modes.
local offered={}
for _,vendor in C.units do
    for _,id in vendor.shop or {} do if C.items[id] then offered[id]=true end end
end
local function ringItems(u)
    local slots=table.create(6,false)
    local seal=false
    for i=1,6 do
        local item=u.items[i]
        if not item then continue end
        local id=item.code
        local cast=Rules.casts[id]
        if not offered[id] or (not cast and not Rules.equipment[id] and id~="I00Z") then continue end
        if id=="I00Z" then
            if seal then continue end
            seal=true
        end
        local max=C.items[id].charges or 0
        local count=math.clamp(math.floor(tonumber(item.charges) or max),0,max)
        slots[i]=table.freeze({code=id,charges=count,cast=cast and table.freeze(table.clone(cast)) or nil})
    end
    return table.freeze(slots)
end
-- Match-scoped values from a server-validated draft. Only the fighter's primary
-- stat gives full credit. The resolved weapon already includes secondary gains.
local function project(u,base)
    local function soft(gain,scale) return gain/(gain+scale) end
    local b=u.bonus or {}
    local attack=math.max(0,u.damage-base.damage)
    local hp=math.max(0,u.maxHp)
    local armor=math.max(0,u.armor)
    return {
        rule="launch",maxMp=u.maxMp,manaRegen=u.manaRegen,
        -- Includes gear and primary tomes. Roll the kit dice only on a swing.
        weaponBase=u.damage,secondaryDamage=secondary(u),agiChance=Book.agilityChance(u),
        purchasedArmor=math.max(0,u.armor-base.armor),
        attack=1+.24*soft(attack,200),
        health=.18*soft(hp,2600),
        armor=.11*soft(armor,30),
        regen=math.max(0,u.regen-base.regen),
        evasion=b.evasion or 0,thorns=b.thorns or 0,leech=b.leech or 0,
        items=ringItems(u),maxHp=hp,
        runScale=u.speed/math.max(1,base.speed),
        haste=(b.haste or 0)+.02*math.max(0,u.agi-base.agi),
        flames=b.flames,fire=b.fire,frost=b.frost,horn=b.horn,detect=b.detect,
        spellPoints=spellPoints(u),
        primary=C.units[u.code].primary,code=u.code
    }
end
function Book.capture(E,Economy,t,leadOnly)
    assert(#t.heroes==(if leadOnly then 1 else 3),"Invalid lineup")
    local roster={}
    for i,hero in t.heroes do
        assert(hero.hero and hero.duelBooks and C.units[hero.code],"invalid draft member")
        local u=table.clone(hero)
        u.buff,u.ward,u.hornAura={},nil,nil
        u.tomes=table.clone(hero.tomes)
        u.items={}
        for j=1,6 do if hero.items[j] then u.items[j]=table.freeze(table.clone(hero.items[j])) end end
        local base=table.clone(u)
        base.bonus,base.tomes,base.items={},{},{}
        E.recalc(base)
        Economy.gear(E,u)
        local stage=project(u,base)
        roster[i]=table.freeze({
            code=u.code,level=u.level,tomes=table.freeze(u.tomes),items=table.freeze(u.items),
            bonus=table.freeze(table.clone(u.bonus)),books=table.freeze(table.clone(hero.duelBooks)),
            damage=u.damage,maxHp=u.maxHp,maxMp=u.maxMp,armor=u.armor,ring=table.freeze(stage)})
    end
    return table.freeze(roster)
end
function Book.find(rows,code)
    for i,v in rows do if v.code==code then return v,i end end
    return nil
end
function Book.codes(rows)
    return {rows[1].code,rows[2].code,rows[3].code}
end
-- Both hands use the same equipped roll and haste. Time and damage scale
-- together, before the engine applies one critical check and one armor pass.
local Weapon={left=.30,rightBase=1.38,full=4}
function Weapon.points(u)
    return spellPoints(u)+secondary(u)
end
function Weapon.tap(value,right)
    return if right then value*Weapon.rightBase else value
end
function Weapon.interval(u,right,now)
    local b,f=u.bonus or {},u.buff or {}
    local haste=(b.haste or 0)+(f.haste or 0)+.02*((b.agi or 0)+(f.agi or 0))
    local interval=Weapon.left/math.clamp(1+haste,.57,1.85)
    if now and (u.crippledUntil or 0)>now then interval*=2 end
    return Weapon.tap(interval,right)
end
function Weapon.duration(u,right)
    return Weapon.full*Weapon.interval(u,right)
end
function Weapon.prime(u,right,now)
    -- A held attack cannot spend the preceding tap's time a second time.
    -- Freeze the interval for this draw, including temporary slows.
    u.followUp=nil
    u.chargeStart=math.max(now,u.basicReady or 0)
    u.weaponPeriod=Weapon.interval(u,right,now)
end
function Weapon.stats(u,mean)
    local right=Weapon.tap(mean,true)
    return right,mean*Weapon.full,right*Weapon.full,spellPoints(u)
end
Book.Weapon=table.freeze(Weapon)
return table.freeze(Book)
