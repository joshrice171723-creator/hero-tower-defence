-- The northern skyline is scenery in plaza space. +Z faces arrivals.
-- Four shared templates, placed once. No update loop, particles or lights.
local F,R,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local snow,ice,firn=C(246,248,255),C(158,186,222),C(204,220,242)
local cleft,granite,slate=C(49,56,85),C(110,126,155),C(67,79,104)
local ashlar,trim,gilt=C(155,154,170),C(202,194,186),C(237,180,92)

local function quad(tri,a,b,c,d)
    tri(a,b,c,true)
    tri(a,c,d,true)
end

-- Clockwise rings looking down. The same winding handles overhanging eaves.
local function seam(tri,low,high)
    for i=1,#low do
        local k=i%#low+1
        quad(tri,low[i],high[i],high[k],low[k])
    end
end

-- A wind-scoured horn with fluted buttresses. The snow line falls in the
-- gullies and breaks around dark outcrops. Local height and radius are 100.
local function summit(v,tri)
    local last
    for j=0,12 do
        local u=j/13
        local ring={}
        for i=1,42 do
            local a=i*pi/21
            local t=a+.13*u+.048*sin(5*a+u*4)
            local ridge=.62*cos(5*t)+.34*sin(9*t+.54)+.19*sin(17*t-2*u)
            local chip=sin(7.81*i+4.9*j)+.58*sin(2.3*i-7.1*j)
            local spine=.14*sin(3*t+u*4)+.065*cos(11*t-4*u)
            local r=100*((1-u)^.77)*(1+.24*ridge+.083*cos(3*t)+.093*chip+spine)
            local h=100*u+sin(pi*u)*(.94*chip+4.1*ridge)+2.61*chip*u
            local light=math.clamp(.42-.42*cos(t)+.09*ridge,0,1)
            local rock=cleft:Lerp(granite,light*.89+.055*(chip+1.6))
            local frost=ice:Lerp(snow,light*.91+.085)
            -- Separate scoured stone ribs from broken snow shelves near the crest.
            local cover=math.clamp((u-.61-.23*ridge-.18*chip+.11*cos(t*3))*12,0,1)
            local p=V(r*cos(t)+7*sin(3.9*u),h,.81*r*sin(t)-7*u)
            ring[i]=v(p,rock:Lerp(frost,cover))
        end
        if last then seam(tri,last,ring) end
        last=ring
    end
    local tip=v(V(-5,100,-7),snow)
    for i=1,#last do tri(last[i],tip,last[i%#last+1],true) end
end

