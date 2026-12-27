-- Personal cast accents. The shared burst/frost flashes have no caster or skill ID.
local Tween = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local fade = TweenInfo.new(.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local V, F = Vector3.new, CFrame.new
local gold = Color3.fromRGB(255,201,87)
local ice = Color3.fromRGB(123,233,255)
local active = 0

local function stroke(group, color, start, size, finish, finalSize)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Material = Enum.Material.Neon
    p.Color = color
    p.Transparency = .1
    p.CFrame = start
    p.Size = size
    p.Parent = group
    Tween:Create(p, fade, {CFrame=finish, Size=finalSize, Transparency=1}):Play()
end

-- Radial strokes in caster space. Each profile describes start and finish once.
local profiles = {
    -- BattleArt owns the weapon-bound Cinder Shot, stomp and Snapfreeze.
    HC06 = {
        {slot=1, id="AHhb", color=gold, count=4,
            start=F(0,1,-3), size=V(.55,.42,1.7), finish=F(0,5,-3), goal=V(.28,.24,2.6)},
    },
    Edem = {
        {slot=1, id="AOs2", color=Color3.fromRGB(145,249,208), count=2, tilt=-.5,
            start=F(0,1,-1), size=V(1,.45,2), finish=F(0,2,-5), goal=V(.26,.28,5)},
    },
    Hamg = {
        {slot=2, id="AUfu", color=ice, count=4,
            start=F(0,2,-5), size=V(2,1,.3), finish=F(0,2,-2.5), goal=V(2,4,.15)},
    },
}

local function at(slots, i)
    return slots and (slots[i] or slots[tostring(i)])
end

local function draw(profile, center)
    local group = Instance.new("Folder")
    group.Name = profile.id
    group.Parent = workspace
    active += 1
    group.Destroying:Once(function() active -= 1 end)
    Debris:AddItem(group,.38)
    local tilt = CFrame.Angles(profile.tilt or 0,0,0)
    for i=0,profile.count-1 do
        local ray = center * CFrame.Angles(0, i*2*math.pi/profile.count, 0)
        stroke(group, profile.color, ray*profile.start*tilt, profile.size,
            ray*profile.finish*tilt, profile.goal)
    end
end

return function(previous, current)
    local old = previous and previous.self
    local u = current.self
    if not old or not u or current.phase ~= "fight" or previous.phase ~= "fight" then return end
    if old.uid ~= u.uid or old.code ~= u.code or current.time < previous.time then return end
    local list = profiles[u.code]
    if not list then return end
    for _,profile in list do
        local i = profile.slot
        if at(old.abilityCodes,i) ~= profile.id or at(u.abilityCodes,i) ~= profile.id then continue end
        local before, after = at(old.cds,i), at(u.cds,i)
        if not before or not after or after <= current.time or after <= before then continue end
        local center = F(u.x/16,0,-u.y/16)
        local camera = workspace.CurrentCamera
        if active >= 2 or not camera or (camera.CFrame.Position-center.Position).Magnitude > 330 then return end
        draw(profile, center)
    end
end
