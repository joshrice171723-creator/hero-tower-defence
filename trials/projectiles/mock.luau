-- Only the operations exercised by this trial. All distances are studs.
local Vec = {}
local function V(x,y,z)
    return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},Vec)
end
function Vec.__add(a,b) return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function Vec.__sub(a,b) return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function Vec.__mul(a,b)
    if type(b)=="number" then return V(a.X*b,a.Y*b,a.Z*b) end
    return V(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
function Vec.__eq(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
function Vec:Lerp(b,t) return self+(b-self)*t end
function Vec.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return Vec[k]
end
local Vector3={new=V}
-- Position only. Local -Z translates along the look direction.
local Frame={}
local function F(a,b,z)
    local p=if type(a)=="table" then a else V(a,b,z)
    local look=if type(b)=="table" then (b-p).Unit else V(0,0,-1)
    return setmetatable({Position=p,LookVector=look},Frame)
end
function Frame.__mul(a,b) return F(a.Position-a.LookVector*b.Position.Z) end
local function stub() return {} end
local function noop() end
local function R() return F() end
local CFrame={new=F,lookAt=F,Angles=R}
local Color3={new=stub,fromRGB=stub}
local ColorSequence,NumberSequence,NumberSequenceKeypoint=Color3,Color3,Color3
local RaycastParams={new=stub}
local Enum={PartType={},Material={},BulkMoveMode={}}
local function signal()
    local s={}
    function s:Connect(callback)
        assert(not self.fire)
        self.fire=callback
        return {Disconnect=function() self.fire=nil end}
    end
    return s
end
local RS={Heartbeat=signal(),RenderStepped=signal(),IsClient=function() return false end}
local game={GetService=function(_,name) assert(name=="RunService") return RS end}
local workspace={CurrentCamera={CFrame=F(),WorldToViewportPoint=function() return nil,true end}}
function workspace:BulkMoveTo(parts,frames)
    for i,p in parts do p.CFrame=frames[i] end
end
local count={cloned=0,destroyed=0,folders=0}
local template={}
function template:Clone()
    count.cloned+=1
    return {Destroy=function(self)
        assert(self.Parent)
        self.Parent=nil
        count.destroyed+=1
    end}
end
local Instance={new=function(kind)
    if kind=="Folder" then count.folders+=1 end
    return {
        Destroy=function(self)
            assert(self.Parent)
            if kind=="Folder" then count.folders-=1 end
            self.Parent=nil
        end,
        IsDescendantOf=function(self) return self.Parent~=nil end,
    }
end}
local script={WaitForChild=function(_,name) return name end,
    TypeDefinitions="TypeDefinitions",SerialSimulation="SerialSimulation",GetAttribute=noop}
script.Parent=script
local modules={TypeDefinitions={},ObjectCache={},Motor6DCache={},FastCastVMs={}}
local function require(key) return assert(modules[key],key) end
local function warn(message) error(message) end
