local Engine=require("./Engine")
local Layout=require("./Layout")
local Path=require("./Path")
local Terrain=require("./TerrainData")
local Catalog=require("./Catalog")
math.randomseed(10331)
local sim=Engine.new({},"Regular")
local runners={}
local function nextGoal(p)
    local t=p.team==1 and 5-p.leg or p.leg
    local suffix=(t==2 or t==3) and p.route or ""
    local x,y=Layout.center(Layout.regions["Waypoint"..t..suffix])
    p.gx,p.gy=x,y
    sim.move(p.unit,x,y)
end
for team=1,2 do
    for _,route in {"_Inside","","_Outside"} do
        local x,y=Layout.center(Layout.regions[team==1 and "Region_000" or "Region_001"])
        x,y=Path.closest(x,y)
        local p={unit=sim.spawn(Layout.waves[team][1],team,x,y),team=team,route=route,leg=1}
        p.unit.invulnUntil=999
        p.unit.noLane=true
        table.insert(runners,p)
        nextGoal(p)
    end
end
local arrived=0
for i=1,1800 do
    sim.step()
    for _,p in runners do
        local v=p.unit
        assert(v.alive and Terrain.walkable(v.x,v.y))
        if p.leg<5 and (v.x-p.gx)^2+(v.y-p.gy)^2 < 120^2 then
            p.leg+=1
            if p.leg==5 then arrived+=1 else nextGoal(p) end
        end
    end
    if arrived==6 then break end
end
for _,p in runners do print("Journey",p.team,p.route,p.leg,math.floor(p.unit.x),math.floor(p.unit.y)) end
print("Arrived",arrived,"in",sim.time)
assert(arrived==6)
