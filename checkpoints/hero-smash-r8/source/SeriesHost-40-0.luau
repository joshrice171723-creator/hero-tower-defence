local Routes=require(game:GetService("ReplicatedStorage").Shared.AtlasRoutes)
-- Arena V2. Independent server-authoritative roads, matchmaking and weekly tournament.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
Players.CharacterAutoLoads = false
local S = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local bus = S:WaitForChild("SeriesEvent")
local root = script.Parent
local C = require(S.ArenaConfig)
local deployment = require(S.Deployment)
local layout = require(S.HubLayout)
-- Private normal menu-first candidate. Setting this reviewed Shared flag
-- to false restores the archived plaza branch without deleting any source.
local menuFirst = S:GetAttribute("SmashMenuFirst") ~= false
local Access = require(root.HeroAccess)
local Commerce = require(root.Commerce)
local Music = require(root.MusicPrefs)
local Progress = require(root.ArenaProgress)
local Queue = require(root.ArenaQueue)
local Cup = require(root.ArenaCup)
local Repo = require(root.ArenaRepository)
local Matches = require(root.ArenaMatches)
local P = Progress.new(C, require(S.HeroTiers), Cup, Music)
local scores = require(root.Scores).new()
local combat = require(root.ArenaCombat).new()
local tower = require(root.ArenaTower).new()
local sessions = {}
local maps = Random.new()
local closing = false
local live = not Run:IsStudio() and deployment.enabled == true
    and game.GameId == deployment.universe and game.PlaceId == deployment.lobby
-- Non-deployed QA sessions exercise matchmaking entirely in memory.
local public = not live or game.PrivateServerId == ""
local function now() return workspace:GetServerTimeNow() end
local function guid() return Http:GenerateGUID(false) end
local function tell(p, ...)
    if p.Parent == Players and not closing then bus:FireClient(p, ...) end
end
local function send(p, op, payload) tell(p, "v2", op, payload) end
local function notify(p, message) send(p, "error", {message = message}) end
local function stage(p, name)
    local u = sessions[p]
    if not u then return end
    u.state, u.dx, u.dy, u.walkUntil = name, 0, 0, 0
    p:SetAttribute("CircuitStage", name)
end

local modes = {"Duel", "Ringout", "Slayer", "Tower"}
local function stats(data)
    local out = {}
    for i, name in modes do out[name] = {played = data.plays[i], wins = data.wins[i]} end
    return out
end
local function boards()
    local view = scores:view()
    view.scopes = view.scopes or {}
    for _, entry in view.Tower do entry.best = entry.wins end
    return view
end

-- These are the only account adapters. In Studio even acquiring a live store is prohibited.
local io = {guid = guid, now = os.time, wait = task.wait, spawn = task.spawn, report = warn}
if live then
    local db = game:GetService("DataStoreService")
    local function deferred(name)
        local ref
        local function store()
            if not ref then ref = db:GetDataStore(name) end
            return ref
        end
        return {
            GetAsync = function(_, key) return store():GetAsync(key) end,
            UpdateAsync = function(_, key, transform) return store():UpdateAsync(key, transform) end,
        }
    end
    io.db = deferred("HWA_ArenaProfiles_v2")
    io.legacy = deferred("HeroDuel_Circuit_v1")
    io.seasons = deferred("HWA_TournamentWeeks_v2")
    scores:enable(deployment)
end
function io.committed(id, data) scores:index(id, stats(data)) end
local repo = Repo.new(io, P, Progress.copy, Cup)

local function snapshot(p)
    local u = sessions[p]
    if not u or not repo:usable(u.account) then return end
    local data = u.account.data
    local week = Cup.week(os.time())
    local state = P.state(data, week, repo:board(week), p.UserId, Access.view(p))
    state.shop=Commerce.shopView(data,state.owned)
    if P.progressView then state.progress=P.progressView(data,state.owned) end
    if P.dailyView then state.daily=P.dailyView(data,os.time()) end
    state.endgame=P.endgameView(data,os.time())
    state.endgame.unlocked=C.endgameUnlocked(data)
    state.endgame.modesAvailable=S:GetAttribute("SmashSoloEndgameUIReady") == true
    state.endgame.masteryAvailable=true
    state.endgame.challengeAvailable=false
    state.endgame.modes={}
    for _,key in {"boss","survival"} do
        local def=C.endgame(key)
        state.endgame.modes[key]={name=def.name,stage=def.stage,tier=def.tier,waves=#def.heroes,
            xpPerWave=def.xpPerWave,timeLimit=def.timeLimit,heroes=table.clone(def.heroes)}
    end
    local roads = 0
    for i, name in modes do
        if C.unlocked(data, i) then roads += 1 end
        scores.bins[name][p.UserId] = {id = p.UserId, tag = p.DisplayName,
            wins = data.wins[i], played = data.plays[i]}
    end
    state.roads, state.sessionOnly, state.rated = roads, not live, public
    state.menuFirst = menuFirst
    state.scenarioPreview=not live
    -- Existing archived menu/card helpers still call C.level(state). Give
    -- them only the public campaign XP contribution, never commerce receipts.
    state.commerce = {campaignXp = state.progress and state.progress.smashCampaignXP or 0,endgame={xp=state.progress and state.progress.smashSoloXP or 0}}
    u.level, u.avatar, u.easyCleared = state.level, state.avatar, roads == C.routeCount
    if u.state=="lobby" then p:SetAttribute("ArenaMatchKind",nil) end
    p:SetAttribute("ArenaAvatar", state.avatar)
    p:SetAttribute("ArenaRoads", roads)
    p:SetAttribute("CombatLevel", state.level)
    p:SetAttribute("CircuitLevel", state.level)
    p:SetAttribute("CircuitXP", state.level * 100)
    p:SetAttribute("CircuitRuns", 0)
    p:SetAttribute("LoadoutsOpen", true)
    send(p, "state", state)
    return state
