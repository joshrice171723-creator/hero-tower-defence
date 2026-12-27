-- Configure the shared music and effects player once per client.
local Audio = require(script.Parent:WaitForChild("FrostAudio"))
local config = require(script.Parent:WaitForChild("FrostIds"))
local Music = {enabled = false}
local percent = 100

local function authorized()
    return require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Deployment")).enabled
        and config.universeId == tostring(game.GameId)
        and config.ownerId == tostring(game.CreatorId)
        and config.ownerType == game.CreatorType.Name
end

local function setup()
    if not authorized() then return false end
    return Audio.configure(config.assets)
end

function Music.destroy()
    Music.enabled = false
    Audio.destroy()
end

local ok, ready = pcall(setup)
if ok then Music.enabled = ready else Music.destroy() end

function Music.sync(snapshot)
    if not Music.enabled then return end
    if not pcall(Audio.sync, snapshot) then
        Music.destroy()
        warn("Music disabled for this session. Check private audio configuration.")
    end
end

-- The speaker still owns master mute. This independent setting survives HUD rebuilds.
function Music.control(action, parent, x, y, w, h)
    local function caption()
        return percent == 0 and "Music off" or "Music " .. percent .. "%"
    end
    local button
    button = action(parent, caption(), x, y, w, h, "slate", function()
        percent = (percent == 0) and 100 or percent - 25
        Audio.setVolume("Music", percent / 100)
        button.Caption.Text = caption()
    end, 16)
end

return Music
