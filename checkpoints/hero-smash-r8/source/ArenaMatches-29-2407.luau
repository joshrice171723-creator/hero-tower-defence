local Routes=require(game:GetService("ReplicatedStorage").Shared.AtlasRoutes)
local RingStage=require(game:GetService("ReplicatedStorage").RingCommon.RingStage)
local RingRoster=require(game:GetService("ReplicatedStorage").RingCommon.RingRoster)
local SlayerRoster=require(game:GetService("ReplicatedStorage").SlayerCommon.SlayerRoster)
local function includesHero(roster,code)
    for _,hero in roster do if hero.code==code then return true end end
    return false
end
-- Matchmaking owns reservations, invitations and single-use result callbacks.
-- No client message can name a winner, supply activity or choose a competitive arena.
local Matches = {}
local ACCEPT_SECONDS = 15
local BOT_OFFER_SECONDS = 30
local stages = {"duel", "ring", "slayer", "towerFight"}
-- Availability only. Keep the saved progression schema, rewards and existing
-- match settlement separate from whether new matches may be reserved.
local function playable(mode) return mode == 2 end
local tournamentAvailable = false

function Matches.new(env)
    local C, Cup, Queue, P = env.C, env.Cup, env.Queue, env.P
    local sessions, stage, send, notify, lobby = env.sessions, env.stage, env.send, env.notify, env.lobby
    local queue = Queue.new()
    local matches, offers, serial = {}, {}, 0
    local service = {}
    local function nextId()
        serial += 1
        return serial
    end

    local function week()
        return Cup.week(env.utc())
    end

    local function valid(ticket)
        if not playable(ticket.mode) or (ticket.kind == "cup" and not tournamentAvailable) then return false end
        local u = sessions[ticket.p]
        if not u or u.ticket ~= ticket or not env.repo:usable(u.account) then return false end
        local data = u.account.data
        if ticket.kind == "cup" then
            return ticket.week == week() and Cup.ready(data.cup, ticket.week, ticket.mode)
        end
        return ticket.kind == "pvp" and C.unlocked(data, ticket.mode) and P.allowedTeam(data,ticket.team)
    end

    local function cancel(ticket, reason)
        local p = ticket.p
        local u = sessions[p]
        if not u or u.ticket ~= ticket then return end
        queue:remove(p)
        u.ticket, u.offer = nil, nil
        stage(p, "lobby")
        send(p, "cancelled", {kind = ticket.kind, mode = ticket.mode, reason = reason})
    end

    local function botOfferAvailable(ticket)
        return ticket.kind == "pvp" and ticket.mode == 2 and env.now() - ticket.at >= BOT_OFFER_SECONDS
    end

    local function queued(ticket)
        local count = queue:count(ticket)
        local practice = botOfferAvailable(ticket)
        -- Publish the time threshold even if the player count has not changed.
        if ticket.count == count and ticket.practice == practice then return end
        ticket.count, ticket.practice = count, practice
        send(ticket.p, "queue", {kind = ticket.kind, mode = ticket.mode, round = ticket.round,
            queuedAt = ticket.at, count = count, needed = Queue.required(ticket.mode), team = table.clone(ticket.team),
            practice = practice})
    end

    local function enqueue(ticket)
        local p = ticket.p
        local u = sessions[p]
        u.offer, u.ticket, ticket.count = nil, ticket, nil
        if not valid(ticket) or not queue:add(ticket) then
            cancel(ticket, "That search is no longer available.")
            return
        end
        stage(p, "queue")
        queued(ticket)
    end

    local function dissolve(offer, player, reason, timeout)
        if offers[offer.id] ~= offer then return end
        offers[offer.id] = nil
        for _, t in offer.tickets do
            if t.p == player or not valid(t) or (timeout and not offer.accepted[t.p]) then
                cancel(t, reason)
            else
                enqueue(t)
            end
        end
    end

    local function sendOffer(offer)
        local count = 0
        for _ in offer.accepted do count += 1 end
        local n = #offer.tickets
        for seat, t in offer.tickets do
            local all = t.mode == 1 or t.mode == 2 or t.mode == 4
            local allies, enemies = if all then table.clone(t.team) else {t.team[1]}, {}
            for i, other in offer.tickets do
                if i == seat then continue end
                local side = if Queue.side(i, n) == Queue.side(seat, n) then allies else enemies
                if all then
                    for _, code in other.team do table.insert(side, code) end
                else
                    table.insert(side, other.team[1])
                end
            end
            send(t.p, "found", {id = offer.id, kind = t.kind, mode = t.mode, round = t.round,
                map = offer.map, seconds = ACCEPT_SECONDS, deadline = offer.deadline,
                accepted = offer.accepted[t.p] == true, acceptedCount = count, needed = n,
                allies = allies, enemies = enemies})
        end
    end

    local function invite(tickets, now)
        local offer = {id = nextId(), map = env.randomMap(if tickets[1].kind=="pvp" then tickets[1].mode else nil), tickets = tickets, accepted = {},
            deadline = now + ACCEPT_SECONDS}
        offers[offer.id] = offer
        for _, t in tickets do
            sessions[t.p].offer = offer
            stage(t.p, "found")
        end
        sendOffer(offer)
    end

    local function stop(handle, reason, quitter)
        if matches[handle.id] ~= handle then return end
        matches[handle.id] = nil
        local clean = pcall(handle.adapter.stop, handle.adapter, handle.id)
        if not clean then env.report("Match cleanup failed") end
        for _, p in handle.match.players do
            local u = sessions[p]
            if not u or u.match ~= handle then continue end
            u.match = nil
            if p == quitter and handle.match.kind == "cup" and env.repo:usable(u.account) then
                local cup = u.account.data.cup
                if Cup.ready(cup, handle.match.week, handle.match.mode) then
                    cup.forfeit = true
                    env.repo:changed(u.account, true)
                    env.repo:publish(cup.week, {[tostring(p.UserId)] = Cup.row(cup, p.DisplayName)})
                end
            end
            if not u.departing and env.repo:usable(u.account) then
                lobby(p)
                if p == quitter and handle.match.kind == "cup" then
                    notify(p, "You left the tournament. This week's entry is forfeited.")
                elseif p ~= quitter and reason then
                    notify(p, reason)
                end
            end
        end
    end

    local function finish(handle, winner, activity, issue, towerStats, progressCredit)
        if matches[handle.id] ~= handle then return end
        local match = handle.match
        if issue or (winner ~= 0 and winner ~= 1 and winner ~= 2) or type(activity) ~= "table" then
            stop(handle, if match.kind == "training" then nil else "Match interrupted. No result was recorded.")
            return
        end
        if match.kind == "cup" and match.week ~= week() then
            stop(handle, "The weekly tournament ended before this result.")
            return
        end
        local n = #match.players
        local settledUtc=env.utc()
        local reports, changes, proposed = {}, {}, {}
        for seat, p in match.players do
            local u = sessions[p]
            if not u or u.match ~= handle or not env.repo:usable(u.account) then
                stop(handle, "A player disconnected. The match did not count.")
                return
            end
            local side, rivals = Queue.side(seat, n), {}
            if match.kind == "cup" or match.kind=="pvp" then
                for i, other in match.players do
                    if Queue.side(i, n) ~= side then table.insert(rivals, other.UserId) end
                end
            end
            -- Verify all seats on detached profiles before committing a single one.
            local data = env.copy(u.account.data)
            local credit=if type(progressCredit)=="table" and type(progressCredit[seat])=="table"
                then progressCredit[seat] else {}
            local op = {receipt = handle.receipt, side = side, rivals = rivals, winner = winner,
                active = activity[seat] == true, public = env.public, utc=settledUtc,
                participated=credit.participated==true,ringouts=credit.ringouts,
                combatHit=credit.combatHit==true,resultRingouts=credit.resultRingouts,rivalKOs=credit.rivalKOs,
                damageDealt=credit.damageDealt,matchSeconds=credit.matchSeconds,
                soloClears=credit.soloClears,soloTotal=credit.soloTotal,soloTimedOut=credit.soloTimedOut==true,scenarioSucceeded=credit.scenarioSucceeded==true,masteryDamage=credit.masteryDamage,
                expected = if n == 1 then 0.5 else Queue.expected(handle.tickets, side)}
            local report = P.reward(data, match, op)
            if not report or not P.valid(data) then
                stop(handle, "Result verification failed. Previous progress is safe.")
                return
            end
            if match.onboarding and type(credit.onboardingTiming)=="table" then report.onboardingTiming=env.copy(credit.onboardingTiming) end
            if match.scenarioKey or match.masteryKey then
                report.team=env.copy(match.teams[seat])
                if type(credit.scenarioTiming)=="table" then report.scenarioTiming=env.copy(credit.scenarioTiming) end
            end
            if match.mode==4 and towerStats then report.defence=towerStats[seat] end
            proposed[seat], reports[seat] = data, report
            if match.kind == "cup" then changes[tostring(p.UserId)] = Cup.row(data.cup, p.DisplayName) end
        end
        matches[handle.id] = nil
        for seat, p in match.players do
            local u = sessions[p]
            u.match = nil
            local ephemeral = (match.kind == "practice" and match.mode == 2)
                or (match.kind == "training" and match.mode ~= 1)
            if not ephemeral then
                u.account.data = proposed[seat]
            end
        end
        if next(changes) then env.repo:publish(match.week, changes) end
        for seat, p in match.players do
            local u = sessions[p]
            local revision
            if match.kind ~= "training" and match.kind ~= "practice" then
                revision=env.repo:changed(u.account, true)
            end
            if reports[seat].firstVictory then
                reports[seat].firstVictoryReceipt=handle.receipt
                reports[seat].firstVictorySaved=env.repo:committedRevision(u.account,revision)
                if not reports[seat].firstVictorySaved then
                    u.firstVictoryPending={revision=revision,receipt=handle.receipt,scenarioKey=match.scenarioKey,creative=match.adCreative,mapId=match.ringStage,heroGranted=#reports[seat].newHeroes>0}
                    u.rewardPending=true
                end
            end
            if reports[seat].chest then
                reports[seat].chestReceipt=handle.receipt
                reports[seat].chestSaved=if env.repo.committedRevision then env.repo:committedRevision(u.account,revision) else false
            end
            if match.mode == 2 and (match.kind == "campaign" or match.kind == "practice"
                or match.kind == "pvp" or match.kind == "training" or match.kind=="endgame" or match.kind=="scenario" or match.kind=="mastery") then
                -- A replay capability belongs to this player and this settled result only.
                u.rematch = {id = handle.receipt, kind = match.kind, mode = match.mode,
                    map = match.map, tier = match.tier, team = env.copy(match.teams[seat]),
                    kit = env.copy(match.kits[seat]), lesson = match.lesson == true,
                    ringStage = match.ringStage, vesperVariant = match.vesperVariant, showcase=match.showcase,endgame=match.endgame,onboarding=match.onboarding==true,regionalNode=match.regionalNode,scenarioKey=match.scenarioKey,adCreative=match.adCreative,masteryKey=match.masteryKey}
                reports[seat].rematch = handle.receipt
                reports[seat].lesson = match.lesson == true
                reports[seat].ringStage = match.ringStage
                reports[seat].onboarding=match.onboarding==true
                if match.kind == "training" then
                    reports[seat].trainingHero = match.teams[seat][1]
                    reports[seat].vesperVariant = match.vesperVariant
                end
            end
            if not u.departing then
                if match.scenarioKey and env.scenarioEvent then env.scenarioEvent(p,"settled",match,reports[seat]) end
                if match.masteryKey and reports[seat].newRecord and env.masteryRecord then env.masteryRecord(p,u.account,revision,reports[seat]) end
                lobby(p, reports[seat])
                if u.firstVictoryPending and env.confirmFirstVictory then env.confirmFirstVictory(p,u.account) end
                if reports[seat].chest and not reports[seat].chestSaved and env.confirmChest then
                    env.confirmChest(p,u.account,revision,handle.receipt,reports[seat].chestEarnedId)
                end
            end
        end
    end

    local function start(tickets, map, tier, lesson, ringStage, vesperVariant, showcase, endgame, onboarding, regionalNode, scenarioKey, adCreative, capture, masteryKey)
        local first = tickets[1]
        if onboarding then
            local u=sessions[first.p]
            if #tickets~=1 or first.kind~="campaign" or first.mode~=2 or map~=1 or tier~=1
                or not u or not env.repo:usable(u.account) or not P.firstBattleAvailable(u.account.data)
                or u.state~="lobby" or u.ticket or u.match or u.shop or u.rewardPending then return end
        end
        if not playable(first.mode) or (first.kind == "cup" and not tournamentAvailable) then
            local reason = "This mode is coming soon. Smash is available now."
            for _,ticket in tickets do
                local u = sessions[ticket.p]
                -- Release an offered seat if availability changed before acceptance.
                if u and u.ticket == ticket then cancel(ticket,reason)
                else notify(ticket.p,reason) end
            end
            return
        end
        if not C.active(first.mode) then
            return notify(first.p, "Choose a current Arena mode.")
        end
        -- Final ownership check applies only to human tickets, never system
        -- rivals. This also covers server replay and bot-practice entry paths.
        for _,ticket in tickets do
            local u=sessions[ticket.p]
            local campaign=ticket.kind=="campaign" or ticket.kind=="endgame"
            if not u or not env.repo:usable(u.account)
                or not P.allowedTeam(u.account.data,ticket.team,campaign) then
                local reason="Choose only heroes you have unlocked."
                for _,pending in tickets do
                    local session=sessions[pending.p]
                    if session and session.ticket==pending then cancel(pending,reason)
                    else notify(pending.p,reason) end
                end
                return
            end
        end
        local smashRivals
        if masteryKey then
            local u=sessions[first.p]
            local def=C.mastery(masteryKey)
            if not def or #tickets~=1 or first.kind~="mastery" or first.mode~=2 or not u or not env.repo:usable(u.account)
                or not P.owned(u.account.data)[def.hero] or first.team[1]~=def.hero
                or ringStage~=C.resolveMastery(RingStage,masteryKey) then return end
            smashRivals=def.rivals
        elseif scenarioKey then
            local u=sessions[first.p]
            local def=C.scenario(scenarioKey)
            if not def or not def.enabled or #tickets~=1 or first.kind~="scenario" or first.mode~=2
                or not u or not env.repo:usable(u.account) or ringStage~=C.resolveScenario(RingStage,scenarioKey,ringStage)
                or (def.firstOnly and not P.firstBattleAvailable(u.account.data)) then return end
            smashRivals=def.rivals
        elseif regionalNode then
            local u=sessions[first.p]
            local def=RingStage.regionalNode(regionalNode)
            if #tickets~=1 or first.kind~="campaign" or first.mode~=2 or not def or not u or not C.regionalReady(u.account.data,regionalNode)
                or ringStage~=def.mapId or tier~=C.regionalTier(regionalNode) or map~=def.node then return end
            smashRivals=def.rivals
        elseif first.kind=="campaign" and first.mode==2 then
            smashRivals=C.smashCampaignRivals(tier or 2,map)
            if not smashRivals then return notify(first.p,"Choose a valid Smash campaign battle.") end
        end
        local match = {id = nextId(), mode = first.mode, kind = first.kind, week = first.week,
            tier = tier or 2, stage = map, map = map, foe = if smashRivals then smashRivals[1] elseif Routes.get(first.mode,map) then Routes.get(first.mode,map)[3] else C.foes[first.mode][map],
            players = {}, teams = {}, kits = {}, lesson = lesson == true,
            ringStage = ringStage, vesperVariant = vesperVariant, showcase = showcase == true, endgame=endgame,onboarding=onboarding==true,regionalNode=regionalNode,scenarioKey=scenarioKey,adCreative=adCreative,capture=capture==true,masteryKey=masteryKey}
        local handle = {id = match.id, match = match, tickets = tickets, receipt = env.guid(),
            adapter = if match.mode==4 and match.kind=="campaign" then env.campaignTower
                elseif match.mode == 4 then env.tower else env.combat,
            expires = env.now() + (if match.mode==4 and match.kind=="campaign" then 7200 elseif match.kind == "training" then 3600 else 1200)}
        matches[match.id] = handle
        for seat, ticket in tickets do
            local p = ticket.p
            local u = sessions[p]
            u.ticket, u.offer, u.match, u.rematch = nil, nil, handle, nil
            match.players[seat], match.teams[seat], match.kits[seat] = p, table.clone(ticket.team), ticket.kit
            p:SetAttribute("ArenaMatchKind",match.kind)
            stage(p, if match.kind == "training" and match.mode == 1 then "training" else stages[match.mode])
        end
        local ok, accepted = pcall(handle.adapter.start, handle.adapter, match, function(...)
            local success, err = pcall(finish, handle, ...)
            if not success then
                env.report("Result error: " .. tostring(err))
                stop(handle, "The match could not be verified.")
            end
        end)
        if not ok or not accepted then
            if env.scenarioEvent and match.scenarioKey then env.scenarioEvent(first.p,"load_failure",match) end
            if not ok then env.report("Arena start error: " .. tostring(accepted)) end
            stop(handle, "The arena could not load. Please try again.")
        elseif env.scenarioEvent then
            env.scenarioEvent(first.p,if match.scenarioKey then "started" else "normal_match",match)
        end
    end

    function service.queue(p, mode, selected)
        local u = sessions[p]
        if not u or u.state~="lobby" or u.ticket or u.match or u.shop or not env.repo:usable(u.account) then return end
        if not env.public then return notify(p, "Rated matchmaking is available in public servers.") end
        local data = u.account.data
        if not env.int(mode, 1, 5) then return notify(p, "Choose a mode.") end
        if (mode==5 and not tournamentAvailable) or (mode~=5 and not playable(mode)) then
            return notify(p,"This mode is coming soon. Smash is available now.")
        end
        local ticket = {p = p, at = env.now(), kind = "pvp", mode = mode}
        local build
        if mode == 5 then
            local cup = data.cup
            if not cup or not Cup.ready(cup, week(), #cup.results + 1) then
                return notify(p, "Register an active tournament entry first.")
            end
            build = cup.shop
            ticket.kind, ticket.week, ticket.round = "cup", cup.week, #cup.results + 1
            ticket.mode, ticket.team, ticket.kit = ticket.round, table.clone(cup.team), cup.kit
        else
            if not C.unlocked(data, mode) then return notify(p, "Clear all five Easy stages on this road.") end
            -- Rated Smash uses the same unequipped projection as Campaign.
            -- Retain saved gear in the profile; it is not part of this queue.
            if mode ~= 2 then build = mode ~= 4 and data.shops and data.shops[tostring(mode)] end
            local team = data.teams[mode]
            if mode == 2 and selected ~= nil then
                if not P.allowedTeam(data,selected) then return notify(p,"Choose three different owned heroes.") end
                for _,code in selected do
                    if not includesHero(RingRoster,code) then return notify(p,"Choose three Smash heroes.") end
                end
                team = selected
            end
            ticket.team = table.clone(team)
            ticket.kit = if mode == 2 then 1 else data.kits[mode]
        end
        if not P.allowedTeam(data, ticket.team) then return notify(p, "Choose three owned heroes.") end
        if build then
            if not env.combat.duel:shopValid(build, P.owned(data)) then
                return notify(p, "This loadout needs review before matchmaking.")
            end
            ticket.kit = env.copy(build)
        end
        ticket.rating = data.rating[ticket.mode]
        return enqueue(ticket)
    end

    function service.solo(p, kind, mode, tier, map, team, kit, lesson, ringStage, vesperVariant, showcase)
        start({{p = p, kind = kind, mode = mode, team = team, kit = kit or 1}},
            map, tier, lesson, ringStage, vesperVariant, showcase)
    end

    function service.mastery(p,key)
        local u=sessions[p]
        if not u or u.state~="lobby" or u.ticket or u.match or u.shop or u.rewardPending or not env.repo:usable(u.account) then return end
        local def=C.mastery(key)
        local owned=P.owned(u.account.data)
        if not def or not owned[def.hero] then return notify(p,"Unlock this hero before trying Mastery.") end
        local map=C.resolveMastery(RingStage,key)
        if not map then return notify(p,"This trial is not available.") end
        local team={def.hero}
        for _,code in C.starters do if #team<3 and not table.find(team,code) then table.insert(team,code) end end
        if not P.allowedTeam(u.account.data,team) then return end
        start({{p=p,kind="mastery",mode=2,team=team,kit=1}},1,1,false,map,nil,false,nil,false,nil,nil,nil,false,key)
    end

    function service.scenario(p,key,creative,capture)
        local u=sessions[p]
        if not u or u.state~="lobby" or u.ticket or u.match or u.shop or u.rewardPending or not env.repo:usable(u.account) then return end
        local def=C.scenario(key)
        if not def or not def.enabled or (def.firstOnly and not P.firstBattleAvailable(u.account.data)) then return false end
        if creative and not table.find(def.creative,creative) then return false end
        local map=C.resolveScenario(RingStage,key)
        if not map then return false end
        local owned=P.owned(u.account.data)
        local team={}
        if owned[def.hero] then table.insert(team,def.hero) end
        for _,code in C.starters do if owned[code] and not table.find(team,code) and #team<3 then table.insert(team,code) end end
        if not P.allowedTeam(u.account.data,team) then return false end
        start({{p=p,kind="scenario",mode=2,team=team,kit=1}},1,1,false,map,nil,false,nil,false,nil,key,creative,capture)
        return u.match~=nil
    end

    function service.regional(p,node,team)
        local u=sessions[p]
        if not u or u.state~="lobby" or u.ticket or u.match or u.shop or u.rewardPending
            or not env.repo:usable(u.account) then return end
        local def=RingStage.regionalNode(node)
        if not def or not C.regionalReady(u.account.data,node) then return notify(p,"Clear the previous regional arena first.") end
        if not P.allowedTeam(u.account.data,team,true) then return notify(p,"Choose three owned heroes.") end
        start({{p=p,kind="campaign",mode=2,team=table.clone(team),kit=1}},def.node,C.regionalTier(node),false,def.mapId,nil,false,nil,false,node)
    end

    function service.firstBattle(p)
        local u=sessions[p]
        if not u or not env.repo:usable(u.account) or u.state~="lobby" or u.ticket or u.match
            or u.shop or u.rewardPending then return end
        if not P.firstBattleAvailable(u.account.data) then return notify(p,"First battle is no longer available. Choose Campaign.") end
        start({{p=p,kind="campaign",mode=2,team=table.clone(C.starters),kit=1}},1,1,false,nil,nil,false,nil,true)
    end

    function service.endgame(p,key,team)
        local u=sessions[p]
        if not u or u.state~="lobby" or u.ticket or u.match or u.shop
            or not env.repo:usable(u.account) then return end
        local definition=C.endgame(key)
        local data=u.account.data
        if not definition then return notify(p,"Choose Boss Rush or Survival.") end
        if not C.endgameUnlocked(data) then return notify(p,"Clear all 15 campaign battles first.") end
        if not P.allowedTeam(data,team,true) then return notify(p,"Choose three different owned heroes.") end
        -- Server-fixed arena, wave list and tier. The client supplies no score,
        -- difficulty, gear, extra lives, unlocks or reward values.
        return start({{p=p,kind="endgame",mode=2,team=team,kit=1}},
            1,definition.tier,false,nil,nil,false,key)
    end

    function service.training(p, mode, code, ringStage, vesperVariant, showcase)
        local u = sessions[p]
        if not u or u.state ~= "lobby" or u.ticket or u.match or u.shop
            or not env.repo:usable(u.account) then return end
        mode = if mode == nil then 1 else mode
        if showcase ~= nil and (type(showcase) ~= "boolean" or mode ~= 2) then return notify(p,"Choose a Smash move showcase.") end
        if not env.int(mode, 1, 3) then return notify(p, "Choose a training mode.") end
        if not playable(mode) then return notify(p,"This mode is coming soon. Smash training is available now.") end
        if type(code) ~= "string" or not C.levels[code]
            or (mode == 2 and not includesHero(RingRoster,code))
            or (mode == 3 and not includesHero(SlayerRoster,code)) then
            return notify(p, "Choose a training hero.")
        end
        -- Practice and scripted demonstrations use the same owned roster.
        -- A forged remote or stale replay cannot unlock a design-only hero.
        if not P.owned(u.account.data)[code] then
            return notify(p,"Unlock this hero before training or watching moves.")
        end
        if mode == 2 then
            if not env.int(ringStage, 1, RingStage.trainingCount or #RingStage.names) then
                return notify(p, "Choose a Smash arena.")
            end
            if code == "Vesp" then
                if vesperVariant == nil then vesperVariant = "original" end
                if vesperVariant ~= "original" and vesperVariant ~= "smash" then
                    return notify(p, "Choose a Vesper appearance.")
                end
            elseif vesperVariant ~= nil then
                return notify(p, "Vesper appearances are only available for Vesper.")
            end
        elseif ringStage ~= nil or vesperVariant ~= nil then
            return notify(p, "That selection is only available in Smash training.")
        end
        -- Construct the owned starter reserves and use the default,
        -- unequipped training rules.
        local team = {code}
        for _,starter in C.starters do
            if code ~= starter and #team < 3 then table.insert(team,starter) end
        end
        return service.solo(p, "training", mode, 1, 1, team, 1, false, ringStage, vesperVariant, showcase)
    end

    function service.smashLesson(p)
        local u = sessions[p]
        if not u or u.state ~= "lobby" or u.ticket or u.match or u.shop
            or not env.repo:usable(u.account) then return end
        -- Use an owned starter roster and a default kit. Never change the saved team.
        return service.solo(p, "practice", 2, 1, 1, table.clone(C.starters), 1, true)
    end

    function service.smashPractice(p, ringStage)
        local u = sessions[p]
        if not u or u.state ~= "lobby" or u.ticket or u.match or u.shop
            or not env.repo:usable(u.account) then return end
        if not env.int(ringStage, 1, RingStage.trainingCount or #RingStage.names) then
            return notify(p, "Choose a Smash arena.")
        end
        -- Full-map practice uses the saved owned heroes, not saved gear.
        -- A locked or incomplete lineup falls back to the owned starters.
        local data = u.account.data
        local team = if P.allowedTeam(data,data.teams[2]) then table.clone(data.teams[2]) else table.clone(C.starters)
        -- Public slot 1 provides the rival; ringStage controls only practice geometry.
        return service.solo(p, "practice", 2, 1, 1, team, 1, false, ringStage)
    end

    function service.rematch(p, id)
        local u = sessions[p]
        if not u or u.state ~= "lobby" or u.ticket or u.match or u.shop
            or not env.repo:usable(u.account) then return end
        local replay = u.rematch
        if not replay or type(id) ~= "string" or id ~= replay.id or replay.mode ~= 2 then
            return notify(p, "This result is no longer available to replay.")
        end
        -- Consume before entering any new match or queue. Repeated clicks cannot
        -- reserve two seats. PvP always uses the normal invitation and consent.
        u.rematch = nil
        if replay.kind == "pvp" then return service.queue(p,replay.mode,replay.team) end
        if replay.kind == "endgame" then return service.endgame(p,replay.endgame,replay.team) end
        if replay.kind == "training" then
            -- Revalidate the currently owned selection, including old replays.
            return service.training(p, replay.mode, replay.team[1], replay.ringStage, replay.vesperVariant, replay.showcase)
        end
        local data = u.account.data
        if replay.masteryKey then return service.mastery(p,replay.masteryKey) end
        if replay.scenarioKey then
            if not service.scenario(p,replay.scenarioKey,replay.adCreative) then notify(p,"This introductory scenario has been completed.") end
            return
        end
        if replay.regionalNode then return service.regional(p,replay.regionalNode,replay.team) end
        if replay.onboarding and P.firstBattleAvailable(data) then return service.firstBattle(p) end
        if replay.kind == "campaign" then
            if not P.canStart(data, replay.mode, replay.tier, replay.map)
                or not P.allowedTeam(data, replay.team, true) then
                return notify(p, "This campaign lineup is no longer available.")
            end
        elseif replay.kind ~= "practice" or not P.allowedTeam(data, replay.team) then
            return notify(p, "This practice lineup is no longer available.")
        end
        return service.solo(p, replay.kind, replay.mode, replay.tier, replay.map, replay.team,
            replay.kit, replay.lesson, replay.ringStage)
    end

    function service.response(p, op, id)
        local u = sessions[p]
        local offer = u.offer
        if not offer or id ~= offer.id or offers[id] ~= offer then return end
        if env.now() >= offer.deadline then
            dissolve(offer, nil, "Invitation expired.", true)
            return
        end
        if op == "decline" then
            dissolve(offer, p, "Invitation declined.")
            return
        end
        if offer.accepted[p] then return end
        offer.accepted[p] = true
        local ready = true
        for _, t in offer.tickets do
            if not valid(t) then
                dissolve(offer, t.p, "Invitation no longer valid.")
                return
            end
            if not offer.accepted[t.p] then ready = false end
        end
        if not ready then
            sendOffer(offer)
            return
        end
        offers[id] = nil
        start(offer.tickets, offer.map)
    end

    function service.practice(p)
        local u = sessions[p]
        local ticket = u and u.ticket
        -- Never interrupt an invitation or turn a rated seat into a bot seat.
        if not ticket or u.state ~= "queue" or u.offer or u.match
            or ticket.kind ~= "pvp" or ticket.mode ~= 2
            or not queue.byPlayer[p] then return end
        if not valid(ticket) then
            return cancel(ticket, "That search is no longer available.")
        end
        if not botOfferAvailable(ticket) then
            return notify(p, "An unranked bot match opens after 30 seconds in the Smash queue.")
        end
        -- The selected trio and map remain server-owned. Practice has its own
        -- match kind and settlement, grants 0 XP, and never saves this trio.
        local map = env.randomMap(2)
        if queue:remove(p) ~= ticket then return end
        return service.solo(p, "practice", 2, 2, map, ticket.team, 1)
    end

    function service.leave(p, void)
        local u = sessions[p]
        if u.offer then dissolve(u.offer, p, "Search cancelled.")
        elseif u.ticket then cancel(u.ticket, "Search cancelled.")
        elseif u.match then
            local handle = u.match
            -- A result is earned at the last simulation tick, before the victory animation.
            if not void and handle.adapter.outcome then
                local winner, active, credit = handle.adapter:outcome(handle.id)
                if winner ~= nil then
                    handle.adapter:stop(handle.id)
                    finish(handle, winner, active,nil,nil,credit)
                    return
                end
            end
            stop(handle, "Match interrupted. No result was recorded.", if void then nil else p)
        end
    end

    function service.tick(now)
        for _, handle in matches do
            if now >= handle.expires then stop(handle, "The arena timed out.")
            elseif handle.match.kind == "cup" and handle.match.week ~= week() then
                stop(handle, "The tournament week has ended.")
            end
        end
        for _, offer in offers do
            if now >= offer.deadline then dissolve(offer, nil, "Invitation expired.", true)
            elseif offer.tickets[1].week and offer.tickets[1].week ~= week() then
                dissolve(offer, nil, "The tournament week has ended.")
            end
        end
        for p in queue.byPlayer do
            local t = sessions[p].ticket
            if not valid(t) then cancel(t, "That search has ended.") end
        end
        for _, group in queue:take(now) do invite(group, now) end
        for p in queue.byPlayer do queued(sessions[p].ticket) end
    end
    return service
end

return table.freeze(Matches)
