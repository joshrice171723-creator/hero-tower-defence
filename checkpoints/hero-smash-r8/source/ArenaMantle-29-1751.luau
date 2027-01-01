-- Arena auras. Rasterize the original paths once, then move the individual
-- pieces in design coordinates. No per-frame uploads and no image per leaf.
local Static = require(script.Parent.StaticArt)
local Codec = game:GetService("EncodingService")
local Lux = require(script.Parent:WaitForChild("SilkLux"))
local Grove = require(script:WaitForChild("Grove"))
local Phoenix = require(script:WaitForChild("Phoenix"))
local Mantle = {}
local sin, cos, deg = math.sin, math.cos, math.deg
local scale = UDim2.fromScale
local specifications = {}
for _, data in script:GetChildren() do
    if data:IsA("ModuleScript") and data:FindFirstChild("1") then specifications[data.Name] = data end
end

function Mantle.spec(code)
    local data = specifications[code]
    return if data then require(data) else nil
end

function Mantle.load(spec, images)
    local segments = table.create(spec.blocks)
    for i = 1, spec.blocks do
        segments[i] = require(specifications[spec.code]:WaitForChild(tostring(i)))
    end
    local encoded = Codec:Base64Decode(buffer.fromstring(table.concat(segments)))
    local decoded = Codec:DecompressBuffer(encoded, Enum.CompressionAlgorithm.Zstd)
    local size = Vector2.new(spec.w, spec.h)
    assert(buffer.len(decoded) == spec.w * spec.h * 4, "Invalid mantle texture")
    local image = Static.labels(size, decoded)
    table.insert(images, image)
    return image
end

local function crop(label, rect)
    label.AnchorPoint = Vector2.new(.5, .5)
    label.ImageRectOffset = Vector2.new(rect[1], rect[2])
    label.ImageRectSize = Vector2.new(rect[3], rect[4])
end

local function panel(card, name, rect)
    card.board.Name = "Living aura"
    card.board.Active = false
    card.board.Brightness = 1.12
    card.label.Name = name
    card.label.ImageTransparency = if name == "Crown" then .065 else .12
    card.rect = rect
    crop(card.label, rect)
end

local function glint(rig, card, color, detail)
    -- Share the actor's 504 px star. If the shared texture is unavailable,
    -- retain the painted facets instead of allocating a second copy.
    local sparkle = Lux.new(card.part, "star")
    if not sparkle then return end
    sparkle.face.MaxDistance = card.board.MaxDistance
    table.insert(rig.glints, {
        sprite = sparkle, card = card, color = Color3.fromHex(color), detail = detail,
    })
end

function Mantle.attach(back, front, spec, design)
    if spec.code == "EC02" then return Grove.attach(back,front,spec,design) end
    if spec.code == "HC10" then return Phoenix.attach(back,front,spec,design) end
    panel(back, "Crown", spec.tiles.crown)
    panel(front, "Footlights", spec.tiles.foot)
    local rig = {
        sole = 64 + 128 * design.centerHeight / design.frameSize,
        glints = {},
    }
    back.rig = rig
    for _, l in spec.lights do
        glint(rig, if l[1] == 1 then back else front, l[5], l)
    end
    for i = 1, 4 do
        glint(rig, back, spec.colors[if i%2 == 0 then 6 else 4])
    end
end

-- A common 128-unit coordinate system keeps the footlights at the soles,
-- including during camera changes and the Inversion District's ceiling turn.
local function place(card, x, y)
    local dx = (x-64) * card.sx
    local dy = (y-card.sole) * card.sy + card.sole - 64 + card.rise
    return dx*card.c - dy*card.s, dx*card.s + dy*card.c
end

local function pose(card, size, sole, rotation, sx, sy, rise)
    card.c, card.s = cos(rotation), sin(rotation)
    card.sole, card.sx, card.sy, card.rise, card.unit = sole, sx, sy, rise, size/128
    card.board.Size = scale(size, size)
    local r = card.rect
    local x, y = place(card, r[5], r[6])
    card.label.Position = scale(.5+x/128, .5+y/128)
    card.label.Size = scale(r[7]*sx/128, r[8]*sy/128)
    card.label.Rotation = deg(rotation)
end

function Mantle.draw(back, front, camera, size, perspective, rotation, now, still, yaw)
    if back.phoenix then return Phoenix.draw(back,front,camera,size,perspective,rotation,now,still,yaw) end
    if back.grove then return Grove.draw(back,front,camera,size,perspective,rotation,now,still) end
    local rig = back.rig
    local t = if still then 0 else now
    local wave = t*2.7
    local swing = if still then 0 else sin(wave)
    pose(back, size*(1+perspective), rig.sole, rotation,
        1+.022*swing, 1+.012*(cos(wave)-1), -.46*swing)
    pose(front, size*(1-perspective), rig.sole, rotation,
        1-.026*swing, 1+.030*sin(wave*1.7), .42*swing)
    local right, up = camera.RightVector, camera.UpVector
    for i, star in rig.glints do
        local card, mark = star.card, star.detail
        local x, y, radius, light
        if mark then
            x, y = place(card, mark[2], mark[3])
            local glimmer = if still then .5 else (.5+.5*cos(3.6*t+2.4*i))^3
            radius = mark[4]*(2.15+1.0*glimmer)
            light = (.45+.5*glimmer)*mark[6]
        elseif not still then
            local phase = (t*.54+i*.247)%1
            local side = if i%2 == 0 then -1 else 1
            local edge = 29+12*sin(phase*math.pi)+2*sin(t*2.1+i)
            x, y = place(card, 64+side*edge, rig.sole-4-60*phase)
            light = .84*sin(phase*math.pi)^2
            radius = 4.8+3.6*light
        else
            Lux.hide(star.sprite)
            continue
        end
        local width = radius*card.unit
        local location = card.part.Position + (right*x-up*y)*card.unit
        Lux.draw(star.sprite, location, width, width*1.18, rotation+t*.45+i, 1-light, star.color)
    end
end
return table.freeze(Mantle)
