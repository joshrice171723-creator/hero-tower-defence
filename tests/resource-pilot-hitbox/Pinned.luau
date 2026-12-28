-- Private DEV baseline 982e2757b519d6e764e13beb14e3a7f09d0985ac
local function loadBaseline(C, Spells, Economy, Map, V, typeof)
local Terrain = {setDuel=function() end}
local L = {zone=function() return 0 end}
local Ground = {capture=function() end, confirm=function() end}
local CombatMath = (function()
-- live/src/ReplicatedStorage/Shared/CombatMath.luau f0ef7ee48c34f5df117e5bf5a9dc3de382723fc4 L1-end
-- Shared by the combat simulation and the offer inspector.
local CombatMath = {}
function CombatMath.armorFactor(armor)
    return armor>=0 and 1/(1+.06*armor) or 2-.94^(-armor)
end
function CombatMath.attackInterval(d,agi,haste)
    return math.max(.1,(d.cooldown or 1.5)/math.clamp(1+(haste or 0)+.02*(agi or 0),.2,5))
end
function CombatMath.baseInterval(d)
    local agi=math.floor((d.agi or 0)+((d.level or 1)-1)*(d.agiGain or 0)+.00001)
    return CombatMath.attackInterval(d,agi,0)
end
-- Armed tower profiles only. The Lantern and Jail Sentinel are not on this list.
local towers={
    owtw=true,o002=true,o003=true,o001=true,o004=true,
    hctw=true,h000=true,h002=true,h003=true,h004=true,
    o000=true,h001=true,o00E=true,o00F=true,o00K=true,o00L=true,
    h00D=true,h005=true,o007=true,o00J=true,o005=true,o008=true,
}
function CombatMath.attackDamage(d,base,rolled)
    if not d.building or not towers[d.id] then return base+rolled end
    -- Scale the rolled weapon once by 1.055 before mitigation. Flat bonuses stay flat.
    return (d.damage+rolled)*211/200+(base-d.damage)
end
function CombatMath.damageBounds(d,base)
    local n=(d.sides or 0)>0 and d.dice or 0
    return CombatMath.attackDamage(d,base,n),CombatMath.attackDamage(d,base,n*(d.sides or 0))
end
function CombatMath.baseDps(d)
    local mean=CombatMath.attackDamage(d,d.damage,d.sides>0 and d.dice*(1+d.sides)*.5 or 0)
    return mean/CombatMath.baseInterval(d)
end
return CombatMath

end)()
local Engine = (function()
local Engine = {}
-- Engine fba818ba969886e0fccd227b7111fd147705bcd1 L17-end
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
    function E.hit(a,b,amount,kind,keepStealth,manualCrit)
        if not b or not b.alive or b.invulnUntil>E.time or b.protected or amount<=0 then return 0 end
        if E.duel and not b.inDuel then return 0 end
        if a and a.x and L.zone(a.x,a.y)~=L.zone(b.x,b.y) then return 0 end
        if kind~="pure" and a then amount*=strikeFactor(a,b,kind,kind=="attack" and b.building and (C.units[a.code].siegeDamage or 0)>0) end
        local critical
        amount,critical=Spells.onDamage(E,a,b,amount,kind,keepStealth,manualCrit)
        amount=Economy.onDamage(E,a,b,amount,kind)
        if amount<=0 or not b.alive then return 0 end
        local n=math.min(b.hp,amount)
        b.hp-=n
        if E.duelContact and a and a.t~=b.t and b.hero then E.duelContact(a,b,n,critical,manualCrit) end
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
        -- Capture the decision at launch. A later power-up cannot convert an arrow already in flight.
        local manualCrit
        if E.heroDuel and u.manualRazor then
            manualCrit=u.resolving and u.resolving.razor
        end
        local shotStart,shotEnd=E.heroDuel and u.pos,E.heroDuel and v.pos
        local duelDeadline=E.duelEnd
        local launchedHidden=u.hiddenUntil
        local melee=u.hero and u.range<=220
        local function impact()
            if not v.alive or not E.units[v.uid] or E.phase~="fight" then return end
            if u.player and duelDeadline~=E.duelEnd then return end
            if E.duelPath and flight and not E.duelPath(shotStart,shotEnd,v) then return end
            local keepStealth=u.player and concealed(E,u) and launchedHidden~=u.hiddenUntil
            local shifted=u.hero and u.effects.AEme and u.formCode~="E002"
            local mark=u.hero and (melee or shifted) and Ground.capture(E,u,v,true)
            local silkBolt=u.code=="UC28" and not melee and Ground.capture(E,u,v)
            if not (E.hit(u,v,amount,"attack",keepStealth,manualCrit)>0) then return end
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





end)()
-- DuelServer be214075a025e2240c4800433313ea2e9f5146da L17-18
local scale,origin=12,1400
local eye=V(0,2.4,0)
-- DuelServer be214075a025e2240c4800433313ea2e9f5146da L309-393
local function visible(E,u,v)
    return v.alive and not Spells.hidden(E,v,u) and Map.clear(u.pos+eye,v.pos+eye,E.broken)
