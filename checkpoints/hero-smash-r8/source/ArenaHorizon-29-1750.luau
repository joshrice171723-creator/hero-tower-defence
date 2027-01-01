-- Distant scenery only. The arena owns this model, its assets, clock and cleanup.
-- The camera can turn 360 degrees. Closed orbits keep the skyline continuous.
local Horizon = {}
local V, F, R = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local tau = 2 * pi
local rects = {
    Vapor = {2, 2, 316, 78},
    Aurora = {2, 84, 316, 108},
    Meteor = {2, 196, 308, 46},
}

local function ease(x)
    x = math.clamp(x, 0, 1)
    return x*x*(3 - 2*x)
end

-- A MeshBank template's center is distinct from its authored rotation pivot.
local function cast(group, bank, name, size)
    local actor = Instance.new("Model")
    actor.Parent = group
    bank:place(name, actor, Vector3.zero, Vector3.one * size, false)
    local p = assert(actor:FindFirstChildWhichIsA("MeshPart"), name)
    p.Name = name
    local offset = p.CFrame
    p.Parent = group
    actor:Destroy()
    return function(frame, transparency)
        p.CFrame = frame * offset
        if transparency ~= nil then p.Transparency = transparency end
    end
end

-- Sized in studs, occluded by the towers and gate. Nothing renders over players.
local function veil(group, texture, key, width, height)
    local carrier = Instance.new("Part")
    carrier.Name = key
    carrier.Size = V(.1, .1, .1)
    carrier.Anchored, carrier.Locked, carrier.CastShadow = true, true, false
    carrier.CanTouch, carrier.CanQuery, carrier.CanCollide = false, false, false
    carrier.Transparency = 1
    local gui = Instance.new("BillboardGui")
    gui.Name = key
    gui.AlwaysOnTop, gui.LightInfluence, gui.MaxDistance = false, 0, 2400
    gui.Size = UDim2.fromScale(width, height)
    gui.ClipsDescendants = false
    local image = Instance.new("ImageLabel")
    local rect = rects[key]
    image.BackgroundTransparency = 1
    image.Size = UDim2.fromScale(1, 1)
    image.ImageContent = texture
    image.ImageRectOffset = Vector2.new(rect[1], rect[2])
    image.ImageRectSize = Vector2.new(rect[3], rect[4])
    image.Parent = gui
    gui.Parent = carrier
    carrier.Parent = group
    return carrier, image, gui
end

-- Stagger two altitudes and two directions of shear. The nearer wisps pass
-- across the middle distance, while the far bank stays under the castle.
local function weather(group, texture, origin, id)
    local northern = id == 3
    local count = if northern then 8 else 10
    local clouds = table.create(count)
    for i = 1, count do
        local near = i%2 == 1
        local width = if northern then 1080 else (if near then 555 else 805)
        local height = if northern then 395 else (if near then 128 else 163)
        local carrier, image = veil(group, texture, if northern then "Aurora" else "Vapor", width, height)
        local a = (i - .55)*tau/count + .135*sin(2.27*i)
        local radius = if northern then 1230 else (if near then 675 else 1165)
        local altitude = if northern then 463 else (if near then 127 else 234)
        if id == 2 then altitude -= 69 end
        local speed = if northern then (if near then .012 else -.008) else (if near then .027 else .009)
        image.Rotation = if northern then 9*sin(i*3.4) else -3.6 + 3.2*sin(i*2.2)
        clouds[i] = function(t)
            local angle = a + speed*t + .026*sin(.13*t + i)
            local y = altitude + 33*sin(2.3*i) + (if northern then 28 else 8)*sin(.32*t + a)
            carrier.Position = origin + V(sin(angle)*radius, y, cos(angle)*radius)
            image.ImageTransparency = if northern
                then .15 + .105*sin(.59*t + i*2.71)
                else .55 + .065*sin(.42*t + a)
        end
    end
    return clouds
end

