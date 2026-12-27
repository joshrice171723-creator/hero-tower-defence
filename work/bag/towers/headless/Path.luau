-- Runtime navmesh over the exact 32-unit walk grid. Each strip has the form
-- { x, y, width, height, kind }, where kind 2 is a retractable gate.
local Terrain = require("./TerrainData")
local Layout=require("./Layout")
local Path = {}
local strips = {
    {32,24,4,36,1},
    {348,24,4,16,1},
    {40,28,300,36,1},
    {36,64,304,4,1},
    {24,68,316,12,1},
    {36,80,36,4,1},
    {156,80,184,3,1},
    {156,83,4,1,1},
    {160,83,8,2,2},
    {168,83,172,1,1},
    {40,84,32,36,1},
    {76,84,72,2,1},
    {264,84,76,8,1},
    {160,85,8,7,1},
    {76,86,4,10,1},
    {86,86,2,2,1},
    {94,86,2,2,1},
    {98,86,2,4,1},
    {102,86,2,8,1},
    {106,86,6,2,1},
    {114,86,4,10,1},
    {120,86,2,4,1},
    {124,86,4,2,1},
    {130,86,2,2,1},
    {134,86,4,2,1},
    {144,86,4,2,1},
    {32,88,4,36,1},
    {82,88,6,6,1},
    {90,88,6,6,1},
    {106,88,4,2,1},
    {124,88,2,8,1},
    {128,88,2,2,1},
    {132,88,2,2,1},
    {136,88,2,8,1},
    {140,88,8,2,1},
    {106,90,2,2,1},
    {110,90,2,2,1},
    {128,90,6,6,1},
    {142,90,6,2,1},
    {98,92,2,2,1},
    {108,92,4,2,1},
    {120,92,2,4,1},
    {140,92,8,2,1},
    {156,92,16,8,1},
    {184,92,72,2,1},
    {268,92,72,4,1},
    {86,94,2,2,1},
    {90,94,8,2,1},
    {100,94,4,2,1},
    {106,94,6,2,1},
    {144,94,4,2,1},
    {186,94,2,4,1},
    {190,94,4,2,1},
    {196,94,2,2,1},
    {200,94,4,2,1},
    {210,94,4,2,1},
    {220,94,2,2,1},
    {224,94,2,2,1},
    {234,94,22,6,1},
    {76,96,72,4,1},
    {190,96,2,8,1},
    {194,96,2,2,1},
    {198,96,2,2,1},
    {202,96,2,8,1},
    {206,96,8,2,1},
    {216,96,10,2,1},
    {228,96,4,6,1},
    {272,96,68,4,1},
    {194,98,6,6,1},
    {208,98,6,2,1},
    {220,98,6,6,1},
    {186,100,2,4,1},
    {206,100,12,2,1},
    {234,100,26,4,1},
    {280,100,60,26,1},
    {210,102,4,2,1},
    {184,104,80,4,1},
    {184,108,88,4,1},
    {160,112,4,72,1},
    {244,112,28,16,1},
    {32,124,40,4,1},
    {282,126,56,2,1},
    {244,128,8,44,1},
    {280,128,60,8,1},
    {260,136,100,28,1},
    {24,144,48,4,1},
    {36,152,2,12,1},
    {42,152,2,12,1},
    {68,160,4,8,1},
    {280,164,60,8,1},
    {32,168,40,4,1},
    {32,172,4,40,1},
    {244,172,28,12,1},
    {282,172,56,2,1},
    {280,174,60,22,1},
    {40,176,32,40,1},
    {184,184,88,4,1},
    {184,188,80,4,1},
    {186,192,2,4,1},
    {190,192,4,2,1},
    {196,192,2,2,1},
    {200,192,4,2,1},
    {210,192,4,2,1},
    {220,192,2,2,1},
    {224,192,2,2,1},
    {234,192,26,4,1},
    {190,194,2,8,1},
    {194,194,2,2,1},
    {198,194,2,2,1},
    {202,194,2,8,1},
    {206,194,8,2,1},
    {216,194,10,2,1},
    {228,194,4,6,1},
    {76,196,72,2,1},
    {156,196,16,8,1},
    {194,196,6,6,1},
    {208,196,6,2,1},
    {220,196,6,6,1},
    {234,196,22,6,1},
    {272,196,68,4,1},
    {76,198,2,10,1},
    {84,198,2,2,1},
    {92,198,2,2,1},
    {96,198,2,4,1},
    {100,198,2,8,1},
    {104,198,6,2,1},
    {112,198,4,10,1},
    {118,198,2,4,1},
    {122,198,4,2,1},
    {128,198,2,2,1},
    {132,198,4,2,1},
    {142,198,6,2,1},
    {186,198,2,4,1},
    {206,198,12,2,1},
    {80,200,6,6,1},
    {88,200,6,6,1},
    {104,200,4,2,1},
    {122,200,2,8,1},
    {126,200,2,2,1},
    {130,200,2,2,1},
    {134,200,2,8,1},
    {138,200,10,2,1},
    {210,200,4,2,1},
    {268,200,72,4,1},
    {104,202,2,2,1},
    {108,202,2,2,1},
    {126,202,6,6,1},
    {140,202,8,2,1},
    {184,202,72,2,1},
    {96,204,2,2,1},
    {106,204,4,2,1},
    {118,204,2,4,1},
    {138,204,10,2,1},
    {160,204,8,7,1},
    {264,204,76,8,1},
    {84,206,2,2,1},
    {88,206,8,2,1},
    {98,206,4,2,1},
    {104,206,6,2,1},
    {142,206,6,2,1},
    {76,208,72,4,1},
    {160,211,8,2,2},
    {156,212,4,1,1},
    {168,212,172,1,1},
    {156,213,184,3,1},
    {36,216,304,4,1},
    {24,220,316,12,1},
    {36,232,304,4,1},
    {40,236,300,32,1},
    {32,240,4,32,1},
    {348,244,4,4,1},
    {348,248,8,28,1},
    {36,276,72,10,1},
    {114,276,6,4,1},
    {122,276,10,6,1},
    {134,276,8,2,1},
    {148,276,2,2,1},
    {152,276,6,2,1},
    {160,276,2,2,1},
    {168,276,2,2,1},
    {176,276,2,2,1},
    {180,276,4,4,1},
    {186,276,2,10,1},
    {196,276,2,10,1},
    {204,276,2,4,1},
    {212,276,2,2,1},
    {220,276,4,2,1},
    {226,276,130,4,1},
    {110,278,2,2,1},
    {134,278,10,2,1},
    {146,278,6,2,1},
    {154,278,2,2,1},
    {158,278,6,2,1},
    {166,278,4,6,1},
    {172,278,6,2,1},
    {190,278,4,6,1},
    {200,278,2,2,1},
    {208,278,2,2,1},
    {212,278,4,2,1},
    {218,278,6,6,1},
    {112,280,8,2,1},
    {140,280,4,4,1},
    {146,280,8,2,1},
    {156,280,8,2,1},
    {174,280,4,2,1},
    {202,280,4,2,1},
    {210,280,6,2,1},
    {226,280,50,4,1},
    {110,282,2,2,1},
    {114,282,4,2,1},
    {120,282,2,2,1},
    {124,282,8,2,1},
    {134,282,4,2,1},
    {146,282,6,2,1},
    {154,282,2,2,1},
    {158,282,6,2,1},
    {172,282,6,2,1},
    {180,282,4,4,1},
    {200,282,2,2,1},
    {204,282,2,4,1},
    {208,282,2,2,1},
    {212,282,4,2,1},
    {114,284,2,2,1},
    {118,284,6,2,1},
    {126,284,6,2,1},
    {140,284,2,2,1},
    {148,284,2,2,1},
    {152,284,6,2,1},
    {160,284,2,2,1},
    {168,284,2,2,1},
    {176,284,2,2,1},
    {212,284,2,2,1},
    {220,284,2,2,1},
    {228,284,48,2,1},
    {36,286,240,2,1},
    {240,288,36,56,1},
    {284,288,48,48,1},
    {40,292,80,60,1},
    {156,292,80,60,1},
    {360,344,4,8,1},
}