end

local function targetFor(E,u)
    return E.contestants[3-u.t]
end

-- Contestant basics only. Pets and spell cooldowns stay with the engine.
local function committed(E,u)
    return u.intent~=nil or (u.recover or 0)>E.time+1e-6
end

local function prepare(E,u,v,power,razor)
    local melee=u.range<=220
    local beat=if melee and u.chainTarget==v and E.time<=(u.linkUntil or 0) then u.link%3+1 else 1
    if razor then beat=1 end
    local wind=if power>.5 or beat==3 and melee then .4 elseif melee and beat==2 then .2 else .3
    if u.drill then u.drill.attempts+=1 end
    if razor then
        -- Spend the cooldown on commitment, even if the opponent later blocks or dodges.
        -- A full shot replaces one expected passive proc per 100/chance normal attacks.
        local crit=u.manualRazor
        local intervals=100/crit.a*(razor-1)/(crit.b-1)
        local reload=math.max(.5,u.cooldown)*math.max(1,intervals)
        u.cds[u.secondarySlot]=E.time+reload
    end
    u.intent={target=v,dir=u.facing,power=power,razor=razor,beat=beat,start=E.time,due=E.time+wind}
    -- Razor Edge shares the attack animation lock, but has its own cooldown.
    u.nextHit=if razor then math.max(u.nextHit,E.time+wind+.2) else E.time+math.max(u.cooldown,wind+.2)
end

local function report(E,u,label)
    if not u.player or not E.duelReport or E.time<(u.reportAt or 0) then return end
    u.reportAt=E.time+.45
    E.duelReport(u,label)
end

local function resolveBasic(E,u)
    local q=u.intent
    if not q then return end
    local v=q.target
    local interrupted=not u.alive or not u.inDuel or u.noAttack
        or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time
    if not interrupted and E.time+1e-6<q.due then return end
    u.intent=nil
    u.chainTarget=nil
    local melee=u.range<=220
    local d=v.pos-u.pos
    local n=d.Magnitude
    local cone=math.rad(melee and 36 or 12)+math.atan2(2.35,math.max(1,n))
    if interrupted or q.freeAim or not v.inDuel or not visible(E,u,v) or n*scale>u.range+24
        or n*scale<(C.units[u.code].minRange or 0)
        or (n>.1 and q.dir:Dot(d.Unit)<math.cos(cone)) then
        -- Credit only a dash taken during this windup that carried the target out.
        if E.lesson==2 and u.duelSlot==2 and v.duelSlot==1 and q.dodgeFrom
            and not interrupted and visible(E,u,v) and (v.pos-q.dodgeFrom).Magnitude>=3
            and (n*scale>u.range+24 or (n>.1 and q.dir:Dot(d.Unit)<math.cos(cone))) then
            E.lesson=3
        end
        if not interrupted and u.code=="HC08" and E.quillMiss then
            -- An off-target arrow can never acquire a hero during its flight.
            u.strike=(u.strike or 0)+1
            E.quillMiss(u,q)
        end
        u.recover=E.time+.4
        u.missed=true
        report(E,u,interrupted and "INTERRUPTED" or "MISS")
        if u.drill then u.drill.misses+=1 end
        u.nextHit=math.max(u.nextHit,u.recover)
        return
    end
    u.missed=false
    u.recover=E.time+(q.beat==3 and .3 or .2)
    local ready=u.nextHit
    u.facing=q.dir
    u.nextHit=E.time
    u.resolving=q
    E.fxOwner=u
    E.duelSwing(u,v,(1+q.power*u.duelDesign.powerBonus)*(q.beat==3 and 1.15 or 1))
    u.resolving=nil
    u.nextHit=math.max(ready,u.recover)
    if melee then E.fx("melee",u.x,u.y,v.x,v.y,u.t) end
    E.fxOwner=nil
