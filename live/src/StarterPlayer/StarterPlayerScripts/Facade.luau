-- Reusable, client-only architectural details. No collision or picking geometry.
local Art=require(script.Parent:WaitForChild("WinterArt"))
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos=math.pi,math.sin,math.cos
local Facade={}
local Glints=require(script.Parent:WaitForChild("CrystalGlints"))
local ink,iron,slate=C(28,34,52),C(59,70,94),C(112,128,149)
local edge,frost,snow=C(169,182,198),C(185,207,231),C(247,251,255)
local bark,oak,cedar=C(59,37,37),C(116,66,36),C(179,112,58)
local old,bronze,gilt,gold=C(93,54,28),C(159,87,33),C(239,164,54),C(255,226,145)
local glass,amber=C(215,86,22),C(255,207,91)
local royal,shade=C(71,82,164),C(27,39,82)
local pearl,blue,ice=C(228,255,255),C(26,105,255),C(57,231,255)
local sunTint,moonTint=C(255,246,219),C(202,216,255)

-- Build chamfered courses and independent wedge-shaped voussoirs.
-- The same indexed profiles are shared by all copies of each template.
local function carving(v,face)
    local g={}
    local oct={{1,.72},{.72,1},{-.72,1},{-1,.72},{-1,-.72},{-.72,-1},{.72,-1},{1,-.72}}
    local function link(a,b,closed)
        for i=1,#a-(if closed then 0 else 1) do
            local j=i%#a+1
            face(a[i],b[i],b[j],true)
            face(a[i],b[j],a[j],true)
        end
    end
    local function layers(f,n,profile,pt)
        local prev
        for _,q in profile do
            local row={}
            for i=1,n do row[i]=v(f*pt(i,q),q[3]) end
            if prev then link(prev,row,true) end
            prev=row
        end
        for i=2,n-1 do face(prev[1],prev[i+1],prev[i],true) end
    end
    function g.stack(f,w,d,profile)
        layers(f,8,profile,function(i,q)
            return V(.5*w*oct[i][1]*q[2],q[1],.5*d*oct[i][2]*q[2])
        end)
    end
    function g.round(f,n,profile)
        layers(f,n,profile,function(i,q)
            local a=pi*2*(i-.5)/n
            return V(q[2]*cos(a),q[1],q[2]*sin(a))
        end)
    end
    function g.block(f,w,h,d,c)
        local e=math.min(h*.24,.085)
        g.stack(f*F(0,-h*.5,0),w,d,{{0,.95,c:Lerp(ink,.48)},{h-e,1,c},{h,.88,c:Lerp(snow,.27)}})
    end
    -- One shallow dressed block. Its buried back stays open against the
    -- parent wall. A lighter top bevel and a dark toe separate the courses.
    function g.course(f,width,h,depth,color)
        local lip,bed={},{}
        for i,p in {{-1,-1},{1,-1},{1,1},{-1,1}} do
            local x,y=p[1]*width*.5,p[2]*h*.5
            bed[i]=v(f*V(x,y,0),if i>2 then iron else ink)
            local finish=if i>2 then color:Lerp(frost,.31) else color:Lerp(iron,.25)
            lip[i]=v(f*V(.91*x,.76*y,depth),finish)
        end
        for i=1,4 do
            local j=i%4+1
            face(bed[i],bed[j],lip[j],true)
            face(bed[i],lip[j],lip[i],true)
        end
        face(lip[1],lip[2],lip[3],true)
        face(lip[1],lip[3],lip[4],true)
    end
    -- Fit overlapping cut slates directly to each roof slope. A narrow
    -- return under the exposed edge gives the tiles a visible thickness.
    function g.slates(sides,r0,r1,y0,y1,halfSpan,columns,light,dark,trim)
        for side=0,sides-1 do
            local f=A(0,side*2*pi/sides,0)
            for j=0,2 do
                local a,b=j/3,(j+1)/3
                local low=r0+(r1-r0)*a
                local high=r0+(r1-r0)*b
                local bottom,top=y0+(y1-y0)*a,y0+(y1-y0)*b
                local count=columns-(j%2)
                for i=0,count-1 do
                    local x0=halfSpan*(2*(i+.027)/count-1)
                    local x1=halfSpan*(2*(i+.973)/count-1)
                    local color=light:Lerp(dark,.46+.36*sin(13*i+4*j+side))
                    local cut=if j==0 and i%2==0 then trim else color:Lerp(frost,.32)
                    local toe=v(f*V(x0*low,bottom,low-.012),ink)
                    local heel=v(f*V(x1*low,bottom,low-.012),ink)
                    local left=v(f*V(x0*low,bottom,low+.117),cut)
                    local right=v(f*V(x1*low,bottom,low+.117),cut)
                    local upper=v(f*V(x1*high,top,high+.018),color)
                    local start=v(f*V(x0*high,top,high+.018),color:Lerp(shade,.31))
                    face(toe,heel,right,true)
                    face(toe,right,left,true)
                    face(left,right,upper,true)
                    face(left,upper,start,true)
                    face(toe,left,start,true)
                    face(heel,upper,right,true)
                end
            end
        end
    end
    function g.bank(f,w,h,d)
        g.stack(f,w,d,{{0,.94,frost},{h*.47,1,snow},{h,.69,snow}})
    end
    function g.wedge(f,start,arc,profile,n)
        local prev
        for i=0,n do
            local row={}
            local a=start+arc*i/n
            for j,q in profile do row[j]=v(f*V(q[1]*cos(a),q[2],q[1]*sin(a)),q[3]) end
            if prev then link(prev,row,true) end
            if i==0 or i==n then
                for j=2,#row-1 do
                    if i==0 then face(row[1],row[j+1],row[j],true) else face(row[1],row[j],row[j+1],true) end
                end
            end
            prev=row
        end
    end
    -- A hammered lozenge, drawn from the front. Raised alternating
    -- facets keep the enamel visible even when the sun is behind it.
    function g.seal(f,w,h,depth,color)
        local ring,bead={},{}
        for i=1,4 do
            local a=pi*.5*i
            local x,y=w*cos(a)*.5,h*sin(a)*.5
            ring[i]=v(f*V(x,y,0),if i<3 then gold else bronze)
            bead[i]=v(f*V(.69*x,.69*y,depth*.52),if i==1 then frost else color)
        end
        local center=v(f*V(0,h*.06,depth),color:Lerp(pearl,.69))
        for i=1,4 do
            local j=i%4+1
            face(ring[i],ring[j],bead[j],true)
            face(ring[i],bead[j],bead[i],true)
            face(bead[i],bead[j],center,true)
        end
    end
    function g.crystal(f,r,h,neutral,plain)
        local toe,tip=v(f*V(0,-h*.41,0),if neutral then C(126,82,103) else blue),v(f*V(.052,h*.59,0),pearl)
        local low,high={},{}
        for i=1,6 do
            local a=i*pi/3
            local p=V(r*cos(a),0,r*sin(a))
            low[i]=v(f*(p+V(0,-h*.18,0)),if neutral then (if i%2==0 then C(176,139,153) else C(213,172,178)) elseif i%2==0 then blue else C(43,181,255))
            high[i]=v(f*(p*.85+V(0,h*(.16+.038*sin(4*a)),0)),if neutral then (if i%2==0 then snow else C(235,207,199)) elseif i%2==0 then pearl else ice)
        end
        if plain then
            link(low,high,true)
        else
            -- The girdle catches the light below the existing cut tip.
            local belt={}
            for i=1,6 do
                local a=i*pi/3
                belt[i]=v(f*V(r*cos(a),h*(if i%2==0 then -.05 else .08),r*sin(a)),
                    if i%2==0 then pearl elseif neutral then C(127,102,148) else blue)
            end
            link(low,belt,true)
            link(belt,high,true)
        end
        for i=1,6 do
            local j=i%6+1
            face(tip,high[j],high[i],true)
            face(toe,low[i],low[j],true)
        end
    end
    return g
