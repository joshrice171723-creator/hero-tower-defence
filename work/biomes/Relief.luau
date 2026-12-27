<string name="Name">Relief</string>
          <string name="Source"><![CDATA[local Facade=require(script.Parent:WaitForChild("Facade"))
-- Whitepine static meshes. The relief is visual only. All measurements are studs.
local Art=require(script.Parent:WaitForChild("WinterArt"))
local contours=require(script.Parent:WaitForChild("RoseContours"))
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local R={}
local rose
local white=C(255,255,255)
local shadow=C(38,30,45)
local granite=C(114,106,117)
local facet=C(170,157,146)
local sun={C(100,51,29),C(216,133,46),C(255,218,127),C(37,57,89)}
local moon={C(53,42,100),C(115,162,226),C(205,244,255),C(57,41,90)}

-- Each bevel follows a stone traced from the supplied RoseColor texture.
-- The inset gravel bed retains its original snow, fissures and dark joints.
local function cobbles(_,vertex,face)
    local function pt(x,z,y,c)
        return vertex(V(20*x/512,y,20*z/512),c,nil,Vector2.new(x/512,z/512))
    end
    local joint=C(212,213,230)
    local a,b=pt(0,0,0,joint),pt(0,512,0,joint)
    local c,d=pt(512,512,0,joint),pt(512,0,0,joint)
    face(a,b,c,true)
    face(a,c,d,true)
    for _,row in contours do
        local x,z,h,tilt,shade=row[1],row[2],row[3]/1000,row[4],row[5]
        local tint=if shade==0 then C(240,244,255) elseif shade==1 then C(255,247,234) else white
        local center=pt(x,z,h,tint)
        local toe,crown={},{}
        for i=6,#row,2 do
            local u,w=row[i],row[i+1]
            local dx,dz=u-x,w-z
            local light=math.clamp(.5-(dx+.65*dz)/75,0,1)
            local edge=math.clamp(h-.014+tilt*dx*.0001+dz*.00039,.065,.193)
            table.insert(toe,pt(u,w,.002,C(118,121,143):Lerp(C(210,198,187),light)))
            local wear=.807+.054*sin(u*1.09+w*.824)
            table.insert(crown,pt(x+wear*dx,z+wear*dz,edge,tint:Lerp(C(158,160,180),.26*(1-light))))
        end
        for i,t in crown do
            local j=i%#toe+1
            face(center,t,crown[j],true)
            face(t,toe[i],toe[j],true)
            face(t,toe[j],crown[j],true)
        end
    end
end

-- Lathe a segment, from the inner edge outwards. Independent blocks
-- catch directional light on alternately pitched chamfers.
local function lathe(v,face,profile,start,arc,n)
    local prev
    for i=0,n do
        local a=start+arc*i/n
        local row={}
        for j,q in profile do
            row[j]=v(V(q[1]*cos(a),q[2],q[1]*sin(a)),q[3])
            if i>0 and j>1 then
                face(prev[j-1],row[j-1],row[j],true)
                face(prev[j-1],row[j],prev[j],true)
            end
        end
        prev=row
    end
end

-- Angular cut cabochons with a bright facet and a recessed opposing face.
local function jewel(v,face,a,r,w,l,y,h,metal)
    local f=A(0,-a,0)*F(r,y,0)
    local m=v(f*V(0,h,0),metal[3])
    local points={
        v(f*V(-w,0,0),metal[1]),v(f*V(0,0,l),metal[2]),
        v(f*V(w,0,0),metal[1]),v(f*V(0,0,-l),metal[3])
    }
    for i,p in points do face(m,p,points[i%4+1],true) end
end

-- Two hand-cut ashlar courses bound by a recessed ribbon. One eighth of
-- the plinth serves both original compass radii and all eight directions.
local function vault(metal)
    return function(_,v,face)
        local dark,gold,glint,enamel=unpack(metal)
        local arc=pi/4
        lathe(v,face,{
            {35.96,.056,shadow},{36.32,.257,granite},{36.57,.316,facet},
            {36.85,.313,glint},{37.07,.253,dark},{37.28,.245,enamel},
            {39.72,.245,enamel},{39.89,.254,dark},{40.08,.329,glint},
            {40.34,.32,gold},{40.62,.262,granite},{41.05,.055,shadow}
        },0,arc,12)
        for i=0,3 do
            local a=i*arc/4
            local shade=if i%2==0 then granite else facet
            lathe(v,face,{
                {37.17,.249,shadow},{37.43,.314,shade},{37.57,.327,facet},
                {37.79,.283,dark},{37.92,.277,enamel},{39.01,.277,enamel},
                {39.19,.302,gold},{39.43,.342,shade},{39.72,.251,shadow}
            },a+.0026,arc/4-.0052,3)
            local mid=a+arc/8
            jewel(v,face,mid,38.47,.74,1.35,.31,.094,metal)
            for _,sign in {-1,1} do
                jewel(v,face,mid+sign*.060,38.47,.31,.56,.282,.067,metal)
            end
        end
        jewel(v,face,arc*.5,38.45,2.13,1.23,.347,.067,metal)
    end
end

-- A dark, recessed bowl and eight individual stone voussoirs. One shared
-- socket serves the hero stands, the teleports and both factions.
local function pedestal(_,v,face)
    local steel={C(80,63,55),C(186,151,102),C(243,219,165)}
    local deep=C(43,56,77)
    local center=v(V(0,.306,0),C(75,93,114))
    local prev
    for i=0,48 do
        local a=i*pi/24
        local p=v(V(2.51*cos(a),.32,2.51*sin(a)),deep)
        if prev then face(center,p,prev,true) end
        prev=p
    end
    lathe(v,face,{
        {2.51,.32,deep},{2.61,.407,steel[3]},{2.69,.414,steel[2]},
        {2.77,.342,shadow},{3.33,.342,deep},{3.43,.446,steel[3]},
        {3.56,.448,steel[2]},{3.66,.341,deep},{3.91,.294,granite},{4,.038,shadow}
    },0,2*pi,48)
    for i=0,7 do
        local a=i*pi/4
        local cut=if i%2==0 then C(143,159,171) else C(118,132,154)
        lathe(v,face,{
            {3.55,.417,deep},{3.64,.486,cut},{3.81,.486,cut},
            {3.94,.382,granite},{3.985,.132,shadow}
        },a+.017,pi/4-.034,6)
        jewel(v,face,a,3.205,if i%2==0 then .52 else .34,.24,.461,.133,steel)
    end
end

-- One continuous bevel for the pad inlay and the controlled actor.
-- Darker shoulders soften the two boundaries around the bright centre.
local function rim(_,v,face)
    local shade=C(108,132,158)
    local glint=C(238,248,251)
    lathe(v,face,{{2.888,.372,shade},{2.99,.405,glint},
        {3.164,.405,glint},{3.264,.372,shade}},0,2*pi,48)
end

function R.halo(m,frame,r,color)
    local scale=r/3.077
    local edge=Art.put(m,"Sigil rim",frame*F(0,-.54,0),V(scale,1,scale),color)
    if not edge then return nil end
    edge.Name="Player inlay"
    edge.Material=Enum.Material.Neon
    edge.CastShadow=false
    return edge
end

local function seal(_,v,face)
    local stone=C(165,180,203)
    for _,sign in {-1,1} do
        local f=A(0,sign*pi/4,0)
        local y=.364+sign*.014
        for _,side in {-1,1} do
            local p=v(f*V(-2.12,y,.30*side),stone)
            local q=v(f*V(2.12,y,.30*side),stone)
            local r=v(f*V(2.12,y+.048,0),white)
            local s=v(f*V(-2.12,y+.048,0),white)
            if side==1 then face(p,q,r,true) face(p,r,s,true)
            else face(p,r,q,true) face(p,s,r,true) end
        end
    end
end

local function glyph(key)
    return function(_,v,face)
        local pale=C(255,246,227)
        local edge=C(170,164,170)
        local function star(x,z,y,r,n)
            local m=v(V(x,y+.04,z),white)
            local last
            for i=0,n*2 do
                local a=i*pi/n
                local d=if i%2==0 then r else r*.39
                local p=v(V(x+d*cos(a),y,z+d*sin(a)),pale)
                if last then face(m,p,last,true) end
                last=p
            end
        end
        if key=="Sun" then
            lathe(v,face,{{.50,.368,pale},{.93,.381,white}},0,2*pi,24)
            for i=0,7 do
                jewel(v,face,i*pi/4,1.56,.61,.352,.362,.054,{edge,white,white})
            end
        elseif key=="Moon" then
            local prevA,prevB
            for i=0,16 do
                local a=pi*(.336+1.328*i/16)
                local x,z=1.97*cos(a),1.97*sin(a)
                local p=v(V(x,.383,z),white)
                local q=if i==0 or i==16 then p else v(V(x+1.20*sin(i*pi/16),.366,z*.94),pale)
                if prevA then
                    if i>1 then face(prevA,prevB,p,true) end
                    if i<16 then face(p,prevB,q,true) end
                end
                prevA,prevB=p,q
            end
            star(1.10,0,.367,.87,4)
        else
            lathe(v,face,{{1.28,.36,pale},{2.14,.394,white}},0,2*pi,4)
            star(0,0,.373,.83,4)
        end
    end
end

-- Six original pads straddle the outer band. Keep the feet embedded,
-- but lift the carved faces above the highest (.431) relief ornament.
local function socket(key,draw)
    Art.relief(key,function(loft,v,face)
        draw(loft,function(p,c)
            return v(if p.Y>.08 then p+V(0,.15,0) else p,c)
        end,face)
    end)
end

-- A single low-detail ashlar plinth, shared by every tower and team.
-- Its unit box is clipped at the corners. No collision or query geometry.
local function plinth(_,v,face)
    local charcoal=C(36,47,68)
    local shale=C(75,90,113)
    local stone=C(124,137,156)
    local chalk=C(195,207,212)
    local bronze=C(171,108,47)
    local lip=C(250,204,125)
    local outline={{1,.68},{.68,1},{-.68,1},{-1,.68},{-1,-.68},{-.68,-1},{.68,-1},{1,-.68}}
    local bottom,prev
    -- Trace the cross-section from the buried footing to the gilt cap.
    for _,course in {
        {.5,0,charcoal},{.5,.14,shale},{.465,.26,stone},{.425,.27,charcoal},
        {.425,.32,shale},{.417,.436,stone},{.407,.449,charcoal},{.416,.465,shale},
        {.411,.60,stone},{.414,.64,charcoal},
        {.45,.68,bronze},{.456,.75,lip},{.48,.76,shale},
        {.48,.91,stone},{.45,1,chalk}
    } do
        local row={}
        for i,q in outline do
            row[i]=v(V(q[1]*course[1],course[2],q[2]*course[1]),course[3])
        end
        if not bottom then bottom=row end
        if prev then
            for i=1,8 do
                local j=i%8+1
                face(prev[i],row[i],row[j],true)
                face(prev[i],row[j],prev[j],true)
            end
        end
        prev=row
    end
    for i=2,7 do
        face(prev[1],prev[i+1],prev[i],true)
        face(bottom[1],bottom[i],bottom[i+1],true)
    end
    -- Inset timber struts and brass straps break the tall upper ranks into bays.
    for i=0,3 do
        local f=A(0,i*pi/2,0)
        for _,side in {-1,1} do
            local prev
            for _,q in {{.176,.457,.235,bronze},{.25,.47,.239,lip},{.303,.448,.242,C(103,62,43)},
                {.59,.446,.214,C(148,87,49)},{.642,.46,.215,bronze},{.699,.46,.215,lip},{.777,.437,.217,shale}} do
                local row={}
                for j,x in {-.047,-.031,.031,.047} do
                    local edge=j==1 or j==4
                    row[j]=v(f*V(q[3]*side+x,q[1],q[2]-(if edge then .043 else 0)),if edge then charcoal else q[4])
                end
                if prev then
                    for j=1,3 do
                        face(prev[j],prev[j+1],row[j],true)
                        face(row[j],prev[j+1],row[j+1],true)
                    end
                end
                prev=row
            end
        end
    end
    -- Four chamfered corner ribs. A second bevel faces the light.
    for side=0,3 do
        local frame=A(0,side*pi/2+pi/4,0)
        local last
        for _,level in {{.11,.595,.097,shale},{.28,.57,.087,stone},{.65,.539,.076,shale},{.84,.576,.089,bronze},{.949,.582,.092,lip},{1.015,.52,.069,chalk}} do
            local y,z,w,t=unpack(level)
            local row={}
            for i,a in {{-w,z-.065},{-w*.69,z},{w*.69,z},{w,z-.065}} do
                row[i]=v(frame*V(a[1],y,a[2]),t)
            end
            if last then
                for j=1,3 do
                    face(last[j],last[j+1],row[j],true)
                    face(row[j],last[j+1],row[j+1],true)
                end
            end
            last=row
        end
    end
end

-- A single reusable cut jewel. Each plane carries its own cool-to-warm value.
local function prism(_,v,face)
    local function cut(i,upper,tint)
        local a=pi*i/3+.19
        local r=if upper then .494 else .386
        return v(V(r*cos(a),if upper then .121 else -.186,r*sin(a)),tint)
    end
    local cuts={C(100,154,228),C(211,246,255),C(63,120,204),C(164,232,252),C(92,165,244),C(165,224,244)}
    for i,tint in cuts do
        local light=tint:Lerp(white,.295)
        local dark=tint:Lerp(C(34,55,139),.54)
        local a,b=cut(i,true,light),cut(i+1,true,tint)
        local c,d=cut(i,false,dark),cut(i+1,false,tint)
        local tip=v(V(0,.599,0),light)
        local toe=v(V(0,-.46,0),C(42,83,161))
        face(tip,b,a,true)
        face(c,a,b,true)
        face(c,b,d,true)
        face(toe,c,d,true)
    end
end

function R.prism(m,f,size,color)
    if not Art.has("Winter shard") then return end
    local p=Art.put(m,"Winter shard",f,size,color)
    p.Name="Crown shard"
    p.Material=Enum.Material.Neon
    p.CastShadow=false
    return p
end

local function wayStar(_,v,face)
    local blue=C(60,151,255)
    local edge=C(170,245,255)
    for i=0,7 do
        local angle=pi*i/4
        lathe(v,face,{{1.914,.614,blue},{2.035,.637,edge},{2.17,.608,blue}},angle+.071,pi/4-.142,5)
        jewel(v,face,angle+pi/8,1.055,if i%2==0 then .906 else .657,.222,.593,.07,{blue,edge,white})
        jewel(v,face,angle,1.751,.149,.107,.61,.039,{edge,white,blue})
    end
    lathe(v,face,{{.405,.619,edge},{.542,.638,white},{.637,.609,blue}},0,pi*2,16)
end

function R.pylon(m,f,finish)
    if not Art.has("Winter footing") then return false end
    local p=Art.put(m,"Winter footing",f,V(1.32,1.29,1.32),finish)
    p.Name="Transit pillar"
    if Art.has("Powder bank") then
        local snow=Art.put(m,"Powder bank",f*F(0,1.246,0),V(1.057,.402,1.91))
        snow.Name="Pillar snow"
    end
    return true
end

function R.foot(m,width,depth,height)
    if Art.has("Winter footing") then
        return Art.put(m,"Winter footing",F(),V(width,height,depth))
    end
end

-- A shallow trough with a rough, raised edge. End rows are identical so
-- copies tile along the two original secondary routes without exposed seams.
local function trail(_,v,face)
    local prev
    for i=0,16 do
        local a=2*pi*(i%16)/16
        local row={}
        for j=-4,4 do
            local side=j/4
            local drift=.44*sin(2*a)+.19*cos(5*a)
            local bank=math.abs(side)
            local w=3.42+.47*cos(3*a+side)+.167*sin(5*a+2*side)
            local z=w*side+drift*(1-bank)
            local edge=bank==1
            local y=if edge then .005 else .064+.081*bank^3+.013*sin(a*4+j*.87)
            local color=if edge then C(213,231,244) elseif bank>=.75 then C(228,242,251)
                else C(174,191,207):Lerp(C(210,223,235),.46+.21*cos(j*3+a*2)+.13*sin(5*a))
            local k=j+5
            row[k]=v(V(i*2.25-18,y,z),color)
            if prev and k>1 then
                face(prev[k-1],prev[k],row[k],true)
                face(prev[k-1],row[k],row[k-1],true)
            end
        end
        prev=row
    end
end

function R.trail(root,f,length,width,sun)
    if not Art.has("Settled snow") then return false end
    local n=math.max(1,math.round(length/36))
    local dx=length/n
    for i=1,n do
        local tint=if sun==nil then nil elseif sun then Color3.fromRGB(255,243,225) else Color3.fromRGB(211,215,255)
        local p=Art.put(root,"Settled snow",f*F((i-.5)*dx-length*.5,0,0),V(dx/36,1,width/7.6),tint)
        p.CastShadow=false
    end
    return true
end

-- Five static reliefs shared by both banks. Vertex color carries the value
-- separation under branch skirts, rock shelves and snow lips at lower quality.
local powder=C(248,251,255)
local blueIce=C(157,185,214)
local cleft=C(46,51,66)
local function shell(v,face,f,n,phase,steps,sample)
    local last
    for j=1,steps do
        local ring={}
        for i=1,n do
            local a=phase+2*pi*i/n
            local point,tint=sample(j,a,i)
            ring[i]=v(f*point,tint)
        end
        if last then
            for i=1,n do
                local k=i%n+1
                face(last[i],ring[i],ring[k],true)
                face(last[i],ring[k],last[k],true)
            end
        end
        last=ring
    end
    return last
end

local function lid(v,face,row,p,tint)
    local id=v(p,tint)
    for i=1,#row do face(id,row[i%#row+1],row[i],true) end
end

-- Uneven bedding planes. The toe and bevel share the same fractured outline.
-- Powder projects past the darker cut face and slumps on the lee side.
local function boulder(v,face,f,rx,h,rz,seed,capped)
    local profile=if capped then {
        {1,-.09,cleft},{1.03,.27,C(75,78,92)},{.91,.39,C(95,94,101)},
        {.87,.43,C(77,79,91)},{.78,.68,C(134,133,134)},
        {.71,.719,C(90,99,113)},{.83,.747,blueIce},{.876,.861,C(206,223,239)},
        {.77,.994,C(234,244,251)},{.59,1.061,powder}
    } else {{1,-.07,cleft},{.87,.57,C(113,108,109)},{.58,.86,C(172,156,137)}}
    local row=shell(v,face,f,if capped then 8 else 5,seed,#profile,function(j,a)
        local k=profile[j]
        local r=k[1]*(1+.11*sin(3*a-seed)+.085*cos(4*a+2.4*seed))
        local dy=sin(2*a+seed)*.049+.091*cos(a-seed)
        if j==6 or j==7 then dy-=.154*math.max(0,cos(3*a+seed))
        elseif j==8 then dy-=.068*math.max(0,cos(3*a+seed)) end
        local y=k[2]+(if j==1 then 0 else dy)
        local x=r*cos(a)+.24*y
        local c=if j>6 then k[3] else k[3]:Lerp(cleft,.16+.15*cos(a*3+seed))
        return V(rx*x,h*y,rz*r*sin(a)),c
    end)
    lid(v,face,row,f*V(.19*rx,h*(if capped then 1.156 else .96),0),if capped then powder else C(143,128,110))
end

local function talus(_,v,face)
    boulder(v,face,F(-.76,0,-.29),3.06,3.43,2.6,.38,true)
    boulder(v,face,F(2.13,0,.31),2.33,2.26,2.16,2.23,true)
    boulder(v,face,F(-1.71,0,1.92),1.8,1.47,1.45,4.5,true)
    boulder(v,face,F(-.27,-.09,-2.14),2.66,1.69,1.73,1.62,true)
    boulder(v,face,F(1.24,0,2.18),1.42,.94,1.17,4.09,false)
    for i=1,9 do
        local a=i*2.39
        local r=.44+.42*(1+cos(i*1.45))
        boulder(v,face,F(4.25*cos(a),.02,3.07*sin(a)),r,.63*r,.89*r,a,false)
    end
end

-- Needle fans have separate bark-side shadows, cut tips, and a layer of
-- snow. Their unequal lengths expose patches of green when seen from above.
local function fir(_,v,face)
    shell(v,face,F(0,0,0),7,0,2,function(j,a)
        local r=if j==1 then .58 else .33
        return V(r*cos(a),(j-1)*5-.08,r*sin(a)),if j==1 then C(85,56,45) else C(50,41,40)
    end)
    local shade=C(14,54,48)
    local green=C(26,88,66)
    local tips=C(50,129,88)
    local skirt=C(126,163,188)
    for j,q in {{1.4,3.74,4.96,8},{3.81,3.21,4.71,7},{5.92,2.51,4.45,6},{7.97,1.74,4.05,5}} do
        local h,L=q[3],q[2]
        local apex=v(V(.1,q[1]+h*.99,-.14),powder)
        local center=v(V(0,q[1]+h*.13,0),shade)
        local last
        for i=0,q[4]*3 do
            local index=i%(q[4]*3)
            local b=math.floor(index/3)
            local wing=index%3
            local a=2*pi*index/(q[4]*3)+.63*j
            local dx,dz=math.cos(a),math.sin(a)
            local flick=math.sin(4.6*b+1.23*j)
            local cut=if wing==0 then .68 elseif wing==1 then 1.02 else .921
            local r=L*cut*(.944+.11*flick)
            local tip=.051*flick+.051*dz+(if wing==1 then 0 elseif wing==2 then .057 else .18)
            local lip=.24+.097*math.sin(a*3-j)+.096*cos(b*7.47-1.54*j)
            local function point(d,y,c)
                return v(V(dx*r*d,q[1]+h*y,dz*r*d),c)
            end
            local ridge=if wing==0 then shade else tips
            local row={
                point(.95,tip-.067,shade),point(1,tip+.006,green),
                point(.98-.54*lip,tip+lip,ridge),point(1.021-.54*lip,tip+lip+.021,skirt),
                point(.944-.54*lip,tip+lip+.113,powder),point(.36,tip*.52+.676,powder),
            }
            if last then
                face(center,last[1],row[1],true)
                for k=2,#row do
                    face(last[k-1],last[k],row[k],true)
                    face(last[k-1],row[k],row[k-1],true)
                end
                face(apex,row[#row],last[#row],true)
            end
            last=row
        end
    end
end



-- Shallow lobes overlap and taper below the snow surface. Reuse the same
-- wind-sculpted edge at different widths by the wall, curb and forest floor.
local function windrow(_,v,face)
    local profile={{1.04,-.046,C(209,226,243)},{.926,.135,C(221,234,247)},
        {.81,.38,C(224,236,249)},{.62,.64,C(233,243,250)},{.37,.85,C(241,248,252)}}
    for i,q in {{0,0,6.8,2.82,1.13},{-2.46,1.33,3.13,2.23,.76},{3.38,-1.3,3.56,1.88,.72}} do
        local f=F(q[1],0,q[2])
        local row=shell(v,face,f,if i==1 then 18 else 13,i*.89,#profile,function(k,a)
            local b=profile[k]
            local r=b[1]*(1+.119*sin(3*a-i)+.082*cos(5*a))
            return V(q[3]*r*cos(a),q[5]*(b[2]+.055*cos(3*a+i)),q[4]*r*sin(a)),b[3]
        end)
        lid(v,face,row,f*V(.17,q[5]*.93,.31),powder)
    end
end

-- Dried sedge, exposed ochre scree and winter berries. One draw per clump.
local function sedge(_,v,face)
    for i=1,12 do
        local a=i*2.39
        local r=.23+.27*(1+sin(i*1.6))
        boulder(v,face,F((.3+i*.214)*cos(a),.06,1.35*sin(a)),r*1.33,.49*r,r,a,false)
    end
    for j,q in {{-1.6,.17,1.76},{-.46,-.74,1.2},{1.46,-.5,.88},{1.41,.62,1.53}} do
        for i=1,8 do
            local a=i*2.39+j
            local x,z=q[1]+cos(a)*.58,q[2]+sin(a)*.41
            local h=q[3]*(.954+.296*cos(i*2.17))
            local root=C(141,80,20)
            local tip=if j==2 then C(73,122,67) else C(255,193,61)
            local dx,dz=.171*sin(a),.171*cos(a)
            local u=v(V(x+dx,.04,z-dz),root)
            local w=v(V(x-dx,.04,z+dz),root)
            local t=v(V(x+.955*cos(a),h,z+.955*sin(a)),tip)
            face(u,t,w,true)
            face(w,t,u,true)
        end
    end
    for i=1,9 do
        local a=i*2.39
        local f=F(-.42+.75*sin(a),.82+.21*cos(3*a),-.74+.51*cos(a))
        local r=.211+.057*sin(i)
        local row=shell(v,face,f,5,a,2,function(k,b)
            local s=if k==1 then .52*r else r
            return V(s*cos(b),if k==1 then -r else .02,s*sin(b)),if k==1 then C(123,25,36) else C(226,49,35)
        end)
        lid(v,face,row,f*V(0,r,0),C(255,122,58))
    end
end

-- The two road rectangles meet on their centerlines. The raised radial
-- paving under the existing faction stamp also closes the missing quadrant.
local function turn(_,v,face)
    for j,q in {{.02,2.54,8},{2.6,5.39,14},{5.45,8.43,22},{8.49,9.53,25}} do
        for i=1,q[3] do
            local angle=2*pi/q[3]
            local light=.48+.32*cos(i*9.67+j)
            local tint=C(111,99,103):Lerp(C(185,164,139),light)
            local edge=tint:Lerp(powder,.32)
            local h=.326+.012*cos(i*4.12+j)
            local a,b=q[1],q[2]
            lathe(v,face,{{a,.209,cleft},{a,h-.048,tint},{a+.092,h,edge},
                {b-.096,h,tint},{b,h-.046,granite},{b,.193,cleft}},
                i*angle+j*.73,angle-.068/b,if j<3 then 3 else 2)
        end
    end
end


function R.init()
    socket("Crown socket",pedestal)
    socket("Sigil rim",rim)
    socket("Claim seal",seal)
    for _,key in {"Sun","Moon","Chance"} do socket(key.." sigil",glyph(key)) end
    Art.relief("Sun vault",vault(sun))
    Art.relief("Moon vault",vault(moon))
    Art.relief("Rose relief",cobbles)
    Art.relief("Settled snow",trail)
    if Art.has("Rose relief") then
        Art.relief("Winter footing",plinth,true)
        Art.relief("Winter shard",prism,true)
        Art.relief("Winter star",wayStar)
    end
    Art.relief("Turn setts",turn)
    Art.relief("Scree",talus)
    Art.relief("Cornice",windrow)
    Art.relief("Rime fir",fir)
    Art.relief("Bracken",sedge)
    Facade.init()
end

-- All scale changes below affect visible meshes only. The gameplay anchor is unchanged.
local standSize=V(.885,1,.885)
function R.pad(m,p,color)
    local sigil=if not p.code then "Chance sigil" elseif p.t==1 then "Sun sigil" else "Moon sigil"
    if not (Art.has("Crown socket") and Art.has(sigil) and Art.has("Sigil rim") and Art.has("Claim seal")) then return end
    local finish=if p.t==1 then C(255,234,199) else C(196,220,255)
    Art.put(m,"Crown socket",F(),standSize,finish)
    local mark=Art.put(m,sigil,F(),standSize,color)
    mark.Name="Pad rune"
    mark.Material=Enum.Material.Neon
    mark.CastShadow=false
    local edge=Art.put(m,"Sigil rim",F(),standSize,color)
    edge.Material=Enum.Material.Neon
    edge.CastShadow=false
    return {edge}
end

-- Label owners can bind to the existing root at the unchanged selection center.
function R.anchor(entry)
    return entry.m.PrimaryPart,V(0,.54,0),4
end

function R.state(entry,taken,focused)
    local edge=entry.ring[1]
    if not edge or edge.Name~="Sigil rim" then return end
    local m=entry.m
    local mark=m:FindFirstChild("Pad rune")
    local cross=m:FindFirstChild("Claim seal")
    edge.Color=if taken then C(100,111,131) elseif focused then C(35,255,241) else entry.color
    edge.Material=if taken then Enum.Material.Slate else Enum.Material.Neon
    edge.Transparency=0
    mark.Transparency=if taken then 1 else 0
    if taken and not cross then
        cross=Art.put(m,"Claim seal",m:GetPivot(),standSize,C(161,184,206))
        cross.Material=Enum.Material.Slate
    elseif not taken and cross then
        cross:Destroy()
    end
end

-- Transit portals reuse the same cast stone surround, with a cut ice lens.
-- The recessed center and the trim are separate so pulses can stay local.
function R.transit(m,hue)
    if not (Art.has("Crown socket") and Art.has("Sigil rim") and Art.has("Chance sigil")) then return false end
    local size=V(.975,1,.975)
    local well=Art.put(m,"Crown socket",F(),size)
    well.Name="Transit socket"
    local band=Art.put(m,"Sigil rim",F(),size,hue)
    local edge=Art.put(m,"Sigil rim",F(0,.027,0),V(.911,1,.911),hue:Lerp(C(210,244,255),.28))
    edge.Name="Transit inner bevel"
    edge.Material=Enum.Material.Neon
    edge.CastShadow=false
    band.Name="Transit inlay"
    band.Material=Enum.Material.Neon
    band.CastShadow=false
    local lens
    if Art.has("Winter star") then
        lens=Art.put(m,"Winter star",A(0,pi/8,0),V(1,1,1),C(143,229,255))
    else
        lens=Art.put(m,"Chance sigil",F(0,.102,0),V(.95,1,.95),C(121,214,255))
    end
    lens.Name="Transit lens"
    lens.Material=Enum.Material.Neon
    lens.CastShadow=false
    Facade.portal(m,hue)
    return true
end

-- An open band lets the paving run through each junction. No solid painted disc.
function R.compass(root,f,r,day)
    local key=if day then "Sun vault" else "Moon vault"
    local mark=if day==nil then "Chance sigil" elseif day then "Sun sigil" else "Moon sigil"
    if not (Art.has(key) and Art.has(mark) and Art.has("Chance sigil")) then return false end
    for i=0,7 do
        local ring=Art.put(root,key,f*A(0,i*pi/4,0),V(r/41,.79,r/41),C(211,221,233))
        ring.CastShadow=false
    end
    -- Faction arms or neutral diamond. Reuse the raised sigil dies
    -- with metal finishes so the only luminous destinations are teleports.
    local trim=if day then C(207,169,105) else C(140,184,206)
    local stamp=Art.put(root,mark,f*F(0,-.392,0),V(.324*r,1,.324*r),trim)
    stamp.Material=Enum.Material.Metal
    stamp.CastShadow=false
    if day then
        local core=Art.put(root,"Chance sigil",f*F(0,-.335,0),V(.114*r,1,.114*r),C(131,150,170))
        core.Material=Enum.Material.Metal
        core.CastShadow=false
    end
    return true
end

function R.rings(root,x,z,day)
    local key=if day then "Sun vault" else "Moon vault"
    if not Art.has(key) then return false end
    -- Set back the brass beneath the pads. The inner compass has four open
    -- approaches and the uninterrupted outer course stays clear of the stands.
    for i=0,7 do
        local f=F(x,.098,z)*A(0,i*pi/4,0)
        Art.put(root,key,f,V(.862,.63,.862),C(183,198,213))
        if i%2==0 then
            Art.put(root,key,f*A(0,-pi/8,0),V(.423,.57,.423),C(152,173,199))
        end
    end
    return true
end

local function slab(root,frame,dx,dz,rise)
    if not rose or not Art.has("Rose relief") then return false end
    local p=Art.put(root,"Rose relief",frame,V(dx/20,rise,dz/20))
    p.CastShadow=false
    p.TextureContent=rose
    return true
end

function R.lane(root,frame,length)
    local road=root:FindFirstChild("RoseLane")
    if not road then return end
    rose=road.TextureContent
    local dx=length/22
    for i=0,21 do
        slab(root,frame*F((i-11)*dx,.053,-9),dx,18,.64)
    end
end

function R.quadrant(root,frame,dx,dz)
    return slab(root,frame*F(0,.042,0),dx,dz,.68)
end
return R
]]></string>
        </Properties>
      