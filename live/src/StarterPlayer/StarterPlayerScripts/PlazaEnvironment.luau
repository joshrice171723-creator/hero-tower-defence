-- One client build per Crossroads visit. The native court remains visible
-- until an entire replacement is ready, including all shared MeshParts.
local Art = require(script.Parent:WaitForChild("WinterArt"))
local Static = require(script.Parent:WaitForChild("StaticArt"))
local buildGarden = require(script.Parent:WaitForChild("PlazaGarden"))
local buildPeaks = require(script.Parent:WaitForChild("PlazaPeaks"))
local buildLight = require(script.Parent:WaitForChild("PlazaLight"))
local assets = game:GetService("AssetService")
local lighting = game:GetService("Lighting")
local V, F = Vector3.new, CFrame.new
local white = Color3.fromRGB(255,255,255)
local Plaza = {}
local active
-- Local relief washes. Colour and material remain the permanent base.
-- The image reservation is independent of the nine geometry templates.
local function stripWash(scene)
    local w=scene.wash
    if not w then return end
    scene.wash=nil
    for _,t in w.faces do t:Destroy() end
    for _,im in w.images do im:Destroy() end
    w.budget.release(w)
end

-- Tileable value noise. Lattice samples wrap at each octave, including
-- the lips of the joints. Height is suggested by paired light and dark cuts.
local function washMap(scene,w,kind,n)
    local floor,abs,min,max,clamp=math.floor,math.abs,math.min,math.max,math.clamp
    local function pick(x,y)
        return math.noise(x*.917+.61,y*.587+.14,.43)
    end
    local function noise(u,v,k)
        local x,y=u*k,v*k
        local a,b=floor(x),floor(y)
        local p,q=x-a,y-b
        p,q=p*p*(3-2*p),q*q*(3-2*q)
        local c,d=(a+1)%k,(b+1)%k
        a,b=a%k,b%k
        return (1-q)*((1-p)*pick(a,b)+p*pick(c,b))+q*((1-p)*pick(a,d)+p*pick(c,d))
    end
    local bytes=buffer.create(n*n*4)
    local dark=38+43*256+63*65536
    local light=255+239*256+199*65536
    local ice=107+145*256+190*65536
    local finish=os.clock()+.002
    for y=0,n-1 do
        local v=(y+.5)/n
        for x=0,n-1 do
            local u=(x+.5)/n
            local cloud=noise(u,v,4)
            local wear=noise(u,v,17)
            local grit=noise(u,v,71)
            local tooth=grit*.011+wear*.018
            local pigment,opacity
            if kind=="jamb" then
                -- Soft contact where the projecting jambs and header overhang the reveal.
                -- Keep the glazing and all the trim itself untouched.
                local lip=math.exp(-min(u,1-u)*17)
                local lintel=math.exp(-v*25)
                pigment=16+15*256+34*65536
                opacity=137*lip+109*lintel+24*math.exp(-(1-v)*34)
            elseif kind=="sole" then
                -- Paired boot contacts in top-face studs. The narrow waist separates
                -- the heel from the forefoot. Keep an open strip between the boots.
                local z=(v-.5)*8
                local x=abs((u-.5)*10.84)-1.03-.086*z
                local function stepEdge(dist,feather)
                    local t=clamp(.5-dist/feather,0,1)
                    return t*t*(3-2*t)
                end
                local function cut(dx,dz,w,h)
                    local a,b=abs(dx)-w,abs(dz)-h
                    return max(a,b,(a+b+.19)*.707)
                end
                local heel=cut(x,z+.58,.49,.36)
                local toe=cut(x,z-.42,.58,.64)
                local d=min(heel,toe)
                local core=stepEdge(d,.47)
                local edge=stepEdge(d-.14,.92)*stepEdge(.21-abs((u-.5)*10.84),.37)
                pigment=5+8*256+19*65536
                opacity=105*core+61*edge
            elseif kind=="timber" then
                -- Quarter-sawn oak bends around two knots in the long soffits.
                local dx=(u-.32+.5)%1-.5
                local dz=(v-.39+.5)%1-.5
                local curl=math.exp(-112*(dx*dx+dz*dz))
                local ring=math.sqrt(dx*dx+1.8*dz*dz)
                local strand=u*29+cloud*1.82+noise(u*3,v,5)*.95+grit*.22+curl*1.6
                local grain=math.sin(6.28318*strand)
                local edge=min(u*6%1,1-u*6%1)
                local k=pick(floor(u*6),1)*73+grain*33+grit*34+wear*28
                    +curl*(math.sin(ring*205)*81-64)
                if edge<.046 then k=-126 elseif edge<.078 then k=74 end
                pigment=if k>0 then 246+188*256+119*65536 else 33+15*256+22*65536
                opacity=abs(k)
            elseif kind=="rime" then
                -- Two scales of wind scour with a narrow sunward lip.
                -- Whole turns keep both sides of the roof tile continuous.
                local drift=noise(u+.052*wear,2*v+.14*cloud,8)
                local arc=math.sin(6.28318530718*(u+v+cloud*.39))
                local edge=(v*4+arc*.23+cloud*.86+drift*.16+tooth)%1
                local ridge=max(0,1-abs(edge-.53)*10)
                local hollow=max(0,1-abs(edge-.38)*5)
                local dust=max(0,grit-.21)*(1+wear)
                local k=154*cloud+125*drift+57*wear+51*grit+106*ridge-119*hollow+94*dust
                pigment=if k>0 then 16777215 elseif hollow>.38 then 71+106*256+162*65536 else ice
                opacity=abs(k)+11
            elseif kind=="inlay" then
                -- Broad marble tiles with a diagonally keyed brass setting.
                local a,b=u*4%1,v*4%1
                local dx,dz=min(a,1-a),min(b,1-b)
                local corner=dx+dz
                local edge=min(dx,dz)+tooth*.45
                local vein=abs(noise(u+.12*wear,v+.18*cloud,7)+.12*grit)
                if corner<.135 then
                    pigment=if corner<.082 then 205+147*256+63*65536 else dark
                    opacity=if corner<.082 then 200 else 159
                elseif edge<.016 then pigment,opacity=dark,164
                elseif edge<.035 then pigment,opacity=light,96
                else
                    local k=pick(floor(u*4),floor(v*4))*76+cloud*58+wear*37+grit*28
                    pigment=if k>0 then light else dark
                    opacity=abs(k)+max(0,1-vein*23)*41
                end
            else
                -- Fit three to five blocks per course. Keep mortar widths
                -- consistent in studs and break the arris at mineral pockets.
                local b=v*7+tooth+wear*.034
                local row=floor(b)%7
                local count=if row==2 or row==5 then 3 elseif row==1 or row==4 then 5 else 4
                local a=u*count+row%2*.5+pick(row,8)*.37+tooth*.68
                local x0,y0=a%1,b%1
                local dx,dy=min(x0,1-x0)*(8/count),min(y0,1-y0)
                local chip=max(0,-grit-.09)*max(0,1-(dx+dy)*3)
                local joint=min(dx,dy)+min(0,grit)*.041-chip*.24
                local block=pick(floor(a)%count,row)
                local mottling=block*106+cloud*67+wear*58+grit*37
                local top=(if dx<dy then x0<.5 else y0<.5)
                if joint<.032 then
                    pigment,opacity=dark,179+31*wear+43*chip
                elseif joint<.106+tooth then
                    pigment=if top then light else dark
                    opacity=(if top then 141 else 127)*(1-(joint-.032)*9)
                else
                    local vein=max(0,1-abs(wear+.28*cloud+.082*grit)*36)
                    pigment=if mottling>0 then light else dark
                    opacity=abs(mottling)+max(0,.21-joint)*142+vein*28
                end
            end
            buffer.writeu32(bytes,(y*n+x)*4,pigment+floor(clamp(opacity,0,224))*16777216)
        end
        if os.clock()>finish then
            task.wait()
            if scene.wash~=w then return end
            finish=os.clock()+.002
        end
    end
    local size=Vector2.new(n,n)
    local image=assert(assets:CreateEditableImage({Size=size}))
    table.insert(w.images,image)
    image:WritePixelsBuffer(Vector2.new(0,0),size,bytes)
    return Content.fromObject(image)
