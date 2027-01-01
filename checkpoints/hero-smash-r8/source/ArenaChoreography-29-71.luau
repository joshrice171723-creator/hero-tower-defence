-- Client-only responses for the three v5 landmark sets. No asset loads or simulation hooks.
local FX = {}
local Tween = game:GetService("TweenService")
local Run = game:GetService("RunService")
local V, F, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin
local gold, pearl = rgb(255,183,57), rgb(255,239,179)
local pink, rose = rgb(255,179,206), rgb(255,102,147)
local ice, violet = rgb(114,232,255), rgb(151,145,255)
local sides = {-1, 1}
local pickups, victories = {}, {}

-- One short-lived effect per channel per scene. A replacement, Skip, timeout and
-- a closing scene can all race. The first exit releases every owned resource.
local function lifetime(channel, scene, name, duration)
    if channel[scene] then channel[scene]() end
    local group = Instance.new("Folder")
    group.Name = name
    group.Parent = scene
    local tweens = {}
    local closed, timer, closing, disappearing, step
    local function stop(destroying)
        if closed then return end
        closed = true
        channel[scene] = nil
        closing:Disconnect()
        disappearing:Disconnect()
        if step then step:Disconnect() end
        if timer then task.cancel(timer) end
        for _,t in tweens do t:Cancel() end
        table.clear(tweens)
        if not destroying then group:Destroy() end
    end
    local function cancel() stop(false) end
    channel[scene] = cancel
    closing = scene.Destroying:Connect(cancel)
    disappearing = group.Destroying:Connect(function() stop(true) end)
    timer = task.delay(duration, function()
        timer = nil
        cancel()
    end)
    local function pulse(obj, seconds, delay, goal, reverse)
        local ease = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, reverse, delay)
        local t = Tween:Create(obj, ease, goal)
        table.insert(tweens, t)
        t:Play()
    end
    local function track(update)
        local elapsed = 0
        update(0)
        step = Run.Heartbeat:Connect(function(dt)
            if closed then return end
            elapsed += dt
            if elapsed >= duration or not scene.Parent or group.Parent ~= scene then
                cancel()
                return
            end
            update(elapsed)
        end)
    end
    return {group=group, pulse=pulse, track=track, stop=cancel}
end

local function part(group, name, frame, color)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored, p.Locked = true, true
    p.CanCollide = false
    p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
    p.Size, p.CFrame = V(.1,.1,.1), frame
    p.Transparency = 1
    p.Material = Enum.Material.Neon
    p.Color = color or pearl
    p.Shape = Enum.PartType.Ball
    p.Parent = group
    return p
end

local function pin(p, frame)
    local a = Instance.new("Attachment")
    a.CFrame, a.Parent = frame, p
    return a
end

local function ribbon(a, b, col0, col1, alpha, segments)
    local line = Instance.new("Beam")
    line.Attachment0, line.Attachment1 = a, b
    line.Color = ColorSequence.new(col0, col1)
    line.LightEmission, line.LightInfluence = .72, 0
    line.FaceCamera = true
    line.Segments = segments or 1
    line.Transparency = NumberSequence.new(alpha)
    line.Width0, line.Width1 = 0, 0
    line.Parent = a.Parent
    return line
end

local function polar(a, r)
    return V(r*cos(a), r*sin(a), 0)
end

-- Cubic quarter arcs. The longer of the ellipse axes needs proportionally
-- longer tangent handles. Reusing each end as the next start avoids seams.
local handle = 4/3*math.tan(pi/8)
local function orbit(root, tilt, rx, ry, first, last, draw)
    local points, lengths = {}, {}
    for i=0,3 do
        local a = i*pi/2
        points[i] = pin(root, R(0,0,tilt)*F(rx*cos(a),ry*sin(a),0)*R(0,0,a+pi/2))
        lengths[i] = handle * (if i%2==0 then ry else rx)
    end
    for i=0,3 do
        local j = (i+1)%4
        local c, d = first, last
        if i%2==1 then c, d = last, first end
        local line = ribbon(points[i],points[j],c,d,.18,12)
        line.CurveSize0, line.CurveSize1 = lengths[i], lengths[j]
        draw(line, points[i], i*pi/2)
    end
