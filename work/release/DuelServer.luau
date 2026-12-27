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
        d.pace=1.22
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

local function team(p,side)
    local t={p=p,side=side,name=p and p.DisplayName or "Practice rival",gold=5000,
        heroes={},bag={},active=1,ready=false,options={},dir=V(0,0,0),expires=0}
    for _,code in C.heroes[side] do
        table.insert(t.options,{code=code,name=C.units[code].name,tier=Tiers.byCode[code],locked=not allowed(p,code)})
    end
    return t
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
    E.recalc(u)
    u.hp,u.mp=u.maxHp,u.maxMp
    u.pos=Map.spawn(t.side)
    u.tomeCost=0
    return u
end

local function pick(m,t,code)
    if type(code)~="string" or Tiers.team[code]~=t.side or not allowed(t.p,code) then return end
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

local function purchase(m,t,index,code,sell)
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
        if Economy.buy(E,u,code,stall.uid) and Rules.tomes[code] then
            u.tomeCost+=t.gold-u.gold
        end
    end
    t.gold=u.gold
    u.hp,u.mp=u.maxHp,u.maxMp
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

local function draft(m,opponent)
    m.teams[2]=team(opponent,2)
    m.phase,m.time="draft",60
    local E=Engine.new({},"Warmup")
    m.E,m.stalls=E,{}
    -- All item shops are present in the draft. Ignore lane stock delays.
    E.time=3600
    for _,id in vendors do
        if not m.stalls[id] then m.stalls[id]=E.spawn(id,0,0,0) end
    end
    if not opponent then
        local bot=m.teams[2]
        for i,code in {"Otch","UC09","O009"} do
            pick(m,bot,code)
            for _,item in {"rhth","I002","I001"} do purchase(m,bot,i,item) end
        end
        bot.ready=true
    end
end

local function place(u,pos)
    u.pos=pos
    u.x,u.y=pos.X*scale,origin+pos.Z*scale
end

local function visible(E,u,v)
    return v.alive and not Spells.hidden(E,v,u) and Map.clear(u.pos+eye,v.pos+eye,E.broken)
end

local function act(E,u,v,action,i,aim,human)
    if not u.alive or u.stunUntil>E.time or u.frozenUntil>E.time or u.channelUntil>E.time then return end
    if action=="jump" then
        if u.rootUntil<=E.time and u.pos.Y<=Map.floor(u.pos.X,u.pos.Z,u.pos.Y,E.broken)+.001 and u.vy==0 then u.vy=29 end
        return
    end
    local power=0
    if action=="release" then
        if not u.chargeStart then return end
        power=math.clamp((E.time-u.chargeStart)/u.duelDesign.chargeTime,0,1)
        u.chargeStart=nil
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
            and not u.noAttack and E.time>=u.nextHit and typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05 then
            local start=u.pos+eye
            local index,point=Map.trace(start,start+aim.Unit*((u.range+24)/scale),E.broken)
            if index then
                u.facing=aim.Unit
                u.nextHit=E.time+u.cooldown
                u.strike=(u.strike or 0)+1
                local hits=(E.coverHits[index] or 0)+(if power>=.99999 then 3 else 1)
                E.coverHits[index]=hits
                E.broken[index]=hits>=3
                E.coverImpact(index,start,point,u.t,u.range<=220)
                return
            end
        end
        if seen and not u.noAttack and E.time>=u.nextHit and dist<=u.range+24 and dist>=(C.units[u.code].minRange or 0) then
            u.facing=if dist>0 then (v.pos-u.pos).Unit else u.facing
            E.duelSwing(u,v,1+power*(u.duelDesign and u.duelDesign.powerBonus or 0))
            if u.range<=220 then E.fx("melee",u.x,u.y,v.x,v.y,u.t) end
        end
    elseif action=="cast" and slot(i) then
        local s=Book[u.abilityCodes[i]]
        if not s or s.target=="passive" then return end
        local target=if s.target=="ally" or s.target=="self" then u else v
        if target==v and not seen then return end
        local count=E.duelEffectCount()
        if Spells.cast(E,u,i,target.x,target.y,target) and E.duelEffectCount()==count then
            E.fx(if target==u then "guard" else "burst",u.x,u.y,target.x,target.y,u.t)
        end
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
    if dir.Magnitude>.01 then u.facing=dir.Unit end
    local pos=u.pos
    local desired=V(u.x/scale,pos.Y,(u.y-origin)/scale)+dir*(speed*.1/scale)
    local floor=Map.floor(pos.X,pos.Z,pos.Y,E.broken)
    local y=math.max(floor,pos.Y+.1*u.vy-.35)
    local nextPos=Map.move(pos,V(desired.X,y,desired.Z),E.broken)
    local ground=Map.floor(nextPos.X,nextPos.Z,math.max(pos.Y,y),E.broken)
    u.vy=if y<=ground then 0 else u.vy-7
    place(u,V(nextPos.X,math.max(y,ground),nextPos.Z))