end

local function grantShopPass(p,row)
    local u=sessions[p]
    if not live or not u or not repo:usable(u.account) then return end
    if P.grantShop(u.account.data,row) then
        repo:changed(u.account,true)
        snapshot(p)
    end
end

if live then
    Commerce.onShopPass=grantShopPass
    Commerce.onCatalog=function()
        for p,u in sessions do if u.state=="lobby" then snapshot(p) end end
    end
    function Commerce.onShopReceipt(receipt,row)
        local pending=Enum.ProductPurchaseDecision.NotProcessedYet
        local granted=Enum.ProductPurchaseDecision.PurchaseGranted
        local id,user=receipt.PurchaseId,receipt.PlayerId
        if type(id)~="string" or #id<1 or #id>96 or not Progress.int(user,1,2^53-1) then return pending end
        local p=Players:GetPlayerByUserId(user)
        local u=p and sessions[p]
        local h=u and u.account
        if not repo:usable(h) then return pending end
        if repo:paidReceipt(h,id,row.key) then return granted end
        local c=h.data.commerce
        if c and c.receipts[id] and c.receipts[id]~=row.key then return pending end
        if not c or not c.receipts[id] then
            if not P.grantShop(h.data,row,id) then return pending end
            repo:changed(h,true)
        end
        -- The platform must never see success for a merely queued save.
        -- Wait briefly for the existing fenced, durable profile write.
        local deadline=os.clock()+10
        repeat
            if repo:paidReceipt(h,id,row.key) then
                if sessions[p]==u then snapshot(p) end
                return granted
            end
            if not repo:usable(h) then break end
            task.wait(0.15)
        until os.clock()>=deadline
        return pending
    end
end

local function closeShop(p, u)
    if u.shop then
        combat.duel:shopClose(p)
        u.shop = nil
    end
end

