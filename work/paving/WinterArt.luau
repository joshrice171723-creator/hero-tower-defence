local Surface=require(script.Parent:WaitForChild("FootSurface"))
-- Native Roblox art. Mesh data, materials and detailing are created locally once.
-- World.lua owns placement. No render object participates in movement or picking.
local Art={}
local Alpine=require(script.Parent:WaitForChild("Alpine"))
local Static=require(script.Parent:WaitForChild("StaticArt"))
local A=game:GetService("AssetService")
local V,CF,R,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local cos,sin,pi=math.cos,math.sin,math.pi
local white=C(255,255,255)
local library={}
local grain
local function texture()
    -- One wrapped vein pattern shared by carved stone and wind-scoured snow.
    local n=256
    local image=assert(A:CreateEditableImage({Size=Vector2.new(n,n)}))
    local bytes=buffer.create(n*n*4)
    local rnd=Random.new(923)
    for y=0,n-1 do
        for x=0,n-1 do
            local u,w=x/32,y/32
            local l=math.noise(u,w,.617)
            local m=math.noise(3*u,3*w,.36)
            local s=math.noise(7*u,7*w,.25)
            local edge=math.min(1,x/16,(255-x)/16,y/16,(255-y)/16)
            local seam=math.abs(math.sin((x+2*y)*math.pi/64+edge*(2*l+.49*m)))
            local vein=math.max(0,1-seam*10)
            local c=math.clamp(math.floor(237+edge*(39*l+19*m+11*s-32*vein)+rnd:NextInteger(-4,4)),168,255)
            buffer.writeu32(bytes,(y*n+x)*4,c*65793+4278190080)
        end
    end
    image:WritePixelsBuffer(Vector2.zero,Vector2.new(n,n),bytes)
    return Static.image(image)
end

-- One shared mesh per shape. Store vertex colors for soft light even on mobile.
local function make(key,draw,stone,surface,precise)
    local pending={}
    local mesh
    local record,triangle=Surface.capture(key)
    local useGrain=grain and (stone or key=="Rose relief" or key=="Moon slate" or key=="Granite curb"
        or key=="Scree" or key=="Snow silk" or key=="Settled snow")
    local ok,err=pcall(function()
        mesh=assert(A:CreateEditableMesh(),"Mesh memory is full")
        pending.mesh=mesh
        local palette,ids,uvs={},{},{}
        local lo,hi=V(999,999,999),V(-999,-999,-999)
        local up=mesh:AddNormal(V(0,1,0))
        local normals={}
        local function vertex(p,col,normal,uv)
            lo=lo:Min(p)
            hi=hi:Max(p)
            local id=mesh:AddVertex(p)
            if record then record(id,p) end
            local key=math.floor(col.R*63)*4096+math.floor(col.G*63)*64+math.floor(col.B*63)
            palette[key]=palette[key] or mesh:AddColor(col,1)
            ids[id]=palette[key]
            if normal then normals[id]=mesh:AddNormal(normal) end
            if uv then
                uvs[id]=mesh:AddUV(uv)
            elseif useGrain then
                local length=if surface then 16 elseif key=="Settled snow" then 9 else 5
                uvs[id]=mesh:AddUV(Vector2.new(p.X/length,p.Z/length))
            end
            return id
        end
        local function face(a,b,c,flat)
            local t=mesh:AddTriangle(a,b,c)
            if triangle then triangle(a,b,c) end
            mesh:SetFaceColors(t,{ids[a],ids[b],ids[c]})
            if stone then
                mesh:SetFaceNormals(t,{up,up,up})
            elseif flat then
                local v0=mesh:GetPosition(a)
                local normal=(mesh:GetPosition(b)-v0):Cross(mesh:GetPosition(c)-v0)
                if normal.Magnitude>0 then
                    local n=mesh:AddNormal(normal.Unit)
                    mesh:SetFaceNormals(t,{n,n,n})
                end
            elseif normals[a] then
                mesh:SetFaceNormals(t,{normals[a],normals[b],normals[c]})
            end
            if uvs[a] then mesh:SetFaceUVs(t,{uvs[a],uvs[b],uvs[c]}) end
        end
        local function loft(n,count,profile)
            local prev
            for j=1,count do
                local ring={}
                for i=1,n do
                    ring[i]=vertex(profile(j,2*pi*i/n,i))
                end
                if prev then
                    for i=1,n do
                        local k=i%n+1
                        face(prev[i],ring[i],ring[k])
                        face(prev[i],ring[k],prev[k])
                    end
                end
                prev=ring
            end
        end
        draw(loft,vertex,face)
        -- Mesh vertices are relative to the part pivot, not the first vertex.
        local center=(lo+hi)*.5
        for _,id in mesh:GetVertices() do
            mesh:SetPosition(id,mesh:GetPosition(id)-center)
        end
        -- Freeze topology after authoring to leave room for the rest of the scene.
        mesh:RemoveUnused()
        local p=Static.part(pending,precise)
        p.Name=key
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Color,p.Material=white,Enum.Material.SmoothPlastic
        p.CastShadow=not (stone or surface)
        if useGrain then
            pcall(function() p.TextureContent=grain.content end)
        end
        library[key]={p=p,mesh=pending.mesh,center=(lo+hi)*.5,size=hi-lo}
    end)
    if not ok then
        Static.clear(pending)
        warn("Winter art fallback",key,err)
    end
