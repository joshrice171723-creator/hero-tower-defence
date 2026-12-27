-- Local to the open plaza. The host owns the Lighting snapshot and the scene root.
-- World.dressScene has already chosen the sun angle in engine space.
local V,F,R,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local one=V(1,1,1)
local brass,patina,rim=C(154,97,48),C(66,47,46),C(232,170,79)
local stone,chalk,shade=C(179,161,152),C(226,209,181),C(116,107,122)
local snow,ice=C(241,245,251),C(180,202,236)
local amber=C(255,192,97)

-- One shared cast for the two piers. Octagonal sections have broad flat faces
-- and clipped corners. Paired rings form narrow mouldings without extra parts.
local function lamp(v,tri)
    local function casting(x,z,profile)
        local last
        for _,p in ipairs(profile) do
            local y,r,c,t=p[1],p[2],p[3],p[4]
            local d=r-c
            local ring={}
            for i,q in ipairs({{r,-d},{r,d},{d,r},{-d,r},{-r,d},{-r,-d},{-d,-r},{d,-r}}) do
                ring[i]=v(V(x+q[1],y,z+q[2]),t)
            end
            if last then
                for i=1,8 do
                    local j=i%8+1
                    tri(last[i],ring[i],ring[j],true)
                    tri(last[i],ring[j],last[j],true)
                end
            else
                for i=2,7 do tri(ring[1],ring[i],ring[i+1],true) end
            end
            last=ring
        end
        for i=2,7 do tri(last[1],last[i+1],last[i],true) end
    end

    casting(0,0,{
        {-.05,1.17,.15,shade},{.29,1.17,.15,stone},{.37,1.08,.14,chalk},
        {.38,1.02,.12,shade},{1.42,1.02,.12,stone},{1.46,1.05,.12,shade},
        {1.55,1.20,.18,stone},{1.78,1.20,.18,chalk},{1.85,1.13,.16,chalk},
        {1.85,.85,.13,patina},{1.90,.86,.13,brass},{2.02,.86,.13,patina},
        {2.08,.70,.09,brass},{2.15,.70,.09,patina},{2.19,.81,.12,rim},
        {2.25,.81,.12,brass},{2.28,.76,.10,patina},
    })
    -- Flared feet under the eaves and a gold glint on each upright.
    for _,x in ipairs({-.668,.668}) do
        for _,z in ipairs({-.668,.668}) do
            casting(x,z,{
                {2.26,.105,.03,brass},{2.38,.105,.03,rim},{2.48,.071,.022,patina},
                {3.43,.071,.022,brass},{3.56,.112,.035,rim},{3.65,.112,.035,patina},
            })
        end
    end
    casting(0,0,{
        {3.61,.78,.11,patina},{3.66,.88,.12,brass},{3.69,.94,.12,rim},
        {3.78,.94,.12,brass},{3.81,.86,.10,patina},{3.84,.68,.14,patina},
        {4.085,.30,.08,C(98,80,80)},{4.125,.26,.09,brass},
        {4.17,.26,.09,rim},{4.20,.14,.055,patina},
        {4.33,.205,.12,brass},{4.42,.178,.1,rim},{4.57,.028,.016,brass},
    })
    -- A crescent of wind-packed snow catches on one side of the pitched hood.
    for i=0,4 do
        local x=-.51+i*.161
        local z=-.48+i*.024
        local r=.23+.064*math.sin(i*1.5)
        casting(x,z,{{3.833,r,.52*r,ice},{3.955,r*.85,.40*r,ice},
            {4.045,r*.56,.28*r,snow},{4.072,r*.29,.16*r,snow}})
    end
end

-- Reassign the ninth template to the carved arch. Four native facets give
-- the small garden crystals a two-tone ridge, even at the lowest quality.
local carving=require(script.Parent:WaitForChild("PlazaCarving"))
local function crystal(env,f,size,color)
    local host
    for _,j in {-1,1} do
        for _,k in {-1,1} do
            local h=k==1 and .65 or .35
            local pose=f*F(j*size.X*.25,size.Y*(.35+k*h*.5),0)*R(0,-j*math.pi*.5,k>0 and 0 or math.pi)
            local tint=if j==k then color else color:Lerp(shade,.38)
            host=env.part("Crystal facet",pose,size.Z*.71,size.Y*h,size.X*.5,tint,M.Neon,"WedgePart",false)
        end
    end
    return host
end

local function light(host,tint,range,power)
    local glow=Instance.new("PointLight")
    glow.Color,glow.Range,glow.Brightness=tint,range,power
    glow.Shadows=false
    glow.Parent=host
end