end
-- DuelServer be214075a025e2240c4800433313ea2e9f5146da L404-490
local function act(E,u,v,action,i,aim,human)
    if not u.alive or u.stunUntil>E.time or u.frozenUntil>E.time or u.channelUntil>E.time then return end
    if committed(E,u) or (u.guardUntil or 0)>E.time then return end
    if action=="jump" then
        if u.rootUntil<=E.time and u.pos.Y<=Map.floor(u.pos.X,u.pos.Z,u.pos.Y,E.broken)+.001 and u.vy==0 then u.vy=29 end
        return
    end
    local power,razor=0,nil
    if action=="release" then
        if not u.chargeStart then return end
        local fraction=chargeFraction(u,E.time)
        u.chargeStart=nil
        if u.manualRazor then
            if u.silenceUntil>E.time or u.cds[u.secondarySlot]>E.time then return end
            razor=chargeTier(u,fraction)
            if razor==0 then report(E,u,"HOLD TO 25%") return end
        else
            power=fraction
        end
        action="attack"
    elseif action=="attack" and u.chargeStart then return end
    local seen=visible(E,u,v)
    if human and seen and (action=="attack" or action=="cast") then
        local d=v.pos-u.pos
        local tolerance=math.rad(if u.range<=220 then 28 else 1.6)+math.atan2(2.35,math.max(1,d.Magnitude))
        seen=typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05
            and (d.Magnitude<.1 or aim.Unit:Dot(d.Unit)>=math.cos(tolerance))
    end
    if action=="attack" then
        local dist=(u.pos-v.pos).Magnitude*scale
        if human and (not seen or dist>u.range+24 or dist<(C.units[u.code].minRange or 0))
            and not u.noAttack and E.time+1e-6>=u.nextHit and typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05 then
            local start=u.pos+eye
            local index,point=Map.trace(start,start+aim.Unit*((u.range+24)/scale),E.broken)
            if index then
                u.facing=aim.Unit
                u.nextHit=E.time+u.cooldown
                u.strike=(u.strike or 0)+1
                local hits=(E.coverHits[index] or 0)+(if power>=.99999 then 3 else 1)
                E.coverHits[index]=hits
                E.broken[index]=hits>=3
                E.coverImpact(index,start,point,u.t,u.range<=220,u)
                return
            end
        end
        if seen and not u.noAttack and (razor or E.time+1e-6>=u.nextHit) and dist<=u.range+24 and dist>=(C.units[u.code].minRange or 0) then
            u.facing=if dist>0 then (v.pos-u.pos).Unit else u.facing
            if u.duelSlot then prepare(E,u,v,power,razor) return end
            E.duelSwing(u,v,1+power*(u.duelDesign and u.duelDesign.powerBonus or 0))
            if u.range<=220 then E.fx("melee",u.x,u.y,v.x,v.y,u.t) end
        elseif human and u.code=="HC08" and not u.noAttack and (razor or E.time+1e-6>=u.nextHit)
            and typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05 then
            u.facing=aim.Unit
            prepare(E,u,v,power,razor)
            u.intent.freeAim=true
        elseif human and E.time>=u.nextHit then
            report(E,u,u.noAttack and "DISARMED" or dist>u.range+24 and "OUT OF RANGE" or not seen and "AIM AT RIVAL" or "TOO CLOSE")
        end
    elseif action=="cast" and slot(i) then
        local s=Book[u.abilityCodes[i]]
        if not s or s.target=="passive" then return end
        local target=if s.target=="ally" or s.target=="self" then u else v
        if target==v and not seen then report(E,u,"AIM AT RIVAL") return end
        local count=E.duelEffectCount()
        E.fxOwner=u
        if Spells.cast(E,u,i,target.x,target.y,target) then
            if #E.cues<6 then
                table.insert(E.cues,{source=u.duelSlot,sourceCode=u.code,code=u.abilityCodes[i],slot=i,
                    side=u.t,pos=u.pos,target=target.pos,selfCast=target==u})
            end
            if E.duelEffectCount()==count and target~=u then
                E.fx("burst",u.x,u.y,target.x,target.y,u.t)
            end
            report(E,u,s.name)
        else
            local rank=s.stats and s.stats[u.skills[i]]
            report(E,u,u.cds[i]>E.time and "RECHARGING" or rank and u.mp<(rank.mana or 0) and "LOW MANA"
                or rank and rank.range and (u.pos-target.pos).Magnitude*scale>rank.range and "OUT OF RANGE" or "CAST UNAVAILABLE")
        end
        E.fxOwner=nil
    elseif action=="use" and slot(i) and u.items[i] then
        local code=u.items[i].code
        local ally=code=="I00P" or code=="I00Q" or code=="I00D"
        local target=if ally then u elseif seen then v else nil
        Economy.use(E,u,i,target and target.x,target and target.y,target)
    end
