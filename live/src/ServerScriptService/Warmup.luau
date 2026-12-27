-- Disposable 03J combat instance. There are no shops, waves, rewards or duels here.
local Players=game:GetService("Players")
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Engine=require(script.Parent.Engine)
local Motion=require(script.Parent.Motion)
local Economy=require(script.Parent.Economy)
local Spells=require(script.Parent.Spells)
local Access=require(script.Parent.HeroAccess)
local Warm={}
Warm.__index=Warm
local function bound(x,y)
    return math.clamp(x,-240,1040),math.clamp(y,-2000,-880)
end
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1e7 end
function Warm.new()
    local self=setmetatable({actors={},fx={}},Warm)
    local function note(msg,u)
        if u and u.player and self.actors[u.player]==u then self.note(u.player,msg) end
    end
    local function fx(key,x,y,x2,y2,t,flight)
        if #self.fx<32 then table.insert(self.fx,{key,x,y,x2 or x,y2 or y,t or 0,flight}) end
    end
    local world=Engine.new({},"Warmup",note,fx)
    self.E=world
    world.nextDuel=nil
    local kill=world.kill
    function world.kill(v,source)
        if not v.player then return kill(v,source) end
        if not v.alive or world.units[v.uid]~=v or world.time<v.invulnUntil then return end
        v.alive,v.hp,v.respawnAt=false,0,world.time+2
        v.deaths+=1
        Motion.reset(v)
        -- Remove the old actor now. Late missiles cannot damage the replacement.
        world.units[v.uid]=nil
        local attacker=source and (world.units[source.summoner] or source)
        if attacker and attacker.player and self.actors[attacker.player]==attacker and attacker.t~=v.t then
            attacker.kills+=1
            world.teams[attacker.t].kills+=1
        end
        fx("fall",v.x,v.y,v.x,v.y,v.t)
    end
    return self
end
function Warm:remove(p)
    local u=self.actors[p]
    if not u then return end
    self.actors[p]=nil
    self.E.remove(u)
    table.remove(self.E.heroes,table.find(self.E.heroes,u))
    for _,v in self.E.units do
        if v.summoner==u.uid then self.E.remove(v) end
    end
end
function Warm:spawn(p,seat,previous)
    local E=self.E
    local u=E.spawn(seat.code,seat.t,seat.t==1 and -100 or 900,-1840+(seat.spawn-1)*200)
    self.actors[p]=u
    u.player,u.name=p,p.DisplayName
    Economy.spawned(E,u)
    u.gold,u.wood=0,0
    u.level,u.skillPoints=6,6
    E.recalc(u)
    for i,id in ipairs(u.abilityCodes) do
        if u.skills[i]==0 and C.spells[id] then Spells.learn(E,u,i) end
    end
    u.skillPoints=0
    u.hp,u.mp=u.maxHp,u.maxMp
    u.invulnUntil=E.time+2
    u.spawnShield,u.protected=u.invulnUntil,true
    if previous then u.kills,u.deaths=previous.kills,previous.deaths end
    u.token=game:GetService("HttpService"):GenerateGUID(false)
end
function Warm:step(room)
    local E=self.E
    for p,u in self.actors do
        local seat=room:find(p.UserId)
        if not seat or not seat.warming or seat.code~=u.code or seat.t~=u.t
            or not Access.allowed(seat.id,seat.code,seat.pen,room.mode=="Enemy") then self:remove(p) end
    end
    for _,seat in room.players do
        if seat.choice==nil or not seat.warming or seat.selecting or not seat.code then continue end
        local p=Players:GetPlayerByUserId(seat.id)
        if not p or not Access.allowed(seat.id,seat.code,seat.pen,room.mode=="Enemy") then continue end
        local u=self.actors[p]
        if not u then self:spawn(p,seat)
        elseif not u.alive and u.respawnAt<=E.time then
            self:remove(p)
            self:spawn(p,seat,u)
        elseif u.goal and u.goal.steerUntil and u.goal.steerUntil<=E.time then Motion.reset(u) end
    end
    if not next(self.actors) then return false end
    for _,actor in self.actors do
        if actor.spawnShield and actor.spawnShield<=E.time then actor.spawnShield,actor.protected=nil,nil end
    end
    E.step()
    local extras=0
    for _,u in E.units do
        u.x,u.y=bound(u.x,u.y)
        if not u.player then
            u.noLane=true
            extras+=1
            if extras>24 then E.remove(u) end
        end
    end
    return true
end
local function engage(u)
    if not u.spawnShield then return end
    if u.invulnUntil==u.spawnShield then u.invulnUntil=0 end
    u.spawnShield,u.protected=nil,nil
end
function Warm:order(p,token,op,a,b,c,d)
    local E,u=self.E,self.actors[p]
    if not u or not u.alive or u.token~=token or u.frozenUntil>E.time or u.stunUntil>E.time then return end
    if op=="move" and finite(a) and finite(b) then E.move(u,bound(a,b))
    elseif op=="steer" and finite(a) and finite(b) then
        local len=math.sqrt(a*a+b*b)
        if len==0 then
            if u.goal and u.goal.steerUntil then Motion.reset(u) end
        elseif len<=1.415 and u.channelUntil<=E.time then
            E.move(u,bound(u.x+128*a/len,u.y+128*b/len))
            if u.goal then u.goal.steerUntil=E.time+.35 end
        end
    elseif op=="stop" then Motion.reset(u) u.channelUntil=0
    elseif op=="attack" and finite(a) then
        local v=E.units[a]
        if not u.noAttack and v and not v.selecting and E.canAttack(u,v) then
            engage(u)
            E.attack(u,v)
        end
    elseif op=="cast" and finite(a) and a%1==0 and a>=1 and a<=6 and finite(b) and finite(c) then
        local target=finite(d) and E.units[d] or nil
        if target and not E.visible(u,target) then return end
        local x,y=bound(b,c)
        if Spells.cast(E,u,a,x,y,target) then engage(u) end
    end
end
function Warm:view(p,room,info,ownerView,Frame)
    local E,u=self.E,self.actors[p]
    if not u then return end
    local seat=room:find(p.UserId)
    if not seat or not seat.warming then return end
    local heroes,excluded,teams={},{},{}
    local visible,art={},{}
    for _,v in E.units do
        if not E.visible(u,v) then excluded[v.uid]=true
        elseif v.t==u.t then
            local mask=Spells.artMask(v,E.time,art)
            if mask~=0 then art[tostring(v.uid)]=mask end
        elseif v.alive and not v.selecting then visible[v.uid]=true end
    end
    for _,v in E.heroes do
        if not excluded[v.uid] then
            table.insert(heroes,{uid=v.uid,name=v.name,code=v.code,t=v.t,level=v.level,hp=v.hp,maxHp=v.maxHp,
                kills=v.kills,deaths=v.deaths,alive=v.alive})
        end
    end
    for i,t in E.teams do teams[i]={tier=1,route=2,kills=t.kills,score=t.kills,guardians=0} end
    local counts={0,0}
    for _,s in room.players do if s.choice~=nil then counts[s.t]+=1 end end
    return {players=room.players,phase="fight",time=E.time,mode="Warmup",self=ownerView(u,visible,E),artFlags=art,shops={},queue=info,
        warmup={token=u.token,ready=seat.ready,sun=counts[1],moon=counts[2],left=math.ceil(room.remaining)},
        heroes=heroes,teams=teams,duel=false},Frame.encode(E.units,excluded)
end
return Warm