end

-- A pair of stepped stone outriggers rises behind the rotating weapon.
-- The two lower towers support the front mantle and its brass keystone.
local function bastion(_,v,face)
    local g=carving(v,face)
    for _,side in {-1,1} do
        local p=F(side*2.78,0,-2.66)
        g.stack(p,2.32,2.45,{
            {.05,1,ink},{.76,1,slate},{1.03,.94,edge},{1.06,.8,ink},
            {1.46,.8,slate},{1.53,.85,iron},{2.01,.82,slate},
            {2.06,.86,ink},{2.56,.8,edge},{2.69,.73,slate},
            {2.75,.79,old},{3.04,.8,gilt},{3.12,.72,gold},
            {3.16,.61,bark},{5.46,.57,oak},{5.56,.62,cedar},
            {5.68,.78,old},{5.97,.82,gold},{6.04,.63,ink},
            {6.64,.63,shade},{6.91,.96,royal},{7.04,.96,ink},
            {7.31,.96,gilt},{7.38,.95,gold},{7.49,.92,frost},{7.76,.64,snow},
        })
        for _,sign in {-1,1} do
            g.block(p*F(sign*.56,4.41,.635),.29,2.54,.33,cedar)
        end
        g.round(p,8,{{7.7,.69,ink},{7.94,.87,shade},{8.05,.92,gilt},{8.21,.85,gold}})
        -- Twin gilt standards on the backs of the outriggers. Leave
        -- the weapon sweep and the fitted footprint clear at every rank.
        local rear=p*A(0,pi,0)
        g.stack(rear*F(0,0,.741),1.27,.136,{
            {3.24,.055,bronze},{3.94,1,gold},{4.02,.94,shade},
            {5.34,.94,royal},{5.43,1,gilt},{5.53,.95,gold}})
        g.seal(rear*F(0,4.58,.812),1.04,1.62,.167,ice)
        g.seal(p*A(0,side*pi/2,0)*F(0,4.4,.697),1.17,2.12,.19,blue)
        local front=F(side*2.94,0,2.81)
        g.stack(front,2.05,2.25,{
            {.03,.98,iron},{.66,.98,slate},{.81,.96,edge},{.89,.84,ink},
            {1.46,.86,slate},{1.61,.84,edge},{1.63,.81,iron},
            {2.14,.77,slate},{2.31,.89,bronze},{2.47,.92,gold},
            {2.56,.86,iron},{3.05,.93,slate},{3.14,.97,edge},
            {3.27,.99,frost},{3.46,.82,snow},
        })
        g.bank(front*F(.015,1.83,.814),1.5,.46,.62)
        -- The dark notch reads as a stone arch behind the faceted heart.
        -- Brass splays and the paired blades grow vertically, inside the plinth.
        local rail=F(side*1.63,0,3.54)
        g.stack(rail,.83,.77,{{.13,1,iron},{1.26,.91,slate},{1.43,.92,gold},
            {1.58,.81,old},{2.93,.82,bronze},{3.29,.78,gold},{3.98,.07,gilt}})
        g.stack(front,1.33,1.29,{
            {3.35,1,old},{3.69,1,gold},{4.78,.81,shade},
            {4.94,1.03,royal},{5.22,1.06,gold},{5.31,.87,ink},
        })
        g.round(front,8,{{5.29,.72,ink},{5.47,1.028,shade},{5.64,1.028,frost},
            {5.86,.74,snow},{5.93,.61,old},{6.09,.738,gold}})
        -- Tapered strap on the outer edge, visible in the diagonal view.
        g.block(front*F(side*.619,4.31,.18),.177,1.68,.574,bronze)
        -- Dressed alternating quoin stones on the front and outer returns.
        for j=0,2 do
            local wall=front*A(0,side*pi*.5,0)
            local tint=if j==1 then slate else edge
            g.course(wall*F(0,.51+j*.71,.827),1.49,.63,.134,tint)
            g.course(p*A(0,pi,0)*F(0,.52+j*.81,.944),1.58,.733,.268,tint)
        end
        g.block(front*F(0,1.45,.98),.56,1.31,.25,old)
        g.block(front*F(0,1.52,1.06),.3,.9,.15,gilt)
        g.seal(front*A(0,side*pi/2,0)*F(-side*.25,1.51,.916),1.23,1.28,.11,royal)
        g.seal(front*F(0,4.3,.634),1.18,1.41,.13,amber)
    end
