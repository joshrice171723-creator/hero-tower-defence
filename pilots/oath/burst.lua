local jobs,parts={},0
local task={delay=function(t,fn) assert(t==.95) table.insert(jobs,fn) end}
local v={Magnitude=1,X=0}
v.Unit=v
function v:Cross()return self end
setmetatable(v,{__mul=function()return v end,__add=function()return v end})
local function value()return v end
local Vector3={xAxis=v,zAxis=v,new=value}
local CFrame={fromMatrix=value,Angles=value,new=value}
local attr={new=value,fromRGB=value}
local NumberSequence,NumberRange,Color3,ColorSequence,TweenInfo=attr,attr,attr,attr,attr
local Enum={ParticleFlipbookLayout={},ParticleFlipbookMode={},Material={}}
local game={GetService=function()return {Create=function()return {Play=value}end}end}
local Instance={new=function(kind)
 if kind=="Part" then parts+=1 end
 return {Emit=function(self,n)assert(n==1 and not self.Enabled)end,Destroy=value}
end}
local Rift=(function()
-- BODY
end)()
assert(not Rift.play("",v,v,false))
for i=1,6 do assert(Rift.play("rbxassetid://1",v,v,false)) end
assert(parts==24 and #jobs==6 and not Rift.play("rbxassetid://1",v,v,false))
for _,fn in jobs do fn() end
assert(Rift.play("rbxassetid://1",v,v,true) and parts==25)
assert(not Rift.trail(v,v).Enabled)
print("PASS six bursts, cap, expiry, reduced, trail")