end
return Engine, act, resolveBasic, targetFor
end
-- TeamSwordphin/ShapecastHitbox ac5c0e0a9fe74682b79c93b2e54417181d2ac436 (see LICENSE.md)
local function loadHitbox(game, workspace, task, Vector3, os)
local CFrame = {identity={},new=function() return {} end}
local Color3 = {fromRGB=function() return {} end}
local modules = {Types={},Visualizers={}}
local function require(mod) return assert(mod) end
local function module(name, parent, fn)
    local script = {Name=name, Parent=parent}
    parent[name] = fn(script)
end
module("Settings", modules, function(script)
-- Settings 09d38bbe07ed807e058f8ea9368f232ac6b35883 L1-end
return {
	-- The tag or name of the object to find.
	Tag = "DmgPoint",

	Minimum_Stationary_Length = 1,

	-- Reveal if the debug lines should be visible or not.
	Debug_Visible = false,
	Debug_Instance_Raycast_Destroy_Time = 1,
	Debug_Instance_Spherecast_Destroy_Time = 0.1,
	Debug_Instance_Blockcast_Destroy_Time = 0.1,

	Debug_Instance_Transparency = 0.3,
	Debug_Instance_Color = Color3.fromRGB(255, 0, 0),
	Debug_Instance_Hit_Color = Color3.fromRGB(0, 255, 0),
	Debug_Instance_Raycast_Width = 10, --- Only applies to Raycast lines
	Debug_Instance_Derender_Location = CFrame.new(0, math.huge, 0),
}

end)
local children = {Parent=modules}
module("Attachment", children, function(script)
-- Solvers/Attachment 8c56b92ef89b01b62f9e4bf0c6be52c0d94103cf L1-end
--!strict
--!native
--!optimize 2

local Settings = require(script.Parent.Parent.Settings)
local Types = require(script.Parent.Parent.Types)

local Solver = {}

function Solver:ToPosition(segment: Types.Segment): Vector3
	return segment.Position or segment.Instance.WorldPosition
end

function Solver:ToDirection(segment: Types.Segment): Vector3
	local direction: Vector3 = segment.Instance.WorldPosition - Solver:ToPosition(segment)

	if direction.Magnitude == 0 then
		direction = segment.LastDirection.Unit * Settings.Minimum_Stationary_Length
	end

	return direction
end

function Solver:ToVisual(segment: Types.Segment): CFrame
	return CFrame.lookAt(Solver:ToPosition(segment), segment.Instance.WorldPosition)
end

return Solver

end)
module("Spherecast", children, function(script)
-- Solvers/Spherecast e2a39feb507eb4dc7d9197cb03eef4c91b09880d L1-end
--!strict
--!native
--!optimize 2

local Types = require(script.Parent.Parent.Types)
local Solver = { Solvers = {} }

function Solver:Cast(segment: Types.Segment, raycastParams: RaycastParams?): RaycastResult?
	local solver = Solver.Solvers[segment.Instance.ClassName]
	local direction: Vector3 = solver:ToDirection(segment)
	local position: Vector3 = solver:ToPosition(segment)
	local result: RaycastResult = workspace:Spherecast(position, segment.CastData.Radius, direction, raycastParams)

	return result, direction
end

return Solver

end)
function children:GetChildren()
    self.Attachment.Name = "Attachment"
    self.Spherecast.Name = "Spherecast"
    return {self.Attachment, self.Spherecast}
