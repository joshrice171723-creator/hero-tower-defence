-- A proposal uses map coordinates. The server always checks again on purchase.
local Layout=require("./Layout")
local Terrain=require("./TerrainData")
local Sites={reach=4*96,clearance=142}
function Sites.point(x,y)
    if type(x)~="number" or type(y)~="number" or not (math.abs(x)<6144 and math.abs(y)<6144) then return end
    return math.floor(x/32)*32+16, math.floor(y/32)*32+16
end
function Sites.blocked(worker,x,y,units)
    if (worker.x-x)^2+(worker.y-y)^2>Sites.reach^2 then return "Move the builder closer." end
    if not Terrain.walkable(x,y) or bit32.band(Terrain.flags(x,y),8)~=0 then
        return "No building on this tile. Choose open ground."
    end
    if Layout.zone(x,y)~=Layout.zone(worker.x,worker.y) or Layout.contains(Layout.regions.DuelArea,x,y) then
        return "Use ground on the builder's side of the gate."
    end
    for _,gate in Layout.gates do
        if Layout.contains(Layout.regions[gate[2]],x,y) or Layout.contains(Layout.regions[gate[3]],x,y) then
            return "Keep the portal clear."
        end
    end
    for _,v in units do
        if v.building and v.alive~=false and (v.x-x)^2+(v.y-y)^2<=Sites.clearance^2 then
            return "Too close to another structure."
        end
    end
end
return Sites
