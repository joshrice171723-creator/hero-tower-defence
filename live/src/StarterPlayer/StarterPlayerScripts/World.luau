local Surface=require(script.Parent:WaitForChild("FootSurface"))
local Pilot=require(script.Parent:WaitForChild("Pilot"))
local Relief=require(script.Parent:WaitForChild("Relief"))
-- A client-side winter battlefield. Only coordinates and terrain indices come
-- from the source map. Blender scenery is cosmetic and has no hit surfaces.
local World = {}
local Art=require(script.Parent:WaitForChild("WinterArt"))
local Shared = game:GetService("ReplicatedStorage").Shared
local Terrain = require(Shared.TerrainData)
local Layout = require(Shared.Layout)
local Moon=require(script.Parent:WaitForChild("MoonBiome"))
local Data = require(script.Parent:WaitForChild("WorldData"))
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local pi = math.pi
local rng = Random.new(2017008)
local function rand(a,b) return rng:NextNumber(a,b) end
local ice, frost = rgb(130,224,240), rgb(225,241,250)
local dusk, basalt, ink = rgb(82,100,128), rgb(51,68,94), rgb(32,45,67)
local brass, gold, azure = rgb(204,132,38), rgb(255,198,52), rgb(188,131,255)
local sapphire, violet, sunlit = rgb(24,67,193), rgb(85,33,148), rgb(255,225,109)
local limestone, stone, snow = rgb(153,152,177), rgb(117,122,154), rgb(238,246,255)
local spruce, pineGreen = rgb(23,81,56), rgb(53,126,79)
local root, target
local chunks, gates = {}, {}
local chunkSize = 48
local closed = false

local function part(name, frame, sx, sy, sz, color, material, kind, shadow)
    local p = Instance.new(kind or "Part")
    p.Name, p.Anchored, p.Locked = name, true, true
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.CastShadow = shadow == true
    p.Size, p.CFrame = V(sx,sy,sz), frame
    p.Color, p.Material = color, material or M.SmoothPlastic
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Parent = target
    return p
end


local verdant=false
local resetForest
local winterColors=setmetatable({},{__mode="k"})
local trees={["Blue spruce"]=true,["Wind pine"]=true,["Rime fir"]=true,["Layered fir"]=true}
local function blight(x,z)
    if z < -176 then return x > -112 end
    return z < 64
end
local turf={["Snowfield"]=true,["Snow silk"]=true,["Fir hollow"]=true,["Powder bank"]=true,
    Cornice=true,["Crest frost"]=true,["Snow cap"]=true,["Wind cornice"]=true}
local herbs={Holly=true,Bracken=true,["Winter heath"]=true,["Holly rime"]=true,["Ice reed"]=true}
local cliffs={["Rock shelf"]=true,Icefall=true,Scree=true,Basalt=true,["Moon schist"]=true,["Blue schist"]=true}
local tracks={["Settled snow"]=true,["Ribbon edge"]=true,["Snow ribbon"]=true,["Packed shoulder"]=true}
local function season(p)
    if not p:IsA("BasePart") or winterColors[p] then return end
    local n,q=p.Name,p.Position
    local dark=blight(q.X,q.Z)
    local t=.5+.5*math.sin(q.X*.73+q.Z*1.283)
    local c
    if trees[n] or n=="Larch mantle" or n=="Larch rime" then
        c=if dark then rgb(61,54,52) else rgb(53,164,64):Lerp(rgb(159,212,61),t)
    elseif n=="Moon snag" then c=rgb(75,66,69)
    elseif herbs[n] then
        c=if dark then rgb(77,71,69):Lerp(rgb(128,255,37),t^3) else rgb(103,207,48):Lerp(rgb(255,211,65),t^4)
    elseif tracks[n] then c=if dark then rgb(79,73,75) else rgb(208,163,97)
    elseif cliffs[n] then c=if dark then rgb(73,67,79):Lerp(rgb(99,92,82),t) else rgb(163,159,117):Lerp(rgb(206,189,143),t)
    elseif n=="Frozen pool" or n=="Lake glass" then c=if dark then rgb(33,104,83) else rgb(42,175,174)
    elseif n=="Moon shards" or n=="Frost bloom" then c=if dark then rgb(129,255,78) else rgb(255,193,67)
    elseif turf[n] or n=="Meadow soil" or p.Material==M.Snow then
        if n=="Snow silk" then t=.5 end
        c=if dark then rgb(27,24,34):Lerp(rgb(62,55,59),t) else rgb(54,138,54):Lerp(rgb(149,208,72),t)
    end
    if c then
        winterColors[p]={p.Color,p.Material}
        if (n=="Snow silk" or n=="Settled snow") and p:IsA("MeshPart") then
            winterColors[p][3]=p.TextureContent
            p.TextureContent=Content.none
            p.Material=if dark then M.Slate else M.Grass
        end
        if n=="Meadow soil" then p.Transparency=0 end
        p.Color=c
        if p.Material==M.Snow or n=="Snowfield" then p.Material=if dark then M.Slate else M.Grass end
    end
end

-- Vents live in the same folders as the streamed foliage.
local vents={}
local acid=rgb(48,255,19)
local function breathe(focus)
    local now=os.clock()
    local lights=0
    for anchor,v in vents do
        if not anchor.Parent then vents[anchor]=nil continue end
        local offset=anchor.WorldPosition-focus
        local d=offset.X^2+offset.Z^2
        local near=d<85^2
        local pulse=.5+.5*math.sin(now*3.7+v.phase+.42*math.sin(now*6+v.phase))
        v.flame.Enabled=near
        v.ember.Enabled=near
        v.glow.Transparency=.74-.31*pulse
        local lit=d<42^2 and lights<5
        v.light.Enabled=lit
        if lit then
            lights+=1
            v.light.Brightness=1.5+pulse*2.8
        end
    end
end
local function vent(core,glow,phase)
    local a=Instance.new("Attachment")
    a.Name="Fel vent"
    a.Position=V(0,.18,0)
    a.Parent=core
    local light=Instance.new("PointLight")
    light.Enabled=false
    light.Color=acid
    light.Range=9
    light.Parent=a
    local function plume(sparks)
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Texture="rbxasset://textures/particles/"..(if sparks then "sparkles_main.dds" else "fire_main.dds")
        e.Color=ColorSequence.new(rgb(207,255,68),rgb(0,255,74))
        e.LightEmission=1
        e.LightInfluence=0
        e.Size=if sparks then NumberSequence.new(.42,.04) else NumberSequence.new(3.6,.35)
        e.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.72),NumberSequenceKeypoint.new(.17,if sparks then .04 else .21),
            NumberSequenceKeypoint.new(.64,.52),NumberSequenceKeypoint.new(1,1)})
        e.Lifetime=if sparks then NumberRange.new(.85,1.54) else NumberRange.new(.48,.87)
        e.Speed=if sparks then NumberRange.new(3,6) else NumberRange.new(1,3)
        e.Rate=if sparks then 4 else 10
        e.SpreadAngle=Vector2.new(24,21)
        e.RotSpeed=NumberRange.new(-62,62)
        e.Acceleration=V(1,2,0)
        e.Parent=a
        return e
    end
    vents[a]={flame=plume(false),ember=plume(true),light=light,glow=glow,phase=phase}
end
local function meadow(x,z,seed)
    if not verdant or blight(x,z) then return end
    local r=Random.new(seed)
    local bloom=if seed%3==0 then rgb(244,153,121) else rgb(255,221,82)
    for i=1,4 do
        local u,v=x+r:NextNumber(-3,3),z+r:NextNumber(-2,2)
        local y=Surface.height(u,v)
        if not y then continue end
        local f=CF(u,y,v)*rot(0,r:NextNumber(-pi,pi),0)
        local h=r:NextNumber(.48,1.18)
        for k=-1,1 do
            part("Sedge",f*rot(0,k*1.7,.44*k)*CF(0,h*.39,0),.21,h,.38,
                rgb(65,138,42):Lerp(rgb(193,224,67),(k+1)/2),M.Grass,"WedgePart")
        end
        if i<4 then
            local head=part("Wildflower",f*CF(0,h*.94,0),.59,.36,.59,bloom,M.SmoothPlastic)
            head.Shape=Enum.PartType.Ball
        end
    end
end

local function rupture(x,z,seed)
    if not verdant or not blight(x,z) then return end
    local dice=Random.new(seed)
    local fed=false
    local function vein(a,b,w)
        if not blight(a.X,a.Z) or not blight(b.X,b.Z) then return end
        local y1,y2=Surface.height(a.X,a.Z),Surface.height(b.X,b.Z)
        if not y1 or not y2 then return end
        a+=V(0,y1+.026,0)
        b+=V(0,y2+.026,0)
        local f=CFrame.lookAt((a+b)/2,b)
        local len=(b-a).Magnitude
        part("Scorched lip",f,w*3.7,.046,len+.34,rgb(15,17,20),M.Basalt)
        local core=part("Soulfire",f+V(0,.032,0),w,.042,len+.18,acid,M.Neon)
        if not fed and w>.51 then
            fed=true
            local glow=part("Spill",f+V(0,.057,0),w*3.1,.023,len+.36,rgb(35,255,14),M.Neon)
            glow.Transparency=.64
            part("White heat",f+V(0,.081,0),w*.39,.024,len,rgb(211,255,91),M.Neon)
            vent(core,glow,seed%71)
        elseif w>.48 then
            part("Cinder",f*CF(w*1.57,.09,0)*rot(.12,.39,.26),w,.48,len*.64,rgb(43,39,44),M.Slate,"WedgePart")
        end
    end
    local p=V(x,0,z)
    local yaw=dice:NextNumber(-pi,pi)
    for j=1,5 do
        local t=yaw+dice:NextNumber(-.79,.79)
        local nextP=p+V(math.cos(t),0,math.sin(t))*dice:NextNumber(1.9,3.8)
        local w=.09+.61*math.sin(j*pi/6)
        vein(p,nextP,w)
        if j==2 or j==4 then
            local r=t+(if j==2 then 1.15 else -1.15)
            local tip=p+V(math.cos(r),0,math.sin(r))*2.34
            vein(p,tip,.29)
            vein(tip,tip+V(math.cos(r+.67),0,math.sin(r+.67))*1.83,.094)
        end
        p=nextP
    end
end

local function disk(name, x, z, top, dia, col, mat)
    local p=part(name,CF(x,top-.067,z)*rot(0,0,pi/2),.134,dia,dia,col,mat)
    p.Shape=Enum.PartType.Cylinder
    return p
end

local function jewel(name, frame, width, height, col, mat)
    return part(name,frame*rot(0,pi/4,0),width,height,width,col,mat, nil, height>1)
end

-- Each decorative group can be unloaded as a whole without changing pathing.
local function detail(x, z, fn, ...)
    local gx, gz=math.floor(x/chunkSize),math.floor(z/chunkSize)
    local key=gx+64*gz
    local chunk=chunks[key]
    if not chunk then
        chunk={x=(gx+.5)*chunkSize,z=(gz+.5)*chunkSize,items={}}
        chunks[key]=chunk
    end
    table.insert(chunk.items,{fn,x,z,...})
end

local function orb(name,frame,w,h,d,col,mat)
    local caster=name=="Frost sail" or name=="Blue schist"
    local p=part(name,frame,w,h,d,col,mat,nil,caster)
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    return p
end

local function cylinder(name,frame,diameter,height,col,mat)
    local p=part(name,frame*rot(0,0,pi/2),height,diameter,diameter,col,mat,nil,true)
    p.Shape=Enum.PartType.Cylinder
    return p
end

local function light(source,col,reach,brightness)
    local lamp=Instance.new("PointLight")
    lamp.Color,lamp.Range,lamp.Brightness,lamp.Shadows=col,reach,brightness,false
    lamp.Parent=source
end

