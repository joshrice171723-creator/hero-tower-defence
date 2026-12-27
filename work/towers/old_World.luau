-- A client-side winter battlefield. Only coordinates and terrain indices come
-- from the source map. All of the silhouettes here are built from primitives.
local World = {}
local Shared = game:GetService("ReplicatedStorage").Shared
local Terrain = require(Shared.TerrainData)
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
    local p=part(name,frame,w,h,d,col,mat)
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
    local cloth=if sun then sapphire else violet
    local h=w*1.57
    -- The two pointed layers sit in front of the pole.
    for i=0,1 do
        local width=w*(1-.155*i)
        local layer=f*CF(0,0,i*.101)
        local color=if i==0 then gold else cloth
        part("Standard",layer,width,h,.135,color,M.Fabric,nil,true)
        part("Swallowtail",layer*CF(0,-h*.5+.1,-.01)*rot(0,0,pi/4),width*.705,width*.705,.124,color,M.Fabric)
    end
    local bar=f*CF(0,h*.5+.13,.12)
    local rail=part("Gold crossbar",bar,w*1.32,.41,.41,brass,M.Metal)
    rail.Shape=Enum.PartType.Cylinder
    for side=-1,1,2 do
        orb("Finial",bar*CF(side*w*.68,0,0),.67,.67,.67,gold,M.Metal)
    end
    device(f*CF(0,.063*h,.252),w*.775,sun,cloth)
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

local function drift(x,z,n,angle)
    local f=CF(x,.035,z)*rot(0,angle,0)
    orb("Powder",f,n,.48,n*.61,snow,M.Snow)
    orb("Drift",f*CF(n*.44,.035,n*.10),n*.53,.37,n*.37,frost,M.Snow)
    orb("Snow tuft",f*CF(-n*.43,.04,-n*.12),n*.48,.32,n*.33,frost,M.Snow)
end

local function shrub(x,z,n,angle)
    local f=CF(x,.25,z)*rot(0,angle,0)
    for k=0,4 do
        local c=f*rot(0,k*pi*.4,0)*CF(1.1*n,.63*n,.08)*rot(.43,0,-.58)
        orb("Winter holly",c,1.71*n,2.06*n,1.37*n,if k%2==0 then spruce else pineGreen,M.SmoothPlastic)
    end
    orb("Frosted leaves",f*CF(0,1.53*n,0),n*2.42,n*.87,n*1.79,snow,M.Snow)
end

local function dressScene()
    Lighting.GeographicLatitude = 38
    Lighting.Brightness = 1.85
    Lighting.ExposureCompensation = -.35
    Lighting.GlobalShadows = true
    Lighting.EnvironmentDiffuseScale = .45
    Lighting.EnvironmentSpecularScale = .4
    Lighting.Ambient = rgb(83,91,119)
    Lighting.OutdoorAmbient = rgb(131,150,178)
    Lighting.FogColor = rgb(162,195,218)
    Lighting.FogStart, Lighting.FogEnd = 280,680
    local bloom=Instance.new("BloomEffect")
    bloom.Intensity, bloom.Size, bloom.Threshold = .09,18,1.35
    bloom.Name, bloom.Parent = "Iceglow",Lighting
    local grade=Instance.new("ColorCorrectionEffect")
    grade.Name, grade.Contrast, grade.Saturation = "Winter light",.056,.055
    grade.TintColor, grade.Parent = rgb(250,252,255),Lighting
end

-- A triangular fir is made from six right-triangle faces per tier. The apex
-- and three base vertices are shared, so each branch skirt closes cleanly.
local function pineTier(frame, r, height, col)
    local rise=V(0,height,.5*r)
    local up=rise.Unit
    for n=0,2 do
        local face=frame*rot(0,n*2*pi/3,0)*CF(0,0,-.5*r)
        for side=-1,1,2 do
            local back=V(-side,0,0)
            local center=(rise+V(side*.8660254*r,0,0))*.5
            local cf=face*CFrame.fromMatrix(center,up:Cross(back),up,back)
            part("Bough",cf,.095,rise.Magnitude,.8660254*r,col,M.SmoothPlastic,"WedgePart",true)
        end
    end
end

