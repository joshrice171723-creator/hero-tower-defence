-- One view of each offer. Quotes the unit that will spawn, not a hiring token.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("Catalog"))
local rules = require(shared:WaitForChild("ShopRules"))
local layout = require(shared:WaitForChild("Layout"))
local CombatMath = require(shared:WaitForChild("CombatMath"))
local ShopStats = {}

local function fmt(n)
    if type(n) ~= "number" then return n end
    local s = tostring(math.round(n*100)/100)
    if n >= 1000 and n%1 == 0 then
        s = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    end
    return s
end
local function pct(n) return fmt(n*100).."%" end
local function sec(n) return fmt(n).."s" end
local function dmg(base, dice, sides, weapon)
    local n = sides and sides > 0 and dice or 0
    local a,b = base+n,base+n*(sides or 0)
    if weapon then a,b=CombatMath.damageBounds(weapon,base) end
    return a==b and fmt(a) or fmt(a).."–"..fmt(b)
end
local function add(info, label, value, tip)
    table.insert(info.rows, {label,fmt(value),tip})
end

local jobs = {
    n007={"Melee tank","Send it in first to take hits while your ranged troops fire from behind."},
    n009={"Repairs buildings","Stand near damaged defenses. Your Mender follows you and repairs one building at a time."},
    opeo={"Builds defenses","Select your Mason to build a vault or tower. It also repairs nearby buildings."},
    o006={"Master builder","Select this builder to place advanced defenses. It also repairs nearby buildings."},
    h009={"Siege","Guard this crew with melee troops. Its long guns hit buildings harder."},
    hmtm={"Artillery","Shell towers from a distance. Enemies that get too close slip under its fire."},
    ogru={"Heavy melee","Put this fast, armored fighter up front to tie up enemy troops."},
    nhea={"Ranged","Send a tank ahead so this marksman can keep firing from safety."},
    e000={"Archer wave","Bring ranged support to a push. Keep melee troops between archers and the enemy."},
    e006={"Hero hunters","Send hunters when enemy heroes lead a push. They ignore other targets."},
    n00G={"Siege wave","Send these wall breakers behind your front line. They attack buildings only."},
    n000={"Melee wave","Reinforce a contested lane with a pack of armored Frost Fangs."},
    n005={"Melee wave","Send frenzied Spines into tightly packed troops to spread splash damage."},
    nvlk={"Melee wave","Send a fast pack of Frost Rakers to reinforce a thin front line."},
    n00D={"Caster wave","Rally allies, make enemies miss and reveal hidden targets. Five casters of each kind."},
    n008={"Income","Earn gold between duels. Open the vault to store savings in bonds."},
    h00M={"Detection","Place near a choke point to reveal hidden enemies for your team."},
    h001={"Frost tower","Slow the primary target and splash nearby enemies. Guard its blind spot."},
    o00K={"Hero defense","Cover a busy lane with long-range fire that targets enemy heroes only."},
    o00L={"Hero defense","Punish enemy heroes from a distance. This tower ignores troops."},
    o00J={"Poison tower","Slow enemies and poison them as they approach your defenses."},
    o005={"Slow tower","Cover the approach to your artillery. Tar slows enemy movement and attacks."},
    o007={"Rapid fire","Focus powerful shots on a single enemy. Add splash towers to handle groups."},
    o008={"Chaos tower","Use this durable tower to protect a bend against heavily defended troops."},
    h00D={"Rapid fire","Protect a critical lane with an extremely fast tower. It fires at one target at a time."},
    o00E={"Long range","Cover more of a lane with rapid shots from behind other towers."},
    o00F={"Long range","Protect a wide stretch of road with fast, long-range fire."},
}
local function passives(info,d)
    for _,id in d.abilities do
        local spell=C.spells[id]
        local r=spell and spell.stats[1]
        if id=="ACct" then add(info,"Critical hit",fmt(r.a).."% ×"..fmt(r.b),"Chance to multiply attack damage against non-building targets.")
        elseif id=="ACmi" then add(info,"Spell damage","Immune","Blocks spell damage. Normal attacks still hit.")
        elseif id=="ACev" then add(info,"Evasion",pct(r.a),spell.desc)
        elseif id=="Aakb" then add(info,"Damage aura","+"..pct(r.a),"Allied units within "..fmt(r.area).." deal more attack damage.")
        elseif id=="ACbh" then add(info,"Bash",fmt(r.a).."%",spell.desc)
        elseif id=="ACuf" then add(info,"Blood Rush","+"..pct(r.a),spell.desc)
        elseif id=="Awar" then add(info,"Shockwave",fmt(r.a).."%","Chance to inflict up to "..fmt(r.b).." extra spell damage near the target.")
        elseif id=="Afrb" then add(info,"Frost",sec(r.dur),"Chills the primary unit, reducing movement and attack speed.")
        elseif id=="Aspo" or id=="AIos" then
            add(info,"Move slow",pct(id=="Aspo" and r.b or r.a),"Lasts "..sec(r.dur).." on troops and "..sec(r.heroDur).." on heroes.")
            if id=="Aspo" then add(info,"Poison",fmt(r.a).."/s","Spell damage each second while the poison lasts.") end
        end
    end
