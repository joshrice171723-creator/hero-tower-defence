-- Client presentation only. One pool per client. Pass server-resolved world samples.
local Rift = {}
Rift.__index = Rift
local blue = Color3.fromRGB(54,198,255)
local ice = Color3.fromRGB(231,255,255)
local gold = Color3.fromRGB(255,176,64)
local function make(class,parent)
    local item = Instance.new(class)
    item.Parent = parent
    return item
end

local function part(model,color)
    local p = make("Part",model)
    p.Anchored = true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = false,false,false,false
    p.Shape = Enum.PartType.Ball
    p.Material = Enum.Material.Neon
    p.Color = color
    p.Transparency = 1
    return p
end

local function sheet(model,uri)
    local p = part(model,blue)
    p.Shape = Enum.PartType.Block
    local gui = make("SurfaceGui",p)
    gui.Face = Enum.NormalId.Top
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
    gui.CanvasSize = Vector2.new(128,128)
    local label = make("ImageLabel",gui)
    label.Size = UDim2.fromScale(1,1)
    label.Image = uri
    label.BackgroundTransparency = 1
    label.ImageRectSize = Vector2.new(128,128)
    return {part=p,label=label}
end

local function frame(s,index,fade)
    local label = s.label
    if index<0 or index>=16 then label.Visible=false return end
    label.ImageRectOffset = Vector2.new(index%4*128,math.floor(index/4)*128)
    label.ImageTransparency = fade
    label.Visible = true
end

local function slot(wake,seal)
    local model = Instance.new("Model")
    model.Name = "ArgentRift"
    local s = {model=model,core=part(model,ice),edge=part(model,blue),
        wake=sheet(model,wake),seal=sheet(model,seal),wisps={},sparks={}}
    for i=1,2 do
        local head = make("Attachment",s.core)
        local tail = make("Attachment",s.core)
        local beam = make("Beam",s.core)
        beam.Attachment0,beam.Attachment1 = head,tail
        beam.Width0,beam.Width1 = .14,.012
        beam.Segments = 10
        beam.FaceCamera = true
        beam.LightEmission = .8
        beam.Color = ColorSequence.new(ice,blue)
        beam.Transparency = NumberSequence.new(.14,.96)
        beam.Enabled = false
        s.wisps[i] = beam
    end
    local trail = make("Trail",s.core)
    trail.Attachment0,trail.Attachment1 = s.wisps[1].Attachment0,s.wisps[2].Attachment0
    trail.Lifetime = .105
    trail.Color = ColorSequence.new(blue,ice)
    trail.Transparency = NumberSequence.new(.42,1)
    trail.WidthScale = NumberSequence.new(1,0)
    trail.LightEmission = .7
    trail.Enabled = false
    s.trail = trail
    for i=1,7 do
        local spark = part(model,gold)
        spark.Size = Vector3.new(.095,.21,.095)
        s.sparks[i] = spark
    end
    return s
end

local function stopFlight(s)
    s.trail.Enabled = false
    s.trail:Clear()
    for _,beam in s.wisps do beam.Enabled=false end
    s.edge.Transparency,s.core.Transparency = 1,1
end

local function release(s)
    stopFlight(s)
    s.wake.label.Visible,s.seal.label.Visible = false,false
    for _,spark in s.sparks do spark.Transparency=1 end
    s.model.Parent=nil
    s.id,s.hit=nil,nil
end

function Rift.new(parent,wake,seal)
    assert(parent and wake:match("^rbxassetid://[1-9]%d*$") and seal:match("^rbxassetid://[1-9]%d*$"))
    local self=setmetatable({pool={},serial=0,parent=parent},Rift)
    for i=1,4 do
        local s=slot(wake,seal)
        release(s)
        self.pool[i]=s
    end
    return self
end

local function find(self,id)
    if not id then return end
    for _,s in self.pool do if s.id==id then return s end end
end

local function orb(s,cf,d,fade)
    s.core.CFrame,s.edge.CFrame=cf,cf
    s.edge.Size=Vector3.new(d,d,d)
    s.core.Size=s.edge.Size*.51
    s.core.Transparency=fade
    s.edge.Transparency=.52+.48*fade
end

local function fly(s)
    local size=if s.low then .83 else 1.26
    local scale=if s.flying then 1 else .2+.8*math.min(1,s.age/.25)
    orb(s,s.pose,size*scale,0)
    if s.low then return end
    for i,b in s.wisps do
        local side=if i==1 then 1 else -1
        local bend=math.sin(s.age*22)*side
        b.Attachment0.Position=Vector3.new(0,.28*side,0)
        b.Attachment1.Position=Vector3.new(bend*.7,.45*side+bend*.3,if s.flying then 3.1 else .7)
        b.CurveSize0=side*(if s.flying then 1.4 else 1)
        b.CurveSize1=bend
        b.Enabled=true
    end
    s.trail.Enabled=s.flying
end

function Rift:cast(pose,reduced)
    for _,s in self.pool do
        if s.id then continue end
        self.serial+=1
        s.id,s.low,s.pose,s.age,s.flying=self.serial,reduced==true,pose,0,false
        fly(s)
        s.model.Parent=self.parent
        return s.id
    end
end

function Rift:sample(id,pose,inFlight)
    local s=find(self,id)
    if not s or s.hit then return false end
    s.pose,s.flying=pose,s.flying or inFlight==true
    return true
end

local function ground(s)
    local t=s.age
    frame(s.wake,math.floor(t*20),if s.low then .44 else 0)
    frame(s.seal,math.floor((t-.1)*12),if s.low then .38 else 0)
    local duration=if s.low then .18 else .1
    if t<duration then
        local k=t/duration
        orb(s,s.hit*CFrame.new(0,.22,0),math.max(.12,(1-k)*(if s.low then .74 else 1.55)),k)
        if s.low then s.core.Transparency=1 end
    else
        s.core.Transparency,s.edge.Transparency=1,1
    end
    if s.low then return end
    for i,p in s.sparks do
        local j=i-1
        local u=(t-j*.038)/.59
        if u<0 or u>=1 then
            p.Transparency=1
        else
            local r=u*(1.74+j*.26)
            p.CFrame=s.hit*CFrame.new(math.cos(2.4*j)*r,(1.37+.42*(j%4))*4*u*(1-u),math.sin(2.4*j)*r)
            p.Transparency=u*u
        end
    end
end

-- surface is a confirmed point and frame with local Y along the hit normal.
function Rift:impact(id,surface)
    local s=find(self,id)
    if not s or s.hit then return false end
    stopFlight(s)
    s.hit,s.age=surface,0
    local width=if s.low then 6.4 else 9.15
    s.wake.part.Size=Vector3.new(width,.05,width)
    s.seal.part.Size=Vector3.new(5,.05,5)
    s.wake.part.CFrame=surface*CFrame.new(0,.046,0)
    s.seal.part.CFrame=surface*CFrame.new(0,.022,0)
    ground(s)
    return true
end

function Rift:cancel(id)
    local s=find(self,id)
    if s then release(s) end
end

function Rift:step(dt)
    for _,s in self.pool do
        if not s.id then continue end
        s.age+=dt
        if s.age>=(if s.hit then 1.45 else 3) then release(s)
        elseif s.hit then ground(s)
        else fly(s) end
    end
end

function Rift:destroy()
    for _,s in self.pool do s.model:Destroy() end
    table.clear(self.pool)
end

return Rift