end

local function tick(m)
    local E=m.E
    Economy.step(E,.1)
    for side,t in m.teams do
        local u,v=E.contestants[side],E.contestants[3-side]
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
        if not t.p then
            local diff=v.pos-u.pos
            local horizontal=V(diff.X,0,diff.Z)
            if horizontal.Magnitude>math.max(2,u.range/scale*.75) or not visible(E,u,v) then
                if horizontal.Magnitude>0 then dir=horizontal.Unit end
                if not visible(E,u,v) then act(E,u,v,"jump") end
            end
            act(E,u,v,"attack")
            if E.time>=t.nextCast then
                t.nextCast=E.time+.8
                t.skill=t.skill%math.max(1,#u.abilityCodes)+1
                act(E,u,v,"cast",t.skill)
            end
        end
        move(E,u,dir)
    end
    -- Spell companions can attack, but no lane units or recruitment are active.
    for _,pet in E.units do
        if not pet.summoner or not pet.alive or not pet.inDuel or pet.damage<=0 then continue end
        local v=E.contestants[3-pet.t]
        if not v then continue end
        if not pet.pos then pet.pos=E.contestants[pet.t].pos pet.vy=0 end
        local delta=v.pos-pet.pos
        if delta.Magnitude*scale>pet.range+24 and not pet.building then
            move(E,pet,delta.Unit)
        else
            act(E,pet,v,"attack")
        end
    end
end
local function activate(m,t,index,pos)
    local E=m.E
    local old=E.contestants[t.side]
    if old then
        old.inDuel,old.alive=false,false
        old.channelUntil=0 old.chargeStart=nil
        for _,v in E.units do if v.summoner==old.uid then E.remove(v) end end
    end
    local u=t.heroes[index]
    t.active=index
    E.contestants[t.side]=u
    u.alive,u.inDuel,u.vy=true,true,0
    u.chargeStart=nil
    place(u,pos)
    if old then u.frozenUntil=math.max(u.frozenUntil,E.time+.6) end
    E.fx("blink",u.x,u.y,nil,nil,t.side)
end

local function fight(m)
    m.phase,m.time="fight",300
    m.loot,m.lootItems,m.nextLoot={},{},0
    local E=Engine.new({},"Warmup",nil,function(kind,x,y,x2,y2,side,flight)
        if #m.fx<24 then
            table.insert(m.fx,{kind=kind,flight=if typeof(flight)=="number" then math.clamp(flight,.05,2) else nil,pos=V(x/scale,0,(y-origin)/scale),target=V((x2 or x)/scale,0,((y2 or y)-origin)/scale),side=side})
        end
    end)
    E.duelEffectCount=function() return #m.fx end
    E.broken,E.coverHits=Map.newCover(),{}
    E.coverImpact=function(index,start,point,side,melee)
        if E.broken[index] then
            for _,entries in {m.loot,m.drops or {}} do
                for _,entry in entries do entry.pos=Map.ground(entry.pos,E.broken) end
            end
        end
        if #m.fx<24 then
            table.insert(m.fx,{kind=if melee then "melee" else "bolt",side=side,
                pos=start,target=point,cover=index,hits=E.coverHits[index]})
        end
    end
    m.E=E
    E.contestants,E.duel,E.duelEnd={},true,1e6
    E.heroDuel=function() tick(m) end
    for side,t in m.teams do
        t.nextCast,t.skill,t.swapAt=0,0,0
        for i,old in t.heroes do
            local u=hero(E,t,old.code)
            u.tomes,u.items=old.tomes,old.items
            Economy.gear(E,u)
            u.hp,u.mp,u.alive=u.maxHp,u.maxMp,false
            t.heroes[i]=u
        end
        activate(m,t,1,Map.spawn(side))
    end
end

local function finish(m,winner)
    m.phase,m.winner,m.time="ended",winner,12
end

local function advance(m)
    m.E.step()
    local a,b=m.E.contestants[1],m.E.contestants[2]
    Drops.step(m,.1,a,b,a.pos,b.pos)
    local lost,score={},{}
    for side,t in m.teams do
        local active=t.heroes[t.active]
        score[side]=0
        local nextIndex
        for i,u in t.heroes do
            score[side]+=u.hp/u.maxHp
            if not nextIndex and u.hp>0 then nextIndex=i end
        end
        if not active.alive and not active.revivePos then
            dropGear(m,active)
            if nextIndex then
                activate(m,t,nextIndex,Map.spawn(side))
                t.swapAt=m.E.time+.6
            else lost[side]=true end
        end
    end
    if lost[1] or lost[2] or m.time<=0 then
        finish(m,if score[1]==score[2] then 0 elseif score[1]>score[2] then 1 else 2)
    end
end

local function view(t,now)
    local teamState={name=t.name,gold=t.gold,ready=t.ready,active=t.active,heroes={},swapCd=math.max(0,(t.swapAt or 0)-now)}
    teamState.bag={}
    for i,item in t.bag do teamState.bag[i]=C.items[item.code].name end
    for i,u in t.heroes do
        local h={code=u.code,name=u.name,hp=u.hp,maxHp=u.maxHp,mp=u.mp,maxMp=u.maxMp,pos=u.pos,
            skills={},items={},range=(u.range+24)/scale,melee=u.range<=220,chargeTime=u.duelDesign.chargeTime,charging=u.chargeStart and math.clamp((now-u.chargeStart)/u.duelDesign.chargeTime,0,1),level=u.level,strike=u.strike or 0,facing=u.facing or V(math.cos(u.angle),0,math.sin(u.angle)),attackCd=math.max(0,u.nextHit-now)}
        for j,code in u.abilityCodes do
            local spell=Book[code]
            h.skills[j]={code=code,name=spell and spell.name or code,cd=math.max(0,u.cds[j]-now),rank=u.skills[j]}
        end
        h.itemCodes,h.itemCooldowns={},{}
        for j=1,6 do
            h.itemCodes[j]=u.items[j] and u.items[j].code or ""
            h.itemCooldowns[j]=math.max(0,(u.itemCds[j] or 0)-now)
            h.items[j]=u.items[j] and C.items[u.items[j].code].name or "" end
        teamState.heroes[i]=h
    end
    return teamState
end

local Server={}
function Server.new(queue,event)
    local server,players,matches={},{},{}
    local waiting
    local function send(m)
        local state={phase=m.phase,time=math.max(0,math.ceil(m.time)),winner=m.winner,fx=m.fx,teams={},drops=m.drops}
        state.broken=m.E and m.E.broken
        state.loot=m.loot or {}
        for i,t in m.teams do state.teams[i]=view(t,m.E and m.E.time or 0) end
        for i,t in m.teams do
            if not t.p then continue end
            local packet=table.clone(state)
            packet.side=i
            if m.phase=="draft" then packet.options=t.options packet.shop=shop end
            event:FireClient(t.p,packet)
        end
        m.fx={}
    end
    local function depart(p,restore)
        local m=players[p]
        if not m then return end
        players[p]=nil
        if waiting==m then waiting=nil end
        for side,t in m.teams do
            if t.p==p then
                t.p=nil
                if m.phase~="ended" then finish(m,3-side) end
            end
        end
        if restore and queue.users[p] then
            queue.hub.join(p)
            event:FireClient(p,false)
        end
        for _,t in m.teams do if t.p then send(m) return end end
        matches[m]=nil
    end
    function server:contains(p) return players[p]~=nil end
    function server:leave(p) depart(p,false) end
    function server:input(p,action,a,b)
        local m=players[p]
        if action=="leave" then depart(p,true) return end
        if action=="join" then
            local user=queue.users[p]
            if m or not queue.hub or not user or user.match~=queue.hub or not user.inLobby or user.ticket
                or (queue.cluster and queue.cluster.tickets and queue.cluster.tickets[p]) then return end
            queue.hub.leave(p)
            user.inLobby=nil
            if waiting then
                m=waiting
                waiting=nil
                draft(m,p)
            else
                m={teams={team(p,1)},phase="queue",time=if Studio then 8 else 90,fx={}}
                waiting=m
                matches[m]=true
            end
            players[p]=m
            send(m)
            return
        end
        if not m then return end
        local side=if m.teams[1].p==p then 1 else 2
        local t=m.teams[side]
        t.inputs=(t.inputs or 0)+1
        if t.inputs>10 then return end
        if m.phase=="draft" and not t.ready then
            m.dirty=true
            if action=="pick" then pick(m,t,a)
            elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
            elseif action=="ready" and #t.heroes==3 then
                for _,u in t.heroes do if not allowed(p,u.code) then return end end
                t.ready=true
                if m.teams[3-side].ready then fight(m) end
            end
        elseif m.phase=="fight" then
            local E=m.E
            local u,v=E.contestants[side],E.contestants[3-side]
            if action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="loot" then collect(m,t,u,a)
            elseif action=="charge" then
                if u.alive and not u.chargeStart and math.max(u.stunUntil,u.frozenUntil,u.channelUntil)<=E.time then u.chargeStart=E.time end
            elseif action=="cancel" then u.chargeStart=nil
            elseif action=="move" then
                if type(a)~="number" or type(b)~="number" or not (math.abs(a)<=1.01 and math.abs(b)<=1.01) then return end
                local d=V(a,0,b)
                t.dir,t.expires=d/math.max(1,d.Magnitude),E.time+.3
            elseif action=="swap" then
                if not slot(a) or not t.heroes[a] or a==t.active or t.heroes[a].hp<=0 or not u.alive
                    or math.max(t.swapAt,u.channelUntil,u.frozenUntil,u.stunUntil,u.rootUntil)>E.time then return end
                activate(m,t,a,u.pos)
                t.swapAt=E.time+.6
            else
                act(E,u,v,action,a,if action=="attack" or action=="release" then a else b,true)
            end
        end
    end

    local acc=0
    function server:step(dt)
        acc+=math.min(dt,.5)
        if acc<.1 then return end
        local steps=math.floor(acc*10)
        acc-=steps*.1
        for m in matches do
            for _,t in m.teams do t.inputs=0 end
            local before=math.ceil(m.time)
            for _=1,steps do
                m.time-=.1
                if m.phase=="fight" then advance(m)
                elseif m.time<=1e-7 then
                    if m.phase=="queue" and Studio then
                        waiting=nil
                        draft(m,nil)
                    elseif m.phase=="draft" then
                        for _,t in m.teams do
                            for _,code in Tiers.groups[t.side].Free do
                                if #t.heroes==3 then break end
                                local found=false
                                for _,u in t.heroes do if u.code==code then found=true end end
                                if not found then pick(m,t,code) end
                            end
                            t.ready=true
                        end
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

