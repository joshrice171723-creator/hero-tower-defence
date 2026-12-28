-- Local, server-owned duels. Reserve heroes retain health, mana and cooldowns.
local S=game:GetService("ReplicatedStorage").Shared
local Studio=game:GetService("RunService"):IsStudio()
local Drops=require(script.Parent.DuelDrops)
local C=require(S.Catalog)
local Tiers=require(S.HeroTiers)
local Access=require(script.Parent.HeroAccess)
local Book=require(S.SpellBook)
local Rules=require(S.ShopRules)
local Map=require(S.DuelMap)
local Engine=require(script.Parent.Engine)
local Spells=require(script.Parent.Spells)
local Economy=require(script.Parent.Economy)

local V=Vector3.new
-- Keep all four map corners in neutral Layout.zone for spell and damage checks.
local scale,origin=12,1400
local eye=V(0,2.4,0)
-- Individual tuning is copied once per design. Catalog and lane combat remain unchanged.
local duelDesigns={}
for _,list in C.heroes do
    for _,code in list do
        local d=table.clone(C.units[code])
        d.pace=(C.units.efon.speed/16)*scale/math.max(1,d.speed or 300)
        d.chargeTime=1.05
        d.powerBonus=if d.range and d.range>220 then .75 else 1.1
        duelDesigns[code]=d
    end
end
local shop,vendors={},{}
for id,d in C.units do
    for _,code in d.shop or {} do
        local item=C.items[code]
        if item and not vendors[code] then
            vendors[code]=id
            table.insert(shop,{code=code,name=item.name,cost=item.cost,vendor=d.name})
        end
    end
end
table.sort(shop,function(a,b)
    if a.vendor==b.vendor then return a.name<b.name end
    return a.vendor<b.vendor
end)

local function allowed(p,code)
    return Tiers.team[code] and (if p then Access.allowed(p.UserId,code,Tiers.team[code],false) else Tiers.byCode[code]=="Free")
end

local function team(p,side,faction)
    faction=faction or side
    local t={faction=faction,p=p,userId=p and p.UserId,side=side,name=p and p.DisplayName or "Practice rival",gold=5000,
        heroes={},bag={},active=1,ready=false,options={},dir=V(0,0,0),expires=0}
    for _,code in C.heroes[faction] do
        table.insert(t.options,{code=code,name=C.units[code].name,tier=Tiers.byCode[code],locked=not allowed(p,code)})
    end
    return t
end

local CombatMath=require(S.CombatMath)
-- Bind a learned spell, never a client-selected power or fabricated skill.
-- Heroes without a suitable direct attack keep their charged basic.
local secondaryByHero={
    HC10="AOsh", HC24="AOw2", HC30="AOcl", HC23="AHtb", HC06="AOw2",
    EC14="AEmb", Edem="AOs2", EC11="AUfn", EC29="AHtb", EC34="AEer",
    HC33="AUfn", Emoo="AOs2", EC01="AOcl", H00S="AHhb", O009="ANfb",
    UC07="AUfn", UC28="ANfb", OC35="AHtc", OC26="AUcs", HC22="ANfb",
    OC32="AUcs", Ulic="AUfn", OC04="AOcl", EC36="AHtc", O00C="AHtc",
    U005="AUin", U006="AUdd", U008="AUfn", OC27="AOw2", O00A="AEer",
    EC02="AHtc", Hmkg="AOws", E00B="AHtc", H00R="AEmb", UC31="AHtb",
    OC25="AHtb", UC13="AHtb", UC09="AUcs", UC00="AOw2", Udre="AUcs",
    E00C="ANfd", Otch="AOsh", OC03="AHtb",
    HC08="AOcr", E00D="AOcr", O00D="AOcr",
}
local function bindSecondary(u)
    local code=secondaryByHero[u.code]
    local i=code and table.find(u.abilityCodes,code)
    if not i or not Book[code] or (u.skills[i] or 0)<1 then return end
    if code=="AOcr" and not u.player then return end
    u.secondarySlot=i
    if code=="AOcr" then
        u.manualRazor=Book[code].stats[u.skills[i]]
    end
end

local function chargeFraction(u,now)
    if not u.chargeStart then return nil end
    return math.clamp((now-u.chargeStart)/(u.manualRazor and 2 or u.duelDesign.chargeTime),0,1)
end

local function chargeTier(u,fraction)
    return math.min(u.manualRazor.b,math.floor(fraction*4+1e-6))
end

local function draftStats(u)
    local lo,hi=CombatMath.damageBounds(C.units[u.code],u.damage)
    -- Opening tap only. prepare() budgets .3s windup and .2s recovery.
    local interval=math.max(.5,u.cooldown)
    local ranks=u.ranks or {}
    local rank=math.max(ranks.AOcr or 0,u.formCode=="E002" and 3 or 0)
    local crit=if rank>0 then Book.AOcr.stats[rank] elseif (ranks.ACct or 0)>0 then Book.ACct.stats[1] else nil
    return {
        health=u.maxHp,mana=u.maxMp,str=u.str,agi=u.agi,int=u.int,armor=u.armor,
        low=lo,high=hi,rate=1/interval,dps=(lo+hi)/2/interval,
        chance=if u.manualRazor then 0 else crit and crit.a or 0,multiplier=crit and crit.b,
        speed=u.speed*u.duelDesign.pace/scale,
        drain=u.bonus and u.bonus.leech and not (u.buff and u.buff.vamp) and .2*u.damage or 0,
        regen=u.regen,manaRegen=u.manaRegen,
    }
end

local function hero(E,t,code)
    local u=E.spawn(code,t.side,0,0)
    u.player=t.p
    u.duelDesign=duelDesigns[code]
    Economy.spawned(E,u)
    u.level,u.skillPoints=10,100
    for i in u.abilityCodes do
        while Spells.learn(E,u,i) do end
    end
    u.skillPoints=0
    bindSecondary(u)
    E.recalc(u)
    u.hp,u.mp=u.maxHp,u.maxMp
    u.pos=Map.spawn(t.side)
    u.tomeCost=0
    u.duelBooks={}
    if u.damage then u.duelBase=draftStats(u) end
    return u
end

local function pick(m,t,code)
    if type(code)~="string" or Tiers.team[code]~=t.faction or not allowed(t.p,code) then return end
    for i,u in t.heroes do
        if u.code==code then
            -- Stashed gear belongs to the team. Refund only what leaves the draft.
            t.gold+=u.tomeCost
            for _,item in u.items do t.gold+=C.items[item.code].cost end
            table.remove(t.heroes,i)
            m.E.remove(u)
            table.remove(m.E.heroes,table.find(m.E.heroes,u))
            return
        end
    end
    if #t.heroes<3 then table.insert(t.heroes,hero(m.E,t,code)) end
end

local function slot(i)
    return type(i)=="number" and i>=1 and i<=6 and i%1==0
end

local function replaceHero(m,t,index,code)
    if m.phase~="draft" or t.ready or not t.p or not slot(index) or index>3 or index>#t.heroes+1 then return end
    if type(code)~="string" or Tiers.team[code]~=t.faction or not allowed(t.p,code) then return end
    for _,u in t.heroes do if u.code==code then return end end
    local old=t.heroes[index]
    local u=hero(m.E,t,code)
    if old then
        -- The slot keeps paid upgrades and their preset history. No sale or refund.
        u.items,u.itemTimers,u.itemCds=old.items,old.itemTimers,old.itemCds
        u.tomes,u.duelBooks,u.tomeCost=old.tomes,old.duelBooks,old.tomeCost
        old.items,old.itemTimers,old.itemCds={},{},{}
        old.tomes,old.duelBooks,old.tomeCost={},{},0
        Economy.gear(m.E,u)
        u.hp,u.mp=u.maxHp,u.maxMp
        m.E.remove(old)
        local at=table.find(m.E.heroes,old)
        if at then table.remove(m.E.heroes,at) end
    end
    t.heroes[index]=u
end

local function purchase(m,t,index,code,sell)
    if not sell and type(index)=="table" then
        local request=index
        index=request.slot
        if not slot(index) or not t.heroes[index] or t.heroes[index].code~=request.hero
            or request.gold~=t.gold or request.revision~=(t.revision or 0) then return false end
    end
    if not slot(index) then return end
    local u,E=t.heroes[index],m.E
    if not u then return end
    u.gold=t.gold
    if sell then
        if not slot(code) then return end
        Economy.sell(E,u,code)
    else
        if code=="tgxp" or type(code)~="string" or not vendors[code] then return end
        local stall=m.stalls[vendors[code]]
        stall.stockTimers=nil
        if not Economy.buy(E,u,code,stall.uid) then return false end
        if Rules.tomes[code] then
            table.insert(u.duelBooks,code)
            u.tomeCost+=t.gold-u.gold
        end
    end
    t.gold=u.gold
    t.revision=(t.revision or 0)+1
    u.hp,u.mp=u.maxHp,u.maxMp
    return true
