-- Bots use the same inventory, shop radius, stock and currency checks as players.
local C = require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Economy = require(script.Parent.Economy)
local Motion = require(script.Parent.Motion)
local Rules = require(game:GetService("ReplicatedStorage").Shared.ShopRules)
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local BotOrders = {}
local upgrade = {"hpea","hsor"}
local citadel = {"nC15","nC16"}
local books = {str="tst2",int="tin2",agi="tdx2"}

local function available(E,shop,code)
    local d = C.units[code]
    local q = shop.stockTimers and shop.stockTimers[code]
    if not q or #q<d.stock then return true end
    return q[#q-d.stock+1]<=E.time
end

-- All of these shops are fixed at map creation. Cache only these fixed positions.
local function stores(E,t)
    local team=E.teams[t]
    if team.botStores then return team.botStores end
    local s={}
    for _,shop in E.units do
        local id=shop.code
        if shop.t==t and id==citadel[t] then s.base=shop
        elseif shop.t==t and id=="nC05" and shop.x==Layout.halls[t].x+128 then s.hall=shop
        elseif id=="ngme" and Layout.zone(shop.x,shop.y)==t then s.books=shop
        elseif id=="n006" then s.forge=shop
        elseif id=="nC12" then s.outfit=shop end
    end
    team.botStores=s
    return s
end

local function near(u,shop)
    return shop and shop.alive and (shop.x-u.x)^2+(shop.y-u.y)^2<=600^2
end

local function acquire(E,u,shop,list)
    if not near(u,shop) then return false end
    for _,code in list do
        local d=C.items[code] or C.units[code]
        if u.gold<d.cost or u.wood<d.wood then continue end
        local owned=false
        if C.items[code] then
            for _,it in u.items do
                if it.code==code then owned=true break end
            end
        end
        if not owned and Economy.buy(E,u,code,shop.uid) then return true end
    end
    return false
end

local function release(E,u)
    local team=E.teams[u.t]
    if team.botBuyer==u.uid then team.botBuyer=nil end
    u.botTrip=nil
end

local function goHome(E,u,priority)
    u.distGoal,u.stage=nil,nil
    -- Stand between the citadel, elixir stall and the closest recruitment hall.
    E.move(u,Layout.start(u.t))
    if not u.goal then
        u.nextTrip=E.time+30
        return false
    end
    if priority then E.teams[u.t].botBuyer=u.uid end
    local deadline=E.time+52
    u.botTrip=deadline
    u.nextTrip=E.time+80+(u.uid%5)*4
    E.after(52,function()
        if u.botTrip~=deadline then return end
        release(E,u)
        if u.alive and not u.inDuel and u.manual and u.goal then Motion.reset(u) end
    end)
    return true
end

function BotOrders.think(E,u,v)
    if E.duel or u.inDuel or not u.alive or not u.bot or u.transit then return false end
    if u.botTrip then
        if u.goal and u.manual then return true end
        release(E,u)
    end
    if (u.nextShopCheck or 0)>E.time then return false end
    u.nextShopCheck=E.time+1
    local s=stores(E,u.t)
    local team=E.teams[u.t]
    local id=upgrade[u.t]
    local budget=C.units[id].cost
    local canUpgrade=team.tier<10 and s.base and s.base.alive and available(E,s.base,id)
    local home=near(u,s.base)
    if home and canUpgrade and u.gold>=budget and Economy.buy(E,u,id,s.base.uid) then
        u.nextTrip=E.time+60
        u.distGoal,u.stage=nil,nil
        return true
    end

    -- One hero saves toward the next army rank. Other heroes can maintain pressure.
    local saver=nil
    if canUpgrade then
        for _,h in E.heroes do
            if h.t==u.t and h.bot and h.alive and (not saver or h.gold>saver.gold) then saver=h end
        end
    end
    local reserved=canUpgrade and (u==saver or u.gold>=budget) and not team.botBuyer
    if home then
        if reserved or u.gold<80 or (u.nextOrder or 0)>E.time then return false end
        local orders
        if E.time>=Rules.late then orders={"n005","n00G","ogru","nhea"}
        elseif E.time>=Rules.siege then orders={"n000","n00G","h009","ogru"}
        elseif E.time>=Rules.first then orders={"n00G","nvlk","hmtm","n007"}
        else orders={"nvlk","hmtm","n007"} end
        local success=acquire(E,u,s.hall,orders)
            or acquire(E,u,s.base,{"e000","e006"})
            or acquire(E,u,s.books,{"I000",books[C.units[u.code].primary]})
        u.nextOrder=E.time+(success and 25 or 5)
        return success
    end

    if not reserved and u.gold>=125 and (u.nextGear or 0)<=E.time then
        local bought=acquire(E,u,s.outfit,{"bspd","I001","rde4"})
            or acquire(E,u,s.forge,{"I004","I002","I007","rhth","I003","I00C"})
        if bought then u.nextGear=E.time+18 return true end
    end
    if (u.nextTrip or 0)>E.time or E.nextDuel-E.time<20 then return false end
    if v and (v.building or u.hp>u.maxHp*.35) then return false end
    if reserved and u.gold>=budget then return goHome(E,u,true) end
    if not reserved and u.gold>=750 and (not v or u.hp<u.maxHp*.35) then
        return goHome(E,u,false)
    end
    return false
end

return BotOrders