local function pine(x,z,scale,angle)
    -- A quiet lower tier and a white triangular crown read at tactical zoom.
    local frame=CF(x,0,z)*rot(0,angle,0)
    local shade=spruce:Lerp(pineGreen,scale-.64)
    part("Pine trunk",frame*CF(0,1.2*scale,0),1.26*scale,3.1*scale,1.26*scale,rgb(78,62,61),M.Wood,nil,true)
    pineTier(frame*CF(0,1.4*scale,0),4.45*scale,7.5*scale,shade)
    pineTier(frame*CF(0,4.65*scale,0)*rot(0,.55,0),3.3*scale,6.85*scale,pineGreen)
    orb("Pine mantle",frame*CF(0,4.68*scale,0),6.26*scale,1.6*scale,6.13*scale,snow,M.Snow)
    orb("Powdered boughs",frame*CF(0,7.86*scale,0),4.24*scale,1.42*scale,4.33*scale,frost,M.Snow)
    orb("Snow tuft",frame*CF(0,10.33*scale,0),1.95*scale,3.17*scale,1.84*scale,snow,M.Snow)
end

local function outcrop(x,z,scale,angle)
    local frame=CF(x,.63*scale,z)*rot(.1,angle,.19)
    part("Rime stone",frame,3.6*scale,2.8*scale,3.6*scale,dusk,M.Slate,nil,true)
    part("Rime",frame*CF(0,1.45*scale,0),3.68*scale,.35,3.68*scale,frost,M.Snow)
end

local function crystal(x,z,scale,angle)
    for i=-1,1 do
        local height=(if i==0 then 6.7 else 3.8)*scale
        local cf=CF(x,.15,z)*rot(0,angle,i*.34)*CF(i*.65,height*.45,0)
        local col=if i==0 then rgb(84,163,187) else rgb(80,127,162)
        jewel("Glacier",cf,1.7*scale,height,col,M.Ice)
        jewel("Frost tip",cf*CF(0,height*.5,0),1.33*scale,.74,ice,M.Neon)
    end
end

local function slabFields()
    -- Continuous snow sheet above the original walkable slabs.
    part("Snowfield",CF(0,-1.5,0),768,3,768,rgb(183,208,231),M.Snow)
    -- The bevel is entirely inside each blocked rectangle.
    local tiles=Data.slabs
    for i=1,#tiles,5 do
        local w,d,k=tiles[i+2]*2,tiles[i+3]*2,tiles[i+4]
        local x,z=tiles[i]*2-384+w*.5,384-tiles[i+1]*2-d*.5
        if k<=6 then continue
        elseif k==7 then
            part("Frozen pool",CF(x,-1.48,z),w,3,d,rgb(67,93,125),M.Glacier)
        elseif k==10 then
            part("Fir bed",CF(x,-1.45,z),w,3,d,rgb(92,143,151),M.Snow)
        elseif k==11 then
            part("Outer glacier",CF(x,-1.97,z),w,4,d,rgb(101,142,166),M.Glacier)
        else
            local h=if k==12 then 1.4 elseif w<=4 or d<=4 then 1.9 else 3.5
            part("Rampart",CF(x,h*.5-1,z),w,h+2,d,basalt,M.Slate,nil,true)
            part("Ice shelf",CF(x,h+.08,z),w-.14,.26,d-.14,if k==12 then ice else rgb(160,193,214),M.Glacier)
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
    light(glow,rgb(255,183,87),11*scale,.95)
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
    disk("Compass setting",x,z,base,r*2.09,ink,M.Slate)
    disk("Compass rim",x,z,base+.022,r*2.018,brass,M.Metal)
    disk("Compass stone",x,z,base+.041,r*1.92,basalt,M.Slate)
    disk("Inner ring",x,z,base+.064,r*1.55,col,M.SmoothPlastic)
    disk("Enamel",x,z,base+.084,r*1.49,dusk,M.Marble)
    local f=CF(x,base+.109,z)*rot(0,rotation,0)
    for i=0,7 do
        local spoke=f*rot(0,i*pi/4,0)
        local n=if i%2==0 then 1 else .72
        local c=if i%2==0 then col else rgb(203,212,213)
        local cf=spoke*CF(0,0,r*.338*n)*rot(0,pi/4,0)
        part("Rosette",cf,r*.36*n,.05,r*.36*n,c,M.SmoothPlastic)
        jewel("Tick",spoke*CF(0,.005,r*.86),r*.093,.05,c,M.SmoothPlastic)
    end
    jewel("Gem mount",f*CF(0,.042,0),r*.34,.075,ink,M.Metal)
    jewel("Heart",f*CF(0,.067,0),r*.214,.077,col,M.Neon)
