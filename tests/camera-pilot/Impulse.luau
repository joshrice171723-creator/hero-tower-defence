-- Local combat feedback. Pass a fresh, unmodified camera pose every frame.
local Impulse = {}
Impulse.__index = Impulse

local function allowed(view)
    return view.enabled == true and not view.reduced and not view.systemReduced
        and not view.aiming and not view.choosing
        and (view.follow or view.pov or view.duel)
end

function Impulse.new()
    return setmetatable({damage = -math.huge, eclipse = -math.huge, side = 0}, Impulse)
end

function Impulse:reset()
    self.damage, self.eclipse, self.side = -math.huge, -math.huge, 0
end

-- Submit only confirmed local receipts. Side is the signed camera-right dot product.
function Impulse:hit(now, kind, view, side)
    if not allowed(view) then
        self:reset()
        return false
    end
    if kind == "damage" and now - self.damage > .4 then
        self.damage = now
    elseif kind == "eclipse" and now - self.eclipse >= .28 then
        self.eclipse = now
        self.side = math.clamp(side or 0, -1, 1)
        if math.abs(self.side) < .12 then self.side = .32 end
    else
        return false
    end
    return true
end

local function ease(t)
    return t * t * (3 - 2 * t)
end

-- Zero velocity at contact, both turning points and rest.
local function wave(age)
    if age < 0 or age >= .16 then return 0 end
    if age < .032 then return ease(age / .032) end
    if age < .088 then return 1 - 1.25 * ease((age - .032) / .056) end
    return -.25 * (1 - ease((age - .088) / .072))
end

function Impulse:apply(base, now, view)
    if not allowed(view) then
        self:reset()
        return base, 0
    end
    local damage = wave(now - self.damage)
    local eclipse = wave(now - self.eclipse)
    local scale = if view.touch then .5 else 1
    if view.pov or view.duel then
        -- Keep aim fixed. Second return drives an optional edge tint, never a transform.
        return base, scale * .16 * math.max(math.abs(damage), math.abs(eclipse))
    end
    local force = .9 * damage - 1.3 * self.side * eclipse
    if force == 0 then return base, 0 end
    local x = scale * .10 * force / math.sqrt(1 + force * force)
    return base * CFrame.new(x, 0, 0), 0
end

return Impulse
