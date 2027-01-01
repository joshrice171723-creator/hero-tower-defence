-- Client-only. Call after RingClient has drawn the projected actor pose.
local Combat = {}
local byActor = setmetatable({}, {__mode = "k"})
local crest = {Color3.fromRGB(255, 97, 93), Color3.fromRGB(67, 213, 255)}
local ivory = Color3.fromRGB(255, 240, 190)
local fade = NumberSequence.new(0.52, 1)
local taper = NumberSequence.new(1, 0)

local function anchor(head, offset)
    local point = Instance.new("Attachment")
    point.Name = "DashThreadAnchor"
    point.Archivable = false
    point.Position = Vector3.new(0, offset, 0)
    point.Parent = head
    return point
end

local function ribbon(head, tone)
    local trail = Instance.new("Trail")
    trail.Name = "DashThread"
    trail.Archivable = false
    trail.Enabled = false
    trail.Attachment0 = anchor(head, 0.18)
    trail.Attachment1 = anchor(head, -0.18)
    trail.FaceCamera = true
    trail.Color = ColorSequence.new(tone)
    trail.LightEmission = 0.32
    trail.Transparency = fade
    trail.WidthScale = taper
    trail.Lifetime = 0.10
    trail.MaxLength = 3.2
    trail.Parent = head
    return trail
end

local function mount(actor, tone)
    local rim = Instance.new("Highlight")
    rim.Name = "CrestLight"
    rim.Archivable = false
    rim.Enabled = false
    rim.DepthMode = Enum.HighlightDepthMode.Occluded
    rim.Adornee = actor.model
    rim.Parent = actor.model
    local layer = {rim = rim}
    byActor[actor] = layer
    return layer
end

function Combat.draw(actor, pose, reduced, fighting)
    local layer = byActor[actor]
    local tone = crest[actor.side]
    -- The owner can still see a faded cloak. Never strengthen that silhouette.
    if not fighting or not tone or not actor.model.Parent or pose.hidden or pose.concealed
        or pose.action == "out" or (pose.respawn or 0) > 0 then
        if layer and layer.rim.Enabled then
            layer.rim.Enabled = false
            if layer.trail then
                layer.trail.Enabled = false
                layer.trail:Clear()
            end
        end
        return
    end

    layer = layer or mount(actor, tone)
    local rim = layer.rim
    local stunned = (pose.stun or 0) > 0
    local contact = not reduced and stunned and ((pose.hitstop or 0) > 0 or pose.visualHitstop == true)
    if layer.contact ~= contact or layer.tone ~= tone then
        layer.contact, layer.tone = contact, tone
        rim.OutlineColor = contact and ivory or tone
        rim.FillColor = rim.OutlineColor
        rim.OutlineTransparency = contact and 0.04 or 0.20
        rim.FillTransparency = contact and 0.77 or 0.96
        if layer.trail and layer.trailTone ~= tone then
            layer.trail.Color = ColorSequence.new(tone)
            layer.trailTone = tone
        end
    end
    if not rim.Enabled then rim.Enabled = true end

    -- Lazy allocation, only the initial burst, never a continuous run.
    local dash = not reduced and not stunned and pose.dashPhase == "dash"
    if dash and not layer.trail and actor.head and actor.head:IsA("BasePart") then
        layer.trail = ribbon(actor.head, tone)
        layer.trailTone = tone
    end
    local trail = layer.trail
    if trail and trail.Enabled ~= dash then
        trail.Enabled = dash
        if not dash then trail:Clear() end
    end
end

return Combat
