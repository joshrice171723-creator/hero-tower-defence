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
                row[k]=v(a+(center-a).Unit*q[1]+V(0,q[2],0),q[3])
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
                tint=tint:Lerp(C(61,75,130),.76+.13*sin(seed))
            else
                tint=tint:Lerp(C(207,147,99),.36+.17*cos(seed))
            end
            local h=.134+.02*cos(seed*1.3)
            local toe,rim,top={},{},{}
            for t,q in corners do
                for k=1,2 do
                    local nextCorner=corners[if k==1 then (t+2)%4+1 else t%4+1]
                    local cut=.132+.092*sin(seed+3.57*t+1.62*k)
                    local delta=q:Lerp(nextCorner,cut)-p
                    local normal=delta.Unit
                    local edge=p+delta-normal*.039
                    local wear=.141+.069*sin(seed*2+t*3.15+k*.72)
                    local light=math.clamp(.54-.31*normal.X-.32*normal.Z,0,1)
                    local y=h+.007*delta.X*sin(seed)+.009*delta.Z*cos(seed)
                    table.insert(toe,v(edge+V(0,.002,0),joint))
                    -- Shade the recessed side of each worn crown. The same
                    -- corner IDs and face UVs carry the mortar and stone.
                    local finish=if light<.34 then tint:Lerp(joint,.55)
                        elseif light<.65 then tint
                        else tint:Lerp(C(225,204,182),.28)
                    if moon then
                        -- Spindrift collects at exposed edges and in a few joints.
                        local amount=math.max(0,cos(1.54*edge.X+1.02*edge.Z)-.49)
                        local verge=math.max(0,1-math.min(edge.Z,20-edge.Z)/3.9)
                        finish=finish:Lerp(snow,math.min(.88,amount*(.46+1.29*verge)))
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
                    local left=v(edge-cross*q[3],tint:Lerp(joint,.78))
                    local right=v(edge+cross*q[3],tint:Lerp(joint,.55))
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

-- A battered granite kerb with a snow lip on the field side. The local
-- origin lies on the road boundary. Local +Z always points outwards.
function Alpine.curb(_,v,face)
    local corners={{-2.12,-.56},{-1.87,-.72},{1.74,-.72},{2.15,-.48},
        {2.16,.43},{1.83,.74},{-.52,.67},{-1.93,.71},{-2.19,.36}}
    local last
    for j,b in {{.96,-.17,0,C(35,32,51)},{1,.12,0,C(62,64,87)},
        {.983,.259,0,C(150,147,155)},{.908,.298,0,C(62,64,87)},
        {.988,.366,0,C(177,155,116)},{.99,.55,0,C(146,142,156)},{.924,.686,.01,C(187,183,189)},
        {.968,.705,.13,cornflower},{.92,.85,.15,snow},{.76,.94,.18,powder}} do
        local row={}
        for i,q in corners do
            local dx=q[1]*b[1]
            local dz=q[2]*b[1]+b[3]
            local h=b[2]+.036*cos(i*3.6)
            if j>7 then
                dz+=.134*sin(i*1.63)
                h+=.074*sin(i*2.48)
            end
            row[i]=v(V(dx,h,dz),b[4])
        end
        if last then join(face,last,row) end
        last=row
    end
    -- The battlement side faces the road. Hand-cut triangular rebates
    -- run along the snow cap without moving the boundary or raising it.
    for k=-2,2 do
        local x=.59*k
        local crown=.953+.016*sin(4*k)
        local flank=.811+.028*cos(7*k)
        local tip=v(V(x-.083,crown,-.121),C(177,198,223))
        local left=v(V(x-.237,flank,-.488),cornflower)
        local right=v(V(x+.225,flank,-.482),snow)
        local peak=v(V(x,crown+.041,-.331),powder)
        face(tip,peak,left,true)
        face(tip,right,peak,true)
        face(left,peak,right,true)
    end
    close(face,last,v(V(.16,1.035,.065),powder))
end

