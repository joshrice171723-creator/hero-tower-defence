-- The simulation uses local feet coordinates. Only the scenery has a world offset.
local Map = {}
local V = vector.create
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

function Map.floor(x,z,y)
    local h = 0
    for _,c in cover do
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
function Map.clear(a,b)
    local d=b-a
    for _,c in cover do
        local lo,hi=slab(a.X,d.X,c.l,c.r,0,1)
        if lo<=hi then
            lo,hi=slab(a.Z,d.Z,c.b,c.t,lo,hi)
            if lo<=hi then
                lo,hi=slab(a.Y,d.Y,0,c.h,lo,hi)
                if lo<=hi then return false end
            end
        end
    end
    return true
end

-- Sweep a disk against each face and its circular corner extensions.
-- Remove only the inward velocity at impact, preserving tangential motion.

function Map.move(pos,desired)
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
        for _,c in cover do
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

function Map.build(parent)
    local model=Instance.new("Model")
    model.Name="The Astral Court"
    local rgb=Color3.fromRGB
    local dark,slate,light=rgb(32,35,59),rgb(74,82,112),rgb(137,153,183)
    local gold,ice,ember=rgb(228,173,88),rgb(87,224,255),rgb(255,106,79)
    local stone,metal,glow=Enum.Material.Slate,Enum.Material.Metal,Enum.Material.Neon
    local function part(name,x,y,z,w,h,d,color,material,angle,solid)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored=true
        p.CanCollide=solid==true
        p.CanTouch=false
        p.CanQuery=solid==true
        p.Size=V(w,h,d)
        p.CFrame=CFrame.new(Map.offset+V(x,y,z))*CFrame.Angles(0,angle or 0,0)
        p.Material=material or stone
        p.Color=color
        p.CastShadow=h>0.4
        p.Parent=model
        return p
    end
    local function ring(x,y,z,r,width,color,count)
        for i=1,count do
            local a=2*math.pi*i/count
            part("Inlay",x+r*math.cos(a),y+0.016,z+r*math.sin(a),width,0.03,
                2*r*math.tan(math.pi/count)+0.025,color,metal,-a)
        end
    end
    part("Foundation",0,-2.1,0,240,3.8,160,dark,stone,0,true)
    for i=-12,11 do
        for j=-8,7 do
            part("Flagstone",10*i+5,-0.15,10*j+5,9.96,0.3,9.96,
                slate:Lerp(dark,((i*7+j*11)%5)*0.052),stone,0,true)
        end
    end
    ring(0,0,0,41,0.45,gold,64)
    ring(0,0,0,42,0.14,light,64)
    ring(0,12,0,10,0.34,gold,40)
    ring(0,12,0,9,0.13,dark,40)
    for i=0,15 do
        local a=math.pi*i/8
        part("Compass",5.8*math.cos(a),12.025,5.8*math.sin(a),
            if i%2==0 then 5.7 else 2.6,0.045,0.38,dark,metal,-a)
    end
    part("Pole star",0,12.04,0,4,0.08,4,gold,metal,math.pi/4)
    part("Star heart",0,12.06,0,2,0.08,2,ice,glow,math.pi/4)
    local function tower(x,z,h,color)
        part("Watchtower",x,h/2,z,6,h,6,dark)
        part("Capital",x,h,z,7,1,7,gold,metal)
        part("Lantern",x,h+2,z,4,3,4,color,glow)
        part("Canopy",x,h+4,z,6,1,6,slate)
        part("Finial",x,h+5.5,z,2,2,2,gold,metal,math.pi/4)
    end
    for _,s in signs do
        local color=if s<0 then ice else ember
        local x=s*startX
        ring(x,0,0,9,0.4,color,32)
        ring(x,0,0,8,0.18,gold,32)
        part("Spawn sigil",x,0.02,0,5,0.04,5,color,glow,math.pi/4)
        part("Rampart",s*118,4,0,3,8,160,dark,stone,0,true)
        part("Rampart",0,4,s*78,233,8,3,dark,stone,0,true)
        part("Rim",s*118,8,0,3,0.3,160,color,glow)
        part("Rim",0,8,s*78,233,0.3,3,gold,metal)
        -- Celestial emblems on the end gates stand clear of the playable area.
        part("Gate",s*122,15,0,5,30,30,slate)
        local function disk(y,z,r,tint,depth,material)
            local p=part("Gate crest",s*depth,y,z,0.4,r*2,r*2,tint,material)
            p.Shape=Enum.PartType.Cylinder
        end
        disk(19,0,10,gold,119.4,metal)
        disk(19,0,9.4,dark,119,stone)
        disk(19,0,if s<0 then 7 else 5,color,118.6,glow)
        if s<0 then
            disk(20.5,2,6,dark,118.2,stone)
        else
            for i=1,12 do
                local a=i*math.pi/6
                local p=part("Sun ray",118.6,19+7*math.cos(a),7*math.sin(a),0.4,2.6,0.65,gold,glow)
                p.CFrame*=CFrame.Angles(a,0,0)
            end
        end
        for _,t in signs do
            tower(s*121,t*16,32,color)
            tower(s*121,t*48,16,color)
            tower(s*121,t*80,26,color)
            for _,k in {16,48,80} do
                tower(s*k,t*81,if k==16 then 24 else 14,color)
            end
            part("Lane border",s*77,0.016,t*11,66,0.03,0.24,gold,metal)
            part("Parade line",s*56,0.016,t*69,110,0.03,0.32,color,metal)
        end
    end
    for _,c in cover do
        local x,z,w,h,d=c.x,c.z,c.w,c.h,c.d
        local color=if x<0 then ice elseif x>0 then ember else gold
        part("Cover",x,h/2,z,w,h,d,dark,stone,0,true)
        part("Plinth",x,0.35,z,w+0.04,0.7,d+0.04,slate)
        part("Gilt edge",x,h-0.63,z,w+0.05,0.2,d+0.05,gold,metal)
        part("Coping",x,h-0.23,z,w+0.06,0.46,d+0.06,light)
        for _,s in signs do
            part("Rune",x+s*(w/2+0.01),h/2,z,0.04,h-1.8,0.32,color,glow)
            part("Rune",x,h/2,z+s*(d/2+0.01),0.32,h-1.8,0.04,color,glow)
            if h>=8 then
                for _,t in signs do
                    part("Fluting",x+s*(w/2-0.29),h/2,z+t*(d/2-0.29),0.64,h-1.5,0.64,slate)
                end
            end
        end
    end
    model.Parent=parent
    return model
end
return Map