end

local function finishStone(scene)
    if active~=scene then return end
    local budget=require(script.Parent.VisualBudget)
    if active~=scene then return end
    local touch=game:GetService("UserInputService").TouchEnabled
    local cam=workspace.CurrentCamera
    local small=touch and (not cam or math.min(cam.ViewportSize.X,cam.ViewportSize.Y)<600)
    local n=if small then 96 elseif touch then 128 else 192
    local w={images={},faces={},budget=budget}
    local bytes=n*n*4*(if small then 2 else 3)+(if touch then 0 else 128*128*4)+64*64*4+32*32*4
    -- Let the initial actor load finish first. Never retry after reclaim.
    for attempt=1,8 do
        if budget.canReserve(bytes) then break end
        task.wait(.35)
        if active~=scene then return end
    end
    if not budget.tryReserve(w,bytes,function() stripWash(scene) end) then return end
    scene.wash=w
    local maps={}
    for _,key in (if small then {"inlay","masonry"} else {"inlay","masonry","rime"}) do
        maps[key]=washMap(scene,w,key,n)
        if scene.wash~=w then return end
    end
    if not touch then
        maps.timber=washMap(scene,w,"timber",128)
        if scene.wash~=w then return end
    end
    local function stain(p,side,kind,u,v)
        if #w.faces>=512 then return end
        local t=Instance.new("Texture")
        table.insert(w.faces,t)
        t.Name="Plaza "..kind
        t.Face=side
        t.StudsPerTileU,t.StudsPerTileV=u,v
        local q=p.CFrame.Position
        t.OffsetStudsU=(.63*q.X+.47*q.Z)%u
        t.OffsetStudsV=if kind=="masonry" then (q.Y+p.Size.Y*.5)%v else (.51*q.X-.32*q.Z)%v
        t.ColorMapContent=maps[kind]
        t.Parent=p
    end
    local face=Enum.NormalId
    -- The same bonded stone as the window bays, including the exposed
    -- returns at both entrances. The keep is built from crossed bars, so
    -- only the two end faces of each bar form the visible octagon.
    local front={face.Back}
    local sides={face.Left,face.Right}
    local ends={face.Back,face.Front}
    local pier={face.Left,face.Right,face.Back}
    local mass={face.Left,face.Right,face.Back,face.Front}
    local stone={
        ["Stone flank"]=mass, ["Gate tower"]=mass, Buttress=pier,
        Belfry=pier, ["Splayed return"]=front, Apse=ends, Spandrel=front,
        ["Gable block"]=front, ["Flank pier"]=front, ["Battered foot"]=front,
        ["Ashlar pier"]=front, ["Fortress course"]=front,
    }
    -- Finish all wall faces before roof trim. A single shared image serves
    -- both wings. Reserve complete surface groups, never a partial wall.
    local trim={}
    local wallFaces=0
    local nextBatch=64
    for _,p in scene.root:GetChildren() do
        local name=p.Name
        local faces=stone[name]
        if name=="Keep foundation" and p.Size.Y>8 then faces=sides
        elseif name=="Keep return" and p.Size.Y>8 then faces=ends
        elseif name=="Alpine wedge" and p.Material==Enum.Material.Brick then
            -- Gable infill faces the plaza, long side walls are seen from both sides.
            faces=if p.Size.Z>40 then sides elseif p.CFrame.RightVector.Z>0 then {face.Right} else {face.Left}
        elseif name=="Springer" and p.Size.Z>10 then faces=pier
        elseif name=="Fortress course" and p.Size.Y<3 then faces=nil
        elseif name=="Terrace" or name=="Snow mantle" or name=="Vault shell" then
            table.insert(trim,p)
        end
        if faces and wallFaces+#faces<=448 then
            for _,side in faces do stain(p,side,"masonry",24,21) end
            wallFaces+=#faces
            if wallFaces>=nextBatch then
                task.wait()
                if scene.wash~=w then return end
                nextBatch=wallFaces+64
            end
        end
    end
    for _,p in trim do
        if p.Name=="Terrace" then stain(p,face.Top,"inlay",24,24)
        elseif p.Name=="Snow mantle" and maps.rime then stain(p,face.Top,"rime",21,38)
        elseif p.Name=="Vault shell" and maps.timber then stain(p,face.Bottom,"timber",12,31) end
    end
    -- Restrict contacts to centered lobby plinths. The 15.24-wide
    -- Legendary lip is behind the boots. A draft stand is never visited.
    local sole=washMap(scene,w,"sole",64)
    if scene.wash~=w or not sole then return end
    local jamb=washMap(scene,w,"jamb",32)
    if scene.wash~=w or not jamb then return end
    local count,reveals=0,0
    local function mark(host)
        if reveals<32 and (host.Name=="Pier reveal" or host.Name=="Lancet recess") then
            local t=Instance.new("Texture")
            table.insert(w.faces,t)
            t.Name="Plaza jamb"
            t.Face=face.Back
            t.StudsPerTileU,t.StudsPerTileV=host.Size.X,host.Size.Y
            t.OffsetStudsU,t.OffsetStudsV=0,0
            t.ColorMapContent=jamb
            t.Parent=host
            reveals+=1
            return
        end
        if count>=40 or host.Name~="Lip" then return end
        local size=host.Size
        if math.abs(size.X-10.84)>.01 or math.abs(size.Z-8)>.01 then return end
        local t=Instance.new("Texture")
        table.insert(w.faces,t)
        t.Name="Plaza sole"
        t.Face=face.Top
        t.StudsPerTileU,t.StudsPerTileV=size.X,size.Z
        t.OffsetStudsU,t.OffsetStudsV=0,0
        t.ColorMapContent=sole
        t.Parent=host
        count+=1
    end
    for _,p in scene.root:GetChildren() do
        if p.Name=="Gallery" then
            for _,child in p:GetChildren() do mark(child) end
        else mark(p) end
        if count>=40 and reveals>=32 then break end
    end
