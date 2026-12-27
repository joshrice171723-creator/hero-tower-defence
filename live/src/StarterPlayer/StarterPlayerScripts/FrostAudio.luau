-- Optional client ModuleScript. Place beside FrostCues under the same parent as Field.
-- Configure once with reviewed decimal ID strings. No assets or hooks on require.
local cues = require(script.Parent.FrostCues)
local sounds = game:GetService("SoundService")
local tween = game:GetService("TweenService")
local debris = game:GetService("Debris")
local Audio = {}
local ids, groups, loops, fades, shots, ready = {}, {}, {}, {}, {}, {}
local levels = {Music = 1, Effects = 1, UI = 1}
local muted, listener, active, ended = {}, nil, nil, false

local function enabled(bus)
    return script.Parent:GetAttribute("SoundsOn") ~= false and not muted[bus] and levels[bus] > 0
end

local function volumes()
    for bus, group in pairs(groups) do
        group.Volume = enabled(bus) and levels[bus] or 0
    end
    for sound, info in pairs(shots) do
        if not enabled(info.bus) then
            shots[sound] = nil
            info.owner:Destroy()
        end
    end
end

function Audio.setVolume(bus, value)
    if levels[bus] and type(value) == "number" and value == value then
        levels[bus] = math.clamp(value, 0, 1)
        volumes()
    end
end

function Audio.setMuted(bus, value)
    if levels[bus] and type(value) == "boolean" then
        muted[bus] = value
        volumes()
    end
end

function Audio.destroy()
    if listener then listener:Disconnect() end
    for _, fade in pairs(fades) do fade:Cancel() end
    for _, sound in pairs(loops) do sound:Destroy() end
    for _, info in pairs(shots) do info.owner:Destroy() end
    for _, group in pairs(groups) do group:Destroy() end
    ids, groups, loops, fades, shots, ready = {}, {}, {}, {}, {}, {}
    listener, active, ended = nil, nil, false
end

function Audio.configure(approved)
    Audio.destroy()
    if type(approved) ~= "table" then return false end
    for key, id in pairs(approved) do
        if cues[key] and type(id) == "string" and #id <= 19 and id:match("^[1-9]%d*$") then
            ids[key] = id
        end
    end
    if not next(ids) then return false end
    for bus in pairs(levels) do
        local group = Instance.new("SoundGroup")
        group.Name = "Frostbound " .. bus
        group.Parent = sounds
        groups[bus] = group
    end
    listener = script.Parent:GetAttributeChangedSignal("SoundsOn"):Connect(volumes)
    volumes()
    return true
end

local function make(key, parent, loop)
    local spec = cues[key]
    local sound = Instance.new("Sound")
    sound.Name = "Frostbound " .. key
    sound.SoundId = "rbxassetid://" .. ids[key]
    sound.SoundGroup = groups[spec.bus]
    sound.Looped = loop
    sound.Volume = loop and 0 or spec.gain
    sound.Parent = parent
    return sound
end

local function crossfade(key)
    if active == key then return end
    active = key
    if key and ids[key] and not loops[key] then
        loops[key] = make(key, sounds, true)
    end
    for name, sound in pairs(loops) do
        local incoming = name == key
        if fades[name] then fades[name]:Cancel() end
        if incoming and not sound.IsPlaying then sound:Play() end
        local fade = tween:Create(sound, TweenInfo.new(1.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            {Volume = incoming and cues[name].gain or 0})
        fades[name] = fade
        fade.Completed:Once(function(status)
            if status == Enum.PlaybackState.Completed and fades[name] == fade then
                fades[name] = nil
                if not incoming and sound.Parent then sound:Stop() end
            end
        end)
        fade:Play()
    end
end

local function once(key, position, visible)
    local spec = cues[key]
    if not ids[key] or not enabled(spec.bus) then return false end
    local spatial = spec.bus == "Effects"
    if spatial and (visible ~= true or typeof(position) ~= "Vector3") then return false end
    local now = os.clock()
    if now < (ready[key] or 0) then return false end
    local count, same = 0, 0
    for sound, info in pairs(shots) do
        if not sound.Parent or not info.owner.Parent then
            shots[sound] = nil
        elseif info.bus == spec.bus then
            count = count + 1
            if info.key == key then same = same + 1 end
        end
    end
    if count >= (spatial and 6 or 2) or same >= 2 then return false end
    ready[key] = now + spec.cooldown
    local parent = sounds
    if spatial then
        parent = Instance.new("Attachment")
        parent.Parent = workspace.Terrain
        parent.WorldPosition = position
    end
    local sound = make(key, parent, false)
    if spatial then
        sound.RollOffMode = Enum.RollOffMode.Linear
        sound.RollOffMinDistance = 55
        sound.RollOffMaxDistance = 245
    end
    local owner = spatial and parent or sound
    shots[sound] = {owner = owner, key = key, bus = spec.bus}
    sound.Ended:Once(function()
        shots[sound] = nil
        if owner.Parent then owner:Destroy() end
    end)
    debris:AddItem(owner, 8)
    sound:Play()
    return true
end

function Audio.play(key, position, visible)
    if not cues[key] or cues[key].bus == "Music" then return false end
    return once(key, position, visible)
end

function Audio.sync(s)
    if not listener or type(s) ~= "table" then return end
    local key
    if s.phase == "lobby" or s.phase == "countdown" then key = "lobby"
    elseif s.phase == "fight" then key = s.duel and "duel" or "battle" end
    crossfade(key)
    if s.phase ~= "ended" then
        ended = false
    elseif not ended then
        local team = s.self and s.self.t
        if (team == 1 or team == 2) and (s.winner == 1 or s.winner == 2) then
            ended = true
            once(team == s.winner and "victory" or "defeat")
        end
    end
end

return Audio