end

local function detach(u,i)
    local item=u.items[i]
    item.readyAt=math.max(item.readyAt or 0,u.itemTimers[item.code] or 0)
    u.items[i],u.itemCds[i]=nil,0
    return item
end

local function transfer(m,t,action,index,i)
    if not slot(index) then return end
    local u=t.heroes[index]
    if not u or not u.alive or u.hp<=0 or u.revivePos then return end
    if m.phase=="fight" and (index~=t.active or not u.inDuel
        or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>m.E.time) then return end
    if action=="stash" then
        if not slot(i) or not u.items[i] then return end
        table.insert(t.bag,detach(u,i))
    else
        if type(i)~="number" or i%1~=0 or i<1 or i>#t.bag then return end
        local dest
        for j=1,6 do if not u.items[j] then dest=j break end end
        if not dest then return end
        local item=table.remove(t.bag,i)
        u.items[dest]=item
        local timer=math.max(item.readyAt or 0,u.itemTimers[item.code] or 0)
        u.itemTimers[item.code]=timer
        for j,it in u.items do if it.code==item.code then u.itemCds[j]=timer end end
    end
    -- gear clamps current health and mana. Only draft heroes start full.
    Economy.gear(m.E,u)
    if m.phase=="draft" then u.hp,u.mp=u.maxHp,u.maxMp end
end

local function dropGear(m,u)
    for i=1,6 do
        if not u.items[i] then continue end
        local item=detach(u,i)
        m.nextLoot+=1
        m.lootItems[m.nextLoot]=item
        table.insert(m.loot,{id=m.nextLoot,pos=Map.ground(u.pos,m.E.broken),name=C.items[item.code].name})
    end
    Economy.gear(m.E,u)
end

local function collect(m,t,u,id)
    if type(id)~="number" or id%1~=0 or not m.lootItems[id] then return end
    if not u.alive or u.hp<=0 or u.revivePos or not u.inDuel
        or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>m.E.time then return end
    for i,entry in m.loot do
        if entry.id~=id then continue end
        local delta=entry.pos-u.pos
        if delta.Magnitude>6 then return end
        table.insert(t.bag,m.lootItems[id])
        m.lootItems[id]=nil
        table.remove(m.loot,i)
        return
    end
end

local function initDraft(m)
    local E=Engine.new({},"Warmup")
    m.E,m.stalls=E,{}
    -- All item shops are present in the draft. Ignore lane stock delays.
    E.time=3600
    for _,id in vendors do
        if not m.stalls[id] then m.stalls[id]=E.spawn(id,0,0,0) end
    end
end
local function fill(m,t)
    for _,code in Tiers.groups[t.faction].Free do
        if #t.heroes==3 then break end
        local found=false
        for _,u in t.heroes do if u.code==code then found=true end end
        if not found then pick(m,t,code) end
    end
    t.ready=true
end
local reserved={}
local function draft(m)
    if m.ranked then
        for _,t in m.teams do reserved[t.userId]=true end
    end
    if m.series then m.wins={0,0} m.round=1 end
    m.phase,m.time="draft",60
    initDraft(m)
    for i=1,m.size*2 do
        local t=m.teams[i]
        if not t then
            t=team(nil,2-i%2)
            t.slot=i
            t.name="Rival "..i
            m.teams[i]=t
            fill(m,t)
            for j in t.heroes do
                for _,item in {"rhth","I002","I001"} do purchase(m,t,j,item) end
            end
        end
    end
end
local function spawnAt(m,t)
    return Map.spawn(if m.round==2 then 3-t.side else t.side)+V(0,0,(math.ceil(t.slot/2)-(m.size+1)/2)*8)
end

local function place(u,pos)
    u.pos=pos
    u.x,u.y=pos.X*scale,origin+pos.Z*scale
end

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

local function defend(m,t,u,dir)
    local now=m.E.time
    if committed(m.E,u) or now<(t.guardAt or 0) or (u.dashSteps or 0)>0
        or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>now or dir.Magnitude<.05 then return end
    t.guardAt=now+3.5
    u.guardUntil,u.guardDir,u.guardFlash,u.chargeStart=now+.55,dir.Unit,false,nil
    if #m.fx<40 then table.insert(m.fx,{kind="guard",source=t.slot,pos=u.pos,dir=u.guardDir}) end
end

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

local function move(E,u,dir)
    if not u.alive then return end
    local speed=if u.stunUntil>E.time or u.rootUntil>E.time or u.frozenUntil>E.time or u.channelUntil>E.time then 0 else u.speed
    if u.duelDesign then
        speed*=u.duelDesign.pace
        if u.chargeStart then
            speed*=.72
            if E.time-u.chargeStart>6 or u.stunUntil>E.time or u.frozenUntil>E.time then u.chargeStart=nil end
        end
    end
    if u.slowUntil>E.time then speed*=math.clamp(1-u.slow,0,1) end
    if u.intent then u.facing=u.intent.dir elseif dir.Magnitude>.01 then u.facing=dir.Unit end
    local pos=u.pos
    local desired=V(u.x/scale,pos.Y,(u.y-origin)/scale)+dir*(speed*.1/scale)
    if (u.dashSteps or 0)>0 then
        if speed>0 then desired=pos+u.dash end
        u.dashSteps-=1
    end
    local floor=Map.floor(pos.X,pos.Z,pos.Y,E.broken)
    local y=math.max(floor,pos.Y+.1*u.vy-.35)
    local nextPos=Map.move(pos,V(desired.X,y,desired.Z),E.broken)
    if u.dash then
        E.dashFX(u,pos,nextPos)
        if u.dashSteps==0 then u.dash=nil end
    end
    local ground=Map.floor(nextPos.X,nextPos.Z,math.max(pos.Y,y),E.broken)
    u.vy=if y<=ground then 0 else u.vy-7
    place(u,V(nextPos.X,math.max(y,ground),nextPos.Z))
end