end

local function wayMark(x,z,angle,sun)
    local f=CF(x,.129,z)*rot(0,angle,0)
    local col=if sun then gold else azure
    for side=-1,1,2 do
        jewel("Curb inset",f*CF(0,0,side*7.58),1.48,.055,basalt,M.Metal)
        jewel("Curb glint",f*CF(0,.026,side*7.58),.91,.055,col,M.Metal)
        part("Cross joint",f*CF(0,-.009,side*4.72),.14,.041,3.76,brass,M.Metal)
    end
    jewel("Trail rune",f,2.65,.05,basalt,M.Slate)
    jewel("Trail thread",f*CF(0,.034,0),2.13,.05,col,M.Metal)
    jewel("Trail enamel",f*CF(0,.061,0),1.64,.05,dusk,M.Marble)
end

local function road(x,z,x2,z2,wide,sun)
    local dx,dz=x2-x,z2-z
    local length=math.sqrt(dx*dx+dz*dz)
    local cx,cz=dx/length,dz/length
    local angle=math.atan2(-dz,dx)
    local tint=if sun then rgb(160,144,139) else rgb(142,135,159)
    local width=if wide then 18 else 7.6
    local count=math.max(1,math.floor(length/(if wide then 9 else 6)))
    local size=length/count
    local frame=CF((x+x2)*.5,if wide then .012 else -.027,(z+z2)*.5)*rot(0,angle,0)
    part("Cobbled way",frame,length,.18,width,tint,M.Cobblestone)
    for side=-1,1,2 do
        if wide then
            part("Stone curb",frame*CF(0,.12,side*width*.5),length,.32,.7,limestone,M.Slate)
        end
        local along=6
        while along<length-5 do
            local offset=side*(width*.5+rand(1.4,3.1))
            local a,b=x+cx*along-cz*offset,z+cz*along+cx*offset
            if Terrain.walkable(a*16,-b*16) then
                local size=rand(5,12)
                detail(a,b,drift,size,angle+rand(-.24,.24))
                if wide and rand(0,1)<.34 then detail(a,b,shrub,rand(.48,.8),angle) end
            end
            along+=rand(8,19)
        end
    end
    for k=0,count-1 do
        local tx,tz=x+(k+.5)*size*cx,z+(k+.5)*size*cz
        if wide and k>2 and k<count-3 and k%5==2 then
            detail(tx,tz,wayMark,angle,sun)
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
    local f=CF(x,0,z)*rot(0,angle,0)
    for i=-1,1 do
        local a=f*CF(i*.39*n,.58*n,0)*rot(i*.36,0,-i*.5)
        part("Sedge",a,.3*n,(1.61-.4*math.abs(i))*n,.21*n,col,M.Grass)
    end
end

local function inlaidTile(x,z,scale,angle)
    local col=if z>0 then rgb(103,163,176) else rgb(121,162,154)
    local frame=CF(x,.021,z)
    part("Mosaic",frame,3.88,.07,3.88,col,M.Marble)
    if math.floor(x+z)%12==0 then
        jewel("Inlaid star",frame*CF(0,.036,0),1.35,.05,ice,M.Metal)
    end
end

local function surf(x,z,scale,angle)
    local c=CF(x,.08,z)*rot(0,angle,0)
    for i=1,3 do
        local sh=part("Frost ripple",c*CF(i*1.23,0,i*.9),2.4+i,.085,.35,frost,M.Glass)
        sh.Transparency=.18
    end
end