end

local function sunfall(fx, origin, color)
    local edge = gold:Lerp(color,.29)
    for _,s in sides do
        -- The luminous face is 7.58 studs in front of the crown pivot.
        local root = part(fx.group,"Solar corona",F(origin+V(s*261.6,77,0))*R(0,s*pi/2,0),edge)
        root.Shape, root.Size = Enum.PartType.Block, V(1,1,1)
        local lens = Instance.new("SpecialMesh")
        lens.MeshType, lens.Scale, lens.Parent = Enum.MeshType.Sphere, V(42,42,3), root
        fx.pulse(lens,.28,0,{Scale=V(77,77,5)},true)
        fx.pulse(root,.28,0,{Transparency=.72},true)
        for i=-4,4 do
            local a = pi/2+i*pi/7
            local accent = i%2==0
            local start = pin(root,F(polar(a,29)))
            local tip = pin(root,F(polar(a,42)))
            local flare = ribbon(start,tip,pearl,edge,.25)
            local delay = .028*math.abs(i)
            fx.pulse(flare,.26,delay,{Width0=accent and 5.5 or 3.1, Width1=.085},true)
            fx.pulse(tip,.44,delay,{Position=polar(a,accent and 93 or 75)},false)
        end
    end
end

-- Light chamber centers from the actual hanging silk lamps, ordered along
-- the curve of the grove. The other shore is the same path turned 180 degrees.
local lamps = {
    {V(89.40,40.45,-280.60),10}, {V(159.34,40.72,-245.54),12},
    {V(172.43,49.20,-225.48),10}, {V(217.15,99.31,-212.30),11},
    {V(274,52,-61),20}, {V(274,52,61),20},
    {V(185.48,46.20,204.53),9}, {V(178.46,38.76,224.27),11},
    {V(125.86,38.52,268.55),9},
}
local function kasumi(fx, origin, color)
    local amber = rgb(255,197,103):Lerp(color,.24)
    for _,s in sides do
        for i,row in lamps do
            local delay = (i-1)*.075
            local d = row[2]
            local p = part(fx.group,"Silk afterglow",F(origin+row[1]*s),amber)
            p.Size = V(1,1,1)*d*.42
            fx.pulse(p,.245,delay,{Size=V(1,1,1)*d,Transparency=.49},true)
            if d==20 then
                -- The four paper chambers catch a cross-shaped glint on the wave.
                p.CFrame = p.CFrame*R(0,s*pi/2,0)
                local center = pin(p,F(0,0,-6.75))
                for k=0,3 do
                    local extent = if k%2==0 then 16.4 else 12.5
                    local tip = pin(p,F(polar(k*pi/2,extent)+V(0,0,-6.75)))
                    local flash = ribbon(center,tip,pearl,amber,.12)
                    fx.pulse(flash,.205,delay+.042,{Width0=2.52,Width1=.04},true)
                end
                local light = Instance.new("PointLight")
                light.Range, light.Brightness, light.Shadows = 22, 0, false
                light.Color, light.Parent = amber, p
                fx.pulse(light,.245,delay,{Brightness=1.25},true)
            end
        end
    end
end

local function orrery(fx, origin, color)
    for _,s in sides do
        local root = part(fx.group,"Tidal echoes",F(origin+V(s*302,89,0))*R(0,s*pi/2,0))
        for i=0,1 do
            local radius = if i==0 then 86 else 72
            local width = if i==0 then 2.23 else 1.25
            local delay = .16*i
            orbit(root,0,44,44,ice:Lerp(color,.22),if i==0 then violet else pearl,function(line,point,a)
                fx.pulse(point,.59,delay,{Position=polar(a,radius)},false)
                fx.pulse(line,.59,delay,{CurveSize0=radius*handle,CurveSize1=radius*handle},false)
                fx.pulse(line,.30,delay,{Width0=width,Width1=width},true)
            end)
        end
    end
