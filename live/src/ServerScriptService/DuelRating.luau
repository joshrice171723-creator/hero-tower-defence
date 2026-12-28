-- Server-only helper. Keep the v1 profile and tolerate legacy records.
local Rating = {}

function Rating.plan(m, winner, history, key, now)
    if m.practice or m.size~=1 or not m.ranked or m.scored or #m.teams ~= 2*m.size then return end
    if winner ~= 0 and winner ~= 1 and winner ~= 2 then return end
    local avg, count, seen = {0,0}, {0,0}, {}
    local departed = false
    for _,t in m.teams do
        local id = t.userId
        if t.bot or not id or seen[id] or not history[id] then return end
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
            id=t.userId, key=key, completed=m.phase=="fight" and not departed, at=now, score=score, left=t.left == true,
            opponent=if m.size == 1 then tostring(m.teams[3-i].userId) else nil,
            expected=1/(1+10^((avg[3-t.side]-avg[t.side])/400)),
        })
    end
    return ops
end

-- Fixed UTC seasons, independent of server time zone. Keep matchmaking
-- rating across boundaries so a veteran never re-enters as a novice.
local duration=90*86400
local placements=5
local function seasonAt(now)
    return math.floor(now/duration)
end

-- Persist with the existing result receipt, never in a separate reward write.
local function record(r,op)
    local id=seasonAt(op.at)
    local s=r.season
    if not op.completed or op.left then
        -- A forfeit changes rating but cannot advance placement or cosmetics.
        if s and s.id==id then
            r.season=table.clone(s)
            r.season.rating=r.rating
        end
        return
    end
    if s and s.id>id then return end
    if not s or s.id~=id then
        s={id=id,games=0,wins=0,draws=0}
    else
        s=table.clone(s)
    end
    s.games+=1
    if op.score==1 then s.wins+=1 elseif op.score==.5 then s.draws+=1 end
    s.rating=r.rating
    r.season=s
    -- Account cosmetics only. Never grant currency, stats or hero access.
    if s.games>=placements and not r.laurelSeason then r.laurelSeason=id end
    if s.wins>=10 and not r.sunburstSeason then r.sunburstSeason=id end
end

function Rating.progress(r,now)
    local id=seasonAt(now)
    local s=r.season
    if not s or s.id~=id then s={games=0,wins=0,draws=0} end
    return {season=id,endsAt=(id+1)*duration,games=s.games,wins=s.wins,draws=s.draws,
        remaining=math.max(0,placements-s.games),rating=s.games>=placements and s.rating or nil,
        banners={
            {id="laurel",owned=r.laurelSeason~=nil,goal=placements,earned=math.min(placements,s.games),unit="games"},
            {id="sunburst",owned=r.sunburstSeason~=nil,goal=10,earned=math.min(10,s.wins),unit="wins"},
        }}
end

-- Limit the view to connected players. Never expose rival lists or leases.
function Rating.standings(players,history,now)
    local rows={}
    for _,player in players do
        local id=player.UserId
        local profile=history[id]
        local s=profile and profile.season
        if s and s.id==seasonAt(now) and s.games>=placements and not profile.duelOwner then
            table.insert(rows,{id=id,rating=s.rating,wins=s.wins,games=s.games})
        end
    end
    table.sort(rows,function(a,b)
        if a.rating~=b.rating then return a.rating>b.rating end
        if a.wins~=b.wins then return a.wins>b.wins end
        return a.id<b.id
    end)
    for i=#rows,11,-1 do rows[i]=nil end
    return rows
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
    record(r,op)
    table.insert(r.results,op.key)
    if #r.results > 64 then table.remove(r.results,1) end
    return r
end

function Rating.window(seconds)
    return math.clamp(50+5*seconds,50,300)
end

function Rating.eligible(r,now)
    return r~=nil and not r.duelOwner and (r.lockUntil or 0)<=now
        and type(r.rating)=="number" and math.abs(r.rating)<math.huge
end

-- Oldest eligible ticket first, nearest opponent inside BOTH windows.
-- A repeated user ID invalidates both handles until the obsolete one leaves.
function Rating.pick(pool,history,now)
    local tickets,seen={},{}
    for player,ticket in pool do
        local id=player.UserId
        local age=now-ticket.queuedAt
        if ticket.phase~="queue" or not ticket.ranked or ticket.practice or ticket.rankKey
            or ticket.size~=1 or ticket.time<=0 or age<0 or age>=120
            or not Rating.eligible(history[id],now) then continue end
        local t=ticket.teams[1]
        if #ticket.teams~=1 or not t or t.p~=player or t.userId~=id or t.left then continue end
        seen[id]=(seen[id] or 0)+1
        table.insert(tickets,{player=player,id=id,start=ticket.queuedAt,window=Rating.window(age)})
    end
    table.sort(tickets,function(a,b)
        if a.start~=b.start then return a.start<b.start end
        return a.id<b.id
    end)
    for i,x in tickets do
        if seen[x.id]~=1 then continue end
        local best,distance=nil,math.huge
        for j=i+1,#tickets do
            local y=tickets[j]
            if seen[y.id]~=1 then continue end
            local a,b=history[x.id],history[y.id]
            if (a.rivals and (a.rivals[tostring(y.id)] or 0)>now)
                or (b.rivals and (b.rivals[tostring(x.id)] or 0)>now) then continue end
            local gap=math.abs(a.rating-b.rating)
            if gap<=y.window and gap<distance then best,distance=y,gap end
        end
        if best then return x.player,best.player,best.window end
    end
end
return Rating
