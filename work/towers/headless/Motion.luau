-- Navigation uses the uploaded map's native 32-unit pathing grid.
local Layout = require("./Layout")
local Path = require("./Path")
local Motion = {}
local Terrain = require("./TerrainData")
local function center(key)
    local r=Layout.regions[key]
    return (r[1]+r[3])/2,(r[2]+r[4])/2
end
local function room(t,x,y)
    return Layout.zone(x,y)==t
end
-- Hired escorts must use the same two-way pads as the hero. Never move
-- a follower directly to the owner's coordinates, even at long distance.
local function usesGates(u)
    return u.hero or (u.hireMode and not u.guardianLeft)
end
local function link(u,x,y)
    if not usesGates(u) or u.inDuel or u.t==0 then return end
    local origin=room(u.t,u.x,u.y)
    if origin==room(u.t,x,y) then return end
    local best,d
    for _,g in Layout.gates do
        if g[1]~=u.t then continue end
        local sx,sy=center(g[2])
        if room(u.t,sx,sy)~=origin then continue end
        local dx,dy=center(g[3])
        local score=math.sqrt((u.x-sx)^2+(u.y-sy)^2)+math.sqrt((dx-x)^2+(dy-y)^2)
        if not d or score<d then best,d=g,score end
    end
    return best
end
function Motion.reset(u)
    u.hold=nil
    u.path=nil
    u.goal=nil
    u.target=nil
    u.manual=nil
    u.breakStealthAt=nil
    u.blockedSince=nil
    u.followGoal=nil
    u.gate=nil
end
function Motion.order(u,x,y)
    Motion.reset(u)
    u.channelUntil=0
    if u.inDuel then
        local r=Layout.regions.DuelArea
        x,y=math.clamp(x,r[1]+32,r[3]-32),math.clamp(y,r[2]+32,r[4]-32)
    elseif Layout.inArena(x,y) then return end
    x,y=Path.closest(x,y)
    if not x then return end
    local destination=Layout.zone(x,y)
    local origin=Layout.zone(u.x,u.y)
    if (origin==nil)~=(destination==nil) then return end
    if destination and destination~=0 and destination~=u.t and destination~=origin then return end
    local g=link(u,x,y)
    if g then
        -- A deliberate cross-zone order may reuse an arrival pad after cooldown.
        if g[2]==u.arrivedPad then u.arrivedPad=nil end
        u.followGoal={x=x,y=y}
        x,y=center(g[2])
        u.gate=g
    end
    u.goal={x=x,y=y}
    u.manual=true
end
local function onPad(u,key)
    return Layout.contains(Layout.regions[key],u.x,u.y)
end
function Motion.teleport(E,u)
    if E.practice or not usesGates(u) or u.inDuel or not u.alive then return false end
    if not u.hero and not u.gate and u.hireMode~="Move" then return false end
    -- Arrival is on a real two-way pad. Cooldown alone would bounce an idle hero.
    if u.arrivedPad then
        if onPad(u,u.arrivedPad) then return false end
        u.arrivedPad=nil
    end
    if (u.portalCd or 0)>E.time then return false end
    if u.transit then
        local g=u.transit.gate
        if g[1]~=u.t or not onPad(u,g[2]) then
            u.transit=nil
            return false
        end
        if u.transit.at<=E.time then
            local x,y=center(g[3])
            local nextGoal=u.followGoal
            local advance=nextGoal and nextGoal.advance
            E.warp(u,x,y)
            if u.bot and x>3900 then u.stage=2 end
            u.arrivedPad=g[3]
            u.portalCd=E.time+1
            if nextGoal then
                Motion.order(u,nextGoal.x,nextGoal.y)
                if advance and u.goal then u.goal.advance=true end
            end
            E.fx('blink',x,y,x,y,u.t)
        end
        return true
    end
    for _,g in Layout.gates do
        if g[1]==u.t and (u.hero or not u.gate or u.gate==g) and onPad(u,g[2]) then
            u.transit={gate=g,at=E.time+.5}
            E.fx('blink',u.x,u.y,u.x,u.y,u.t)
            return true
        end
    end
    return false
end
function Motion.move(E,u,x,y,dt,pursuit)
    if u.speed<=0 or (u.rootUntil or 0)>E.time or u.building then return end
    local step=u.speed*dt*(u.slowUntil>E.time and math.clamp(1-u.slow,0,1) or 1)
    local p=u.path
    -- Only a directly ordered hero tracks a changing endpoint every step.
    -- Reuse the final node on clear ground. Keep obstacle searches throttled.
    if pursuit and p and p.duel==Terrain.duel and (p.x~=x or p.y~=y)
        and p.i==#p.nodes and Path.clear(u.x,u.y,x,y) then
        p.x,p.y=x,y
        p.nodes[p.i].x,p.nodes[p.i].y=x,y
    end
    local tolerance=pursuit and 32 or 72
    if not p or p.duel~=Terrain.duel or ((p.x-x)^2+(p.y-y)^2>tolerance^2 and E.time>p.at) then
        local route
        if Path.clear(u.x,u.y,x,y) then
            route={{x=x,y=y}}
        else
            route=Path.find(u.x,u.y,x,y)
        end
        p={duel=Terrain.duel,nodes=route or {},i=1,x=x,y=y,at=E.time+.35}
        u.path=p
    end
    local n=p.nodes[p.i]
    if pursuit then
        if n then
            u.blockedSince=nil
        else
            u.blockedSince=u.blockedSince or E.time
            if E.time-u.blockedSince>=3 then
                Motion.reset(u)
                E.say("No route to that target.",u)
                return
            end
        end
    end
    if not n then
        if E.time>p.at then
            u.path=nil
            if u.manual and not u.target then
                Motion.reset(u)
                if u.player then E.say("Path blocked. Choose another destination.",u) end
            end
        end
        return
    end
    local dx,dy=n.x-u.x,n.y-u.y
    local dist=math.sqrt(dx*dx+dy*dy)
    if dist>0 then
        local f=math.min(1,step/dist)
        u.x+=dx*f
        u.y+=dy*f
        u.angle=math.atan2(dy,dx)
    end
    if dist<=step then
        p.i+=1
        if p.i>#p.nodes then
            u.path=nil
            if not u.target then u.goal=nil u.manual=nil end
        end
    end
end
function Motion.route(E,u)
    if u.noLane or u.t==0 or u.building or u.inDuel or u.hero and not u.bot then return end
    local stage=u.stage or 1
    if u.hero and room(u.t,u.x,u.y) then
        local x,y=center(u.t==1 and 'LightTel' or 'DarkTel')
        u.goal={x=x,y=y}
        u.stage=2
        return
    end
    local wp=u.t==1 and 5-stage or stage
    if u.distGoal and (u.x-u.distGoal.x)^2+(u.y-u.distGoal.y)^2 < 200^2 then
        stage=math.min(stage+1,5)
        wp=u.t==1 and 5-stage or stage
        u.distGoal=nil
    end
    if not u.distGoal then
        local x,y
        if stage>=5 then
            x,y=-4480,u.t==1 and 1664 or -4480
        else
            local dir=E.teams[u.t].route
            local suffix=(wp==2 or wp==3) and (dir==1 and '_Inside' or dir==3 and '_Outside') or ''
            local r=Layout.regions['Waypoint'..wp..suffix]
            x,y=math.random(r[1]+25,r[3]-25),math.random(r[2]+25,r[4]-25)
        end
        u.distGoal={x=x,y=y}
    end
    u.stage=stage
    u.goal=u.distGoal
end
return Motion