-- Raised metalwork on a panel facing local +Z.
local function device(f,size,sun,background)
    local function coin(name,frame,dia,col)
        local p=part(name,frame*rot(0,pi/2,0),.08,dia,dia,col,M.SmoothPlastic)
        p.Shape=Enum.PartType.Cylinder
    end
    if sun then
        for i=0,7 do
            local ray=f*rot(0,0,i*pi/4)*CF(0,size*.345,0)*rot(0,0,pi/4)
            local length=size*(if i%2==0 then .205 else .155)
            part("Sun ray",ray,length,length,.065,gold,M.Metal)
        end
        coin("Chased gold",f*CF(0,0,.048),size*.564,brass)
        coin("Summer sun",f*CF(0,0,.097),size*.49,sunlit)
    else
        coin("Gilded moon",f,size*.75,rgb(255,224,148))
        coin("Crescent shadow",f*CF(size*.135,size*.109,.052),size*.641,background)
        part("Vesper star",f*CF(size*.29,size*.12,.126)*rot(0,0,pi/4),size*.113,size*.113,.07,frost,M.Neon)
    end
end

local function banner(f,w,sun)
    local cloth=if sun then rgb(25,76,173) else rgb(96,45,159)
    local edging=if sun then gold else rgb(161,219,248)
    local h=w*1.65
    -- The two pointed layers sit in front of the pole.
    for i=0,1 do
        local width=w*(1-.155*i)
        local layer=f*CF(0,0,i*.101)
        local color=if i==0 then edging else cloth
        part("Standard",layer,width,h,.135,color,M.Fabric,nil,true)
        part("Swallowtail",layer*CF(0,-h*.5+.1,-.01)*rot(0,0,pi/4),width*.705,width*.705,.124,color,M.Fabric)
    end
    local bar=f*CF(0,h*.5+.13,.12)
    local rail=part("Gold crossbar",bar,w*1.32,.41,.41,brass,M.Metal)
    rail.Shape=Enum.PartType.Cylinder
    for side=-1,1,2 do
        orb("Finial",bar*CF(side*w*.68,0,0),.67,.67,.67,gold,M.Metal)
    end
    local inner=if sun then rgb(49,107,204) else rgb(132,71,187)
    part("Folded silk",f*CF(0,.04*h,.167),w*.614,h*.89,.063,inner,M.Fabric)
    device(f*CF(0,.066*h,.27),w*.845,sun,inner)
    jewel("Banner clasp",f*CF(0,-h*.46,.22),w*.125,w*.124,edging,M.Metal)
end

local function torch(f,raised)
    local height=if raised then 5.7 else 3.3
    part("Brazier plinth",f*CF(0,height*.5,0),3.1,height,3.1,stone,M.Brick,nil,true)
    part("Capstone",f*CF(0,height,0),3.67,.71,3.67,limestone,M.Slate)
    cylinder("Brazier foot",f*CF(0,height+.62,0),2.05,.54,ink,M.Metal)
    cylinder("Brazier",f*CF(0,height+1.19,0),3.04,.81,brass,M.Metal)
    cylinder("Rim",f*CF(0,height+1.61,0),3.39,.22,gold,M.Metal)
    local ember=orb("Coals",f*CF(0,height+1.87,0),2.62,.95,2.62,rgb(255,144,31),M.Neon)
    local fire=Instance.new("Fire")
    fire.Color,fire.SecondaryColor=rgb(255,222,66),rgb(251,76,10)
    fire.Heat,fire.Size=3.1,4.4
    fire.Parent=ember
    light(ember,rgb(255,155,62),15,2.4)
end

local laneSegments={
        {-273,174,-267,263,true,true},{-267,263,237,265,true,true},
        {237,265,237,84,true,true},{237,84,237,-87,true,false},
        {237,-87,-267,-87,true,false},{-267,-87,-273,3,true,false},
        {-267,263,193,225,false,true},{193,225,193,84,false,true},
        {193,84,193,-49,false,false},{193,-49,-267,-87,false,false},
        {-267,263,279,289,false,true},{279,289,279,84,false,true},
        {279,84,279,-111,false,false},{279,-111,-267,-87,false,false},
    }

-- Precompute tangent and normal directions once for all road segments.
-- Check the full projected box, including pitch, roll and off-center pivots.
local routes={}
for _,r in laneSegments do
    local dx,dz=r[3]-r[1],r[4]-r[2]
    local length=math.sqrt(dx*dx+dz*dz)
    table.insert(routes,{x=r[1],z=r[2],u=dx/length,w=dz/length,
        length=length,radius=if r[5] then 9.01 else 4.07})
end

local function fits(center,f,size)
    local dx=f*V(size.X*.5,0,0)-f.Position
    local dy=f*V(0,size.Y*.5,0)-f.Position
    local dz=f*V(0,0,size.Z*.5)-f.Position
    local reach=(size.X+size.Y+size.Z)*.5
    for _,r in routes do
        local a,b=center.X-r.x,center.Z-r.z
        local along=a*r.u+b*r.w
        local normal=math.abs(b*r.u-a*r.w)
        if normal>reach+r.radius or along< -reach-r.radius or along>r.length+reach+r.radius then continue end
        local extent=math.abs(dx.Z*r.u-dx.X*r.w)+math.abs(dy.Z*r.u-dy.X*r.w)+math.abs(dz.Z*r.u-dz.X*r.w)
        if normal>extent+r.radius then continue end
        local ends=math.abs(dx.X*r.u+dx.Z*r.w)+math.abs(dy.X*r.u+dy.Z*r.w)+math.abs(dz.X*r.u+dz.Z*r.w)
        if along< -ends-r.radius or along>r.length+ends+r.radius then continue end
        -- A turn has a round end. Project onto the ray from that end as
        -- well, so the outer curb can follow a quarter circle.
        if along<0 or along>r.length then
            local t=math.clamp(along,0,r.length)
            local x,z=a-t*r.u,b-t*r.w
            local length=math.sqrt(x*x+z*z)
            local reachOnRay=math.abs(dx.X*x+dx.Z*z)+math.abs(dy.X*x+dy.Z*z)+math.abs(dz.X*x+dz.Z*z)
            if length*length>reachOnRay+length*r.radius then continue end
        end
        return false
    end
    return true
end

-- Return nil only for missing art, so skipped plantings cannot spawn
-- a fallback model on top of the route. Tight spaces take a smaller tuft.
local function landscape(key,f,size,tint)
    local center,box=Art.bounds(key,f,size)
    if not center then return nil end
    if not fits(center,f,box) then
        if key=="Granite curb" then return false end
        size*=if key=="Cornice" then V(.7,.69,.56) else V(.68,.75,.68)
        center,box=Art.bounds(key,f,size)
        if not fits(center,f,box) then return false end
    end
    if verdant and trees[key] then
        if blight(center.X,center.Z) and Art.has("Moon snag") then
            local pivot,unit=Art.bounds("Moon snag",CF(),V(1,1,1))
            local scale=box/unit
            return Art.put(target,"Moon snag",f+(center-f*(pivot*scale)),scale)
        end
        return Art.put(target,key,f,size)
    end
    return Moon.put(Art,target,key,f,size,tint)
end

local function drift(x,z,n,angle)
    local f=CF(x,.014,z)*rot(0,angle,0)
    local wave=math.sin(.33*x+.17*z)
    local bank=f*rot(0,if wave>.1 then pi else 0,0)
    if landscape("Powder bank",bank,V(n*(.95+.12*wave),math.min(.87,n*(.09+.023*wave)),n*(.95-.17*wave)))~=nil then return end
    orb("Wind cornice",bank*rot(.06,.27,0),n*.99,math.min(1,n*.11),n*.79,frost,M.Snow)
end

local function shrub(x,z,n,angle)
    local f=CF(x,.075,z)*rot(0,angle,0)
    if landscape("Holly",f,V(n,n,n)*1.31)~=nil then return end
    for k=-1,1 do
        local crown=f*CF(k*.53*n,.62*n,0)*rot(.11,.61*k,-.48*k)
        orb("Holly frond",crown,1.12*n,1.69*n,n,spruce,M.Grass)
        orb("Holly rime",crown*CF(0,.49*n,0),n,.91*n,n,frost,M.Snow)
    end
end

local function dressScene()
    -- Frame-left winter sun. Choose once in engine space so the shadow
    -- falls toward the near right of the default field camera.
    local targetSun=V(-.73,.56,-.39).Unit
    local best,latitude,hour=-2,57,15.25
    for _,lat in {57,-11} do
        Lighting.GeographicLatitude=lat
        for _,clock in {8.75,15.25} do
            Lighting.ClockTime=clock
            local score=Lighting:GetSunDirection():Dot(targetSun)
            if score>best then best,latitude,hour=score,lat,clock end
        end
    end
    Lighting.GeographicLatitude=latitude
    Lighting.ClockTime=hour
    Lighting.GlobalShadows=true
    Lighting.ShadowSoftness=.38
    Lighting.Brightness=3.52
    Lighting.ExposureCompensation=-.56
    Lighting.ColorShift_Top=rgb(63,29,4)
    Lighting.ColorShift_Bottom=rgb(2,4,11)
    Lighting.EnvironmentDiffuseScale=.19
    Lighting.EnvironmentSpecularScale=.28
    Lighting.Ambient=rgb(48,56,88)
    Lighting.OutdoorAmbient=rgb(77,95,154)
    Lighting.FogColor=rgb(158,181,225)
    -- The lobby, field and duel share this Lighting instance.
    Lighting.FogEnd = 100000
    Lighting.FogStart = 99999
    local function clearAir(child)
        if child:IsA("Atmosphere") then
            child.Density,child.Haze = 0,0
        end
    end
    Lighting.ChildAdded:Connect(clearAir)
    for _,child in Lighting:GetChildren() do clearAir(child) end
    local bloom=Instance.new("BloomEffect")
    bloom.Intensity, bloom.Size, bloom.Threshold = .056,14,1.62
    bloom.Name, bloom.Parent = "Iceglow",Lighting
    local grade=Instance.new("ColorCorrectionEffect")
    grade.Name, grade.Contrast, grade.Saturation = "Winter light",.066,.053
    grade.TintColor, grade.Parent = rgb(255,249,246),Lighting
end

-- Stone relief stays under the original floor markers.
-- The sculpted road and its two courts share the same texel scale.
-- For narrow paths use the existing short, periodic stone mesh instead.
local function paving(f,length,width,courtTeam)
    local nx,nz=math.max(1,math.round(length/(if width==18 then 22 else 18.5))),math.max(1,math.round(width/18))
    local dx,dz=length/nx,width/nz
    for i=1,nx do
        local unmarked=width==18 and i>1 and i<nx
        for j=1,nz do
            local cf=f*CF((i-1)*dx-length*.5,.009,(j-1)*dz-width*.5)
            if width>=15 and Art.has("Rose relief") then
                local frame=cf*CF(0,.042,0)
                local sx,sz=dx,dz
                if width>18 and math.sin(i*4.63+j*2.13)>.21 then
                    frame*=CF(0,0,dz)*rot(0,pi/2,0)
                    sx,sz=dz,dx
                end
                if math.sin(i*2.713+j*5.27)>0 then frame*=CF(sx,0,sz)*rot(0,pi,0) end
                local weather=math.sin(i*5.12+j*2.89)
                local stain=rgb(243,238,241):Lerp(rgb(248,253,255),.5+.46*weather)
                local scale=V(sx/20,.66,sz/20)
                local p=unmarked and Art.lanePanel(target,frame,scale,stain,courtTeam==2)
                    or Moon.paving(Art,target,frame,scale,stain,courtTeam)
                p.CastShadow=false
                continue
            end
            Art.ensurePaving()
            local rows=math.max(1,math.round(dz/8))
            for z=0,rows-1 do
                Art.put(target,"Tumbled stone",cf*CF(0,0,z*dz/rows),V(dx/8,1,dz/(rows*4)))
            end
        end
    end
end

