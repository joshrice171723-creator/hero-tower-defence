-- Coplanar Vector3 subset. Coordinates are studs.
local Mock = {}
local Vector = {}
local function V(x,y,z)
    return setmetatable({X=x, Y=y, Z=z}, Vector)
end
function Vector:Dot(b)
    return self.X*b.X + self.Y*b.Y + self.Z*b.Z
end
function Vector:__index(k)
    if k=="Magnitude" then return math.sqrt(self:Dot(self)) end
    if k=="Unit" then return self*(1/self.Magnitude) end
    return Vector[k]
end
function Vector.__add(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function Vector.__sub(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function Vector.__mul(a,k) return V(a.X*k,a.Y*k,a.Z*k) end
function Vector.__unm(a) return a*(-1) end
Mock.V = V
function Mock.typeof(v)
    if getmetatable(v)==Vector then return "Vector3" end
    return typeof(v)
end

-- One spherical target and an optional infinite wall perpendicular to X.
-- Use the target's current position at each query. Ignore initial overlaps.
function Mock.scene()
    local scene = {casts=0, wall={}, target={}, targetRadius=2.35}
    function scene:Spherecast(origin,radius,delta,params)
        self.casts+=1
        local first,part=math.huge,nil
        if self.wallX and delta.X>0 and origin.X+radius<self.wallX then
            first=(self.wallX-origin.X-radius)/delta.X
            part=self.wall
        end
        local offset=origin-self.center
        local a=delta:Dot(delta)
        local b=offset:Dot(delta)
        local c=offset:Dot(offset)-(radius+self.targetRadius)^2
        local disc=b*b-a*c
        if c>0 and a>0 and disc>=-1e-9 and not table.find(params.FilterDescendantsInstances,self.target) then
            local t=(-b-math.sqrt(math.max(disc,0)))/a
            if t>=0 and t<first then first,part=t,self.target end
        end
        if first<=1+1e-9 then return {Instance=part, Distance=first*delta.Magnitude} end
    end
    return scene
end

function Mock.scheduler()
    local queue = {}
    local clock = {now=0}
    local signal = {}
    function signal:Connect(fn)
        assert(not self.fn)
        self.fn=fn
        return {Disconnect=function() self.fn=nil end}
    end
    local function enqueue(fn,...)
        table.insert(queue,{fn,...})
    end
    function clock.flush()
        while #queue>0 do
            local job=table.remove(queue,1)
            job[1](table.unpack(job,2))
        end
    end
    function clock.tick(ms)
        clock.now=ms/1000
        signal.fn()
        clock.flush()
    end
    clock.game={GetService=function(_,name)
        assert(name=="RunService")
        return {PostSimulation=signal}
    end}
    clock.task={defer=enqueue,spawn=enqueue}
    clock.os={clock=function() return clock.now end}
    return clock
end

function Mock.weapon(count)
    local parts={}
    for i=1,count do
        parts[i]={Name="DmgPoint",ClassName="Attachment",Parent=parts,WorldPosition=V(0,0,0),
            HasTag=function() return false end, GetAttribute=function() return nil end}
    end
    return {GetDescendants=function() return parts end}
end
return Mock
