-- The simulation uses local feet coordinates. Only the scenery has a world offset.
local Map = {}
local V = Vector3.new
Map.offset = V(0,0,1500)
local radius = 1.5
local signs={-1,1}
local cover = {}
local function add(x,z,w,d,h)
    table.insert(cover,{x=x,z=z,w=w,d=d,h=h,l=x-w/2,r=x+w/2,b=z-d/2,t=z+d/2})
end
local limitX,limitZ=115,75
local startX=94
-- A four-way crown, with two lower terraces on each approach.
add(0,0,24,24,12)
for _,s in {-1,1} do
    add(s*18,0,12,20,8)
    add(s*30,0,12,16,4)
    add(0,s*18,20,12,8)
    add(0,s*30,16,12,4)
    -- Outer galleries. The short route starts at the inside edge.
    add(0,s*54,26,14,16)
    add(0,s*42,16,10,12)
    add(s*68,0,6,16,4)
    for _,t in {-1,1} do
        add(s*19,t*54,12,14,12)
        add(s*31,t*54,12,12,8)
        add(s*44,t*54,14,10,4)
        add(s*27,t*26,9,9,25)
        add(s*52,t*14,10,16,15)
        add(s*51,t*34,20,6,4)
        add(s*76,t*36,10,18,8)
        add(s*85,t*36,8,12,4)
        add(s*64,t*60,8,8,25)
    end
end
Map.pickups={V(0,12,0)}
for _,s in signs do
    table.insert(Map.pickups,V(0,16,s*54))
    table.insert(Map.pickups,V(s*30,4,0))
    for _,t in signs do
        table.insert(Map.pickups,V(s*76,8,t*36))
        table.insert(Map.pickups,V(s*51,4,t*34))
        table.insert(Map.pickups,V(s*36,0,t*14))
        table.insert(Map.pickups,V(s*21,0,t*41))
    end
end

function Map.spawn(side)
    return V(if side==1 then -startX else startX,0,0)
end

function Map.floor(x,z,y,broken)
    local h = 0
    for index,c in cover do
        if broken and broken[index] then continue end
        if y >= c.h-0.001 and h < c.h then
            local dx,dz = x-math.clamp(x,c.l,c.r),z-math.clamp(z,c.b,c.t)
            if dx*dx+dz*dz < radius*radius then h=c.h end
        end
    end
    return h
end

local function slab(p,v,lo,hi,a,b)
    if v==0 then
        if p<lo or p>hi then return 1,0 end
        return a,b
    end
    local s,t = (lo-p)/v,(hi-p)/v
    return math.max(a,math.min(s,t)),math.min(b,math.max(s,t))
