-- Client-only visual cue. Caller supplies an approved 4x4 atlas and a confirmed surface.
local Rift = {}
local active = 0

function Rift.play(texture, position, normal, reduced)
    if active >= 6 or not string.match(texture, "^rbxassetid://[1-9]%d*$") or normal.Magnitude < .99 then
        return false
    end
    local up = normal.Unit
    local tangent = if math.abs(up.X) > .95 then Vector3.zAxis else Vector3.xAxis
    local right = tangent:Cross(up).Unit
    local anchor = Instance.new("Part")
    anchor.Name = "ArgentRift"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanTouch = false
    anchor.CanQuery = false
    anchor.CastShadow = false
    anchor.Size = Vector3.new(1,.02,1)
    anchor.Transparency = 1
    anchor.CFrame = CFrame.fromMatrix(position + up*.055,right,up)
    local point = Instance.new("Attachment")
    point.Parent = anchor
    local burst = Instance.new("ParticleEmitter")
    burst.Enabled = false
    burst.Texture = texture
    burst.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
    burst.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
    burst.FlipbookStartRandom = false
    burst.Lifetime = NumberRange.new(.8)
    burst.Size = NumberSequence.new(if reduced then 2.8 else 4.3)
    burst.Speed = NumberRange.new(0)
    burst.LightEmission = .55
    burst.LightInfluence = 0
    burst.Transparency = NumberSequence.new(if reduced then .5 else .08)
    burst.Parent = point
    anchor.Parent = workspace
    active += 1
    task.delay(.95,function()
        anchor:Destroy()
        active -= 1
    end)
    burst:Emit(1)

    -- Three short surface-aligned fissures. Never expand to a gameplay radius.
    if not reduced then
        local tween = game:GetService("TweenService")
        for i=1,3 do
            local shard = Instance.new("Part")
            shard.Anchored = true
            shard.CanCollide = false
            shard.CanTouch = false
            shard.CanQuery = false
            shard.CastShadow = false
            shard.Material = Enum.Material.Neon
            shard.Color = Color3.fromRGB(95,225,255)
            shard.Size = Vector3.new(.08,.03,.9)
            shard.CFrame = anchor.CFrame * CFrame.Angles(0,i*2.0944,0) * CFrame.new(0,0,-.7)
            shard.Parent = anchor
            tween:Create(shard,TweenInfo.new(.55),{Transparency=1,Size=Vector3.new(.02,.02,.16)}):Play()
        end
    end
    return true
end

function Rift.trail(base,tip)
    -- Create once per weapon. Enable during release, disable after follow-through.
    local trail = Instance.new("Trail")
    trail.Enabled = false
    trail.Attachment0 = base
    trail.Attachment1 = tip
    trail.Lifetime = .115
    trail.MinLength = .08
    trail.LightEmission = .65
    trail.Color = ColorSequence.new(Color3.fromRGB(51,124,238),Color3.fromRGB(177,255,255))
    trail.Transparency = NumberSequence.new(.28,1)
    trail.Parent = tip
    return trail
end

return Rift
