<string name="Name">MoonBiome</string>
          <string name="Source"><![CDATA[-- Local material and silhouette choices only. The two selection courts sit
-- side by side north of the battlefield, so they need their own landmarks.
local Moon={}
local V,C=Vector3.new,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local regions=require(game:GetService("ReplicatedStorage").Shared.Layout).regions

-- Signed clearance into a Layout rectangle in world studs.
local function inside(r,x,z)
    return math.min(x-r[1]/16,r[3]/16-x,z+r[4]/16,-r[2]/16-z)
end
local function fade(d)
    local t=math.clamp(d,0,1)
    return t*t*(3-2*t)
end
local function influence(x,z)
    local r=regions
    if inside(r.StudioCourt,x,z)>-12 or inside(r.DuelEndReg,x,z)>-5
        or inside(r.LightTown,x,z)>-4 or inside(r.LightSuburb,x,z)>-4 then return 0 end
    local town=fade((inside(r.DarkTown,x,z)+8)/23)
    local pass=fade((inside(r.DarkThird,x,z)-9)/44)
    local ridge=fade((inside(r.DarkSuburb,x,z)+17)/39)
    local court=fade((inside(r.CenterDark,x,z)+104)/30)
    local clear=fade((-inside(r.StudioCourt,x,z)-12)/21)
    return math.max(town,pass,ridge,court)*clear
end

local function band(face,low,high)
    for i=1,#low do
        local j=i%#low+1
        face(low[i],high[i],high[j],true)
        face(low[i],high[j],low[j],true)
    end
end
local bark=C(48,37,60)
local edge=C(100,81,109)
local frost=C(204,208,239)
-- Sweep a tapered twig in its own coordinate frame, including broken tips.
local function twig(v,face,a,b,c,r,snow)
    local axis=(c-a).Unit
    local side=axis:Cross(V(.16,1,.27)).Unit
    local up=side:Cross(axis)
    local previous
    for i,center in {a,b} do
        local row={}
        for k=1,5 do
            local t=k*2*pi/5
            local n=side*cos(t)+up*sin(t)
            local color=if snow and n.Y>.55 then frost else bark:Lerp(edge,.46+.4*n.X)
            row[k]=v(center+n*(if i==1 then r else r*.51),color)
        end
        if previous then band(face,previous,row) end
        previous=row
    end
    local tip=v(c,edge)
    for k=1,5 do face(previous[k],tip,previous[k%5+1],true) end
end
local function snag(_,v,face)
    local trunk={V(0,-.22,0),V(-.62,2.1,.13),V(.31,4.25,.42),
        V(.37,6.11,-.14),V(-.5,8.35,.21),V(.28,10.07,.05),V(1.13,11.82,-.28)}
    local last
    for i,p in trunk do
        local row={}
        for k=1,7 do
            local t=k*2*pi/7+.094*i
            local radius=({1.1,.66,.55,.48,.34,.19,.048})[i]
            row[k]=v(p+V(cos(t)*radius,0,sin(t)*radius),if k%3==1 then edge else bark)
        end
        if last then band(face,last,row) end
        last=row
    end
    for i=1,10 do
        local t=i*2.398+.41
        local d=V(cos(t),0,sin(t))
        local u=V(-d.Z,0,d.X)
        local base=trunk[1+math.ceil(i*.5)]
        local elbow=base+d*(2.37-.133*i)+V(0,.35+.61*sin(i),0)
        local endpt=elbow+d*(1.16-.051*i)+u*.71+V(0,1.63+.54*cos(t),0)
        twig(v,face,base,elbow,endpt,.362-.021*i,i%3~=0)
        if i%3~=0 then
            local spur=elbow-u*.76+d*.73+V(0,.4,0)
            twig(v,face,elbow,spur,spur+d*.61+V(0,1.22,0),.136,false)
        end
    end
end
local function shards(_,v,face)
    for i,q in {{0,0,1,.19},{-.62,.19,.69,-.32},{.76,.24,.54,.49},{-.19,.61,.44,.17}} do
        local prev
        for j,y in {-.05,.22,.71} do
            local row={}
            for k=1,5 do
                local a=k*2*pi/5+.62*i
                local r=q[3]*(if j==3 then .32 else .41)
                local p=V(q[1]+r*cos(a)+q[4]*y,3.3*y*q[3],q[2]+r*sin(a))
                local tint=if j==1 then C(39,23,73) elseif j==2 then C(112,64,213) else C(199,159,254)
                row[k]=v(p,tint:Lerp(C(46,109,216),.42+.4*cos(2*a)))
            end
            if prev then band(face,prev,row) end
            prev=row
        end
        local tip=v(V(q[1]+q[4],3.3*q[3],q[2]),C(231,225,255))
        for k=1,5 do face(prev[k],tip,prev[k%5+1],true) end
    end
end

function Moon.init(art,alpine)
    art.relief("Moon schist",alpine.obsidian)
    art.relief("Moon snag",snag)
    art.relief("Moon shards",shards)
    art.relief("Moon slate",function(loft,v,face) alpine.flags(loft,v,face,true) end)
end
local trees={["Blue spruce"]=true,["Rime fir"]=true,["Layered fir"]=true,["Wind pine"]=true}
local rocks={["Rock shelf"]=true,Icefall=true,Scree=true,Basalt=true}
local hues={["Granite curb"]=C(206,201,240),Cornice=C(221,224,255),["Fir hollow"]=C(183,179,235),
    ["Powder bank"]=C(229,229,255),Holly=C(165,152,212),Bracken=C(180,149,223),
    ["Winter heath"]=C(156,138,185)}
local white=C(255,255,255)
function Moon.paving(art,parent,f,size,tint,courtTeam)
    local p=f*(size*V(10,0,10))
    local strength=if courtTeam then (if courtTeam==2 then 1 else 0) else influence(p.X,p.Z)
    if strength>.72 and art.has("Moon slate") then
        return art.put(parent,"Moon slate",f,size,tint)
    end
    return art.put(parent,"Rose relief",f,size,tint:Lerp(C(192,196,235),strength))
end
function Moon.put(art,parent,key,f,size,tint)
    local pos=f.Position
    local strength=influence(pos.X,pos.Z)
    if strength<=0 then return art.put(parent,key,f,size,tint) end
    local choice=.5+.5*sin(pos.X*1.312+pos.Z*2.468)
    local shade=hues[key]
    local variant
    if trees[key] then
        shade=C(157,166,205)
        if choice<.41*strength then variant="Moon snag" end
    elseif rocks[key] then
        shade=C(154,144,195)
        if key~="Basalt" and choice<.79*strength then variant="Moon schist" end
    elseif key=="Frost bloom" then
        if strength>.34 then variant="Moon shards" end
    end
    if variant and art.has(variant) then
        -- Match the approved original box, including its off-center pivot.
        local center,box=art.bounds(key,f,size)
        if center then
            local origin,unit=art.bounds(variant,CFrame.new(),V(1,1,1))
            local scale=V(box.X/unit.X,box.Y/unit.Y,box.Z/unit.Z)
            return art.put(parent,variant,f+(center-f*(origin*scale)),scale)
        end
    end
    if shade then tint=(tint or white):Lerp(shade,strength) end
    return art.put(parent,key,f,size,tint)
end
return Moon
]]></string>
        </Properties>
      