end
local function unit(info,d,vendor)
    info.artId=info.artId or d.id
    local worker=d.id=="n009" or d.id=="opeo" or d.id=="o006"
    local armed=not worker and d.range>0 and (not d.building or d.damage>0)
    if not d.building then info.level=d.level end
    add(info,"Health",d.hp,"Maximum health before buffs. Reaching zero defeats this unit.")
    if armed then add(info,"Damage",dmg(d.damage,d.dice,d.sides,d),"Base damage per hit before buffs, armor and attack-type modifiers.") end
    if armed then
        add(info,"Base DPS",CombatMath.baseDps(d),"Average damage per second against one target, before armor, attack types, critical hits or other effects.")
    end
    local fraction=1-CombatMath.armorFactor(d.armor)
    add(info,"Armor",d.armor,(fraction>=0 and "Reduces incoming attack damage by " or "Increases incoming attack damage by ")..pct(math.abs(fraction))..". Spell damage skips armor.")
    if armed then add(info,"Attack range",d.range,"Base reach in map units, before the target's size allowance.") end
    if not d.building then add(info,"Move speed",math.clamp(d.speed,0,400),"Base movement in map units per second. Speed caps at 400.") end
    if worker then
        add(info,"Repair","1% / s","Each second, restores 1% of one finished allied building’s maximum health.")
        add(info,"Repair range",220,"The worker follows your hero and repairs automatically within this distance.")
        if #d.shop>0 then add(info,"Build options",#d.shop,"Select this worker after recruiting it to choose a structure.") end
    end
    if d.building then
        local upgrade=table.find(vendor.upgrades,d.id)
        info.action=upgrade and "Upgrade" or "Build"
        if upgrade then
            local values={Health=fmt(vendor.hp),Armor=fmt(vendor.armor),
                Damage=dmg(vendor.damage,vendor.dice,vendor.sides,vendor),
                ["Base DPS"]=fmt(CombatMath.baseDps(vendor)),["Attack range"]=fmt(vendor.range)}
            for _,row in info.rows do
                local old=values[row[1]]
                if old and old~=row[2] then
                    row[4]=old
                    row[3]=vendor.name.."  "..old.."  →  "..d.name.."  "..row[2]..". "..row[3]
                end
            end
            info.description="Upgrade "..vendor.name.." in place. Compare the current and new values below."
        end
        add(info,"Supply",math.max(0,d.food)-(upgrade and math.max(0,vendor.food) or 0),"Additional food used by this order. Your limit is "..rules.foodLimit..".")
        add(info,"Build time",sec(d.buildTime),"Construction pauses during arena duels.")
        if d.id=="n008" then add(info,"Income","3g / 2s","Income pauses during duels. Bonds occupy inventory slots.")
        elseif d.id=="h00M" then add(info,"Reveal radius",900,"Hidden enemies inside this radius become visible to allies.") end
    end
    if armed then
        add(info,"Attack interval",sec(CombatMath.baseInterval(d)),"Base time between attacks. Lower values mean faster attacks.")
        if d.minRange>0 then add(info,"Min. range",d.minRange,"Cannot fire at targets closer than this.") end
        if (d.siegeDamage or 0)>0 then
            add(info,"Vs. buildings",dmg(d.siegeDamage,d.siegeDice,d.siegeSides),"Replaces regular damage against structures, before defenses.")
            add(info,"Siege range",d.siegeRange,"Maximum base reach against buildings.")
            add(info,"Siege interval",sec(d.siegeCooldown),"Time between attacks against structures.")
        end
        local radius=math.max(d.splashFull,d.splashHalf,d.splashQuarter)
        if radius>0 then
            local rings={}
            for _,ring in {{d.splashFull,1},{d.splashHalf,d.splashHalfFactor},{d.splashQuarter,d.splashQuarterFactor}} do
                if ring[1]>0 then table.insert(rings,pct(ring[2]).." within "..fmt(ring[1])) end
            end
            add(info,"Splash radius",radius,"Damage around impact: "..table.concat(rings,", ")..".")
        end
        if d.attackType then add(info,"Attack type",d.attackType,"The target's defense type can change the damage dealt.") end
    end
    if d.defenseType then add(info,"Defense type",d.defenseType,"Determines how much damage different attack types inflict.") end
    if d.regen>0 then add(info,"Health regen",fmt(d.regen).."/s","Health recovered per second before buffs.") end
    if d.mp>0 then
        add(info,"Mana",d.mp,"Maximum mana. Starts with "..fmt(math.min(d.initialMana or d.mp,d.mp)).." mana.")
        if d.manaRegen>0 then add(info,"Mana regen",fmt(d.manaRegen).."/s","Mana recovered each second before buffs.") end
    end
    passives(info,d)