-- The branch skirts are independent, drooping fans. A second, shorter
-- fan cups the upper ridge, with an overhanging cornice at its outer edge.
local needles=C(15,54,53)
local moss=C(53,112,75)
local blue=C(45,94,85)
local function branch(v,face,angle,base,length,rise,span,seed,leaf,ice)
    local axis=V(cos(angle),0,sin(angle))
    local side=V(-axis.Z,0,axis.X)
    local wind=.147*sin(seed*3.11)
    local function fan(cover)
        local last
        local hood=.827+.131*cos(seed*8.61)+.063*sin(seed*1.25)
        local width=if cover then .886+.102*cos(seed) else 1
        local steps=if cover then
            {{.024,.08,.046,snow},{.49,.72,.082,powder},{.79,.98,.076,powder},
             {1,.88,.012,snow},{.985,.8,-.082,cornflower}}
            else {{.015,.12,0,needles},{.79,1,0,leaf},{1,.83,-.063,needles}}
        for j,q in steps do
            local row={}
            for k=-2,2 do
                local u=k*.5
                local scallop=if math.abs(k)==2 then .713 elseif k==0 then 1 else .927+.066*sin(seed+k)
                local r=q[1]*(if cover then hood else 1)*scallop
                -- Bow the tips down and turn up one shoulder. Vary the
                -- powder line independently from the underlying needle fan.
                local dy=1-r+.166*sin(r*pi)-.128*u*u+q[3]+.049*sin(k*3.37+seed)*r
                if cover then dy+=.054*u*sin(seed*2.06) end
                local w=span*width*q[2]*u+wind*r
                local pos=axis*(length*r)+side*w+V(0,base+rise*dy,0)
                local tint=if cover then q[4]:Lerp(ice,.51*u*u)
                    else q[4]:Lerp(needles,.45*u*u+.1*(1+sin(k+seed)))
                row[k+3]=v(pos,tint)
                if last and k> -2 then
                    local p=k+3
                    face(last[p-1],last[p],row[p],true)
                    face(last[p-1],row[p],row[p-1],true)
                end
            end
            last=row
        end
    end
    fan(false)
    if cos(seed*5.13)>-.885 then fan(true) end
end

local function tree(seed,width,height,leaf)
    return function(_,v,face)
        if seed==.64 then drift(v,face,.17,.23,3.46,.286,3.09,seed,true) end
        local last
        for _,q in {{.68,-.21,C(63,46,45)},{.41,1.8,C(112,77,59)},{.19,9.6,umber}} do
            local row={}
            for i=1,7 do
                local a=tau*i/7
                row[i]=v(V(cos(a)*q[1],q[2]*height,sin(a)*q[1]),q[3])
            end
            if last then join(face,last,row) end
            last=row
        end
        -- Small gaps let the next skirt and shadowed needles show through.
        for j,q in {{1.03,3.79,3.87,9},{2.96,3.42,3.86,8},{4.85,2.88,3.58,7},
            {6.75,2.22,3.06,6},{8.45,1.66,2.64,5},{10.11,1.04,2.17,4}} do
            for i=1,q[4] do
                local t=seed+j*3.37+i*2.399
                local a=seed+j*2.77+tau*i/q[4]+.065*sin(t)
                local base=height*(q[1]+.29*sin(t)+.223*cos(2.17*t)+.13*cos(seed+j))
                local length=q[2]*width*(1.088+.129*cos(t)+.061*sin(seed+j*2.13))
                local span=length*sin(pi/q[4])*(1.361+.167*sin(t))
                local hue=leaf:Lerp(C(101,140,82),.16*(1+cos(4*t)))
                branch(v,face,a,base,length,height*q[3],span,t,hue,cornflower)
            end
        end
        local crown={}
        for i=1,7 do
            local a=i*tau/7
            crown[i]=v(V(.54*cos(a),(10.59+.19*sin(3*a))*height,.54*sin(a)),snow)
        end
        close(face,crown,v(V(.08,12.41*height,-.17),powder))
    end
end
Alpine["Rime fir"]=tree(.64,1,1,moss)
Alpine["Blue spruce"]=tree(2.91,.929,1.143,blue)
Alpine["Wind pine"]=tree(4.41,1.045,.922,C(62,112,77))
Alpine["Layered fir"]=tree(1.78,1.02,1.026,C(36,91,70))