local function pine(x,z,scale,angle)
    local v=math.sin(x*21.1+z*12.7)
    local f=CF(x,0,z)*rot(0,angle+.61*v,0)
    local wind=math.cos(z*.61-x*.13)
    local crown=V(scale*(.958+.127*wind),scale*(1.058+.219*v),scale*(.956-.086*wind))
    local species=if v>.55 then "Blue spruce" elseif v<-.5 then "Wind pine" else "Layered fir"
    local h=scale*(1+.123*math.sin(z+x))
    local rime=(v>.64 or v<-.73) and Art.has("Rime fir")
    if landscape("Fir hollow",f,V(scale,scale,scale))==nil then
        landscape("Powder bank",f,V(6.8*scale,.82*scale,8*scale))
    end
    -- Companion saplings stay on blocked ground. Do not place a new
    -- silhouette on snow players or troops can traverse.
    if wind>.79 and v<.13 and math.abs(z+260)>77 then
        local dx,dz=2.82*math.cos(angle),2.82*math.sin(angle)
        local sx,sz=x+dx,z+dz
        local clear=true
        for a=-2,2,2 do
            for b=-2,2,2 do
                if Terrain.walkable((sx+a)*16,-(sz+b)*16) then clear=false end
            end
        end
        if clear then
            local sapling=if v<-.45 then "Blue spruce" else "Wind pine"
            landscape(sapling,CF(sx,0,sz)*rot(0,angle+2.13,0),V(.414,.48-.107*v,.387))
        end
    end
    if not verdant and math.abs(v)<.58 and Pilot.whitepineZone(x,z) and Pilot.fir(target,f,crown) then return end
    if rime then
        landscape("Rime fir",f,V(crown.X*.92,crown.Y*.94,crown.Z*.92))
        return
    end
    local tint=if wind>.38 then rgb(226,244,252) elseif wind<-.53 then rgb(251,247,234) else rgb(240,249,255)
    if landscape(species,f,crown,tint)~=nil then return end
    -- A paired wedge gives the snow saddle a taper even if the device
    -- cannot allocate any editable geometry. Never switch designs on zoom.
    cylinder("Silver larch",f*CF(0,1.43*h,0),.88*scale,3.28*h,dusk,M.Wood)
    for i=0,2 do
        local w=(6.31-i*1.28)*scale
        local tier=f*CF(0,(3.41+i*2.79)*h,0)*rot(0,i*1.51,.064*i)
        for _,side in {-1,1} do
            local face=tier*rot(0,if side==1 then 0 else pi,0)
            part("Larch mantle",face*CF(0,0,-w*.25),w*.78,4.81*h,w*.5,pineGreen,M.Grass,"WedgePart",true)
            part("Larch rime",face*CF(0,.87*h,-w*.231),w*.81,4.04*h,w*.465,tint,M.Snow,"WedgePart")
        end
    end
end

local function outcrop(x,z,scale,angle)
    if scale<.7 and Art.has("Scree") then
        landscape("Scree",CF(x,0,z)*rot(0,angle+x,0),V(.71*scale,.68*scale,.51*scale))
        return
    end
    local skew=math.sin(.43*x+.73*z)
    local frame=CF(x,.48*scale,z)*rot(0,angle+.72*skew,0)
    for i=-1,1 do
        if i*skew>.64 then continue end
        local wave=math.cos(.29*x-.96*z+2.67*i)
        local s=if i==0 then scale else scale*(.55+.17*wave)
        local f=frame*CF(i*(1.38+.42*wave)*scale,-math.abs(i)*.39*scale,(.33*wave+.25*i)*scale)*rot(.11*wave,.79*i,.21*skew)
        local size=V((2.08+.33*skew)*s,(2.17+.64*wave)*s,(1.69-.28*skew)*s)
        local bed=f*CF(0,-.57*s,0)
        if not verdant and wave>-.3 and Pilot.whitepineZone(x,z) and Pilot.rock(target,bed,size) then continue end
        local tint=if wave>0 then rgb(225,237,253) else rgb(249,236,224)
        if landscape("Basalt",bed,size,tint)~=nil then continue end
        orb("Blue schist",f*rot(.1,.28,.22),3.56*s,3.76*s,3.14*s,dusk,M.Slate)
        orb("Frost sail",f*CF(0,1.16*s,0)*rot(.12,0,.23),2.95*s,1.83*s,3.12*s,snow,M.Snow)
    end
end

local function crystal(x,z,scale,angle)
    if landscape("Frost bloom",CF(x,0,z)*rot(0,angle,0),V(scale,1.44*scale,scale),rgb(129,204,255))~=nil then return end
    for i=-1,1 do
        local h=scale*(if i==0 then 5.74 else 3.48)
        local f=CF(x,.05,z)*rot(0,angle,-i*.33)*CF(i*.68*scale,.49*h,0)
        for j=0,1 do
            part("Aqua facet",f*rot(0,j*pi,0)*CF(0,0,-.28*scale),scale,h,.56*scale,
                if j==0 then ice else azure,M.Ice,"WedgePart",true)
        end
    end
end

-- Only dress visible crags. These share the regular 48-stud detail chunks.
local function crag(x,z,ledge,lift,crystal)
    if Art.has("Scree") then
        landscape("Scree",ledge,V(.77,lift*.61,.78))
    else
        landscape("Basalt",ledge,V(2.34,lift,1.88))
        landscape("Powder bank",ledge*CF(0,lift*1.08,0),V(2.68,.61,3.65))
    end
    if crystal then
        landscape("Frost bloom",ledge*CF(1.28,.35,.71),V(.63,.79,.63),rgb(135,206,255))
    end
end
-- The import draws the same lettering twice, as contiguous terrain
-- rectangles and as one boulder per cell. Only suppress the visual slabs
-- that consist entirely of those cells. Keep the shared terrain untouched.
local function inscriptionCells()
    local cells={}
    for i=1,#Data.YPbs,4 do
        cells[Data.YPbs[i]+1024*Data.YPbs[i+1]]=true
    end
    return function(x,z,w,d)
        for a=x-w*.5+2,x+w*.5-2,4 do
            for b=z-d*.5+2,z+d*.5-2,4 do
                if not cells[a+1024*b] then return false end
            end
        end
        return w>=4 and d>=4
    end
end

local function slabFields()
    Moon.init(Art,require(script.Parent:WaitForChild("Alpine")))
    -- Continuous snow sheet above the original walkable slabs.
    part("Snowfield",CF(0,-1.5,0),768,3,768,rgb(207,226,243),M.SmoothPlastic)
    -- The bevel is entirely inside each blocked rectangle.
    local powder=Art.has("Snow silk")
    Surface.field(powder)
    if powder then
        -- Continuous wrapped relief. Each edge meets the next copy below lane height.
        for i=-6,5 do
            for j=-6,5 do
                Art.put(target,"Snow silk",CF(i*64+32,0,j*64+32),V(1,1,1))
            end
        end
    end
    local lettering=inscriptionCells()
    local tiles=Data.slabs
    for i=1,#tiles,5 do
        local w,d,k=tiles[i+2]*2,tiles[i+3]*2,tiles[i+4]
        local x,z=tiles[i]*2-384+w*.5,384-tiles[i+1]*2-d*.5
        -- The shared market roofs overhang two eight-stud rock bands.
        -- Keep the outer edges and the original blocked cells intact.
        if k==9 and z==84 and w==8 and d==56 and (x==132 or x==340) then
            Surface.block(x,z,w,d)
            x+=if x==132 then -2.75 else 2.75
            w=2.5
        end
        if (k==9 or k==12) and lettering(x,z,w,d) then continue end
        if k>6 and k~=10 then Surface.block(x,z,w,d) end
        if k<=6 then continue
        elseif k==7 then
            part("Frozen pool",CF(x,-1.426,z),w,3,d,rgb(137,172,200),M.Glacier)
        elseif k==10 then
            if powder then continue end
            Surface.block(x,z,w,d,.10)
            part("Fir bed",CF(x,-1.45,z),w,3,d,rgb(172,200,220),M.Snow)
        elseif k==11 then
            part("Outer glacier",CF(x,-1.922,z),w,4,d,rgb(164,195,219),M.Glacier)
        else
            local h=if k==12 then 1.4 elseif w<=4 or d<=4 then 1.9 else 3.5
            local carved=Art.has("Rock shelf") and Art.has("Icefall") and Art.has("Powder bank")
            if not carved then
                local shelf=CF(x,h*.207-1,z)
                orb("Blue schist",shelf,w,h*1.53+2,d,basalt,M.Slate)
                orb("Frost sail",shelf*CF(0,h*.56+.95,0),w*.988,h*.64,d*.988,
                    if k==12 then ice else frost,M.Snow)
            else
                -- Recess the rectangular support inside the sculpted, snow-covered rim.
                part("Stone core",CF(x,h*.38-1,z),w*.94,h*.76+2,d*.94,basalt,M.Slate,nil,true)
            end
            -- Break up only the blocked faces, without altering pathing or height data.
            local len,span=math.max(w,d),math.min(w,d)
            local count=math.max(1,math.floor(len/(if span>6 then 9.13 else 7.1)))
            local strip=CF(x,0,z)*rot(0,if d>w then pi/2 else 0,0)
            for j=1,count do
                local u=math.sin(j*4.23+x-z)
                local wind=math.noise(x*.039,z*.041,j*.42)
                local f=strip*CF(((j-.5)/count-.5)*len,0,u*span*.15)
                local size=math.min(span*.56,4.9)
                if carved then
                    local stride=len/count
                    local base=strip*CF(((j-.5)/count-.5)*len,0,u*math.min(.052*span,.38))
                    local height=h*(1.29+.21*u+.178*wind+.13*math.sin(.083*x+.193*z+j*.51))
                    local width=math.min(8.2,span*.86)
                    local strips=math.ceil(span/9.5)
                    for band=1,strips do
                        local off=((band-.5)/strips-.5)*span
                        local iceSide=(k==12 and u<.48) or math.sin(.23*x-.38*z+j*.71+band)>.864
                        local shelf=if iceSide then "Icefall" else "Rock shelf"
                        local t=math.sin(1.841*j+2.31*band+.23*x-.47*z)
                        local turn=if t>0 then math.pi else 0
                        local slide=if j==1 or j==count then 0 else .082*stride*t
                        local tile=base*CF(slide,0,off)*rot(0,turn+.192*u,.051*t)
                        Moon.put(Art,target,shelf,tile,V(stride*(1.064+.071*t),height*(1+.167*t),math.min(width,span/strips*.951)))
                    end
                    -- Use the existing raised shelf as the root plane. Stagger
                    -- the tree line rather than tracing the edge with a fence.
                    local pt=base.Position
                    local ridge=math.abs(pt.Z-208)<2 or math.abs(pt.Z+32)<2
                    if ridge and pt.X> -14 and pt.X<118 and span>=14 and k==9
                        and Art.has("Rime fir") and Art.has("Scree") then
                        local front=if pt.Z>0 then 1 else -1
                        local gust=math.sin(pt.X*.151)+.47*math.cos(pt.X*.471)
                        local f=base*CF(0,height*.71,front*(1.1+2.17*u))*rot(0,j*2.31,0)
                        if gust>-.22 then
                            landscape("Rime fir",f,V(1.11+.14*u,1.22+.26*gust,1))
                            landscape("Rime fir",f*CF(3.7,0,1.72),V(.68,.85+.25*u,.7))
                        end
                        if gust<.52 or u>.64 then
                            landscape("Scree",base*CF(0,height*.46,front*(4.96+.79*u))*rot(0,.43*j,0),
                                V(1.17,1.72+.45*gust,.92))
                        end
                    elseif span>=7 and stride>=6 and u>.945 and z> -166 then
                        local ledge=base*CF(0,height*.79,0)*rot(0,x+j*.94,0)
                        detail(ledge.Position.X,ledge.Position.Z,crag,ledge,1.49+wind*.39,u>.988)
                    elseif span>=4 and k==12 and u>.63 then
                        landscape("Winter heath",base*CF(0,height,0),V(.86,.91,.84))
                    elseif k~=12 and span>=6 and len>14 and u<-.31 and z> -170 then
                        local top=f*CF(0,height*.96,0)
                        if u<-.6 then
                            landscape("Blue spruce",top*rot(0,x+j,0),V(.65+.34*wind,.65+.51*wind,.65+.34*wind))
                        end
                        if u>=-.6 then
                            landscape("Holly",top*CF(1.64,0,1.1),V(1.39,1.23,1.39))
                        end
                    end
                    continue
                end
                if k==12 then
                    Art.put(target,"Icefall",f,V(len/count*1.08,h*(1.32+wind*.67),span))
                    if u>.47 and span>=4 then
                        landscape("Winter heath",f*CF(0,h*1.32,0),V(.86,.91,.84))
                    end
                else
                    local r=h*(1.14+u*.36)
                    if span>=4 and u<.7 then
                        Art.put(target,"Icefall",f,V(len/count*1.17,r,math.min(span*1.14,10)))
                    else
                        landscape("Basalt",f*rot(0,u*.27,0),V(len/count*(.57+.14*u),r,size))
                    end
                    -- Low alpine thickets stay on non-walkable shelves.
                    if span>=6 and len>14 and u<-.31 and z> -170 then
                        local base=f*CF(0,math.max(h,r)+.15,0)
                        if u<-.6 then
                            landscape("Blue spruce",base*rot(0,x+j,0),V(.65+.34*wind,.65+.51*wind,.65+.34*wind))
                        end
                        landscape("Holly",base*CF(1.64,0,1.1),V(1.31,1.17,1.31))
                    end
                end
            end
        end
    end
    -- Underlay beyond the original bounds only. No unit can enter it.
    part("Horizon",CF(0,-5,0),1600,3,1600,rgb(100,146,172),M.Glacier)