-- A repeated, open stone span. End half-piers join across adjacent bays.
-- The arch is modelled through the deck, including the shaded underside.
local function viaduct(v,tri)
    local last
    for i=0,16 do
        local a=i*pi/16
        local x,y=-cos(a),sin(a)
        local stone=if i%3==1 then trim else ashlar:Lerp(slate,.14+.11*cos(i*6.83))
        local row={}
        for side,s in {1,-1} do
            local function at(r,z,tint)
                return v(V(x*r,-20+y*r,s*z),tint)
            end
            local radius=if i==8 then 12.3 else 13
            local inner=at(radius,5.05,stone:Lerp(cleft,.48))
            local rim=at(if i==8 then 16 else 15.2,5.05,stone)
            local wall=at(if i==8 then 16 else 15.2,4.45,slate)
            local top=v(V(x*16,-1.9,s*4.45),C(134,136,157))
            row[side]={inner,rim,wall,top}
            if last then
                local left,right=last[side],row[side]
                if s<0 then left,right=right,left end
                for k=1,3 do quad(tri,left[k],right[k],right[k+1],left[k+1]) end
            end
        end
        if last then quad(tri,last[2][1],row[2][1],row[1][1],last[1][1]) end
        last=row
    end
    for _,s in {-1,1} do
        local prev
        for _,p in {{-86,5,7,cleft},{-40,3.6,5,slate},{-22,3,4.45,ashlar},
            {-21.8,3.65,5.1,slate},{-20.4,3.65,5.1,trim},{-20,3,4.45,trim},
            {-19.99,1.2,4.45,slate},{-2,1.2,4.45,granite}} do
            local ring={}
            for _,d in {{-1,-1},{1,-1},{1,1},{-1,1}} do
                ring[#ring+1]=v(V(s*(16-p[2]*.5)+d[1]*p[2]*.5,p[1],d[2]*p[3]),p[4])
            end
            if prev then seam(tri,prev,ring) end
            prev=ring
        end
    end
    local prev
    for _,p in {{-2.1,4.45,slate},{-1.75,5.45,ashlar},{-.51,5.45,trim},
        {-.45,4.68,slate},{.86,4.68,ashlar},{1,5.02,ice},{1.69,4.87,snow}} do
        local ring={}
        for _,d in {{-1,-1},{1,-1},{1,1},{-1,1}} do
            ring[#ring+1]=v(V(16*d[1],p[1],d[2]*p[2]),p[3])
        end
        if prev then seam(tri,prev,ring)
        else quad(tri,ring[1],ring[2],ring[3],ring[4]) end
        prev=ring
    end
    quad(tri,prev[1],prev[4],prev[3],prev[2])
    -- Parapet blocks with irregular snow pillows above the shadow course.
    for i=-3,3 do
        local row
        for j,q in {{1.42,1.22,4.62,slate},{3.04,1.18,4.62,ashlar},
            {3.17,1.29,4.74,firn},{3.62,1.03,4.46,snow}} do
            local ring={}
            for k,d in {{-1,-1},{1,-1},{1,1},{-1,1}} do
                local y=q[1]+(if j==4 then .19*sin(3.7*i+k) else 0)
                ring[k]=v(V(4.72*i+d[1]*q[2],y,d[2]*q[3]),q[4])
            end
            if row then seam(tri,row,ring) end
            row=ring
        end
        quad(tri,row[1],row[4],row[3],row[2])
    end
end

-- A signal keep at either end of the high crossing. Octagonal stone wall,
-- recessed lancets, a broken snow line on a slate roof, and a gilt spire.
local function keep(v,tri)
    local prev
    for _,p in {{-51,9.3,slate},{-14,7.7,granite},{-13,8.2,trim},
        {-11.8,8.1,ashlar},{-11.4,7.2,granite},{-1,7.1,ashlar},
        {-.6,8.1,cleft},{.7,8.1,trim},{1,7.2,granite},{10,7.2,ashlar},
        {11,8.1,slate},{12.3,8.7,trim},{13,9.9,cleft},{14.2,10.1,ice},
        {15,9.5,snow},{16.4,7.6,slate},{23,1.55,cleft},{23.8,1.6,gilt},
        {24.7,.67,gilt},{29,.18,trim}} do
        local ring={}
        for i=1,8 do
            local a=(i-.5)*pi/4
            local drift=if p[1]==16.4 then 1.48*sin(3*a) else 0
            ring[i]=v(V(p[2]*cos(a),p[1]-drift,p[2]*sin(a)),p[3])
        end
        if prev then seam(tri,prev,ring) end
        prev=ring
    end
    for i=0,7 do
        local a=i*pi/4
        local function pane(width,lo,hi,z,tint)
            local function point(x,y)
                return v(V(z*sin(a)+x*cos(a),y,z*cos(a)-x*sin(a)),tint)
            end
            local l,r=point(-width,hi),point(width,hi)
            quad(tri,point(-width,lo),point(width,lo),r,l)
            tri(l,r,point(0,hi+width),true)
        end
        pane(1.79,1.83,7.89,6.73,slate)
        pane(1.19,2.56,7.63,6.79,C(255,211,131))
    end
end

-- A broad ice-blue chute curls out over its lip, separates into pale
-- ribbons and lands in a spreading, scalloped apron of spray.
local function cascade(v,tri)
    local pale,deep=C(198,239,255),C(50,117,176)
    local profile={
        -- height, advance, width, foam
        {-.4,-14,10,.3},{.35,-7,10.6,.47},{.31,-2,10.4,.94},
        {-.58,0,10.83,.85},{-3,1.6,11.35,.36},{-8,2.54,11.6,.14},
        {-18,3.93,11.72,.03},{-28,5.16,12.17,.06},{-35,7,12.4,.41},
        {-39,8.5,13.45,.71},{-38.6,11,14.14,1},{-40,14.75,15,.86},
        {-41,16,13.96,.34},
    }
    local last
    for j,q in profile do
        local row={}
        for i=-16,16 do
            local u=i/16
            local fold=.53*sin(3.4*i)+.37*sin(i*1.27)+.1*cos(i*6.35+j)
            local lift=if j>=9 then 1.12 else .34
            local z=q[2]+fold*1.57+1.29*cos(5*u+.41*j)+.77*sin(10*u+.72*j)
            local x=u*q[3]+.34*sin(j*.41+i*1.8)+.84*sin(.5*j)+.41*cos(3*u+j*.43)
            local y=q[1]+lift*fold
            local stream=sin(3.16*i+.77*j)+.46*cos(2.52*i-.83*j)
            local hue=deep:Lerp(pale,math.clamp(.59+.49*fold+.24*stream-.23*u*u,0,1))
            row[i+17]=v(V(x,y,z),hue:Lerp(snow,q[4]))
            if last and i> -16 then
                local k=i+17
                quad(tri,last[k-1],row[k-1],row[k],last[k])
            end
        end
        last=row
    end
    -- Discontinuous sheets sit forward of the dark blue chute. Their lower
    -- points break into the existing foam. No particle emitter or update loop.
    for i=-3,3 do
        local prior
        for j=1,7 do
            local t=(j-1)/6
            local x=i*3.07+.62*sin(i*2.1+j*.61)
            local y=-1.72-t*(33.4+2.7*sin(i*.74))
            local z=2.55+t*5.37+.94*sin(i*1.85+t*2.56)
            local w=.22+.63*t+.13*cos(j*1.55+i)
            local color=if j==1 or j==7 then firn else pale
            local row={v(V(x-w,y,z),deep),v(V(x,y+.4,z+.75),color),v(V(x+w,y,z),ice)}
            if prior then
                for k=1,2 do quad(tri,prior[k],row[k],row[k+1],prior[k+1]) end
            end
            prior=row
        end
    end
    -- Foam collects in the troughs at the foot. Leave open slivers of blue.
    for i=-5,5 do
        local x,z=i*2.39,10.8+1.28*sin(i*4.57)
        local r=1.83+.66*cos(3.17*i)
        local prev
        for _,p in {{-41.3,.86,ice},{-39,1,firn},{-38.17,.79,snow}} do
            local ring={}
            for k=1,7 do
                local a=k*pi*2/7
                ring[k]=v(V(x+r*p[2]*cos(a),p[1]+.38*sin(a*3+i),z+r*p[2]*sin(a)),p[3])
            end
            if prev then seam(tri,prev,ring) end
            prev=ring
        end
        local top=v(V(x,-38.5+.9*r,z),snow)
        for k=1,7 do tri(prev[k],top,prev[k%7+1],true) end
    end
end

return function(env,base)
    if not env.mesh("Summit horn",summit) or not env.mesh("Snow viaduct",viaduct)
        or not env.mesh("Signal keep",keep) or not env.mesh("Cascade veil",cascade) then return false end

    local function at(x,y,north,yaw)
        return base*F(x,y,-north)*R(0,yaw or 0,0)
    end
    local function place(key,cf,scale,tint,material)
        -- Long shadows from the skyline would sweep over the exhibit rows.
        env.put(key,cf,scale,tint,material,false)
    end
    -- Broken skyline, with the highest saddle behind the crest. Each ridge
    -- overlaps the next in depth as well as in the central arrival view.
    for _,p in {
        {-234,196,314,167,77,-.23},{-132,222,317,121,67,.26},
        {-66,244,286,133,54,-.11},{34,266,293,148,65,.15},
        {124,211,282,109,59,-.26},{201,241,332,146,73,.16},
        {-105,184,247,96,43,-.15},{11,210,243,126,46,.28},
        {-144,196,272,77,33,.55},{-39,194,223,66,38,.49},
        {36,172,217,85,31,.69},{135,185,243,91,57,.27},
    } do
        place("Summit horn",at(p[1],0,p[3],p[6]),V(p[4],p[2],p[5])*.01,
            if p[3]<260 then C(182,198,226) elseif p[1]<0 then C(255,244,232) else C(231,243,255),Enum.Material.Rock)
    end

    -- Crown elevation, not pivot height, drives the placement of the rocky
    -- terraces. The upper shelves sit on lower bedrock to keep caps thin.
    local function shelf(x,top,n,w,d,bottom,yaw,glacier)
        local scale=V(w,(top-bottom)/1.118,d)
        place(if glacier then "Icefall" else "Rock shelf",at(x,bottom,n,yaw),scale,if n>185 then C(205,221,248) elseif x<0 then C(246,239,237) else C(216,227,255))
    end
    for _,p in {
        {-204,106,218,118,57,-4,.08},{-139,139,193,56,51,0,-.18},
        {-73,85,203,103,54,0,.12},{-18,115,204,54,53,2,-.21},
        {25,103,220,69,56,-5,.17},{69,124,218,76,56,0,-.11},
        {136,139,226,92,74,0,.04},{204,154,215,93,60,-6,-.21},
        {-179,74,169,94,32,-3,-.1},{-101,99,172,64,39,-2,.16},
        {-52,80,182,49,38,32,-.13},{-3,79,178,64,39,0,.08},
        {34,97,182,40,42,21,.22},{68,137,195,49,29,85,0,true},
        {48,133,191,21,34,72,.16},{86,142,193,25,35,68,-.09},
        {122,109,180,58,43,-3,.14},{177,117,178,74,41,-7,-.21},
        {65,97,175,40,23,43,.03,true},{47,94,172,21,32,35,-.12},
        {85,108,177,24,29,26,.17},{65,58,155,36,23,0,.03,true},
        {-191,46,157,90,29,0,-.06},{-126,55,155,74,26,0,.04},
        {-76,68,155,49,28,0,.07},{-37,52,152,47,23,0,-.09},
        {0,35,153,46,25,-3,-.08},{34,54,155,35,28,0,.08},
        {53,61,153,17,21,0,.08},{83,76,154,21,26,-1,-.1},
        {111,65,155,48,26,0,.11},{161,59,156,67,25,0,-.1},
        {209,48,154,60,23,0,.03},
    } do
        shelf(table.unpack(p))
    end
    -- The open court runs to north 115. Only a feathered dusting lies on its paving.
    -- The broken shelves start beyond the walk limit and run back into the cascade.
    for _,p in {
        {-9,83,6.56,.065,7.26,-.14},{17,87,6.3,.073,7.9,.05},
        {-18,105,5.77,.086,7.38,.16},{19,111,5.93,.097,7.17,-.11},
        {-3,119,6.18,.11,4.8,.07},
    } do
        place("Cornice",at(p[1],-.022,p[2],p[6]),V(p[3],p[4],p[5]),firn,Enum.Material.Snow)
    end
    shelf(-32,6.2,132,39,17,-1,.075)
    shelf(-6,3.8,128,31,13,-.6,-.048)
    shelf(21,7.6,132,32,17,-1,.116)
    shelf(49,5.4,133,31,16,-1,-.095,true)
    shelf(8,15.6,143,37,15,-1,-.14)
    shelf(54,17.8,144,29,16,-1,.062,true)
    -- Foundation under the lip of the plaza, hidden by the near rock faces.
    env.part("Valley floor",at(0,-2,165),448,3.92,55,slate,Enum.Material.Rock,nil,false)

    local left=at(-80,122,189,.16)*R(0,0,-.09)
    local right=at(132,163,223,.19)
    local unit=V(1,1,1)
    for i=-1,1 do place("Snow viaduct",left*F(i*32,0,0),unit,C(255,242,220),Enum.Material.Limestone) end
    for i=-3,3,2 do place("Snow viaduct",right*F(i*16,0,0),unit,C(205,221,244),Enum.Material.Limestone) end
    for i=-1,1 do
        local tower=right*F(i*64,0,0)
        local scale=if i==0 then 1.16 else 1
        place("Signal keep",tower,V(scale,scale,scale))
        for j=-1,1 do
            local f=tower*R(0,j*pi/4,0)*F(0,5.1*scale,6.89*scale)
            env.part("Watch fire",f,1.54*scale,4.66*scale,.15,C(255,204,134),Enum.Material.Neon,nil,false)
        end
    end
    place("Cascade veil",at(66,136,178,-.03),V(1.03,1,1),nil,Enum.Material.Ice)
    place("Cascade veil",at(64,96,158,.08),V(1.13,1,1),nil,Enum.Material.Ice)

    -- Roots sit within each crown. Keep the negative space between the
    -- arches and over the central gate free of isolated treetops.
    local trees={"Blue spruce","Wind pine","Layered fir","Rime fir"}
    for i,p in {
        {-151,137,192,19},{-138,136,188,29},{-129,132,187,20},
        {-105,95,167,21},{-58,-.3,132,58},{-46,-.3,133,41},
        {-86,66,154,21},{-77,74,153,25},{-67,62,151,15},
        {-49,78,178,14},{-41,50,151,24},{-34,50,152,14},
        {31,95,180,17},{40,126,181,13},{36,52,154,19},
        {49,131,188,19},{46,127,171,14},{50,59,151,17},
        {82,73,152,27},{88,73,155,17},{88,130,176,15},
        {96,130,181,21},{115,126,178,19},{129,105,179,13},
        {48,-.3,132,45},{59,-.3,133,57},{173,114,177,29},
        {-38,-.3,132,65},{-48,-.3,134,53},
        {39,-.3,133,57},{53,-.3,132,52},
        {-57,58,152,28},{-31,50,154,17},{43,53,153,26},{56,60,153,19},
    } do
        local index=i%4+1
        local h=p[4]/(if index==1 then 14.2 elseif index==2 then 11.4 else 12.5)
        -- Four trees root on the north lip of the paving, outside the walk limit.
        local w=if p[3]<140 then h*.53 else h*(.81+.09*cos(i*2.27))
        place(trees[index],at(p[1],p[2],p[3],i*2.39),V(w,h,w),if p[3]<155 then C(242,248,251) else C(189,211,236))
    end
    return true
end
