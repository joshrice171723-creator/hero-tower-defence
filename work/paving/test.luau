
local Vector3={new=vector.create}
local Color3={fromRGB=vector.create}
local function old()
-- Reusable environment meshes. Draw functions feed WinterArt's existing
-- static mesh builder. Positions use the original authoring pivots in studs.
local Alpine={}
local V,C=Vector3.new,Color3.fromRGB
local cos,sin,pi,tau=math.cos,math.sin,math.pi,2*math.pi
local powder=C(253,250,251)
local cornflower=C(154,178,218)
local snow=C(216,229,249)
local drift
local umber=C(67,54,62)
local joint=C(41,36,55)

-- Sweep counterclockwise from +X toward +Z, with low rows first.
local function join(face,low,high)
    for i=1,#low do
        local k=i%#low+1
        face(low[i],high[i],high[k],true)
        face(low[i],high[k],low[k],true)
    end
end

local function close(face,row,center)
    for i=1,#row do face(center,row[i%#row+1],row[i],true) end
end

-- Adjacent flags share a perturbed grid. Each clips a different amount
-- from either end of every edge. A narrow, dark bed shows through the chips.
local flags={C(151,133,127),C(142,127,132),C(161,141,128),C(133,125,135),
    C(156,139,138),C(146,130,126),C(159,143,134),C(137,124,128)}