end

local function beacon(x,z,scale,angle,col)
    local f=CF(x,0,z)*rot(0,angle,0)
    for _,r in ipairs({
        {0.9,4.4,1.8,basalt,M.Slate},{2.0,3.7,.5,brass,M.Metal},
        {4.1,2.85,4.1,dusk,M.Slate},{6.15,3.5,.5,brass,M.Metal},
        {6.75,3.8,.7,ink,M.Metal},{8.05,2.4,2.2,col,M.Neon},
        {9.3,3,.4,basalt,M.Slate},{9.77,1.9,.6,brass,M.Metal},
    }) do
        part("Watchfire",f*CF(0,r[1]*scale,0),r[2]*scale,r[3]*scale,r[2]*scale,r[4],r[5],nil,true)
    end
    local glow=orb("Lantern wick",f*CF(0,8.04*scale,0),2.65*scale,2.37*scale,2.66*scale,rgb(255,222,116),M.Neon)
    light(glow,rgb(255,146,53),11*scale,1.07)
    for a=0,3 do
        part("Lantern frame",f*rot(0,a*pi/2,0)*CF(1.16*scale,8.05*scale,1.16*scale),.24,2.35*scale,.24,brass,M.Metal)
    end
end

local function lockGate(x,z)
    local col=if z>84 then gold else azure
    for side=-1,1,2 do
        beacon(x+side*10,z,1.08,0,col)
    end
    local barrier=Instance.new("Folder")
    barrier.Name="Portcullis"
    target=barrier
    for i=-4,4 do
        jewel("Palisade",CF(x+i*1.88,2.4,z),.67,5.4,basalt,M.Metal)
        jewel("Chain tip",CF(x+i*1.88,5.3,z),.54,.7,col,M.Neon)
    end
    for _,h in ipairs({1.2,4.25}) do
        part("Gate rail",CF(x,h,z),16,.48,.5,brass,M.Metal)
    end
    target=root
    barrier.Parent=if closed then root else nil
    table.insert(gates,barrier)
end

-- Openwork sigils mark the lane bends, shops and the duelling floor.
local function rose(x,z,r,col,base,rotation)
    local f=CF(x,base+.109,z)*rot(0,rotation,0)
    local span=if r<10 then r*.32 else math.min(10.4,r*.56)
    if x==237 and (z==265 or z==-87) then
        disk("Joint bed",x,z,.269,19.03,basalt,M.Slate)
        if Art.has("Turn setts") then
            Art.put(target,"Turn setts",CF(x,0,z),V(1,1,1))
        end
        f*=CF(0,.112,0)
    end
    local day=if col==ice then nil else col==gold or col==brass
    if Relief.compass(target,f,span,day) then return end
    disk("Meridian bezel",x,z,base+.126,span*1.58,brass,M.Metal)
    disk("Meridian dial",x,z,base+.159,span*1.49,basalt,M.Slate)
    for i=1,8 do
        local needle=f*rot(0,i*pi*.25,0)*CF(0,.087,.362*span)
        part("Bearing",needle,span*.12,.064,span*(if i%2==0 then .61 else .39),col,M.Metal,"WedgePart")
    end
end

local function wayMark(x,z,angle,sun)
    local f=CF(x,.184,z)*rot(0,angle,0)
    local col=(if sun then gold else azure):Lerp(stone,.33)
    for side=-1,1,2 do
        local f0=f*CF(0,0,side*7.63)
        jewel("Waystone",f0,1.26,.19,basalt,M.Slate)
        jewel("Curb inset",f0*CF(0,.103,0),.68,.08,col,M.Metal)
    end
end

local function bank(x,z,n,angle)
    -- Long, low windrows meet the underside of the curb.
    local t=math.sin(.283*x-.229*z)
    local f=CF(x,.018,z)*rot(0,angle+.057*t,0)
    if Art.has("Cornice") then
        landscape("Cornice",f,V(.66+.065*n,.58+.254*t,.61+.144*t))
        return
    end
    if landscape("Powder bank",f,V(12+n*.68,.51+.16*t,5.16+1.19*t),rgb(231,240,247))~=nil then
        if t>.54 then
            landscape("Powder bank",f*CF(n*.23,.103,0)*rot(0,-.16,0),V(6.38+.41*n,.72+.14*t,3.21))
        end
        return
    end
    drift(x,z,n,angle)
end

local function verge(x,z,angle,side,phase)
    local f=CF(x,.025,z)*rot(0,angle,0)
    local skew=math.sin(x*.34+z*.51)
    local spread=1.35+skew*.31
    if not Art.has("Cornice") then landscape("Powder bank",f*rot(0,skew*.19,0),V(9+4*phase,.56+.17*skew,5.34)) end
    if phase<=.78 then
        landscape("Winter heath",f*CF(-1+skew,0,side*.7)*rot(0,2*skew,0),V(spread,1.19+.35*skew,1.03))
    end
    if skew<.67 then
        landscape("Basalt",f*CF(1.63+.7*skew,-.14,side*.58)*rot(0,2*skew,.12*skew),V(spread,1.08+.414*skew,.965))
    end
    if phase>.78 then
        local species=if Art.has("Rime fir") and skew<.23 then "Rime fir" elseif skew>0 then "Wind pine" else "Blue spruce"
        landscape(species,f*CF(1.3,0,side*1.3)*rot(0,skew*2,0),V(.41,.41+.094*skew,.393))
    end
end
-- Keep roadside scenery off the new pads and shifted tower footings.
local clearings={}
for _,gate in Layout.gates do
    for i=2,3 do
        local x,y=Layout.center(Layout.regions[gate[i]])
        table.insert(clearings,{x/16,-y/16,6})
    end
end
for _,row in Layout.placed do
    if row[1]=="nC12" or row[1]=="n006" or row[1]=="n00B" or row[1]=="n00C" then
        table.insert(clearings,{row[3]/16,-row[4]/16,14})
    elseif row[6]=="unit" and row[2]~=0 and Layout.zone(row[3],row[4])==0 then
        table.insert(clearings,{row[3]/16,-row[4]/16,5})
    end
end
local function occupied(x,z,radius)
    for _,c in clearings do
        if (x-c[1])^2+(z-c[2])^2<(c[3]+radius)^2 then return true end
    end
    return false
end
local function vergeDetail(x,z,fn,...)
    if occupied(x,z,2) then return end
    for _,row in ipairs(laneSegments) do
        local dx,dz=row[3]-row[1],row[4]-row[2]
        local t=math.clamp(((x-row[1])*dx+(z-row[2])*dz)/(dx*dx+dz*dz),0,1)
        local a,b=x-row[1]-t*dx,z-row[2]-t*dz
        local clear=if row[5] then 9.85 else 4.53
        if a*a+b*b<clear*clear then
            -- Do not scatter a roadside sapling on top of another route.
            return
        end
    end
    detail(x,z,fn,...)
end
-- Scenery only. The bank line may touch the curb, but trunks, logs
-- and boulders must clear every route by their full projected radius.
local screens=setmetatable({},{__mode="k"})
local function cover(x,z,key,angle,size,tint,clearance)
    if not Art.has(key) then return end
    local p=landscape(key,CF(x,0,z)*rot(0,angle,0),size,tint)
    if p and clearance then
        screens[p]={x=x,z=z,h=size.Y*(if key=="Rime fir" then 12.4 else 4.8),r=clearance}
    end
end

-- Look through the new canopies at visible pieces. Only nearby decorations
-- fade. No raycasts, physics or changes to the pieces themselves.
local function sightline(eye,x,z,b)
    local dx,dz=eye.X-x,eye.Z-z
    local along=((b.x-x)*dx+(b.z-z)*dz)/math.max(.01,dx*dx+dz*dz)
    local u=math.clamp(along,0,math.min(1,b.h/math.max(1,eye.Y)))
    local a,c=b.x-x-u*dx,b.z-z-u*dz
    return a*a+c*c<(b.r+1.1)^2
end
local function clearView(eye,focus,rx,rz)
    local folder=workspace:FindFirstChild("Frostbound pieces")
    -- Bucket the current positions once per scenery pass. Each loaded tree
    -- tests only the columns its original X bound overlaps.
    local cells={}
    local first,last=math.huge,-math.huge
    if folder then
        for _,m in folder:GetChildren() do
            if m:IsA("Model") and m.PrimaryPart then
                local p=m.PrimaryPart.Position
                if math.abs(p.X-focus.X)<rx and math.abs(p.Z-focus.Z)<rz then
                    local id=math.floor(p.X/32)
                    local cell=cells[id]
                    if not cell then
                        cell={}
                        cells[id]=cell
                        first,last=math.min(id,first),math.max(id,last)
                    end
                    table.insert(cell,p)
                end
            end
        end
    end
    local empty=first>last
    local slope=math.max(1,eye.Y)
    local extentX,extentZ=math.abs(eye.X-focus.X)+rx,math.abs(eye.Z-focus.Z)+rz
    for p,b in screens do
        if not p.Parent then screens[p]=nil continue end
        if empty then
            if p.LocalTransparencyModifier~=0 then p.LocalTransparencyModifier=0 end
            continue
        end
        local fade=0
        local span=b.r+1.1
        local t=math.min(1,b.h/slope)
        local rxBound,rzBound=span+t*extentX,span+t*extentZ
        local lo,hi=first,last
        if first~=last then
            lo=math.max(first,math.floor((b.x-rxBound)/32))
            hi=math.min(last,math.floor((b.x+rxBound)/32))
        end
        for id=lo,hi do
            local cell=cells[id]
            if not cell then continue end
            for _,u in cell do
                if math.abs(u.X-b.x)<rxBound and math.abs(u.Z-b.z)<rzBound
                    and sightline(eye,u.X,u.Z,b) then
                    fade=.88
                    break
                end
            end
            if fade>0 then break end
        end
        if p.LocalTransparencyModifier~=fade then p.LocalTransparencyModifier=fade end
    end
end
local function fallen(x,z,yaw)
    local f=CF(x,.54,z)*rot(0,yaw,.065)
    cylinder("Broken pine",f*rot(0,0,pi/2),1.43,6.89,rgb(94,61,42),M.Wood)
    for side=-1,1,2 do
        cylinder("Heartwood",f*CF(side*3.46,0,0)*rot(0,0,pi/2),1.08,.074,rgb(196,141,78),M.Wood)
    end
    cylinder("Broken limb",f*CF(.93,.62,.33)*rot(.5,0,.48),.46,1.42,rgb(87,57,41),M.Wood)
    landscape("Powder bank",f*CF(-.65,.53,0),V(5.9,.42,1.49))
end

local function atVerge(x,z,radius,fn,...)
    if occupied(x,z,radius) then return end
    for _,row in laneSegments do
        local dx,dz=row[3]-row[1],row[4]-row[2]
        local t=math.clamp(((x-row[1])*dx+(z-row[2])*dz)/(dx*dx+dz*dz),0,1)
        local a,b=x-row[1]-t*dx,z-row[2]-t*dz
        if a*a+b*b<((if row[5] then 9.7 else 3.85)+radius)^2 then return end
    end
    detail(x,z,fn,...)
