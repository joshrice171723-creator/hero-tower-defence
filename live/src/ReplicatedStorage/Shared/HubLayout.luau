-- Server coordinates are in sixteenths. Local north points down the -Z axis.
local tiers=require(script.Parent.HeroTiers)
local Plaza={
    center=8800,halfWidth=173*16,halfDepth=85*16,northLimit=115*16,
    gardenShift={outward=20,arrival=3},
    galleryEntry=27*16,stations={},byHero={},wings={-68,68},yaw=math.rad(35),originX=48,originN=7.5,
    -- Each stair starts behind the preceding exhibits. The lift is cosmetic.
    stairs={{start=42,rise=11},{start=80,rise=10}},
}
local c,s=math.cos(Plaza.yaw),math.sin(Plaza.yaw)
local function point(sign,u,d)
    return sign*(Plaza.originX+c*u+s*d),Plaza.originN-s*u+c*d
end
function Plaza.floor(y,x)
    local n=(y-Plaza.center)/16
    -- Both flights serve the same open gate. Feet, camera and ground
    -- picking sample this continuous profile. The display rows stay level.
    if x and math.abs(x)<=13.5*16 and n>5 and n<38 then
        return math.min(3,(n-5)/4,(38-n)/4)
    end
    if not x then return 0 end
    local dx,dn=math.abs(x)/16-Plaza.originX,n-Plaza.originN
    local across=dx*c-dn*s
    n=dx*s+dn*c
    if across < -36 or across>119 or n>129 then return 0 end
    local height=0
    for _,r in Plaza.stairs do
        height+=math.clamp((n-r.start)/12,0,1)*r.rise
    end
    return height
end
local function station(kind,x,north,side,code,lift)
    local s={kind=kind,x=x*16,y=Plaza.center+north*16,side=side,code=code,lift=lift or 0}
    table.insert(Plaza.stations,s)
    if code then
        Plaza.byHero[code]=s
    end
    return s
end
for side,list in tiers.groups do
    local sign=side==1 and -1 or 1
    local function exhibit(kind,code,u,d,h)
        local x,n=point(sign,u,d-9)
        local item=station(kind,x,n,side,code,h)
        local mx,mn=point(sign,u,d)
        item.modelX,item.modelY=mx*16,Plaza.center+mn*16
        item.yaw=-sign*Plaza.yaw
    end
    -- All rows straddle the same local axis. The outer interaction point
    -- must remain inside the server clamp even on the highest landing.
    local axis=40.5
    for i,code in list.Free do
        exhibit("Free",code,axis+(i-5.5)*14,34,2.5)
    end
    -- Uniform centers clear the swept weapon bounds on the outer pair.
    for i,code in list.Pass do
        exhibit("Pass",code,axis+(i-5.5)*15.45,69,14)
    end
    for i,code in list.Legendary do
        exhibit("Legendary",code,axis+(i-3)*18.5,105,({36,39,45,39,36})[i])
    end
end
station("target",-23,15,1)
station("scores",23,15)
function Plaza.spawn(slot)
    -- Stagger the ten arrival ranks. Both extreme slots keep an unobstructed
    -- angle past the kiosks to the innermost raised exhibits.
    local col=slot%10
    local offset=math.ceil(col/2)*(col%2==1 and 1 or -1)
    local row=math.floor(slot/10)
    return offset*64*(row%2==0 and 1 or -1),Plaza.center-16*52-row*56
end
function Plaza.near(x,y,s)
    return (x-s.x)^2+(y-s.y)^2<=56^2
end
local boothYaw=math.deg(Plaza.yaw)
local gates={
    {x=-24.5,n=-25,yaw=boothYaw,title="HERO DUEL",code="Emoo",attendant="Comet Archer",color=Color3.fromRGB(111,217,255)},
    {x=24.5,n=-25,yaw=-boothYaw,title="TOWER DEFENCE",code="Hmkg",attendant="Argent Knight",color=Color3.fromRGB(255,199,94)},
}
Plaza.duelGates=gates
function Plaza.gateAt(x,y)
    for i,g in gates do
        local a=math.rad(g.yaw)
        local dx,dz=x/16-g.x,-(y-Plaza.center)/16+g.n
        local lateral=dx*math.cos(a)-dz*math.sin(a)
        local depth=dx*math.sin(a)+dz*math.cos(a)
        if math.abs(lateral)<=7.2 and depth>=-10.8 and depth<=4.5 then return i end
    end
end



return Plaza
