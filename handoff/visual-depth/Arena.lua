-- Client only. Install as a child ModuleScript of RingView.
-- All effects are owned by the current regional canvas or its texture.
local Arena = {}
local rgb = Color3.fromRGB
local key = ColorSequenceKeypoint.new
local alpha = NumberSequenceKeypoint.new

-- Rake light across the existing painted tile. The separate footing,
-- warning colors, ghost state and fallback masonry stay under RingView.
local function relief(lip, face)
    return ColorSequence.new({
        key(0, rgb(255, 255, 255)),
        key(.16, lip),
        key(.28, rgb(151, 150, 172)),
        key(.72, face),
        key(.92, rgb(102, 106, 143)),
        key(1, rgb(168, 173, 201)),
    })
end

local stone = relief(rgb(255, 235, 200), rgb(227, 228, 248))
local metal = relief(rgb(255, 225, 185), rgb(255, 195, 147))
local ice = relief(rgb(223, 249, 255), rgb(196, 233, 255))

function Arena.material(texture, forge, crystal)
    if texture:FindFirstChildOfClass("UIGradient") then return end
    local grade = Instance.new("UIGradient")
    grade.Name = "DeckRelief"
    grade.Rotation = 90
    grade.Color = forge and metal or crystal and ice or stone
    grade.Parent = texture
end

-- Reuse the existing wash. Keep the sky behind the title dark, lift
-- the distant horizon and weight the lower edge under the platforms.
function Arena.light(wash, fog, horizon, accent, forge, crystal, id)
    local source = forge and rgb(255, 151, 72)
        or crystal and rgb(190, 240, 255) or rgb(255, 225, 168)
    wash.BackgroundColor3 = rgb(255, 255, 255)
    wash.BackgroundTransparency = 0
    fog.Color = ColorSequence.new({
        key(0, rgb(11, 19, 42)),
        key(.32, accent:Lerp(source, .58)),
        key(.60, rgb(31, 48, 78)),
        key(1, rgb(7, 13, 32)),
    })
    fog.Transparency = NumberSequence.new({
        alpha(0, .66), alpha(.32, .90), alpha(.60, .70), alpha(1, .45),
    })

    -- Ascent already has its own scrolling pair of plates.
    if id == 71 then return nil end

    -- Overscan only the distant art. Leave a margin against rounding.
    -- Inputs are camera offsets divided by the current stage half extents.
    horizon.Size = UDim2.fromScale(1.04, 1.04)
    local lastX, lastY = 0, 0
    horizon.Position = UDim2.fromScale(-.02, -.02)
    return function(x, y, reduced)
        local dx = reduced and 0 or math.clamp(x * .044, -.018, .018)
        local dy = reduced and 0 or math.clamp(-y * .044, -.018, .018)
        if dx ~= lastX or dy ~= lastY then
            horizon.Position = UDim2.fromScale(-.02 + dx, -.02 + dy)
            lastX, lastY = dx, dy
        end
    end
end

return Arena
