-- Server-only helper. Keep the v1 profile and tolerate legacy records.
local Rating = {}

function Rating.plan(m, winner, history, key, now)
    if not m.ranked or m.scored or #m.teams ~= 2*m.size then return end
    if winner ~= 0 and winner ~= 1 and winner ~= 2 then return end
    local avg, count, seen = {0,0}, {0,0}, {}
    local departed = false
    for _,t in m.teams do
        local id = t.userId
        if not id or seen[id] or not history[id] then return end
        seen[id] = true
        departed = departed or t.left == true
        count[t.side] += 1
        avg[t.side] += history[id].rating / m.size
    end
    if count[1] ~= m.size or count[2] ~= m.size then return end
    if m.phase ~= "fight" and not ((m.phase == "draft" or m.phase == "ready") and departed) then return end
    local ops = {}
    for i,t in m.teams do
        local score = if t.left then 0 elseif winner == 0 then .5 elseif t.side == winner then 1 else 0
        ops[i] = table.freeze({
            id=t.userId, key=key, at=now, score=score, left=t.left == true,
            opponent=if m.size == 1 then tostring(m.teams[3-i].userId) else nil,
            expected=1/(1+10^((avg[3-t.side]-avg[t.side])/400)),
        })
    end
    return ops
end

-- Retry the same immutable op. The receipt horizon covers every accepted replay.
function Rating.apply(old, op, now)
    if now < op.at or now-op.at >= 3600 then return nil end
    local r = table.clone(old or {level=1,peak=1,rating=1500,results={},played=0})
    if (r.receipts and r.receipts[op.key]) or table.find(r.results,op.key) then return r end
    r.receipts = table.clone(r.receipts or {})
    r.rivals = table.clone(r.rivals or {})
    r.results = table.clone(r.results)
    for _,map in {r.receipts,r.rivals} do
        for k,expiry in map do if expiry <= now then map[k] = nil end end
    end
    r.receipts[op.key] = op.at+3600
    if op.opponent then r.rivals[op.opponent] = math.max(r.rivals[op.opponent] or 0,now+900) end
    if op.left then r.lockUntil = math.max(r.lockUntil or 0,now+120) end
    local score,expected = op.score,op.expected
    r.rating += math.floor(32*(score-expected)+.5)
    local step = if score == .5 then 0 elseif score == 1 then (if expected < .3 then 2 else 1) else -1
    r.level = math.clamp(r.level+step,1,100)
    r.peak = math.max(r.peak,r.level)
    r.played += 1
    table.insert(r.results,op.key)
    if #r.results > 64 then table.remove(r.results,1) end
    return r
end

function Rating.pick(pool, history, now)
    local first,second,oldest,best = nil,nil,math.huge,math.huge
    for a,x in pool do
        for b,y in pool do
            if a == b or x.queuedAt > y.queuedAt then continue end
            local i,j = a.UserId,b.UserId
            local p,q = history[i],history[j]
            if not p or not q or i == j then continue end
            if (p.rivals and (p.rivals[tostring(j)] or 0)>now)
                or (q.rivals and (q.rivals[tostring(i)] or 0)>now) then continue end
            local gap = math.abs(p.rating-q.rating)
            if gap <= math.min(300,50+5*(now-y.queuedAt))
                and (x.queuedAt < oldest or (x.queuedAt == oldest and gap < best)) then
                first,second,oldest,best = a,b,x.queuedAt,gap
            end
        end
    end
    return first,second
end
return Rating