-- Cleaved granite. The fracture lines terminate below a rolled cap,
-- exposing wider, darker faces than the broken talus around the foot.
local rock=C(76,77,98)
local crack=C(47,52,74)
local slab=C(128,122,136)
local pale=C(172,161,162)
local function granite(v,face,x,z,rx,h,rz,seed,ice,cap)
    local layers=if cap then {
        {1,-.21,crack},{1,.09,rock},{.87,.31,slab},{.81,.66,rock},
        {.71,.788,pale},{.74,.792,cornflower},{.789,.896,snow},{.626,.995,powder}
    } else {{1,-.13,crack},{.98,.23,rock},{.72,.73,slab},{.498,.871,pale}}
    local last
    local n=if cap then 9 else 6
    for j,q in layers do
        local row={}
        for i=1,n do
            local a=i*tau/n+seed
            local fracture=1+.128*sin(a*3+seed)+.078*cos(4*a)
            local r=q[1]*fracture
            local u=.091*sin(2*a+seed)+.071*cos(a)
            local y=q[2]+(if j==1 then 0 else u)
            if j==5 or j==6 then y-=.122*math.max(0,sin(3*a+seed)) end
            if j==7 then y-=.064*math.max(0,sin(3*a+seed)) end
            local lean=.178*y
            local dx=r*cos(a)+lean*cos(seed)
            local dz=r*sin(a)+lean*sin(seed)
            local col=q[3]
            if j<=5 then
                col=col:Lerp(crack,.16+.15*cos(3*a+seed))
                if ice then col=col:Lerp(C(94,166,204),.41+.11*sin(3*a)) end
            end
            row[i]=v(V(x+dx*rx,y*h,z+dz*rz),col)
        end
        if last then join(face,last,row) end
        last=row
    end
    close(face,last,v(V(x+.12*rx*cos(seed),h*1.066,z+.12*rz*sin(seed)),if cap then powder else pale))
end