end
function Map.newCover()
    return table.create(#cover,false)
end
function Map.ground(at,broken)
    return V(at.X,Map.floor(at.X,at.Z,at.Y,broken),at.Z)
end
function Map.trace(a,b,broken)
    local first,nearest=nil,math.huge
    local d=b-a
    for index,c in cover do
        if broken and broken[index] then continue end
        local lo,hi=slab(a.X,d.X,c.l,c.r,0,1)
        if lo<=hi then
            lo,hi=slab(a.Z,d.Z,c.b,c.t,lo,hi)
            if lo<=hi then
                lo,hi=slab(a.Y,d.Y,0,c.h,lo,hi)
                if lo<=hi and lo<nearest then first,nearest=index,lo end
            end
        end
    end
    if first then return first,a+d*nearest end
    return nil
end
function Map.clear(a,b,broken)
    return Map.trace(a,b,broken)==nil
end

-- Sweep a disk against each face and its circular corner extensions.
-- Remove only the inward velocity at impact, preserving tangential motion.

function Map.move(pos,desired,broken)
    local x,z=pos.X,pos.Z
    local dx,dz=desired.X-x,desired.Z-z
    local y=math.max(pos.Y,desired.Y)
    for _=1,5 do
        local speed2=dx*dx+dz*dz
        if speed2<1e-12 then break end
        local first,nx,nz=1,0,0
        local function hit(time,u,v)
            if time>=-1e-6 and time<first and u*dx+v*dz < -1e-8 then
                first,nx,nz=math.max(0,time),u,v
            end
        end
        if dx~=0 then hit((math.sign(dx)*limitX-x)/dx,-math.sign(dx),0) end
        if dz~=0 then hit((math.sign(dz)*limitZ-z)/dz,0,-math.sign(dz)) end
        for index,c in cover do
            if broken and broken[index] then continue end
            if y>=c.h-0.001 or math.max(x,x+dx)<c.l-radius or math.min(x,x+dx)>c.r+radius
                or math.max(z,z+dz)<c.b-radius or math.min(z,z+dz)>c.t+radius then continue end
            if dx~=0 then
                local side=-math.sign(dx)
                local time=(c.x+side*(c.w/2+radius)-x)/dx
                if math.abs(z+time*dz-c.z)<=c.d/2 then hit(time,side,0) end
            end
            if dz~=0 then
                local side=-math.sign(dz)
                local time=(c.z+side*(c.d/2+radius)-z)/dz
                if math.abs(x+time*dx-c.x)<=c.w/2 then hit(time,0,side) end
            end
            for _,sx in signs do
                for _,sz in signs do
                    local u,v=x-c.x-sx*c.w/2,z-c.z-sz*c.d/2
                    local dot=u*dx+v*dz
                    local disc=dot*dot-speed2*(u*u+v*v-radius*radius)
                    if disc<=0 then continue end
                    local time=(-dot-math.sqrt(disc))/speed2
                    u,v=u+time*dx,v+time*dz
                    if u*sx>=0 and v*sz>=0 then hit(time,u/radius,v/radius) end
                end
            end
        end
        x,z=x+dx*first,z+dz*first
        if first==1 then break end
        local inward=dx*nx+dz*nz
        dx,dz=(dx-inward*nx)*(1-first),(dz-inward*nz)*(1-first)
    end
    return V(math.clamp(x,-limitX,limitX),desired.Y,math.clamp(z,-limitZ,limitZ))
end

function Map.build(parent,client)
    local Art=require(client:WaitForChild("WinterArt"))
    local Pilot=require(client:WaitForChild("Pilot"))
    local target=Instance.new("Model")
    target.Name="Frostbound Court"
    -- Frostbound World court builders without overworld chunk scheduling.
    local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
    local rgb, M = Color3.fromRGB, Enum.Material
    local pi = math.pi
    local ice, frost = rgb(130,224,240), rgb(225,241,250)
    local dusk, basalt, ink = rgb(82,100,128), rgb(51,68,94), rgb(32,45,67)
    local brass, gold, azure = rgb(204,132,38), rgb(255,198,52), rgb(188,131,255)
    local sapphire, violet, sunlit = rgb(24,67,193), rgb(85,33,148), rgb(255,225,109)
    local limestone, stone, snow = rgb(153,152,177), rgb(117,122,154), rgb(238,246,255)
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
    local function jewel(name, frame, width, height, col, mat)
        return part(name,frame*rot(0,pi/4,0),width,height,width,col,mat, nil, height>1)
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
    local function fortSegment(x,z,angle,sun)
        local f=CF(x,0,z)*rot(0,angle,0)
        part("Standard tower",f*CF(0,7,0),7.51,14,6.37,stone,M.Brick,nil,true)
        part("Tower crown",f*CF(0,13.86,0),8.32,1.47,7.12,limestone,M.Slate,nil,true)
        orb("Tower snow",f*CF(0,14.81,0),9.45,1.44,7.65,snow,M.Snow)
        banner(f*CF(0,8.95,3.58),5.3,sun)
    end
    local function solid(p)
        p.CanCollide,p.CanQuery=true,true
    end
    local function pave(x,y,z,w,d)
        local frame=CF(x-w/2,y+.051,z-d/2)
        local panel=Art.lanePanel(target,frame,V(w/20,.66,d/20),rgb(246,246,249),x>0)
        if panel then panel.CastShadow=false return end
        Art.ensurePaving()
        Art.put(target,"Tumbled stone",frame,V(w/8,1,d/4))
    end
    solid(part("Court foundation",CF(0,-1,0),234,2,154,limestone,M.Pavement))
    part("Snowfield",CF(0,-2.2,0),340,4,260,snow,M.Snow)
    for i=-6,5 do
        for j=-4,3 do
            pave((i+.5)*19.5,0,(j+.5)*19.25,19.5,19.25)
        end
    end
    for _,s in signs do
        wall(119*s,0,-s*pi/2,158,8)
        wall(0,79*s,s==1 and pi or 0,238,8)
        fortSegment(119*s,0,-s*pi/2,s<0)
        for _,t in signs do
            turret(125*s,85*t,24,7)
            turret(125*s,15*t,29,6)
            fortSegment(60*s,80*t,t==1 and pi or 0,s<0)
        end
    end
    local function grove(x,z,i)
        local f=CF(x,-.3,z)*rot(0,i*2.39,0)
        local scale=1.4+.58*math.sin(i*1.31)
        local size=V(scale,scale*1.2,scale)
        if not Pilot.fir(target,f,size) then
            Art.put(target,i%2==0 and "Blue spruce" or "Wind pine",f,size)
        end
        local bed=f*CF(4,0,2)
        local rock=V(5,4,4)*scale
        if not Pilot.rock(target,bed,rock) then Art.put(target,"Basalt",bed,rock) end
    end
    for _,s in signs do
        for i=-10,10 do grove(i*12,s*(96+5*math.sin(i*4)),i+12) end
        for i=-6,6 do grove(s*(141+4*math.cos(i*3)),i*12,i+9) end
    end
    local arena=target
    for index,c in cover do
        target=Instance.new("Model")
        target.Name="Rampart "..index
        target.Parent=arena
        target:SetAttribute("DuelCover",index)
        local x,z,w,h,d=c.x,c.z,c.w,c.h,c.d
        solid(part("Cover",CF(x,h/2,z),w,h,d,stone,M.Brick,nil,true))
        part("Chamfered base",CF(x,.36,z),w+.08,.72,d+.08,limestone,M.Slate)
        part("Stringcourse",CF(x,h-.52,z),w+.1,.68,d+.1,limestone,M.Slate)
        part("Snow cap",CF(x,h-.09,z),w+.11,.18,d+.11,snow,M.Snow)
        if h>=15 and x~=0 then
            for _,side in signs do
                banner(CF(x,h-5,z+side*(d/2+.1))*rot(0,side==1 and 0 or pi,0),4,x<0)
            end
        end
        if w>=12 and d>=10 then pave(x,h,z,w,d) end
        for _,item in target:GetDescendants() do item:SetAttribute("DuelCover",index) end
    end
    target=arena
    target:PivotTo(target:GetPivot()+Map.offset)
    target.Parent=parent
    return target
end
return Map
