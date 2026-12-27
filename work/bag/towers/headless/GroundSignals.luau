-- Presentation only. Snapshot before HP subtraction can retire an actor or
-- clear invisibility. Never mail target IDs, damage or timers.
local Ground={}
local tiers=require("./HeroTiers")
local function seen(me,u,visible)
    return me.t==u.t or (visible and visible[u.uid])
end
function Ground.capture(E,a,b,melee,allied)
    if E.phase~="fight" or not a.hero or a.illusion or not a.alive or not b.alive
        or a.selecting or b.selecting or (E.duel and (not a.inDuel or not b.inDuel)) then return end
    local tier=tiers.byCode[a.code]
    if melee and tier~="Pass" and tier~="Legendary" then return end
    local job
    for _,me in E.heroes do
        if (allied and me.t~=a.t) or not me.player or me.bot or not me.lastVisible or me.selecting
            or not seen(me,a,me.lastVisible) or not seen(me,b,me.lastVisible)
            or not E.visible(me,a) or not E.visible(me,b) then continue end
        if not job then job={a=a.uid,b=b.uid,x=math.round(b.x),y=math.round(b.y),time=E.time,viewers={}} end
        table.insert(job.viewers,me)
    end
    return job
end
function Ground.confirm(job,kind)
    if not job then return end
    for _,me in job.viewers do
        local q=me.pendingGround
        if not q or job.time-q[1].time>.375 then q={} me.pendingGround=q end
        if #q<8 then
            table.insert(q,{time=job.time,target=job.b,row={job.a,job.x,job.y,kind}})
        end
    end
end
function Ground.read(E,me,visible)
    local q=me.pendingGround
    me.pendingGround=nil
    if not q or E.phase~="fight" or me.selecting then return end
    local rows
    for _,j in q do
        local a,b=E.units[j.row[1]],E.units[j.target]
        if E.time<j.time or E.time-j.time>.375 or not a or not a.alive or a.selecting
            or not seen(me,a,visible) or not E.visible(me,a) then continue end
        -- A defeated target leaves only its witnessed contact point.
        if b and b.alive and (b.selecting or not seen(me,b,visible) or not E.visible(me,b)) then continue end
        rows=rows or {}
        table.insert(rows,j.row)
    end
    return rows
end
-- The existing client contract starts with {visible caster, skill}.
-- Add only a sequence for deduplication and an activation flag for toggles.
local serial=setmetatable({},{__mode="k"})
-- Self casts have no projectile. Capture only the troops created on this
-- exact cast tick. Keep references server-side for the second visibility check.
local function scribeRises(E,u,id)
    local row=require("./SpellBook")[id].stats[1]
    local points={}
    for _,v in E.units do
        if v.summoner==u.uid and v.ownerCode=="Ulic" and v.summonType==id
            and v.summonEnd==E.time+row.dur and v.alive and not v.selecting then
            table.insert(points,{unit=v,x=math.round(v.x),y=math.round(v.y)})
            if #points>=row.a then break end
        end
    end
    return points
end
function Ground.cast(E,u,id,enabled)
    local job=Ground.capture(E,u,u)
    if not job then return end
    local rises
    if u.code=="Ulic" and (id=="AUan" or id=="Arai") then rises=scribeRises(E,u,id) end
    for _,me in job.viewers do
        local q=me.pendingCasts
        if not q or E.time-q[1].time>.375 then q={} me.pendingCasts=q end
        if rises and #q<6 then
            local visibleRises={}
            for _,point in rises do
                if E.visible(me,point.unit) then table.insert(visibleRises,point) end
            end
            table.insert(q,{time=E.time,row={u.uid,id,0,enabled},rises=visibleRises})
            continue
        end
        if #q<6 then table.insert(q,{time=E.time,row={u.uid,id,0,enabled}}) end
    end
end
function Ground.casts(E,me,visible)
    local q=me.pendingCasts
    me.pendingCasts=nil
    if not q or E.phase~="fight" or me.selecting then return end
    local rows
    for _,j in q do
        local a=E.units[j.row[1]]
        if a and a.alive and not a.selecting and seen(me,a,visible) and E.visible(me,a)
            and E.time>=j.time and E.time-j.time<=.375 then
            serial[me]=(serial[me] or 0)%2147483646+1
            j.row[3]=serial[me]
            if j.rises and a.code=="Ulic" then
                local points={}
                for _,point in j.rises do
                    local v=point.unit
                    if E.units[v.uid]==v and v.alive and not v.selecting and seen(me,v,visible) and E.visible(me,v) then
                        table.insert(points,{point.x,point.y})
                    end
                end
                if #points>0 then j.row[5]=points end
            end
            rows=rows or {}
            table.insert(rows,j.row)
        end
    end
    return rows
end
return Ground