-- A single folded bedrock face crosses the whole tile. The two inset
-- fractures run down to the toe. Snow bridges them along the crest.
local function escarpment(glacial,dark)
    local strata=if dark then {C(20,22,52),C(42,38,88),C(71,61,134),C(150,113,203)}
        elseif glacial then {C(35,58,92),C(46,104,141),C(84,169,192),C(169,214,224)}
        else {C(60,44,52),C(98,69,67),C(152,103,81),C(217,171,120)}
    local lip=if dark then C(118,157,244) elseif glacial then cornflower else C(227,194,155)
    local crest=if dark then C(217,231,255) else powder
    local contour={{-.58,-.38},{-.45,-.6},{-.23,-.63},{-.18,-.48},{-.16,-.64},
        {.21,-.59},{.39,-.66},{.59,-.42},{.582,.06},{.63,.41},{.42,.593},
        {.24,.64},{.18,.47},{.12,.62},{-.16,.57},{-.35,.67},{-.55,.49},{-.61,.18}}
    return function(_,v,face)
        local previous
        local phase=if dark then 2.1 elseif glacial then 4.4 else .71
        local lower,lipPoints={},{}
        local profile={{1,-.24,strata[1]},{.99,.13,strata[2]},{.931,.68,strata[3]},
            {.918,.819,strata[4]},{.96,.827,lip},{.938,.92,snow},{.825,.998,crest},{.49,1.061,crest}}
        for j,q in profile do
            local row={}
            for i,d in contour do
                local crackLine=i==4 or i==13
                local broken=(if dark then .189 else .104)*sin(2.13*i+phase)+.122*cos(i*.74+phase)
                local shoulder=if j>4 then .041*sin(i*1.318) else 0
                local notch=if crackLine then (if j>4 then .044 else .137) else 0
                local y=q[2]+(if j==1 then 0 else broken*math.min(1,q[2]*2)*(if j>=7 then .51 else 1)-notch)
                local x=d[1]*q[1]+.076*y*sin(phase)+shoulder*.38
                local z=d[2]*q[1]+.045*y*cos(i*1.48+phase)
                local c=if j<5 then q[3]:Lerp(strata[1],if crackLine then .86 else .18+.16*cos(i*2.63)) else q[3]
                if j==3 and not crackLine then
                    -- Alternating mineral planes follow the actual cliff folds.
                    local vein=if dark then C(116,124,233) elseif glacial then C(149,232,238) else C(247,187,99)
                    c=c:Lerp(vein,.44*math.max(0,sin(i*1.97+phase)))
                end
                local normal=if j>=6 then V(d[1],if j==6 then .43 else 1.66,d[2]).Unit else nil
                local p=V(x,y,z)
                if j==2 then lower[i]=p end
                if j==5 then lipPoints[i]=p end
                row[i]=v(p,c,normal)
                if j==3 then
                    -- Each tilted seam ends inside the original shelf bounds.
                    local bottom=lower[i]
                    local bed=bottom:Lerp(p,.38+.12*sin(phase+i*1.42))
                    local rise=p-bottom
                    local cleft=V(d[1]*.091,0,d[2]*.091)
                    local ore=if dark then C(149,135,232) elseif glacial then C(160,229,242) else C(232,165,91)
                    local line=if crackLine then strata[1] else strata[3]:Lerp(ore,.78)
                    lower[i]={
                        v(bed,strata[2]),
                        v(bed+rise*.046-cleft,strata[1]),
                        v(bed+rise*.142,line),
                        v(bed+rise*.194,strata[3]),
                    }
                end
            end
            if previous then
                if j==3 then
                    for k=1,4 do
                        local seam={}
                        for i,band in lower do seam[i]=band[k] end
                        join(face,previous,seam)
                        previous=seam
                    end
                end
                if j<7 then join(face,previous,row)
                else
                    for i=1,#row do
                        local k=i%#row+1
                        face(previous[i],row[i],row[k])
                        face(previous[i],row[k],previous[k])
                    end
                end
            end
            previous=row
        end
        -- Ice hangs from the actual ledge contour. Keep the roots
        -- inside the snow lip, clear of the amethyst fissures.
        for _,i in {2,5,6,9,11,14,15,17} do
            local a,b=lipPoints[i],lipPoints[i+1]
            local count=if glacial or i%2==1 then 3 else 2
            for k=1,count do
                local t=(k-.5)/count
                local width=.32/count
                local ridge=a:Lerp(b,t)
                local length=.087+.096*(1+sin(2.23*i+4.8*k+phase))
                local shine=if dark then C(163,191,254) else C(155,222,242)
                local cold=if dark then C(72,91,177) else C(81,151,198)
                local left=v(a:Lerp(b,t-width),lip)
                local right=v(a:Lerp(b,t+width),crest)
                -- Limit projection to the existing cliff envelope, including
                -- the folds that already reach the outermost stone plane.
                local dx=math.sign(ridge.X)*math.clamp(.61-math.abs(ridge.X),0,.031)
                local dz=math.sign(ridge.Z)*math.clamp(.649-math.abs(ridge.Z),0,.033)
                local nose=v(ridge+V(dx,-.036,dz),shine)
                local tip=v(ridge+V(.74*dx,-length,.74*dz),cold)
                face(left,right,nose,true)
                face(left,nose,tip,true)
                face(nose,right,tip,true)
            end
        end
        local peak=v(V(.08,1.118,0),crest,V(0,1,0))
        for i=1,#previous do face(peak,previous[i%#previous+1],previous[i]) end
        -- Faceted amethyst follows the two clefts, inset below the snow.
        if dark then
            for sign=-1,1,2 do
                local last
                for k,q in {{.067,.608,.038},{.26,.644,.087},{.45,.61,.049},{.58,.598,.009}} do
                    local row={}
                    for col=-1,1 do
                        local tint=if col==0 then C(191,157,255) elseif col==1 then C(103,63,179) else C(71,73,175)
                        row[col+2]=v(V(sign*(.168+.032*sin(2.6*k)+col*q[3]),q[1],
                            sign*(q[2]+(if col==0 then .064 else -.047))),tint)
                    end
                    if last then
                        for n=1,2 do
                            face(last[n],row[n+1],row[n],true)
                            face(last[n],last[n+1],row[n+1],true)
                        end
                    end
                    last=row
                end
            end
        end
        -- One slanting buttress picks out scale below the continuous lip.
        local near=if dark then -.28 else .28
        local toe,high={},{}
        for k=1,6 do
            local a=k*tau/6
            local x,z=.253*cos(a),.173*sin(a)
            toe[k]=v(V(near+x,-.22,.529+z),strata[1])
            high[k]=v(V(near+.074+x*.79,.412+.122*cos(a+phase),.472+z*.73),strata[3])
        end
        join(face,toe,high)
        close(face,high,v(V(near+.092,.69,.49),strata[4]))
    end
end
Alpine.obsidian=escarpment(false,true)
Alpine["Rock shelf"]=escarpment(false)
Alpine.Icefall=escarpment(true)
function Alpine.Scree(_,v,face)
    drift(v,face,.41,.52,4.26,.58,3.48,1.47,true)
    granite(v,face,-.75,-.46,2.65,3.96,2.67,2.61,false,true)
    granite(v,face,2.13,.54,2.07,2.84,1.89,.97,false,true)
    granite(v,face,-2.45,1.36,1.83,1.96,1.82,4.07,false,true)
    granite(v,face,1.07,-1.93,1.98,1.71,1.58,1.01,false,true)
    granite(v,face,.37,2.12,1.36,1.19,1.33,2.07,false,false)
    for i=1,8 do
        local a=2.39*i
        local r=.47+.31*cos(i*5.118)
        granite(v,face,4.24*cos(a),3.26*sin(a),r*1.38,r*.86,r,a,false,false)
    end
