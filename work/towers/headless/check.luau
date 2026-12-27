local Engine=require("./Engine")
local L=require("./Layout")
local T=require("./TerrainData")
local Path=require("./Path")
local candidates=require("./Positions")
local BuildSites=require("./BuildSites")
local Catalog=require("./Catalog")
math.randomseed(3141592)
local E=Engine.new({{player=true,code="Hmkg",t=1}},"Regular")
local towers,seen,byTeam={}, {}, {0,0}
local lit,off = 0,0
local minD=math.huge
for _,r in candidates do
    local code,team,x,y=table.unpack(r)
    local row=L.sites[x][y]
    assert(row and row[1]==code and row[2]==team)
    assert(L.zone(x,y)==0)
    local target
    for _,v in E.units do
        if v.x==x and v.y==y then
            assert(not target and v.code==code and v.t==team and v.alive and v.building and v.noLane)
            assert(not seen[v.uid])
            target=v
            seen[v.uid]=true
        end
    end
    assert(target and (target.range>0 or code=='h00M'),code)
    if T.walkable(x,y) then lit+=1 else off+=1 print("Outside walkable",code,x,y) end
    local msg=BuildSites.blocked({x=x,y=y},x,y,E.units)
    assert(msg~=nil)
    for _,other in E.units do
        if other~=target and other.building then
            local gap=math.sqrt((x-other.x)^2+(y-other.y)^2)
            minD=math.min(minD,gap)
            assert(gap>=128)
        end
    end
    table.insert(towers,target)
    byTeam[team]+=1
end
assert(byTeam[1]==22 and byTeam[2]==22)
print("MATCH",#towers,"server towers, site rows, builder masks. Min spacing:",minD,"walkable",lit,"off",off)
local n=0
for team=1,2 do
    for _,suff in {"_Inside","","_Outside"} do
        local x,y=L.center(L.regions[team==1 and "Region_000" or "Region_001"])
        x,y=Path.closest(x,y)
        for i=1,5 do
            local t=team==1 and (5-i) or i
            local a,b
            if i==5 then
                local home=L.hearts[3-team]
                a,b=home.x,home.y
            else
                local s=(t==2 or t==3) and suff or ""
                a,b=L.center(L.regions["Waypoint"..t..s])
            end
            local route=Path.find(x,y,a,b)
            assert(route,string.format("no path %d %s %d : %.0f,%.0f -> %.0f,%.0f", team,suff,i,x,y,a,b))
            for _,node in route do
                assert(Path.clear(x,y,node.x,node.y))
                x,y=node.x,node.y
            end
            n+=1
        end
    end
end
print("PASS",n,"waypoint sectors for 3 lanes in each direction")
local targets={}
for _,u in towers do
    local tx,ty=Path.closest(u.x+(u.t==1 and 425 or -425),u.y)
    if math.abs(tx-u.x)<250 then tx,ty=Path.closest(u.x-(u.t==1 and 425 or -425),u.y) end
    local target=E.spawn('n007',3-u.t,tx,ty)
    target.frozenUntil=E.time+20
    target.hp,target.maxHp=1e6,1e6
    table.insert(targets,target)
end
for i=1,70 do E.step() end
local shots,hits=0,0
for _,v in towers do if v.code=='h00M' then continue end if v.strike and v.strike>0 then shots+=1 else print("rest",v.code,v.t,v.x,v.y,v.strike) end end
for _,v in targets do if v.hp<v.maxHp then hits+=1 end end
print("shots",shots,"hits",hits)
assert(shots==#towers-2 and hits>=10)

