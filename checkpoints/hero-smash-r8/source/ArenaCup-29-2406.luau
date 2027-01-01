-- UTC seasons. Opponent points use integer half-points so ties are exact.
local Cup = {}
local WEEK, MONDAY = 7 * 86400, 4 * 86400
local units = {W = 2, D = 1, L = 0}

function Cup.week(timestamp)
    return math.floor((timestamp - MONDAY) / WEEK)
end

function Cup.endsAt(week)
    return (week + 1) * WEEK + MONDAY
end

function Cup.award(place, total)
    assert(total > 0 and place > 0 and place <= total)
    return 11 - math.ceil(10 * place / total)
end

local function points(results)
    local sum = 0
    for _, letter in results do sum += units[letter] end
    return sum
end

local function freezeBuild(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in value do copy[key] = freezeBuild(child) end
    return copy
end

function Cup.register(data, week, level)
    if level < 100 or data.cup then return false end
    data.cup = {week = week, team = table.clone(data.teams[5]), kit = data.kits[5],
        shop = data.shops and freezeBuild(data.shops["5"]),
        results = {}, rivals = {}, forfeit = false}
    return true
end

function Cup.ready(cup, week, mode)
    return cup ~= nil and cup.week == week and not cup.forfeit
        and #cup.results < 3 and #cup.results + 1 == mode
end

function Cup.record(cup, week, mode, letter, rivals)
    if not Cup.ready(cup, week, mode) or not units[letter] then return false end
    if #rivals ~= (if mode == 3 then 4 else 1) then return false end
    table.insert(cup.results, letter)
    for _, id in rivals do table.insert(cup.rivals, tostring(id)) end
    return true
end

function Cup.valid(cup, validTeam, int, array)
    if type(cup) ~= "table" or not int(cup.week, 0, 100000)
        or not validTeam(cup.team) or not int(cup.kit, 1, 3)
        or type(cup.forfeit) ~= "boolean" or type(cup.results) ~= "table"
        or #cup.results > 3 or not array(cup.results, #cup.results) then return false end
    for _, letter in cup.results do if not units[letter] then return false end end
    if not array(cup.rivals, if #cup.results == 3 then 6 else #cup.results) then return false end
    for _, id in cup.rivals do
        if type(id) ~= "string" or not id:match("^%-?%d+$") then return false end
    end
    return not (cup.forfeit and #cup.results == 3)
end

-- One compact row per account. The match journal writes both teams together.
function Cup.row(cup, name)
    return {name = name, n = #cup.results, score = points(cup.results),
        rivals = table.clone(cup.rivals), forfeit = cup.forfeit}
end

local function validRow(row)
    if type(row) ~= "table" or type(row.n) ~= "number" or row.n % 1 ~= 0
        or row.n < 0 or row.n > 3 or type(row.forfeit) ~= "boolean"
        or type(row.score) ~= "number" or row.score % 1 ~= 0 or row.score < 0 or row.score > row.n * 2
        or type(row.rivals) ~= "table" or #row.rivals ~= (if row.n == 3 then 6 else row.n) then return false end
    for _, id in row.rivals do if type(id) ~= "string" then return false end end
    return true
end

function Cup.validClaim(row)
    return validRow(row) and row.n == 3 and row.forfeit == false
end

function Cup.merge(old, changes)
    if old == nil then old = {v = 2, rows = {}} end
    if type(old) ~= "table" or old.v ~= 2 or type(old.rows) ~= "table" or old.closed then return nil end
    local fresh = table.clone(old)
    fresh.rows = table.clone(old.rows)
    for id, row in changes do
        local prior = old.rows[id]
        if not validRow(row) or (prior and not validRow(prior)) then return nil end
        if prior then
            -- Replayed writes can fill in missing rounds but can never erase or rewrite one.
            if prior.forfeit or prior.n > row.n then continue end
            if prior.n == row.n and not row.forfeit then continue end
            if prior.n == 3 then continue end
            if prior.score > row.score or row.score - prior.score > (row.n - prior.n) * 2 then return nil end
            for i, rival in prior.rivals do if row.rivals[i] ~= rival then return nil end end
        end
        fresh.rows[id] = row
    end
    return fresh
end

function Cup.board(raw)
    if type(raw) ~= "table" or raw.v ~= 2 or type(raw.rows) ~= "table" then return nil end
    local ranked = {}
    for id, row in raw.rows do
        if type(id) ~= "string" or not validRow(row) then return nil end
        if row.n ~= 3 or row.forfeit then continue end
        local tie = 0
        for i, other in row.rivals do
            local entry = raw.rows[other]
            if entry and not validRow(entry) then return nil end
            -- Duel and Ringout each count as much as the four Slayer opponents together.
            if entry then tie += entry.score * (if i <= 2 then 4 else 1) end
        end
        table.insert(ranked, {id = id, score = row.score, tie = tie,
            name = if type(row.name) == "string" and #row.name > 0 then row.name else "Player"})
    end
    table.sort(ranked, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.tie ~= b.tie then return a.tie > b.tie end
        return a.id < b.id
    end)
    local board = {total = #ranked, places = {}, top = {}, closed = raw.closed == true}
    local pos = 1
    for i, row in ranked do
        local last = ranked[i - 1]
        if last and (row.score ~= last.score or row.tie ~= last.tie) then pos = i end
        board.places[row.id] = pos
        if i <= 5 then
            board.top[i] = {name = row.name, place = pos, points = row.score / 2}
        end
    end
    return board
end

function Cup.settle(data, week, board, id)
    if not board or not board.closed or not data.claims[tostring(week)] then return false end
    local place = board.places[tostring(id)]
    if not place then return false end
    local award = Cup.award(place, board.total)
    local gained = math.max(0, award - data.best)
    data.best += gained
    data.claims[tostring(week)] = nil
    if not data.last or data.last.week < week then
        data.last = {week = week, place = place, total = board.total, award = award, gained = gained}
    end
    return true
end

function Cup.rollover(data, week, name)
    local cup = data.cup
    if not cup or cup.week >= week then return false end
    -- Retain the complete signed-off result until the global table confirms placement.
    -- A server outage over the reset must not erase an unsubmitted finish.
    if #cup.results == 3 and not cup.forfeit then
        data.claims[tostring(cup.week)] = Cup.row(cup, name)
    end
    data.cup = nil
    return true
end

function Cup.view(data, week, board, id)
    local cup = data.cup
    local result = {week = week, endsAt = Cup.endsAt(week), registered = cup ~= nil,
        round = 1, complete = false, forfeit = false, points = 0, results = {}, last = data.last,
        total = if board then board.total else 0, top = if board then board.top else {},
        pending = next(data.claims) ~= nil}
    if cup then
        result.team, result.kit = cup.team, cup.kit
        result.round, result.complete = #cup.results + 1, #cup.results == 3
        result.forfeit, result.results, result.points = cup.forfeit, cup.results, points(cup.results) / 2
        result.place = if board then board.places[tostring(id)] else nil
    end
    return result
end

return table.freeze(Cup)