end

-- Three drifting crests, each with a feathered apron buried below
-- the snow sheet. Soft normals run across a crest, never across a rock.
drift=function(v,face,x,z,rx,h,rz,seed,shadow)
    local last
    for j,q in {{1,-.11,C(182,202,233)},{.88,.096,C(198,215,242)},
        {.661,.493,C(223,235,252)},{.472,.791,C(238,245,255)},{.25,.93,powder}} do
        local row={}
        for i=1,12 do
            local a=tau*i/12
            local r=q[1]*(1+.124*cos(3*a+seed)+.069*sin(4*a))
            local y=q[2]+.047*sin(3*a+seed)
            local tint=q[3]:Lerp(cornflower,.11*(1+sin(a*3)))
            if shadow then tint=tint:Lerp(C(83,105,149),q[1]*.11+.61*math.max(y,0)) end
            local p=V(x+rx*(r*cos(a)+.16*y),h*y,z+rz*(r*sin(a)-.22*y))
            local normal=V(h*cos(a)*q[1]/rx,1-.58*q[1],h*sin(a)*q[1]/rz).Unit
            row[i]=v(p,tint,normal)
        end
        if last then
            for i=1,#row do
                local k=i%#row+1
                face(last[i],row[i],row[k])
                face(last[i],row[k],last[k])
            end
        end
        last=row
    end
    local center=v(V(x+.16*rx,h,z-.22*rz),if shadow then C(116,136,174) else powder,V(0,1,0))
    for i=1,#last do face(center,last[i%#last+1],last[i]) end
end

function Alpine.Cornice(_,v,face)
    drift(v,face,-.61,.33,5.89,1.39,2.39,.34)
    drift(v,face,-3.87,1.21,2.86,.63,1.63,2.463)
    drift(v,face,3.73,-1.04,3.14,.96,1.91,5.13)
end
function Alpine.hollow(_,v,face)
    drift(v,face,.21,.32,4.51,.34,3.83,1.37,true)
    drift(v,face,-1.34,.26,2.74,.605,1.37,3.92)
end
Alpine["Fir hollow"]=Alpine.hollow

-- The stamped trail keeps its original 36 stud period and is registered
-- with FootSurface through the same capture key as the underlying snow.
function Alpine.trail(_,v,face)
    local last
    for i=0,24 do
        local a=tau*(i%24)/24
        local row={}
        for j=-6,6 do
            local t=j/6
            local b=math.abs(t)
            local z=(3.75+.17*cos(3*a+t)+.1*sin(5*a+2*t))*t+.36*sin(2*a)*(1-b)
            local wave=.5+.27*cos(3*a+j*.8)+.16*sin(5*a-2*j)
            local y=.075+.021*wave+.022*b*b
            local tint=C(146,167,197):Lerp(C(191,206,226),wave)
            if b==1 then
                y=.008
                tint=C(198,217,241)
            elseif b>.8 then
                y=.133+.033*wave
                tint=C(216,231,249)
            elseif b>.6 then
                tint=C(172,192,219)
            end
            -- Break the bright parallel edges without changing any
            -- position captured by the footprint height grid.
            local gust=.5+.28*sin(a*2+t*3)+.19*cos(3*a-5*t)
            local feather=math.clamp((b-.43+.18*sin(3*a+t))*1.87,0,1)
            tint=tint:Lerp(C(208,222,241),feather*(.38+.59*gust))
            -- The compacted track meets the drift along two broken seams.
            -- The phase wraps over exactly the same 36 studs as the mesh.
            if b>.8 and b<1 then
                tint=if gust>.68 then snow else powder
            elseif b>.6 and b<.8 then
                tint=if gust>.61 then cornflower elseif gust>.33 then C(132,153,187) else C(104,127,163)
            end
            local k=j+7
            row[k]=v(V(i*1.5-18,y,z),tint)
            if last and j> -6 then
                face(last[k-1],last[k],row[k],true)
                face(last[k-1],row[k],row[k-1],true)
            end
        end
        last=row
    end
end
Alpine["Settled snow"]=Alpine.trail
Alpine["Rose relief"]=Alpine.flags