local function halls()
    -- Dressing on the teleport rooms stays below feet and away from vendors.
    for team=1,2 do
        local sun=team==1
        local z=if sun then 148 else 28
        local col=if sun then gold else azure
        local stone=if sun then rgb(123,132,151) else rgb(82,96,134)
        part("Court",CF(-162,.01,z),140,.18,54,stone,M.Cobblestone)
        for sign=-1,1,2 do
            local dz=z+sign*26.35
            part("Arcade trim",CF(-162,.122,dz),137,.055,.72,brass,M.Metal)
            part("Inner thread",CF(-162,.124,dz-sign*1.1),137,.056,.22,col,M.Metal)
            for _,x in ipairs({-230,-94}) do
                detail(x,dz,beacon,.71,pi/4,col)
            end
        end
        for _,x in ipairs({-230,-94}) do
            part("Arcade trim",CF(x,.121,z),.65,.055,52,brass,M.Metal)
        end
        detail(-162,z,rose,10.7,col,.135,pi/4)
        -- Long citadel paved apron and home border.
        local hz=if sun then 280 else -104
        detail(-280,hz,rose,18,col,.143,pi/4)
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
    part("Courtyard",CF(x,-.19,z),160,.47,120,rgb(153,145,151),M.Cobblestone)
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
            detail(a,back+5,pine,1.64+(i%3)*.31,i*1.7)
        end
    end
    for i=0,26 do
        local dz=rand(-51,53)
        local dx=rand(32,75)*(if i%2==0 then 1 else -1)
        detail(x+dx,z+dz,drift,rand(1.72,6.4),rand(0,pi))
    end
end

-- Timber posts, low rails and gilded oil lamps flank the open road.
local function roadside(x,z,angle)
    local f=CF(x,0,z)*rot(0,angle,0)
    local timber=rgb(119,76,50)
    for i=-2,2 do
        local post=f*CF(i*3.74,0,0)
        part("Fence post",post*CF(0,1.12,0),.72,2.28,.7,timber,M.Wood,nil,true)
        orb("Snow cap",post*CF(0,2.24,0),.94,.31,.91,snow,M.Snow)
    end
    part("Rail",f*CF(0,1.39,-.15),15.71,.46,.47,timber,M.Wood)
    local a=f*CF(9.3,0,0)
    cylinder("Oak lamp",a*CF(0,3.4,0),.79,7.21,timber,M.Wood)
    cylinder("Gilt foot",a*CF(0,.73,0),1.48,1.41,brass,M.Metal)
    cylinder("Lantern",a*CF(0,6.85,0),2.45,.45,brass,M.Metal)
    local glow=cylinder("Lantern glass",a*CF(0,8,0),1.85,2.03,rgb(255,231,143),M.Neon)
    for j=0,3 do
        part("Frame",a*rot(0,j*pi/2,0)*CF(0,8,.94),.23,2.18,.23,brass,M.Metal)
    end
    cylinder("Lamp crown",a*CF(0,9.16,0),2.58,.44,brass,M.Metal)
    orb("Cap",a*CF(0,9.4,0),2.21,1.28,2.23,gold,M.Metal)
    jewel("Finial",a*CF(0,10.19,0),.59,.92,brass,M.Metal)
    light(glow,rgb(255,181,86),13,1.16)
end

local function avenues()
    for _,r in ipairs({
        {-273,174,-267,263,true,true},{-267,263,237,265,true,true},
        {237,265,237,84,true,true},{237,84,237,-87,true,false},
        {237,-87,-267,-87,true,false},{-267,-87,-273,3,true,false},
        {-267,263,193,225,false,true},{193,225,193,84,false,true},
        {193,84,193,-49,false,false},{193,-49,-267,-87,false,false},
        {-267,263,279,289,false,true},{279,289,279,84,false,true},
        {279,84,279,-111,false,false},{279,-111,-267,-87,false,false},
    }) do road(table.unpack(r)) end
    for _,r in ipairs({
        {237,265,16,gold},{237,-87,16,azure},
        {237,84,18,ice},{193,84,9,ice},{279,84,9,ice},{193,225,8,gold},
        {193,-49,8,azure},{279,289,8,gold},{279,-111,8,azure},
    }) do
        detail(r[1],r[2],rose,r[3],r[4],.139,pi/4)
    end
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
    -- Duel compass and the two fortified hero courtyards.
    detail(25,90,rose,20.5,ice,.107,0)
    court(-224,-260,true)
    court(8,-260,false)
    detail(234,-240,rose,15,brass,.115,0)