local function editShop(p, u, payload)
    local mode, cmd, data = payload.mode, payload.command, u.account.data
    if not Progress.int(mode, 1, 5) then return end
    local duel = combat.duel
    local locked = mode == 5 and data.cup ~= nil
    local function finish(saved, message)
        closeShop(p, u)
        snapshot(p)
        send(p, "shop", {mode = mode, closed = true, revision = data.teamRevision,
            saved = saved, error = message})
        if message then notify(p, message) end
    end
    local function view(message)
        send(p, "shop", {mode = mode, snapshot = duel:shopView(p), revision = data.teamRevision,
            locked = locked, error = message})
    end
    if cmd == nil then
        if mode == 5 then
            if C.level(data) < 100 then return finish(false, "Reach combat level 100 first.") end
        elseif not C.unlocked(data, mode) then
            return finish(false, "Clear all five Easy stages on this road first.")
        end
        closeShop(p, u)
        local build = if locked then data.cup.shop else data.shops and data.shops[tostring(mode)]
        local owned = P.owned(data)
        if locked and build and not duel:shopValid(build, owned) then
            return finish(false, "Your saved gear needs review. Your team was preserved.")
        end
        local slots = data.shopPresets or {false}
        if not duel:shopOpen(p, owned, table.clone(data.teams[mode]),
            Progress.copy(build or (if locked then data.kits[mode] else nil)), Progress.copy(slots)) then
            duel:shopClose(p)
            return finish(false, "Could not open your saved team.")
        end
        u.shop = {mode = mode, revision = data.teamRevision, week = Cup.week(os.time())}
        return view()
    end
    if type(cmd) ~= "table" or type(cmd.op) ~= "string" then return end
    if not u.shop then return finish(false, "Reopen the loadout before saving.") end
    if u.shop.mode ~= mode then return notify(p, "Review the current loadout first.") end
    if cmd.op == "close" then return finish(false) end
    if u.shop.revision ~= data.teamRevision or (mode == 5 and u.shop.week ~= Cup.week(os.time())) then
        return finish(false, "Your team or tournament week changed. Reopen your loadout.")
    end
    if payload.revision ~= data.teamRevision then return view("Review your current team first.") end
    if locked then return view("Your tournament roster is locked.") end
    if cmd.op ~= "commit" then
        if not duel:shopEdit(p, cmd.op, cmd.a, cmd.b) then return view("Review your selection.") end
        return view()
    end
    if mode == 5 and not public then return view("Register in a public server.") end
    local build, owned = duel:shopExport(p), P.owned(data)
    if not build or not duel:shopValid(build, owned) then return view("Choose three available heroes within budget.") end
    local team = {}
    for i, hero in build.heroes do team[i] = hero.code end
    -- Validate a separate candidate so an incomplete draft cannot poison a profile.
    local nextData = Progress.copy(data)
    local upgrade = if mode == 4 then cmd.kit else data.kits[mode]
    if not P.choose(nextData, mode, team, upgrade) then return view("Review your team.") end
    nextData.shops = nextData.shops or {}
    if mode ~= 4 then nextData.shops[tostring(mode)] = Progress.copy(build) end
    nextData.shopPresets = Progress.copy(duel:shopPresets(p))
    if mode == 5 and not Cup.register(nextData, u.shop.week, C.level(data)) then
        return view("Tournament registration is unavailable.")
    end
    if not P.valid(nextData) then return view("Could not verify your loadout.") end
    data.teams, data.shops, data.shopPresets = nextData.teams, nextData.shops, nextData.shopPresets
    data.kits, data.teamRevision = nextData.kits, nextData.teamRevision
    if mode == 5 then data.cup = nextData.cup end
    repo:changed(u.account, mode == 5)
    finish(true)
    if mode == 5 then repo:refresh(data.cup.week) end
end

local function lobby(p, report)
    local u = sessions[p]
    if not u or u.departing or not repo:usable(u.account) then return end
    stage(p, "lobby")
    u.rosterRow = nil
    if menuFirst then
        u.x, u.y, u.angle = nil, nil, nil
    else
        u.x, u.y = layout.spawn(math.abs(p.UserId) % 10)
        u.angle = math.pi / 2
    end
    local s = snapshot(p)
    local view = {level = s.level, xp = s.level * 100, nextXP = 100, progress = 0,
        runs = 0, tour = not menuFirst, custom = true, starter = false, canWalk = not menuFirst, vesperTour = false,
        menuFirst = menuFirst,
        avatar = s.avatar, collection = s.collection, music = u.account.data.music,
        raptorSeen = {firstPlay = not s.intro}}
    tell(p, "lobby", view, boards())
    if report then send(p, "result", report) end
end

local matches
-- Campaign draft, Arena matchmaking and the loadout editor share one collection.
local campaignTower = require(root.CampaignHost).new(function(p) matches.leave(p) end, function(p)
    local u = sessions[p]
    if u and not u.departing and repo:usable(u.account) then
        return P.owned(u.account.data)
    end
    return nil
end)
local function confirmChest(p,account,revision,receipt,id)
    task.spawn(function()
        local deadline=os.clock()+10
        repeat
            local u=sessions[p]
            if not u or u.account~=account or not repo:usable(account) then return end
            if repo:committedRevision(account,revision) then
                local view=P.endgameView(account.data,os.time())
                send(p,"chestStatus",{receipt=receipt,id=id,saved=true,
                    chestsAvailable=view.chests,nextChestId=view.nextChestId})
                return
            end
            task.wait(.15)
        until os.clock()>=deadline
    end)
end
-- Native Roblox telemetry. LaunchData is self/shareable attribution only;
-- event counts are not claiming Ads Manager paid plays or actual device type.
local Analytics=game:GetService("AnalyticsService")
local function adMetric(p,name,value,key,creative,mapId)
    if not live then return end
    pcall(function()
        Analytics:LogCustomEvent(p,name,value or 1,{
            [Enum.AnalyticsCustomFieldKeys.CustomField01.Name]=tostring(key or "none"),
            [Enum.AnalyticsCustomFieldKeys.CustomField02.Name]=tostring(creative or "none"),
            [Enum.AnalyticsCustomFieldKeys.CustomField03.Name]=tostring(mapId or "none"),
        })
    end)
