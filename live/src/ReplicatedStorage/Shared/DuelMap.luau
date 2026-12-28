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
local limitX,limitZ=230,150
local startX=112
-- A four-way crown, with two lower terraces on each approach.
add(0,0,24,24,12)
for _,s in {-1,1} do
    add(s*18,0,12,20,8)
    add(s*30,0,12,16,4)
    add(0,s*18,20,12,8)
    add(0,s*30,16,12,4)
    -- Outer galleries. The short route starts at the inside edge.
    add(0,s*103,26,14,16)
    add(0,s*91,16,10,12)
    for _,t in {-1,1} do
        add(s*19,t*103,12,14,12)
        add(s*31,t*103,12,12,8)
        add(s*44,t*103,14,10,4)
        add(s*82,t*28,9,12,13)
        add(s*78,t*58,20,6,4)
        add(s*141,t*65,10,18,8)
        add(s*150,t*65,8,12,4)
        add(s*107,t*114,8,8,25)
        add(s*185,t*32,14,16,9)
        add(s*182,t*110,26,14,4)
    end
end
Map.pickups={V(0,12,0)}
for _,s in signs do
    table.insert(Map.pickups,V(0,16,s*103))
    table.insert(Map.pickups,V(s*30,4,0))
    for _,t in signs do
        table.insert(Map.pickups,V(s*141,8,t*65))
        table.insert(Map.pickups,V(s*78,4,t*58))
        table.insert(Map.pickups,V(s*36,0,t*14))
        table.insert(Map.pickups,V(s*21,0,t*41))
        table.insert(Map.pickups,V(s*182,4,t*110))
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
-- Sweep a padded near plane against intact cover, floor and arena perimeter.
function Map.cameraFraction(a,d,broken)
    local last=1
    local pad=1.25
    local function bound(origin,velocity,low,high)
        if velocity>0 then last=math.min(last,(high-origin)/velocity)
        elseif velocity<0 then last=math.min(last,(low-origin)/velocity) end
    end
    bound(a.X,d.X,-limitX-1,limitX+1)
    bound(a.Z,d.Z,-limitZ-1,limitZ+1)
    bound(a.Y,d.Y,1,80)
    for i,c in cover do
        if broken and broken[i] then continue end
        local lo,hi=slab(a.X,d.X,c.l-pad,c.r+pad,0,last)
        if lo<=hi then lo,hi=slab(a.Z,d.Z,c.b-pad,c.t+pad,lo,hi) end
        if lo<=hi then lo,hi=slab(a.Y,d.Y,0,c.h+pad,lo,hi) end
        if lo<=hi then last=lo end
    end
    return math.clamp(last-.015,0,1)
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
        local panel=Art.lanePanel(target,frame,V(w/20,.66,d/20),rgb(151,166,187),x>0)
        if panel then panel.CastShadow=false return end
        Art.ensurePaving()
        Art.put(target,"Tumbled stone",frame,V(w/8,1,d/4))
    end
    solid(part("Court foundation",CF(0,-1,0),464,2,304,limestone,M.Pavement))
    part("Snowfield",CF(0,-2.2,0),570,4,410,snow,M.Snow)
    for i=-6,5 do
        for j=-4,3 do
            pave((i+.5)*(464/12),0,(j+.5)*38,464/12,38)
        end
    end
    local Hall=require(client.PlazaArt)
    local Pieces=require(client.Pieces)
    local layout=require(script.Parent.HubLayout)
    for team,s in signs do
        local yaw=team==1 and 0 or pi
        local face=rot(0,yaw,0)
        local trim=team==1 and gold or azure
        local marble=team==1 and rgb(194,167,138) or rgb(139,139,172)
        local cloth=team==1 and sapphire or violet
        -- Keep the camera arm clear behind the low boundary kerb.
        part("Court edge",CF(0,.18,152*s),464,.36,1,trim,M.Neon)
        part("Court edge",CF(232*s,.18,0),1,.36,304,trim,M.Neon)
        wall(245*s,0,-s*pi/2,334,25)
        for _,t in signs do
            turret(248*s,167*t,40,9)
            wall(184*t,166*s,yaw,124,19)
            turret(248*s,21*t,35,6)
            banner(CF(241*s,16,54*t)*rot(0,-s*pi/2,0),9,s<0)
        end
        banner(CF(241*s,16,0)*rot(0,-s*pi/2,0),10,s<0)
        local front=CF(0,0,164*s)*face
        Hall.grandstand(target,front*CF(0,43,-44),team)
        part("Gallery backing",front*CF(0,45,-63),165,90,4,basalt,M.Brick)
        part("Upper terrace",front*CF(0,21.5,-51.5),164,43,19,marble,M.Brick)
        for _,t in signs do
            part("Gallery return",front*CF(104*t,15,-22),44,30,44,stone,M.Brick)
            part("Snow cornice",front*CF(104*t,30,-22),45,1,45,snow,M.Snow)
            banner(front*CF(104*t,20,.45),10,team==1)
        end
        local rows={Free={0,24,14},Pass={14,35,15},Legendary={28,46,19}}
        for _,r in rows do
            local height=r[2]
            part("Gallery tier",front*CF(0,height/2,-r[1]-7),164,height,14,marble,M.Brick)
            part("Balcony lip",front*CF(0,height-.5,-r[1]),164,1,.8,ink,M.Slate)
            part("Gilt rail",front*CF(0,height-.16,-r[1]+.45),164,.24,.18,trim,M.Metal)
        end
        for k=-5,5 do
            local bay=front*CF(k*14.5,0,0)
            part("Recess",bay*CF(0,12,.12),12,19,.3,basalt,M.Slate)
            part("Velvet",bay*CF(0,14,.32),8,15,.2,cloth,M.Fabric)
            part("Pendant",bay*CF(0,6.5,.32)*rot(0,0,pi/4),5.65,5.65,.2,cloth,M.Fabric)
            part("Facet",bay*CF(0,9,.5)*rot(0,0,pi/4),2,2,.25,trim,M.Metal)
            part("Pilaster",bay*CF(7.25,12,.5),1.7,24,1.4,marble,M.Limestone)
        end
        local counts={}
        for _,p in layout.stations do
            if p.side~=team or not p.code then continue end
            local r=rows[p.kind]
            local n=(counts[p.kind] or 0)+1
            counts[p.kind]=n
            local legend=p.kind=="Legendary"
            local x=(n-(legend and 3 or 5.5))*r[3]
            local rise=legend and (p.lift-21) or (p.kind=="Pass" and 3 or 2.5)
            Pieces.spectator(target,p,-s*x,s*(171+r[1]),yaw,r[2],r[2]+rise)
        end
    end
    local arena=target
    for index,c in cover do
        target=Instance.new("Model")
        target.Name="Rampart "..index
        target.Parent=arena
        target:SetAttribute("DuelCover",index)
        local x,z,w,h,d=c.x,c.z,c.w,c.h,c.d
        solid(part("Cover",CF(x,h/2,z),w,h,d,rgb(145,157,184),M.Brick,nil,true))
        part("Chamfered base",CF(x,.54,z),w+.48,1.08,d+.48,rgb(91,109,135),M.Slate)
        part("Stringcourse",CF(x,h-.52,z),w+.25,.66,d+.25,rgb(69,84,111),M.Slate)
        part("Snow cap",CF(x,h-.09,z),w+.18,.18,d+.18,rgb(205,214,229),M.Limestone)
        local skirt=part("Contact shade",CF(x,.124,z),w+1.25,.036,d+1.25,ink,M.SmoothPlastic)
        skirt.Transparency=.64
        if h>=15 and x~=0 then
            for _,side in signs do
                banner(CF(x,h-5,z+side*(d/2+.1))*rot(0,side==1 and 0 or pi,0),4,x<0)
            end
        end
        -- Corner stones and heraldic bands stay inside each breakable model.
        local trim=if x<0 then brass elseif x>0 then azure else gold
        local accent=if x<0 then sunlit elseif x>0 then violet else ink
        local sides={-1,1}
        for _,side in sides do
            for _,edge in sides do
                local f=CF(x+side*(w/2-.44),h/2,z+edge*(d/2-.44))
                part("Corner pier",f,1.02,h-.19,1.02,basalt,M.Slate)
                for _,k in {-1,1} do
                    part("Pier band",f*CF(0,k*(h/2-.71),0),1.13,.24,1.13,trim,M.Metal)
                end
            end
            for _,axis in {0,1} do
                local span=if axis==0 then w else d
                local depth=if axis==0 then d else w
                local f=CF(x,0,z)*rot(0,axis*pi/2+(if side==1 then 0 else pi),0)*CF(0,0,depth/2+.07)
                -- Broad pitched lip catches directional light even without detailed textures.
                part("Hewn coping",f*CF(0,h-.335,.056)*rot(.45,0,0),span-.44,.49,.31,rgb(183,188,196),M.Limestone)
                part("Freeze line",f*CF(0,h-.945,.055),span-1.15,.29,.15,ink,M.Slate)
                part("Gold ribbon",f*CF(0,h-.716,.09),span-1.15,.146,.15,trim,M.Metal)
                if h>=7 and (h<15 or axis==1) then
                    local r=math.min(2.1,span*.2)
                    local face=f*CF(0,h*.51,0)
                    part("House shield",face*rot(0,0,pi/4),r*1.33,r*1.33,.18,trim,M.Metal)
                    part("House enamel",face*CF(0,0,.12)*rot(0,0,pi/4),r*1.15,r*1.15,.17,accent,M.Slate)
                    local lightColor=x<0 and Color3.fromRGB(255,174,61) or Color3.fromRGB(116,210,255)
                    local star=part("North star",face*CF(0,0,.24)*rot(0,0,pi/4),r*.5,r*.5,.1,lightColor,M.Neon)
                    if span>=10 and axis==0 then
                        local lamp=Instance.new("PointLight",star)
                        lamp.Brightness=.68 lamp.Range=10 lamp.Color=lightColor
                        for _,sgn in {-1,1} do
                            local mast=face*CF(sgn*(span*.5-1.3),0,.01)
                            part("Vault pilaster",mast,.62,h*.78,.34,basalt,M.Slate)
                            part("Inlaid channel",mast*CF(0,0,.19),.16,h*.66,.08,trim,M.Metal)
                            for _,dy in {-1,1} do
                                part("Gilt capital",mast*CF(0,dy*h*.36,.06),.92,.31,.39,trim,M.Metal)
                            end
                        end
                    end
                end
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