end

local function ornaments()
    for i=1,#Data.DTg5,4 do lockGate(Data.DTg5[i],Data.DTg5[i+1]) end
    for _,r in ipairs({
        {"WTst",pine},{"YPbs",outcrop},{"XOmr",inlaidTile},{"AWfs",surf},
        {"NWsd",crystal},{"LOtz",beacon,ice},{"LOo1",flag,azure},{"LOh1",flag,gold},
    }) do
        local rows=Data[r[1]]
        for i=1,#rows,4 do
            local a=if r[1]=="WTst" then rand(-pi,pi) else rows[i+3]
            if r[1]=="LOo1" or r[1]=="LOh1" then a=.08 end
            detail(rows[i],rows[i+1],r[2],rows[i+2],a,r[3])
        end
    end
    for k=1,1900 do
        local x,z=rand(-316,316),rand(-315,324)
        if not Terrain.walkable(x*16,-z*16) then continue end
        local battlefield=(z>-148 and z<36 or z>142) and (z<-44 or z>221 or x>165 or x< -245)
        if not battlefield then continue end
        local sun=z>=84
        local edge=not Terrain.walkable((x+8)*16,-z*16) or not Terrain.walkable(x*16,-(z+8)*16)
            or not Terrain.walkable((x-8)*16,-z*16) or not Terrain.walkable(x*16,-(z-8)*16)
        if edge and rand(0,1)<.45 then
            detail(x,z,tuft,rand(.5,1.2),rand(0,pi),if sun then rgb(120,145,143) else rgb(148,137,158))
        else
            if edge then detail(x,z,drift,rand(4,10),rand(-1.55,1.55)) end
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
            part("Glacial crag",f,w,h,w*1.25,dusk,M.Slate,nil,true)
            part("Snowcap",f*CF(0,.5*h,0),w+.1,1.8,w*1.25+.1,frost,M.Snow)
        end
    end
end

local function flurry()
    local cloud=part("Flurry",CF(0,31,0),144,.1,122,frost)
    cloud.Transparency=1
    local snow=Instance.new("ParticleEmitter")
    snow.Color=ColorSequence.new(frost)
    snow.Size=NumberSequence.new(.18)
    snow.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.33),
        NumberSequenceKeypoint.new(.75,.48),NumberSequenceKeypoint.new(1,1),
    })
    snow.Rate,snow.Speed,snow.Lifetime=32,NumberRange.new(5,8),NumberRange.new(3.2,4.25)
    snow.LightEmission,snow.LightInfluence=.23,.45
    snow.SpreadAngle=Vector2.new(12,9)
    snow.Acceleration=V(1.1,0,.32)
    snow.EmissionDirection=Enum.NormalId.Bottom
    snow.Parent=cloud
    return cloud
end

local function loadNearby(cloud)
    local pending,elapsed={},1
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
            local vp=camera.ViewportSize
            local half=dist*math.tan(math.rad(camera.FieldOfView*.5))
            -- Low selection cameras can see well beyond the floor focal point.
            local slope=math.max(.45,-ray.Y)
            local farScale=math.clamp(.81/slope,1.36,1.68)
            local rx=math.max(84,half*vp.X/math.max(1,vp.Y)*farScale+39)
            local rz=math.max(74,half*farScale/slope+39)
            if focus.Z< -175 then rz=math.max(192,rz) end
            cloud.CFrame=CF(focus.X,27,focus.Z)
            table.clear(pending)
            for _,c in pairs(chunks) do
                local dx,dz=math.abs(c.x-focus.X),math.abs(c.z-focus.Z)
                local limitZ=if c.z>focus.Z then math.max(73,half*1.06+39) else rz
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

function World.build()
    if root then return root end
    root=Instance.new("Folder")
    root.Name="Winter March"
    target=root
    dressScene()
    slabFields()
    halls()
    avenues()
    ornaments()
    local cloud=flurry()
    root.Parent=workspace
    loadNearby(cloud)
    return root
end

return World