end
local function scenarioEvent(p,event,match,report)
    local u=sessions[p]
    if not match.scenarioKey then
        if u and u.adEntry and not u.adEntry.continued then
            u.adEntry.continued=true
            adMetric(p,"HSA_SecondMatch",1,u.adEntry.key,u.adEntry.creative,u.adEntry.mapId)
        end
        return
    end
    local key,creative,mapId=match.scenarioKey,match.adCreative,match.ringStage
    if event=="started" then
        if u and u.adEntry then u.adEntry.mapId=mapId end
        adMetric(p,"HSA_ScenarioStarted",1,key,creative,mapId)
    elseif event=="load_failure" then
        adMetric(p,"HSA_ScenarioLoadFailure",1,key,creative,mapId)
    elseif event=="settled" and report then
        adMetric(p,if report.objectiveSuccess then "HSA_ObjectiveSuccess" else "HSA_ObjectiveFailure",1,key,creative,mapId)
        if report.matchSeconds then adMetric(p,"HSA_ScenarioSeconds",report.matchSeconds,key,creative,mapId) end
        local timing=report.scenarioTiming or {}
        for field,name in {readySeconds="HSA_ReadySeconds",firstAttackSeconds="HSA_FirstAttackSeconds",firstHitSeconds="HSA_FirstHitSeconds",
            firstKOSeconds="HSA_FirstKOSeconds",firstTargetSeconds="HSA_FirstTargetSeconds"} do
            if type(timing[field])=="number" then adMetric(p,name,timing[field],key,creative,mapId) end
        end
        if report.firstVictorySaved and #report.newHeroes>0 then adMetric(p,"HSA_FirstHeroSaved",1,key,creative,mapId) end
    end
end
local function firstVictorySaved(p,u)
    local pending=u.firstVictoryPending
    if not pending or not repo:committedRevision(u.account,pending.revision) then return false end
    u.firstVictoryPending=nil
    u.rewardPending=nil
    send(p,"firstVictoryStatus",{receipt=pending.receipt,saved=true})
    if pending.scenarioKey and pending.heroGranted then adMetric(p,"HSA_FirstHeroSaved",1,pending.scenarioKey,pending.creative,pending.mapId) end
    return true
end
local function confirmFirstVictory(p,account)
    task.spawn(function()
        local deadline=os.clock()+30
        repeat
            local u=sessions[p]
            if not u or u.account~=account or not repo:usable(account) then return end
            if firstVictorySaved(p,u) then return end
            task.wait(.15)
        until os.clock()>=deadline
        if sessions[p] and sessions[p].firstVictoryPending then
            notify(p,"Hero unlock is still saving. Sync before starting another battle.")
        end
    end)
end
-- Publish only a durable, server-observed personal best. A failed global
-- write never prevents the local trial record from being saved.
local masteryStores={}
local function masteryRecord(p,account,revision,report)
    local key=report.masteryKey
    if not live or not C.mastery(key) then return end
    task.spawn(function()
        local deadline=os.clock()+10
        repeat
            if not repo:usable(account) then return end
            if repo:committedRevision(account,revision) then break end
            task.wait(.15)
        until os.clock()>=deadline
        if not repo:committedRevision(account,revision) then return end
        local ok,best=pcall(function()
            local store=masteryStores[key] or game:GetService("DataStoreService"):GetOrderedDataStore("HSA_Mastery_"..key)
            masteryStores[key]=store
            store:UpdateAsync(tostring(p.UserId),function(old)
                return if type(old)=="number" then math.min(old,report.personalBestMs) else report.personalBestMs
            end)
            local rows=store:GetSortedAsync(true,1):GetCurrentPage()
            return rows[1] and rows[1].value
        end)
        if ok and type(best)=="number" and sessions[p] and sessions[p].account==account then
            send(p,"masteryGlobal",{key=key,bestMs=best})
        end
    end)
end
matches = Matches.new({masteryRecord=masteryRecord,campaignTower=campaignTower,C = C, Cup = Cup, Queue = Queue, P = P, repo = repo,
    copy = Progress.copy, int = Progress.int, sessions = sessions, stage = stage, send = send,
    notify = notify, lobby = lobby, public = public, combat = combat, tower = tower, guid = guid,confirmChest=confirmChest,confirmFirstVictory=confirmFirstVictory,scenarioEvent=scenarioEvent,
    utc = os.time, now = now, randomMap = function(mode)
        -- Keep the original four-map draw for Ringout.
        local last=if mode==2 then nil else Routes.last[mode]
        if not last then return maps:NextInteger(1,4) end
        local roll=maps:NextInteger(1,last-1)
        return if roll<=4 then roll else roll+1
    end, report = warn})

function io.lost(account)
    for p, u in sessions do
        if u.account ~= account then continue end
        closeShop(p, u)
        matches.leave(p, true)
        u.account = nil
        stage(p, "opening")
        tell(p, "unavailable")
    end
end