function Alpine.flags(_,v,face,moon)
    local function point(x,z,y,c) return v(V(x,y,z),c) end
    local a,b=point(0,0,0,joint),point(0,20,0,joint)
    local c,d=point(20,20,0,joint),point(20,0,0,joint)
    face(a,b,c,true)
    face(a,c,d,true)
    local function corner(i,j)
        local phase=(i%5)*7.739+(j%6)*4.116
        local x=4*i+(if i==0 or i==5 then 0 else .57*sin(phase)+.54*(j%2-.5))
        local z=j*20/6+(if j==0 or j==6 then 0 else .39*cos(phase*.63))
        return V(x,0,z)
    end
    -- A ten-sided keystone replaces six cells of each 20-stud repeat.
    -- The outer bevel follows their existing irregular boundary exactly.
    local center=V(10,0,10)
    local perimeter={corner(1,2),corner(2,2),corner(3,2),corner(4,2),corner(4,3),
        corner(4,4),corner(3,4),corner(2,4),corner(1,4),corner(1,3)}
    local bed=if moon then C(35,45,82) else C(101,64,50)
    local plate=if moon then C(73,84,142) else C(168,105,67)
    local gleam=if moon then C(192,241,255) else C(255,225,139)
    local metal=if moon then C(117,151,236) else C(238,153,61)
    local last
    for level,q in {{.063,.003,joint},{.19,.104,bed},{.32,.13,plate}} do
        local row={}
        for k,a in perimeter do
            row[k]=v(a+vector.normalize((center-a))*q[1]+V(0,q[2],0),q[3])
        end
        if last then join(face,last,row) end
        last=row
    end
    close(face,last,v(center+V(0,.13,0),bed))
    local function pin(x,z,h,tint)
        return v(center+V(x,h,z),tint)
    end
    -- Brass and silver wings taper away into the surrounding stone.
    for _,side in {-1,1} do
        local a,b=pin(2.43*side,0,.147,metal),pin(4.94*side,0,.147,gleam)
        local c,d=pin(3.26*side,.49*side,.147,gleam),pin(3.26*side,-.49*side,.147,metal)
        face(a,c,b,true)
        face(a,b,d,true)
    end
    local outer,inner={},{}
    for k=1,20 do
        local a=k*tau/20
        local r=if moon then 2.29 elseif k%2==0 then 2.49 else 1.79
        outer[k]=pin(r*cos(a),r*sin(a),.143,if k%2==0 then gleam else metal)
        inner[k]=pin(1.6*cos(a),1.6*sin(a),.154,if moon then metal else gleam)
    end
    join(face,outer,inner)
    close(face,inner,pin(0,0,.154,if moon then bed else metal))
    if moon then
        -- A crescent cut from two arcs sharing the same two tips.
        local first=pin(.64,-1.25,.17,gleam)
        local left,right
        for k=1,9 do
            local t=k/10
            local z=2.5*t-1.25
            local a=pin(.64-2.02*sin(t*pi)^.65,z,.17,gleam)
            local b=pin(.64-1.08*sin(t*pi)^.65,z,.17,C(148,198,255))
            if left then
                face(left,a,b,true)
                face(left,b,right,true)
            else face(first,a,b,true) end
            left,right=a,b
        end
        face(left,pin(.64,1.25,.17,gleam),right,true)
        local star={}
        for i=1,8 do
            local r=if i%2==0 then .66 else .19
            star[i]=pin(.76+r*cos(i*pi/4),r*sin(i*pi/4),.17,gleam)
        end
        close(face,star,pin(.76,0,.1756366,C(255,254,255)))
    else
        local sun={}
        for i=1,12 do sun[i]=pin(cos(i*pi/6),sin(i*pi/6),.168,metal) end
        close(face,sun,pin(0,0,.1756366,C(255,249,202)))
    end
    for i=0,4 do
        for j=0,5 do
            if i>=1 and i<=3 and (j==2 or j==3) then continue end
            local corners={corner(i,j),corner(i+1,j),corner(i+1,j+1),corner(i,j+1)}
            local p=(corners[1]+corners[2]+corners[3]+corners[4])*.25
            local seed=i*17.63+j*2.17
            local tint=flags[1+math.floor(3.99*(1+cos(5.7*seed)))]
            if moon then
                tint=vector.lerp(tint,C(61,75,130),.76+.13*sin(seed))
            else
                tint=vector.lerp(tint,C(207,147,99),.36+.17*cos(seed))
            end
            local h=.134+.02*cos(seed*1.3)
            local toe,rim,top={},{},{}
            for t,q in corners do
                for k=1,2 do
                    local nextCorner=corners[if k==1 then (t+2)%4+1 else t%4+1]
                    local cut=.132+.092*sin(seed+3.57*t+1.62*k)
                    local delta=vector.lerp(q,nextCorner,cut)-p
                    local normal=vector.normalize(delta)
                    local edge=p+delta-normal*.039
                    local wear=.141+.069*sin(seed*2+t*3.15+k*.72)
                    local light=math.clamp(.54-.31*normal.X-.32*normal.Z,0,1)
                    local y=h+.007*delta.X*sin(seed)+.009*delta.Z*cos(seed)
                    table.insert(toe,v(edge+V(0,.002,0),joint))
                    -- Shade the recessed side of each worn crown. The same
                    -- corner IDs and face UVs carry the mortar and stone.
                    local finish=if light<.34 then vector.lerp(tint,joint,.55)
                        elseif light<.65 then tint
                        else vector.lerp(tint,C(225,204,182),.28)
                    if moon then
                        -- Spindrift collects at exposed edges and in a few joints.
                        local amount=math.max(0,cos(1.54*edge.X+1.02*edge.Z)-.49)
                        local verge=math.max(0,1-math.min(edge.Z,20-edge.Z)/3.9)
                        finish=vector.lerp(finish,snow,math.min(.88,amount*(.46+1.29*verge)))
                    else
                        table.insert(rim,v(edge-normal*.034+V(0,y-.062,0),if light<.54 then joint else umber))
                    end
                    table.insert(top,v(edge-normal*wear+V(0,y,0),finish))
                end
            end
            if moon then
                join(face,toe,top)
            else
                join(face,toe,rim)
                join(face,rim,top)
            end
            close(face,top,v(p+V(0,h+.013,0),tint))
            -- Short mineral veins split some crowns. Keep them below the
            -- marker plane and inside the crown, even at a chipped corner.
            if sin(seed*3.77)>.36 then
                local dir=V(cos(seed),0,sin(seed))
                local cross=V(-dir.Z,0,dir.X)
                local prevLeft,prevRight
                for index,q in {{-.79,.057,.002},{-.48,-.048,.039},{-.14,.018,.029},
                    {.13,-.031,.019},{.42,.13,.003}} do
                    local d=dir*q[1]+cross*q[2]
                    local y=h+.018+.007*d.X*sin(seed)+.009*d.Z*cos(seed)
                    local edge=p+d+V(0,y,0)
                    local left=v(edge-cross*q[3],vector.lerp(tint,joint,.78))
                    local right=v(edge+cross*q[3],vector.lerp(tint,joint,.55))
                    if index>1 then
                        face(prevLeft,prevRight,right,true)
                        face(prevLeft,right,left,true)
                    end
                    prevLeft,prevRight=left,right
                end
            end
        end
    end
end

return Alpine.flags
end
local function new()
-- Reusable environment meshes. Draw functions feed WinterArt's existing
-- static mesh builder. Positions use the original authoring pivots in studs.
local Alpine={}
local V,C=Vector3.new,Color3.fromRGB
local cos,sin,pi,tau=math.cos,math.sin,math.pi,2*math.pi
local powder=C(253,250,251)
local cornflower=C(154,178,218)
local snow=C(216,229,249)
local drift
local umber=C(67,54,62)
local joint=C(41,36,55)

