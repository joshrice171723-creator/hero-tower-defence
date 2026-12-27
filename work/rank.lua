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