function io.standings(week, board)
    for p, u in sessions do
        local h = u.account
        if not repo:usable(h) then continue end
        if Cup.settle(h.data, week, board, p.UserId) then
            repo:changed(h, true)
            snapshot(p)
        elseif week == Cup.week(os.time()) and C.level(h.data) >= 100 then
            snapshot(p)
        end
    end
end

local function updateSeason(p, u)
    local h = u.account
    if not repo:usable(h) then return end
    local data, week = h.data, Cup.week(os.time())
    local changed = Cup.rollover(data, week, p.DisplayName)
    for key, row in data.claims do
        local oldWeek = tonumber(key)
        local board = repo:board(oldWeek)
        if board and board.closed then
            if Cup.settle(data, oldWeek, board, p.UserId) then changed = true end
        elseif not board or not board.places[tostring(p.UserId)] then
            repo:publish(oldWeek, {[tostring(p.UserId)] = row})
        else
            repo:refresh(oldWeek)
        end
    end
    if changed then
        repo:changed(h, true)
        snapshot(p)
    end
    if data.cup or C.level(data) >= 100 then repo:refresh(week) end
end

local function initialize(p)
    if closing or sessions[p] then return end
    sessions[p] = {state = "opening", budget = 60, last = now()}
    Access.join(p, false)
end

local function acquire(p, u)
    if u.loading or u.account then return end
    u.loading = true
    local h = repo:open(p.UserId)
    u.loading = nil
    if sessions[p] ~= u or closing or p.Parent ~= Players then
        repo:close(h)
        return
    end
    if not h then
        tell(p, "unavailable")
        return
    end
    u.account = h
    local data = h.data
    if P.grantVerified(data, Access.view(p)) then repo:changed(h, false) end
    if data.cup and #data.cup.results > 0 and os.time() < Cup.endsAt(data.cup.week) + 60 then
        repo:publish(data.cup.week, {[tostring(p.UserId)] = Cup.row(data.cup, p.DisplayName)})
    end
    updateSeason(p, u)
    io.committed(p.UserId, data)
    lobby(p)
    -- Join data can be shared publicly; routing never establishes paid
    -- attribution, grants rewards, or trusts client map/hero values.
    local ok,join=pcall(p.GetJoinData,p)
    local raw=if ok and type(join)=="table" then join.LaunchData else nil
    local def,creative=C.parseLaunchData(raw)
    if def and (not live or S:GetAttribute("SmashAdScenariosReady")==true) then
        p:SetAttribute("SmashJoinScenario",def.id)
        p:SetAttribute("SmashJoinCreative",creative)
        u.adEntry={key=def.key,creative=creative}
        adMetric(p,"HSA_LaunchArrival",1,def.key,creative,nil)
        local routed=matches.scenario(p,def.key,creative)
        p:SetAttribute("SmashJoinRoute",if routed then "scenario" else "normal")
        adMetric(p,if routed then "HSA_LaunchResolved" else "HSA_LaunchFallback",1,def.key,creative,u.adEntry.mapId)
    elseif raw~=nil then p:SetAttribute("SmashJoinRoute","normal") end
    if live and Commerce.refreshShopPasses then
        Commerce.refreshShopPasses(p,function()
            return sessions[p]==u and repo:usable(h) and not closing
        end,function(row) grantShopPass(p,row) end)
    end
end

-- The public endpoint is read-only. HeroAccess verifies game-pass ownership on the server.
local endpoint = Instance.new("RemoteFunction")
endpoint.Name = "CelestialCatalog"
endpoint.OnServerInvoke = function(p, ...)
    local u = sessions[p]
    if not u or p.Parent ~= Players or select("#", ...) ~= 0 then return nil end
    local t = now()
    if t < (u.queryAt or 0) then return nil end
    u.queryAt = t + 0.2
    return Access.catalog(p)
end
endpoint.Parent = S
Access.changed:Connect(function(p)
    local u = sessions[p]
    if not u or not repo:usable(u.account) then return end
    local rights = Access.view(p)
    if P.grantVerified(u.account.data, rights) then repo:changed(u.account, true) end
    snapshot(p)
    tell(p, "collection", rights)
end)

local function depart(p)
    local u = sessions[p]
    if not u then return end
    closeShop(p, u)
    u.departing = true
    matches.leave(p, closing)
    repo:close(u.account)
    sessions[p] = nil
    if Commerce.forgetShop then Commerce.forgetShop(p) end
    Access.leave(p)
end

