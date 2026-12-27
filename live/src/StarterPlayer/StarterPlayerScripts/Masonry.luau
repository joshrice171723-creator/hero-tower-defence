-- One shared beveled drum. The stock walls remain in place on low-memory clients.
local AssetService=game:GetService("AssetService")
local profiles=require(script.Parent:WaitForChild("TowerProfiles"))
local V,rgb=Vector3.new,Color3.fromRGB
local Masonry={}
local prototype,source
local waiting={}
local loading=false

local function make()
    local data=require(script.Parent.MasonryData)
    local mesh=assert(AssetService:CreateEditableMesh(),"Mesh budget reached")
    source=mesh
    local vertices,colors,normals={},{},{}
    local lo,hi=V(10,10,10),V(-10,-10,-10)
    for i,q in data[1] do
        local p=V(q[1],q[2],q[3])
        lo=lo:Min(p)
        hi=hi:Max(p)
        vertices[i]=p
    end
    local center=(lo+hi)*.5
    local ids={}
    for i,p in vertices do ids[i]=mesh:AddVertex(p-center) end
    for i,f in data[2] do
        local a,b,c,shade=f[1],f[2],f[3],f[4]
        local tri=mesh:AddTriangle(ids[a],ids[b],ids[c])
        if not colors[shade] then
            local col=mesh:AddColor(rgb(shade,shade+1,shade+5),1)
            colors[shade]={col,col,col}
        end
        mesh:SetFaceColors(tri,colors[shade])
        local n=(vertices[b]-vertices[a]):Cross(vertices[c]-vertices[a]).Unit
        local key=math.round(n.X*500)*2048^2+math.round(n.Y*500)*2048+math.round(n.Z*500)
        if not normals[key] then
            local id=mesh:AddNormal(n)
            normals[key]={id,id,id}
        end
        mesh:SetFaceNormals(tri,normals[key])
        if i%400==0 then task.wait() end
    end
    mesh:RemoveUnused()
    local p=AssetService:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
    p.Name="Granite courses"
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    return p
end

local function mount(m,d)
    if not m.Parent or not prototype then return end
    local kind,rank,h=d[1],d[2],d[3]
    local fort=kind=="bolt" or kind=="flare"
    local heavy=kind=="ice" or kind=="furnace" or kind=="gore"
    local radius=fort and (rank==5 and 3.18 or 2.6) or heavy and 3.1 or kind=="lantern" and 1.95 or kind=="citadel" and 2.47 or 2.53
    local bottom=fort and 1.20 or .81
    local top=fort and h-.89 or h-.4
    local p=prototype:Clone()
    p.Color=kind=="bolt" and rgb(209,216,227) or kind=="flare" and rgb(186,75,54) or kind=="ice" and rgb(77,136,196) or kind=="gore" and rgb(114,63,79) or (kind=="citadel" or kind=="sling" or kind=="ruin") and rgb(92,97,122) or rgb(100,63,184)
    p.Size=V(radius*2.10,top-bottom,radius*2.10)
    p.CFrame=m:GetPivot()*CFrame.new(0,(bottom+top)*.5,0)
    p.Parent=m
end
function Masonry.attach(m,code)
    local d=profiles[code]
    if not d or d[2]==1 and (d[1]=="bolt" or d[1]=="flare") or d[3]<2 then return end
    if prototype then mount(m,d); return end
    if prototype==false then return end
    waiting[m]=d
    if loading then return end
    loading=true
    task.defer(function()
        local ok,result=pcall(make)
        prototype=ok and result or false
        if not ok then
            if source then source:Destroy(); source=nil end
            warn("Frostbound using plain masonry",result)
        end
        for model,details in waiting do mount(model,details) end
        table.clear(waiting)
    end)
end
return Masonry