-- Sweep counterclockwise from +X toward +Z, with low rows first.
local function join(face,low,high)
    for i=1,#low do
        local k=i%#low+1
        face(low[i],high[i],high[k],true)
        face(low[i],high[k],low[k],true)
    end
end

local function close(face,row,center)
    for i=1,#row do face(center,row[i%#row+1],row[i],true) end
end

-- Adjacent flags share a perturbed grid. Each clips a different amount
-- from either end of every edge. A narrow, dark bed shows through the chips.
local flags={C(151,133,127),C(142,127,132),C(161,141,128),C(133,125,135),
    C(156,139,138),C(146,130,126),C(159,143,134),C(137,124,128)}
function Alpine.flags(_,v,face,moon,plain)
    local function point(x,z,y,c) return v(V(x,y,z),c) end
    local a,b=point(0,0,0,joint),point(0,20,0,joint)
    local c,d=point(20,20,0,joint),point(20,0,0,joint)
    face(a,b,c,true)
    face(a,c,d,true)
    local function corner(i,j)
        local phase=(i%5)*7.739+(j%6)*4.116
        local x=4*i+(if i==0 or i==5 then 0 else .57*sin(phase)+.54*(j%2-.5))
        local z=j*20/6+(if j==0 or j==6 then 0 else .39*cos(phase*.63))
        return V(x,0,z)
    end
    if not plain then
        -- A ten-sided keystone replaces six cells of each 20-stud repeat.
        -- The outer bevel follows their existing irregular boundary exactly.
        local center=V(10,0,10)
        local perimeter={corner(1,2),corner(2,2),corner(3,2),corner(4,2),corner(4,3),
            corner(4,4),corner(3,4),corner(2,4),corner(1,4),corner(1,3)}
        local bed=if moon then C(35,45,82) else C(101,64,50)
        local plate=if moon then C(73,84,142) else C(168,105,67)
        local gleam=if moon then C(192,241,255) else C(255,225,139)
        local metal=if moon then C(117,151,236) else C(238,153,61)
        local last
        for level,q in {{.063,.003,joint},{.19,.104,bed},{.32,.13,plate}} do
            local row={}
            for k,a in perimeter do
                row[k]=v(a+vector.normalize((center-a))*q[1]+V(0,q[2],0),q[3])
            end
            if last then join(face,last,row) end
            last=row
        end
        close(face,last,v(center+V(0,.13,0),bed))
        local function pin(x,z,h,tint)
            return v(center+V(x,h,z),tint)
        end
        -- Brass and silver wings taper away into the surrounding stone.
        for _,side in {-1,1} do
            local a,b=pin(2.43*side,0,.147,metal),pin(4.94*side,0,.147,gleam)
            local c,d=pin(3.26*side,.49*side,.147,gleam),pin(3.26*side,-.49*side,.147,metal)
            face(a,c,b,true)
            face(a,b,d,true)
        end
        local outer,inner={},{}
        for k=1,20 do
            local a=k*tau/20
            local r=if moon then 2.29 elseif k%2==0 then 2.49 else 1.79
            outer[k]=pin(r*cos(a),r*sin(a),.143,if k%2==0 then gleam else metal)
            inner[k]=pin(1.6*cos(a),1.6*sin(a),.154,if moon then metal else gleam)
        end
        join(face,outer,inner)
        close(face,inner,pin(0,0,.154,if moon then bed else metal))
        if moon then
            -- A crescent cut from two arcs sharing the same two tips.
            local first=pin(.64,-1.25,.17,gleam)
            local left,right
            for k=1,9 do
                local t=k/10
                local z=2.5*t-1.25
                local a=pin(.64-2.02*sin(t*pi)^.65,z,.17,gleam)
                local b=pin(.64-1.08*sin(t*pi)^.65,z,.17,C(148,198,255))
                if left then
                    face(left,a,b,true)
                    face(left,b,right,true)
                else face(first,a,b,true) end
                left,right=a,b
            end
            face(left,pin(.64,1.25,.17,gleam),right,true)
            local star={}
            for i=1,8 do
                local r=if i%2==0 then .66 else .19
                star[i]=pin(.76+r*cos(i*pi/4),r*sin(i*pi/4),.17,gleam)
            end
            close(face,star,pin(.76,0,.1756366,C(255,254,255)))
        else
            local sun={}
            for i=1,12 do sun[i]=pin(cos(i*pi/6),sin(i*pi/6),.168,metal) end
            close(face,sun,pin(0,0,.1756366,C(255,249,202)))
        end
    end
    for i=0,4 do
        for j=0,5 do
            if not plain and i>=1 and i<=3 and (j==2 or j==3) then continue end
            local corners={corner(i,j),corner(i+1,j),corner(i+1,j+1),corner(i,j+1)}
            local p=(corners[1]+corners[2]+corners[3]+corners[4])*.25
            local seed=i*17.63+j*2.17
            local tint=flags[1+math.floor(3.99*(1+cos(5.7*seed)))]
            if moon then
                tint=vector.lerp(tint,C(61,75,130),.76+.13*sin(seed))
            else
                tint=vector.lerp(tint,C(207,147,99),.36+.17*cos(seed))
            end
            local h=.134+.02*cos(seed*1.3)
            local toe,rim,top={},{},{}
            for t,q in corners do
                for k=1,2 do
                    local nextCorner=corners[if k==1 then (t+2)%4+1 else t%4+1]
                    local cut=.132+.092*sin(seed+3.57*t+1.62*k)
                    local delta=vector.lerp(q,nextCorner,cut)-p
                    local normal=vector.normalize(delta)
                    local edge=p+delta-normal*.039
                    local wear=.141+.069*sin(seed*2+t*3.15+k*.72)
                    local light=math.clamp(.54-.31*normal.X-.32*normal.Z,0,1)
                    local y=h+.007*delta.X*sin(seed)+.009*delta.Z*cos(seed)
                    table.insert(toe,v(edge+V(0,.002,0),joint))
                    -- Shade the recessed side of each worn crown. The same
                    -- corner IDs and face UVs carry the mortar and stone.
                    local finish=if light<.34 then vector.lerp(tint,joint,.55)
                        elseif light<.65 then tint
                        else vector.lerp(tint,C(225,204,182),.28)
                    if moon then
                        -- Spindrift collects at exposed edges and in a few joints.
                        local amount=math.max(0,cos(1.54*edge.X+1.02*edge.Z)-.49)
                        local verge=math.max(0,1-math.min(edge.Z,20-edge.Z)/3.9)
                        finish=vector.lerp(finish,snow,math.min(.88,amount*(.46+1.29*verge)))
                    else
                        table.insert(rim,v(edge-normal*.034+V(0,y-.062,0),if light<.54 then joint else umber))
                    end
                    table.insert(top,v(edge-normal*wear+V(0,y,0),finish))
                end
            end
            if moon then
                join(face,toe,top)
            else
                join(face,toe,rim)
                join(face,rim,top)
            end
            close(face,top,v(p+V(0,h+.013,0),tint))
            -- Short mineral veins split some crowns. Keep them below the
            -- marker plane and inside the crown, even at a chipped corner.
            if sin(seed*3.77)>.36 then
                local dir=V(cos(seed),0,sin(seed))
                local cross=V(-dir.Z,0,dir.X)
                local prevLeft,prevRight
                for index,q in {{-.79,.057,.002},{-.48,-.048,.039},{-.14,.018,.029},
                    {.13,-.031,.019},{.42,.13,.003}} do
                    local d=dir*q[1]+cross*q[2]
                    local y=h+.018+.007*d.X*sin(seed)+.009*d.Z*cos(seed)
                    local edge=p+d+V(0,y,0)
                    local left=v(edge-cross*q[3],vector.lerp(tint,joint,.78))
                    local right=v(edge+cross*q[3],vector.lerp(tint,joint,.55))
                    if index>1 then
                        face(prevLeft,prevRight,right,true)
                        face(prevLeft,right,left,true)
                    end
                    prevLeft,prevRight=left,right
                end
            end
        end
    end
end

return Alpine.flags
end

local function measure(draw,moon,plain)
    local vertices,triangles={},{}
    local peak=0
    local function v(pos,color)
        assert(pos.X>=0 and pos.X<=20 and pos.Z>=0 and pos.Z<=20)
        peak=math.max(peak,pos.Y)
        table.insert(vertices,tostring(pos).." "..tostring(color))
        return #vertices
    end
    local function face(a,b,c)
        assert(vertices[a] and vertices[b] and vertices[c])
        table.insert(triangles,""..a..","..b..","..c)
    end
    draw(nil,v,face,moon,plain)
    print(moon and "Moon" or "Sun",plain and "unmarked" or "emblem",#vertices,#triangles,peak)
    assert(peak<0.2)
    return table.concat(vertices,"|")..table.concat(triangles,"|")
end
for _,moon in {true,false} do
    local orig=measure(old(),moon,false)
    assert(orig==measure(new(),moon,false))
    assert(orig~=measure(new(),moon,true))
end
