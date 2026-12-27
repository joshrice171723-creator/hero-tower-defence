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

local function team(p,side)
    local t={p=p,userId=p and p.UserId,side=side,name=p and p.DisplayName or "Practice rival",gold=5000,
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
    u.duelBooks={}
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

local function replaceHero(m,t,index,code)
    if m.phase~="draft" or t.ready or not t.p or not slot(index) or index>3 or index>#t.heroes+1 then return end
    if type(code)~="string" or Tiers.team[code]~=t.side or not allowed(t.p,code) then return end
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
    for _,code in Tiers.groups[t.side].Free do
        if #t.heroes==3 then break end
        local found=false
        for _,u in t.heroes do if u.code==code then found=true end end
        if not found then pick(m,t,code) end
    end
    t.ready=true
end
local function draft(m)
    m.phase,m.time="draft",60
    initDraft(m)
    for i=1,m.size*2 do
        local t=m.teams[i]
        if not t then
            t=team(nil,2-i%2)
            t.slot=i
            t.name="Bot "..i
            m.teams[i]=t
            fill(m,t)
            for j in t.heroes do
                for _,item in {"rhth","I002","I001"} do purchase(m,t,j,item) end
            end
        end
    end
end
local function spawnAt(m,t)
    return Map.spawn(t.side)+V(0,0,(math.ceil(t.slot/2)-(m.size+1)/2)*8)
end

local function place(u,pos)
    u.pos=pos
    u.x,u.y=pos.X*scale,origin+pos.Z*scale
end

local function visible(E,u,v)
    return v.alive and not Spells.hidden(E,v,u) and Map.clear(u.pos+eye,v.pos+eye,E.broken)
end

local function targetFor(E,u,aim)
    local best,score
    local aimed=typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05
    for _,v in E.contestants do
        if v.t==u.t or not v.alive then continue end
        local d=v.pos-u.pos
        local n=d.Magnitude
        local cost=n
        if not visible(E,u,v) then cost+=10000
        elseif aimed and n>.01 then
            local dot=aim.Unit:Dot(d.Unit)
            local angle=math.rad(if u.range<=220 then 28 else 1.6)+math.atan2(2.35,math.max(1,n))
            if dot<math.cos(angle) then cost+=5000 else cost+=(1-dot)*500 end
        end
        if not score or cost<score then best,score=v,cost end
    end
    return best or E.contestants[3-u.t]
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

local function tick(m)
    for i=#m.assists,1,-1 do
        local a=m.assists[i]
        if m.E.time>=a.time then
            table.remove(m.assists,i)
            if a.target.alive and (a.target.pos-a.to).Magnitude<4 and Map.clear(a.from+eye,a.target.pos+eye,m.E.broken) then
                m.E.hit(a.by,a.target,a.power,"attack")
            end
        end
    end
    local E=m.E
    Economy.step(E,.1)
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
    for i,u in E.contestants do
        if not u.alive then continue end
        for j=i+1,#E.contestants do
            local v=E.contestants[j]
            if not v.alive or math.abs(u.pos.Y-v.pos.Y)>4 then continue end
            local diff=u.pos-v.pos
            local flat=V(diff.X,0,diff.Z)
            if flat.Magnitude>=3 then continue end
            local push=(if flat.Magnitude>.001 then flat.Unit else V(1,0,0))*((3-flat.Magnitude)*.5)
            place(u,Map.move(u.pos,u.pos+push,E.broken))
            place(v,Map.move(v.pos,v.pos-push,E.broken))
        end
    end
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
local function activate(m,t,index,pos)
    local E=m.E
    local old=E.contestants[t.slot]
    if old then
        old.inDuel,old.alive=false,false
        old.channelUntil=0 old.chargeStart=nil old.dash=nil old.dashSteps=0
        for _,v in E.units do if v.summoner==old.uid then E.remove(v) end end
    end
    local u=t.heroes[index]
    u.duelSlot=t.slot
    t.active=index
    E.contestants[t.slot]=u
    u.alive,u.inDuel,u.vy=true,true,0
    u.chargeStart=nil
    place(u,pos)
    if old then u.frozenUntil=math.max(u.frozenUntil,E.time+.6) end
    E.fx("blink",u.x,u.y,nil,nil,t.side)
end

local function fight(m)
    m.phase,m.time="fight",0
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
    E.contestants,E.duel,E.duelEnd={},true,math.huge
    m.assists={}
    E.duelPath=function(start,finish,v)
        if not start or not finish or not v.pos then return true end
        return (finish-v.pos).Magnitude<=3 and Map.clear(start+eye,finish+eye,E.broken)
    end
    E.dashFX=function(u,p,q) table.insert(m.fx,{kind="dash",side=u.t,pos=p,target=q}) end
    local resolveHit=E.hit
    function E.hit(a,b,amount,kind,...)
        if b and b.guardUntil and E.time<b.guardUntil and b.alive and b.inDuel
            and a and a.pos and a.t~=b.t and amount>0 and kind~="pure" then
            local delta=a.pos-b.pos
            local flat=V(delta.X,0,delta.Z)
            if flat.Magnitude>.01 and b.guardDir:Dot(flat.Unit)>=.5 then
                if not b.guardFlash and #m.fx<40 then
                    b.guardFlash=true
                    b.returnTarget,b.returnUntil=a,E.time+1.55
                    table.insert(m.fx,{kind="blocked",source=b.duelSlot,pos=b.pos,dir=b.guardDir})
                end
                return 0
            end
        end
        return resolveHit(a,b,amount,kind,...)
    end
    E.duelContact=function(a,b,n,critical)
        local t=a.duelSlot and m.teams[a.duelSlot]
        if not t or not b.pos then return end
        t.combo=if t.lastHit and E.time-t.lastHit<1.45 then t.combo+1 else 1
        t.lastHit=E.time
        t.totalDamage=(t.totalDamage or 0)+n
        if b.hp<=0 then t.knockouts=(t.knockouts or 0)+1 end
        local counter=a.returnTarget==b and E.time<=a.returnUntil and a.inDuel and n>0
        if counter then a.returnTarget=nil end
        if #m.fx<40 then table.insert(m.fx,{kind="contact",counter=counter,source=a.duelSlot,target=b.pos,name=b.name,amount=n,critical=critical==true,chain=t.combo,ko=b.hp<=0}) end
    end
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
        activate(m,t,1,spawnAt(m,t))
        if t.left then
            t.out=true
            for _,h in t.heroes do h.alive,h.inDuel,h.hp=false,false,0 end
        end
    end
end

local Players=game:GetService("Players")
local Rank={}
local history={}
local storage
local inStudio=game:GetService("RunService"):IsStudio()
if not inStudio then
    local ok,db=pcall(function() return game:GetService("DataStoreService"):GetDataStore("HeroDuel_Level_v1") end)
    if ok then storage=db end
end
local function fresh()
    return {level=1,peak=1,rating=1500,results={},played=0}
end
local function show(p,r)
    if not p or not p.Parent then return end
    p:SetAttribute("DuelLevel",r.level)
    p:SetAttribute("DuelPeak",r.peak)
end
local function loadPlayer(p)
    local id=p.UserId
    if history[id] then show(p,history[id]) return end
    local ok,r=inStudio,nil
    if storage then
        for i=1,3 do
            ok,r=pcall(storage.GetAsync,storage,"user_"..id)
            if ok then break end
            task.wait(i)
        end
    end
    if not ok then p:SetAttribute("DuelRankUnavailable",true) return end
    history[id]=history[id] or r or fresh()
    show(p,history[id])
end
Players.PlayerAdded:Connect(loadPlayer)
for _,p in Players:GetPlayers() do task.spawn(loadPlayer,p) end
function Rank.apply(old,key,score,expected)
    local r=old or fresh()
    if table.find(r.results,key) then return r end
    local delta=score-expected
    r.rating+=math.floor(32*delta+.5)
    local step=if score==.5 then 0 elseif score==1 then (if expected<.3 then 2 else 1) else -1
    r.level=math.clamp(r.level+step,1,100)
    r.peak=math.max(r.peak,r.level)
    r.played+=1
    table.insert(r.results,key)
    if #r.results>64 then table.remove(r.results,1) end
    return r
end
local pending=0
local function save(id,key,score,expected)
    pending+=1
    task.spawn(function()
        local function update(r) return Rank.apply(r,key,score,expected) end
        local ok,r=false,nil
        if inStudio then ok,r=true,update(history[id])
        elseif storage then
            for i=1,5 do
                ok,r=pcall(storage.UpdateAsync,storage,"user_"..id,update)
                if ok then break end
                task.wait(i)
            end
        end
        if ok and r then
            if not history[id] or r.played>=history[id].played then history[id]=r end
            show(Players:GetPlayerByUserId(id),history[id])
        else warn("Duel Level save unavailable",id,key) end
        pending-=1
    end)
end
game:BindToClose(function()
    local deadline=os.clock()+22
    while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
function Rank.ready(p) return history[p.UserId]~=nil end
function Rank.finish(m,winner)
    if not m.ranked or m.scored or m.phase~="fight" then return end
    m.scored=true
    local key=game:GetService("HttpService"):GenerateGUID(false)
    local avg={0,0}
    for _,t in m.teams do
        if not t.userId or not history[t.userId] then return end
        avg[t.side]+=history[t.userId].rating/m.size
    end
    for _,t in m.teams do
        local expected=1/(1+10^((avg[3-t.side]-avg[t.side])/400))
        local score=if t.left then 0 elseif winner==0 then .5 elseif t.side==winner then 1 else 0
        save(t.userId,key,score,expected)
    end
end

local function finish(m,winner)
    Rank.finish(m,winner)
    m.phase,m.winner,m.time="ended",winner,12
end

local function advance(m)
    m.E.step()
    local a,b=m.E.contestants[1],m.E.contestants[2]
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
    if remaining[1]==0 or remaining[2]==0 then
        finish(m,if remaining[1]==remaining[2] then 0 elseif remaining[1]>0 then 1 else 2)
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

local Commerce=require(script.Parent.Commerce)
local store
if not Studio then
    pcall(function() store=game:GetService("DataStoreService"):GetDataStore("HTD_DuelPresets_v1") end)
end
local profiles,editors={},{}
local function capture(t)
    local build={side=t.side,heroes={},bag={}}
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
    if not build or build.side~=t.side or #build.heroes~=3 then return false end
    local temp=team(t.p,t.side)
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
            if seen[h.code] or Tiers.team[h.code]~=t.side or not allowed(t.p,h.code) then return false end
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
    t.heroes,t.bag,t.gold=temp.heroes,temp.bag,temp.gold
    return true
end
local function annotate(packet,t)
    local f=profiles[t.p]
    packet.presets={}
    packet.message=f and f.message or ""
    packet.slotSale=Commerce.slotProduct~=nil
    if not f or not f.row then return end
    for i=1,f.row.count do
        local b=f.row.slots[tostring(i)]
        local names={}
        if b then
            for _,h in ipairs(b.heroes) do table.insert(names,C.units[h.code] and C.units[h.code].name or "?") end
        end
        packet.presets[i]={side=b and b.side or 0,label=table.concat(names," / ")}
    end
end

function Server.new(queue,event)
    local server,players,matches={},{},{}
    local waiting={}

    local function display(p)
        local m=editors[p]
        if not m then
            if players[p] then players[p].dirty=true end
            return
        end
        local t=m.owner
        local packet={editor=true,phase="draft",time=0,side=t.side,teams={},options=t.options,shop=shop,fx={},loot={}}
        packet.teams[t.side]=view(t,m.E.time)
        packet.teams[3-t.side]={name="",heroes={},bag={}}
        annotate(packet,t)
        event:FireClient(p,packet)
    end
    local function profile(p)
        if profiles[p] then return profiles[p] end
        local f={message="Loading presets…",nextSave=0}
        profiles[p]=f
        task.defer(function()
            local ok,row=pcall(function()
                if Studio then return nil end
                return store:GetAsync(tostring(p.UserId))
            end)
            if profiles[p]~=f or f.row then return end
            if ok then
                f.row=row or {slots={},count=1}
                f.message=Studio and "Studio presets last for this session." or ""
            else
                f.message="Preset storage unavailable. Rejoin to retry."
            end
            display(p)
        end)
        return f
    end
    Commerce.onSlot=function(id,row)
        local p=game.Players:GetPlayerByUserId(id)
        if p and profiles[p] then
            profiles[p].row=row
            profiles[p].message="Extra preset unlocked."
            display(p)
        end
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
            f.busy,f.message,f.nextSave=true,"Saving…",os.clock()+6
            task.defer(function()
                local ok,row=pcall(function()
                    local function write(old)
                        old=old or {slots={},count=1}
                        if i>old.count then return nil end
                        old.slots[key]=build
                        return old
                    end
                    if Studio then return write(f.row) end
                    return store:UpdateAsync(tostring(p.UserId),write)
                end)
                f.busy=false
                if ok and row then
                    if f.row.count<=row.count then f.row=row else f.row.slots[key]=build end
                    f.message="Saved preset "..i..(Studio and " for this session." or ".")
                else f.message="Save failed. Try again." end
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
        if action=="changeFaction" then m.owner=team(p,3-t.side) initDraft(m)
        elseif action=="pick" then pick(m,t,a)
        elseif action=="replace" then replaceHero(m,t,a,b)
        elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
        elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
        else presets(p,m,t,action,a) end
        display(p)
    end

    local function send(m)
        local state={phase=m.phase,time=math.max(0,math.ceil(m.time)),winner=m.winner,fx=m.fx,teams={},drops=m.drops}
        state.broken=m.E and m.E.broken
        state.loot=m.loot or {}
        state.size,state.ranked,state.roster=m.size,m.ranked,{}
        state.fighters,state.remaining={},{0,0}
        for i,t in m.teams do
            state.roster[i]=t.name
            state.scores=state.scores or {} state.scores[i]={side=t.side,k=t.knockouts or 0,points=100*(t.knockouts or 0)+math.floor((t.totalDamage or 0)/100)}
            if m.phase=="queue" then continue end
            local info=view(t,m.E and m.E.time or 0)
            state.teams[i]=info
            if m.phase=="fight" then
                local h=info.heroes[info.active]
                state.fighters[i]={code=h.code,pos=h.pos,facing=h.facing,strike=h.strike,
                    side=t.side,name=h.name,playerName=t.name ,charging=h.charging,out=t.out or false,hp=h.hp,maxHp=h.maxHp,charging=h.charging}
                if not t.out then state.remaining[t.side]+=1 end
            end
        end
        for i,t in m.teams do
            if not t.p then continue end
            local packet=table.clone(state)
            packet.side,packet.slot=t.side,i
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
    end
    local function depart(p,restore)
        local m=players[p]
        if not m then return end
        players[p]=nil
        for i,t in m.teams do
            if t.p~=p then continue end
            if m.phase=="queue" then
                table.remove(m.teams,i)
                for k,entry in m.teams do
                    local fresh=team(entry.p,2-k%2)
                    fresh.slot=k
                    m.teams[k]=fresh
                end
                if #m.teams==0 then waiting[m.key]=nil end
            else
                t.p=nil
                if m.phase=="ended" then break end
                t.left=true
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
            queue.hub.join(p)
            event:FireClient(p,false)
        end
        for _,t in m.teams do if t.p then send(m) return end end
        matches[m]=nil
    end
    function server:contains(p) return editors[p]~=nil or players[p]~=nil end
    function server:leave(p) editors[p],profiles[p]=nil,nil depart(p,false) end
    function server:input(p,action,a,b)

        if action=="join" then

            if b==true and not Rank.ready(p) then return end
        end
        if editors[p] or action=="presets" then edit(p,action,a,b) return end
        local m=players[p]
        if action=="leave" then depart(p,true) return end
        if action=="join" then
            local user=queue.users[p]
            if m or not queue.hub or not user or user.match~=queue.hub or not user.inLobby or user.ticket
                or (queue.cluster and queue.cluster.tickets and queue.cluster.tickets[p]) then return end
            queue.hub.leave(p)
            user.inLobby=nil
            local size=if a==2 or a==3 or a==5 then a else 1
            local ranked=b==true
            local key=size+(if ranked then 10 else 0)
            m=waiting[key]
            if not m then
                m={teams={},phase="queue",time=if Studio then 8 else 20,fx={},key=key,size=size,ranked=ranked}
                waiting[key]=m
                matches[m]=true
            end
            local i=#m.teams+1
            local entry=team(p,2-i%2)
            entry.slot=i
            m.teams[i]=entry
            if i==size*2 then
                waiting[key]=nil
                draft(m)
            end
            players[p]=m
            send(m)
            return
        end
        if not m then return end
        local t
        for _,entry in m.teams do if entry.p==p then t=entry break end end
        if not t then return end
        local side=t.side
        t.inputs=(t.inputs or 0)+1
        if t.inputs>10 then return end
        if m.phase=="draft" and not t.ready then
            m.dirty=true
            if action=="savePreset" or action=="loadPreset" or action=="extraSlot" then presets(p,m,t,action,a)
            elseif action=="pick" then pick(m,t,a)
            elseif action=="replace" then replaceHero(m,t,a,b)
            elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
            elseif action=="ready" and #t.heroes==3 then
                for _,u in t.heroes do if not allowed(p,u.code) then return end end
                t.ready=true
                for _,entry in m.teams do if not entry.ready then return end end
                fight(m)
            end
        elseif m.phase=="fight" then
            local E=m.E
            local u=E.contestants[t.slot]
            if t.out or not u.alive then return end
            if (u.guardUntil or 0)>E.time and action~="move" and action~="cancel" then return end
            local v=targetFor(E,u,if action=="attack" or action=="release" then a else b)
            if action=="stash" or action=="equip" then transfer(m,t,action,a,b)
            elseif action=="loot" then collect(m,t,u,a)
            elseif action=="guard" then
                if E.time<(t.guardAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time
                    or (u.dashSteps or 0)>0 or typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                local flat=V(a.X,0,a.Z)
                if flat.Magnitude<.05 then return end
                t.guardAt=E.time+3.5
                u.guardUntil,u.guardDir,u.guardFlash,u.chargeStart=E.time+.55,flat.Unit,false,nil
                if #m.fx<40 then table.insert(m.fx,{kind="guard",source=t.slot,pos=u.pos,dir=u.guardDir}) end
            elseif action=="dash" then
                if E.time<(t.dashAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil,u.rootUntil)>E.time then return end
                local dir=t.dir
                if dir.Magnitude<.1 or t.expires<E.time then
                    if typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                    dir=V(a.X,0,a.Z)
                end
                if dir.Magnitude<.1 then return end
                t.dashAt=E.time+3
                u.dash=dir.Unit*4 u.dashSteps=2
            elseif action=="assist" then
                if (a~=1 and a~=2) or (t.assistAt or 0)>E.time or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time then return end
                local partner=t.heroes[(t.active-1+a)%3+1]
                if not partner or partner.hp<=0 or not visible(E,u,v) then return end
                local diff=v.pos-u.pos
                if diff.Magnitude>math.max(16,(partner.range+24)/scale) then return end
                if typeof(b)~="Vector3" or not (math.abs(b.Magnitude-1)<.05) or (diff.Magnitude>.1 and b:Dot(diff.Unit)<.91) then return end
                t.assistAt=E.time+9
                local offset=V(-diff.Z,0,diff.X)
                local pos=Map.move(u.pos,u.pos+(if offset.Magnitude>.1 then offset.Unit*3 else V(3,0,0)),E.broken)
                table.insert(m.fx,{kind="assist",side=u.t,code=partner.code,pos=pos,target=v.pos})
                local start=pos
                local at=v.pos
                table.insert(m.assists,{from=start,to=at,by=u,target=v,power=partner.damage*.8,time=E.time+.3})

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
                if m.phase=="queue" and m.ranked then break end
                if m.phase~="fight" then m.time-=.1 end
                if m.phase=="fight" then advance(m)
                elseif m.time<=1e-7 then
                    if m.phase=="queue" then
                        waiting[m.key]=nil
                        draft(m)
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