end

local function order(info,code,vendor,state)
    local t=state.self.t
    local team=state.teams[t] or state.teams[tostring(t)]
    local d=C.units[code]
    local wave=rules.waves[code]
    local stage=rules.stage(state)
    if code=="o00B" then
        info.role,info.action="Remove building","Dismantle"
        info.description="Permanently remove this building to free supply. You get no gold or wood back."
        add(info,"Supply freed",math.max(0,vendor.food),"Food returned when this structure is removed.")
        add(info,"Refund","None","This order cannot be undone.")
        return
    elseif code=="hpea" or code=="hsor" then
        info.role,info.action="Army upgrade","Upgrade"
        local tier=team.tier
        local line=layout.waves[t]
        info.description=tier>=#line and "Your army has reached the final rank." or "Improve future regular waves for your entire team. Existing troops keep their stats."
        add(info,"Army rank",fmt(tier).." / "..fmt(#line),"Your team's current rank for regular waves.")
        if tier>=#line then info.artId=line[#line]; return end
        d=C.units[line[tier+1]]
        add(info,"Next troop",d.name,"The following stats apply to each new regular wave troop.")
    elseif code=="e001" or code=="u001" then
        local id=t==1 and (stage==3 and "e003" or "eC17") or (stage==3 and "u003" or "uC18")
        d=C.units[id]
        info.role,info.action="Guardian","Summon"
        info.description="Call "..d.name.." to defend your territory for up to two minutes. Only one can fight at a time."
        if team.guardians then add(info,"Calls left",team.guardians,"Shared by your team. A guardian departs if it advances too far.") end
    elseif wave then
        info.action="Send wave"
        local archers=code=="e000" or code=="e006"
        local casters=code=="n00D"
        local ids=casters and wave[math.min(2,stage)] or {wave[archers and stage or t]}
        local batches=archers and 10 or casters and 15 or wave[3]
        local gap=archers and 2 or casters and 1 or wave[4]
        add(info,"Troops",batches*(casters and 1 or 2),"Waves pause during duels. Each unit has its own health and attack.")
        add(info,"Deployment",(casters and "1" or "2").." / "..sec(gap),"The first group arrives immediately. Later groups arrive at this interval.")
        if casters then
            info.squad=ids
            for i,id in ids do
                local caster=C.units[id]
                local spell=C.spells[({"Ablo","Acrs","Afae"})[i]].stats[1]
                local tip
                if i==1 then tip="Grants "..pct(spell.a).." attack speed and "..pct(spell.b).." movement speed."
                elseif i==2 then tip="Gives enemies a "..pct(spell.a).." chance to miss."
                else tip="Reveals enemies and reduces armor by "..fmt(spell.a).."." end
                add(info,caster.name,"×"..fmt(batches/#ids),tip.." Costs "..fmt(spell.mana).." mana at range "..fmt(spell.range)..".")
                unit(info,caster,vendor)
            end
            info.level=nil
            return
        end
        d=C.units[ids[1]]
        add(info,"Unit",d.name,"Individual base stats for the unit this wave would send now.")
    end
    unit(info,d,vendor)
end

local bonuses={
    {"hp","Health","Increases maximum health while equipped."},
    {"damage","Damage","Flat bonus to each basic attack before defenses."},
    {"armor","Armor","Reduces damage from attacks."},
    {"str","Strength","Each point adds 25 maximum health and 0.05 health per second."},
    {"agi","Agility","Each point adds 0.3 armor and 2% attack speed."},
    {"int","Intelligence","Each point adds 15 maximum mana and 0.05 mana per second."},
    {"xp","Experience","Applied immediately to your hero."},
    {"speed","Move speed","Speed caps at 400. Only the strongest pair of boots applies."},
    {"regen","Health / s","Additional health recovered each second."},
    {"haste","Attack speed","Speeds up basic attacks.",true},
    {"evasion","Evasion","Chance to dodge an attack. Only the strongest source applies.",true},
    {"thorns","Reflection","Returns part of incoming melee damage. Also protects nearby allies.",true},
    {"leech","Life steal","Heals on hits against non-buildings. Nearby allies also benefit on melee attacks.",true},
}
local function passive(info,stats,tome)
    info.role=tome and "Permanent" or "Equipment"
    for _,b in bonuses do
        local n=stats[b[1]]
        if n then add(info,b[2],"+"..(b[4] and pct(n) or fmt(n)),b[3]) end
    end
    if stats.sobi then add(info,"Mana regen","+50%","Applies to base and intelligence regeneration. Does not stack.") end
    if stats.horn then add(info,"Ally armor","+1","Affects allies in range. Multiple horns do not stack.") end
    if stats.horn or stats.thorns or stats.leech then add(info,"Aura radius",900,"Affects nearby allied units, excluding structures.") end
    if stats.detect then add(info,"Reveal radius",900,"Reveals hidden enemies to your team while equipped.") end
    if stats.flames then
        add(info,"Burn / s",stats.flames,"Spell damage to nearby enemy units. Does not stack.")
        add(info,"Burn radius",160,"Stay close to opponents to keep burning them.")
    end
    if stats.fire then add(info,"Splash",5,"Spell damage to other enemy units within 140 of the target.") end
    if stats.frost then
        add(info,"Move slow","50%","Hits also reduce attack speed by 25%.")
        add(info,"Chill","3s / 1s","Duration against troops and heroes respectively.")
    end
    add(info,"Inventory",tome and "No slot" or "1 slot",tome and "Consumed immediately upon purchase." or "Applies automatically while in your inventory.")
end
local spells={
    pghe={"Healing","Restore lost health before the next fight."},
    pgma={"Mana","Refill mana to cast more spells."},
    whwd={"Healing ward","Drop a healing beacon at your feet. Wards cannot be used during duels."},
    wneg={"Dispel","Clear crowd control on allies and strip enemy buffs. Also damages summons."},
    I00M={"Heal or harm","Target an ally for healing or an enemy for spell damage."},
    I00D={"Spell shield","Protect an ally before a burst of enemy spells."},
    I00G={"Root","Pin an enemy in place. Rooted enemies can still attack."},
    I00A={"Cyclone","Lift an enemy out of the fight. They cannot take damage while airborne."},
    I00E={"Stun","Interrupt an enemy with a stunning stone."},
    I00Q={"Stealth","Hide an ally to escape or ambush. Attacks and spell casts break stealth."},
    I00O={"Disable","Take a low-level enemy troop out of the fight. Heroes are immune."},
    I00P={"Healing","Restore an ally’s health over time. Recasting refreshes the duration."},
    I00T={"Sleep","Put an enemy to sleep. Taking damage wakes them."},
    I00R={"Stun","Stop a fleeing enemy with a burst of fire."},
    I00U={"Area slow","Damage nearby enemies and reduce their movement and attack speed by 25%."},
    I00B={"Area stun","Stun and damage enemies around you to interrupt a group."},
    I00W={"Weaken","Halve enemy attack damage and slow their movement and attacks."},
    I00X={"Summon","Call an Ember Colossus onto open ground. Its arrival stuns nearby enemies."},
    I00K={"Mana burn","Destroy enemy mana and deal matching spell damage."},
}
local function cast(info,id,r)
    local text=spells[id]
    if text then info.role,info.description=text[1],text[2] end
    local selfCast=not r.range or id=="pghe" or id=="pgma" or id=="whwd"
    if rules.bags[id] then
        info.role,info.description="Gold bond","Store gold in your bag. Redeem it to recover gold and boost nearby allies’ attacks."
        add(info,"Payout",rules.bags[id],"Gold received upon redemption.")
        add(info,"Ally damage","+"..pct(r.power),"Nearby allied units gain extra attack damage.")
    elseif id=="whwd" then
        add(info,"Healing","2% / s","Restores a share of each nearby ally's maximum health every second.")
        add(info,"Heal radius",500,"Affects allied troops and heroes.")
        add(info,"Ward health",C.units.ohwd.hp,"Enemies can destroy the beacon.")
    elseif id=="wneg" then add(info,"Vs. summons",200,"Base spell damage to enemy summons and temporary units.")
    elseif id=="I00O" then add(info,"Max. level",r.power,"Affects enemy troops up to this level.")
    elseif id=="I00W" then add(info,"Move slow",pct(r.power),"Also doubles the time between enemy attacks.")
    elseif id=="I00K" then add(info,"Max. drain",r.power,"Limited by the target's remaining mana.")
    elseif id=="pgma" then add(info,"Mana restored",r.power,"Cannot exceed your maximum mana.")
    elseif id=="I00M" or id=="pghe" or id=="I00P" then
        add(info,"Healing",r.power,"Total healing before the target's health cap.")
        if id=="I00M" then add(info,"Damage",r.power/2,"Base spell damage when cast on an enemy.") end
    elseif r.power and id~="I00A" and id~="I00T" and id~="I00G" then
        add(info,"Damage",r.power,"Base spell damage before target modifiers.")
    end
    if id=="I00X" then
        add(info,"Summon life","180s","The Colossus disappears when its time runs out or it is killed.")
        add(info,"Summon HP",C.units.ninf.hp,"Maximum health of the summoned Colossus.")
        local d=C.units.ninf
        add(info,"Summon hit",dmg(d.damage,d.dice,d.sides),"Base attack damage. It also burns nearby enemies.")
    end
    if r.life then
        local disable=id=="I00X" or id=="I00O" or id=="I00A" or id=="I00T" or id=="I00B" or id=="I00R" or id=="I00E"
        add(info,id=="I00X" and "Stun" or "Duration",sec(r.life),disable and "Base duration. Disables last up to 4 seconds during duels." or "Base duration of the effect after a successful cast.")
        if r.heroLife~=r.life and id~="I00O" then add(info,"On heroes",sec(r.heroLife),"Base duration against heroes.") end
    end
    if r.area then add(info,"Radius",r.area,"Area of effect around the cast point.") end
    add(info,"Charges",C.items[id].charges,"One charge is spent on each successful use.")
    add(info,"Mana cost",r.mana,"Mana required per use.")
    add(info,"Cooldown",sec(r.cd),"All copies of this item share a cooldown.")
    add(info,"Cast range",selfCast and "Self" or r.range,"Maximum distance from your hero to the target.")
end
local function item(info,d)
    local id=d.id
    info.action="Buy"
    info.role,info.description="Consumable",d.desc
    if rules.tomes[id] or rules.equipment[id] then
        if id=="tgxp" then info.description="Gain "..fmt(rules.tomes[id].xp).." XP below level 10. No gain at max level." end
        passive(info,rules.tomes[id] or rules.equipment[id],rules.tomes[id]~=nil)
    elseif rules.casts[id] then
        cast(info,id,rules.casts[id])
    elseif id=="I00Z" or id=="ankh" then
        info.role="Revival"
        info.description="Automatically prevents a fatal hit. You are protected and unable to act during recovery."
        add(info,"Health","Up to 500","Limited by your maximum health.")
        add(info,"Recovery","7s","You are frozen and invulnerable during this time.")
        add(info,"Charges",d.charges,"One charge is used per revival.")
    end
    if not rules.tomes[id] and d.pawnable~=false then add(info,"Resale",fmt(math.floor(d.cost*.5)).."g","Value at full charges. Sell from your bag within 300 of an item shop.") end
end

function ShopStats.describe(code,vendorCode,state)
    local info={rows={},action="Recruit"}
    if C.items[code] then
        item(info,C.items[code])
    else
        local d=C.units[code]
        local job=jobs[code]
        if job then info.role,info.description=job[1],job[2]
        elseif d.building and d.minRange>0 then
            info.role,info.description="Artillery","Spread damage across a group. Place other defenses inside this tower’s blind spot."
        elseif d.building then
            info.role,info.description="Defense","Cover a busy lane with concentrated fire. Protect the tower with nearby troops."
        else
            info.role,info.description="Troop",d.desc
        end
        order(info,code,C.units[vendorCode],state)
    end
    return info
end
return ShopStats