end

local landmark = {sunfall,kasumi,orrery}
local lifespan = {.72,1.16,.82}
function FX.pickup(scene, origin, id, color, quiet)
    if quiet or not scene or not scene.Parent or not origin or not landmark[id] then return end
    if victories[scene] then return end
    local fx = lifetime(pickups,scene,"Landmark response",lifespan[id])
    landmark[id](fx,origin,color or pearl)
    return fx.stop
end

local function ease(x)
    x = math.clamp(x,0,1)
    return x*x*(3-2*x)
end

local function rays(fx, root, reveal)
    -- An arched fillet catches the first light. A tapered fan opens from it.
    for _,s in sides do
        local p = pin(root, F(3.55*s,0,0)*R(0,0,pi/2))
        local q = pin(root, F(0,3.55,0)*R(0,0,s==1 and pi or 0))
        local arc = ribbon(p,q,gold,pearl,.17,14)
        arc.CurveSize0, arc.CurveSize1 = 3.55*handle, 3.55*handle
        reveal(arc,.089,.052,.045)
    end
    for i=-5,5 do
        local a = pi/2+i*pi/10
        local delay = math.abs(i)*.037
        local wide = i%2==0
        local outer = if i==0 then 6.65 elseif wide then 5.96 else 4.92
        local p = pin(root,F(polar(a,3.63)))
        local q = pin(root,F(polar(a,3.66)))
        local ray = ribbon(p,q,pearl,gold,.13)
        reveal(ray,wide and .44 or .21,.012,delay)
        fx.pulse(q,.45,delay,{Position=polar(a,outer)},false)
    end
    return function(t)
        return R(0,0,.065*sin(2.1*t-.32))
    end
end

-- Petals use the built-in sphere mesh, flattened and folded towards the lens.
-- No decal, particle texture, uploaded mesh or billboard is required.
local function blossom(fx, root, reveal)
    local petals = {}
    local function petal(where, size, tint, delay, float)
        local p = part(fx.group,"Peach silk",root.CFrame*where,tint)
        p.Shape = Enum.PartType.Block
        p.Size = V(1,1,1)
        local form = Instance.new("SpecialMesh")
        form.MeshType, form.Scale, form.Parent = Enum.MeshType.Sphere, size, p
        table.insert(petals,{part=p,pose=where,delay=delay,float=float})
    end
    for _,s in sides do
        local a, b = V(1.22*s,-2.05,0), V(3.55*s,2.39,0)
        local p = pin(root,F(a)*R(0,0,if s==1 then 0 else pi))
        local q = pin(root,F(b)*R(0,0,pi/2+.61*s))
        local stem = ribbon(p,q,gold,pink,.15,16)
        stem.CurveSize0, stem.CurveSize1 = 3.16, 1.78
        reveal(stem,.11,.044,.03)
        local c, d = a+V(3.16*s,0,0), b+V(1.78*sin(.61)*s,-1.78*cos(.61),0)
        for j=1,3 do
            local t = .15+j*.203
            local u = 1-t
            local at = a*u^3 + c*(3*u*u*t) + d*(3*u*t*t) + b*t^3
            local turn = s*(j==2 and .69 or -.87)
            local leaf = F(at)*R(.12,.15*s,turn)*F(0,.31,0)
            petal(leaf,V(.27,.82,.11),if j==2 then pink else rose,.05*j)
        end
        for j=0,4 do
            local a0 = j*2*pi/5+.21*s
            local leaf = F(b)*R(0,0,a0)*F(0,.425,0)*R(.21,.14*s,0)
            petal(leaf,V(.515,.855,.135),if j%2==1 then pink else rgb(255,133,171),.195+j*.033)
        end
        petal(F(b)*F(0,0,-.12),V(.36,.36,.28),pearl,.26)
        for j=1,2 do
            local position = F(s*(3.42+.48*j),2.75+.47*j,0)
            petal(position,V(.245,.52,.075),if j==1 then rose else pink,.29+j*.16,s*j)
        end
    end
    return function(t,base,fade)
        for _,p in petals do
            local age = math.max(0,t-p.delay)
            local open = ease(age/.36)
            local pose = p.pose
            if p.float then
                local j = p.float
                pose = pose*F(.64*sin(3*age+j),age*.72+.17*cos(4*age+j),0)*R(3*age,j,age*1.72+j)
            end
            p.part.CFrame = base*F(0,.52*(open-1),0)*pose
            p.part.Transparency = 1-.89*open*fade
        end
        return F()
    end