end
-- Keep the center jewel dominant. Low ranks have short illuminated
-- lintels, projectile batteries have split crest blades, and spell towers
-- carry a cut double flame above a dark collar.
local function conduit(_,v,face)
    local g=carving(v,face)
    for _,s in {-1,1} do
        g.round(F(s*2.78,0,-2.66),8,{{8.18,.59,edge},{8.47,.49,snow}})
        g.block(F(s*2.94,4.28,3.456),.298,1.17,.19,snow)
        g.block(F(s*1.612,2.21,3.866),.196,1.27,.134,frost)
    end
end
local function vanes(_,v,face)
    local g=carving(v,face)
    for _,s in {-1,1} do
        local f=F(s*2.78,0,-2.66)
        g.stack(f,1.11,1.01,{{8,.58,shade},{9.16,1,frost},{10.07,.06,pearl}})
        g.stack(f*F(-s*.529,0,.27),.57,.43,{{8.04,1,blue},{9.73,.117,pearl}})
        g.stack(F(s*2.94,0,2.81),1.07,1.01,{{6,.94,blue},{6.81,.93,pearl},{7.24,.07,ice}})
        g.block(F(s*2.94,4.28,3.456),.274,1.17,.19,frost)
    end
end
local function braziers(_,v,face)
    local g=carving(v,face)
    for _,s in {-1,1} do
        g.crystal(F(s*2.78,8.71,-2.66),.596,2.27,true)
        g.round(F(s*2.94,0,2.81),6,{{5.99,.41,shade},{6.41,.705,pearl},{6.56,.29,gold}})
        g.block(F(s*2.78,4.45,-1.941),.26,1.87,.131,snow)
    end
end

-- The alternating courses fill the footprint above the original plinth.
-- Color the projecting snow edge separately from the shadow below.
local function ashlar(_,v,face)
    local g=carving(v,face)
    for i=0,3 do
        local f=A(0,i*pi/2,0)
        for j=1,2 do
            local n=j+1
            for k=1,n do
                local w=4.35/n
                local a=sin(3.4*k+i+.8*j)
                g.block(f*F((k-.5-.5*n)*w,.74*j+.25,3.364),w-.038,.687,.56,
                    slate:Lerp(iron,.32+.23*a))
            end
        end
        -- A half-bond stone sill below the tall courses.
        for k=-1,1 do
            local stone=if k==0 then iron else slate
            g.course(f*F(1.34*k,.455,3.551),1.31,.525,.235,stone)
        end
        g.block(f*F(0,2.17,3.46),4.96,.229,.62,bronze)
        g.block(f*F(0,2.36,3.54),4.76,.166,.56,gold)
        g.bank(f*F(.26,2.46,3.44),4.42,.36,.99)
        if i~=0 then
            for _,x in {-1.35,0,1.35} do
                g.seal(f*F(x,1.33,3.666),1.04,1.1,.177,if x==0 then ice else royal)
            end
        end
    end
end

