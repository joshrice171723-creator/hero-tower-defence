-- One deterministic fixed-step simulation per server. Only this module owns combat state.
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local CombatMath=require(S.CombatMath)
local L=require(S.Layout)
local Terrain=require(S.TerrainData)
local Motion=require(script.Parent.Motion)
local Ground=require(script.Parent.GroundSignals)
local Spells=require(script.Parent.Spells)
local Economy=require(script.Parent.Economy)
local Orders=require(script.Parent.UnitOrders)
local Path=require(script.Parent.Path)
local BotOrders=require(script.Parent.BotOrders)
local Rules=require(S.ShopRules)
local Engine={}
local book=require(S.SpellBook)
-- Only direct, beneficial buffs. No healing, risky drains, transformations or hostile areas.
local defensive={AUfu=true,ACam=true,ACif=true,ACbl=true,Ablo=true,AHav=true,ACds=true}
local function participant(E,u)
    return E.phase=="fight" and E.duel and E.time<E.duelEnd and u.inDuel and u.alive
        and E.contestants[u.t]==u and u.player and not u.bot and not u.selecting
end
local function enabled(u,id)
    return not u.duelOff or not u.duelOff[id]
end
function Engine.duelSettings(E,u)
    if not participant(E,u) then return end
    local flags={attack=enabled(u,"attack")}
    for i,id in u.abilityCodes do
        if defensive[id] and u.skills[i]>0 then flags[id]=enabled(u,id) end
    end
    return flags
end
function Engine.setDuel(E,u,id,on,uid,deadline)
    if type(id)~="string" or type(on)~="boolean" or uid~=u.uid or E.duelEnd~=deadline then return end
    local flags=Engine.duelSettings(E,u)
    if not flags or flags[id]==nil then return end
    u.duelOff=u.duelOff or {}
    u.duelOff[id]=not on or nil
end
local function concealed(E,u)
    return u.hiddenUntil>E.time or u.effects.AOwk~=nil
end
local function assist(E,u)
    if concealed(E,u) or u.silenceUntil>E.time or u.invulnUntil>E.time or u.autoAiming or u.duelAim==E.duelEnd
        or u.effects.AOww or u.formCode or u.transit or u.goal or u.protected then return end
    for i,id in u.abilityCodes do
        local level=u.skills[i]
        local effect=id=="Ablo" and "ACbl" or id
        if not defensive[id] or not enabled(u,id) or level<1 or u.cds[i]>E.time
            or u.effects[effect] or u.mp<book[id].stats[level].mana then continue end
        if id=="ACam" and u.magicImmuneUntil>E.time then continue end
        if id=="ACds" and u.hp>u.maxHp*.5 then continue end
        if Spells.cast(E,u,i,u.x,u.y,u) then return end
    end
end
local function roll(n,s)
    if not n or not s or s<1 then return 0 end
    local a=0
    for _=1,n do a+=math.random(s) end
    return a