local function v2(p, u, op, payload)
    if type(op) ~= "string" or not repo:usable(u.account) then return end
    if payload == nil then payload = {} end
    if type(payload) ~= "table" then return end
    local h, data = u.account, u.account.data
    if op == "sync" then
        firstVictorySaved(p,u)
        if live and Commerce.refreshCatalog then Commerce.refreshCatalog() end
        if C.level(data) >= 100 then repo:refresh(Cup.week(os.time()), true) end
        snapshot(p)
        return
    elseif op == "quit" or (op == "cancel" and u.ticket) then
        matches.leave(p)
        return
    elseif op == "accept" or op == "decline" then
        matches.response(p, op, payload.id)
        return
    elseif op == "practice" then
        matches.practice(p)
        return
    end
    if u.state ~= "lobby" or u.ticket or u.match then return end
    if data.cup and data.cup.week ~= Cup.week(os.time()) then updateSeason(p, u) end
    if op=="endgame" then
        -- Solo modes are retained but cannot start until their longer bench HUD and VS are reviewed.
        if S:GetAttribute("SmashSoloEndgameUIReady") ~= true then return notify(p,"Solo endgame is coming soon.") end
        if u.rewardPending then return notify(p,"Wait for the previous reward to save.") end
        for field in payload do if field~="key" and field~="team" then return end end
        if type(payload.key)~="string" then return end
        return matches.endgame(p,payload.key,payload.team)
    end
    if op=="claimChest" or op=="claimWeekly" then
        local field=if op=="claimChest" then "id" else "kind"
        for key in payload do if key~=field then return end end
        if u.rewardPending or not Progress.int(if op=="claimChest" then payload.id else 1,1,1000000000)
            or op=="claimWeekly" and type(payload.kind)~="string" then return end
        local t=now()
        if t<(u.shopActionAt or 0) then return end
        u.shopActionAt=t+.5
        local proposed=Progress.copy(data)
        local success,reward
        if op=="claimChest" then success,reward=P.claimChest(proposed,os.time(),payload.id)
        else success,reward=P.claimWeekly(proposed,payload.kind,os.time()) end
        if not success then return notify(p,reward or "Reward unavailable.") end
        if not P.valid(proposed) then return notify(p,"Reward could not be verified.") end
        h.data=proposed
        u.rewardPending=true
        local revision=repo:changed(h,true)
        local deadline=os.clock()+10
        repeat
            if repo:committedRevision(h,revision) then
                u.rewardPending=nil
                if sessions[p]==u then
                    snapshot(p)
                    send(p,"endgameReward",reward)
                end
                return
            end
            if not repo:usable(h) then break end
            task.wait(.15)
        until os.clock()>=deadline
        u.rewardPending=nil
        if sessions[p]==u then notify(p,"Reward save pending. Sync before claiming again.") end
        return
    end
    if u.firstVictoryPending then firstVictorySaved(p,u) end
    if u.rewardPending then return end
    if op=="firstBattle" then
        if next(payload)~=nil then return end
        return matches.firstBattle(p)
    end
    if op=="mastery" then
        if type(payload.key)~="string" then return end
        for key in payload do if key~="key" then return end end
        return matches.mastery(p,payload.key)
    end
    if op=="scenarioPreview" then
        if live then return end
        for k in payload do if k~="key" and k~="capture" then return end end
        if payload.capture~=nil and type(payload.capture)~="boolean" then return end
        return matches.scenario(p,payload.key,nil,payload.capture==true)
    end
    if op=="regional" then
        for k in payload do if k~="node" and k~="team" then return end end
        return matches.regional(p,payload.node,payload.team)
    end
    if op=="purchase" or op=="redeemHero" or op=="claimDaily" then
        local field=if op=="purchase" then "key" elseif op=="redeemHero" then "code" else "kind"
        if type(payload[field])~="string" then return end
        for key in payload do if key~=field then return end end
        local t=now()
        if t<(u.shopActionAt or 0) then return end
        u.shopActionAt=t+0.5
        if op=="purchase" then
            if not live or not Commerce.requestShop then return notify(p,"Purchases are unavailable in this test.") end
            local function active()
                return sessions[p]==u and repo:usable(h) and u.state=="lobby" and not u.ticket and not u.match and not closing
            end
            local function owned(row)
                local c=data.commerce
                if c and (c.passes[row.key] or (row.cosmetic and c.cosmetics[row.cosmetic])) then return true end
                if row.heroes then
                    local access=P.owned(data)
                    for _,code in row.heroes do if not access[code] then return false end end
                    return true
                end
                return false
            end
            return Commerce.requestShop(p,payload.key,active,owned,function(row) grantShopPass(p,row) end,
                function(message) notify(p,message) end)
        elseif op=="redeemHero" then
            if not P.redeemHero(data,payload.code) then return notify(p,"Choose an available locked hero with enough tokens.") end
        else
            local ok,reason=P.claimDaily(data,payload.kind,os.time())
            if not ok then return notify(p,reason or "This reward is not available.") end
        end
        repo:changed(h,true)
        snapshot(p)
        return
    end
    local mode, code = payload.mode, payload.code
    -- Archive entry only; the original modes retain their persistent records,
    -- purchases, historical rewards, season claims and existing cleanup.
    if op == "register" then
        return notify(p,"Tournament is coming soon. Smash is available now.")
    end
    if (op == "campaign" or op == "queue" or op == "training" or op == "team") and mode ~= 2 then
        return notify(p,"This mode is coming soon. Smash is available now.")
    end
    if op == "team" then
        return notify(p,"Choose your temporary lineup before joining Smash PvP.")
    end
    if op == "shop" then
        -- Permit closing an already-open editor. New gear edits are archived;
        -- this also prevents old clients from replacing saved custom gear.
        local command = payload.command
        if u.shop and u.shop.mode == mode and type(command) == "table" and command.op == "close" then
            return editShop(p,u,payload)
        end
        return notify(p,"Advanced gear is archived. Smash uses hero abilities.")
    end
    if mode==4 and not C.active(mode) then
        return notify(p,"Choose a current Arena mode.")
    end
    if op == "shop" then return editShop(p, u, payload) end
    if op == "smashLesson" or op == "smashPractice" or op == "rematch" then
        if u.shop then return notify(p, "Save or close your loadout first.") end
        if op == "smashLesson" then return matches.smashLesson(p) end
        if op == "smashPractice" then return matches.smashPractice(p, payload.stage) end
        return matches.rematch(p, payload.id)
    end
    if u.shop and (op == "queue" or op == "register" or op == "team"
        or op == "campaign" or op == "training") then
        return notify(p, "Save or close your loadout first.")
    end
    if op == "intro" then
        if data.introduced then return end
        data.introduced = true
        repo:changed(h, true)
        snapshot(p)
    elseif op == "avatar" then
        if menuFirst then return notify(p, "The plaza wardrobe is archived. Your hero collection is available in the menu.") end
        if type(code) ~= "string" or not P.wearable(data)[code] then
            notify(p, if type(code) == "string" and P.owned(data)[code]
                then "This hero is available in matches. Purchase to wear in the lobby."
                else "Unlock this hero before choosing your avatar.")
            return
        end
        data.avatar = code
        repo:changed(h, false)
        snapshot(p)
    elseif op == "team" then
        if not P.choose(data, mode, payload.team, payload.kit) then
            notify(p, if mode == 5 and data.cup then "Your tournament roster is locked."
                else "Choose three different owned heroes and a valid kit.")
            return
        end
        repo:changed(h, false)
        snapshot(p)
        send(p, "teamSaved", {mode = mode, revision = data.teamRevision})
    elseif op == "register" then
        if not public then
            notify(p, "Register for the tournament in a public server.")
        elseif payload.revision ~= nil and payload.revision ~= data.teamRevision then
            notify(p, "Your team changed. Review your roster before registering.")
        elseif data.cup then
            notify(p, "You have already registered this week.")
        elseif P.allowedTeam(data, data.teams[5]) and Cup.register(data, Cup.week(os.time()), C.level(data)) then
            repo:changed(h, true)
            snapshot(p)
            repo:refresh(data.cup.week)
        else
            notify(p, "Reach combat level 100 to register.")
        end
    elseif op == "campaign" then
        if not P.canStart(data, mode, payload.tier, payload.stage) then
            notify(p, "Clear the previous stage and its lower difficulty first.")
            return
        end
        local team = payload.team or P.campaignTeam(data, mode)
        if not P.allowedTeam(data, team, true) then
            notify(p, "Choose three different heroes unlocked by level or purchase.")
            return
        end
        data.campaignTeams[mode] = table.clone(team)
        data.lastCampaign={mode=mode,tier=payload.tier,stage=payload.stage}
        repo:changed(h, false)
        snapshot(p)
        matches.solo(p, "campaign", mode, payload.tier, payload.stage, team)
    elseif op == "queue" then
        for field in payload do
            if field ~= "mode" and field ~= "team" then
                return notify(p,"Choose a Smash lineup. Advanced gear is not used in PvP.")
            end
        end
        return matches.queue(p, mode, payload.team)
    elseif op == "training" then
        for field in payload do
            if field ~= "mode" and field ~= "code" and field ~= "stage" and field ~= "vesperVariant" and field ~= "showcase" then
                return notify(p, "Training uses a temporary hero and default gear.")
            end
        end
        return matches.training(p, mode, code, payload.stage, payload.vesperVariant, payload.showcase)
    end