-- Deliberately separate the bright engraved lines from the heavy stone.
-- The lower lens and TransitOrigin belong to the existing portal renderer.
local function causeway(_,v,face)
    local g=carving(v,face)
    for i=0,15 do
        local a=i*pi/8
        local light=.3+.23*sin(i*2.3)
        local top=slate:Lerp(edge,light)
        local h=if i%2==1 then .688 else .749
        g.wedge(F(),a+.018,pi/8-.036,{
            {2.396,.26,iron},{2.394,h-.051,old},{2.47,h,gold},{2.59,h,bronze},
            {2.66,h-.09,ink},{3.36,h-.076,top},{3.52,h+.071,edge},
            {3.68,h-.024,top},{3.79,.348,iron},{3.79,.211,ink},
        },3)
        if i%4==3 or i%4==0 then
            local f=A(0,-a-pi/16,0)*F(3.49,h+.013,0)
            g.bank(f,.71,.191,1.163)
        end
    end
    for j=0,3 do
        local f=A(0,j*pi/2,0)*F(0,0,3.26)
        g.stack(f,1.31,1.31,{{.58,1,iron},{.94,1,slate},{1.02,.93,bronze},
            {1.17,.95,gold},{1.21,.81,iron},{1.56,.83,slate},{1.67,.99,frost},{1.78,.97,snow}})
        g.round(f,8,{{1.7,.57,ink},{1.79,.61,bronze},{1.9,.53,gold}})
    end
end
local function runes(_,v,face)
    local g=carving(v,face)
    for i=0,15 do
        local a=i*pi/8
        g.wedge(F(),a+.021,pi/8-.042,{{2.145,.666,edge},{2.22,.794,snow},
            {2.604,.792,snow},{2.68,.666,edge}},3)
        if i%4~=0 then
            local f=A(0,-a,0)*F(3.04,.742,0)
            for _,s in {-1,1} do
                g.round(f*F(0,.011,.164*s)*A(0,s*.665,0),4,{{-.034,.188,edge},{.039,.149,snow}})
            end
        end
    end
    for i=0,3 do g.crystal(A(0,i*pi/2,0)*F(0,2.16,3.26),.463,1.345,true,true) end
end

-- Roof lantern, with paired dormers, copper drip edges, snow and a finial.
-- Use the ridge behind the existing trade emblem. No second shopfront.
local function turret(_,v,face)
    local g=carving(v,face)
    g.stack(F(),5.9,5.7,{{0,1,iron},{1,1,slate},{1.3,.94,edge},
        {1.47,1,bronze},{1.71,1,gold},{1.91,.85,ink},{4.61,.84,shade},{4.83,.94,gilt},{5.1,1,gold}})
    for k=0,3 do
        local f=A(0,k*pi*.5,0)
        g.block(f*F(0,3.19,2.38),2.39,2.8,.46,ink)
        g.block(f*F(0,3.1,2.65),1.6,2.03,.26,glass)
        g.block(f*F(0,3.33,2.754),1.54,1.48,.21,amber)
        g.block(f*F(0,3.22,2.866),.175,2.26,.18,old)
        g.block(f*F(0,3.54,2.845),1.97,.151,.18,old)
        g.bank(f*F(.14,1.59,2.73),2.93,.436,.69)
    end
    g.slates(4,3.331,2.154,5.53,6.99,.714,6,C(77,148,213),shade,gilt)
    g.slates(4,2.356,.808,7.58,9.39,.714,4,C(72,132,207),shade,gold)
    g.stack(F(),6.73,6.73,{{5.01,.94,shade},{5.27,1,gilt},{5.39,.98,gold},
        {5.53,.99,royal},{6.99,.64,royal},{7.14,.7,ink},{7.38,.71,bronze},{7.49,.72,gold},
        {7.58,.7,shade},{9.39,.24,royal},{9.49,.31,frost},{9.84,.215,snow},{10.04,.15,bronze}})
    for i=0,3 do
        local side=A(0,i*pi*.5,0)
        g.seal(side*F(0,6.52,2.715)*A(-.68,0,0),2.68,1.81,.26,blue)
        g.seal(side*F(0,8.36,1.741)*A(-.69,0,0),1.47,2.17,.22,amber)
    end
    g.round(F(),8,{{9.84,.49,old},{10.25,.95,gilt},{10.61,.81,gold},{11.66,.036,snow}})
    for i=0,3 do
        g.bank(A(0,i*pi*.5,0)*F(.35*cos(i*4.4),5.62,2.64),3.9+.77*sin(i),.598,1.06)
    end
end