-- Borrow the twelve existing aisle lamps for broad reflected light. The two
-- higher rows also receive short angled keys, aimed inward from the aisle.
-- No new hosts, new view-dependent work, or changes to a display model.
local function galleryLight(root,base,sky,settings,own)
    local touch=game:GetService("UserInputService").TouchEnabled
    local saved,keys={},{}
    own(function()
        for _,attachment in keys do attachment:Destroy() end
        for point,old in saved do
            if point.Parent then
                point.Color,point.Range,point.Brightness,point.Shadows=old[1],old[2],old[3],old[4]
            end
        end
    end)
    -- Preserve the field's sun side and latitude. Lift the sun above the
    -- entrance arcade so the gate casts a shorter diagonal on the paving.
    settings.ClockTime=if sky.ClockTime<12 then 9.10 else 14.90
    local scanned=0
    for _,host in root:GetChildren() do
        if host.Name~="High window" then continue end
        local point=host:FindFirstChildOfClass("PointLight")
        if not point then continue end
        local delta=host.CFrame.Position-base.Position
        local side=if delta.X<0 then -1 else 1
        local inner=math.abs((delta-V(side*48,0,-7.5)):Dot(host.CFrame.RightVector))<40.5
        local tier=if delta.Y>42 then 3 elseif delta.Y>23 then 2 else 1
        local warm=side<0
        saved[point]={point.Color,point.Range,point.Brightness,point.Shadows}
        -- Warm limestone reflects honey light. The violet wing uses a bluer
        -- fill, keeping the stronger amethyst on the existing display jewels.
        point.Color=if warm then C(255,213,166) else C(181,195,255)
        point.Range=if tier==1 then 49 elseif tier==2 then 48 else 45
        point.Brightness=if tier==1 then 2.36 elseif tier==2 then 1.92 else 2.24
        point.Shadows=not touch and tier==1 and inner
        if tier>1 and (not touch or inner) then
            local mount=Instance.new("Attachment")
            table.insert(keys,mount)
            mount.Name="Gallery key"
            local sweep=side*(if inner then 1 else -1)
            local aim=if tier==2 then V(.61*sweep,-.87,-.58) else V(.73*sweep,-.80,-.42)
            local origin=V(0,0,0)
            if not warm then
                -- The inner Pass lamp was aimed past the Marshal toward the centre.
                -- Cross the armour from the aisle, keeping the point above for edge light.
                if tier==2 then
                    origin=V(0,-3,4.5)
                    aim=origin+V(-2.25*sweep,-7,-9.5)
                else
                    origin=V(0,-1,4)
                    aim=origin+V(7*sweep,-11,-6)
                end
            end
            mount.CFrame=CFrame.lookAt(origin,aim)
            local beam=Instance.new("SpotLight")
            beam.Name="Carved gallery light"
            beam.Face=Enum.NormalId.Front
            beam.Color=if warm then C(255,233,195) else C(202,231,255)
            beam.Angle=if tier==2 then 112 else 104
            beam.Range=if tier==2 then 36 else 31
            beam.Brightness=if tier==2 then 3.12 else 3.46
            beam.Shadows=false
            beam.Parent=mount
            mount.Parent=host
        end
        scanned+=1
        if scanned==12 then break end
    end
end