end

local function axis(n: any): number
    return if type(n) == "number" and math.abs(n) <= 1.001 then n else 0
end

local function receive(p, op, a, b)
    if closing or p.Parent ~= Players or type(op) ~= "string" then return end
    initialize(p)
    local u = sessions[p]
    local t = now()
    local cost = if op == "walk" then 1 elseif op == "hello" then 12 else 5
    u.budget = math.min(60, u.budget + (t - u.last) * 42)
    u.last = t
    if u.budget < cost then return end
    u.budget -= cost
    if op == "hello" and u.state == "opening" then
        acquire(p, u)
    elseif not repo:usable(u.account) then return
    elseif op == "v2" then
        v2(p, u, a, b)
    elseif op == "exit" or op == "quit" then
        matches.leave(p)
    elseif op == "walk" and u.state == "lobby" and not menuFirst then
        local x, y = axis(a), axis(b)
        local norm = math.max(1, math.sqrt(x * x + y * y))
        u.dx, u.dy, u.walkUntil = x / norm, y / norm, t + 0.35
    elseif op == "music" and u.state == "lobby" and b == nil then
        local value = Music.validate(a)
        if value then
            u.account.data.music = value
            repo:changed(u.account, false)
            tell(p, "music", value)
        end
    elseif op == "scores" and u.state == "lobby" and t >= (u.scoresAt or 0) then
        u.scoresAt = t + 1
        tell(p, "boards", boards())
    elseif op == "remount" and u.state == "ring" then
        combat:remount(p)
    end