end

-- Each pocket is oriented separately. Long skirts of snow and stone
-- tie the trunks into the ground. Low seed heads pick out the sunward edge.
local function island(x,z,angle,s,kind)
    local a,b=math.cos(angle),math.sin(angle)
    local wind=math.sin(x*2.39+z*.15)
    local function point(u,w)
        return x+s*(a*u-b*w),z+s*(b*u+a*w)
    end
    local function place(u,w,key,r,turn,width,height,depth,tint)
        local px,pz=point(u,w)
        -- The small loose stones also need clearance from all three lanes.
        if key=="Scree" then r=math.max(r,5.66*math.max(width,depth)) end
        if key=="Rime fir" then
            local t=math.cos(px*.7-pz*.41)
            height*=.911+.203*t
            turn+=wind*1.913
        end
        atVerge(px,pz,s*r+.5,cover,key,turn-angle,V(width*s,height*s,depth*s),tint,
            if key=="Rime fir" or key=="Scree" then r*s else nil)
    end
    local cool=rgb(220,238,255)
    local warm=rgb(255,252,240)
    place(-1,-1,"Cornice",2,.14,1.96,1.28,2.11)
    place(4,1.3,"Cornice",1.2,-.54,1.57,1.04,1.48)
    if kind~=3 then
        place(2,.27,"Scree",5.81,-.63+wind,1.02,1.29+.13*wind,1.11,warm)
        if kind==2 then
            place(-4,-1.43,"Scree",6.29,1.22,1.21,1.65,1.13,cool)
            place(-4.82,2.44,"Scree",2.82,2.46,.53,.62,.45)
        end
    end
    if kind~=2 then
        place(-3.9,-2.06,"Rime fir",4.41,1.01,1.07,1.35,.96,cool)
        place(-.2,-5.23,"Rime fir",3.56,-1.53,.86,1.03,.83,warm)
        place(-6.87,1.55,"Rime fir",2.81,2.03,.66,.75,.69)
        if kind==3 then
            place(4.63,-2.47,"Rime fir",4.08,-.53,.96,1.29,1.04)
            place(2.18,2.38,"Rime fir",2.4,.26,.6,.68,.53,cool)
        end
    end
    place(-1.08,4.06,"Bracken",.7,.21,1.19,1.23,1)
    if kind==1 then
        place(-6.87,-3.62,"Scree",2.72,-1.21,.51,.63,.5)
        place(3.57,3.49,"Bracken",1.09,-.24,.95,.92,.96)
    end
    place(6.48,-1.97,"Bracken",.62,1.77,.89,1.12,.95)
    if wind>.26 then
        place(3.71,3.52,"Winter heath",2.12,-.53,1.17,1.04,.82)
    else
        place(-4.15,3.08,"Holly",1.82,.73,1.04,1.47,1.23)
    end
    if kind==2 then
        local px,pz=point(4.13,-2.57)
        atVerge(px,pz,2.34,crystal,1.29*s,angle)
    elseif kind==3 then
        local px,pz=point(-1.88,5.31)
        atVerge(px,pz,3.87,fallen,-angle-.12)
    end
end

-- Stone markers frame the bend without changing any lighting setting.
-- The guide glass uses the same amber as the old roadside lanterns.
local function cairn(x,z,yaw)
    local f=CF(x,0,z)*rot(0,yaw,0)
    part("Road plinth",f*CF(0,.49,0),2.67,1.15,2.67,basalt,M.Slate,nil,true)
    part("Granite shaft",f*CF(0,2.12,0),1.78,2.15,1.78,dusk,M.Slate,nil,true)
    for _,h in {1.21,3.06,5.34} do
        part("Brass collar",f*CF(0,h,0),2.26,.264,2.26,brass,M.Metal,nil,true)
    end
    local lamp=part("Amber guide",f*CF(0,4.18,0),1.62,1.96,1.62,rgb(255,183,68),M.Neon)
    light(lamp,rgb(255,142,48),10.8,.86)
    for j=0,3 do
        part("Cage",f*rot(0,j*pi/2,0)*CF(.871,4.18,.871),.26,2.24,.26,ink,M.Metal,nil,true)
    end
    part("Rain cap",f*CF(0,5.68,0),2.71,.48,2.71,basalt,M.Slate,nil,true)
    landscape("Powder bank",f*CF(.16,5.88,0),V(3.03,.53,2.76))
    landscape("Fir hollow",f,V(.69,.74,.67))
end

local function forestEdges()
    -- Hand-placed centers between the original routes. Keep sight breaks at
    -- tower lines and avoid repeating the same stand at every intersection.
    local sites={
        {214,233,.29,1.41,1},{202,243,2.39,.82,2},{177,241,-.49,1.11,3},
        {174,215,1.52,1.11,1},{213,214,-1.07,.78,3},{260,226,1.26,1.26,1},
        {264,250,-.54,1.13,3},{258,269,-2.23,1.14,2},{293,271,-1.17,1.33,1},
        {291,239,-.93,1.15,2},{210,305,2.02,1.37,1},{236,307,2.88,1.1,3},
        {163,304,-1.93,1.31,2},{190,279,-.42,.57,2},{230,280,3.21,.56,1},
        -- Split groves around the east side of the river and the gates.
        {210,172,-.36,1.04,2},{263,183,1.28,1.14,3},{290,162,-1.84,.98,1},
        {172,151,1.74,1.33,1},{219,151,2.69,.78,3},{254,152,-.89,.87,2},
        {256,101,.73,.85,1},{214,97,2.08,.72,3},
        -- Long straights. Leave the three artillery clearings unobstructed.
        {106,244,-1.87,1.04,1},{78,247,-2.33,.79,2},{50,246,-.52,1.15,3},
        {12,249,1.44,.75,1},{-66,226,.42,1.34,1},{-103,230,-.27,.86,2},
        {-141,236,.68,1.12,3},{-186,241,-2.39,1,1},{-229,233,.24,1.27,2},
        {89,305,-.35,1.02,3},{56,296,2.54,1.14,2},{6,305,1.12,1.12,1},
        {-83,295,-.44,1.18,1},{-116,286,.53,.86,3},{-170,292,2.74,1.14,2},
        {-213,283,-.79,.83,3},{-252,298,3.13,1.08,1},{-297,243,.28,1.16,2},
    }
    for _,q in sites do
        island(table.unpack(q))
        -- The Moon road bends at -87, and the Sun road at 265.
        -- Both endpoints share the actual lane split at Z=84.
        local z=if q[2]>=205 then 178-q[2] else 168-q[2]
        island(q[1],z,-q[3],q[4],q[5])
    end
    for side=-1,1,2 do
        local z=if side==1 then 265 else -87
        -- Round the outside quarter of each eastern turn with shorter stones.
        for i=0,5 do
            local angle=side*(i+.5)*pi/12
            local f=CF(237,0,z)*rot(0,pi*.5-angle,0)*CF(0,0,10.43)
            landscape("Granite curb",f,V(.613,.93+.061*math.sin(i*2.13),.91))
        end
        atVerge(223,z-side*13.2,2,cairn,.13*side)
        atVerge(251,z-side*3.69,2,cairn,-.17*side)
        atVerge(248,z+side*9.55,1,cover,"Bracken",.39,V(1.25,1.4,1.08))
        atVerge(219,z-side*12.97,1,cover,"Bracken",-.45,V(1.24,1.35,1.12))
        atVerge(244,z+side*10.46,.32,cover,"Cornice",.53*side,V(.84,.83,.89))
    end
end



-- Small stands on the blocked rim of the arena and both vendor courts.
-- Keep the two duel starts, the central inscription and all gates open.
local function rimGrove(x,z,angle,scale,level)
    local f=CF(x,level,z)*rot(0,angle,0)
    local t=math.sin(.31*x+.13*z)
    local function place(name,u,w,yaw,sx,sy,sz)
        landscape(name,f*CF(u*scale,0,w*scale)*rot(0,yaw,0),V(sx,sy,sz)*scale)
    end
    place("Cornice",0,0,.14,1.33,1.45,1.32)
    place("Scree",1.71,.47,.91+t,1.07,1.19+.42*t,1.07)
    place("Rime fir",-2.63,-.38,1.2+t,1.08,1.27+.12*t,1.04)
    if t<.49 then
        place("Blue spruce",-5.26,.61,-.27,.68,.75,.64)
    end
    if t>-.39 then
        place("Frost bloom",3.11,2.48,.22,.49,.617,.52)
    end
    place("Bracken",-.9,2.7,.62,1.08,1.22,.96)
end

local function winterRim()
    for _,r in {
        {-12,30,.042,1.36,3.34},{11,31,.07,.86,3.06},{59,29,.025,1.49,3.23},
        {-41,73,pi*.5,1.24,3.27},{-41,96,pi*.5,.86,3.18},{-40,111,pi*.5,1.08,3.76},
        {92,64,-pi*.5,.94,3.43},{88,78,-pi*.5,1.47,3.08},{92,113,-pi*.5,1.05,3.33},
        {-18,147,pi,1.22,3.21},{-3,146,pi,.75,3.04},{34,146,pi,1.18,3.16},{55,145,pi,.82,3.51},
    } do
        detail(r[1],r[2],rimGrove,r[3],r[4],r[5])
    end

end

local pavers={}
local function road(x,z,x2,z2,wide,sun)
    local dx,dz=x2-x,z2-z
    local length=math.sqrt(dx*dx+dz*dz)
    local cx,cz=dx/length,dz/length
    local angle=math.atan2(-dz,dx)
    local tint=if sun then rgb(128,119,123) else rgb(121,119,132)
    local width=if wide then 18 else 7.6
    Surface.road(x,z,cx,cz,length,width,wide,not wide and Art.has("Settled snow"))
    local count=math.max(1,math.floor(length/(if wide then 9 else 6)))
    local size=length/count
    local frame=CF((x+x2)*.5,if wide then .012 else -.027,(z+z2)*.5)*rot(0,angle,0)
    if wide then
        part("Cobbled way",frame,length,.18,width,tint,M.SmoothPlastic)
        local path=frame*CF(0,.09,0)
        if Art.has("Rose relief") then paving(path,length,width,if sun then 1 else 2)
        else table.insert(pavers,{path,length,width,if sun then 1 else 2}) end
    elseif not Relief.trail(target,frame*CF(0,.027,0),length,width,sun) then
        part("Snow ribbon",frame,length,.155,width*.774,rgb(187,209,226),M.Snow)
        for _,side in {-1,1} do
            local shoulder=frame*CF(0,0,side*width*.4)*rot(0,if side>0 then pi else 0,0)
            part("Ribbon edge",shoulder,length,.151,width*.19,frost,M.Snow,"WedgePart")
        end
    end
    for side=-1,1,2 do
        if wide then
            local edge=frame*CF(0,.12,side*width*.5)
            part("Packed shoulder",edge*CF(0,-.067,side*.68),length,.105,1.94,rgb(117,121,145),M.SmoothPlastic)
            local segments=math.ceil(length/4.6)
            for k=1,segments do
                local g=math.sin(k*123.7+z+side)
                local f=edge*CF((k-.5)*length/segments-length*.5,.086+.036*g,.055*g)*rot(0,.028*g,.017*g)
                local p=f.Position
                if not Art.has("Granite curb") and math.abs(p.X-237)<9.7
                    and (math.abs(p.Z-265)<9.7 or math.abs(p.Z+87)<9.7) then continue end
                local weather=math.sin(z+side*3+k*.787)
                local granite=rgb(127,123,132):Lerp(frost,.189+.107*g+.079*weather)
                if Art.has("Granite curb") then
                    local base=edge*CF((k-.5)*length/segments-length*.5,-.133,side*(1.013+.025*g))
                    local facing=if side<0 then pi else 0
                    landscape("Granite curb",base*rot(0,facing+.017*g,.011*g),
                        V((length/segments-.043)/4.35,.92+.11*g+.047*weather,1+.082*weather),
                        rgb(234,236,244):Lerp(snow,.48+.46*g))
                else
                    part("Chamfer",f*rot(0,if side>0 then pi else 0,0),
                        length/segments-.077,.588+.049*g,1.31,granite,M.Slate,"WedgePart",true)
                end
                if weather>.674 and Art.has("Cornice") then
                    local shelf=f*CF(0,-.105,side*(3.29+.26*g))*rot(0,.17*g,0)
                    landscape("Cornice",shelf,V(.671+.163*g,.89+.32*g,.718))
                elseif weather>.91 then
                    local cap=f*CF(0,.127,side*.407)*rot(0,.095*side,0)
                    landscape("Powder bank",cap,V(3.6+.77*g,.205+.049*g,1.98))
                end
            end
        end
        local along=6
        while along<length-5 do
            local offset=side*(width*.5+rand(2.56,3.68))
            local a,b=x+cx*along-cz*offset,z+cz*along+cx*offset
            if Terrain.walkable(a*16,-b*16) then
                local size=rand(5,12)
                vergeDetail(a,b,bank,size,angle+rand(-.068,.068))
                local phase=math.sin(a*1.82+b*3.5)
                if phase>.12 and along>19 and along<length-19 then
                    vergeDetail(a-cz*side*1.8,b+cx*side*1.8,verge,angle,side,phase)
                end
                if wide and phase>.28 then
                    vergeDetail(a-cz*side*1.51,b+cx*side*1.51,cover,"Bracken",angle+phase,V(1,1.38,1))
                elseif phase<-.46 then
                    vergeDetail(a,b,outcrop,.46-.19*phase,angle)
                elseif phase<-.18 or (not wide and phase>.58) then
                    vergeDetail(a,b,cover,"Bracken",angle+2.4*phase,V(.74,.89,.69))
                end
                if wide and rand(0,1)<.34 then
                    local n=rand(.86,1.12)
                    if phase<.19 then vergeDetail(a,b,shrub,n,angle) end
                end
            end
            along+=rand(8,19)
        end
    end
    for k=0,count-1 do
        local tx,tz=x+(k+.5)*size*cx,z+(k+.5)*size*cz
        if wide and k>2 and k<count-3 and k%5==2 then
            detail(tx,tz,wayMark,angle,sun)
        elseif not wide and k%10==5 and k<count-3 then
            local f=CF(tx,.073,tz)*rot(0,angle,0)*CF(0,0,if k%20==5 then 2.59 else -2.59)
            Surface.block(f.Position.X,f.Position.Z,1,1)
            jewel("Wayfinder",f,.97,.143,rgb(115,137,158),M.Slate)
            jewel("Chisel cut",f*CF(0,.085,0),.48,.056,rgb(188,207,216),M.Metal)
        end
    end
