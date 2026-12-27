-- Cosmetic contact only. The strike counter and projectile carry no hit result.
local Tween = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local fade = TweenInfo.new(.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local limit = 16
local reserved = 0

-- Reuse Pieces' non-interactive part factory and team trim.
local Impact = {}
function Impact.contact(part, parent, position, color, delaySeconds, source)
    if not color or reserved >= limit then return end
    reserved += 1
    task.delay(delaySeconds, function()
        if not parent.Parent or (source and not source.Parent) then
            reserved -= 1
            return
        end
        local flash = part(parent, Vector3.new(1.4,1.4,1.4), CFrame.new(position),
            color, Enum.Material.Neon, "s")
        flash.Name = "Contact"
        flash.Transparency = .12
        flash.Destroying:Once(function() reserved -= 1 end)
        Debris:AddItem(flash, .22)
        Tween:Create(flash, fade, {
            Size = Vector3.new(4.6,4.6,4.6),
            Transparency = 1,
        }):Play()
    end)
end

-- A dark faction backing keeps the sign visible against the snow.
local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local backing = {[0]=rgb(15,70,68), rgb(106,61,9), rgb(54,26,99)}
local gain, loss = rgb(86,255,161), rgb(255,96,64)
local life = TweenInfo.new(.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function mark(part, parent, name, size, at, color, material, move, shape)
    local p = part(parent, size, at, color, material, shape)
    p.Name = name
    p.CastShadow = false
    p.Destroying:Once(function() reserved -= 1 end)
    Debris:AddItem(p,.38)
    Tween:Create(p,life,{Position=at.Position+move, Transparency=1}):Play()
end

-- Only compare adjacent visible samples. HP is a net change, with no source attribution.
function Impact.health(part, parent, actor, u, pos, time, receipt)
    local prev, last = actor.sampleHp, actor.sampleTime
    local stable = actor.sampleTeam == u.t and actor.sampleMax == u.maxHp
    actor.sampleHp, actor.sampleTime = u.hp, time
    actor.sampleTeam, actor.sampleMax = u.t, u.maxHp
    if not stable or not last or not prev or not u.hp or not backing[u.t] then return end
    if time <= last or time-last > .375 or time < (actor.nextSign or 0) then return end
    local delta = u.hp-prev
    -- The confirmed local number and reaction own this loss. Keep HP sampling live.
    if receipt and delta<0 then return end
    local threshold=if u.hero and delta<0 then .035 else .06
    if u.maxHp <= 0 or math.abs(delta) < threshold*u.maxHp then return end
    local camera = workspace.CurrentCamera
    if not camera or (camera.CFrame.Position-pos).Magnitude > 155 then return end
    local up = delta > 0
    local count = up and 3 or 2
    -- Leave at least six slots for falls and pending attack contacts.
    if reserved+count > limit-6 then return end
    reserved += count
    actor.nextSign = time+.45
    -- Anchor a hero's net change beside its visible shoulder, above the troop line.
    -- Billboard space keeps the sign out of the body at oblique camera angles.
    local at = F(pos+V(3.2,3,0))*camera.CFrame.Rotation
    if u.hero then
        local h=math.clamp(actor.badgeHeight or 8,5,18)
        at=F(actor.now.Position+V(0,h*.68,0))*camera.CFrame.Rotation*F(h*.47,0,1.6)
    end
    local move = V(0,up and 2 or -1.6,0)
    mark(part,parent,"HP plate",V(2.9,2.9,.12),at,backing[u.t],Enum.Material.SmoothPlastic,move)
    mark(part,parent,up and "HP gain" or "HP loss",V(2.15,.56,.15),at*F(0,0,.15),
        up and gain or loss,Enum.Material.Neon,move)
    if up then
        mark(part,parent,"HP upright",V(.56,2.15,.15),at*F(0,0,.17),gain,Enum.Material.Neon,move)
    end
end

-- Engine.kill supplies the fallen side, without a killer or a unit ID.
function Impact.fall(part, parent, pos, color)
    if not color or reserved+3 > limit then return end
    reserved += 3
    -- Two discs read as a fading seal. Lift a single faceted ember above
    -- the crowd, using the same three reservations and the explicit fall point.
    local at=F(pos.X,1.15,pos.Z)
    local down=V(0,-.34,0)
    mark(part,parent,"Fall rim",V(6,.16,6),at,color,Enum.Material.Neon,down,"c")
    mark(part,parent,"Fall hollow",V(5,.14,5),at*F(0,.15,0),rgb(25,22,42),Enum.Material.SmoothPlastic,down,"c")
    mark(part,parent,"Fall ember",V(1.45,3.15,1.45),at*F(0,2,0)*CFrame.Angles(.55,.68,.51),
        color,Enum.Material.Neon,V(0,6.35,0))
end

return Impact