-- Pair of deep, tapered entry piers framing a single door or counter.
local function arcade(_,v,face)
    local g=carving(v,face)
    for _,s in {-1,1} do
        local f=F(s*4.67,0,0)
        g.stack(f,2.24,2.2,{{.045,.99,iron},{.52,1,slate},{.72,.92,edge},
            {.75,.87,iron},{1.68,.85,slate},{1.83,.97,edge},{1.9,.9,bronze},
            {2.17,.93,gold},{2.24,.75,bark},{5.52,.71,oak},{5.7,.77,cedar},
            {5.76,.84,old},{6.15,.92,gilt},{6.34,1,gold},{6.49,.97,bark}})
        -- Cut the lower pier into staggered courses. Keep the glass
        -- and the inner opening free for the authored vendor and door.
        for j=0,2 do
            local count=if j==1 then 3 else 2
            local w=1.82/count
            for k=1,count do
                local tint=if (j+k)%2==0 then slate else edge
                g.course(f*F((k-(count+1)*.5)*w,.364+j*.547,.892),w-.032,.508,.244,tint)
            end
        end
        for _,side in {-1,1} do
            g.course(f*F(side*.664,3.965,.88),.244,3.19,.248,gilt)
        end
        g.block(f*F(0,3.85,.8),1.21,2.88,.39,ink)
        g.block(f*F(0,3.85,1.025),.93,2.63,.17,bronze)
        g.block(f*F(0,3.87,1.12),.711,2.39,.134,glass)
        g.block(f*F(0,3.87,1.165),.57,2.19,.14,amber)
        g.block(f*F(0,4.49,1.216),.88,.12,.114,old)
        g.bank(f*F(.12,2.13,1.02),1.81,.418,.49)
        g.bank(f*F(-.15,6.46,.66),2.31,.47,.931)
        g.block(f*F(-s*.94,5.64,.04)*A(0,0,-s*.748),.408,2.86,.761,cedar)
    end
    -- Splayed brass soffit brackets with small shaded dentils.
    for _,s in {-1,1} do
        for j=0,3 do
            local x=s*(3.26+j*.57)
            g.course(F(x,6.067+j*.074,.664),.428,.574,.436,if j%2==0 then gilt else cedar)
        end
        g.course(F(s*3.205,5.061,.361)*A(0,0,-s*.748),.279,2.08,.135,gold)
    end
    g.block(F(0,6.51,0),11.91,.49,1.51,bark)
    g.block(F(0,6.71,.72),11.9,.29,.275,gilt)
    g.bank(F(-1.13,6.89,.35),8.23,.38,1.07)
    -- Deep blue enamel guild sign, with raised gold wings. The
    -- shop's local front and rear transformations both include this cut.
    g.stack(F(0,0,1.34),5.81,.45,{{5.72,.36,old},{5.96,.91,gold},
        {6.11,1,shade},{7.06,1,royal},{7.19,.91,gilt},{7.41,.32,gold}})
    for _,s in {-1,1} do
        for j=0,2 do
            local x=1.25+.47*j
            g.block(F(s*x,6.47+j*.106,1.597)*A(0,0,-s*.32),.27,1.01-j*.176,.15,gilt)
        end
        g.seal(F(s*4.67,6.04,1.12),1.52,1.24,.28,blue)
    end
    g.seal(F(0,6.61,1.596),2.27,2.82,.49,ice)
end

local function windowGlass(_,v,face)
    local g=carving(v,face)
    for _,s in {-1,1} do
        for _,y in {3.38,4.82} do
            g.block(F(s*4.67,y,1.227),.48,if y<4 then 1.44 else .47,.048,C(255,189,64))
        end
    end
end

-- Large luminous crest for each roof. Color comes from the vendor role.
local function crest(_,v,face)
    local g=carving(v,face)
    g.crystal(F(0,1.34,0),1.06,3.73,true)
    for i=0,3 do
        local f=A(0,i*pi/2,0)*F(.89,.642,0)
        g.crystal(f,.447,1.78,true)
    end
end

local function chimney(_,v,face)
    local g=carving(v,face)
    for i=0,3 do
        local side=A(0,i*pi*.5,0)
        for j=0,3 do
            local n=2+j%2
            local w=2.13/n
            for k=1,n do
                local x=(k-.5*(n+1))*w
                local stone=if (i+j+k)%2==0 then slate else iron
                g.course(side*F(x,.433+j*.655,1.398),w-.031,.625,.237,stone)
            end
        end
    end
    g.stack(F(),3.39,3.38,{
        {0,.97,ink},{1.0,.95,slate},{1.09,.87,iron},{1.87,.88,slate},{1.95,.91,edge},
        {2,.847,ink},{2.8,.84,shade},{2.93,1,old},{3.19,1,gilt},{3.27,1,gold},
        {3.36,.77,ink},{3.59,.77,royal},{3.73,.96,frost},{4.03,.62,snow},
    })
    for i=0,3 do
        local wall=A(0,i*pi*.5,0)
        g.seal(wall*F(0,1.84,1.527),1.77,1.94,.258,glass)
    end
    g.round(F(),10,{{3.93,1.24,ink},{4.13,1.39,gilt},{4.31,.88,gold}})
end

-- Sweep a pair of curved ribs around a hollow center. The crescent is
-- solid from both sides and leaves a visible opening above the finial.
local function crescent(v,face,f,r)
    local last
    for i=0,16 do
        local a=-pi*.781+pi*1.562*i/16
        local gap=math.max(.024,.394*(1-(i/8-1)^2))
        local row={}
        for k,q in {{1,-.068,slate},{1,.068,edge},{1-gap*.52,.16,snow},{1-gap,.052,frost},{1-gap,-.068,iron}} do
            row[k]=v(f*V(r*q[1]*sin(a),-r*q[1]*cos(a),r*q[2]),q[3])
        end
        if last then
            for j=1,5 do
                local k=j%5+1
                face(last[j],row[j],row[k],true)
                face(last[j],row[k],last[k],true)
            end
        end
        last=row
    end