end


-- Only the lobby owns these overrides. Restore even on a rapid exit/re-entry.
local function release(scene)
    if active ~= scene then return end
    active = nil
    stripWash(scene)
    -- Accents live on the original gallery hosts, outside the disposable folder.
    -- Restore them on failed commit, immediate re-entry and normal teardown.
    if scene.undoLight then scene.undoLight() scene.undoLight=nil end
    for key, value in scene.saved do lighting[key] = value end
    if scene.stopVisitors then pcall(scene.stopVisitors) end
    -- A yielding mesh conversion still owns its input until it returns.
    if not scene.building then
        for _, pending in scene.resources do Static.clear(pending) end
    end
    scene.folder:Destroy()
end

local function build(scene, base)
    local env = {}
    local folder, library = scene.folder, {}
    local vertices, triangles, parts = 0, 0, 0
    local deadline = os.clock() + .002
    local function checkpoint()
        if os.clock() >= deadline then
            task.wait()
            deadline = os.clock() + .002
        end
        assert(active == scene and scene.root.Parent, "closed plaza")
    end
    local function attach(p, key, mat, shadow)
        parts += 1
        assert(parts <= 480, "plaza decoration limit")
        p.Name, p.Anchored, p.Locked = key, true, true
        p.CanCollide = false
        p.CanTouch, p.CanQuery = false, false
        if mat then p.Material = mat end
        p.CastShadow = if shadow == nil then p.Material ~= Enum.Material.Neon else shadow
        p.Parent = folder
        if parts % 16 == 0 then checkpoint() end
        return p
    end
    function env.part(key, cf, x, y, z, color, mat, kind, shadow)
        local p = Instance.new(if kind == "WedgePart" then "WedgePart" else "Part")
        if kind == "Cylinder" or kind == "Ball" then p.Shape = Enum.PartType[kind] end
        p.CFrame, p.Size, p.Color = cf, V(x,y,z), color
        return attach(p, key, mat or Enum.Material.Limestone, shadow)
    end
    function env.mesh(key, draw)
        assert(not library[key] and #scene.resources < 9, "invalid plaza template")
        checkpoint()
        local pending = {}
        table.insert(scene.resources, pending)
        local mesh = assert(assets:CreateEditableMesh(), "plaza mesh budget")
        pending.mesh = mesh
        local lo, hi = V(1e5,1e5,1e5), V(-1e5,-1e5,-1e5)
        local points, colors, palette, normals = {}, {}, {}, {}
        local uvs = {}
        local stoneFloor = key == "Cut flagstones" or key == "North star"
        local function vertex(q, c, n, uv)
            vertices += 1
            if vertices % 128 == 0 then checkpoint() end
            assert(vertices <= 9000, "plaza vertex limit")
            lo, hi = lo:Min(q), hi:Max(q)
            local id = mesh:AddVertex(q)
            points[id] = q
            palette[c] = palette[c] or mesh:AddColor(c, 1)
            colors[id] = palette[c]
            if n then normals[id] = mesh:AddNormal(n) end
            if stoneFloor then uv = Vector2.new(q.X/5,q.Z/5) end
            if uv then uvs[id] = mesh:AddUV(uv) end
            return id
        end
        local function face(a,b,c,flat)
            triangles += 1
            if triangles % 128 == 0 then checkpoint() end
            assert(triangles <= 13500, "plaza triangle limit")
            local id = mesh:AddTriangle(a,b,c)
            mesh:SetFaceColors(id, {colors[a],colors[b],colors[c]})
            if uvs[a] and uvs[b] and uvs[c] then
                mesh:SetFaceUVs(id, {uvs[a],uvs[b],uvs[c]})
            end
            if flat then
                local normal = (points[b]-points[a]):Cross(points[c]-points[a])
                if normal.Magnitude > 1e-8 then
                    local n = mesh:AddNormal(normal.Unit)
                    mesh:SetFaceNormals(id, {n,n,n})
                end
            elseif normals[a] and normals[b] and normals[c] then
                mesh:SetFaceNormals(id, {normals[a],normals[b],normals[c]})
            end
        end
        draw(vertex,face)
        local pivot = (lo+hi)*.5
        for id, point in points do mesh:SetPosition(id,point-pivot) end
        mesh:RemoveUnused()
        local p = Static.part(pending,true)
        checkpoint()
        library[key] = {template=p, size=hi-lo, pivot=pivot}
        return true
    end
    -- Retain the shared WinterArt mineral texture. Do not allocate another
    -- EditableImage. Stone still has authored vertex colour without the grain.
    local mineral, surfaces = nil, {}
    function env.put(key, cf, scale, tint, mat, shadow)
        local entry = library[key]
        local p
        if entry then
            p = entry.template:Clone()
            p.Size, p.CFrame = entry.size*scale, cf*F(entry.pivot*scale)
            p.Color, p.Material = tint or white, mat or Enum.Material.SmoothPlastic
        else
            p = assert(Art.put(folder,key,cf,scale,tint), "missing winter art: "..key)
        end
        if key == "Scree" and not mineral then
            pcall(function() mineral = p.TextureContent end)
        elseif key == "Cut flagstones" or key == "North star" or key == "Gallery carving" then
            table.insert(surfaces,p)
        end
        return attach(p,key,mat,shadow)
    end
    function env.lighting(settings,install)
        scene.settings,scene.installLight = settings,install
    end
    assert(buildGarden(env,base) ~= false, "garden unavailable")
    assert(buildPeaks(env,base) ~= false, "peaks unavailable")
    assert(buildLight(env,base) ~= false, "lamps unavailable")
    checkpoint()
    if mineral then
        for _,p in surfaces do pcall(function() p.TextureContent = mineral end) end
    end
    folder:SetAttribute("TemplateCount", #scene.resources)
    folder:SetAttribute("TemplateTriangles", triangles)
    folder:SetAttribute("TemplateVertices", vertices)
    folder:SetAttribute("DecorationCount", parts)
    for _, pending in scene.resources do
        pending.part:Destroy()
        pending.part = nil
    end
    -- Commit once, with no yielding or camera polling. Only a complete court
    -- may change the common sky or take ownership of the aisle light settings.
    if scene.installLight then
        scene.installLight(scene.root,base,lighting,scene.settings,function(undo)
            scene.undoLight=undo
        end)
    end
    for key, value in scene.settings do
        scene.saved[key] = lighting[key]
        lighting[key] = value
    end
    folder.Parent = scene.root
    scene.original:Destroy()
    -- The material pass is optional and cannot invalidate the native court.
    task.defer(function()
        if not pcall(finishStone,scene) then stripWash(scene) end
    end)
end

function Plaza.mount(parent, base, legacy)
    if active then release(active) end
    local scene = {root=parent, resources={}, settings={}, saved={},
        original=Instance.new("Folder"), folder=Instance.new("Folder")}
    scene.original.Name, scene.folder.Name = "Original court", "Alpine plaza"
    legacy(scene.original)
    scene.original.Parent = parent
    active = scene
    parent.Destroying:Once(function() release(scene) end)
    task.defer(function()
        if active ~= scene then return end
        scene.building = true
        local ok, reason = pcall(build,scene,base)
        scene.building = nil
        if ok and active == scene then
            -- Visitors are optional. Keep scenery live on a cosmetic failure.
            local ready,stop = pcall(function()
                local start = require(script.Parent.PlazaVisitors)
                if active == scene then return start(parent,base,scene.folder) end
            end)
            if ready then scene.stopVisitors = stop else warn("Plaza visitors unavailable",stop) end
        elseif not ok then
            if active == scene then
                if parent.Parent then warn("Retained original court",reason) end
                release(scene)
            else
                -- A mesh API could finish after the parent was destroyed.
                for _, pending in scene.resources do Static.clear(pending) end
            end
        end
    end)
end
return Plaza
