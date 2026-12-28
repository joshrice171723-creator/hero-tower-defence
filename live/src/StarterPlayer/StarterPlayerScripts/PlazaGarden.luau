-- Forecourt art only. The hall supplies the unbroken pavement beneath the joints.
-- Coordinates are local to the social origin, with +Z towards arriving players.
local V,F,R,C = Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,tau = math.sin,math.cos,math.pi*2
local M = Enum.Material
local up,one = V(0,1,0),V(1,1,1)
local width,depth,columns,rows = 70.4,25,18,7
local shift=require(game:GetService("ReplicatedStorage").Shared.HubLayout).gardenShift
local bedOffset=-1.6+shift.arrival

-- The central panel belongs to the compass mesh. Bake short-range occlusion
-- into its individual stone colours, so contacts follow the bevels and joints.
-- The same centres drive the two raised beds and their lanterns below.
local function contact(q,tint)
    local x,z=math.abs(q.X)-shift.outward,q.Z-bedOffset
    local dx,dz=(x-20.5)/7.66,(z-33.62)/8.69
    local edge=math.max(0,(math.sqrt(dx*dx+dz*dz)-1)*7.66)
    local pier=math.max(0,math.max(math.abs(x-16.34),math.abs(z-41.96))-1.19)
    local shade=math.max(.55*math.exp(-edge*1.48),.60*math.exp(-pier*1.8))
    return tint:Lerp(C(56,52,79),shade)
end