end

local function moonTower(_,v,face)
    local g=carving(v,face)
    local obsidian,lapis,amethyst=C(22,18,55),C(49,45,108),C(125,73,188)
    -- Octagonal Moon roof planes use apothems rather than circumradii.
    local ap=cos(pi/8)
    g.slates(8,2.5*ap,1.76*ap,6.04,6.91,.41,3,amethyst,lapis,frost)
    g.slates(8,1.76*ap,1.08*ap,6.91,8.18,.41,3,C(122,85,186),obsidian,edge)
    g.round(F(),8,{{0,3.11,obsidian},{1.02,3.41,lapis},{1.24,3.37,frost},
        {1.53,2.63,obsidian},{4.42,2.43,amethyst},{4.66,3.1,edge},{4.91,3.14,snow},
        {5,3.5,obsidian},{5.23,3.55,amethyst},{5.55,3.36,lapis},{6.04,2.5,obsidian},
        {6.91,1.76,amethyst},{8.18,1.08,lapis},{9.72,.47,obsidian},{10.1,.74,frost}})
    for i=0,3 do
        local f=A(0,i*pi/2,0)
        g.stack(f*F(0,0,2.25),1.51,1.09,{{1.43,1,obsidian},{3.19,1,lapis},{4.38,.07,edge}})
        g.stack(f*F(0,0,2.69),.84,.47,{{1.81,1,C(86,109,219)},{3,.95,C(131,197,255)},{3.83,.04,snow}})
        g.round(f*F(2.43,0,0),6,{{4.87,.771,obsidian},{5.41,.84,amethyst},
            {5.74,.81,frost},{6.79,.63,amethyst},{9.27,.035,pearl}})
    end
    for i=0,3 do
        local rib=A(0,(i+.5)*pi*.5,0)
        g.seal(rib*F(0,3,2.566),1.45,2.77,.32,C(143,92,247))
        g.seal(rib*F(0,7.4,1.655)*A(-.48,0,0),1.33,2.37,.255,ice)
    end
    crescent(v,face,F(0,11.18,0),1.74)
    g.crystal(F(0,11.18,0),.409,1.11)
end

-- Front plate sits above the shared hall door, inside the existing eaves.
local function moonShield(_,v,face)
    local g=carving(v,face)
    g.stack(F(),5.72,.46,{{-2.78,.09,slate},{-1.17,.88,iron},{1.93,1,shade},{2.64,.38,edge}})
    g.stack(F(0,0,.077),5.35,.46,{{-2.46,.05,ink},{-1.08,.87,C(39,25,77)},
        {1.83,1,C(60,32,112)},{2.43,.29,C(112,70,174)}})
    crescent(v,face,F(0,.26,.371)*A(0,0,-.51),1.94)
    g.crystal(F(.56,.41,.468),.36,1.17)
end

-- An iron firebox, stepped refractory brick and a bank of hot coals.
local function hearth(_,v,face)
    local g=carving(v,face)
    g.block(F(0,2.31,0),7.38,4.57,.92,ink)
    g.block(F(0,1.99,.49),5.99,3.41,.24,C(115,36,18))
    g.block(F(0,1.27,.645),5.26,1.98,.17,C(227,69,16))
    for _,s in {-1,1} do
        for j=1,3 do
            g.block(F(3.46*s,j*1.17-.29,.372),1.17,1.14,.94,if j==2 then iron else slate)
        end
    end
    for j=-3,3 do
        local a=j*.333
        g.block(F(3.43*sin(a),2.06+2.25*cos(a),.34)*A(0,0,-a*.741),
            1.13,1.2,.97,if j==0 then gilt elseif j%2==0 then iron else slate)
    end
    g.block(F(0,.47,.48),8.05,.86,1.02,iron)
    for i=-2,2 do g.block(F(i*.995,.985,.875),.67,.4,.242,old) end
end
local function coals(_,v,face)
    local g=carving(v,face)
    for i=-2,2 do
        local h=if i==0 then 2.93 elseif i==1 then 2.32 else 1.55+.35*sin(3.8*i)
        g.stack(F(i*.959,0,.801),1.15,.223,{{.79,1,glass},{1.61,.93,amber},{.78+h,.046,gold}})
    end
end



-- The winter art builder commits each template as opaque static content.
-- A missing template leaves the original building and vendor queries intact.
local towerDetail={["March bastion"]=true,["March ice"]=true,["March ashlar"]=true,
    ["Ward blades"]=true,["Fire cups"]=true,["Crest light"]=true}
function Facade.init()
    for _,item in {
        {"Lunar steeple",moonTower},{"Crescent shield",moonShield},{"Firebox",hearth},{"Coal bed",coals},
        {"March bastion",bastion},{"Ward blades",vanes},{"Fire cups",braziers},{"March ice",conduit},{"March ashlar",ashlar},
        {"Rune causeway",causeway},{"Rune script",runes},{"Copper spire",turret},
        {"Entry colonnade",arcade},{"Guide glass",windowGlass},{"Crest light",crest},{"Stack",chimney},
    } do
        if not Art.has(item[1]) then Art.relief(item[1],item[2],towerDetail[item[1]]) end
    end
