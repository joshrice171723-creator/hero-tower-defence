local Map=require(game.ReplicatedStorage.Shared.DuelMap)
local Drops={}
local rng=Random.new()
local function consume(u,kind,now)
    if not u.alive or u.hp<=0 then return false end
    if kind=="health" and u.hp<u.maxHp then
        u.hp=math.min(u.maxHp,u.hp+math.ceil(u.maxHp*.22))
    elseif kind=="mana" and u.mp<u.maxMp then
        u.mp=math.min(u.maxMp,u.mp+math.ceil(u.maxMp*.3))
    elseif kind=="focus" then
        local changed=false
        for i,at in u.cds do
            if at>now then u.cds[i]=math.max(0,at-3) changed=true end
        end
        if not changed then return false end
    else return false end
    return true
end
function Drops.step(m,dt,a,b,p,q)
    local drops=m.drops or {}
    m.drops=drops
    m.nextDrop=(m.nextDrop or 0)-dt
    if m.nextDrop<=0 and #drops<5 then
        local sites={}
        for i,site in Map.pickups do
            local at=Map.ground(site,m.E.broken)
            local occupied=false
            for _,u in m.E.contestants do
                if u.alive and (at-u.pos).Magnitude<10 then occupied=true break end
            end
            if occupied then continue end
            local free=true
            for _,d in drops do if d.id==i then free=false end end
            if free then table.insert(sites,i) end
        end
        if #sites>0 then
            local i=sites[rng:NextInteger(1,#sites)]
            local kinds={"health","mana","health","mana","focus"}
            table.insert(drops,{id=i,pos=Map.ground(Map.pickups[i],m.E.broken),kind=kinds[rng:NextInteger(1,5)],ttl=38})
        end
        m.nextDrop=if #drops<3 then 1.4 else rng:NextNumber(6,10)
    end
    for i=#drops,1,-1 do
        local d=drops[i]
        d.ttl-=dt
        local nearby={}
        for _,u in m.E.contestants do
            if u.alive and (u.pos-d.pos).Magnitude<=3 then table.insert(nearby,u) end
        end
        table.sort(nearby,function(x,y) return (x.pos-d.pos).Magnitude<(y.pos-d.pos).Magnitude end)
        for _,u in nearby do
            if (u.pos-d.pos).Magnitude<=3 and Map.clear(u.pos+Vector3.yAxis,d.pos+Vector3.yAxis,m.E.broken) and consume(u,d.kind,m.E.time) then
                table.insert(m.fx,{kind=d.kind,pos=d.pos,target=d.pos,side=u.t})
                d.ttl=0 break
            end
        end
        if d.ttl<=0 then table.remove(drops,i) end
    end
end
return Drops