-- Bent dogwood stems carry paired folded leaves and hips. The shadow at
-- the root is vertex-tinted snow, so the clump still reads without shadows.
function Alpine.Bracken(_,v,face)
    drift(v,face,-.16,.03,2.16,.29,1.47,1.6,true)
    for i=1,8 do
        local a=i*2.39
        local axis=V(cos(a),0,sin(a))
        local side=V(-axis.Z,0,axis.X)
        local foot=V(.91*cos(a),.064,.63*sin(a))
        local h=1.33+.49*sin(i*4.68)
        local joint=foot+axis*.31+V(0,.62*h,0)
        local tip=joint+axis*.42+V(0,.38*h,0)
        local a0=v(foot-side*.104,umber)
        local b0=v(foot+side*.104,umber)
        local c=v(joint-side*.053,C(108,64,48))
        local d=v(joint+side*.053,C(121,77,49))
        local e=v(tip,C(168,107,71))
        for _,t in {{a0,b0,c},{c,b0,d},{c,d,e}} do
            face(t[1],t[2],t[3],true)
            face(t[1],t[3],t[2],true)
        end
        for sign=-1,1,2 do
            local left=axis*.38+side*(.51*sign)
            local point=joint+left+V(0,.26,0)
            local root=v(joint-V(0,.13,0),needles)
            local peak=v(point,C(126,142,76))
            local keel=v(joint+left*.53+V(0,.31,0),C(89,112,63))
            local offset=V(-left.Z,0,left.X)*.32
            for wing=-1,1,2 do
                local fold=v(joint+left*.53+offset*wing+V(0,.15,0),moss)
                if wing==1 then
                    face(root,fold,keel,true)
                    face(keel,fold,peak,true)
                else
                    face(root,keel,fold,true)
                    face(keel,peak,fold,true)
                end
            end
            local center=tip+side*.16*sign+V(0,.115*sign,0)
            local row={}
            local low=v(center-V(0,.207,0),C(112,25,45))
            for k=1,5 do
                local b=tau*k/5
                row[k]=v(center+V(.18*cos(b),0,.18*sin(b)),C(209,42,48))
            end
            for k=1,5 do face(low,row[k],row[k%5+1],true) end
            close(face,row,v(center+V(.02,.197,0),C(255,137,98)))
        end
        if i%3==1 then
            drift(v,face,joint.X,joint.Z,.68,joint.Y+.41,.54,a)
        end
    end
end

-- Preserve the inscription in the duel court. Its inlaid ice chips have
-- a worn dark bezel and a pale, asymmetric fracture across the top.
function Alpine.inlay(_,v,face)
    local last
    for _,q in {{1,.012,C(75,102,149)},{.93,.064,C(106,148,175)},
        {.82,.078,C(185,225,238)},{.76,.085,C(111,170,201)}} do
        local row={}
        for i=1,8 do
            local a=tau*(i+.5)/8
            row[i]=v(V(1.855*q[1]*cos(a),q[2],1.432*q[1]*sin(a)),q[3])
        end
        if last then join(face,last,row) end
        last=row
    end
    close(face,last,v(V(.27,.099,-.16),C(165,215,234)))
end
-- Paired aquamarine shards with dark roots, a translucent-looking band
-- painted through the middle, and bright diamond facets at the tip.
function Alpine.mineral(_,v,face)
    for i,g in {{0,0,.84,4.8,.15},{-.94,.42,.59,2.76,-.27},{.83,.68,.51,2.27,.36},{-.18,.93,.47,1.79,-.19}} do
        local last
        for j,q in {{.78,-.08,C(29,59,120)},{1,.26,C(25,167,234)},
            {.84,.68,C(65,221,255)},{.79,.79,C(148,251,255)}} do
            local row={}
            for k=1,6 do
                local a=pi*k/3+i*.78
                local r=g[3]*q[1]
                local y=g[4]*(q[2]+.046*sin(a))
                local tint=q[3]:Lerp(C(22,79,178),.32+.31*cos(a*2.34))
                row[k]=v(V(g[1]+r*cos(a)+g[5]*y,y,g[2]+r*sin(a)),tint)
            end
            if last then join(face,last,row) end
            last=row
        end
        close(face,last,v(V(g[1]+g[5]*g[4],g[4],g[2]),C(239,255,255)))
    end
end
Alpine["Frost bloom"]=Alpine.mineral
return Alpine