end

local function place(m,key,f,s,tint,lit,team)
    if not Art.has(key) then return end
    local p=Art.put(m,key,f,s,tint)
    if p and lit then
        p.Material=Enum.Material.Neon
        p.CastShadow=false
    end
    -- Cut tips are at .59h above each crystal's origin (see g.crystal).
    -- Register in mesh space once, before the model pivots into the field.
    if p then
        if key=="Crest light" then
            Glints.bind(p,f*(V(.052,1.34+.59*3.73,0)*s),tint,team,s.X)
        elseif key=="Fire cups" then
            for _,side in {-1,1} do
                Glints.bind(p,f*(V(side*2.78+.052,8.71+.59*2.27,-2.66)*s),tint,team,.68*s.X)
            end
        elseif key=="Lunar steeple" then
            Glints.bind(p,f*(V(.052,11.18+.59*1.11,0)*s),C(164,150,255),2,.58*s.X)
        elseif key=="Crescent shield" then
            Glints.bind(p,f*(V(.612,.41+.59*1.17,.468)*s),C(167,114,255),2,.54*s.X)
        elseif key=="Rune script" then
            for i=0,3 do
                Glints.bind(p,f*((A(0,i*pi/2,0)*V(.052,2.16+.59*1.345,3.26))*s),tint)
            end
        end
    end
    return p
end

function Facade.portal(m,hue)
    if not (Art.has("Rune causeway") and Art.has("Rune script")) then return end
    local s=V(1,1,1)
    place(m,"Rune causeway",F(),s,hue:Lerp(snow,.79))
    local glow=if hue.R>hue.B then C(255,162,44) else C(171,83,255)
    place(m,"Rune script",F(),s,glow,true)
end

-- Scale ornament only. Never scale the mount, weapon or crystal attachment.
-- Art-space caps sit below the lowest vertex of each fitted weapon at
-- every yaw. Preserve the authored rank branches, including both short paths.
-- Measured below the raised weapon at its lowest swept point.
local crownHeight={
    owtw=12.973,
    o002=15.428,
    o003=18.965,
    o001=22.083,
    o004=17.994,
    o000=22.052,
    hctw=13.348,
    h000=16.396,
    h002=18.481,
    h003=21.069,
    h004=17.443,
    h001=23.857,
    o00E=13.116,
    o00F=15.837,
    o00K=16.463,
    o00L=14.750,
    h00M=17.119,
    h00D=11.870,
    h005=15.425,
    o007=14.132,
    o00J=15.483,
    o005=15.858,
    o008=20.691,
}
local function fit(w,d,height)
    return V(w/8,height/10.14,d/8)
end
local accents={
    flare=C(255,126,38),ice=C(103,207,255),gore=C(255,63,44),farshot=C(255,201,105),
    hawk=C(195,147,255),viper=C(138,246,76),lantern=C(255,221,111),sling=C(255,149,64),
    furnace=C(255,94,35),ruin=C(208,108,255),venom=C(159,247,60),tar=C(162,123,246),
    citadel=C(255,85,53),
}
function Facade.energy(team,kind)
    local faction=if team==1 then C(83,213,255) else C(183,137,255)
    return if accents[kind] then accents[kind]:Lerp(faction,.108) else faction
end

function Facade.keystone(m,socket,core,h,tint,code,team)
    -- The crest's central cut is centered 1.34 units above its mesh origin.
    -- Offset only the art. Preserve the exact fitted strike attachment.
    local scale=math.min(h/1.58,core*.81,((crownHeight[code] or (h+1))-h)/2.21)
    return place(m,"Crest light",socket*F(0,-1.34*scale,0),V(core*.418,scale,core*.165),tint,true,team)
end

function Facade.keep(m,u,w,d,baseHeight,shoulder,kind,rank)
    if not (Art.has("March bastion") and Art.has("March ice")) then return false end
    local caster=kind=="flare" or kind=="ice" or kind=="gore" or kind=="venom" or kind=="furnace" or kind=="tar"
    local royal=kind=="ice" or kind=="gore" or kind=="citadel"
    local tier=if royal then 5 elseif kind=="bolt" or kind=="flare" then rank else 2
    local top=math.min(crownHeight[u.code] or shoulder*.64,shoulder)
    local height=top*(if tier==1 then .574 elseif tier==2 then .734 elseif tier==3 then .862 else 1)
    local shape=if tier==1 then "March ice" elseif caster then "Fire cups" else "Ward blades"
    local size=fit(w,d,height)
    local trim=if u.t==1 then sunTint else moonTint
    local tint=Facade.energy(u.t,kind)
    place(m,"March bastion",F(),size,trim)
    local veins=place(m,if Art.has(shape) then shape else "March ice",F(),size,tint,true,u.t)
    if veins then veins.Name="Bastion channels" end
    place(m,"March ashlar",F(),V(w/8,baseHeight/2.51,d/8),trim)
    return true
end