return function(env,base)
    env.mesh("Solstice lamp",lamp)
    env.mesh("Gallery carving",carving)
    -- One cut stone kit for both main arches and the wider outer bays.
    for _,s in {-1,1} do
        local front=base*F(s*48,0,-7.5)*R(0,-s*math.rad(35),0)
        local tint=if s<0 then C(255,242,223) else C(198,187,244)
        -- Raised watch spires tie both ends of the arch to the valley keeps.
        local hall=front*F(s*40.5,0,0)
        for _,p in {{84,22,53},{-84,129,85},{84,129,85},{0,143,97}} do
            local scale=p[1]==0 and 1.43 or 1.07
            local f=hall*F(s*p[1],p[3]+2,-p[2])*R(0,.393,0)
            env.put("Signal keep",f,V(scale,scale,scale),tint,M.Limestone,true)
        end
        -- Framing is above the three unobstructed display rows.
        env.put("Gallery carving",front*F(s*74,27,0),V(1.365,.49,1),tint,M.Limestone,true)
        env.put("Gallery carving",front*F(0,27,0),V(1,.49,1),tint,M.Limestone,true)
        for _,d in {38,74,110} do
            local y=53+32*(d-19)/110+13.1
            env.put("Gallery carving",hall*F(0,y-35,-d),V(2.34,.985,1.44),tint,M.Limestone,true)
        end
        -- A snowy lower garden extends behind the arrival parapet,
        -- outside every spawn slot, including both rear corner approaches.
        for k=0,3 do
            local x=97+k*28
            local drift=base*F(s*x,0,99+1.8*math.sin(k*2))*R(0,.23*s,0)
            env.put("Scree",drift,V(4.8,1.48,3.51),nil,M.Rock,true)
            env.put("Cornice",drift*F(0,2.62,0),V(4.82,1.32,3.23),nil,M.Snow,true)
            env.put("Layered fir",drift*F(6*s,1,1),V(.77,.48+.09*k,.77),nil,nil,true)
            env.put("Blue spruce",drift*F(-6*s,1,-2),V(.45,.37,.45),nil,nil,true)
        end
        for k=1,5 do
            local x=86+17*k
            env.put("Solstice lamp",base*F(s*x,3.25,96),V(1.25,1.25,1.25),nil,M.Metal,true)
            env.part("Glazed lantern",base*F(s*x,6.93,96),1.58,1.76,1.58,amber,M.Neon,"Part",false)
        end
        -- The alpine rampart runs below the boundary so the building has
        -- a foundation when seen from either end of the valley.
        for j=0,5 do
            local yaw=.09*math.sin(2.83*j)
            env.put("Rock shelf",base*F(s*(228+8*math.cos(j*4.86)),-39,-112+j*44)*R(0,yaw,0),V(63,44+6*math.sin(j),61),nil,M.Rock,false)
            env.put("Rock shelf",base*F(s*(21+42*j),-46,140+6*math.sin(j))*R(0,yaw,0),V(72,42,54),nil,M.Rock,false)
            env.put("Wind pine",base*F(s*(212+4*math.cos(j)),0,-66+35*j),V(1.26,2.43+.93*math.sin(j),1.26),nil,nil,true)
        end
        for k=1,4 do
            local f=base*F(s*45*k,0,119)*R(0,.31*s,0)
            env.put("Cornice",f,V(7.3,.71,6.3),nil,M.Snow,false)
        end
        -- Cover the exposed marble beyond the parapet. The thin snow bed
        -- joins the rock crowns to the existing outer drifts at Z 119.
        if s<0 then
            env.part("Arrival snow bed",base*F(0,-.18,117.5),182,.62,40,C(212,225,245),M.Snow,"Part",false)
            -- Bridge the opening between the two outermost snow fans.
            env.put("Cornice",base*F(2,-.09,126)*R(0,-.19,0),V(4.26,.37,4.15),nil,M.Snow,false)
        end
        -- Keep every shelf below the parapet cap and behind the lamps.
        -- Reuse WinterArt's faceted ledge and the snow already on its rim.
        for k=0,1 do
            local x=22.5+45*k
            local height=2.38+.34*k+.12*s
            local ledge=base*F(s*x,-.47,107.9+.35*k)
            env.put("Rock shelf",ledge,V(52,height,15.3),C(232,240,255),M.Rock,false)
        end
        for _,j in {-1,1} do
            local x=j*(j==s and 22 or 20)
            local f=front*F(x,50.18,-.61)
            env.put("Cornice",f*F(j*6,0,.25),V(.99,.61,.68),nil,M.Snow,true)
            env.put("Cornice",f*F(-j*7,0,.55),V(.84,.38,.57),nil,M.Snow,true)
            for k=0,3 do
                local vine=f*F(j*(8.42+.49*math.cos(k*2.1)),-k*1.30,.52)*R(math.pi,.6*k,.16*j)
                local scale=1.26-.14*k
                env.put("Bracken",vine,V(scale*.86,scale*1.31,scale*.77),C(154,200,152),nil,true)
            end
        end
    end
    -- Same origin as PlazaGarden. Keep the first spawn row at +44 clear.
    local beds=base*F(0,0,-1.6)
    for _,s in ipairs({-1,1}) do
        local f=beds*F(s*16.34,0,41.96)*R(0,-.085*s,0)
        env.put("Solstice lamp",f,one,nil,M.SmoothPlastic,true)
        local pane=env.part("Honey glass",f*F(0,2.945,0),1.30,1.354,1.30,
            C(255,191,90),M.Neon,"Part",false)
        -- Recessed frame around four warm, diamond-cut centres.
        for i=0,3 do
            local face=f*R(0,i*math.pi*.5,0)
            env.part("Wick",face*F(0,2.89,.657)*R(0,0,math.pi*.25),
                .675,.675,.023,C(255,235,167),M.Neon,"Part",false)
        end
        light(pane,C(255,196,116),14.8,2.06)

        -- Root each cluster in the bed's outcrop. Keep brighter facets facing
        -- the arrival camera, with the smaller crystals growing out to the sides.
        local bed=beds*F(s*16.8,1.10,30.5)
        local warm=s<0
        local tint=warm and C(255,194,100) or C(174,115,255)
        local edge=warm and C(255,225,168) or C(206,163,255)
        local focus=crystal(env,bed*R(.013,s*.19,-s*.043),
            V(1.11,3.32,1.11),tint)
        crystal(env,bed*F(.24*s,.21,.13)*R(.057,.73,-s*.33),
            V(.71,1.93,.71),edge)
        crystal(env,bed*F(-.24*s,.12,.23)*R(.11,.29,s*.31),
            V(.80,2.16,.80),tint)
        crystal(env,bed*F(-.07*s,.29,.35)*R(.30,-.31,s*.13),
            V(.54,1.28,.54),edge)
        light(focus,warm and C(255,170,79) or C(155,142,255),10.7,1.76)
    end

    -- No extra post effects. Preserve the game's bloom, grade and frame-left
    -- sun while opening the shaded galleries and separating the far ridges.
    env.lighting({
        GlobalShadows=true,ShadowSoftness=.21,
        Brightness=3.54,ExposureCompensation=-.36,
        ColorShift_Top=C(91,52,23),ColorShift_Bottom=C(7,11,22),
        Ambient=C(53,56,76),OutdoorAmbient=C(94,110,148),
        EnvironmentDiffuseScale=.27,EnvironmentSpecularScale=.35,
    },galleryLight)
    return true
end
