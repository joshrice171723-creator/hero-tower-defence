-- Translation-only doubles. Fail if any shader tries to rotate the camera.
local vt = {}
local function vec(x, y, z)
    return setmetatable({X=x or 0, Y=y or 0, Z=z or 0}, vt)
end
function vt.__mul(a,b)
    if type(b) == "number" then return vec(a.X*b, a.Y*b, a.Z*b) end
    return vec(a.X*b.X, a.Y*b.Y, a.Z*b.Z)
end
function vt.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
local Vector3 = {new=vec}
local function typeof(v) return if getmetatable(v)==vt then "Vector3" else type(v) end
local ct = {}
local function pose(x,y,z)
    if type(x)=="table" then return pose(x.X,x.Y,x.Z) end
    assert((y or 0)==0 and (z or 0)==0)
    return setmetatable({X=x or 0,RightVector=vec(1,0,0)},ct)
end
function ct.__mul(a,b) return pose(a.X+b.X) end
local CFrame = {new=pose, Angles=function(x,y,z) assert(x==0 and y==0 and z==0) return pose() end}
local options = {CameraShake=true,GetAttribute=function(t,k) return t[k] end}
local script = {Parent=options}
local gui = {ReducedMotionEnabled=false}
local workspace = {CurrentCamera={CFrame=pose()}}
local game = {GetService=function(_,name) assert(name=="GuiService") return gui end}
-- Deterministic phase sequence for the upstream constructor. Keep Luau math.noise.
local seed = 0
local Random = {new=function()
    return {NextNumber=function(_,lo,hi)
        seed = (seed*16807)%2147483647
        return lo + (hi-lo)*seed/2147483647
    end}
end}