-- The eight baked strips from the split market and former duel floor
-- are replaced by one disconnected, unobstructed rectangle per home.
for _,r in Layout.homes do
    table.insert(strips,{192+r[1]/32,192+r[2]/32,(r[3]-r[1])/32,(r[4]-r[2])/32,1})
end
local cells = table.create(384 * 384, 0)
local edges = table.create(#strips)
local isGate = {}
for id, r in ipairs(strips) do
    edges[id] = {}
    if r[5] == 2 then isGate[id] = true end
    for y = r[2], r[2] + r[4] - 1 do
        for x = r[1], r[1] + r[3] - 1 do
            cells[y * 384 + x + 1] = id
        end
    end
end

-- Shared sides, including the two sides of a thin gate, are the only portals.
local function connect(a, b, left, bottom, right, top, vertical)
    if vertical and top <= bottom or not vertical and right <= left then return end
    local portal = {
        left = left*32 - 6144, right = right*32 - 6144,
        bottom = bottom*32 - 6144, top = top*32 - 6144, vertical = vertical,
    }
    edges[a][b] = portal
    edges[b][a] = portal
end
for a, r in ipairs(strips) do
    local ax, ay, bx, by = r[1], r[2], r[1]+r[3], r[2]+r[4]
    for b = 1, a-1 do
        local q = strips[b]
        local cx, cy, dx, dy = q[1], q[2], q[1]+q[3], q[2]+q[4]
        if ay == dy or by == cy then
            connect(a, b, math.max(ax,cx), math.max(ay,cy), math.min(bx,dx), math.min(by,dy), false)
        elseif ax == dx or bx == cx then
            connect(a, b, math.max(ax,cx), math.max(ay,cy), math.min(bx,dx), math.min(by,dy), true)
        end
    end
end

local function cell(v)
    return math.floor(v/32) + 192
end

local function region(x,y)
    if x<0 or y<0 or x>=384 or y>=384 then return 0 end
    local id = cells[y*384+x+1]
    if Terrain.duel and isGate[id] then return 0 end
    return id
end

-- Exact grid traversal. At a diagonal corner, both flanking cells must be open.
function Path.clear(x, y, gx, gy)
    if not Terrain.walkable(x,y) or not Terrain.walkable(gx,gy) then return false end
    local i, j, a, b = cell(x), cell(y), cell(gx), cell(gy)
    if cells[j*384+i+1] == cells[b*384+a+1] then return true end
    local dx, dy = math.abs(gx-x), math.abs(gy-y)
    local sx, sy = if gx>x then 1 else -1, if gy>y then 1 else -1
    local u = if sx>0 then i*32-6112-x else x-i*32+6144
    local v = if sy>0 then j*32-6112-y else y-j*32+6144
    while i~=a or j~=b do
        local tx = if i==a then math.huge else u*dy
        local ty = if j==b then math.huge else v*dx
        if tx == ty and (region(i+sx,j)==0 or region(i,j+sy)==0) then return false end
        if tx<=ty then i+=sx u+=32 end
        if ty<=tx then j+=sy v+=32 end
        if region(i,j)==0 then return false end
    end
    return true
end

local function distance(x,y,a,b)
    return math.sqrt((x-a)^2+(y-b)^2)
end

-- Return the nearest open cell center when aiming on a wall.
function Path.closest(x,y)
    if Terrain.walkable(x,y) then return x,y end
    if x~=x or y~=y then return nil end
    local best, bx, by = math.huge, nil, nil
    for id, r in ipairs(strips) do
        if not (Terrain.duel and isGate[id]) and (Terrain.duel or not Layout.inArena(r[1]*32-6144,r[2]*32-6144)) then
            local cx = math.clamp(cell(x), r[1], r[1]+r[3]-1)*32-6128
            local cy = math.clamp(cell(y), r[2], r[2]+r[4]-1)*32-6128
            local d = (x-cx)^2+(y-cy)^2
            if d<best then best,bx,by = d,cx,cy end
        end
    end
    return bx,by
end

local function route(found, px, py, prev, gx, gy)
    local points = {{x=gx, y=gy}}
    while found do
        table.insert(points,{x=px[found], y=py[found]})
        local before = prev[found]
        if before then
            local portal = edges[found][before]
            local enterX, enterY = px[found], py[found]
            if portal.vertical then
                enterX = 2*portal.left - enterX
            else
                enterY = 2*portal.top - enterY
            end
            table.insert(points,{x=enterX, y=enterY})
        end
        found = before
    end
    -- Probe longer spans first, then shorten each span until the ray is clear.
    local i = #points
    local result = {}
    while i>1 do
        local a = points[i]
        local lo, nextIndex = 1, i-1
        while lo < nextIndex do
            local j = math.floor((lo+nextIndex)*0.5)
            if Path.clear(a.x,a.y,points[j].x,points[j].y) then
                nextIndex = j
            else
                lo = j+1
            end
        end
        table.insert(result,points[nextIndex])
        i = nextIndex
    end
    return result
end

local function search(x, y, gx, gy)
    local start, goal = region(cell(x),cell(y)), region(cell(gx),cell(gy))
    local open, closed = {[start]=0}, {}
    local cost, prev, px, py = {[start]=0}, {}, {[start]=x}, {[start]=y}
    while true do
        local here, score = nil, math.huge
        for id, f in pairs(open) do
            if f < score then here,score = id,f end
        end
        if not here then return nil end
        if here == goal then return route(here,px,py,prev,gx,gy) end
        open[here] = nil
        closed[here] = true
        local cx, cy = px[here], py[here]
        for id, p in pairs(edges[here]) do
            if closed[id] or (Terrain.duel and isGate[id]) then continue end
            local a, b
            if p.vertical then
                a = p.left + (if cx < p.left then 0.25 else -0.25)
                b = math.clamp(gy, p.bottom+16, p.top-16)
            else
                a = math.clamp(gx, p.left+16, p.right-16)
                b = p.top + (if cy < p.top then 0.25 else -0.25)
            end
            local d = cost[here]+distance(cx,cy,a,b)
            if cost[id] == nil or d<cost[id] then
                cost[id], prev[id], px[id], py[id] = d,here,a,b
                open[id] = d + distance(a,b,gx,gy)
            end
        end
    end
end

-- Waves share destinations. Exact endpoint checks prevent reuse across nearby obstructions.
local cache = {}
function Path.find(x,y,gx,gy)
    if Layout.inArena(x,y) ~= Layout.inArena(gx,gy) then return nil end
    if not Terrain.walkable(x,y) or not Terrain.walkable(gx,gy) then return nil end
    local key = math.floor((x*29+y*73+gx*157+gy*193)/32) % 251
    local hit = cache[key]
    if not hit or hit[1]~=x or hit[2]~=y or hit[3]~=gx or hit[4]~=gy or hit[5]~=Terrain.duel then
        local points
        if Path.clear(x,y,gx,gy) then
            points = {{x=gx,y=gy}}
        else
            points = search(x,y,gx,gy)
        end
        hit = {x,y,gx,gy,Terrain.duel,points}
        cache[key] = hit
    end
    if not hit[6] then return nil end
    local result = table.create(#hit[6])
    for i, p in ipairs(hit[6]) do result[i]={x=p.x,y=p.y} end
    return result
end

return Path