local pigment={
    UnifiedHall=C(85,203,255),SunCitadel=C(255,170,54),MoonCitadel=C(206,155,255),
    SunElixir=C(66,255,215),Outfitter=C(100,191,255),WardMarket=C(85,255,205),
    CinderMarket=C(255,132,63),RelicForge=C(210,143,255),
    SunHeart=C(255,148,63),MoonHeart=C(178,146,255),SunWell=C(78,216,255),
    MoonWell=C(188,153,255),JailSentinel=C(122,211,255),Vault=C(255,187,83),
}

-- f is identity for a new actor. A hall uses the existing world pivot, once
-- for the shared facade. All pieces are destroyed with that facade.
function Facade.dress(m,key,team,f,halfDepth,scale)
    -- Shop ornaments are axis-aligned in shop space. Scale their offsets
    -- and their geometry together, before mounting the original cut tips.
    local function put(parent,name,frame,size,color,lit,faction)
        if halfDepth then
            local localPos=f:PointToObjectSpace(frame.Position)
            local stretch=(scale or V(1,1,1))*V(1,1,.5)
            frame=frame+f:VectorToWorldSpace(localPos*stretch-localPos)
            size=size*stretch
        end
        return place(parent,name,frame,size,color,lit,faction)
    end
    local tint=pigment[key]
    if not tint then return end
    local dusk=team==2 or key=="MoonCitadel" or key=="MoonHeart"
    local trim=if dusk then moonTint else sunTint
    local glassTint=if dusk then C(199,209,255) else C(255,226,140)
    local roof=if dusk then C(255,145,255) else C(202,238,255)
    if dusk and (key=="UnifiedHall" or key=="JailSentinel" or key=="Vault") then tint=C(210,155,255) end
    local faction=if dusk or key=="MoonWell" then 2 else 1
    local function arch(x,z,w,h,d,rear)
        local p=f*F(x,0,z)
        if rear then p*=A(0,pi,0) end
        local size=V(w/12,h/7.38,d)
        put(m,"Entry colonnade",p,size,trim)
        put(m,"Guide glass",p,size,glassTint,true)
    end
    local function peak(x,y,z,s,h)
        if dusk and Art.has("Lunar steeple") then
            put(m,"Lunar steeple",f*F(x,y,z),V(s,h*.93,s),C(235,226,255))
        else
            put(m,"Copper spire",f*F(x,y,z),V(s,h,s),roof)
        end
    end
    local function chimneyAt(x,y,z,s,h)
        local p=f*F(x,y,z)
        if put(m,"Stack",p,V(s,h,s),trim) then
            put(m,"Crest light",p*F(0,h*4.21,0),V(s,s,s),tint,true,faction)
        end
    end
    if key=="UnifiedHall" then
        arch(0,5.021,16.58,8.67,.842)
        peak(0,10.95,-2.05,.99,1.025)
        if dusk then put(m,"Crescent shield",f*F(0,12.66,5.21),V(1.04,1.13,.89),snow) end
        for _,s in {-1,1} do
            peak(43.67*s,8.32,-.42,1.46,1.15)
            chimneyAt(25.3*s,9,-.61,1.12,1.053)
        end
    elseif key=="SunCitadel" or key=="MoonCitadel" then
        arch(0,6.12,10.24,8.04,1.12)
        peak(0,11.69,-1.34,1.029,.95)
        for _,s in {-1,1} do chimneyAt(8.45*s,10.05,-1.67,1,.85) end
    elseif key=="SunElixir" then
        arch(0,6.21,19.75,7.98,1.025)
        chimneyAt(-7.52,10.95,-1.122,1.05,.82)
        chimneyAt(-3.92,10.35,-2.51,.652,.52)
    elseif key=="Outfitter" then
        arch(0,6.11,13.86,7.16,1.05)
        peak(0,10.81,-1.99,.724,.63)
    elseif key=="RelicForge" or key=="CinderMarket" or key=="WardMarket" then
        arch(0,5.61,18.4,7.43,.954)
        if key=="RelicForge" then
            local mouth=f*F(0,0,5.68)
            if put(m,"Firebox",mouth,V(1,1,.97),sunTint) then
                put(m,"Coal bed",mouth,V(1,1,.97),C(255,216,156),true)
            end
            chimneyAt(-6.67,10.31,-.72,1.17,1.36)
        elseif key=="CinderMarket" then
            chimneyAt(0,10.66,-2.23,1.02,1.32)
        else
            for _,s in {-1,1} do
                put(m,"Crest light",f*F(s*5.93,13.21,-1.22),V(.89,.86,.89),tint,true,faction)
            end
        end
    elseif key=="SunHeart" or key=="MoonHeart" then
        arch(0,6.28,9.31,7.13,.961)
        arch(0,-6.28,9.31,7.13,.961,true)
        chimneyAt(0,17.36,0,.98,.622)
        for _,side in {-1,1} do
            chimneyAt(5.03*side,10.54,-4.72,.56,.53)
        end
    elseif key=="JailSentinel" or key=="Vault" then
        arch(0,3.08,6.95,6.26,.71)
        arch(0,-3.08,6.95,6.26,.71,true)
        if key=="Vault" then chimneyAt(0,10.23,0,.91,.56) end
    else
        for _,s in {-1,1} do
            put(m,"Crest light",f*F(2.31*s,2.21,.16),V(.73,1.28,.73),tint,true,faction)
        end
    end
end
return Facade