end

local function flag(x,z,scale,angle,col)
    local f=CF(x,0,z)*rot(0,angle,0)
    jewel("Plinth",f*CF(0,.45,0),2.9,.9,basalt,M.Slate)
    jewel("Gilt foot",f*CF(0,1.15,0),1.76,.53,brass,M.Metal)
    cylinder("Standard",f*CF(0,6.12*scale,0),.48,12.16*scale,rgb(108,70,43),M.Wood)
    jewel("Gilded finial",f*CF(0,12.41*scale,0),.84,1.12,gold,M.Metal)
    banner(f*CF(0,8.12*scale,.32),4.1*scale,col==gold)
end

local function tuft(x,z,n,angle,col)
    if landscape("Winter heath",CF(x,0,z)*rot(0,angle,0),V(.64*n,1.08*n,.81*n))~=nil then return end
    for i=-1,1 do
        local stem=CF(x,0,z)*rot(0,angle,-.52*i)*CF(0,.55*n,0)
        orb("Ice reed",stem,.24*n,(1.43-.31*math.abs(i))*n,.19*n,col,M.Grass)
    end
end

local function surf(x,z,scale,angle)
    local c=CF(x,.08,z)*rot(0,angle,0)
    for i=1,3 do
        local sh=part("Frost ripple",c*CF(i*1.23,0,i*.9),2.4+i,.085,.35,frost,M.Glass)
        sh.Transparency=.18
    end
end

-- The eight live o007 actors sit inside the corner bastions. Their
-- weapons, damage state and targeting remain entirely actor-owned.
local function stronghold(x,z,sun)
    local ashlar=if sun then rgb(169,161,145) else rgb(81,80,115)
    local pale=if sun then rgb(222,208,173) else rgb(149,147,186)
    local trim=if sun then brass else rgb(145,185,218)
    local tile=if sun then sapphire else violet
    local glow=if sun then sunlit else azure
    local origin=CF(x,0,z)
    local function curtain(f,length,h,bottom)
        part("Bonded masonry",f*CF(0,(h+bottom)/2,0),length,h-bottom,3.7,ashlar,M.Brick,nil,true)
        part("Foundation course",f*CF(0,bottom+.59,0),length,1.18,4.45,basalt,M.Slate,nil,true)
        part("Cordon",f*CF(0,h-1.49,0),length,.54,4.13,trim,M.Metal)
        part("Wall walk",f*CF(0,h-.44,0),length,.94,4.63,pale,M.Slate,nil,true)
        part("Frost line",f*CF(0,h+.085,0),length,.13,4.49,snow,M.Snow)
        local n=math.floor(length/3.6)
        for j=1,n do
            local a=f*CF(length*((j-.5)/n-.5),h,1.21)
            part("Merlon",a*CF(0,1,0),2,2,1.92,pale,M.Brick,nil,true)
            part("Snow cap",a*CF(0,2.08,0),2.14,.21,2.06,snow,M.Snow)
            part("Corbel",a*CF(0,-1.64,.91),1.03,1.61,.56,pale,M.Slate)
        end
    end
    for _,s in {-1,1} do
        for _,t in {-1,1} do
            local f=origin*CF(s*15,0,t*20)
            cylinder("Bastion footing",f*CF(0,.88,0),14,2,basalt,M.Slate)
            cylinder("Guard bastion",f*CF(0,7.83,0),12.52,12.1,ashlar,M.Brick)
            cylinder("Battered plinth",f*CF(0,2.04,0),13.24,.7,pale,M.Slate)
            cylinder("Gilded stringcourse",f*CF(0,12.64,0),13.07,.48,trim,M.Metal)
            cylinder("Guard platform",f*CF(0,13.79,0),13.9,1.25,pale,M.Slate)
            cylinder("Snow rim",f*CF(0,14.46,0),13.78,.15,snow,M.Snow)
            for j=0,9 do
                local radial=f*rot(0,j*pi/5,0)
                part("Crown",radial*CF(0,15.4,5.91),2.13,1.85,1.78,pale,M.Brick,nil,true)
                if j%2==0 then
                    part("Arrow slit",radial*CF(0,8,6.24),.68,3,.22,ink,M.Slate)
                    part("Torch slit",radial*CF(0,8,6.37),.24,2,.08,glow,M.Neon)
                end
            end
        end
        local flank=origin*CF(0,0,s*20)*rot(0,if s==1 then 0 else pi,0)
        curtain(flank,19,10,0)
        for _,t in {-1,1} do
            part("Buttress",flank*CF(t*5,4.54,1.95),1.64,9.08,1.78,pale,M.Brick,nil,true)
        end
        banner(flank*CF(0,5.69,2.05),3.22,sun)
    end
    local rear=origin*CF(-15,0,0)*rot(0,-pi/2,0)
    curtain(rear,29,12,0)
    for _,s in {-1,1} do
        banner(rear*CF(s*7,7.1,2.11),3.62,sun)
    end
    -- East entry. The lane passes beneath the bridge. The inner h00M
    -- stands eight studs forward of the Heart, behind this facade.
    local gate=origin*CF(15,0,0)*rot(0,pi/2,0)
    curtain(gate,29,14,10)
    for _,s in {-1,1} do
        local pier=gate*CF(s*12.59,0,0)
        part("Gate jamb",pier*CF(0,5,0),4.9,10,5.6,pale,M.Brick,nil,true)
        part("Jamb footing",pier*CF(0,.8,0),5.6,1.6,6.23,basalt,M.Slate)
        part("Impost",pier*CF(0,9.69,0),5.32,1.02,6.06,trim,M.Metal)
        banner(pier*CF(0,5.94,3),3.08,sun)
        part("Arch spring",gate*CF(s*9.9,9.9,0)*rot(0,0,-s*pi/4),3.21,3.21,4.23,pale,M.Slate,nil,true)
    end
    part("Shield",gate*CF(0,12.34,2.49)*rot(0,0,pi/4),4.6,4.6,.61,trim,M.Metal)
    part("Enamel",gate*CF(0,12.34,2.86)*rot(0,0,pi/4),4.02,4.02,.26,tile,M.SmoothPlastic)
    device(gate*CF(0,12.34,3.05),4.36,sun,tile)
end

local function halls()
    -- Dressing on the teleport rooms stays below feet and away from vendors.
    for team=1,2 do
        local sun=team==1
        local area=Layout.homes[team]
        local cx,cy=Layout.center(area)
        local x,z=cx/16,-cy/16
        local side=(area[3]-area[1])/16
        local edge=side/2-.75
        local col=if sun then gold else azure
        local stone=if sun then rgb(123,132,151) else rgb(82,96,134)
        Surface.block(x,z,side,side)
        part("Court",CF(x,.01,z),side,.18,side,stone,M.SmoothPlastic)
        -- Tile the entire square above the highest snow crest.
        paving(CF(x,.10,z),side,side,team)
        for sign=-1,1,2 do
            local dz=z+sign*edge
            part("Arcade trim",CF(x,.239,dz),side,.081,.72,brass,M.Metal)
            part("Inner thread",CF(x,.246,dz-sign*1.1),side-2,.069,.22,col,M.Metal)
            part("Arcade trim",CF(x+sign*edge,.238,z),.65,.081,side,brass,M.Metal)
            for _,dx in {-edge,edge} do detail(x+dx,dz,beacon,.71,pi/4,col) end
        end
        -- Long citadel paved apron and home border.
        local hz=if sun then 280 else -104
        Surface.block(-280,hz,21,21)
        detail(-280,hz,rose,18,col,.143,pi/4)
        detail(-280,hz,stronghold,sun)
        for _,side in ipairs({-1,1}) do
            detail(-304,hz+side*32,flag,1,0,col)
            detail(-247,hz+side*29,beacon,.79,pi/4,col)
        end
    end
end

-- The rear wall, stairs and keeps all sit outside the original selection cells.
-- Local +Z faces the court. The side-wall pieces rotate around the same origin.
local function wall(x,z,angle,length,height)
    local f=CF(x,0,z)*rot(0,angle,0)
    local count=math.max(1,math.floor(length/7))
    local stride=length/count
    part("Curtain wall",f*CF(0,height*.5,0),length,height,4.1,stone,M.Brick,nil,true)
    part("Chamfered base",f*CF(0,.69,0),length,1.38,5.01,limestone,M.Slate,nil,true)
    part("Stringcourse",f*CF(0,height-.22,0),length,.92,4.64,limestone,M.Slate)
    for i=1,count do
        local localX=(i-.5)*stride-length*.5
        local merlon=f*CF(localX,height+1.49,0)
        part("Merlon",merlon,stride*.53,3,4.35,limestone,M.Brick,nil,true)
        part("Coping",merlon*CF(0,1.51,0),stride*.59,.69,4.73,stone,M.Slate,nil,true)
        orb("Settled snow",merlon*CF(0,1.95,0),stride*.67,1.47,5.34,snow,M.Snow)
        if i%2==0 then
            part("Dressed stone",f*CF(localX,height*.52,2.08),stride*.64,1.46,.18,limestone,M.Brick)
        end
    end
end