end

local function planets(fx, root, reveal)
    local stars = {}
    -- Lift both tilted paths so the lower four-pointed stars clear the floor.
    local center = F(0,1.07,0)
    local rx, ry = 5.15, 2.1
    for i,s in sides do
        local tilt = s*.4
        local tint = if s<0 then gold else ice
        local edge = if s<0 then pearl else violet
        orbit(root,tilt,rx,ry,tint,edge,function(line)
            reveal(line,.074,.074,.085*i)
        end)
        local star = part(fx.group,"Guiding star",root.CFrame,tint)
        star.Size = V(.34,.34,.34)
        local middle = pin(star,F())
        for k=0,3 do
            local radius = if k%2==0 then .51 else .87
            local tip = pin(star,F(polar(k*pi/2,radius)))
            reveal(ribbon(middle,tip,pearl,tint,.05),.171,.008,.11*i)
        end
        stars[i] = {part=star,tilt=R(0,0,tilt),sign=s}
    end
    return function(t,base,fade)
        local open = ease(t/.38)
        for _,star in stars do
            local a = t*1.39+star.sign*pi*.5
            local track = star.tilt*F(rx*cos(a),ry*sin(a),0)
            star.part.CFrame = base*center*track*R(0,0,-.36*star.sign+.39*t)
            star.part.Transparency = 1-.98*open*fade
        end
        return center
    end
end

local laurels = {rays,blossom,planets}
function FX.victory(scene, origin, id, win, quiet)
    if quiet or not scene or not scene.Parent or not origin or not laurels[id] then return end
    if not win or not win.pos or type(win.yaw)~="number" then return end
    if pickups[scene] then pickups[scene]() end
    local fx = lifetime(victories,scene,"Victory wreath",2.60)
    local center = F(origin+win.pos+V(0,2.76,0))
    local yaw = win.yaw
    local root = part(fx.group,"Laurel axis",center)
    local lines = {}
    local function reveal(line, w0, w1, delay)
        table.insert(lines,{line=line,w0=w0,w1=w1,delay=delay,last=0})
    end
    local update = laurels[id](fx,root,reveal)
    local opened = false
    fx.track(function(t)
        -- Match the finale's front arc and three-stud lateral dolly. Positive
        -- local Z is behind the winner. This module never reads or writes a camera.
        local u = t/2.65
        local angle = yaw+.62-.98*u+math.atan(3/(13-3*u))
        local base = center*R(0,angle,0)*F(0,0,3.45)
        local fade = 1-ease((t-2.12)/.435)
        root.CFrame = base*update(t,base,fade)
        if not opened or t>2.12 then
            opened = t>=.58
            for _,entry in lines do
                local amount = ease((t-entry.delay)/.33)*fade
                if amount~=entry.last then
                    entry.last = amount
                    entry.line.Width0, entry.line.Width1 = entry.w0*amount, entry.w1*amount
                end
            end
        end
    end)
    return fx.stop
end

return FX