end
modules.Solvers = (function(script)
-- Solvers/init c2e68eac689f6cb71d94d150f46630f714e55d69 L1-end
local Solvers = {}

for _, solver in script:GetChildren() do
	local load = require(solver)
	load.Solvers = Solvers
	Solvers[solver.Name] = load
end

return Solvers

end)(children)
module("Hitbox", modules, function(script)
-- Hitbox dedc8dc8cffc85799752ad903adae7e9521a7cf5 L1-end
--!strict
--!native
--!optimize 2

local RunService = game:GetService("RunService")

local Settings = require(script.Parent.Settings)
local Types = require(script.Parent.Types)
local Solvers = require(script.Parent.Solvers)
local Visualizer = require(script.Parent.Visualizers)

function CreateHitbox(instance: Instance?, raycastParams: RaycastParams?): Types.Hitbox
	local hitbox = {
		Instance = instance,
		RaycastParams = raycastParams or RaycastParams.new(),
		CastData = { CastType = "Raycast", Size = Vector3.zero, CFrame = CFrame.identity, Radius = 0 },
		Active = false,
		Resolution = 60,
		Callbacks = {},
		Attributes = {},
		FilterPartsHit = false,
	}

	local filterList: { [Instance]: boolean } = {}
	local callbacksStart: { Types.StartCallback } = {}
	local callbacksUpdate: { Types.UpdateCallback } = {}
	local callbacksHits: { Types.HitCallback } = {}
	local callbacksStopped: { Types.StopCallback } = {}
	local callbacksDestroying: { Types.DestroyingCallback } = {}

	local activeTimer: number = 0
	local lastClock: number = 0

	local postSimulation: RBXScriptConnection
	local segments: { [Instance]: Types.Segment } = {}

	local function ReturnHitboxAfterCallbackInsertion(
		list: {
			Types.HitCallback
			| Types.StartCallback
			| Types.UpdateCallback
			| Types.StopCallback
			| Types.DestroyingCallback
		},
		callback: Types.HitCallback | Types.StartCallback | Types.UpdateCallback | Types.StopCallback | Types.DestroyingCallback
	): Types.Hitbox
		table.insert(list, callback)
		return hitbox
	end

	function hitbox:GetAllSegments(): { [Instance]: Types.Segment }
		return segments
	end

	function hitbox:GetSegment(instance: Instance): Types.Segment
		return segments[instance]
	end

	function hitbox:SetResolution(resolution: number): Types.Hitbox
		hitbox.Resolution = resolution
		return hitbox
	end

	function hitbox:SetCastData(castData: Types.CastData): Types.Hitbox
		hitbox.CastData = {
			CastType = castData.CastType or "Raycast",
			Size = castData.Size or Vector3.zero,
			CFrame = castData.CFrame or CFrame.identity,
			Radius = castData.Radius or 0,
		}

		for _, segment in hitbox:GetAllSegments() do
			segment.CastData = {
				CastType = segment.Instance:GetAttribute("CastType") or hitbox.CastData.CastType,
				Size = segment.Instance:GetAttribute("CastSize") or hitbox.CastData.Size,
				CFrame = segment.Instance:GetAttribute("CastCFrame") or hitbox.CastData.CFrame,
				Radius = segment.Instance:GetAttribute("CastRadius") or hitbox.CastData.Radius,
			}
		end

		return hitbox
	end

	function hitbox:OnDestroying(callback: Types.DestroyingCallback): Types.Hitbox
		return ReturnHitboxAfterCallbackInsertion(callbacksDestroying, callback)
	end

	function hitbox:BeforeStart(callback: Types.StartCallback): Types.Hitbox
		return ReturnHitboxAfterCallbackInsertion(callbacksStart, callback)
	end

	function hitbox:OnUpdate(callback: Types.UpdateCallback): Types.Hitbox
		return ReturnHitboxAfterCallbackInsertion(callbacksUpdate, callback)
	end

	function hitbox:OnHit(callback: Types.HitCallback): Types.Hitbox
		return ReturnHitboxAfterCallbackInsertion(callbacksHits, callback)
	end

	function hitbox:OnStopped(callback: Types.StopCallback): Types.Hitbox
		return ReturnHitboxAfterCallbackInsertion(callbacksStopped, callback)
	end

	function hitbox:RemoveSegment(descendant: any): Types.Hitbox
		if segments[descendant] then
			segments[descendant] = nil
		end

		return hitbox
	end

	function hitbox:AddSegment(descendant: any): Types.Segment
		local segment = {}

		if descendant:HasTag(Settings.Tag) or descendant.Name == Settings.Tag then
			local solver = Solvers[descendant.ClassName]

			if not solver then
				error(
					`{descendant:GetFullName()}'s class type {descendant.ClassName} is not supported by ShapecastHitbox`
				)
			end

			segment.Distance = 0
			segment.Instance = descendant
			segment.Position = solver:ToPosition(segment)
			segment.LastDirection = -Vector3.one
			segment.CastData = {
				CastType = segment.Instance:GetAttribute("CastType") or hitbox.CastData.CastType,
				Size = segment.Instance:GetAttribute("CastSize") or hitbox.CastData.Size,
				CFrame = segment.Instance:GetAttribute("CastCFrame") or hitbox.CastData.CFrame,
				Radius = segment.Instance:GetAttribute("CastRadius") or hitbox.CastData.Radius,
			}

			function segment:_update()
				if segment.Instance.Parent == nil then
					segments[descendant] = nil
					return
				end

				local castType: Types.CastData = segment.CastData.CastType
				local result, dir: Vector3 = Solvers[castType]:Cast(segment, hitbox.RaycastParams)
				local magnitude: number = dir.Magnitude

				if result then
					hitbox.RaycastResult = result

					if hitbox.FilterPartsHit then
						local currentFilter = hitbox.RaycastParams.FilterDescendantsInstances
						table.insert(currentFilter, result.Instance)

						filterList[result.Instance] = true
						hitbox.RaycastParams.FilterDescendantsInstances = currentFilter
					end

					for _, callback in callbacksHits do
						task.defer(callback, result, segment)
					end
				end

				if Settings.Debug_Visible then
					local adornment: Types.AdornmentData? = Visualizer[castType]:GetAdornment()

					if adornment then
						Visualizer[castType]:ToRender(adornment, segment, solver:ToVisual(segment), magnitude, result)
						task.delay(
							Settings[`Debug_Instance_{castType}_Destroy_Time`],
							Visualizer[castType].ReturnAdornment,
							Visualizer[castType],
							adornment
						)
					end
				end

				if magnitude > 0 then
					segment.LastDirection = dir
					segment.Distance += magnitude
				end

				segment.Position = segment.Instance.WorldPosition
			end

			segments[descendant] = segment
		end

		return segment
	end

	function hitbox:Reconcile(): Types.Hitbox
		assert(hitbox.Instance ~= nil, "No instance tied to this hitbox! Please set with Hitbox.Instance!")
		table.clear(segments)

		for _, descendant: any in hitbox.Instance:GetDescendants() do
			hitbox:AddSegment(descendant)
		end

		return hitbox
	end

	function hitbox:HitStart(timer: number?, overrideParams: RaycastParams?): Types.Hitbox
		for _, segment in hitbox:GetAllSegments() do
			segment.Position = nil -- Reset its state
			segment.Position = Solvers[segment.Instance.ClassName]:ToPosition(segment)
			segment.Distance = 0
		end

		for _, callback in callbacksStart do
			callback()
		end

		hitbox.RaycastResult = nil
		hitbox.RaycastParams = overrideParams or hitbox.RaycastParams
		hitbox.Active = true

		lastClock = os.clock()
		activeTimer = timer or math.huge

		return hitbox
	end

	function hitbox:HitStop(): Types.Hitbox
		if hitbox.Active then
			activeTimer = 0
			hitbox.Active = false

			for _, callback in callbacksStopped do
				callback(function()
					table.clear(callbacksStart)
					table.clear(callbacksUpdate)
					table.clear(callbacksHits)
					table.clear(callbacksStopped)
				end)
			end

			if hitbox.FilterPartsHit then
				local currentFilter = hitbox.RaycastParams.FilterDescendantsInstances

				for instance in filterList do
					local index = table.find(currentFilter, instance)

					if index then
						table.remove(currentFilter, index)
					end
				end

				table.clear(filterList)
				hitbox.RaycastParams.FilterDescendantsInstances = currentFilter
			end
		end

		return hitbox
	end

	function hitbox:Destroy()
		postSimulation:Disconnect()
		hitbox:HitStop()

		for _, callback in callbacksDestroying do
			task.spawn(callback)
		end

		table.clear(hitbox)
		table.clear(callbacksStart)
		table.clear(callbacksUpdate)
		table.clear(callbacksHits)
		table.clear(callbacksStopped)
		table.clear(callbacksDestroying)
	end

	local function Init()
		postSimulation = RunService.PostSimulation:Connect(function()
			if activeTimer > 0 then
				local currentClock: number = os.clock()
				local delta: number = currentClock - lastClock

				if delta >= (1 / hitbox.Resolution) then
					lastClock = currentClock

					for _, callback in callbacksUpdate do
						callback(delta)
					end

					for _, segment in hitbox:GetAllSegments() do
						task.defer(segment._update, segment)
					end
				end

				activeTimer -= delta
			end

			if activeTimer <= 0 then
				hitbox:HitStop()
			end
		end)

		hitbox:Reconcile()
	end

	Init()
	return hitbox
end

return CreateHitbox

end)
return (function(script)
-- src/init.luau efb2acc41616520bedfd65416fc45fca4df903ad L1-end
--!strict
--!native
--!optimize 2

-- ShapecastHitbox
-- Phin
-- August 2024

--[=[
	Documentation of the hitbox can be found inside at ShapecastHitbox/Types.luau.
	This module is still relatively new and experimental, use at your own risk for 
	production-level projects.
]=]

local Types = require(script.Types)

export type Segment = Types.Segment
export type CastData = Types.CastData
export type Hitbox = Types.Hitbox
export type UpdateCallback = Types.UpdateCallback
export type HitCallback = Types.HitCallback
export type StopCallback = Types.StopCallback
export type AdornmentData = Types.AdornmentData
export type SphereAdornmentData = Types.SphereAdornmentData
export type BoxAdornmentData = Types.BoxAdornmentData

local ActiveHitboxes = {}

local function NewHitbox(...): Hitbox
	local hitbox = require(script.Hitbox)(...)
	local instance = select(1, ...)

	if not ActiveHitboxes[instance] then
		ActiveHitboxes[instance] = {}
	end

	table.insert(ActiveHitboxes[instance], hitbox)

	hitbox:OnDestroying(function()
		if not ActiveHitboxes[instance] then
			return
		end

		local totalHitboxes: number = #ActiveHitboxes[instance]

		for i = totalHitboxes, 1, -1 do
			if ActiveHitboxes[instance][i] == hitbox then
				table.remove(ActiveHitboxes[instance], i)

				if totalHitboxes == 1 then
					ActiveHitboxes[instance] = nil
				end
			end
		end
	end)

	return hitbox
end

local ShapecastHitbox = {
	new = NewHitbox,
	Settings = require(script.Settings),
	CastTypes = {
		Raycast = "Raycast",
		Blockcast = "Blockcast",
		Spherecast = "Spherecast",
	},
}

function ShapecastHitbox:GetHitboxesFromInstance(instance: Instance): { Hitbox }
	return ActiveHitboxes[instance] or {}
end

function ShapecastHitbox:GetActiveInstances(): { [Instance]: { Hitbox } }
	return ActiveHitboxes
end

return ShapecastHitbox

end)(modules)
end
return {baseline=loadBaseline, hitbox=loadHitbox}