-- Periodic Voronoi cells. A gentle warp brings smaller stones into the
-- approach, leaving heavier flags at the sides. Adjacent panels share sites.
local function flags(v,tri,central)
    local stone = {
        C(108,108,134),C(139,133,146),C(164,152,149),C(113,116,140),
        C(159,143,142),C(173,158,152),C(127,126,141),C(146,137,145),
        C(118,113,131),C(143,141,153),C(149,137,136),C(149,144,155),
    }
    local joint,sun = C(37,34,56),C(255,233,189)
    local function site(i,j)
        local t=(i%columns)*17.437+(j%rows)*5.832
        local x=i+.5+.24*cos(3.2*t)+.12*sin(t+3.67*(j%rows))
        local z=j+.5+.29*sin(t)+.068*cos(2.31*t)
        return V(x*width/columns+2.68*sin(tau*x/columns),0,
            z*depth/rows+.58*sin(tau*z/rows))
    end
    local offset=V(-width*.5,0,if central then -1.8 else 0)
    local function point(q,tint,normal)
        q+=offset
        return v(q,if central then contact(q,tint) else tint,normal)
    end
    for j=0,rows-1 do
        for i=0,columns-1 do
            local p=site(i,j)
            local points={V(-7,0,-7),V(-7,0,7),V(7,0,7),V(7,0,-7)}
            for dz=-2,2 do
                for dx=-2,2 do
                    if dx==0 and dz==0 then continue end
                    local d=site(i+dx,j+dz)-p
                    local limit=d:Dot(d)/2
                    if limit>74 then continue end
                    local clipped={}
                    for k,a in points do
                        local b=points[k%#points+1]
                        local la,lb=d:Dot(a)-limit,d:Dot(b)-limit
                        if la<0 then table.insert(clipped,a) end
                        if (la<0)~=(lb<0) then table.insert(clipped,a:Lerp(b,la/(la-lb))) end
                    end
                    points=clipped
                end
            end
            local seed=i*12.712+j*3.729
            local tint=stone[1+(5*i+3*j+i*j+math.floor(6*sin(seed)))%#stone]
            local h=.064+.010*cos(12.5*seed)
            local tilt=V(.019*cos(seed),1,.021*sin(seed*6.7)).Unit
            -- Iron staining follows the load-bearing corners. Preserve the
            -- authored relief, UVs and bevel normals at every level of detail.
            -- Low iron bloom and pale, worn centres follow the same cut sites.
            local tone=.5+.5*cos(seed*.77+sin(p.X*.48))
            tint=tint:Lerp(if tone>.5 then C(185,131,92) else C(56,74,112),.16+.16*tone)
            local middle=point(p+up*(h+.010),tint:Lerp(sun,.092+.128*tone),tilt)
            local lower,upper={},{}
            local function vertex(a,t)
                local direction=a.Unit
                local key=math.clamp(.45-.26*direction.X-.3*direction.Z,0,1)
                local wear=.114+.048*sin(t)
                -- The long, shaded bevel stays visible from the arrival camera.
                local top=tint:Lerp(sun,key*key*.31):Lerp(joint,.24*(1-key)+.076*(1+sin(t)))
                local y=h+.007*cos(t)
                local normal=(tilt+direction*(.037+.025*sin(t))).Unit
                table.insert(lower,point(p+a-direction*.022+up*.007,tint:Lerp(joint,.90-.18*key)))
                table.insert(upper,point(p+a-direction*wear+up*y,top,normal))
            end
            for k,a in points do
                local b,c=points[(k-2)%#points+1],points[k%#points+1]
                local t=seed*1.53+k*2.22
                if cos(t)>.967 and (b-a).Magnitude>.44 and (c-a).Magnitude>.44 then
                    vertex(a:Lerp(b,.11+.054*sin(t)),t)
                    vertex(a:Lerp(c,.138-.052*sin(t)),t+1)
                elseif (c-a).Magnitude>.06 then
                    vertex(a,t)
                end
            end
            for k,hi in upper do
                local n=k%#upper+1
                tri(middle,hi,upper[n],false)
                tri(hi,lower[k],lower[n],true)
                tri(hi,lower[n],upper[n],true)
            end
        end
    end
end

-- A single tessellated surface from the cut gem to the outer setting.
-- The long and short compass points are bisected into opposed brass facets.
local function compass(v,tri)
    flags(v,tri,true)
    local gild,amber,light=C(247,184,77),C(173,100,41),C(255,239,168)
    local grout,onyx,rim=C(64,56,70),C(92,88,107),C(193,181,179)
    local function polar(a,r,h)
        return V(r*sin(a),h,-r*cos(a))
    end
    local function band(inner,outer)
        for i=1,#inner-1 do
            tri(inner[i],inner[i+1],outer[i+1],true)
            tri(inner[i],outer[i+1],outer[i],true)
        end
    end
    for k=0,15 do
        local a,b=tau*k/16,tau*(k+1)/16
        local function tip(j)
            if j%4==0 then return polar(tau*j/16,8.27,.146) end
            if j%2==0 then return polar(tau*j/16,5.74,.14) end
            return polar(tau*j/16,2.35,.122)
        end
        local q,r=tip(k),tip(k+1)
        local bright=k%2==0
        local tint=if bright then light else amber
        local glint=if bright then C(255,249,200) else gild
        local origin=v(V(0,.178,0),glint)
        tri(origin,v(r,if bright then gild else amber),v(q,tint),true)
        local ring,prev={},nil
        local base=rim:Lerp(onyx,.08+.064*sin(k*2.47))
        -- Subtle warm and cool variation in the ashlar of the annulus.
        local slate=onyx:Lerp(base,.023*(1+cos(k*4.62)))
        local profile={
            {0,0,tint},{.24,.114,grout},{8.81,.114,slate},{8.95,.127,grout},
            {9.02,.146,light},{9.74,.143,gild},{9.88,.12,amber},{9.94,.112,grout},
            {10.98,.126,slate},{11.07,.114,grout},{11.16,.127,base},
            {12.19,.133,base},{12.31,.104,onyx},{12.36,.036,grout},
        }
        for row,p in profile do
            ring={}
            for j=0,4 do
                local t=j*.25
                local angle=a+(b-a)*t
                local pos=polar(angle,p[1],p[2])
                if row==1 then pos=q:Lerp(r,t)
                elseif row==2 then pos=q:Lerp(r,t)*1.04+V(0,-.012,0) end
                local color=p[3]
                if row==3 or row==9 or row==11 or row==12 then
                    if j==0 or j==4 then color=color:Lerp(grout,.17) end
                elseif row==5 or row==6 then
                    color=color:Lerp(light,.16+.14*sin(angle*3))
                end
                ring[j+1]=v(pos,color)
            end
            if prev then band(prev,ring) end
            prev=ring
        end
    end
end

-- Curved beds are keyed masonry. A broad inner bank tapers down behind
-- the coping, with only a few windblown tongues crossing the outer edge.
local function planter(v,tri)
    local stone,face,base=C(205,183,169),C(171,151,143),C(94,86,98)
    local function oval(a,x,h)
        return V((7.04+x)*cos(a),h,(8.07+x)*sin(a))
    end
    local function join(lo,hi,flat)
        for i=1,#hi do
            local n=i%#hi+1
            tri(lo[i],hi[i],hi[n],flat)
            tri(lo[i],hi[n],lo[n],flat)
        end
    end
    local function cap(ring,centre,flat)
        for i=1,#ring do tri(centre,ring[i%#ring+1],ring[i],flat) end
    end
    for k=0,19 do
        local a=tau*(k+.5)/20
        local tint=stone:Lerp(base,.069*(1+sin(8.23*k)))
        local h=1.04+.027*cos(4.56*k)
        local prev
        for _,q in {{.986,-.05,base},{1,.26,face},{1,h-.106,tint},{.921,h,tint:Lerp(C(252,230,211),.28)}} do
            local ring={}
            for i,p in {{-.136,.62},{.13,.62},{.154,.46},{.154,-.42},
                    {.131,-.62},{-.129,-.62},{-.154,-.48},{-.154,.49}} do
                local angle=a+p[1]*q[1]
                local y=q[2]+.016*cos(k*3.25+i*2.67)
                ring[i]=v(oval(angle,p[2]*q[1],y),q[3])
            end
            if prev then join(prev,ring,true) end
            prev=ring
        end
        cap(prev,v(oval(a,0,h+.01),tint),true)
    end
    local prev
    for _,q in {{.07,.02,C(140,163,204)},{-.41,.82,C(170,192,229)},
            {-.78,.93,C(215,227,249)},{-1.86,1.21,C(246,248,253)},
            {-3.94,1.46,C(219,233,249)},{-5.76,1.32,C(203,221,245)}} do
        local ring={}
        for i=1,32 do
            local a=tau*i/32
            local h=q[2]+.104*cos(3*a)+.093*sin(7*a+.8*q[1])
            local pos=oval(a,q[1]+.165*sin(5*a),h)
            ring[i]=v(pos,q[3],V(.132*cos(a),1,.17*sin(a)).Unit)
        end
        if prev then join(prev,ring,false) end
        prev=ring
    end
    cap(prev,v(V(0,1.49,0),C(237,244,249),up),false)
end

return function(env,base)
    if not env.mesh("Cut flagstones",flags) or not env.mesh("North star",compass)
        or not env.mesh("Winter garden",planter) then return false end
    -- The 21 panels include one unique contact pass. Slate supplies fine
    -- mineral grain without stamping a second brick pattern over the joints.
    for j=-1,3 do
        local extent=if j<0 then 1 else 2
        for i=-extent,extent do
            if i==0 and j==1 then continue end
            local f=base*F(i*width,0,j*depth-6.8)
            local variation=.5+.5*sin(i*2.83+j*4.71)
            local weather=C(255,242,228):Lerp(C(214,227,255),variation)
            env.put("Cut flagstones",f,one,weather,M.Slate,false)
        end
    end
    env.put("North star",base*F(0,0,20),one,nil,M.Slate,false)
    -- Continue the periodic flags north from the final seam at -31.8.
    -- The two additional panels keep the 50-stud rear walk uninterrupted.
    for _,z in {-56.8,-81.8} do
        env.put("Cut flagstones",base*F(0,0,z),one,C(231,236,251),M.Slate,false)
    end
    -- Flush inlaid borders sit above the high points of the hand-cut flags.
    for _,side in {-1,1} do
        local border=base*F(side*23.8,.082,-62.5)
        local metal=side<0 and C(199,153,86) or C(175,159,216)
        env.part("Rear slate border",border,1.67,.042,35,C(61,62,83),M.Slate,"Part",false)
        for _,j in {-1,1} do
            env.part("Rear inlay",border*F(.64*j,.024,0),.12,.035,35,metal,M.Metal,"Part",false)
        end
        for k=-2,2 do
            local joint=border*F(0,.032,k*7.98)*R(0,math.pi/4,0)
            env.part("Stone lozenge",joint,.72,.038,.72,metal,M.Metal,"Part",false)
        end
    end

    -- Keep the planters and every inset clear of the new diagonal booth entrances.
    for _,s in {-1,1} do
        local beds=base*F(s*shift.outward,0,bedOffset)
        local function place(key,x,y,z,turn,w,h,d,mat)
            local f=beds*F(s*x,y,z)*R(0,s*turn,0)
            env.put(key,f,V(w,h,d),nil,mat,true)
        end
        place("Winter garden",20.5,0,33.62,if s<0 then math.pi else 0,1,1,1,M.Limestone)
        -- In bed space the arrival lamp sits beside the last stone at (+/-16.34, 41.96).
        -- The low rock is the seat of the corresponding crystal at Z30.5.
        place("Scree",16.98,.88,30.47,.49,.48,.26,.48)
        place("Scree",19.86,.72,39.02,-.39+s*.46,.72,.47,.58)
        place("Cornice",14.77,.071,36.27,1.19,.91,.34,.90,M.Snow)
        place("Cornice",24.69,.074,28.54,-.79,.61,.31,.82,M.Snow)
        place("Cornice",22.3,.081,40.91,.09,.62,.22,.63,M.Snow)
        -- Dwarf conifers in the forecourt stay below the approach sightline
        -- to the third Free and fourth Pass heroes in each wing.
        place(if s<0 then "Layered fir" else "Blue spruce",24.43,.82,37.2,
            1.26+s*.84,.45,if s<0 then .235 else .21,.46)
        -- Low strata at the outer edge and a windward spill. Keep crystal
        -- silhouettes and the short gallery approach conifers unobscured.
        place("Scree",25.02,.74,33.29,.44*s,.68,.53,.66,M.Rock)
        place("Cornice",24.88,1.58,33.42,.44*s,.50,.34,.57,M.Snow)
        place("Winter heath",22.01,1.08,30.27,.56*s,1.02,.69,1.07)
        place("Holly",15.73,.83,34.26,1.76,.89,1.03,.9)
        place("Winter heath",17.94,1.06,36.6,-1.04,.87,.86,1.12)
        place("Holly",20.03,.92,28.46,1.02+s*.73,1.13,1.26,1.07)
        place("Bracken",16.71,.89,39.12,.63,.76,.84,.69)
        place("Bracken",24.35,.83,30.43,1.37+s*.28,.97,.78,.93)
        place("Holly",20.09,.92,37.08,.33,.84,.77,.81)
        place("Bracken",22.08,.86,38.35,.61,.86,.71,.88)
        place("Cornice",23.4,.89,35.17,.68,.61,.42,.53,M.Snow)
        place("Winter heath",22.89,.87,32.76,.13+s*.88,.91,1.16,.98)
        place("Scree",23.08,.66,34.62,.17+s*.28,.62,.62,.65,M.Rock)
    end
    return true
end
