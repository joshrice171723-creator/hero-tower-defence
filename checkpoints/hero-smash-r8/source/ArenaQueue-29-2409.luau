-- One pool per mode and competition. Practice never enters a rated pool.
local Queue = {}
Queue.__index = Queue

function Queue.new()
    return setmetatable({byPlayer = {}, pools = {}, counts = {}}, Queue)
end

function Queue.required(mode)
    return if mode == 3 then 8 else 2
end

function Queue:add(ticket)
    if self.byPlayer[ticket.p] then return false end
    local key = ticket.kind .. "/" .. ticket.mode
    local pool = self.pools[key] or {}
    self.pools[key] = pool
    pool[ticket.p] = ticket
    self.counts[pool] = nil
    self.byPlayer[ticket.p] = pool
    return true
end

function Queue:remove(p)
    local pool = self.byPlayer[p]
    if not pool then return end
    local ticket = pool[p]
    pool[p], self.byPlayer[p] = nil, nil
    self.counts[pool] = nil
    return ticket
end

local function byAge(a, b)
    if a.at ~= b.at then return a.at < b.at end
    return a.p.UserId < b.p.UserId
end

local function window(waited)
    return if waited >= 45 then math.huge else 75 + math.max(0, waited) * 12
end

local function balance(tickets)
    if #tickets ~= 8 then return tickets end
    -- Eight players have only 35 distinct partitions. Minimize the difference in team averages.
    local bestGap, best, total = math.huge, nil, 0
    for _, t in tickets do total += t.rating end
    for i = 2, 6 do
        for j = i + 1, 7 do
            for k = j + 1, 8 do
                local left = tickets[1].rating + tickets[i].rating + tickets[j].rating + tickets[k].rating
                local gap = math.abs(2 * left - total)
                if gap < bestGap then
                    bestGap = gap
                    best = {tickets[1], tickets[i], tickets[j], tickets[k]}
                    for seat = 2, 8 do
                        if seat ~= i and seat ~= j and seat ~= k then table.insert(best, tickets[seat]) end
                    end
                end
            end
        end
    end
    return best
end

local function pick(pool, now)
    local ordered = {}
    for _, ticket in pool do table.insert(ordered, ticket) end
    if #ordered == 0 then return end
    local needed = Queue.required(ordered[1].mode)
    if #ordered < needed then return end
    table.sort(ordered, byAge)
    for _, first in ordered do
        local eligible = {}
        for _, other in ordered do
            if first == other or first.week ~= other.week then continue end
            local gap = math.abs(first.rating - other.rating)
            if gap <= window(now - math.max(first.at, other.at)) then table.insert(eligible, other) end
        end
        if #eligible + 1 < needed then continue end
        table.sort(eligible, function(a, b)
            local d1, d2 = math.abs(first.rating - a.rating), math.abs(first.rating - b.rating)
            if d1 ~= d2 then return d1 < d2 end
            return byAge(a, b)
        end)
        local seats = {first}
        for i = 1, needed - 1 do table.insert(seats, eligible[i]) end
        return balance(seats)
    end
    return nil
end

function Queue:take(now)
    local groups = {}
    for _, pool in self.pools do
        while true do
            local seats = pick(pool, now)
            if not seats then break end
            for _, ticket in seats do self:remove(ticket.p) end
            table.insert(groups, seats)
        end
    end
    return groups
end

-- Queue mutations invalidate only this mode. A ticket's week stays
-- constant between add and remove. Age, rank and team selection are separate.
local ordinary = {}
function Queue:count(ticket)
    local pool = self.byPlayer[ticket.p]
    if not pool then return 0 end
    local totals = self.counts[pool]
    if not totals then
        totals = {}
        for _, other in pool do
            local key = other.week or ordinary
            totals[key] = (totals[key] or 0) + 1
        end
        self.counts[pool] = totals
    end
    return totals[ticket.week or ordinary] or 0
end

function Queue.side(seat, size)
    return if seat <= math.max(1, size / 2) then 1 else 2
end

function Queue.expected(tickets, side)
    local sum = {0, 0}
    for seat, ticket in tickets do sum[Queue.side(seat, #tickets)] += ticket.rating end
    local gap = (sum[3 - side] - sum[side]) / (#tickets / 2)
    return 1 / (1 + 10 ^ (gap / 400))
end

return table.freeze(Queue)