local function turret(x,z,h,r)
    local f=CF(x,0,z)
    for _,course in ipairs({
        {h*.5,r*2,h,stone,M.Brick},
        {1,r*2+.94,2,limestone,M.Slate},
        {h*.55,r*2+.65,.68,limestone,M.Slate},
        {h-2.37,r*2+.68,.94,limestone,M.Slate},
        {h-.84,r*2+1.78,2.27,limestone,M.Brick},
        {h+.36,r*2+2.12,.6,snow,M.Snow},
    }) do
        cylinder("Keep",f*CF(0,course[1],0),course[2],course[3],course[4],course[5])
    end
    for i=0,9 do
        local a=f*rot(0,i*pi/5,0)
        local m=a*CF(0,h+1.93,r-.52)
        part("Battlement",m,r*.348,2.92,2.63,stone,M.Brick,nil,true)
        orb("Snow ledge",m*CF(0,1.48,0),r*.425,.97,3.32,snow,M.Snow)
        if i%2==0 then
            local slit=a*CF(0,h*.72,r)
            part("Window arch",slit,1.58,h*.208,.27,limestone,M.Slate)
            part("Arrow loop",slit*CF(0,.06,.14),.86,h*.168,.22,ink,M.SmoothPlastic)
            part("Window sill",slit*CF(0,-h*.097,.24),1.94,.5,.62,frost,M.Snow)
        end
    end
end

local function stoneDoor(x,z,sun)
    local f=CF(x,0,z)
    local oak=rgb(82,48,37)
    local warm=if sun then rgb(116,70,42) else rgb(67,47,100)
    for i=0,10 do
        local tread=f*CF(0,.27+i*.53,15-i*1.42)
        part("Castle stair",tread,23,.59,1.54,limestone,M.Pavement,nil,true)
        part("Step edge",tread*CF(0,.239,.72),23,.138,.18,frost,M.Slate)
    end
    local arch=f*CF(0,5.9,0)
    part("Portico",arch*CF(0,9.4,-3.6),27,31,6.5,stone,M.Brick,nil,true)
    part("Lintel",arch*CF(0,22.4,0),28.5,1.48,2.34,limestone,M.Slate,nil,true)
    part("Cornice",arch*CF(0,23.42,0),29,1,2.64,snow,M.Snow)
    for i=-3,3 do
        local m=arch*CF(i*4,25.04,-.31)
        part("Crown",m,2.47,3.08,3.24,limestone,M.Brick,nil,true)
        orb("Crown snow",m*CF(0,1.51,0),3.05,.97,3.68,snow,M.Snow)
    end
    -- Individually fitted oak boards under a ring of radial voussoirs.
    for i=0,17 do
        local dx=(i-8.5)*.86
        local h=10.36+math.sqrt(64-dx*dx)
        part("Oak door",arch*CF(dx,h*.5,.06),.83,h,.54,if i%3==0 then oak else warm,M.Wood,nil,true)
    end
    for i=0,14 do
        local key=arch*CF(0,10.49,.32)*rot(0,0,(i-7)*pi/15)*CF(0,8.6,0)
        part("Arch stone",key,1.88,if i==7 then 3.4 else 2.42,1.61,if i==7 then brass else limestone,M.Slate,nil,true)
    end
    for side=-1,1,2 do
        part("Gate pier",arch*CF(side*8.61,5.22,.38),2.43,10.46,1.84,limestone,M.Brick,nil,true)
        part("Door edge",arch*CF(side*.214,8.92,.49),.25,17.87,.21,brass,M.Metal)
        for _,h in ipairs({2.1,6.1}) do
            part("Hinge strap",arch*CF(side*4.06,h,.56),6.54,.39,.28,brass,M.Metal)
            orb("Hinge",arch*CF(side*6.72,h,.78),.58,.65,.42,gold,M.Metal)
        end
        for k=0,4 do
            local h=1.2+k*1.13
            part("Balustrade",f*CF(side*12.33,h*.5,14.1-k*3.16),2.43,h,3.27,limestone,M.Brick,nil,true)
        end
        torch(f*CF(side*12.24,0,14.4),true)
        torch(f*CF(side*12.24,5.31,1.74),false)
        banner(f*CF(side*20.4,14.3,-.13),8.47,sun)
    end
    device(arch*CF(0,11.63,.85),10.32,sun,warm)
end

local function fortSegment(x,z,angle,sun)
    local f=CF(x,0,z)*rot(0,angle,0)
    part("Standard tower",f*CF(0,7,0),7.51,14,6.37,stone,M.Brick,nil,true)
    part("Tower crown",f*CF(0,13.86,0),8.32,1.47,7.12,limestone,M.Slate,nil,true)
    orb("Tower snow",f*CF(0,14.81,0),9.45,1.44,7.65,snow,M.Snow)
    banner(f*CF(0,8.95,3.58),5.3,sun)
end

local function court(x,z,sun)
    local gateX=x+16
    local back=z-76
    -- The court is a single continuous cobbled surface beneath all hero rings.
    paving(CF(x,.045,z),160,120,if sun then 1 else 2)
    if not Relief.rings(target,x,z+10,sun) then
        rose(x,z+10,16,if sun then gold else azure,.071,pi/8)
    end
    Surface.block(x,z,160,120)
    part("Courtyard",CF(x,-.19,z),160,.47,120,rgb(139,136,144),M.SmoothPlastic)
    for side=-1,1,2 do
        local sx=x+side*82
        local angle=-side*pi/2
        for lane=-1,1 do
            local sz=z+lane*40
            detail(sx,sz,wall,angle,40,8.4)
            detail(sx,sz,fortSegment,angle,sun)
            detail(sx-side*3.7,sz-3.6,shrub,1.38,.42)
            detail(sx-side*6,sz+5.6,drift,9.81,.62)
        end
        for i=0,9 do
            local sz=z-54+i*12
            detail(sx-side*3,sz,drift,12.4,pi/2)
        end
        detail(sx,z-60,turret,16,5.18)
        detail(sx,z+57,turret,11,4.27)
        detail(x+side*64,z+62,wall,0,36,4.82)
        detail(x+side*37,z-62,fortSegment,0,sun)
        detail(x+side*54,z-56,shrub,1.38,.28)
        detail(x+side*57,z-61,drift,12.6,.12)
        detail(gateX+side*29,back-3,turret,32.65,7.61)
        detail(gateX+side*19.6,back-2.81,wall,0,15.8,23.3)
        detail(gateX+side*39,back-13,turret,39.2,6.85)
        detail(gateX+side*44,back-5,wall,0,23.2,17.8)
    end
    detail(gateX,back,stoneDoor,sun)
    detail(x-39,z-63,wall,0,86,8.49)
    detail(x+56,z-63,wall,0,52,8.49)
    for i=0,8 do
        local a=x-78+i*19.18
        if math.abs(a-gateX)>27 then
            detail(a,back+4,drift,13.4,.42)
            detail(a,back+5,pine,1.79+(i%3)*.28,i*1.7)
        end
    end
    -- Snow gathers against the enclosing walls, leaving the walk-on circles clear.
    for _,side in {-1,1} do
        for i=0,8 do
            local a=x+side*(75.8+.62*math.sin(i))
            local b=z-50+12*i
            detail(a,b,drift,13.6,pi/2)
            if i%2==0 then detail(a,b,shrub,1.74,.43*i) end
        end
    end
    for i=0,15 do
        local a=x-74+i*9.8
        local b=z-57+.63*math.sin(i*3.67)
        detail(a,b,drift,12.7+.99*math.cos(i),.13*math.sin(i))
        if i%3==0 then detail(a,b+1.5,shrub,1.62,.86*i) end
        if i%3==1 then detail(a,b+.5,outcrop,1.04,.5*i) end
    end
    for i=0,26 do
        local dz=rand(-51,53)
        local dx=rand(32,75)*(if i%2==0 then 1 else -1)
        local width,a=rand(2.6,7.1),rand(0,pi)
        local side=if dx>0 then 1 else -1
        local lip=78-width*.28+math.cos(a)
        detail(x+side*lip,z+dz,drift,width+3,pi/2+.14*math.sin(a))
    end
end

-- Timber posts, low rails and gilded oil lamps flank the open road.
local function roadside(x,z,angle)
    local f=CF(x,0,z)*rot(0,angle,0)
    local timber=rgb(120,86,65)
    for i=-2,2 do
        local post=f*CF(i*3.74,0,0)
        part("Fence post",post*CF(0,1.12,0),.84,2.28,.82,timber,M.SmoothPlastic,nil,true)
        orb("Snow cap",post*CF(0,2.24,0),1.04,.43,1.01,frost,M.SmoothPlastic)
    end
    part("Rail",f*CF(0,1.39,-.15),15.71,.64,.56,timber,M.SmoothPlastic)
    if math.sin(x*.241+z*.714)>.24 then
        -- Small fallen trunks lie against the existing rail, inside its length.
        local bed=f*CF(-3.68,.455,-.73)*rot(0,-.098,.042)
        local log=part("Fallen cedar",bed,6.04,.862,.862,rgb(95,65,48),M.Wood,nil,true)
        log.Shape=Enum.PartType.Cylinder
        local endgrain=part("Cut end",bed*CF(3.024,0,0),.054,.676,.676,rgb(193,148,91),M.Wood)
        endgrain.Shape=Enum.PartType.Cylinder
        landscape("Powder bank",bed*CF(-.46,.37,0),V(3.22,.226,1.07))
        landscape("Winter heath",f*CF(-1.32,.079,-.86),V(.52,.68,.47),rgb(247,194,118))
    end
    local a=f*CF(9.3,0,0)
    cylinder("Oak lamp",a*CF(0,3.4,0),.79,7.21,timber,M.Wood)
    cylinder("Gilt foot",a*CF(0,.73,0),1.48,1.41,brass,M.Metal)
    cylinder("Lantern",a*CF(0,6.85,0),2.45,.45,brass,M.Metal)
    local glow=cylinder("Lantern glass",a*CF(0,8,0),1.89,2.12,rgb(255,195,93),M.Neon)
    for j=0,3 do
        part("Frame",a*rot(0,j*pi/2,0)*CF(0,8,.94),.32,2.18,.32,brass,M.SmoothPlastic)
    end
    cylinder("Lamp crown",a*CF(0,9.16,0),2.58,.44,brass,M.Metal)
    orb("Cap",a*CF(0,9.4,0),2.21,1.28,2.23,gold,M.Metal)
    jewel("Finial",a*CF(0,10.19,0),.59,.92,brass,M.Metal)
    light(glow,rgb(255,126,36),17.6,1.74)
end

local function avenues()
    for _,r in ipairs(laneSegments) do road(table.unpack(r)) end
    -- Use the same fitted paving on every deferred segment.
    for _,r in ipairs(pavers) do paving(table.unpack(r)) end
    table.clear(pavers)
    for _,r in ipairs({
        {237,265,16,gold},{237,-87,16,azure},
        {237,84,18,ice},{193,84,9,ice},{279,84,9,ice},{193,225,8,gold},
        {193,-49,8,azure},{279,289,8,gold},{279,-111,8,azure},
    }) do
        local span=if r[3]<10 then r[3]*.32 else math.min(10.4,r[3]*.56)
        if r[1]==237 and (r[2]==265 or r[2]==-87) then span=9.53 end
        Surface.block(r[1],r[2],2*span,2*span)
        detail(r[1],r[2],rose,r[3],r[4],.139,pi/4)
    end
    forestEdges()
    winterRim()
    -- Landmarks flank the lanes, leaving all three travel lines visible.
    for _,x in ipairs({-188,-100,-12,76,164}) do
        for _,r in ipairs({{315,gold},{-139,azure}}) do
            detail(x,r[1],flag,1,.23,r[2])
            detail(x+5,r[1],outcrop,.74,.41)
        end
    end
    for _,x in ipairs({-145,-61,24,103,176}) do
        for _,r in ipairs({{298,1},{-122,-1}}) do
            local z,sign=r[1],r[2]
            detail(x,z,roadside,if sign==1 then 0 else pi)
            detail(x-6,z+sign*3,shrub,.94,.24)
            detail(x+1,z+sign*2,drift,9.1,.14)
        end
    end
    for _,z in ipairs({-28,54,116,197}) do
        for _,x in ipairs({214,259}) do
            detail(x,z,roadside,if x==214 then pi/2 else -pi/2)
            detail(x+1,z-4,shrub,1.14,.17)
            detail(x,z+5,drift,7.4,pi/2)
        end
    end
    local r=Layout.regions.DuelArea
    local x,z=(r[1]+r[3])/32,-(r[2]+r[4])/32
    local w,d=(r[3]-r[1])/16,(r[4]-r[2])/16
    part("Duel ice",CF(x,.04,z),w,.08,d,frost,M.Glacier)
    for _,side in {-1,1} do
        part("Boundary",CF(x,.25,z+side*(d/2+1)),w+4,.5,2,brass,M.Metal)
        part("Boundary",CF(x+side*(w/2+1),.25,z),2,.5,d,brass,M.Metal)
        for _,edge in {-1,1} do
            detail(x+edge*(w/2+1),z+side*(d/2+1),beacon,.8,pi/4,ice)
        end
    end
    disk("Duel circle",x,z,.09,d*.88,brass,M.Metal)
    disk("Frost inlay",x,z,.102,d*.86,rgb(170,204,220),M.Glacier)
    Surface.block(x,z,w,d)
    detail(x,z,rose,20.5,ice,.107,0)
    -- These are arrivals only. The existing Return pads remain the exits.
    for _,key in {"LightTel_Copy","DarkTel_Copy"} do
        local ax,ay=Layout.center(Layout.regions[key])
        detail(ax/16,-ay/16,rose,9,key=="LightTel_Copy" and gold or azure,.32,0)
    end
    court(-224,-260,true)
    court(8,-260,false)
