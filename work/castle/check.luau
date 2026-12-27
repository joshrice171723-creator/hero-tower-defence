local mt={__mul=function(a,b) return setmetatable({},getmetatable(a)) end}
local function CF(...) return setmetatable({},mt) end
local rot=CF
local pi=math.pi
local M={}
local function rgb(...) return {} end
local n,k=0,0
local function part(name,f,x,y,z,...)
 assert(x>0 and y>0 and z>0)
 n+=1
 if name=="Guard bastion" then k+=1 end
 return {}
end
local Enum={PartType={Cylinder=1}}
local function cylinder(name,frame,diameter,height,col,mat)
    local p=part(name,frame*rot(0,0,pi/2),height,diameter,diameter,col,mat,nil,true)
    p.Shape=Enum.PartType.Cylinder
    return p
end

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

local function jewel(a,b,c,d) part(a,b,c,d,c) end local orb=part local function banner(f,w,sun)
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

stronghold(-280,280,true) stronghold(-280,-104,false) assert(k==8) print(n,k)


