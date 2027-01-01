-- Only server-owned records feed level, access, gates and rewards.
local Progress = {}
local function int(n, lo, hi)
    return type(n) == "number" and n % 1 == 0 and n >= lo and n <= hi
end

local function array(t, n)
    if type(t) ~= "table" or #t ~= n then return false end
    local count = 0
    for i in t do
        if not int(i, 1, n) then return false end
        count += 1
    end
    return count == n
end

local function copy(t)
    if type(t) ~= "table" then return t end
    local result = {}
    for k, v in t do result[k] = copy(v) end
    return result
end

Progress.int, Progress.copy = int, copy

function Progress.new(C, Tiers, Cup, Music)
    local P = {}

    -- Optional additive V2 commerce row. Old records remain valid without it.
    function P.ensureCommerce(data)
        if not data.commerce then
            data.commerce = {version=1,campaignXp=0,xpBoost=0,tokens=0,
                earned={},cosmetics={},passes={},receipts={},firstPurchase=false}
        end
        return data.commerce
    end

    local function validCommerce(c)
        if c==nil then return true end
        if type(c)~="table" or c.version~=1 or not int(c.campaignXp,0,2000)
            or not int(c.xpBoost,0,1e9) or not int(c.tokens,0,1e9)
            or (c.noXpRatedLosses~=nil and not int(c.noXpRatedLosses,0,1e9))
            or type(c.firstPurchase)~="boolean" or (c.firstVictory~=nil and c.firstVictory~=true) or type(c.earned)~="table"
            or type(c.cosmetics)~="table" or type(c.passes)~="table" or type(c.receipts)~="table" then return false end
        for code,owned in c.earned do
            if not C.levels[code] or owned~=true then return false end
        end
        for _,map in {c.cosmetics,c.passes} do
            for code,owned in map do
                if type(code)~="string" or #code>96 or owned~=true then return false end
            end
        end
        -- Payment receipt keys are never evicted. A receipt is acknowledged
        -- only when its grant and ledger entry have both been durably saved.
        for receipt,key in c.receipts do
            if type(receipt)~="string" or #receipt<1 or #receipt>96
                or type(key)~="string" or #key<1 or #key>96 then return false end
        end
        if c.masteryMedals~=nil then
            if type(c.masteryMedals)~="table" then return false end
            local count=0
            for key,rank in c.masteryMedals do
                count+=1
                if not C.mastery(key) or not int(rank,1,4) or count>21 then return false end
            end
        end
        if c.trialRecords~=nil then
            if type(c.trialRecords)~="table" then return false end
            local count=0
            for key,time in c.trialRecords do
                count+=1
                if type(key)~="string" or #key>90 or not int(time,1,7200000) or count>512 then return false end
            end
        end
        return (c.daily==nil or (P.validDaily~=nil and P.validDaily(c.daily)))
            and (c.endgame==nil or (P.validEndgame~=nil and P.validEndgame(c.endgame)))
            and (c.regionProgress==nil or (type(c.regionProgress)=="table" and c.regionProgress.version==1 and int(c.regionProgress.clears,0,75)))
    end

    function P.tokenCost(code)
        local level=C.levels[code]
        if not level or level==0 then return nil end
        return if level<=50 then 1 elseif level<=90 then 2 elseif level<=120 then 3 else 4
    end

    function P.newProfile(legacy)
        if legacy == nil then legacy = {} end
        if type(legacy) ~= "table" then return nil end
        for _, key in {"xp", "runs"} do
            if legacy[key] ~= nil and not int(legacy[key], 0, 1e9 - 1) then return nil end
        end
        local played = (legacy.xp or 0) > 0 or (legacy.runs or 0) > 0
        local shown = type(legacy.raptorSeen) == "table" and legacy.raptorSeen.firstPlay == true
        local data = {
            version = 2, done = {}, xp = table.create(4, 0), best = 0,
            wins = table.create(4, 0), plays = table.create(4, 0), rating = table.create(4, 1500),
            avatar = C.starters[1], teams = {}, campaignTeams = {}, kits = table.create(5, 1), teamRevision = 0,
            purchased = {}, grandfathered = played, introduced = played or shown or legacy.tour == true,
            music = Music.open(legacy).value, claims = {}, receipts = {},
        }
        P.ensureCommerce(data)
        for i = 1, 3 do data.done[i] = table.create(4, 0) end
        for i = 1, 5 do data.teams[i] = table.clone(C.starters) end
        for i = 1, 4 do data.campaignTeams[i] = table.clone(C.starters) end
        return data
    end

    local function validTeam(team)
        if not array(team, 3) then return false end
        local seen = {}
        for _, code in team do
            if type(code) ~= "string" or not C.levels[code] or seen[code] then return false end
            seen[code] = true
        end
        return true
    end

    -- The saved profile uses string keys for sparse modes. Keep catalog and
    -- price checks out of profile acquisition so repricing cannot lock an account.
    local function codes(list, max)
        if type(list) ~= "table" or #list > max or not array(list, #list) then return false end
        for _, code in list do
            if type(code) ~= "string" or #code > 96 then return false end
        end
        return true
    end

    local function storedBuild(build, team)
        if type(build) ~= "table" or not int(build.side, 1, 2)
            or not array(build.heroes, 3) or not codes(build.bag, 5000) then return false end
        local lineup = {}
        for i, hero in build.heroes do
            if type(hero) ~= "table" or not codes(hero.gear, 6) or #hero.gear ~= 6
                or not codes(hero.books, 5000) or (team and hero.code ~= team[i]) then return false end
            lineup[i] = hero.code
        end
        return validTeam(lineup)
    end

    local function validShop(data)
        if data.shops ~= nil then
            if type(data.shops) ~= "table" then return false end
            for key, build in data.shops do
                if type(key) ~= "string" or not key:match("^[1-5]$")
                    or not storedBuild(build, data.teams[tonumber(key)]) then return false end
            end
        end
        local slots = data.shopPresets
        if slots ~= nil then
            if type(slots) ~= "table" or #slots > 10 or not array(slots, #slots) then return false end
            for _, build in slots do
                if build ~= false and not storedBuild(build) then return false end
            end
        end
        return true
    end

    function P.valid(data)
        if type(data) ~= "table" or data.version ~= 2 or not int(data.best, 0, 10)
            or type(data.grandfathered) ~= "boolean" or type(data.introduced) ~= "boolean"
            or type(data.purchased) ~= "table" or type(data.claims) ~= "table"
            or type(data.avatar) ~= "string" or not C.levels[data.avatar]
            or not Music.validate(data.music) or not array(data.done, 3)
            or not array(data.xp, 4) or not array(data.wins, 4) or not array(data.plays, 4)
            or not array(data.rating, 4) or not array(data.teams, 5) or not array(data.kits, 5)
            or not array(data.campaignTeams, 4) or not int(data.teamRevision, 0, 1e12)
            or type(data.receipts) ~= "table" or #data.receipts > 64
            or not array(data.receipts, #data.receipts) then return false end
        for _, receipt in data.receipts do
            if type(receipt) ~= "string" or #receipt > 96 then return false end
        end
        for code, granted in data.purchased do
            if granted ~= true or not C.levels[code] then return false end
        end
        for key, pending in data.claims do
            if not Cup.validClaim(pending) or type(key) ~= "string" or not key:match("^%d+$")
                or not int(tonumber(key), 0, 100000) then return false end
        end
        if data.last ~= nil then
            local a = data.last
            if type(a) ~= "table" or not int(a.week, 0, 100000) or not int(a.total, 1, 1e9)
                or not int(a.place, 1, a.total) or not int(a.award, 1, 10)
                or not int(a.gained, 0, a.award) or a.award > data.best then return false end
        end
        if data.lastCampaign~=nil then
            local at=data.lastCampaign
            if type(at)~="table" or not int(at.mode,1,4) or not int(at.tier,1,3)
                or not int(at.stage,1,5) then return false end
        end
        for tier, rows in data.done do
            if not array(rows, 4) then return false end
            for mode, count in rows do
                if not int(count, 0, 5) or (tier > 1 and count > data.done[tier - 1][mode]) then return false end
            end
        end
        for mode = 1, 4 do
            local noXpLosses=if mode==2 and data.commerce then data.commerce.noXpRatedLosses or 0 else 0
            if not int(noXpLosses,0,1e9) then return false end
            if not int(data.xp[mode], 0, 2000) or not int(data.rating[mode], 0, 10000)
                or not int(data.plays[mode], 0, 1e9) or not int(data.wins[mode], 0, data.plays[mode])
                or data.xp[mode] % 10 ~= 0 or data.xp[mode] > data.plays[mode] * 50
                or noXpLosses>data.plays[mode]-data.wins[mode]
                or data.xp[mode] < math.min(2000, (data.plays[mode]-noXpLosses) * 30)
                or not validTeam(data.campaignTeams[mode])
                or (data.xp[mode] > 0 and (if mode==2 then not C.unlocked(data,2) else data.done[1][mode]~=5)) then return false end
        end
        for mode = 1, 5 do
            if not validTeam(data.teams[mode]) or not int(data.kits[mode], 1, 3) then return false end
        end
        if not validShop(data) or not validCommerce(data.commerce) then return false end
        if data.cup ~= nil then
            if not Cup.valid(data.cup, validTeam, int, array) or C.level(data) < 100
                or data.cup.kit ~= data.kits[5]
                or (data.cup.shop ~= nil and not storedBuild(data.cup.shop, data.cup.team)) then return false end
            for i, code in data.cup.team do
                if code ~= data.teams[5][i] then return false end
            end
        end
        return true
    end

    -- The game-pass verifier is the only source of paid access. Free in the old
    -- catalog does not imply a new account has already unlocked that hero.
    function P.grantVerified(data, rights)
        if not rights then return false end
        local changed = false
        for _, code in C.order do
            local tier = Tiers.byCode[code]
            local verified = rights.eclipseBundle == true and tier ~= "Free"
                or (code == "Vesp" and rights.vesper == true)
                or (tier == "Legendary" and rights.individual and rights.individual[code] == true)
                or (tier == "Pass" and rights.passes and rights.passes[Tiers.team[code]] == true)
            if verified and not data.purchased[code] then
                data.purchased[code] = true
                changed = true
            end
        end
        return changed
    end

    -- Campaign uses earned levels or verified purchases only. Legacy profile
    -- compatibility still applies to lobby and competitive roster access.
    function P.campaignOwned(data)
        local owned, level = {}, C.level(data)
        for _, code in C.order do
            if C.levels[code] <= level or data.purchased[code] == true
                or (data.commerce and data.commerce.earned[code] == true) then
                owned[code] = true
            end
        end
        return owned
    end

    -- The caller accepts only a server catalog row, never client quantities.
    function P.grantShop(data,row,receipt)
        if type(row)~="table" or type(row.key)~="string" or #row.key<1 or #row.key>96 then return false end
        local c=P.ensureCommerce(data)
        if row.kind=="pass" then
            if c.passes[row.key] then return false end
            for _,code in row.heroes or {} do if not C.levels[code] then return false end end
            for _,code in row.heroes or {} do data.purchased[code]=true end
            c.passes[row.key]=true
            return true
        end
        if row.kind~="product" or type(receipt)~="string" or #receipt<1 or #receipt>96 then return false end
        if c.receipts[receipt] then return false end
        if row.key=="xp5" and c.xpBoost<=1e9-5 then
            c.xpBoost+=5
        elseif row.key=="tokens2" or row.key=="tokens6" then
            local amount=if row.key=="tokens2" then 2 else 6
            if not c.firstPurchase then amount*=2 end
            if c.tokens>1e9-amount then return false end
            c.tokens+=amount
            c.firstPurchase=true
        elseif row.cosmetic then
            c.cosmetics[row.cosmetic]=true
        else
            return false
        end
        c.receipts[receipt]=row.key
        return true
    end

    function P.redeemHero(data,code)
        if type(code)~="string" then return false end
        local cost=P.tokenCost(code)
        if not cost or P.owned(data)[code] then return false end
        local c=P.ensureCommerce(data)
        if c.tokens<cost then return false end
        c.tokens-=cost
        c.earned[code]=true
        return true
    end

    function P.owned(data)
        local owned = P.campaignOwned(data)
        if data.grandfathered then
            for _, code in C.order do
                if Tiers.byCode[code] == "Free" then owned[code] = true end
            end
        end
        return owned
    end

    -- Keep each permitted saved slot. Replace a locked slot only in the
    -- presented lineup; the actual stored preference is not changed.
    function P.campaignTeam(data, mode, owned)
        owned = owned or P.campaignOwned(data)
        local team, seen = {}, {}
        for i, code in data.campaignTeams[mode] do
            if owned[code] and not seen[code] then
                team[i], seen[code] = code, true
            end
        end
        for slot = 1, 3 do
            if team[slot] then continue end
            for _, code in C.starters do
                if owned[code] and not seen[code] then
                    team[slot], seen[code] = code, true
                    break
                end
            end
        end
        return team
    end

    -- Match access comes from progress or a verified purchase. The lobby
    -- uses the same Base unlocks, but requires paid access for higher tiers.
    function P.wearable(data, owned)
        local available = {}
        for code in owned or P.owned(data) do
            if Tiers.byCode[code] == "Free" or data.purchased[code] == true then
                available[code] = true
            end
        end
        return available
    end

    function P.allowedTeam(data, team, campaign)
        if not validTeam(team) then return false end
        local owned = if campaign then P.campaignOwned(data) else P.owned(data)
        for _, code in team do if not owned[code] then return false end end
        return true
    end

    function P.choose(data, mode, team, kit)
        if not int(mode, 1, 5) or (mode~=5 and not C.active(mode)) or not int(kit, 1, 3) or (mode == 5 and data.cup ~= nil)
            or not P.allowedTeam(data, team) then return false end
        if data.shops then data.shops[tostring(mode)] = nil end
        data.teams[mode], data.kits[mode] = table.clone(team), kit
        data.teamRevision += 1
        return true
    end

    function P.canStart(data, mode, tier, stage)
        return int(mode, 1, 4) and int(tier, 1, 3) and int(stage, 1, 5)
            and C.ready(data, mode, tier, stage)
    end

    function P.firstBattleAvailable(data)
        return not data.grandfathered and C.legacyLevel(data)==0 and data.done[1][2]==0
            and C.regionalClears(data)==0 and not (data.commerce and data.commerce.firstVictory) and P.canStart(data,2,1,1)
    end

    function P.state(data, week, board, id, rights)
        local owned = P.owned(data)
        local wearable = P.wearable(data, owned)
        local campaignOwned, campaignTeams = P.campaignOwned(data), {}
        for mode = 1, 4 do
            campaignTeams[mode] = P.campaignTeam(data, mode, campaignOwned)
        end
        -- Keep a stored preference intact while a previous purchase is being verified.
        local avatar = if wearable[data.avatar] then data.avatar else C.starters[1]
        local customKits = {}
        for mode = 1, 5 do
            customKits[mode] = data.shops ~= nil and data.shops[tostring(mode)] ~= nil
        end
        return {customKits = customKits, done = data.done, xp = data.xp, best = data.best, level = C.level(data),
            owned = owned, wearable = wearable, avatar = avatar, kits = data.kits, teams = data.teams,
            campaignOwned = campaignOwned, campaignTeams = campaignTeams,
            teamRevision = data.teamRevision, lastCampaign = data.lastCampaign,
            wins = data.wins, plays = data.plays, rating = data.rating, collection = rights,
            intro = not data.introduced, firstBattleAvailable=P.firstBattleAvailable(data), regionalClears=C.regionalClears(data), masteryTimes=data.commerce and data.commerce.trialRecords or {}, masteryMedals=data.commerce and data.commerce.masteryMedals or {}, purchased = data.purchased, grandfathered = data.grandfathered,
            cup = Cup.view(data, week, board, id)}
    end

    -- Only the server clock can open a daily window. A backward clock never
    -- reopens a consumed day. Missing optional records are valid legacy data.
    local dailyKinds={wins=true,ringouts=true,pvp=true}
    local MAX_DAILY_DAY=10000000
    local MAX_TOKENS=1000000000
    local function utcDay(utc)
        if not int(utc,0,MAX_DAILY_DAY*86400) then return nil end
        return math.floor(utc/86400)
    end
    local function dailyDefaults()
        return {day=-1,lastClaim=-1,streak=0,wins=0,ringouts=0,pvp=0,
            claimed={},campaignAwards={},campaignLossAwards={},ratedLossAwards={},boostOwed=0}
    end
    function P.validDaily(row)
        if row==nil then return true end
        if type(row)~="table" or not int(row.day,-1,MAX_DAILY_DAY)
            or not int(row.lastClaim,-1,row.day) or not int(row.streak,0,6)
            or not int(row.wins,0,3) or not int(row.ringouts,0,10) or not int(row.pvp,0,1)
            or not int(row.boostOwed,0,MAX_TOKENS)
            or type(row.claimed)~="table" or type(row.campaignAwards)~="table" then return false end
        local allowed={day=true,lastClaim=true,streak=true,wins=true,ringouts=true,pvp=true,
            claimed=true,campaignAwards=true,campaignLossAwards=true,ratedLossAwards=true,boostOwed=true}
        for key in row do if not allowed[key] then return false end end
        for key,value in row.claimed do if not dailyKinds[key] or value~=true then return false end end
        for key,value in row.campaignAwards do
            local n=if type(key)=="string" then tonumber(key) else nil
            if not int(n,1,15) or tostring(n)~=key or value~=true then return false end
        end
        -- Optional on legacy rows, bounded on every new write.
        for _,field in {"campaignLossAwards","ratedLossAwards"} do
            local awards=row[field]
            if awards~=nil then
                if type(awards)~="table" then return false end
                local count=0
                for key,value in awards do
                    count+=1
                    local n=if type(key)=="string" then tonumber(key) else nil
                    local maximum=if field=="campaignLossAwards" then 15 else 2^53-1
                    if not int(n,1,maximum) or tostring(n)~=key or value~=true
                        or count>(if field=="campaignLossAwards" then 3 else 5) then return false end
                end
            end
        end
        return true
    end
    local function dailyWindow(data,utc)
        local day=utcDay(utc)
        if not day then return nil end
        local existing=data.commerce and data.commerce.daily
        if existing and existing.day>day then return nil end
        local commerce=P.ensureCommerce(data)
        local daily=commerce.daily
        if not daily then daily=dailyDefaults() commerce.daily=daily end
        if day>daily.day then
            daily.day=day
            daily.wins,daily.ringouts,daily.pvp=0,0,0
            daily.claimed,daily.campaignAwards={},{}
            daily.campaignLossAwards,daily.ratedLossAwards={},{}
        end
        daily.campaignLossAwards=daily.campaignLossAwards or {}
        daily.ratedLossAwards=daily.ratedLossAwards or {}
        return daily,commerce
    end
    -- Derived menu state shares the authoritative unlock formula.
    function P.progressView(data,owned)
        owned=owned or P.owned(data)
        local level=C.level(data)
        local campaignXp=if data.commerce then data.commerce.campaignXp or 0 else 0
        local soloXp=if data.commerce and data.commerce.endgame then data.commerce.endgame.xp or 0 else 0
        local combined=math.min(2000,data.xp[2]+campaignXp+soloXp)
        local clears=C.smashProgress(data)
        local nextHero
        for _,code in C.order do
            if not owned[code] and C.levels[code]>level then
                nextHero={code=code,name=C.names[code],level=C.levels[code],levelsRemaining=C.levels[code]-level}
                break
            end
        end
        return {level=level,legacyLevel=C.legacyLevel(data),smashLevel=C.smashLevel(data),
            smashCampaignXP=campaignXp,smashSoloXP=soloXp,smashRatedXP=data.xp[2],combinedXP=combined,
            xpIntoStep=if combined==2000 then 100 else combined%100,xpStepSize=100,
            campaignClears=clears,nextHero=nextHero}
    end
    -- Pure view; opening a menu does not claim a reward or modify a profile.
    function P.dailyView(data,utc)
        local day=utcDay(utc)
        local row=data.commerce and data.commerce.daily or dailyDefaults()
        local current=day~=nil and day==row.day
        return {day=day or row.day,streak=row.streak,streakClaimed=day==nil or day<=row.lastClaim,
            wins=if current then row.wins else 0,ringouts=if current then row.ringouts else 0,
            pvp=if current then row.pvp else 0,claimed=if current then copy(row.claimed) else {},
            boostOwed=row.boostOwed,unavailable=day==nil or day<row.day}
    end
    -- Missing days pause the seven-day cycle. No reset penalty or paid repair.
    local dailyExtra
    function P.claimDaily(data,kind,utc)
        if kind~="streak" and not dailyKinds[kind] then return false,"Choose a daily reward." end
        local view=P.dailyView(data,utc)
        if view.unavailable then return false,"Daily rewards are unavailable right now." end
        local state=data.commerce
        local wouldToken=kind~="streak" or view.streak==6
        if wouldToken and state and state.tokens>=MAX_TOKENS then return false,"Token balance is full." end
        if kind=="streak" then
            if view.streakClaimed then return false,"Today's streak reward is already claimed." end
        else
            local need=if kind=="wins" then 3 elseif kind=="ringouts" then 10 else 1
            if view[kind]<need or view.claimed[kind] then return false,"Complete the daily quest first (once per day)." end
            if kind=="wins" and state and state.xpBoost>=5 and view.boostOwed>=MAX_TOKENS then
                return false,"Free boost bank is full. Use a campaign boost first."
            end
        end
        local row,commerce=dailyWindow(data,utc)
        if not row then return false,"Daily rewards are unavailable right now." end
        if kind=="streak" then
            row.lastClaim=row.day
            row.streak+=1
            if row.streak==7 then
                commerce.tokens+=1
                row.streak=0
            end
        else
            row.claimed[kind]=true
            commerce.tokens+=1
            if kind=="wins" then
                -- Bank free uses durably when a paid or earned boost is already stocked.
                if commerce.xpBoost<5 then commerce.xpBoost+=1 else row.boostOwed+=1 end
            end
        end
        dailyExtra(data,kind,utc,row,commerce)
        return true
    end
    local function officialCredit(match,op)
        return match.mode==2 and op.active==true and op.participated==true
            and (match.kind=="campaign" or (match.kind=="pvp" and op.public==true))
            and utcDay(op.utc)~=nil
    end
    local function campaignAward(data,match,op,report)
        if not report.win or not officialCredit(match,op) then return end
        local current=data.commerce and data.commerce.campaignXp or 0
        local solo=if data.commerce and data.commerce.endgame then data.commerce.endgame.xp or 0 else 0
        local remaining=math.max(0,2000-math.min(2000,data.xp[2]+current+solo))
        if remaining<=0 then return end
        local row,commerce=dailyWindow(data,op.utc)
        if not row then return end
        local node=tostring((match.tier-1)*5+match.stage)
        if row.campaignAwards[node] then return end
        -- No paid power: the boost changes XP only, never the match's combat rules.
        if commerce.xpBoost==0 and row.boostOwed>0 then
            row.boostOwed-=1
            commerce.xpBoost+=1
        end
        local boosted=commerce.xpBoost>0
        local amount=math.min(remaining,if boosted then 60 else 40)
        if amount<=0 then return end
        row.campaignAwards[node]=true
        commerce.campaignXp+=amount
        if boosted then
            commerce.xpBoost-=1
            if commerce.xpBoost<5 and row.boostOwed>0 then row.boostOwed-=1 commerce.xpBoost+=1 end
        end
        report.xp,report.campaignXP,report.boostUsed=amount,commerce.campaignXp,boosted
    end
    local function defeatCredit(match,op,report)
        return not report.win and not report.draw and op.combatHit==true
            and type(op.damageDealt)=="number" and op.damageDealt>0 and op.damageDealt<=1000000
            and int(op.rivalKOs,1,3) and type(op.matchSeconds)=="number" and op.matchSeconds>=10
            and officialCredit(match,op)
    end
    local function countEntries(t)
        local n=0
        for _ in t do n+=1 end
        return n
    end
    local function campaignDefeatAward(data,match,op,report)
        if not defeatCredit(match,op,report) then return end
        local current=data.commerce and data.commerce.campaignXp or 0
        local solo=if data.commerce and data.commerce.endgame then data.commerce.endgame.xp or 0 else 0
        local amount=math.min(30,math.max(0,2000-math.min(2000,data.xp[2]+current+solo)))
        if amount<=0 then return end
        local row,commerce=dailyWindow(data,op.utc)
        if not row then return end
        local node=tostring((match.tier-1)*5+match.stage)
        if row.campaignAwards[node] or row.campaignLossAwards[node] or countEntries(row.campaignLossAwards)>=3 then return end
        row.campaignLossAwards[node]=true
        commerce.campaignXp+=amount
        report.xp=amount
        report.campaignXP=commerce.campaignXp
        report.lossXP=true
        report.reason="Eligible campaign defeat XP."
        -- Paid/free win boosters are never consumed by a loss.
    end
    local function ratedDefeatAward(data,match,op,report)
        if not defeatCredit(match,op,report) or type(op.rivals)~="table" or #op.rivals~=1
            or not int(op.rivals[1],1,2^53-1) then return 0 end
        local amount=math.min(40,2000-data.xp[2])
        if amount<=0 then return 0 end
        local row=dailyWindow(data,op.utc)
        if not row then return 0 end
        local rival=tostring(op.rivals[1])
        if row.ratedLossAwards[rival] or countEntries(row.ratedLossAwards)>=5 then return 0 end
        row.ratedLossAwards[rival]=true
        report.lossXP=true
        return amount
    end
    local function recordDaily(data,match,op,report)
        if not officialCredit(match,op) then return end
        local row=dailyWindow(data,op.utc)
        if not row then return end
        if report.win then row.wins=math.min(3,row.wins+1) end
        if int(op.ringouts,0,3) then row.ringouts=math.min(10,row.ringouts+op.ringouts) end
        if match.kind=="pvp" then row.pvp=1 end
    end

    -- Free reward ledger. UTC windows are server-driven and monotonic.
    local chestOdds={gold=40,cosmeticShards=25,boost=20,tokenShard=10,cosmetic=4,token=1}
    local weeklyNeeds={wins=15,boss=1,mastery=10}
    local soloKinds={boss=true,survival=true}
    local cosmetics={"free_frame_amber","free_frame_silver","free_trail_crystal","free_trail_ember"}
    local function defaultsEndgame()
        return {day=-1,week=-1,xp=0,seed=0,soloAwards={},gold=0,cosmeticShards=0,tokenShards=0,chests=0,opened=0,
            victoryCount=0,weeklyWinsToday=0,masteryToday=0,keys={},dailyChest=false,streakChest=false,
            wins=0,boss=0,mastery=0,claimed={}}
    end
    function P.validEndgame(e)
        if e==nil then return true end
        if type(e)~="table" then return false end
        local defaults=defaultsEndgame()
        for k in e do if defaults[k]==nil then return false end end
        for _,k in {"day","week"} do if not int(e[k],-1,MAX_DAILY_DAY) then return false end end
        if e.week~=math.floor(e.day/7) or not int(e.xp,0,2000) or not int(e.gold,0,MAX_TOKENS)
            or not int(e.cosmeticShards,0,MAX_TOKENS) or not int(e.tokenShards,0,9)
            or not int(e.seed,1,2147483646) or type(e.soloAwards)~="table"
            or not int(e.chests,0,30) or not int(e.opened,0,MAX_TOKENS)
            or not int(e.victoryCount,0,3) or not int(e.weeklyWinsToday,0,3) or not int(e.masteryToday,0,3)
            or type(e.keys)~="table" or type(e.claimed)~="table"
            or type(e.dailyChest)~="boolean" or type(e.streakChest)~="boolean" then return false end
        for k,v in e.soloAwards do
            local definition=C.endgame(k)
            if not soloKinds[k] or not definition or not int(v,0,#definition.heroes) then return false end
        end
        local count=0
        for k,v in e.keys do
            count+=1
            if count>64 or type(k)~="string" or #k>40 or v~=true then return false end
            local n=k:match("^campaign:(%d+)$")
            if n then
                if not int(tonumber(n),1,15) then return false end
            elseif k~="pvp" and k~="boss" and k~="bossRush" and k~="survival" and k~="challenge"
                and not k:match("^mastery:[%w_-]+$") then return false end
        end
        for k,n in weeklyNeeds do if not int(e[k],0,n) then return false end end
        for k,v in e.claimed do
            if not weeklyNeeds[k] or v~=true or e[k]<weeklyNeeds[k] then return false end
        end
        return true
    end
    local function endgameWindow(data,utc)
        local day=utcDay(utc)
        local existing=data.commerce and data.commerce.endgame
        if not day or (existing and day<existing.day) then return nil end
        local c=P.ensureCommerce(data)
        local e=existing or defaultsEndgame()
        if not existing then e.seed=Random.new():NextInteger(1,2147483646) end
        c.endgame=e
        if day>e.day then
            e.day=day
            e.keys,e.soloAwards,e.victoryCount,e.weeklyWinsToday,e.masteryToday={},{},0,0,0
            e.dailyChest,e.streakChest=false,false
        end
        local week=math.floor(day/7)
        if week>e.week then
            e.week=week
            e.wins,e.boss,e.mastery,e.claimed=0,0,0,{}
        end
        return e,c
    end
    local function addGold(e,n) e.gold=math.min(MAX_TOKENS,e.gold+n) end
    local function addShards(e,n) e.cosmeticShards=math.min(MAX_TOKENS,e.cosmeticShards+n) end
    local function addChest(e)
        if e.chests>=30 then return false end
        e.chests+=1
        return true
    end
    local function freeBoost(c,daily,n)
        local available=math.min(n,math.max(0,5-c.xpBoost))
        c.xpBoost+=available
        daily.boostOwed=math.min(MAX_TOKENS,daily.boostOwed+n-available)
    end
    local function nextOdds(e)
        local nextOpen=e.opened+1
        if nextOpen%20==0 then return {cosmetic=100},true end
        if nextOpen%10==0 then return {tokenShard=100},false end
        return copy(chestOdds),false
    end
    function P.endgameView(data,utc)
        local e=data.commerce and data.commerce.endgame or defaultsEndgame()
        local day=utcDay(utc)
        local week=if day then math.floor(day/7) else -1
        local odds,bonus=nextOdds(e)
        return {gold=e.gold,cosmeticShards=e.cosmeticShards,tokenShards=e.tokenShards,
            xp=e.xp,chests=e.chests,opened=e.opened,nextChestId=e.opened+1,odds=odds,baseOdds=copy(chestOdds),
            bonusTokenShard=bonus,shardPity=10-e.opened%10,cosmeticPity=20-e.opened%20,
            chestCap=30,dailyVictoryCap=3,weekly={wins=if week==e.week then e.wins else 0,
                boss=if week==e.week then e.boss else 0,mastery=if week==e.week then e.mastery else 0,
                claimed=if week==e.week then copy(e.claimed) else {},needs=copy(weeklyNeeds),week=week},
            unavailable=day==nil or day<e.day}
    end
    local function addTokenShard(e,c,reward)
        e.tokenShards+=1
        if e.tokenShards==10 then
            e.tokenShards=0
            c.tokens+=1
            reward.token=(reward.token or 0)+1
        end
        reward.tokenShard=(reward.tokenShard or 0)+1
    end
    local function grantCosmetic(e,c,key,reward)
        if c.cosmetics[key] then
            addGold(e,100)
            addShards(e,5)
            reward.duplicate=key
            reward.gold=(reward.gold or 0)+100
            reward.cosmeticShards=(reward.cosmeticShards or 0)+5
        else
            c.cosmetics[key]=true
            reward.cosmetic=key
        end
    end
    function P.claimChest(data,utc,id)
        local view=P.endgameView(data,utc)
        if view.unavailable or view.chests<1 or view.opened>=MAX_TOKENS then return false,"No earned chest available." end
        if not int(id,1,MAX_TOKENS) or id~=view.nextChestId then return false,"Chest request is stale. Refresh rewards." end
        local c=data.commerce
        -- Refuse at impossible inventory ceilings before rolling, not selectively after seeing a result.
        if c.tokens>=MAX_TOKENS or (c.daily and c.daily.boostOwed>=MAX_TOKENS) then
            return false,"Reward storage is full."
        end
        local e=endgameWindow(data,utc)
        local daily=dailyWindow(data,utc)
        if not e or not daily then return false,"Rewards unavailable." end
        -- Secret persisted profile seed plus monotone open serial: retries are stable.
        local chestRng=Random.new((e.seed+id*104729)%2147483647)
        local roll=chestRng:NextInteger(1,100)
        local kind
        if view.bonusTokenShard then kind="cosmetic"
        elseif view.shardPity==1 then kind="tokenShard"
        elseif roll<=40 then kind="gold"
        elseif roll<=65 then kind="cosmeticShards"
        elseif roll<=85 then kind="boost"
        elseif roll<=95 then kind="tokenShard"
        elseif roll<=99 then kind="cosmetic"
        else kind="token" end
        local reward={kind=kind,id=id}
        e.chests-=1
        e.opened+=1
        reward.chestsRemaining=e.chests
        if kind=="gold" then addGold(e,100) reward.gold=100
        elseif kind=="cosmeticShards" then addShards(e,5) reward.cosmeticShards=5
        elseif kind=="boost" then freeBoost(c,daily,1) reward.boost=1
        elseif kind=="tokenShard" then addTokenShard(e,c,reward)
        elseif kind=="token" then c.tokens+=1 reward.token=1
        else grantCosmetic(e,c,cosmetics[chestRng:NextInteger(1,#cosmetics)],reward) end
        if view.bonusTokenShard then addTokenShard(e,c,reward) end
        return true,reward
    end
    function P.claimWeekly(data,kind,utc)
        if type(kind)~="string" or not weeklyNeeds[kind] then return false,"Choose a weekly quest." end
        local view=P.endgameView(data,utc)
        if view.unavailable or view.weekly.claimed[kind] or view.weekly[kind]<weeklyNeeds[kind] then
            return false,"Complete the weekly quest first." end
        if kind~="boss" and data.commerce.tokens>=MAX_TOKENS then return false,"Token balance full." end
        local e,c=endgameWindow(data,utc)
        e.claimed[kind]=true
        local reward={kind=kind}
        if kind=="boss" then
            local key=cosmetics[e.week%#cosmetics+1]
            grantCosmetic(e,c,key,reward)
        else c.tokens+=1 reward.token=1 end
        return true,reward
    end
    local function recordVictory(e,key,report,weekly)
        if e.keys[key] then return end
        e.keys[key]=true
        if e.victoryCount<3 and addChest(e) then e.victoryCount+=1 report.chest=true end
        if weekly and e.weeklyWinsToday<3 then
            e.weeklyWinsToday+=1
            e.wins=math.min(15,e.wins+1)
        end
    end
    function P.ensureEndgame(data,utc)
        return endgameWindow(data,utc)
    end
    function P.recordSoloRewards(data,match,op,report)
        local definition=C.endgame(match.endgame)
        if match.mode~=2 or match.kind~="endgame" or not soloKinds[match.endgame] or not definition or not report.win
            or op.active~=true or op.participated~=true or op.soloTotal~=#definition.heroes
            or op.soloClears~=op.soloTotal then return end
        local e=endgameWindow(data,op.utc)
        if not e then return end
        if match.endgame=="boss" then
            if e.keys.boss then return end
            recordVictory(e,"boss",report,true)
            e.boss=1
        else recordVictory(e,"survival",report,true) end
    end
    local function recordEndgame(data,match,op,report)
        if not report.win or not officialCredit(match,op) then return end
        local e=endgameWindow(data,op.utc)
        if not e then return end
        local key=if match.kind=="campaign" then "campaign:"..tostring((match.tier-1)*5+match.stage) else "pvp"
        recordVictory(e,key,report,true)
    end
    dailyExtra=function(data,kind,utc,row,commerce)
        local e=endgameWindow(data,utc)
        if not e then return end
        if kind=="streak" then
            local day=if row.streak==0 then 7 else row.streak
            if day==1 then addGold(e,100)
            elseif day==2 then freeBoost(commerce,row,1)
            elseif day==3 then addGold(e,150)
            elseif day==4 then grantCosmetic(e,commerce,"free_frame_streak",{})
            elseif day==5 then addGold(e,200)
            elseif day==6 then freeBoost(commerce,row,2)
            elseif day==7 and not e.streakChest then e.streakChest=true addChest(e) end
        elseif row.claimed.wins and row.claimed.ringouts and row.claimed.pvp and not e.dailyChest then
            e.dailyChest=true
            addChest(e)
        end
    end

    -- Genuine earned waves are separate from ordinary win/loss XP. A repeat
    -- of the same or shorter run on the same UTC day cannot mint more XP.
    local function soloAward(data,match,op,report)
        local def=C.endgame(match.endgame)
        if match.mode~=2 or not def or not C.endgameUnlocked(data)
            or match.tier~=def.tier or match.stage~=1 or match.map~=1
            or not int(op.soloTotal,0,#def.heroes) or not int(op.soloClears,0,op.soloTotal)
            or (report.win and op.soloTotal~=#def.heroes)
            or (op.soloTimedOut==true and not report.draw) then return false end
        report.endgame=match.endgame
        report.waves=op.soloTotal
        report.qualifiedWaves=op.soloClears
        report.maxWaves=#def.heroes
        report.timedOut=op.soloTimedOut==true
        if op.active~=true or op.participated~=true or op.soloClears==0 then
            report.reason="No qualifying rival defeats. No solo XP."
            return true
        end
        local e,c=P.ensureEndgame(data,op.utc)
        if not e then
            report.reason="Reward window unavailable."
            return true
        end
        local previous=e.soloAwards[match.endgame] or 0
        local best=math.max(previous,op.soloClears)
        local remaining=math.max(0,2000-math.min(2000,data.xp[2]+c.campaignXp+e.xp))
        local xp=math.min(remaining,(best-previous)*def.xpPerWave)
        e.soloAwards[match.endgame]=best
        e.xp+=xp
        report.xp=xp
        report.soloXP=e.xp
        report.reason=if xp>0 then "XP for new qualifying waves." else "Today's qualifying waves already credited or level contribution capped."
        if report.timedOut then report.reason="Time limit reached. "..report.reason end
        local daily=dailyWindow(data,op.utc)
        if daily then
            -- Only newly credited waves count, not repeated same-day runs.
            daily.ringouts=math.min(10,daily.ringouts+best-previous)
        end
        if report.win and op.soloClears==#def.heroes then
            if daily and not e.keys[match.endgame] then
                daily.wins=math.min(3,daily.wins+1)
                -- Legacy field remains pvp; UI labels this quest PvP or full Boss Rush.
                if match.endgame=="boss" then daily.pvp=1 end
            end
            P.recordSoloRewards(data,match,op,report)
        end
        return true
    end

    function P.reward(data, match, op)
        if table.find(data.receipts, op.receipt) then return nil end
        local mode = match.mode
        local report = {kind = match.kind, mode = mode, tier = match.tier, stage = match.stage,
            map = match.map, side = op.side, win = op.winner == op.side, draw = op.winner == 0,
            fresh = false, xp = 0, newHeroes = {}, before = C.level(data), unlocked = false}
        local before = if match.kind == "campaign" then P.campaignOwned(data) else P.owned(data)
        local firstWin=match.kind=="campaign" and mode==2 and match.tier==1 and match.stage==1
            and (not match.regionalNode or match.regionalNode==1) and P.firstBattleAvailable(data) and report.win and op.active==true and op.participated==true
        if match.onboarding and not (match.kind=="campaign" and mode==2 and match.tier==1 and match.stage==1) then return nil end
        if match.kind=="mastery" then
            local def=C.mastery(match.masteryKey)
            if not def or mode~=2 or match.ringStage~=def.mapId or not P.owned(data)[def.hero]
                or not match.teams or not match.teams[1] or match.teams[1][1]~=def.hero then return nil end
            report.masteryKey=def.key;report.masteryHero=def.hero
            report.objectiveSuccess=report.win and op.scenarioSucceeded==true and op.active==true and op.participated==true
            if report.win and not report.objectiveSuccess then return nil end
            if report.objectiveSuccess then
                local seconds=op.matchSeconds
                if type(seconds)~="number" or seconds<=0 or seconds>def.limit+1 then return nil end
                local c=P.ensureCommerce(data)
                c.trialRecords=c.trialRecords or {};c.masteryMedals=c.masteryMedals or {}
                local time=math.max(1,math.round(seconds*1000))
                local medal=C.masteryMedal(def,seconds,op.masteryDamage)
                local old=c.trialRecords[def.key]
                if not old or time<old then c.trialRecords[def.key]=time;report.newRecord=true end
                c.masteryMedals[def.key]=math.max(c.masteryMedals[def.key] or 0,medal)
                report.personalBestMs=c.trialRecords[def.key];report.masteryMedal=medal;report.bestMedal=c.masteryMedals[def.key]
                local complete=true
                for _,trial in C.masteryByHero[def.hero] do if not c.masteryMedals[trial.key] then complete=false break end end
                local badge="mastery_"..def.hero.."_badge"
                if complete and not c.cosmetics[badge] then c.cosmetics[badge]=true;report.masteryBadge=badge end
                report.reason="Mastery progress saved. No combat stat bonuses."
            else report.reason="Objective not completed. Retry this trial." end
        elseif match.kind=="scenario" then
            local def=C.scenario(match.scenarioKey)
            if not def or not def.enabled or mode~=2 or type(match.ringStage)~="number"
                or (match.ringStage~=def.mapId and not table.find(def.fallback,match.ringStage)) then return nil end
            report.scenarioKey=def.key
            report.scenarioId=def.id
            report.adCreative=match.adCreative
            report.objectiveSuccess=report.win and op.scenarioSucceeded==true and op.active==true and op.participated==true
            if report.win and not report.objectiveSuccess then return nil end
            if report.objectiveSuccess then
                local commerce=P.ensureCommerce(data)
                if P.firstBattleAvailable(data) then
                    commerce.firstVictory=true
                    report.firstVictory=true
                    for _,code in C.order do
                        if not before[code] then commerce.earned[code]=true break end
                    end
                end
                if def.kind=="targets" and type(op.matchSeconds)=="number" and op.matchSeconds>0 and op.matchSeconds<=def.limit+1 then
                    commerce.trialRecords=commerce.trialRecords or {}
                    local time=math.max(1,math.round(op.matchSeconds*1000))
                    local old=commerce.trialRecords[def.id]
                    if not old or time<old then commerce.trialRecords[def.id]=time;report.newRecord=true end
                    report.personalBestMs=commerce.trialRecords[def.id]
                end
                report.reason="Objective completed. Continue to Campaign."
            else report.reason="Objective not completed. Try again." end
        elseif match.regionalNode then
            local node=match.regionalNode
            if match.kind~="campaign" or mode~=2 or not C.regionalReady(data,node)
                or match.ringStage~=17+node or match.tier~=C.regionalTier(node) or match.stage~=(node-1)%5+1 then return nil end
            report.regionalNode=node
            if report.win and (op.active~=true or op.participated~=true) then
                report.inactive=true;report.reason="Participate in the battle to earn a clear."
            elseif report.win and node==C.regionalClears(data)+1 then
                local c=P.ensureCommerce(data)
                c.regionProgress={version=1,clears=node}
                report.fresh=true
                local remaining=math.max(0,2000-math.min(2000,data.xp[2]+c.campaignXp+(c.endgame and c.endgame.xp or 0)))
                local daily=if op.utc then dailyWindow(data,op.utc) else nil
                if remaining>0 and officialCredit(match,op) then
                    if daily and c.xpBoost==0 and daily.boostOwed>0 then daily.boostOwed-=1;c.xpBoost+=1 end
                    local boosted=c.xpBoost>0
                    local amount=math.min(remaining,if boosted then 60 else 40)
                    c.campaignXp+=amount
                    if boosted then c.xpBoost-=1 end
                    report.xp,report.campaignXP,report.boostUsed=amount,c.campaignXp,boosted
                end
                report.unlocked=node==5
                report.regionComplete=node%5==0
                report.campaignClear=node==75
            elseif report.win then report.reason="Already cleared. No duplicate regional XP."
            else
                -- Use the existing capped meaningful-loss award; retries
                -- never advance the new path or fabricate a victory.
                campaignDefeatAward(data,match,op,report)
            end
        elseif match.kind == "campaign" then
            if not P.canStart(data, mode, match.tier, match.stage) then return nil end
            data.lastCampaign={mode=mode,tier=match.tier,stage=match.stage}
            if report.win and ((mode==2 and (op.active~=true or op.participated~=true))
                or (mode==3 and op.active==false)) then
                report.reason="Participate in the battle to earn a clear."
                report.inactive=true
            elseif report.win and match.stage == data.done[match.tier][mode] + 1 then
                data.done[match.tier][mode] = match.stage
                report.fresh = true
                report.unlocked = match.tier == 1 and match.stage == 5
            elseif report.win then
                report.reason = "Already cleared. Your level stays the same."
            end
            if mode==2 and not report.inactive then
                if report.win then
                    campaignAward(data,match,op,report)
                    if report.xp>0 and not report.fresh then report.reason="Campaign victory XP." end
                else campaignDefeatAward(data,match,op,report) end
            end
        elseif match.kind=="endgame" then
            if not soloAward(data,match,op,report) then return nil end
        elseif match.kind == "pvp" then
            if not C.unlocked(data, mode) then return nil end
            if not op.public then report.reason = "Private matches do not grant XP."
            elseif not op.active then report.reason = "No qualifying combat actions recorded."
            else
                local score = if report.win then 1 elseif report.draw then 0.5 else 0
                local amount
                if mode==2 and not report.win and not report.draw then
                    amount=ratedDefeatAward(data,match,op,report)
                    if amount==0 and data.xp[2]<2000 then
                        local commerce=P.ensureCommerce(data)
                        commerce.noXpRatedLosses=(commerce.noXpRatedLosses or 0)+1
                        report.reason="No eligible defeat XP. Rating still counts."
                    end
                else
                    amount=math.min(2000-data.xp[mode],30+20*score)
                end
                data.xp[mode] += amount
                data.plays[mode] += 1
                if report.win then data.wins[mode] += 1 end
                data.rating[mode] = math.clamp(data.rating[mode] + math.round(32 * (score - op.expected)), 0, 10000)
                report.xp = amount
                if amount==0 and data.xp[mode]>=2000 then report.reason="Mode mastered. Rating still counts." end
            end
        elseif match.kind == "cup" then
            if not op.public or not Cup.ready(data.cup, match.week, mode) then return nil end
            report.round = mode
            if not op.active then
                data.cup.forfeit = true
                report.reason = "No qualifying actions. This week's entry is forfeited."
            else
                local letter = if report.win then "W" elseif report.draw then "D" else "L"
                if not Cup.record(data.cup, match.week, mode, letter, op.rivals) then return nil end
                report.points = if report.win then 1 elseif report.draw then 0.5 else 0
            end
        elseif match.kind == "training" or match.kind == "practice" then
            report.reason = "Practice does not grant XP."
        else
            return nil
        end
        recordDaily(data,match,op,report)
        recordEndgame(data,match,op,report)
        if match.kind ~= "training" and match.kind ~= "practice" then
            table.insert(data.receipts, op.receipt)
            if #data.receipts > 64 then table.remove(data.receipts, 1) end
        end
        local after = if match.kind == "campaign" then P.campaignOwned(data) else P.owned(data)
        if firstWin and report.fresh then
            local commerce=P.ensureCommerce(data)
            commerce.firstVictory=true
            report.firstVictory=true
            local natural=false
            for _,code in C.order do if after[code] and not before[code] then natural=true break end end
            if not natural then
                -- If level-three hero was already bought, grant exactly one
                -- still-locked hero in real progression order, not a duplicate.
                for _,code in C.order do
                    if not after[code] then commerce.earned[code]=true break end
                end
                after=P.campaignOwned(data)
            end
        end
        for _, code in C.order do
            if not before[code] and after[code] then table.insert(report.newHeroes, code) end
        end
        report.level = C.level(data)
        if mode==2 then
            if int(op.resultRingouts,0,10) then report.ringouts=op.resultRingouts end
            if type(op.damageDealt)=="number" and op.damageDealt>=0 and op.damageDealt<=1000000 then
                report.damageDealt=math.round(op.damageDealt*10)/10
            end
            if type(op.matchSeconds)=="number" and op.matchSeconds>=0 and op.matchSeconds<=7200 then
                report.matchSeconds=math.round(op.matchSeconds*10)/10
            end
            local e=data.commerce and data.commerce.endgame
            if e and match.kind~="training" and match.kind~="practice" then
                report.chestsAvailable=e.chests
                report.nextChestId=e.opened+1
                if report.chest then report.chestEarnedId=e.opened+e.chests end
            end
        end
        if report.fresh and not match.regionalNode then
            -- Smash is the active progression route. Preserve old mode receipts,
            -- but never require archived stages to finish a Smash difficulty.
            report.tierClear=if mode==2 then data.done[match.tier][2]==5
                else C.routeTotal(data,match.tier)==C.tierTotal
            report.campaignClear=report.tierClear and match.tier==3
        end
        -- Tournament play is archived. Historical cup rewards remain intact.
        report.tournamentOpen=false
        report.celestial=report.before<150 and report.level>=150
        return report
    end
    return table.freeze(P)
end

return table.freeze(Progress)