end

local function ornaments()
    require(script.Parent:WaitForChild("SnowCarving")).place(Art,target,Surface)
    -- Anchor the long northern inscription in the existing snow shelf.
    for _,r in {{-147,-178,.71,1.46},{-130,-182,.53,.17},{38,-179,.78,2.24},{55,-176,.47,.71}} do
        local f=CF(r[1],0,r[2])*rot(0,r[4],0)
        landscape("Scree",f,V(1.86,1.31,1.41)*r[3])
        landscape("Cornice",f,V(1.64,.86,1.39)*r[3])
    end
    for i=1,#Data.DTg5,4 do lockGate(Data.DTg5[i],Data.DTg5[i+1]) end
    for _,r in ipairs({
        {"WTst",pine},{"AWfs",surf},
        {"NWsd",crystal},{"LOtz",beacon,ice},{"LOo1",flag,azure},{"LOh1",flag,gold},
    }) do
        local rows=Data[r[1]]
        for i=1,#rows,4 do
            local a=if r[1]=="WTst" then rand(-pi,pi) else rows[i+3]
            if r[1]=="LOo1" or r[1]=="LOh1" then a=.08 end
            if Layout.zone(rows[i]*16,-rows[i+1]*16)==0 then
                detail(rows[i],rows[i+1],r[2],rows[i+2],a,r[3])
            end
        end
    end
    for k=1,1900 do
        local x,z=rand(-316,316),rand(-315,324)
        if not Terrain.walkable(x*16,-z*16) or Layout.zone(x*16,-z*16)~=0 then continue end
        local battlefield=(z>-148 and z<36 or z>142) and (z<-44 or z>221 or x>165 or x< -245)
        if not battlefield then continue end
        local sun=z>=84
        local edge=not Terrain.walkable((x+8)*16,-z*16) or not Terrain.walkable(x*16,-(z+8)*16)
            or not Terrain.walkable((x-8)*16,-z*16) or not Terrain.walkable(x*16,-(z-8)*16)
        if edge and rand(0,1)<.45 then
            detail(x,z,tuft,rand(.5,1.2),rand(0,pi),if sun then rgb(120,145,143) else rgb(148,137,158))
        else
            if edge then vergeDetail(x,z,drift,rand(4,10),rand(-1.55,1.55)) end
        end
    end
    for k=0,25 do
        local x=-315+k*25
        local n=rand(.5,1.2)
        detail(x,335,crystal,n,rand(-pi,pi))
        detail(x,-159,crystal,n,rand(-pi,pi))
    end
    -- Wind-scoured outer rock silhouettes behind the playable boundary.
    for k=0,27 do
        local t=-378+28*k
        for _,v in ipairs({{t,371},{t,-370},{-369,t},{372,t}}) do
            local h=rand(9,34)
            local f=CF(v[1],h*.22,v[2])*rot(.16,rand(0,pi),rand(-.28,.28))
            local w=rand(16,33)
            if Art.has("Scree") then
                local mountain=CF(v[1],-.84,v[2])*rot(0,.31*k+v[1]*.012,0)
                landscape("Scree",mountain,V(w*.208,h*.244,w*.203),rgb(212,226,246))
                landscape("Scree",mountain*CF(w*.32,-1.09,5)*rot(0,1.87,0),
                    V(w*.141,h*.143,w*.144),rgb(189,211,237))
                continue
            end
            if landscape("Basalt",f*CF(0,-h*.25,0),V(w*.69,h,w*.81))~=nil then continue end
            for j=0,1 do
                local wall=f*rot(0,j*pi,0)*CF(0,0,-.32*w)
                part("Crest facet",wall,w,h,w*.64,dusk,M.Slate,"WedgePart",true)
                part("Crest frost",wall*CF(0,h*.366,w*.203),w*1.01,h*.323,w*.245,frost,M.Snow,"WedgePart")
            end
        end
    end
end

local function flurry()
    local cloud=part("Flurry",CF(0,31,0),144,.1,122,frost)
    cloud.Transparency=1
    local snow=Instance.new("ParticleEmitter")
    snow.Color=ColorSequence.new(frost)
    snow.Size=NumberSequence.new(.28,.21)
    snow.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.22,.52),
        NumberSequenceKeypoint.new(.72,.63),NumberSequenceKeypoint.new(1,1),
    })
    snow.Rate,snow.Speed,snow.Lifetime=22,NumberRange.new(5.6,7.8),NumberRange.new(3.3,4.15)
    snow.LightEmission,snow.LightInfluence=.11,.38
    snow.SpreadAngle=Vector2.new(12,9)
    snow.Acceleration=V(.72,-.22,.25)
    snow.EmissionDirection=Enum.NormalId.Bottom
    snow.Parent=cloud
    return cloud,snow
end

local function loadNearby(cloud,flakes)
    local pending,elapsed={},1
    resetForest=function()
        table.clear(vents)
        table.clear(pending)
        elapsed=1
        for _,chunk in chunks do
            if chunk.folder then chunk.folder:Destroy() chunk.folder=nil end
        end
        flakes:Clear()
        flakes.Speed=if verdant then NumberRange.new(.7,1.6) else NumberRange.new(5.6,7.8)
        flakes.Acceleration=if verdant then V(.46,.13,-.28) else V(.72,-.22,.25)
        flakes.EmissionDirection=if verdant then Enum.NormalId.Top else Enum.NormalId.Bottom
        flakes.LightEmission=if verdant then .83 else .11
        flakes.Color=ColorSequence.new(frost)
    end
    resetForest()
    local conn
    conn=RunService.Heartbeat:Connect(function(dt)
        if not root.Parent then conn:Disconnect() return end
        elapsed+=dt
        local camera=workspace.CurrentCamera
        if not camera then return end
        if elapsed>=.18 then
            elapsed=0
            local cameraFrame=camera.CFrame
            local ray=cameraFrame.LookVector
            local dist=math.clamp(cameraFrame.Position.Y/math.max(.2,-ray.Y),40,240)
            local focus=cameraFrame.Position+ray*dist
            if verdant then breathe(focus) end
            local vp=camera.ViewportSize
            local half=dist*math.tan(math.rad(camera.FieldOfView*.5))
            -- Low selection cameras can see well beyond the floor focal point.
            local slope=math.max(.45,-ray.Y)
            local farScale=math.clamp(.81/slope,1.36,1.68)
            local rx=math.max(84,half*vp.X/math.max(1,vp.Y)*farScale+39)
            local rz=math.max(74,half*farScale/slope+39)
            if focus.Z< -175 then rz=math.max(192,rz) end
            -- Field uses a roll-free lookAt. Rotate the sightline broad
            -- phase to the world bounds of the camera-relative rectangle.
            local right=cameraFrame.RightVector
            local ax,az=math.abs(right.X),math.abs(right.Z)
            clearView(cameraFrame.Position,focus,rx*ax+rz*az,rx*az+rz*ax)
            cloud.CFrame=CF(focus.X,if verdant then .31 else 27,focus.Z)
            if verdant then
                flakes.Color=ColorSequence.new(if blight(focus.X,focus.Z) then rgb(133,255,61) else rgb(255,231,102))
            end
            -- Fade only decorative snowfall at wide zoom. Never hide models or units.
            local rate=math.round(22-17*math.clamp((half-42)/48,0,1))
            if flakes.Rate~=rate then flakes.Rate=rate end
            table.clear(pending)
            for _,c in pairs(chunks) do
                local x,z=c.x-focus.X,c.z-focus.Z
                local rear=z*right.X-x*right.Z
                local dx,dz=math.abs(x*right.X+z*right.Z),math.abs(rear)
                local limitZ=if rear>0 then math.max(73,half*1.06+39) else rz
                if dx<=rx and dz<=limitZ then
                    if not c.folder then
                        c.folder=Instance.new("Folder")
                        c.folder.Name="Winter grove"
                        c.index=1
                    end
                    if c.folder.Parent~=root then c.folder.Parent=root end
                    if c.index<=#c.items then
                        c.distance=dx*dx+dz*dz
                        table.insert(pending,c)
                    end
                elseif c.folder and (dx>rx+28 or dz>limitZ+28) then
                    c.folder:Destroy()
                    c.folder=nil
                end
            end
            table.sort(pending,function(a,b) return a.distance>b.distance end)
        end
        -- Time slicing prevents a sudden camera jump from building a forest in one frame.
        local budget=os.clock()+.0025
        while #pending>0 and os.clock()<budget do
            local c=pending[#pending]
            target=c.folder
            local item=c.items[c.index]
            item[1](table.unpack(item,2))
            c.index+=1
            if c.index>#c.items then table.remove(pending) end
        end
        target=root
    end)
end

function World.setDuel(value)
    if closed==(value==true) then return end
    closed=value==true
    Terrain.setDuel(closed)
    for _,gate in ipairs(gates) do gate.Parent=if closed then root else nil end
end


function World.setBiome(enabled:boolean)
    if verdant==enabled then return end
    verdant=enabled
    if not resetForest then return end
    resetForest()
    if enabled then
        for _,p in root:GetDescendants() do season(p) end
    else
        for p,old in winterColors do
            if p.Parent then
                p.Color,p.Material=old[1],old[2]
                if old[3] then p.TextureContent=old[3] end
                if p.Name=="Meadow soil" then p.Transparency=1 end
            end
        end
        table.clear(winterColors)
    end
end

function World.build()
    if root then return root end
    root=Instance.new("Folder")
    root.Name="Winter March"
    target=root
    Art.init()
    Pilot.prepare()
    Relief.init()
    dressScene()
    slabFields()
    avenues()
    halls()
    ornaments()
    local cloud,flakes=flurry()
    -- Both halves retain a ground surface when optional relief meshes are unavailable.
    if not Art.has("Snow silk") then
        for i=-6,5 do for j=-6,5 do
            local tile=part("Meadow soil",CF(i*64+32,-.035,j*64+32),64,.085,64,snow,M.Grass)
            tile.Transparency=if verdant then 0 else 1
        end end
    end
    local meadowDice=Random.new(92722)
    for x=-368,368,24 do
        for z=-368,368,22 do
            local a,b=x+meadowDice:NextNumber(-8,8),z+meadowDice:NextNumber(-6,6)
            if not blight(a,b) then detail(a,b,meadow,meadowDice:NextInteger(1,9999999)) end
        end
    end
    local dice=Random.new(27293)
    for x=-368,368,24 do
        for z=-368,48,22 do
            local a,b=x+dice:NextNumber(-8,8),z+dice:NextNumber(-6,6)
            if blight(a,b) then detail(a,b,rupture,dice:NextInteger(1,9999999)) end
        end
    end
    if verdant then
        for _,p in root:GetDescendants() do season(p) end
    end
    root.DescendantAdded:Connect(function(p)
        if verdant then season(p) end
    end)
    root.Parent=workspace
    loadNearby(cloud,flakes)
    return root
end

return World