local function spar(m,t,u,v)
    local E=m.E
    local now=E.time
    local d=v.pos-u.pos
    local flat=V(d.X,0,d.Z)
    local n=flat.Magnitude
    local forward=if n>.01 then flat.Unit else V(1,0,0)
    local side=V(-forward.Z,0,forward.X)*(math.floor(now/1.6+t.slot)%2==0 and 1 or -1)
    local reach=(u.range+24)/scale
    local melee=u.range<=220
    if not visible(E,u,v) then
        if not committed(E,u) then act(E,u,v,"jump") end
        return (forward+side*.6).Unit
    end
    if E.lesson then
        if E.lesson==1 or u.intent then return V(0,0,0) end
        if n>math.min(7,reach*.78) then return forward end
        if E.lesson<=4 and not u.intent and now>=(t.lessonAt or 0)
            and now>=(v.returnUntil or 0) then
            act(E,u,v,"attack")
            if u.intent then
                u.intent.due=now+.7
                t.lessonAt=now+(E.lesson==2 and 2.8 or 3.8)
            end
        end
        return V(0,0,0)
    end
    local gentle=m.difficulty=="Calm"
    local veteran=m.difficulty=="Expert"
    local threat=v.intent
    local free=not committed(E,u) and (u.guardUntil or 0)<=now and (u.dashSteps or 0)==0
        and math.max(u.stunUntil,u.frozenUntil,u.channelUntil)<=now
    if free and threat and threat.target==u and threat~=t.read and now-threat.start>=(gentle and .299 or veteran and .099 or m.practice and m.difficulty=="Duelist" and .199 or .099)
        and now<threat.due-1e-6 then
        t.read=threat
        t.responses=(t.responses or 0)+1
        if (t.responses%3==1 or veteran and now<(t.dashAt or 0)) and now>=(t.guardAt or 0) then
            defend(m,t,u,forward)
        elseif not gentle and (t.responses%3==2 or veteran) and now>=(t.dashAt or 0) and u.rootUntil<=now then
            local evade=if v.range<=220 then (side-forward).Unit else side
            if (Map.move(u.pos,u.pos+evade*8,E.broken)-u.pos).Magnitude>5 then
                t.dashAt=now+3 u.dash=evade*4 u.dashSteps=2
            end
        end
    end
    local punish=(v.recover or 0)>now and v.missed or (u.returnUntil or 0)>now
    if n>reach*1.25 then t.engageAt=nil end
    if n<=reach and not t.engageAt then t.engageAt=now+(gentle and 1.2 or veteran and .28 or .45) end
    if free and (not gentle or now>=(t.restUntil or 0)) and (punish or now>=(t.engageAt or math.huge)) and (u.guardUntil or 0)<=now and (u.dashSteps or 0)==0 then
        if punish or (not threat and now>=t.nextCast and n<=reach) then
            if punish then act(E,u,v,"attack") end
            if not u.intent and now>=t.nextCast then
                t.nextCast=now+(gentle and 3 or veteran and 1.1 or 1.45)
                t.skill=t.skill%math.max(1,#u.abilityCodes)+1
                act(E,u,v,"cast",t.skill)
            end
        end
        if not u.intent and not (threat and threat.target==u and now-threat.start<.099) then
            act(E,u,v,"attack")
        end
    end
    if gentle and u.intent then t.restUntil=now+1.65 end
    if n>reach*.82 or punish and n>reach*.6 then return forward end
    if not melee and n<reach*.46 then return (side*.5-forward).Unit end
    if u.intent or (u.guardUntil or 0)>now then return V(0,0,0) end
    return side*(gentle and .16 or veteran and .83 or melee and .42 or .68)
end

local function tick(m)
    local E=m.E
    Economy.step(E,.1)
    local previous={E.contestants[1].pos,E.contestants[2].pos}
    for side,t in m.teams do
        local u=E.contestants[t.slot]
        local v=targetFor(E,u)
        if not u.alive and u.revivePos and u.respawnAt<=E.time then
            u.alive,u.revivePos,u.respawnAt=true,nil,0
            u.hp,u.mp=u.maxHp,u.maxMp
            E.fx("heal",u.x,u.y,nil,nil,u.t)
        end
        if not u.alive then continue end
        if u.frozenUntil<=E.time then
            E.heal(u,u.regen*.1)
            u.mp=math.min(u.maxMp,u.mp+u.manaRegen*.1)
        end
        local dir=if t.expires>=E.time then t.dir else V(0,0,0)
        if not t.p and v.alive then
            dir=spar(m,t,u,v)
        end
        move(E,u,dir)
        if E.lesson==1 and t.slot==1 and dir.Magnitude>.1 and (u.pos-E.startPoint).Magnitude>=3 then
            E.lesson=2
        end
    end
    -- Sweep relative travel so opposing dashes cannot tunnel between ticks.
    local a,b=E.contestants[1],E.contestants[2]
    if a.alive and b.alive and math.abs(a.pos.Y-b.pos.Y)<5 then
        local delta=previous[1]-previous[2]
        local initial=V(delta.X,0,delta.Z)
        local gap=a.pos-b.pos
        local flat=V(gap.X,0,gap.Z)
        local travel=flat-initial
        local closest=initial+travel*math.clamp(-initial:Dot(travel)/math.max(.0001,travel:Dot(travel)),0,1)
        if closest.Magnitude<4.4 and (flat.Magnitude<4.4 or initial:Dot(flat)<0) then
            local axis=initial.Magnitude>.01 and initial.Unit or V(1,0,0)
            local missing=4.4-flat:Dot(axis)
            if missing>0 then
                local first=Map.move(a.pos,a.pos+axis*(missing*.5),E.broken)
                local second=Map.move(b.pos,b.pos-axis*(4.4-(first-b.pos):Dot(axis)),E.broken)
                first=Map.move(first,first+axis*math.max(0,4.4-(first-second):Dot(axis)),E.broken)
                if (first-second):Dot(axis)<4.39 and initial.Magnitude>=4.39 then
                    first,second=previous[1],previous[2]
                end
                place(a,first)
                place(b,second)
            end
        end
    end
    for _,u in E.contestants do resolveBasic(E,u) end
    -- Spell companions can attack, but no lane units or recruitment are active.
    for _,pet in E.units do
        if not pet.summoner or not pet.alive or not pet.inDuel or pet.damage<=0 then continue end
        if not pet.pos then
            for _,owner in E.contestants do
                if owner.uid==pet.summoner then pet.pos=owner.pos pet.vy=0 break end
            end
            if not pet.pos then continue end
        end
        local v=targetFor(E,pet)
        if not v then continue end

        local delta=v.pos-pet.pos
        if delta.Magnitude*scale>pet.range+24 and not pet.building then
            move(E,pet,delta.Unit)
        else
            act(E,pet,v,"attack")
        end
    end
end
-- Keep draft data off the fight engine until the life is actually used.
local function reserve(u)
    local design=duelDesigns[u.code]
    return {reserve=true,code=u.code,name=u.name,range=u.range,level=u.level,duelDesign=design,
        hp=u.maxHp,maxHp=u.maxHp,mp=u.maxMp,maxMp=u.maxMp,tomes=u.tomes,items=u.items,
        itemCds={},skills={},abilityCodes={},angle=0,nextHit=0,alive=false,inDuel=false}
end

local function activate(m,t,index,pos)
    local E=m.E
    local old=E.contestants[t.slot]
    if old then
        old.inDuel,old.alive,old.respawnAt=false,false,0
        old.intent,old.chainTarget=nil,nil
        old.channelUntil=0 old.chargeStart=nil old.dash=nil old.dashSteps=0
        for _,v in E.units do if v.summoner==old.uid then E.remove(v) end end
    end
    local u=t.heroes[index]
    if u.reserve then
        local data=u
        u=hero(E,t,data.code)
        u.tomes,u.items=data.tomes,data.items
        Economy.gear(E,u)
        u.hp,u.mp=u.maxHp,u.maxMp
        t.heroes[index]=u
    end
    u.duelSlot=t.slot
    u.drill=t.drill
    t.active=index
    E.contestants[t.slot]=u
    u.alive,u.inDuel,u.vy=true,true,0
    u.chargeStart=nil
    local opponent=E.contestants[3-t.slot]
    if (not old or old.hp<=0) and opponent and opponent.alive and (opponent.pos-pos).Magnitude<5 then
        pos=Map.move(pos,pos+V(0,0,if opponent.pos.Z>=pos.Z then -6 else 6),E.broken)
    end
    place(u,pos)
    u.facing=V((t.side==1 and 1 or -1)*(m.round==2 and -1 or 1),0,0)
    if old then u.frozenUntil=math.max(u.frozenUntil,E.time+.6) end
    E.fx("blink",u.x,u.y,nil,nil,t.side)
end

-- Snapshot only the approved draft payload. Never carry engine actors or timers forward.
local function copyItems(items)
    local out={}
    for i,item in items do out[i]=table.clone(item) end
    return out
end
local serial=0
local function fight(m)
    if m.series then
        if not m.builds then
            m.builds={}
            for i,t in m.teams do
                local build={heroes={},gold=t.gold,bag=copyItems(t.bag)}
                for j,u in t.heroes do
                    build.heroes[j]={name=u.name,range=u.range,level=u.level,maxHp=u.maxHp,maxMp=u.maxMp,code=u.code,tomes=table.clone(u.tomes or {}),items=copyItems(u.items)}
                end
                m.builds[i]=build
            end
        else
            for i,t in m.teams do
                local fresh=team(t.p,t.side,t.faction)
                local build=m.builds[i]
                fresh.slot,fresh.ready,fresh.gold,fresh.bag=i,true,build.gold,copyItems(build.bag)
                for j,u in build.heroes do
                    fresh.heroes[j]={name=u.name,range=u.range,level=u.level,maxHp=u.maxHp,maxMp=u.maxMp,code=u.code,tomes=table.clone(u.tomes),items=copyItems(u.items)}
                end
                m.teams[i]=fresh
            end
        end
    end
    if m.series or m.ranked then
        serial+=1
        m.token=serial
        m.fx,m.drops,m.nextDrop,m.dirty={},{},nil,true
    end
    m.phase,m.time="fight",0
    if m.series or m.ranked then m.phase,m.time="ready",3 end
    m.loot,m.lootItems,m.nextLoot={},{},0
    local E
    E=Engine.new({},"Warmup",nil,function(kind,x,y,x2,y2,side,flight)
        if #m.fx<24 then
            local owner=E and E.fxOwner
            if owner and (owner.t~=side or not owner.inDuel or math.abs(owner.x-x)>1 or math.abs(owner.y-y)>1) then owner=nil end
            if owner and owner.code=="HC08" and owner.resolving and kind=="bolt" then
                local shot=owner.resolving
                table.insert(m.fx,{kind=kind,source=owner.duelSlot,sourceCode=owner.code,side=side,
                    flight=flight,pos=owner.pos,target=shot.target.pos+eye,arrow=true,razor=shot.razor})
                return
            end
            table.insert(m.fx,{kind=kind,source=owner and owner.duelSlot,sourceCode=owner and owner.code,flight=if typeof(flight)=="number" then math.clamp(flight,.05,2) else nil,pos=V(x/scale,0,(y-origin)/scale),target=V((x2 or x)/scale,0,((y2 or y)-origin)/scale),side=side})
        end
    end)
    E.cues={}
    E.quillMiss=function(u,q)
        if #m.fx>=24 then return end
        local start=u.pos+eye
        local ray=q.dir*((u.range+24)/scale)
        local _,stop=Map.trace(start,start+ray,E.broken)
        local t=if ray.Y<0 then math.min(1,-start.Y/ray.Y) else 1
        local finish=start+ray*t
        if stop and (stop-start).Magnitude<(finish-start).Magnitude then finish=stop end
        table.insert(m.fx,{kind="bolt",side=u.t,source=u.duelSlot,sourceCode=u.code,
            pos=u.pos,target=finish,freeAim=true,flight=.3,razor=q.razor})
    end
    E.duelReport=function(u,label)
        if #m.fx<32 then
            table.insert(m.fx,{kind="report",source=u.duelSlot,sourceCode=u.code,label=label})
        end
    end
    E.duelEffectCount=function() return #m.fx end
    E.broken,E.coverHits=Map.newCover(),{}
    E.coverImpact=function(index,start,point,side,melee,owner)
        if E.broken[index] then
            for _,entries in {m.loot,m.drops or {}} do
                for _,entry in entries do entry.pos=Map.ground(entry.pos,E.broken) end
            end
        end
        if #m.fx<24 then
            table.insert(m.fx,{kind=if melee then "melee" else "bolt",side=side,
                pos=start,target=point,cover=index,hits=E.coverHits[index],
                source=owner.duelSlot,sourceCode=owner.code})
        end
    end
    m.E=E
    E.contestants,E.duel,E.duelEnd={},true,math.huge
    E.duelPath=function(start,finish,v)
        if not start or not finish or not v.pos then return true end
        return (finish-v.pos).Magnitude<=3 and Map.clear(start+eye,finish+eye,E.broken)
    end
    E.dashFX=function(u,p,q) table.insert(m.fx,{kind="dash",side=u.t,pos=p,target=q}) end
    local resolveHit=E.hit
    function E.hit(a,b,amount,kind,...)
        if b and b.duelSlot and (not b.inDuel or E.contestants[b.duelSlot]~=b) then return 0 end
        if a and a.duelSlot and (not a.inDuel or E.contestants[a.duelSlot]~=a) then return 0 end
        if b and b.guardUntil and E.time<b.guardUntil and b.alive and b.inDuel
            and a and a.pos and a.t~=b.t and amount>0 and kind~="pure" then
            local delta=a.pos-b.pos
            local flat=V(delta.X,0,delta.Z)
            if flat.Magnitude>.01 and b.guardDir:Dot(flat.Unit)>=.5 then
                if not b.guardFlash then
                    if E.lesson==3 and b.duelSlot==1 and a.duelSlot==2 and a.resolving then E.lesson=4 end
                    if b.drill then b.drill.blocks+=1 end
                    b.guardFlash=true
                    b.returnTarget,b.returnUntil=a,E.time+1.55
                    if #m.fx<40 then table.insert(m.fx,{kind="blocked",source=b.duelSlot,pos=b.pos,dir=b.guardDir}) end
                end
                return 0
            end
        end
        local riposte=a and a.returnTarget==b and E.time<=(a.returnUntil or 0)
        local damage=resolveHit(a,b,amount,kind,...)
        if damage and damage>0 and a and a.resolving and a.resolving.target==b and kind=="attack" and a.range<=220 then
            if E.lesson and a.duelSlot==1 and b.duelSlot==2 then
                if E.lesson==4 and riposte then E.lesson=5
                elseif E.lesson==5 then E.lesson=6
                elseif E.lesson==6 and a.resolving.beat==3 then E.lesson=7 end
            end
            if a.drill and a.resolving.beat==3 then a.drill.finishers+=1 end
            a.chainTarget,a.link,a.linkUntil=b,a.resolving.beat,E.time+math.max(1.4,a.cooldown+.55)
        end
        return damage
    end
    E.duelContact=function(a,b,n,critical,razor)
        local t=a.duelSlot and m.teams[a.duelSlot]
        if not t or not b.pos then return end
        t.combo=if t.lastHit and E.time-t.lastHit<1.45 then t.combo+1 else 1
        t.lastHit=E.time
        t.totalDamage=(t.totalDamage or 0)+n
        if b.hp<=0 then t.knockouts=(t.knockouts or 0)+1 end
        local counter=a.returnTarget==b and E.time<=a.returnUntil and a.inDuel and n>0
        if counter then a.returnTarget=nil end
        if #m.fx<40 then table.insert(m.fx,{kind="contact",razor=razor,finisher=a.resolving and a.resolving.beat==3,counter=counter,source=a.duelSlot,sourceCode=a.code,attacker=a.name,victim=b.duelSlot,victimCode=b.code,target=b.pos,name=b.name,amount=n,critical=critical==true,chain=t.combo,ko=b.hp<=0}) end
    end
    if m.difficulty=="Course" then E.lesson=1 end
    E.heroDuel=function() tick(m) end
    for side,t in m.teams do
        if m.practice then t.drill={attempts=0,misses=0,blocks=0,finishers=0} end
        t.nextCast,t.skill,t.swapAt=0,0,0
        for i,old in t.heroes do
            t.heroes[i]=reserve(old)
        end
        local spawn=spawnAt(m,t)
        if E.lesson then
            E.startPoint=Map.spawn(1)
            spawn=E.startPoint+V(t.slot==1 and 0 or 9,0,0)
        end
        activate(m,t,1,spawn)
        if t.left then
            t.out=true
            for _,h in t.heroes do h.alive,h.inDuel,h.hp=false,false,0 end
        end
    end
end

local Players=game:GetService("Players")
local Rating=require(script.Parent.DuelRating)
local Ledger=require(script.Parent.DuelLedger)
local saving={}
local Rank={}
local history={}
local storage
local inStudio=game:GetService("RunService"):IsStudio()
-- Disabled outside private Studio by default. No global queue or mastery writes.
local LIVE_LOCAL_RANKED=false
local localRanked=inStudio or LIVE_LOCAL_RANKED
if localRanked and not inStudio then
    local ok,db=pcall(function() return game:GetService("DataStoreService"):GetDataStore("HeroDuel_Level_v1") end)
    if ok then storage=db end
end
if inStudio then
    local memory={}
    storage={UpdateAsync=function(_,k,f)
        memory[k]=f(memory[k])
        return memory[k]
    end}
end
local ledger=Ledger.new(storage,os.time,Rating)
local function status(p,value)
    if not p or not p.Parent then return end
    p:SetAttribute("DuelRankStatus",value)
    p:SetAttribute("DuelRankUnavailable",value=="disabled" or value=="unavailable" or nil)
end
local function show(p,r)
    if not p or not p.Parent then return end
    p:SetAttribute("DuelLevel",r.level)
    p:SetAttribute("DuelPeak",r.peak)
    p:SetAttribute("DuelRankLockUntil",r.lockUntil or 0)
    status(p,if r.duelOwner then "occupied" else "loaded")
end
local function loadPlayer(p)
    local id=p.UserId
    if not localRanked then status(p,"disabled") return end
    if reserved[id] or saving[id] then status(p,"occupied") return end
    status(p,"loading")
    local ok,r=inStudio,nil
    if storage then
        for i=1,3 do
            ok,r=pcall(ledger.recover,ledger,id)
            if ok then break end
            task.wait(i)
        end
    end
    if not ok or not r then status(p,"unavailable") return end
    if reserved[id] or saving[id] then return end
    if not history[id] or history[id].played<=r.played then history[id]=r end
    show(p,history[id])
end
Players.PlayerAdded:Connect(loadPlayer)
for _,p in Players:GetPlayers() do task.spawn(loadPlayer,p) end
local pending=0
local function settle(m,ops)
    pending+=1
    m.settlement="pending"
    for _,op in ops do
        saving[op.id]=true
        status(Players:GetPlayerByUserId(op.id),"pending")
    end
    task.spawn(function()
        for i=1,5 do
            local ok,state,profiles=pcall(ledger.resolve,ledger,m.rankKey,"commit",ops)
            if ok and state then
                m.settlement=state
                m.dirty=true
                for id,r in profiles do
                    history[id]=r
                    show(Players:GetPlayerByUserId(id),r)
                end
                if state=="void" then warn("Duel lease expired",m.rankKey) end
                break
            end
            if i==5 then
                m.settlement="unconfirmed"
                m.dirty=true
                for _,op in ops do status(Players:GetPlayerByUserId(op.id),"unavailable") end
                warn("Duel requires recovery",m.rankKey)
            else task.wait(i) end
        end
        for _,op in ops do saving[op.id],reserved[op.id]=nil,nil end
        pending-=1
    end)
end
function Rank.heartbeat(m,now)
    if not m.lease or m.scored or m.renewing or now<m.lease-75 or now<(m.retryLease or 0) then return end
    m.retryLease=now+10
    m.renewing=true
    task.spawn(function()
        local ok,j=pcall(ledger.transition,ledger,m.rankKey,"renew")
        if ok and j.state=="open" then m.lease=j.expires end
        m.renewing=nil
    end)
end
game:BindToClose(function()
    local deadline=os.clock()+22
    while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
function Rank.ready(p)
    local r=history[p.UserId]
    return localRanked and r and not reserved[p.UserId] and not saving[p.UserId] and (r.lockUntil or 0)<=os.time()
end
function Rank.finish(m,winner)
    if not localRanked or not m.ranked or m.scored then return end
    m.rankAt=m.rankAt or os.time()
    local ops=Rating.plan(m,winner,history,m.rankKey,m.rankAt)
    if not ops then return end
    m.scored=true
    settle(m,ops)
end

local function finish(m,winner)
    if m.phase=="ended" then return end
    if m.series then
        if m.teams[1].left or m.teams[2].left then
            m.forfeit=true
        else
            if m.phase~="fight" then return end
            if winner~=0 then m.wins[winner]+=1 end
            if m.round<3 and math.max(m.wins[1],m.wins[2])<2 then
                m.previous=winner
                m.round+=1
                fight(m)
                return
            end
            winner=if m.wins[1]==m.wins[2] then 0 elseif m.wins[1]>m.wins[2] then 1 else 2
        end
    end
    Rank.finish(m,winner)
    m.phase,m.winner,m.time="ended",winner,m.practice and 90 or 12
end

local function advance(m)
    m.E.step()
    local a,b=m.E.contestants[1],m.E.contestants[2]
    if m.E.lesson==7 then finish(m,1) return end
    if m.E.lesson and (not a.alive or not b.alive) then finish(m,0) return end
    Drops.step(m,.1,a,b,a.pos,b.pos)
    local remaining={0,0}
    for _,t in m.teams do
        if t.out then continue end
        local active=t.heroes[t.active]
        if not active.alive and not active.revivePos then
            dropGear(m,active)
            active.hp=0
            local nextIndex
            for i,u in t.heroes do if u.hp>0 then nextIndex=i break end end
            if nextIndex then
                activate(m,t,nextIndex,spawnAt(m,t))
                t.swapAt=m.E.time+.6
            else
                t.out=true
                active.inDuel=false
                for _,pet in m.E.units do if pet.summoner==active.uid then m.E.remove(pet) end end
            end
        end
        if not t.out then remaining[t.side]+=1 end
    end
    if (m.series or m.ranked) and m.E.time>=150 and remaining[1]*remaining[2]>0 then
        finish(m,0) -- Time alone cannot award an elimination.
    elseif remaining[1]==0 or remaining[2]==0 then
        finish(m,if remaining[1]==remaining[2] then 0 elseif remaining[1]>0 then 1 else 2)
    end
end

-- Calculate on detached attributes. Economy.gear rebuilds bonuses and runs
-- the same Engine.recalc used by a completed Tower Defence purchase.
local function tomePreview(E,u)
    local cache=u.draftPreview
    if cache and cache.bonus==u.bonus then return cache.rows end
    local rows={}
    for code,bonus in Rules.tomes do
        if bonus.xp then continue end
        local copy=table.clone(u)
        copy.tomes=table.clone(u.tomes or {})
        for key,value in bonus do copy.tomes[key]=(copy.tomes[key] or 0)+value end
        Economy.gear(E,copy)
        local projected=draftStats(copy)
        local delta={}
        for key,value in draftStats(u) do
            if projected[key]~=value then delta[key]=projected[key] end
        end
        rows[code]=delta
    end
    u.draftPreview={bonus=u.bonus,rows=rows}
    return rows
end

local function view(t,now,inspect,E)
    local teamState={revision=t.revision or 0,name=t.name,gold=t.gold,ready=t.ready,active=t.active,heroes={},swapCd=math.max(0,(t.swapAt or 0)-now)}
    teamState.bag,teamState.bagCodes={},{}
    for i,item in t.bag do teamState.bagCodes[i]=item.code teamState.bag[i]=C.items[item.code].name end
    for i,u in t.heroes do
        local h={code=u.code,name=u.name,hp=u.hp,maxHp=u.maxHp,mp=u.mp,maxMp=u.maxMp,pos=u.pos,
            skills={},items={},range=(u.range+24)/scale,melee=u.range<=220,chargeTime=u.manualRazor and 2 or u.duelDesign.chargeTime,charging=chargeFraction(u,now),level=u.level,strike=u.strike or 0,facing=u.facing or V(math.cos(u.angle),0,math.sin(u.angle)),attackCd=math.max(0,u.nextHit-now)}
        h.secondarySlot=u.secondarySlot
        if u.manualRazor then
            h.razorMax=u.manualRazor.b
            h.razorTier=chargeTier(u,h.charging or 0)
        end
        for j,code in u.abilityCodes do
            local spell=Book[code]
            h.skills[j]={code=code,name=spell and spell.name or code,cd=math.max(0,u.cds[j]-now),rank=u.skills[j],
                mode=if u.manualRazor and j==u.secondarySlot then "HOLD" elseif spell and spell.target=="passive" then "PASS" elseif code=="AEim" then (u.burn and "ON" or "OFF") elseif code=="AHfa" or code=="AHca" then (u.arrows==code and "ON" or "OFF") else nil}
        end
        h.itemCodes,h.itemCooldowns={},{}
        for j=1,6 do
            h.itemCodes[j]=u.items[j] and u.items[j].code or ""
            h.itemCooldowns[j]=math.max(0,(u.itemCds[j] or 0)-now)
            h.items[j]=u.items[j] and C.items[u.items[j].code].name or "" end
        if inspect and u.duelBase then
            h.baseStats,h.loadoutStats=u.duelBase,draftStats(u)
            h.preview=tomePreview(E,u)
        end
        teamState.heroes[i]=h
    end
    return teamState
end

local Server={}

local Commerce=require(script.Parent.Commerce)
-- Studio has no durable storage in an unpublished simulation. Keep its
-- isolated records keyed by user, independent of the lifetime of Player.
local sessionRows={}
local devUniverse=game.GameId==10796113915
local verifiedDev=devUniverse and game.PlaceId==139143472131925
    and (game.CreatorId==12278421654 or (Studio and game.CreatorId==0))
local memoryOnly=(Studio or devUniverse) and not verifiedDev
local presetName=verifiedDev and "HTD_DEV_DuelPresets_v1" or "HTD_DuelPresets_v1"
local saving=0
if not memoryOnly then
    game:BindToClose(function()
        local deadline=os.clock()+24
        while saving>0 and os.clock()<deadline do task.wait(.1) end
        if saving>0 then warn("Duel preset writes still unconfirmed at shutdown",saving) end
    end)
end
local function presetStore()
    assert(not memoryOnly,"Memory-only preset session")
    return game:GetService("DataStoreService"):GetDataStore(presetName)
end
local function readPresetRow(id)
    if memoryOnly then return sessionRows[id] end
    local options=Instance.new("DataStoreGetOptions")
    options.UseCache=false
    return presetStore():GetAsync(tostring(id),options)
end
local function validRow(row)
    return type(row)=="table" and (row.version==nil or row.version==1)
        and (row.schema==nil or row.schema==1) and (row.v==nil or row.v==1)
        and (row.schemaVersion==nil or row.schemaVersion==1)
        and type(row.count)=="number" and row.count%1==0 and row.count>=1 and row.count<=1000
        and type(row.slots)=="table" and (row.receipts==nil or type(row.receipts)=="table")
end
local function arrayOf(list,limit,accept)
    if type(list)~="table" or #list>limit then return false end
    local count=0
    for index,value in list do
        if type(index)~="number" or index%1~=0 or index<1 or index>#list or not accept(value) then return false end
        count+=1
    end
    return count==#list
end
local function validBuild(b,player)
    if type(b)~="table" or (b.side~=1 and b.side~=2) then return false end
    for k in b do if k~="side" and k~="heroes" and k~="bag" then return false end end
    local function item(code)
        return type(code)=="string" and vendors[code]~=nil and not Rules.tomes[code]
    end
    local seen={}
    local function member(h)
        if type(h)~="table" or type(h.code)~="string" or seen[h.code] or Tiers.team[h.code]~=b.side then return false end
        for k in h do if k~="code" and k~="books" and k~="gear" then return false end end
        if player and not allowed(player,h.code) then return false end
        seen[h.code]=true
        return arrayOf(h.books,5000,function(code)
            return type(code)=="string" and Rules.tomes[code]~=nil and code~="tgxp"
        end) and arrayOf(h.gear,6,function(code) return code=="" or item(code) end) and #h.gear==6
    end
    return arrayOf(b.heroes,3,member) and #b.heroes==3 and arrayOf(b.bag,5000,item)
end
-- Compare the exact slot last seen by this editor. Unrelated slots and
-- receipt fields are always taken from the latest atomic update.
local function same(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in a do if not same(v,b[k]) then return false end end
    for k in b do if a[k]==nil then return false end end
    return true
end
local function saveBuild(id,i,expected,build)
    local key=tostring(i)
    local conflict
    local function update(old)
        conflict=nil
        if old==nil then old={count=1,slots={}} end
        if not validRow(old) or i>old.count or i<1 or i%1~=0 then return nil end
        if old.slots[i]~=nil then return nil end -- Never mix numeric and string slot keys.
        local current=old.slots[key]
        if current~=nil and not validBuild(current) then return nil end
        if not same(current,expected) and not same(current,build) then
            conflict=old
            return nil
        end
        local nextRow=table.clone(old)
        nextRow.slots=table.clone(old.slots)
        nextRow.slots[key]=build
        return nextRow
    end
    for attempt=1,3 do
        local ok,row=pcall(function()
            if memoryOnly then
                local result=update(sessionRows[id])
                if result then sessionRows[id]=result end
                return result
            end
            return presetStore():UpdateAsync(tostring(id),update)
        end)
        if ok then
            if validRow(row) and row.count>=i and same(row.slots[key],build) then return row,true end
            return conflict,false
        end
        if attempt<3 then task.wait(attempt) end
    end
    return nil,false
end
local profiles,editors={},{}
local function capture(t)
    local build={side=t.faction,heroes={},bag={}}
    for index,u in ipairs(t.heroes) do
        local h={code=u.code,books=table.clone(u.duelBooks),gear={}}
        for i=1,6 do h.gear[i]=u.items[i] and u.items[i].code or "" end
        build.heroes[index]=h
    end
    for i,item in ipairs(t.bag) do build.bag[i]=item.code end
    return build
end
-- Build a replacement alongside the old draft. Discard failures before changing the player's squad.
local function restore(m,t,build)
    if not validBuild(build,t.p) then return false end
    local temp=team(t.p,t.side,build.side)
    local function discard(squad)
        for _,u in squad.heroes do
            m.E.remove(u)
            local at=table.find(m.E.heroes,u)
            if at then table.remove(m.E.heroes,at) end
        end
    end
    local function rebuild()
        local seen={}
        for i,h in ipairs(build.heroes) do
            if seen[h.code] or Tiers.team[h.code]~=temp.faction or not allowed(t.p,h.code) then return false end
            seen[h.code]=true
            temp.heroes[i]=hero(m.E,temp,h.code)
        end
        for i,code in ipairs(build.bag) do
            if Rules.tomes[code] or not purchase(m,temp,1,code,false) then return false end
            transfer(m,temp,"stash",1,1)
            if #temp.bag~=i then return false end
        end
        for i,h in ipairs(build.heroes) do
            local u=temp.heroes[i]
            for _,code in ipairs(h.books) do
                if not Rules.tomes[code] or not purchase(m,temp,i,code,false) then return false end
            end
            for j=1,6 do
                local code=h.gear[j]
                if code=="" then continue end
                if Rules.tomes[code] or not purchase(m,temp,i,code,false) then return false end
                if not u.items[j] then
                    for k=1,j-1 do
                        if h.gear[k]=="" and u.items[k] then
                            if not Economy.reorder(m.E,u,k,j) then return false end
                            break
                        end
                    end
                end
                if not u.items[j] or u.items[j].code~=code then return false end
            end
        end
        return temp.gold>=0
    end
    local ok,valid=pcall(rebuild)
    if not ok or not valid then discard(temp) return false end
    discard(t)
    t.faction,t.options=temp.faction,temp.options
    t.heroes,t.bag,t.gold=temp.heroes,temp.bag,temp.gold
    t.revision=(t.revision or 0)+1
    return true
end
local function restart(m,p,mode)
    local fresh=team(p,1)
    fresh.slot=1
    m.teams,m.fx,m.winner,m.drops,m.loot={fresh},{},nil,nil,nil
    draft(m)
    if m.difficulty=="Course" then
        fill(m,fresh)
        if #fresh.heroes==3 and #m.teams[2].heroes==3 then fight(m) end
    elseif mode=="again" and m.loadout and restore(m,fresh,m.loadout) then
        fresh.ready=true
        fight(m)
    end
end
local function annotate(packet,t)
    local f=profiles[t.p]
    packet.faction=t.faction
    packet.presets={}
    packet.message=f and f.message or ""
    packet.slotSale=Commerce.slotProduct~=nil
    if not f or not f.row then return end
    for i=1,f.row.count do
        local b=f.row.slots[tostring(i)]
        if b~=nil and not validBuild(b) then
            packet.presets[i]={side=0,codes={},label="Unavailable · preserved"}
            continue
        end
        local names,codes={},{}
        if b then
            for _,h in ipairs(b.heroes) do table.insert(codes,h.code) table.insert(names,C.units[h.code] and C.units[h.code].name or "?") end
        end
        packet.presets[i]={side=b and b.side or 0,codes=codes,label=table.concat(names," / ")}
    end
end

function Server.new(queue,event)
    local server,players,matches={},{},{}
    local waiting,solo={},{}

    local function display(p)
        local m=editors[p]
        if not m then
            if players[p] then players[p].dirty=true end
            return
        end
        local t=m.owner
        local packet={editor=true,phase="draft",time=0,side=t.side,teams={},options=t.options,shop=shop,fx={},loot={}}
        packet.teams[t.side]=view(t,m.E.time,true,m.E)
        packet.teams[3-t.side]={name="",heroes={},bag={}}
        annotate(packet,t)
        event:FireClient(p,packet)
    end
    local function profile(p)
        local previous=profiles[p]
        if previous and (not previous.retryAt or os.clock()<previous.retryAt) then return previous end
        local f={message="Loading presets…",nextSave=0}
        profiles[p]=f
        task.defer(function()
            for attempt=1,3 do
                local ok,row=pcall(readPresetRow,p.UserId)
                if profiles[p]~=f or f.row then return end
                if ok then
                    if row==nil then row={count=1,slots={}} end
                    if validRow(row) then
                        f.row=row
                        f.message=memoryOnly and "Presets reset when this session ends." or ""
                    else
                        f.message="Preset data unavailable. Nothing was replaced."
                    end
                    display(p)
                    return
                end
                if attempt<3 then
                    task.wait(attempt)
                    if profiles[p]~=f or f.row then return end
                end
            end
            f.retryAt=os.clock()+8
            f.message="Could not load presets. Reopen the editor to retry."
            display(p)
        end)
        return f
    end
    Commerce.onSlot=function(id,row)
        local p=game.Players:GetPlayerByUserId(id)
        local f=p and profiles[p]
        if not f or not validRow(row) then return end
        -- A delayed receipt must never roll back a newer saved squad.
        if not f.row then f.row=row
        elseif row.count>f.row.count then
            local merged=table.clone(row)
            merged.slots=table.clone(row.slots)
            for k,v in f.row.slots do merged.slots[k]=v end
            f.row=merged
        else return end
        if not f.busy then f.message="Extra preset unlocked." end
        display(p)
    end
    local function presets(p,m,t,action,i)
        local f=profile(p)
        if not f.row or f.busy then return end
        if action=="extraSlot" and Commerce.slotProduct and os.clock()>=f.nextSave then
            f.nextSave=os.clock()+3
            pcall(function() game:GetService("MarketplaceService"):PromptProductPurchase(p,Commerce.slotProduct) end)
            return
        end
        if type(i)~="number" or i%1~=0 or i<1 or i>f.row.count then return end
        local key=tostring(i)
        if action=="loadPreset" then
            f.message=restore(m,t,f.row.slots[key]) and "Loaded preset "..i or "Check faction, hero access and current prices."
        elseif action=="savePreset" and #t.heroes==3 then
            if os.clock()<f.nextSave then f.message="Wait a few seconds before saving again." return end
            local build=capture(t)
            local expected=f.row.slots[key]
            if not validBuild(build,p) or (expected~=nil and not validBuild(expected)) then
                f.message="Preset unavailable. Nothing was replaced."
                return
            end
            local id=p.UserId
            f.busy,f.message,f.nextSave=true,"Saving…",os.clock()+6
            saving+=1
            task.defer(function()
                local ok,row,confirmed=pcall(saveBuild,id,i,expected,build)
                saving-=1
                if not ok then row,confirmed=nil,false end
                f.busy=false
                if row then
                    if row.count>=f.row.count then f.row=row
                    else
                        local merged=table.clone(f.row)
                        merged.slots=table.clone(f.row.slots)
                        merged.slots[key]=row.slots[key]
                        f.row=merged
                    end
                end
                if confirmed then
                    f.message=memoryOnly and ("Preset "..i.." kept until Play stops.") or ("Saved preset "..i..".")
                elseif row then
                    f.message="Preset changed on another server. Check it before replacing."
                else
                    f.message="Save not confirmed. Try again."
                end
                if profiles[p]==f then display(p) end
            end)
        end
    end
    local function edit(p,action,a,b)
        local m=editors[p]
        if not m then
            local user=queue.users[p]
            if players[p] or not queue.hub or not user or user.match~=queue.hub or not user.inLobby or user.ticket
                or (queue.cluster and queue.cluster.tickets and queue.cluster.tickets[p]) then return end
            m={phase="draft",teams={},owner=team(p,1),nextInput=0}
            initDraft(m)
            queue.hub.leave(p)
            user.inLobby=nil
            editors[p]=m
            profile(p)
        elseif action=="leave" then
            editors[p]=nil
            if queue.users[p] then queue.hub.join(p) event:FireClient(p,false) end
            return
        elseif os.clock()<m.nextInput then return end
        m.nextInput=os.clock()+.06
        local t=m.owner
        if action=="changeFaction" then m.owner=team(p,3-t.faction) initDraft(m) profile(p).message=""
        elseif action=="pick" then pick(m,t,a)
        elseif action=="replace" then replaceHero(m,t,a,b)
        elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
        elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
        else presets(p,m,t,action,a) end
        display(p)
    end

    local LIVE_DUEL_HONORS=false
    local persistent=LIVE_DUEL_HONORS and not Studio and require(S.Deployment).enabled
    local honors=require(script.Parent.DuelHonors).open(persistent)
    game:BindToClose(function()
        if not honors:close(task.wait) then warn("Duel honors shutdown timeout") end
    end)
    local function record(p,d,lesson)
        if not d.recorded then
            d.recorded=true
            honors:award(p.UserId,d.blocks>0,d.finishers>0,lesson==7)
        end
        return honors:view(p.UserId)
    end

    local function send(m)
        local state={phase=m.phase,time=math.max(0,math.ceil(m.time)),winner=m.winner,fx=m.fx,teams={},drops=m.drops}
        state.cues=m.phase=="fight" and m.E.cues or nil
        state.broken=m.E and m.E.broken
        state.loot=m.loot or {}
        state.elapsed=m.phase=="fight" and math.floor(m.E.time) or 0
        state.practice=m.practice
        state.lesson=m.E and m.E.lesson
        state.difficulty=m.difficulty
        state.size,state.ranked,state.roster=m.size,m.ranked,{}
        state.fighters,state.remaining={},{0,0}
        for i,t in m.teams do
            state.roster[i]=t.name
            state.scores=state.scores or {} state.scores[i]={side=t.side,k=t.knockouts or 0,points=100*(t.knockouts or 0)+math.floor((t.totalDamage or 0)/100)}
            if m.phase=="queue" then continue end
            local info=view(t,m.E and m.E.time or 0,m.phase=="draft",m.E)
            state.teams[i]=info
            if m.phase=="fight" then
                local h=info.heroes[info.active]
                local actor=m.E.contestants[i]
                local q=actor.alive and actor.intent or nil
                state.fighters[i]={code=h.code,pos=h.pos,facing=h.facing,strike=h.strike,
                    wind=q and math.max(0,q.due-m.E.time),beat=q and q.beat,melee=h.melee,
                    threat=q and not q.freeAim and q.target.duelSlot or nil,recovery=math.max(0,(actor.recover or 0)-m.E.time),
                    missed=actor.missed,guarding=(actor.guardUntil or 0)>m.E.time,
                    side=t.side,name=h.name,playerName=t.name ,charging=h.charging,out=t.out or false,hp=h.hp,maxHp=h.maxHp,charging=h.charging}
                for _,life in t.heroes do if life.hp>0 then state.remaining[t.side]+=1 end end
            end
        end
        for i,t in m.teams do
            if not t.p then continue end
            local packet=table.clone(state)
            packet.side,packet.slot=t.side,i
            if m.phase=="queue" then
                packet.searchElapsed=math.max(0,os.time()-t.searchAt)
                packet.confirming=m.rankKey~=nil
            end
            packet.forfeit=m.forfeit
            packet.token=m.token
            if m.series then
                packet.series=true
                packet.round,packet.token,packet.previous=m.round,m.token,m.previous
                packet.forfeit,packet.voted=m.forfeit,t.voted
                packet.canVote=m.phase=="ended" and not m.forfeit and m.teams[3-i].p~=nil
                packet.incoming=m.teams[3-i] and m.teams[3-i].voted
                packet.score=m.wins and (m.wins[i].." - "..m.wins[3-i])
                if m.phase=="fight" then packet.clock=math.max(0,math.ceil(150-m.E.time)) end
            end
            if m.practice and m.phase=="ended" and not m.ranked and t.drill then
                packet.drill=t.drill
                packet.honors=record(t.p,t.drill,state.lesson)
            end
            packet.duelStatus={
                mode=if m.ranked then "localRanked" else "casual",
                phase=m.phase,
                reserving=m.ranked and m.phase=="queue" and m.rankKey~=nil,
                settlement=m.settlement or "none",
                mastery=persistent,global=false,
            }
            packet.guard=math.max(0,(t.guardAt or 0)-(m.E and m.E.time or 0))
            packet.dash=math.max(0,(t.dashAt or 0)-(m.E and m.E.time or 0)) packet.assist=math.max(0,(t.assistAt or 0)-(m.E and m.E.time or 0))
            local other=3-t.side
            if m.phase=="fight" then other=targetFor(m.E,m.E.contestants[i]).duelSlot end
            packet.target=other
            packet.teams={}
            packet.teams[t.side]=state.teams[i]
            packet.teams[3-t.side]=state.teams[other]
            if m.phase=="draft" then profile(t.p) annotate(packet,t) packet.options=t.options packet.shop=shop end
            event:FireClient(t.p,packet)
        end
        m.fx={}
        if m.E then m.E.cues={} end
    end
    local function depart(p,restore,notice)
        local m=players[p]
        if not m then return end
        players[p]=nil
        if queue.users[p] then queue.users[p].duelSearching=nil end
        for i,t in m.teams do
            if t.p~=p then continue end
            if m.phase=="queue" then
                solo[p]=nil
                table.remove(m.teams,i)
                for k,entry in m.teams do
                    local fresh=team(entry.p,2-k%2)
                    fresh.slot=k
                    fresh.searchAt=entry.searchAt
                    m.teams[k]=fresh
                end
                if #m.teams==0 and waiting[m.key]==m then waiting[m.key]=nil end
            else
                t.p=nil
                if m.phase=="ended" then break end
                t.left=true
                m.forfeit=true
                if m.phase=="draft" then fill(m,t)
                else
                    t.out=true
                    local active=t.heroes[t.active]
                    if active.alive then dropGear(m,active) end
                    for _,u in t.heroes do u.hp,u.alive,u.inDuel,u.revivePos=0,false,false,nil end
                    for _,pet in m.E.units do if pet.summoner==active.uid then m.E.remove(pet) end end
                end
                local survivor=false
                for _,mate in m.teams do
                    if mate.side==t.side and not mate.left and not mate.out then survivor=true end
                end
                if not survivor then finish(m,3-t.side) end
            end
            break
        end
        if restore and queue.users[p] then
            if m.phase~="queue" then queue.hub.join(p) end
            event:FireClient(p,false,notice)
        end
        for _,t in m.teams do if t.p then send(m) return end end
        matches[m]=nil
    end
    local function enterDraft(m)
        for _,t in m.teams do
            local user=queue.users[t.p]
            if user and user.duelSearching then
                user.duelSearching,user.inLobby=nil,nil
                queue.hub.leave(t.p)
            end
        end
        draft(m)
    end
    local function begin(m)
        if not m.ranked then enterDraft(m) return end
        local ids={}
        for i,t in m.teams do ids[i]=t.userId end
        m.rankKey=game:GetService("HttpService"):GenerateGUID(false)
        m.dirty=true
        task.spawn(function()
            local ok,profiles,expiry=pcall(ledger.claim,ledger,m.rankKey,ids)
            if ok and profiles and #m.teams==#ids and expiry>os.time() then
                for id,r in profiles do history[id]=r end
                for _,t in m.teams do status(t.p,"occupied") end
                m.lease=expiry
                enterDraft(m)
                send(m)
                return
            end
            if not ok or profiles then pcall(ledger.resolve,ledger,m.rankKey,"cancel") end
            for i=#m.teams,1,-1 do
                local p=m.teams[i].p
                status(p,"unavailable")
                depart(p,true,"Ranked match unavailable. Try again.")
                task.spawn(loadPlayer,p)
            end
        end)
    end
    function server:allowsMovement(p,action)
        local m=players[p]
        return m~=nil and m.phase=="queue" and (action=="walk" or action=="jump" or action=="hubMove")
    end
    function server:contains(p) return editors[p]~=nil or players[p]~=nil end
    function server:leave(p) honors:leave(p.UserId) editors[p],profiles[p]=nil,nil depart(p,false) end
    function server:input(p,action,a,b)

        if action=="join" then

            if b==true and not Rank.ready(p) then
                if not players[p] and not editors[p] then event:FireClient(p,false,"Ranked is unavailable right now.") end
                return
            end
        end
        if editors[p] or action=="presets" then edit(p,action,a,b) return end
        local m=players[p]
        if action=="cancelSearch" then
            if m and m.phase=="queue" then depart(p,true) end
            return
        end
        if action=="leave" then depart(p,true) return end
        if action=="join" then
            local user=queue.users[p]
            if m or not queue.hub or not user or user.match~=queue.hub or not user.inLobby or user.ticket
                or (queue.cluster and queue.cluster.tickets and queue.cluster.tickets[p]) then return end
            if queue.hub.canSearch and not queue.hub.canSearch(p) then
                event:FireClient(p,false,"Finish your lobby activity first.")
                return
            end
            local size=1 -- Three roster entries per player, including legacy join requests.
            local ranked=b==true
            local practice=a=="practice" and not ranked
            if practice then
                queue.hub.leave(p)
                user.inLobby=nil
            else
                user.duelSearching=true
            end
            local difficulty=if b=="Calm" or b=="Expert" or b=="Course" or b=="Duelist" then b else nil
            local key=size+(if ranked then 10 else 0)
            if ranked and size==1 then key=p end
            local series=not ranked and a==1 and b=="set"
            if series and not ranked then key="duelSet" end
            if practice then key={} honors:join(p.UserId) end
            m=waiting[key]
            if not m then
                m={series=series,teams={},phase="queue",time=120,fx={},key=key,size=size,ranked=ranked}
                waiting[key]=m
                if key==p then m.queuedAt=os.time() solo[p]=m end
                matches[m]=true
            end
            local i=#m.teams+1
            local f=profile(p)
            if f.row and not f.busy then f.message="" end
            local entry=team(p,2-i%2)
            entry.slot=i
            entry.searchAt=os.time()
            m.teams[i]=entry
            players[p]=m
            if practice then m.practice=true m.difficulty=difficulty end
            if practice or i==size*2 then
                waiting[key]=nil
                if m.difficulty=="Course" then restart(m,p) else begin(m) end
            end
            if players[p]==m then send(m) end
            return
        end
        if not m then return end
        local t
        for _,entry in m.teams do if entry.p==p then t=entry break end end
        if not t then return end
        local side=t.side
        t.inputs=(t.inputs or 0)+1
        if t.inputs>10 then return end
        if m.series and m.phase=="ended" and action=="setAgain" and a==m.token and not m.forfeit then
            local rival=m.teams[3-t.slot]
            if not rival.p or t.voted then return end
            t.voted=true
            if rival.voted then
                -- New casual match object isolates pending settlement callbacks from the old set.
                local nextSet={series=true,size=1,ranked=false,fx={},teams={}}
                for i,entry in m.teams do
                    local fresh=team(entry.p,entry.side)
                    fresh.slot=i
                    nextSet.teams[i]=fresh
                    players[entry.p]=nextSet
                end
                matches[m]=nil matches[nextSet]=true
                draft(nextSet)
                send(nextSet)
            else send(m) end
            return
        end
        if (m.series or m.ranked) and m.phase=="fight" then
            if type(action)~="table" or action.round~=m.token or type(action.kind)~="string" then return end
            action=action.kind
        end
        if action=="wearHonor" then
            if m.practice and not m.ranked and m.phase=="ended" and honors:equip(p.UserId,a) then
                m.dirty=true
            end
            return
        end
        if (action=="retryPractice" or action=="again") and m.practice and not m.ranked and m.phase=="ended" and t.slot==1 then
            restart(m,p,action)
            send(m)
            return
        end
        if m.phase=="draft" and not t.ready then
            m.dirty=true
            if action=="changeFaction" then
                -- The combat side and slot never change. Remove only this player's draft units.
                local fresh=team(p,side,3-t.faction)
                for _,u in t.heroes do
                    m.E.remove(u)
                    local at=table.find(m.E.heroes,u)
                    if at then table.remove(m.E.heroes,at) end
                end
                t.faction,t.options=fresh.faction,fresh.options
                t.heroes,t.bag,t.gold={}, {},fresh.gold
                profile(p).message=""
            elseif action=="savePreset" or action=="loadPreset" or action=="extraSlot" then presets(p,m,t,action,a)
            elseif action=="pick" then pick(m,t,a)
            elseif action=="replace" then replaceHero(m,t,a,b)
            elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
            elseif action=="ready" and #t.heroes==3 then
                for _,u in t.heroes do if not allowed(p,u.code) then return end end
                if m.practice then m.loadout=capture(t) end
                t.ready=true
                for _,entry in m.teams do if not entry.ready then return end end
                fight(m)
            end
        elseif m.phase=="fight" then
            local E=m.E
            local u=E.contestants[t.slot]
            if t.out or not u.alive then return end
            if E.lesson and action~="move" and action~="guard" and action~="dash" and action~="attack" and action~="cancel" then return end
            if E.lesson and action=="attack" and (E.lesson<4 or E.lesson==4 and (u.returnUntil or 0)<E.time) then return end
            if committed(E,u) and action~="move" and action~="cancel" then return end
            if (u.guardUntil or 0)>E.time and action~="move" and action~="cancel" then return end
            if action=="secondary" then
                if b~=u.code then return end
                if u.secondarySlot and not u.manualRazor then
                    action,a,b="cast",u.secondarySlot,a
                else
                    action="charge"
                end
            end
            if action=="release" and b~=u.code then return end
            if u.chargeStart and action=="cast" then return end
            local v=targetFor(E,u,if action=="attack" or action=="release" then a else b)
            if action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="loot" then collect(m,t,u,a)
            elseif action=="guard" then
                if E.time<(t.guardAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time
                    or (u.dashSteps or 0)>0 or typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                local flat=V(a.X,0,a.Z)
                if flat.Magnitude<.05 then return end
                defend(m,t,u,flat)
            elseif action=="dash" then
                if E.time<(t.dashAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil,u.rootUntil)>E.time then return end
                local dir=t.dir
                if dir.Magnitude<.1 or t.expires<E.time then
                    if typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                    dir=V(a.X,0,a.Z)
                end
                if dir.Magnitude<.1 then return end
                local threat=E.lesson and E.contestants[2].intent
                if E.lesson==2 and threat and threat.target==u and E.time<threat.due then threat.dodgeFrom=u.pos end
                t.dashAt=E.time+3
                u.dash=dir.Unit*4 u.dashSteps=2
            elseif action=="charge" then
                if u.secondarySlot and not u.manualRazor then return end
                if u.manualRazor and (u.cds[u.secondarySlot]>E.time or u.silenceUntil>E.time) then
                    report(E,u,"RAZOR EDGE UNAVAILABLE")
                    return
                end
                if not u.chargeStart and math.max(u.stunUntil,u.frozenUntil,u.channelUntil)<=E.time then u.chargeStart=E.time end
            elseif action=="cancel" then u.chargeStart=nil
            elseif action=="move" then
                if type(a)~="number" or type(b)~="number" or not (math.abs(a)<=1.01 and math.abs(b)<=1.01) then return end
                local d=V(a,0,b)
                t.dir,t.expires=d/math.max(1,d.Magnitude),E.time+.3
            elseif action=="swap" then
                if not slot(a) or a>3 or a==t.active then return end
                local nextHero=t.heroes[a]
                if not nextHero or nextHero.hp<=0 or nextHero.revivePos or u.hp<=0 then return end
                if math.max(t.swapAt,u.channelUntil,u.frozenUntil,u.stunUntil,u.rootUntil)>E.time then return end
                local facing=u.facing
                activate(m,t,a,u.pos)
                E.contestants[t.slot].facing=facing
                t.swapAt=E.time+.6
                m.dirty=true
            elseif action=="assist" then
                return
            else
                act(E,u,v,action,a,if action=="attack" or action=="release" then a else b,true)
            end
        end
    end

    local acc,lastPair=0,-1
    function server:step(dt)
        honors:tick()
        local now=os.time()
        if now~=lastPair then
            lastPair=now
            local a,b=Rating.pick(solo,history,now)
            if a then
                local m=solo[a]
                local otherStart=solo[b].queuedAt
                matches[solo[b]]=nil
                solo[a],solo[b],waiting[a],waiting[b]=nil,nil,nil,nil
                players[b]=m
                local entry=team(b,2)
                entry.slot=2
                entry.searchAt=otherStart
                m.teams[2]=entry
                begin(m)
                send(m)
            end
        end
        acc+=math.min(dt,.5)
        if acc<.1 then return end
        local steps=math.floor(acc*10)
        acc-=steps*.1
        for m in matches do
            Rank.heartbeat(m,now)
            for _,t in m.teams do t.inputs=0 end
            local before=math.ceil(m.time)
            for _=1,steps do
                if m.phase~="fight" then m.time-=.1 end
                if m.phase=="fight" then advance(m)
                elseif m.time<=1e-7 then
                    if m.phase=="ready" then
                        m.phase,m.time,m.dirty="fight",0,true
                        break
                    elseif m.phase=="queue" then
                        for i=#m.teams,1,-1 do
                            depart(m.teams[i].p,true,"Search ended • No match in 2 minutes")
                        end
                        break
                    elseif m.phase=="draft" then
                        for _,t in m.teams do fill(m,t) end
                        fight(m)
                    else
                        for _,t in m.teams do if t.p then depart(t.p,true) end end
                        break
                    end
                end
            end
            if matches[m] and (m.phase=="fight" or before~=math.ceil(m.time) or m.dirty) then send(m) m.dirty=nil end
        end
    end
    return server
end
return Server