end
local function dist2(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
local function index(x,y) return math.floor(x/512)*128+math.floor(y/512) end
local function inRegion(key)
    local r=L.regions[key]
    return math.random(r[1],r[3]),math.random(r[2],r[4])
end
local home=L.start
-- Legacy custom V0 damage table. 1 is the default multiplier.
local types={
    normal={small=1.5,fort=.5,divine=.05}, pierce={small=.75,large=1.5,fort=.35,hero=.5,divine=.05,none=1.5},
    siege={small=.5,fort=1.5,hero=.5,none=1.5,divine=.05}, magic={medium=2,fort=.35,hero=.5,divine=.05},
    hero={fort=.5,divine=.05}, spells={hero=.75,divine=.05},
}
local heroXp={100,120,160,220,300,400,500,600,700,800}
local function awardValue(u)
    if u.hero then return heroXp[math.clamp(u.level,1,10)] end
    local xp=25
    for l=2,u.level do xp+=5*l+5 end
    return u.summoner and xp*.5 or xp
end
local function strikeFactor(a,b,kind,siege)
    local ad=C.units[a.code]
    local bd=C.units[b.code]
    local attack=kind=="spell" and "spells" or siege and "siege" or ad.attackType
    local defense=b.hero and "hero" or bd.defenseType
    local mult=types[attack] and types[attack][defense] or 1
    if kind=="spell" then return mult end
    local armor=b.armor
    return mult*CombatMath.armorFactor(armor)
end
local function side()
    return {tier=1,kills=0,score=0,route=2,waveOffset=0}
end
function Engine.new(roster,mode,say,fx,trainingBase)
    local E={units={},heroes={},teams={side(),side()},phase="fight",time=0,mode=mode,
        say=say or function() end,fx=fx or function() end,duel=false}
    local grid={}
    local timers={}
    -- Cosmetic receipts. The two home radii overlap, so track each actual donor.
    local received={}
    function E.wellUntil(hero)
        local receipt=received[hero]
        return receipt and receipt.untilTime
    end
    local warm=mode=="Warmup"
    local exhibition=warm or trainingBase~=nil
    local id,steps=trainingBase or (warm and 4000000 or 0),0
    local function insert(u)
        local i=index(u.x,u.y)
        if not grid[i] then grid[i]={} end
        table.insert(grid[i],u)
    end
    function E.after(sec,fn) table.insert(timers,{at=E.time+sec,fn=fn}) end
    function E.near(x,y,r)
        local a={}
        local zone=L.zone(x,y)
        for i=math.floor((x-r)/512),math.floor((x+r)/512) do
            for j=math.floor((y-r)/512),math.floor((y+r)/512) do
                local cell=grid[i*128+j]
                if cell then
                    for _,u in cell do
                        if u.alive and (x-u.x)^2+(y-u.y)^2<=r*r and L.zone(u.x,u.y)==zone then table.insert(a,u) end
                    end
                end
            end
        end
        return a
    end
    local function inside(v,r)
        return v.x>=r[1] and v.x<=r[3] and v.y>=r[2] and v.y<=r[4]
    end
    function E.visible(observer,v)
        if not observer or v.t==observer.t or v.t==0 then return true end
        if Spells.hidden(E,v,observer) then return false end
        if v.building or v.inDuel then return true end
        for i=1,4 do if inside(v,L.regions["MapDefog"..i]) then return true end end
        if inside(v,L.regions[observer.t==1 and "LightView" or "DarkView"]) then return true end
        local night=(E.time+120)%480>=240
        local cells=math.floor(v.x/512)
        local rows=math.floor(v.y/512)
        for x=cells-4,cells+4 do
            for y=rows-4,rows+4 do
                local set=grid[x*128+y]
                if not set then continue end
                for _,a in set do
                    if a.t==observer.t and a.alive then
                        local d=C.units[a.code]
                        local range=night and d.nightSight or d.sight or 900
                        if dist2(v,a)<=range^2 then return true end
                    end
                end
            end
        end
        return false
    end
    function E.randomHero(t)
        local list=table.clone(C.heroes[t])
        for _,u in E.heroes do
            local i=table.find(list,u.code)
            if i then table.remove(list,i) end
        end
        return list[math.random(#list)]
    end
    function E.recalc(u)
        local d=C.units[u.code]
        local function extra(k) return (u.bonus[k] or 0)+(u.buff[k] or 0) end
        for _,k in {"str","int","agi"} do
            u[k]=math.floor((d[k] or 0)+(u.level-1)*(d[k.."Gain"] or 0)+.00001)+extra(k)
        end
        u.maxHp=math.max(1,(d.hp or 1)+extra("hp")+(u.hero and 25*u.str or 0))
        u.maxMp=math.max(0,(d.mp or 0)+extra("mp")+(u.hero and 15*u.int or 0))
        u.damage=(d.damage or 0)+extra("damage")+(u.hero and (u[d.primary] or 0) or 0)
        u.armor=(d.armor or 0)+extra("armor")+(u.hero and (u.agi*.3-2) or 0)+(u.ward or 0)
        u.speed=math.clamp((d.speed or 0)+extra("speed"),0,400)
        u.range=(d.range or 0)+extra("range")
        u.regen=(d.regen or 0)+extra("regen")+u.str*.05
        u.manaRegen=(d.manaRegen or 0)+extra("manaRegen")+u.int*.05
        u.cooldown=CombatMath.attackInterval(d,u.agi,extra("haste"))
        u.hp=math.clamp(u.hp,0,u.maxHp)
        u.mp=math.clamp(u.mp,0,u.maxMp)
    end
    function E.warp(u,x,y)
        Motion.reset(u)
        u.arrivedPad=nil
        u.x,u.y=x,y
        u.transit=nil
        u.distGoal=nil
        u.stage=nil
    end
    function E.move(u,x,y) Motion.order(u,x,y) end
    function E.attack(u,v)
        if not v or v.t==u.t or not v.alive then return end
        Motion.reset(u)
        u.channelUntil=0
        u.target=v.uid
        u.breakStealthAt=u.hiddenUntil
        u.manual=true
    end
    function E.spawn(code,t,x,y)
        local d=assert(C.units[code],"Missing definition "..tostring(code))
        id+=1
        local u={uid=id,code=code,t=t,x=x,y=y,angle=t==2 and math.pi or 0,
            hp=0,mp=0,alive=true,hero=d.hero==true,building=d.building==true,
            level=d.hero and 1 or (d.level or 1),xp=0,nextXp=200,gold=0,wood=0,kills=0,deaths=0,skillPoints=1,
            bot=false,name=d.name,items={},skills={},cds={},abilityCodes=table.clone(d.skills or {}),handicap=0,
            stunUntil=0,invulnUntil=0,frozenUntil=0,silenceUntil=0,rootUntil=0,channelUntil=0,
            slowUntil=0,slow=0,respawnAt=0,bonus={},buff={},nextHit=0,hiddenUntil=0}
        E.units[id]=u
        if d.hero then table.insert(E.heroes,u) end
        E.recalc(u)
        Spells.init(E,u)
        u.hp,u.mp=u.maxHp,math.min(d.initialMana or u.maxMp,u.maxMp)
        insert(u)
        return u
    end
    function E.replaceHero(u,code)
        local d=C.units[code]
        if not d or not d.hero or d.team~=u.t then return end
        u.code=code
        u.abilityCodes=table.clone(d.skills)
        u.cds={} u.skills={} u.buff={}
        u.skillPoints=u.level
        if u.bonus.sobi then Economy.gear(E,u) else E.recalc(u) end
        Spells.init(E,u)
        u.hp,u.mp=u.maxHp,math.min(d.initialMana or u.maxMp,u.maxMp)
        E.warp(u,home(u.t))
    end
    function E.remove(u)
        u.alive=false
        E.units[u.uid]=nil
    end
    function E.win(t)
        if E.phase~="fight" then return end
        E.winner=t
        E.phase="ended"
        E.say((t==1 and "Sun" or "Moon").." has won.")
    end
    function E.xp(u,value)
        if not u.hero or u.level>=10 then return end
        u.xp+=value
        while u.level<10 and u.xp>=u.nextXp do
            u.xp-=u.nextXp
            u.nextXp+=100
            u.level+=1
            u.skillPoints+=1
            local h,m=u.maxHp,u.maxMp
            -- Tide Locket depends on current hero and level, even with an unchanged bag.
            if u.bonus.sobi then Economy.gear(E,u) else E.recalc(u) end
            u.hp+=u.maxHp-h
            u.mp+=u.maxMp-m
            E.fx("level",u.x,u.y,u.x,u.y,u.t)
        end
    end
    function E.kill(u,killer)
        if not u.alive then return end
        if u.hero and Economy.preventDeath(E,u) then return end
        if u.hero and Spells.revive(E,u) then
            Orders.release(E,u,false)
            u.revivePos={u.x,u.y}
            u.hp=0 u.alive=false
            Motion.reset(u)
            return
        end
        u.hp=0 u.alive=false
        Motion.reset(u)
        if killer and killer.summoner then killer=E.units[killer.summoner] or killer end
        if not exhibition and killer and killer.t>0 and killer.t~=u.t then
            local recipients={}
            for _,a in E.heroes do
                if a.alive and a.t==killer.t and a.level<10 and dist2(a,u)<=1200^2 then table.insert(recipients,a) end
            end
            local value=awardValue(u)
            for _,a in recipients do
                E.xp(a,Economy.laneReward(E,u,a,"xp",math.floor(value/#recipients)))
            end
        end
        Spells.onDeath(E,u,killer)
        if not exhibition then Economy.onDeath(E,u,killer) end
        if u.code=="hhou" or u.code=="uzig" then E.win(3-u.t) end
        if u.building or u.hero then E.fx("fall",u.x,u.y,u.x,u.y,u.t) end
        if not u.hero then E.remove(u) end
    end
    function E.hit(a,b,amount,kind,keepStealth)
        if not b or not b.alive or b.invulnUntil>E.time or b.protected or amount<=0 then return 0 end
        if E.duel and not b.inDuel then return 0 end
        if a and a.x and L.zone(a.x,a.y)~=L.zone(b.x,b.y) then return 0 end
        if kind~="pure" and a then amount*=strikeFactor(a,b,kind,kind=="attack" and b.building and (C.units[a.code].siegeDamage or 0)>0) end
        local critical
        amount,critical=Spells.onDamage(E,a,b,amount,kind,keepStealth)
        amount=Economy.onDamage(E,a,b,amount,kind)
        if amount<=0 or not b.alive then return 0 end
        local n=math.min(b.hp,amount)
        b.hp-=n
        -- Feedback only. Keep the exact HP subtraction before death or revival.
        if n>0 and a and a.hero and a.player and not a.bot and a.t~=b.t
            and E.phase=="fight" and not a.selecting and not b.selecting
            and a.lastVisible and a.lastVisible[b.uid] and E.visible(a,b) then
            local hits=a.pendingHits or {}
            a.pendingHits=hits
            local index=#hits+1
            if index>8 and critical then
                for i,row in hits do if not row[3] then index=i break end end
            end
            if index<=8 then hits[index]={b.uid,n,critical==true,b.hp<=0} end
        end
        if b.hp<=0 then E.kill(b,a) end
        return n
    end
    function E.heal(u,n)
        if u.alive then u.hp=math.min(u.maxHp,u.hp+n) end
    end
    local function valid(u,v)
        if not v or v.t==u.t or not v.alive or v.protected or v.invulnUntil>E.time then return false end
        if v.t==0 or (u.player and v.selecting) then return false end
        if E.duel and not v.inDuel then return false end
        if L.zone(u.x,u.y)~=L.zone(v.x,v.y) then return false end
        local d=C.units[u.code]
        if ((d.heroOnly or u.heroesOnly) and not v.hero) or ((d.structureOnly or u.buildingsOnly) and not v.building) then return false end
        return E.visible(u,v)
    end
    E.canAttack=valid
    local function reach(u,v)
        local d=C.units[u.code]
        return (v.building and (d.siegeRange or 0)>0 and d.siegeRange or u.range)+(v.building and 78 or 24)
    end
    local function acquire(u)
        local radius=math.max(u.range,u.building and 0 or C.units[u.code].acquisition or 500)
        local best,score=nil,math.huge
        for _,v in E.near(u.x,u.y,radius) do
            if valid(u,v) then
                local z=dist2(u,v)
                if z<C.units[u.code].minRange^2 or (u.hold and z>reach(u,v)^2) then continue end
                if u.bot and v.hero then z*=.58 end
                if z<score then best=v score=z end
            end
        end
        return best
    end
    local function swing(u,v,duelPower)
        local d=C.units[u.code]
        local siege=v.building and (d.siegeDamage or 0)>0
        local cd=siege and d.siegeCooldown or u.cooldown
        u.nextHit=(u.nextHit>=E.time-.099 and u.nextHit or E.time)+cd
        u.angle=math.atan2(v.y-u.y,v.x-u.x)
        u.strike=(u.strike or 0)+1
        local amount=siege and d.siegeDamage+roll(d.siegeDice,d.siegeSides) or CombatMath.attackDamage(d,u.damage,roll(d.dice,d.sides))
        if E.heroDuel and duelPower then amount*=duelPower end
        local flight
        if u.range>220 then
            local speed=if siege and d.siegeMissileSpeed then d.siegeMissileSpeed else d.missileSpeed
            -- Reserve a full snapshot interval plus visible flight, even on zero-speed templates.
            local seconds=if (speed or 0)>0 then math.sqrt(dist2(u,v))/speed else .3
            flight=math.max(3,math.ceil(seconds*10))*.1
            E.fx("bolt",u.x,u.y,v.x,v.y,u.t,flight-.14)
        end
        local duelDeadline=E.duelEnd
        local launchedHidden=u.hiddenUntil
        local melee=u.hero and u.range<=220
        local function impact()
            if not v.alive or not E.units[v.uid] or E.phase~="fight" then return end
            if u.player and duelDeadline~=E.duelEnd then return end
            local keepStealth=u.player and concealed(E,u) and launchedHidden~=u.hiddenUntil
            local shifted=u.hero and u.effects.AEme and u.formCode~="E002"
            local mark=u.hero and (melee or shifted) and Ground.capture(E,u,v,true)
            local silkBolt=u.code=="UC28" and not melee and Ground.capture(E,u,v)
            if not (E.hit(u,v,amount,"attack",keepStealth)>0) then return end
            if silkBolt then Ground.confirm(silkBolt,"silkBolt") end
            Ground.confirm(mark,if shifted then "shift" elseif u.formCode=="E002" then "claws" else "melee")
            Spells.onAttack(E,u,v)
            Economy.onAttack(E,u,v)
            if u.code=="h001" then v.slow=.25 v.slowUntil=E.time+3 end
            if (d.splashFull or 0)+(d.splashHalf or 0)+(d.splashQuarter or 0)>0 then
                for _,b in E.near(v.x,v.y,math.max(d.splashQuarter or 0,d.splashHalf or 0,d.splashFull or 0)) do
                    if b~=v and valid(u,b) then
                        local r=math.sqrt(dist2(v,b))
                        E.hit(u,b,amount*(r<=(d.splashFull or 0) and 1 or r<=(d.splashHalf or 0) and (d.splashHalfFactor or .5) or (d.splashQuarterFactor or .25)),"attack",keepStealth)
                    end
                end
            end
        end
        if flight then
            E.after(flight-1e-6,impact)
        else
            impact()
        end
    end
    local function bot(u,v)
        if (u.think or 0)>E.time then return end
        u.think=E.time+.48
        if BotOrders.think(E,u,v) then return end
        if u.skillPoints>0 then
            local order={4,1,2,3,5,6}
            for _,i in order do
                if u.abilityCodes[i] then
                    local n=u.skillPoints
                    Spells.learn(E,u,i)
                    if u.skillPoints<n then break end
                end
            end
        end
        if v then
            for i,code in u.abilityCodes do
                local s=C.spells[code]
                if s and s.target~="passive" and (u.skills[i] or 0)>0 and (u.cds[i] or 0)<=E.time then
                    local who=(s.target=="ally" or s.target=="self") and u or v
                    if Spells.cast(E,u,i,who.x,who.y,who) then return end
                end
            end
        end
    end
    local function actor(u,dt)
        if u.selecting then return end
        if not u.alive then
            if u.hero and u.respawnAt>0 and E.time>=u.respawnAt then
                u.alive=true u.respawnAt=0
                if u.revivePos then E.warp(u,table.unpack(u.revivePos)) u.revivePos=nil else E.warp(u,home(u.t)) end
                u.hp=u.maxHp u.mp=u.maxMp
                E.fx("heal",u.x,u.y,u.x,u.y,u.t)
            end
            return
        end
        -- Losing sight during a stun must also end a direct order.
        local direct=u.player and not u.bot and u.hero and u.manual and u.target and not u.goal
        if direct then
            local enemy=E.units[u.target]
            if u.noAttack or not valid(u,enemy)
                or (concealed(E,u) and u.breakStealthAt~=u.hiddenUntil) then
                Motion.reset(u)
                direct=false
            end
        end
        if u.frozenUntil>E.time or E.duel and not u.inDuel then return end
        u.hp=math.min(u.maxHp,u.hp+u.regen*dt)
        u.mp=math.min(u.maxMp,u.mp+u.manaRegen*dt)
        if u.stunUntil>E.time or (u.channelUntil or 0)>E.time or Motion.teleport(E,u) then return end
        -- Keep the destination during pursuit. Only direct attacks are manual targets.
        local advance=u.goal and u.goal.advance
        if advance and not u.noAttack then u.manual=nil end
        if u.manual and u.goal then Motion.move(E,u,u.goal.x,u.goal.y,dt) return end
        if u.hireMode=="Stop" or u.noAttack or u.building and (u.damage<=0 or u.range<=0) then return end
        -- A direct attack issued during this stealth may break it. Old orders may not.
        local human=u.player and not u.bot
        local paused=human and concealed(E,u) and not (u.manual and u.target and u.breakStealthAt==u.hiddenUntil)
        local duel=human and participant(E,u)
        local auto=duel and enabled(u,"attack")
        if duel and not auto and not u.manual and not advance and not u.hold then
            u.target=nil
            local rival=E.contestants[3-u.t]
            if valid(u,rival) and dist2(u,rival)<=reach(u,rival)^2 then assist(E,u) end
            return
        end
        if paused then
            u.target=nil
            if paused and advance then Motion.move(E,u,u.goal.x,u.goal.y,dt) end
            return
        end
        local v=E.units[u.target]
        if v and (u.hold or advance) and (dist2(u,v)<C.units[u.code].minRange^2
            or (u.hold and dist2(u,v)>reach(u,v)^2)) then v=nil end
        if (not direct and not valid(u,v)) or (not u.manual and dist2(u,v)>(math.max(u.range,C.units[u.code].acquisition or 500)+420)^2) then
            if u.target then u.manual=nil u.path=nil end
            u.target=nil v=nil
            if not (u.player and (warm or (trainingBase and not advance and not u.hold))) and ((steps+u.uid)%3==0 or u.hero or u.building) then
                local rival=auto and E.contestants[3-u.t]
                if rival and not u.hold and not advance and valid(u,rival) then
                    v=rival
                else
                    v=acquire(u)
                end
                if v then u.target=v.uid u.path=nil end
            end
        end
        -- Prefer a legal hero already in weapon reach, even partway through
        -- a wave. Preserve explicit orders, current hero locks and duel rules.
        if human and u.hero and not u.manual and not duel and not warm
            and (not trainingBase or advance or u.hold)
            and (not v or not v.hero or dist2(u,v)>reach(u,v)^2) then
            local nearest,best=nil,math.huge
            local minimum=C.units[u.code].minRange^2
            for _,enemy in E.heroes do
                if enemy.t==u.t or not enemy.alive then continue end
                local distance=dist2(u,enemy)
                if distance>=minimum and distance<=reach(u,enemy)^2 and distance<best
                    and valid(u,enemy) then
                    nearest,best=enemy,distance
                end
            end
            if nearest then
                v=nearest
                u.target,u.path,u.blockedSince=v.uid,nil,nil
            end
        end
        if u.bot and u.hero then bot(u,v) end
        if not u.alive or (u.channelUntil or 0)>E.time then return end
        if v and v.alive then
            local d=C.units[u.code]
            local r=reach(u,v)
            if direct and dist2(u,v)>r^2 then
                Motion.move(E,u,v.x,v.y,dt,true)
                -- One movement step only. Recheck at the actual resulting point.
                if u.target~=v.uid or dist2(u,v)>r^2 then return end
                if not valid(u,v) then Motion.reset(u) return end
            end
            if direct then u.path=nil u.blockedSince=nil end
            if d.minRange>0 and dist2(u,v)<d.minRange^2 then
                u.target=nil u.manual=nil
            elseif dist2(u,v)<=r^2 then
                if duel and v==E.contestants[3-u.t] and valid(u,v) then assist(E,u) end
                if u.nextHit<=E.time+.00001 then swing(u,v) end
            elseif not u.building and not u.hold and (not u.player or u.manual or advance or auto) then
                Motion.move(E,u,v.x,v.y,dt)
            else u.target=nil end
        elseif not u.building then
            if u.inDuel and u.bot then
                for _,other in E.heroes do if other.t~=u.t and other.inDuel then u.target=other.uid u.manual=true break end end
            elseif not u.goal then Motion.route(E,u) end
            if u.goal then
                if advance then u.manual=true end
                Motion.move(E,u,u.goal.x,u.goal.y,dt)
            end
        end
    end
    local function waves()
        -- Releases after a recount can make the adjustment negative until the next census.
        local n={E.teams[1].waveOffset,E.teams[2].waveOffset}
        for _,u in E.units do if u.wave and u.alive then n[u.t]+=1 end end
        for t=1,2 do
            local function add(code,rect,laneRate)
                local x,y=inRegion(rect)
                x,y=Path.closest(x,y)
                local u=E.spawn(code,t,x,y)
                u.wave=true u.laneRate=laneRate n[t]+=1
                E.teams[t].waveAt=E.time -- audio edge only when a unit actually spawned
            end
            for _=1,2 do
                if n[t]<190 then add(L.waves[t][E.teams[t].tier],t==1 and "Region_000" or "Region_001",Economy.laneRate(E.time)) end
            end
            if E.time>=Rules.late and steps%40==0 and n[t]<195 then
                add(t==1 and "n004" or "n003",t==1 and "HiredSpawn_Light" or "HiredSpawn_Dark")
            end
        end
    end
    -- Resolve unit overlap within an open pathing cell. Avoid pushing through a wall.
    local function separate(u)
        if u.player and not u.goal and not (u.manual and u.target) then return end
        if not u.alive or u.building or u.noAttack or u.transit or u.frozenUntil>E.time
            or (E.duel and not u.inDuel) or (u.rootUntil or 0)>E.time then return end
        local radius=C.units[u.code].collision
        if radius<=0 then return end
        local dx,dy=0,0
        for _,v in E.near(u.x,u.y,radius+72) do
            if u==v or v.protected or v.building and v.t==0 then continue end
            local reach=radius+math.min(72,C.units[v.code].collision)
            local x,y=u.x-v.x,u.y-v.y
            local d=x*x+y*y
            if d>=reach*reach then continue end
            if d<.01 then
                dx+=u.uid>v.uid and 4 or -4
            else
                local f=math.min(.46,reach/math.sqrt(d)-1)
                dx+=x*f*.55 dy+=y*f*.55
            end
        end
        if dx==0 and dy==0 then return end
        local m=math.max(1,math.sqrt(dx*dx+dy*dy)/9)
        local x,y=u.x+dx/m,u.y+dy/m
        if Terrain.walkable(x,y) and (not u.path or not u.path.nodes[u.path.i] or
            Path.clear(x,y,u.path.nodes[u.path.i].x,u.path.nodes[u.path.i].y)) then u.x=x u.y=y end
    end
    E.duelSwing=swing
    function E.step()
        if E.phase~="fight" then return end
        steps+=1 E.time=steps/10
        if steps%150==0 then
            for _,side in E.teams do side.waveOffset=0 end
        end
        table.clear(grid)
        for _,u in E.units do if u.alive then insert(u) end end
        for i=#timers,1,-1 do
            if timers[i].at<=E.time then table.remove(timers,i).fn() end
        end
        if not exhibition then Economy.step(E,.1) end
        Terrain.setDuel(E.duel)
        Spells.step(E,.1)
        if E.heroDuel then E.heroDuel() return end
        if not exhibition and not E.duel and steps%20==0 then waves() end
        if steps==10800 then
            for _,u in E.units do if u.code=="hhou" or u.code=="uzig" then u.ward=10 E.recalc(u) end end
        end
        for _,u in E.units do
            if (u.code=="n001" or u.code=="n002") and steps%10==0 then
                for _,v in E.near(u.x,u.y,500) do
                    if v.hero and L.zone(u.x,u.y)==v.t and L.zone(v.x,v.y)==v.t and (u.t==0 or u.t==v.t) then
                        local before=v.hp
                        E.heal(v,v.maxHp*.04)
                        v.mp=math.min(v.maxMp,v.mp+.02*v.maxMp)
                        if v.hp>before and v.hp<v.maxHp then
                            local receipt=received[v]
                            if not receipt or receipt.untilTime<=E.time then
                                receipt={untilTime=E.time+1,wells={}}
                                received[v]=receipt
                            end
                            receipt.wells[u]=true
                        end
                    end
                end
            else actor(u,.1) end
        end
        for _,u in E.units do separate(u) end
        for hero,receipt in received do
            for well in receipt.wells do
                if not well.alive or dist2(hero,well)>500^2 or (well.t~=0 and well.t~=hero.t) then
                    receipt.wells[well]=nil
                end
            end
            if not hero.alive or hero.hp>=hero.maxHp or E.time>=receipt.untilTime or not next(receipt.wells) then
                received[hero]=nil
            end
        end
    end
    Terrain.setDuel(false)
    for _,r in (exhibition and {} or L.placed) do
        if r[6]~="unit" then continue end
        local u=E.spawn(r[1],r[2],r[3],r[4])
        u.building=true
        u.angle=math.rad(r[5])
        u.noLane=true
        u.protected=u.code=="h00H" or u.code=="n001" or u.code=="n002" or (#(C.units[u.code].shop or {})>0 and string.sub(u.code,1,1)=="n")
        if u.protected and u.code~="h00H" then u.noAttack=true end
    end
    Economy.init(E)
    for _,seat in roster do
        local x,y=home(seat.t)
        local u=E.spawn(seat.code,seat.t,x,y)
        u.player=seat.player u.bot=not seat.player
        u.name=seat.name or C.units[u.code].name
        u.handicap=seat.handicap or 0
        u.gold=(seat.random or mode=="Random") and 250 or 0
        Economy.spawned(E,u)
    end
    return E
end
return Engine