local function sailers(group, bank, origin, moves)
    bank:read("SunfallFleet")
    -- Altitude, radius and trim vary between a lead ship and its escort.
    for i = 1, 8 do
        local lead = i%2 == 1
        local move = cast(group, bank, "SunSailer", if lead then 1.09 else .68)
        local angle = (i - .54)*tau/8 + .05*sin(3*i)
        local radius = if lead then 822 else 1050
        local speed = if lead then .027 else .015
        local base = if lead then 271 else 344
        table.insert(moves, function(t)
            local phase = .73*t + 2.33*i
            local y = base + 22*sin(i*1.37) + 10.4*sin(phase) + 4.5*sin(.28*t + i)
            local track = R(0, angle + speed*t + .007*sin(phase), 0)
            local trim = R(.049*cos(phase*.72), .099*sin(phase*.54), .046*cos(phase))
            move(F(origin)*track*F(0,y,radius)*trim)
        end)
    end
end

local function cranes(group, bank, origin, moves)
    bank:read("KasumiFlight")
    for flock = 0, 2 do
        local start = .95 + flock*tau/3
        for j = 0, 3 do
            local size = if j == 0 then 1.61 else 1.37
            local body = cast(group, bank, "Crane", size)
            local left = cast(group, bank, "CraneL", size)
            local right = cast(group, bank, "CraneR", size)
            local radius = 601 + (if j%2 == 0 then -1 else 1)*17*j
            local phase = .81*j + 1.7*flock
            table.insert(moves, function(t)
                local a = start - .082*j + t*.079
                local beat = t*6.12 + phase
                -- A quiet glide separates the short bursts of wingbeats.
                local power = ease(.75 + .75*sin(1.06*t + phase*.32))
                local wing = .18 + power*(.095 + .77*sin(beat))
                local y = 187 + 9*j + 14*sin(.49*t + flock) - 2.4*power*sin(beat)
                local root = F(origin)*R(0,a,0)*F(0,y,radius)*R(.15 + .17*sin(.7*t + phase),0,.08*cos(.49*t + flock))
                body(root)
                left(root*R(wing,0,0))
                right(root*R(-wing,0,0))
            end)
        end
    end
    for i = 1, 14 do
        local move = cast(group, bank, "PaperLantern", 1.03 + .18*cos(i*1.54))
        local a = tau*i/14
        local distance = 465 + 48*sin(1.59*i)
        table.insert(moves, function(t)
            local age = (t*(.031 + .004*sin(i)) + i*.618034)%1
            local yaw = a + .14*age + .029*sin(.61*t + i)
            local y = 35 + 152*age + 2.2*sin(.74*t + i)
            local fade = 1 - .89*ease(6*math.min(age, 1 - age))
            move(F(origin)*R(0,yaw,0)*F(0,y,distance)*R(.12*sin(t+i),t*.62,.16*cos(.86*t+i)), fade)
        end)
    end
end

local function meteors(group, texture, origin, moves)
    -- A brief stroke confined to the sky, with a soft lead-in and a dissolving tail.
    for i = 1, 4 do
        local carrier, image, gui = veil(group, texture, "Meteor", 476, 88)
        local speed = 1/(9.1 + .82*i)
        local angle = i*pi/2
        local active = false
        gui.Enabled = false
        image.Rotation = 18
        table.insert(moves, function(t)
            local u = ((t*speed + i*.218 + .39)%1)*4.65
            local visible = u < 1
            if active ~= visible then
                gui.Enabled = visible
                active = visible
            end
            if not visible then return end
            local root = F(origin)*R(0,angle,0)
            -- Local -X moves toward the viewer's right looking outward.
            carrier.Position = root*V(475 - 890*u, 612 - 293*u, 1120)
            image.ImageTransparency = 1 - .96*ease(6*math.min(u, 1 - u))
        end)
    end
end

function Horizon.mount(vista, origin, id, bank)
    local group = Instance.new("Model")
    group.Name = "Moving horizon"
    local ok, result = pcall(function()
        local texture = bank:picture("HorizonWeather")
        local moves = weather(group, texture, origin, id)
        if id == 1 then sailers(group, bank, origin, moves)
        elseif id == 2 then cranes(group, bank, origin, moves)
        else meteors(group, texture, origin, moves) end
        group:SetAttribute("MotionTracks", #moves)
        group.Parent = vista
        return function(t)
            for _, draw in moves do draw(t) end
        end
    end)
    if not ok then
        -- Allocation failure must never prevent the original stage from loading.
        group:Destroy()
        warn("Hero Duel | keeping the painted horizon", result)
        return nil
    end
    return result
end
return Horizon
