-- Client ModuleScript. Call only on the indicated, fully constructed surfaces.
-- UIGradients affect the parent alone, leaving child portraits and icons intact.
local UI = {}
local rgb, key = Color3.fromRGB, ColorSequenceKeypoint.new
local white = rgb(255,255,255)
local gold = ColorSequence.new({
    key(0,rgb(255,249,189)), key(.2,rgb(255,207,99)), key(.53,rgb(173,100,34)),
    key(.82,rgb(116,59,18)), key(1,rgb(255,194,79))
})
local amber = ColorSequence.new({
    key(0,rgb(255,250,192)), key(.25,rgb(255,217,94)), key(.55,rgb(253,167,43)),
    key(.8,rgb(186,88,16)), key(1,rgb(255,193,65))
})
local function enamel(a,b,c)
    return ColorSequence.new({
        key(0,a), key(.045,b), key(.17,c), key(.55,rgb(13,26,56)),
        key(.92,rgb(5,11,27)), key(1,rgb(35,46,71))
    })
end
local sapphire = enamel(rgb(106,157,211),rgb(40,78,130),rgb(25,52,95))
local violet = enamel(rgb(169,148,239),rgb(72,63,133),rgb(45,41,94))
local quiet = enamel(rgb(116,133,157),rgb(39,54,75),rgb(25,35,50))
local well = ColorSequence.new(rgb(3,5,17),rgb(39,49,88))
local silver = ColorSequence.new(rgb(169,194,223),rgb(64,79,108))

local function paint(host,colors)
    local gradient = host:FindFirstChildOfClass("UIGradient")
    if gradient and gradient.Name ~= "Depth" and gradient.Name ~= "MetalSurface"
        and gradient.Name ~= "Luster" then return end
    if not gradient then
        gradient = Instance.new("UIGradient")
        gradient.Name = "Depth"
        gradient.Parent = host
    end
    gradient.Rotation = 90
    gradient.Color = colors
    if host:IsA("UIStroke") then
        host.Color = white
    else
        host.BackgroundColor3 = white
    end
end

local function rim(host,colors)
    local stroke = host:FindFirstChildOfClass("UIStroke")
    if stroke then paint(stroke,colors) end
    return stroke
end

-- Call after Ornament.frame creates InnerBevel. Retain locked and rarity edges.
function UI.frame(host,locked)
    if not locked and host:IsA("Frame") then paint(host,sapphire) end
end

-- Call from border(). Only decorate named campaign and header plates.
function UI.band(host)
    if host.Name ~= "HeaderBand" and host.Name ~= "CampaignProgress" then return end
    paint(host,host.Name == "HeaderBand" and sapphire or violet)
    local edge = rim(host,gold)
    if edge then
        edge.Thickness = 1.8
        edge.Transparency = .05
    end
    if host.Size.Y.Offset < 48 or host:FindFirstChild("DepthFacet") then return end
    for x = 0,1 do
        for y = 0,1 do
            local gem = Instance.new("Frame")
            gem.Name = "DepthFacet"
            gem.AnchorPoint = Vector2.new(.5,.5)
            gem.Position = UDim2.new(x,5-10*x,y,5-10*y)
            gem.Size = UDim2.fromOffset(4,4)
            gem.Rotation = 45
            gem.BackgroundColor3 = rgb(255,213,117)
            gem.BorderSizePixel = 0
            gem.Active = false
            gem.Selectable = false
            gem.ZIndex = host.ZIndex
            gem.Parent = host
        end
    end
end

local function ink(host,name,color)
    local label = host:FindFirstChild(name)
    if label and label:IsA("TextLabel") then
        label.TextColor3 = color
        label.TextStrokeColor3 = rgb(3,5,15)
        label.TextStrokeTransparency = .68
    end
end
local bright, pearl = rgb(255,222,139), rgb(218,230,255)

function UI.progress(panel)
    ink(panel,"Level",bright)
    ink(panel,"NextHero",bright)
    ink(panel,"XP",pearl)
    ink(panel,"UnlockLevel",pearl)
    local hero = panel:FindFirstChild("UnrevealedHero")
    local window = hero and hero:FindFirstChild("PortraitWindow")
    if window then paint(window,violet) end
    local track = panel:FindFirstChild("XPTrack")
    if track then
        paint(track,well)
        rim(track,gold)
        local fill = track:FindFirstChild("XPFill")
        if fill then paint(fill,amber) end
    end
end

function UI.selection(frame,content,regionId)
    paint(frame,regionId >= 11 and violet or sapphire)
    rim(frame,gold)
    local scene = content:FindFirstChild("StagePreview")
    if scene then rim(scene,gold) end
    ink(content,"StageTitle",bright)
    ink(content,"StageDetail",pearl)
end

function UI.pin(button,ready,here)
    local enamelColor = here and violet or (ready and sapphire or quiet)
    local metal = (here or ready) and gold or silver
    local ring = button:FindFirstChild("Ring")
    if ring then rim(ring,metal) end
    local number = button:FindFirstChild("Number")
    if number then
        paint(number,enamelColor)
        rim(number,metal)
    end
    local caption = button:FindFirstChild("Caption")
    if caption then paint(caption,enamelColor) end
    local focus = button:FindFirstChild("Focus")
    if focus then paint(focus,amber) end
end

return UI
