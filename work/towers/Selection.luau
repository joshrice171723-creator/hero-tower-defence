-- The stage positions and trigger rectangles are distinct in the source map.
local Layout=require(script.Parent.Layout)
local Circles=require(script.Parent.Circles)
local D={starts={{},{}},pads={{},{}},byCode={}}
function D.center(key)
    local r=Layout.regions[key]
    return (r[1]+r[3])/2,(r[2]+r[4])/2
end
function D.home(t)
    return D.center(t==1 and "LightUnSpawn" or "DarkUnspawn")
end
local function append(t,key,code,r)
    local x,y=D.center(key)
    local pad={t=t,r=Layout.regions[key],x=x,y=y,code=code,
        modelX=r and r[3] or x,modelY=r and r[4] or y,angle=r and math.rad(r[5]) or 0}
    table.insert(D.pads[t],pad)
    if code then D.byCode[code]=pad end
end
for _,row in Layout.placed do
    local code,t=row[1],row[2]
    if code=="efon" then
        table.insert(D.starts[t],{x=row[3],y=row[4],angle=math.rad(row[5])})
    elseif Circles[code] then append(t,Circles[code],code,row) end
end
append(1,"RandomRegionL")
append(2,"RandomRegionD")

-- Reuse the existing five stands. Both the server and the renderer read these same rectangles.
local tiers=require(script.Parent.HeroTiers)
for side,list in tiers.groups do
    local cx,cy=side==1 and -3520 or 128,4020
    for i,code in list.Legendary do
        local p=D.byCode[code]
        local theta=math.pi*.5-(i-1)*math.pi*2/5
        local dx,dy=math.cos(theta),math.sin(theta)
        local x,y=math.round(cx+432*dx),math.round(cy+432*dy)
        p.legendary=true
        p.x,p.y=x,y
        p.r={x-64,y-64,x+64,y+64}
        p.modelX,p.modelY=x,y
        p.angle=theta+math.pi
    end
end
-- Both drafts now use the original square court. Keep one set of pick rectangles.
D.court=D.pads
D.showcase=D.byCode
function D.contact(t,x,y,lobby)
    for _,p in (lobby and D.court or D.pads)[t] do
        local r=p.r
        if x>=r[1] and x<=r[3] and y>=r[2] and y<=r[4] then return p end
    end
end
return D