end

function Art.relief(key,draw,precise)
    make(key,Alpine[key] or draw,false,false,precise)
end

function Art.has(key) return library[key]~=nil end

-- The art pivot is independent of the centered bounds used by MeshPart.
function Art.bounds(key,frame,scale)
    local data=library[key]
    if not data then return end
    return frame*(data.center*scale),data.size*scale
end

function Art.put(parent,key,f,scale,tint)
    local data=library[key]
    if not data then return end
    local p=data.p:Clone()
    p.Size=data.size*scale
    p.CFrame=f*CF(data.center*scale)
    if tint then p.Color=tint end
    p.Parent=parent
    return p
end

-- Periodic Voronoi cobbles. The cell edges meet across mesh boundaries.
local function paving(_,vertex,face)
    local rng=Random.new(501)
    local function jitter() return rng:NextNumber(-.25,.25) end
    local sites={}
    local nx,nz=8,4
    for j=0,nz-1 do
        for i=0,nx-1 do
            table.insert(sites,Vector2.new(i+.25+.5*(j%2)+jitter(),j+.5+jitter()))
        end
    end
    local colors={C(172,155,147),C(159,150,152),C(163,148,143),C(166,157,154),C(151,148,155),C(178,161,149)}
    for _,a in sites do
        local poly={Vector2.new(-1,-1),Vector2.new(-1,1),Vector2.new(1,1),Vector2.new(1,-1)}
        for _,b in sites do
            local d=b-a
            d=Vector2.new((d.X+nx/2)%nx-nx/2,(d.Y+nz/2)%nz-nz/2)
            if d.Magnitude<.001 or d.Magnitude>2.7 then continue end
            local cut=d:Dot(d)*.5
            local nextPoly={}
            for k,u in poly do
                local v=poly[k%#poly+1]
                local x,y=d:Dot(u)-cut,d:Dot(v)-cut
                if x<=0 then table.insert(nextPoly,u) end
                if (x<=0)~=(y<=0) then table.insert(nextPoly,u:Lerp(v,x/(x-y))) end
            end
            poly=nextPoly
        end
        local rim,top={},{}
        local tint=colors[rng:NextInteger(1,#colors)]
        local center=vertex(V(a.X,.058,a.Y),tint:Lerp(white,.07))
        for k,u in poly do
            for _,b in {poly[(k-2)%#poly+1],poly[k%#poly+1]} do
                local q=u:Lerp(b,rng:NextNumber(.105,.19))
                local light=math.clamp(-.44*q.X-.76*q.Y,-.6,.6)
                local t=a+q*rng:NextNumber(.81,.91)
                local m=a+q*.978
                local shadow=tint:Lerp(C(72,68,83),.44-light*.37)
                table.insert(rim,vertex(V(m.X,0,m.Y),shadow))
                table.insert(top,vertex(V(t.X,.041,t.Y),tint:Lerp(white,math.max(0,light*.27))))
            end
        end
        for i=1,#rim do
            local j=i%#rim+1
            face(center,top[i],top[j])
            face(top[i],rim[i],rim[j])
            face(top[i],rim[j],top[j])
        end
    end
end

-- Inlaid rings sit just above stones and beneath all selectable objects.
-- One shared EditableMesh per Blender asset. Models use Y up and studs.
local packed = require(script.Parent:WaitForChild("WhitepineData"))
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits={}
for i=1,#alphabet do digits[string.byte(alphabet,i)]=i-1 end
local function decode(s)
    -- Each point takes twelve bytes. Each triangle takes six. No padding.
    local bytes=buffer.create(#s/4*3)
    local n=0
    for k=1,#s,4 do
        local a,b,c,d=string.byte(s,k,k+3)
        local value=((digits[a]*64+digits[b])*64+digits[c])*64+digits[d]
        buffer.writeu8(bytes,n,bit32.rshift(value,16))
        buffer.writeu8(bytes,n+1,bit32.band(bit32.rshift(value,8),255))
        buffer.writeu8(bytes,n+2,bit32.band(value,255))
        n+=3
    end
    return bytes
end
-- Static vertex finishes. Reuse the supplied normals and the existing color palette.
local firs={["Blue spruce"]=true,["Wind pine"]=true,["Layered fir"]=true,Holly=true,["Winter heath"]=true}
local powder=C(211,229,244)
local mist=C(170,199,217)
local shade=C(72,100,128)
local blueIce=C(108,189,223)
local function finish(name,base)
    if name=="Snow silk" then
        -- Preserve the exported relief shading and neutralize the cyan cast on crests.
        return base:Lerp(C(237,239,255),.24)
    end
    if name=="Powder bank" then return base:Lerp(C(229,240,249),.12) end
    if name=="Fir hollow" then return base:Lerp(C(67,85,133),.42) end
    if firs[name] then
        if base.G>base.R*1.25 and base.G>base.B*.85 then return base:Lerp(C(16,66,56),.25) end
        return base:Lerp(mist,.052)
    end
    if name=="Basalt" or name=="Rock shelf" then
        return base:Lerp(if base.R>.77 then powder else shade,.22)
    end
    if name=="Icefall" or name=="Frost bloom" then
        return base:Lerp(if base.R>.76 then powder else blueIce,.16)
    end
    return base
end

local function drawPacked(row,vertex,face)
    local count,b,src=row[2],row[3],decode(row[4])
    local ids=table.create(count)
    local r=buffer.readu16
    local n8=buffer.readi8
    local byte=buffer.readu8
    for i=1,count do
        local p=(i-1)*12
        local pos=V(b[1]+b[4]*r(src,p)/65535,b[2]+b[5]*r(src,p+2)/65535,b[3]+b[6]*r(src,p+4)/65535)
        if row[1]=="Snow silk" then
            -- Both 64-stud tile edges retain the supplied shared height.
            local swell=cos(pos.X*pi/64)^2*cos(pos.Z*pi/64)^2
            pos+=V(0,.016*swell,0)
        end
        local color=finish(row[1],C(byte(src,p+6),byte(src,p+7),byte(src,p+8)))
        if row[1]=="Snow silk" then
            -- Integer harmonics meet at opposite 64-stud edges. Leave the footprint mesh intact.
            local u,w=pos.X*math.pi/32,pos.Z*math.pi/32
            local ribbon=math.sin(3*u+w+.7*math.sin(3*w-u))
            local dip=math.max(0,ribbon)^3
            color=color:Lerp(C(129,172,224),dip*.32):Lerp(C(255,253,243),math.max(0,-ribbon)*.47)
        end
        local normal=V(n8(src,p+9),n8(src,p+10),n8(src,p+11))
        ids[i]=vertex(pos,color,if normal.Magnitude>0 then normal.Unit else V(0,1,0))
    end
    for p=count*12,buffer.len(src)-6,6 do
        local i=r(src,p)
        face(ids[i%32768+1],ids[r(src,p+2)+1],ids[r(src,p+4)+1],i>=32768)
    end
end

-- Build the secondary cobble template only if the primary stone is unavailable.
local triedPaving=false
-- Both plain panels use the same cuts and colors as the marked panels.
-- Build each mesh once. If the mesh budget is full, reuse marked stone.
local attemptedLane={}
function Art.lanePanel(parent,frame,scale,tint,moon)
    local key=if moon then "Moon flagstones" else "Sun flagstones"
    if not attemptedLane[key] then
        attemptedLane[key]=true
        make(key,function(loft,v,face) Alpine.flags(loft,v,face,moon,true) end,true)
    end
    return Art.put(parent,key,frame,scale,tint)
end

function Art.ensurePaving()
    if triedPaving then return end
    triedPaving=true
    make("Tumbled stone",paving,true)
end

function Art.init()
    local ok,res=pcall(texture)
    if ok then grain=res else warn("Winter grain unavailable",res) end
    make("Granite curb",Alpine.curb,false,false)
    make("Lake glass",Alpine.inlay,false,false)
    for _,row in ipairs(packed) do
        make(row[1],Alpine[row[1]] or function(_,vertex,face)
            drawPacked(row,vertex,face)
        end,false,row[1]=="Snow silk")
    end
end
return Art