end

Players.PlayerAdded:Connect(initialize)
Players.PlayerRemoving:Connect(depart)
for _, p in Players:GetPlayers() do initialize(p) end
bus.OnServerEvent:Connect(receive)

local hubAt, lastSize, resyncAt = 0, 0, 0
local function hub(dt, t)
    -- Menu players neither walk the plaza nor receive visitor rosters.
    -- Avoid allocating visitor rows and replicating avatar coordinates.
    if menuFirst then return end
    local visitors, changed
    if t >= hubAt then
        visitors = {}
        hubAt = t + 0.095
    end
    for p, u in sessions do
        if u.state ~= "lobby" then continue end
        if t < u.walkUntil and u.dx * u.dx + u.dy * u.dy > 0.001 then
            local dist = math.min(dt, 0.12) * 16 * 21
            u.x = math.clamp(u.x + u.dx * dist, -layout.halfWidth, layout.halfWidth)
            u.y = math.clamp(u.y + u.dy * dist, layout.center - layout.halfDepth, layout.center + layout.northLimit)
            u.angle = math.atan2(u.dy, u.dx)
        end
        if visitors then
            -- Reuse only complete, immutable rows. Re-entry resets rosterRow.
            local row = u.rosterRow
            if not row or row.x ~= u.x or row.y ~= u.y or row.angle ~= u.angle
                or row.avatar ~= u.avatar or row.level ~= u.level
                or row.easyCleared ~= u.easyCleared or row.name ~= p.DisplayName then
                changed = true
                row = {uid = p.UserId, userId = p.UserId, name = p.DisplayName,
                    x = u.x, y = u.y, angle = u.angle, avatar = u.avatar, level = u.level, easyCleared = u.easyCleared}
                u.rosterRow = row
            end
            table.insert(visitors, row)
        end
    end
    if visitors and (changed or #visitors ~= lastSize or t >= resyncAt) then
        lastSize, resyncAt = #visitors, t + 1
        for p, u in sessions do if u.state == "lobby" then tell(p, "people", visitors) end end
    end
end

local queueAt, saveAt, seasonAt, lastWeek = 0, 0, 0, Cup.week(os.time())
local function tickServer(dt)
    local t = now()
    combat:step(dt)
    tower:step(dt)
    campaignTower:step(dt)
    if t >= queueAt then
        queueAt = t + 0.25
        matches.tick(t)
    end
    if t >= saveAt then
        saveAt = t + 1
        repo:step()
        local week = Cup.week(os.time())
        if t >= seasonAt or lastWeek ~= week then
            lastWeek, seasonAt = week, t + 15
            for p, u in sessions do updateSeason(p, u) end
        end
    end
    hub(dt, t)
end

local ticking = false
Run.Heartbeat:Connect(function(dt)
    if ticking or closing then return end
    ticking = true
    local ok, reason = pcall(tickServer, dt)
    ticking = false
    if not ok and script:GetAttribute("Fault") ~= tostring(reason) then
        warn("Arena server error", reason)
        script:SetAttribute("Fault", tostring(reason))
    end
end)

game:BindToClose(function()
    closing = true
    for p in sessions do depart(p) end
    if not live then return end
    local deadline = os.clock() + 24
    while os.clock() < deadline and (repo:busy() or (scores.net and scores.net.writing)) do
        repo:step()
        task.wait(0.25)
    end
    if repo:busy() then warn("Arena server closed with unconfirmed writes.") end
end)
