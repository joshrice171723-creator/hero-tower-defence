-- The outdoor plaza and temporary match draft share the same stone kit.
-- +Z faces arrivals. No field geometry, Lighting overrides or remote assets.
local layout=require(game:GetService("ReplicatedStorage").Shared.HubLayout)
local Tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local pricesModule=script.Parent:FindFirstChild("ShopPrices")
local prices=pricesModule and require(pricesModule)
local Environment=require(script.Parent:WaitForChild("PlazaEnvironment"))
local A={}
local F,R,V,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local M=Enum.Material
local pi=math.pi
local chalk,sand,shadow=rgb(230,213,180),rgb(180,159,139),rgb(91,86,103)
local ink,night,slate=rgb(28,33,56),rgb(48,52,80),rgb(85,98,126)
local gilt,bronze,ivory=rgb(231,176,87),rgb(144,93,46),rgb(255,246,218)
local warm=rgb(255,201,121)
local wings={
    {name="LIGHT",cloth=rgb(147,54,28),stone=rgb(202,169,129),fire=rgb(255,179,53),glass=rgb(255,232,170)},
    {name="DARK",cloth=rgb(64,34,112),stone=rgb(122,118,159),fire=rgb(183,120,255),glass=rgb(205,189,255)},
}
local function buildPart(parent,hits)
    return function(name,at,w,h,d,tint,material,target)
        local wedge=name=="Alpine wedge" or name=="Paving wedge"
        local p=Instance.new(wedge and "WedgePart" or "Part")
        if name=="Inlaid roundel" then p.Shape=Enum.PartType.Cylinder end
        p.Name,p.Size,p.CFrame=name,V(w,h,d),at
        p.Anchored,p.CanCollide,p.CanTouch=true,false,false
        p.CanQuery=target~=nil
        if target and hits then hits[p]=target end
        p.Material,p.Color=material or M.Limestone,tint
        p.CastShadow=p.Material~=M.Neon and math.min(w,h,d)>.45
        p.Parent=parent
        return p
    end
end

local function light(p,tint,range,power,shadows)
    local l=Instance.new("PointLight")
    l.Color,l.Range,l.Brightness,l.Shadows=tint,range,power,shadows==true
    l.Parent=p
end
local function face(p,w,h,distance)
    local g=Instance.new("SurfaceGui")
    g.Face=Enum.NormalId.Back
    g.Adornee=p
    g.Enabled=true
    g.AlwaysOnTop=false
    g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    g.CanvasSize=Vector2.new(w,h)
    g.LightInfluence,g.MaxDistance,g.Active=0,distance or 180,false
    g.Parent=p
    return g
end
local function title(g,y,h,text,tint,font,x,width,align)
    local l=Instance.new("TextLabel")
    l.Name="Inscription"
    l.Position=UDim2.fromScale(x or .035,y)
    l.Size=UDim2.fromScale(width or .93,h)
    l.Font=font or Enum.Font.GothamBold
    l.TextXAlignment=align or Enum.TextXAlignment.Center
    -- The old labels could collapse to the default font size on a large
    -- canvas. Size permanent inscriptions explicitly. Let changing strings
    -- fit their own cell, setting TextScaled last so wrapping cannot reset it.
    l.TextColor3=tint
    l.TextTransparency=0
    l.BackgroundTransparency=1
    l.Text=text
    local variable=text=="" or text=="PRACTICE" and y==.18 or text=="Tap to spar"
    local size=math.min(96,g.CanvasSize.Y*h*.94)
    if #text>0 then size=math.min(size,g.CanvasSize.X*(width or .93)/(.73*#text)) end
    l.TextSize=math.max(10,math.floor(size))
    l.TextWrapped=false
    l.TextScaled=variable
    l.Parent=g
    return l
end

local function cartouche(b,f,w,h,target)
    b("Carved frame",f,w+.84,h+.84,1,bronze,M.Metal,target)
    b("Gold leaf",f*F(0,0,.42),w+.36,h+.36,.3,gilt,M.Metal,target)
    local p=b("Enamel",f*F(0,0,.64),w,h,.26,ink,M.Slate,target)
    for _,sign in {-1,1} do
        b("Clasp",f*F(sign*(w*.5+.14),0,.81)*R(0,0,pi/4),.84,.84,.3,gilt,M.Metal,target)
    end
    return face(p,math.round(w*19),math.round(h*19),220)
end

local function pier(b,f,height,tint)
    b("Ashlar pier",f*F(0,height*.5,0),3.6,height,4,tint,M.Limestone,false)
    b("Socle",f*F(0,1.1,0),5.1,2.2,5.4,shadow,M.Slate)
    b("Abacus",f*F(0,height-.75,0),5.6,1.5,5.6,chalk)
    for _,y in {2.4,height-2} do
        b("Collar",f*F(0,y,0),4.5,.52,4.8,gilt,M.Metal)
    end
    for _,s in {-1,1} do
        b("Fluting",f*F(s*1.36,height*.5,2),.5,height-5,.5,chalk)
    end
end



local function banner(b,f,c)
    b("Pennant",f,4,10,.17,c.cloth,M.Fabric)
    b("Tail",f*F(0,-4.95,0)*R(0,0,pi/4),2.82,2.82,.16,c.cloth,M.Fabric)
    b("Rod",f*F(0,5,0),5,.38,.37,gilt,M.Metal)
    for _,s in {-1,1} do
        b("Braid",f*F(s*1.77,0,.12),.11,9.96,.08,gilt,M.Metal)
    end
    b("Crest",f*F(0,0,.18)*R(0,0,pi/4),1.84,1.84,.18,gilt,M.Metal)
    b("Facet",f*F(0,0,.31)*R(0,0,pi/4),1.14,1.14,.16,c.glass,M.Neon)
end
local function lantern(b,f,tint,lit)
    b("Lantern foot",f*F(0,-1,0),1.6,.46,1.6,bronze,M.Metal)
    local flame=b("Flame",f,1.1,1.65,1.1,tint,M.Neon)
    b("Hood",f*F(0,1,0),1.55,.43,1.55,bronze,M.Metal)
    b("Finial",f*F(0,1.46,0)*R(0,0,pi/4),.62,.62,.62,gilt,M.Metal)
    if lit then light(flame,tint,19,2.3) end
end

local function chapel(b,base,c,pitch)
    -- A dark recess protects the contrast around the luminous figures.
    b("Recess",base*F(0,26,0),157,56,2,night,M.Brick,false)
    b("String course",base*F(0,44,1),157,1.7,2,sand)
    for i=-2,2 do
        local f=base*F(i*(pitch or 30),0,1)
        local cap=41-2*math.abs(i)
        b("Velvet",f*F(0,cap-12,.27),18,30,.5,c.cloth,M.Fabric)
        for _,s in {-1,1} do
            b("Jamb",f*F(s*10,20,.82),1.1,37,1.8,c.stone)
            b("Gable",f*F(s*5,cap+6,.98)*R(0,0,-s*.56),12.6,1.15,1.5,gilt,M.Metal)
        end
        for j=-1,1 do
            local h=9-math.abs(j)*3
            b("Tracery",f*F(j*3,cap-1+h/2,.7),1.4,h,.28,c.glass,M.Neon).Transparency=.32
        end
    end
end

-- The field's fortified courts stay intact. This set belongs to the draft
-- folder and leaves with it, before any combat or repick frame.
function A.court(parent,side)
    local b=buildPart(parent)
    local f=F(side==1 and -224 or 8,0,-260)
    local c=wings[side]
    chapel(b,f*F(0,0,-58.8),c)
    b("Canopy",f*F(0,54,0),159,2,120,night,M.WoodPlanks)
    b("Carpet",f*F(0,.245,10),88,.12,88,c.cloth,M.Fabric)
    b("Aisle",f*F(0,.32,10),17,.08,88,night,M.Fabric)
    for _,s in {-1,1} do
        b("Selvedge",f*F(s*8,.38,10),.24,.06,88,gilt,M.Metal)
        local wall=f*F(s*78,0,0)
        b("Wall",wall*F(0,24,0),2,50,120,slate,M.Brick)
        for _,z in {-46,-15,17,48} do
            local frame=wall*F(-s*2,0,z)*R(0,-s*pi/2,0)
            pier(b,frame,40,c.stone)
            banner(b,frame*F(0,20,2.6),c)
            lantern(b,frame*F(0,9,3.7),c.glass,z==-15)
        end
    end
    for _,z in {-38,-11,14} do
        b("Tie beam",f*F(0,52,z),154,2,3,gilt,M.Wood)
    end
    for _,x in {-52,0,52} do
        local p=b("High light",f*F(x,25,-16),.2,.2,.2,c.glass,M.Neon)
        p.Transparency=1
        light(p,c.glass,46,1.95)
    end
end

-- Public court. All positions here are in studs relative to the social origin.



local function mountain(b,base)
    -- All ledges are beyond the northern walk limit. The ridge immediately
    -- behind the title stays in cool shade, with snow along the skyline.
    local snow,ice=rgb(222,233,252),rgb(155,185,224)
    local dusk,basalt=rgb(90,106,144),rgb(61,74,105)
    -- Local +Z is the high end of a Roblox wedge. Both halves share a summit.
    local function peak(top,left,right,h,depth,a,c,material)
        for _,s in {-1,1} do
            local run=s<0 and left or right
            b("Alpine wedge",top*F(s*run*.5,-h*.5,0)*R(0,-s*pi/2,0),
                depth,h,run,s<0 and a or c,material)
        end
    end
    for _,p in {
        {-119,194,291,109,107,41,-.23},
        {55,247,285,152,114,64,.12},
        {-26,210,255,124,107,28,-.11},
        {123,206,237,87,96,50,.28},
    } do
        local f=base*F(p[1],p[2],-p[3])*R(0,p[7],0)
        local h=p[2]-44
        peak(f,p[4],p[5],h,31,dusk,basalt,M.Rock)
        peak(f,p[4]*p[6]/h,p[5]*p[6]/h,p[6],32,snow,ice,M.Snow)
        -- Forward spur cuts an uneven lower edge into the snowfield.
        peak(f*F(-4,-p[6]*.49,16)*R(0,-.21,0),
            p[4]*.32,p[5]*.49,h*.64,14,rgb(114,133,167),basalt,M.Rock)
    end

    -- The left crossing descends into the valley. The upper crossing ends
    -- at a lit watchtower, with clear sky under the spans.
    for _,s in {-1,1} do
        local f=base*F(s*79,s<0 and 108 or 154,s<0 and -186 or -217)
            *R(0,-s*.24,s*.086)
        b("Viaduct",f,75,5,9,dusk,M.Brick)
        b("Parapet",f*F(0,3,0),76,1.45,10,snow,M.Snow)
        for k=0,3 do
            local pier=f*F(24*k-36,0,0)
            b("Bridge pier",pier*F(0,-31,0),5,62,8.8,dusk,M.Brick)
            for _,j in {-1,1} do
                if (k==0 and j<0) or (k==3 and j>0) then continue end
                b("Alpine wedge",pier*F(6.5*j,-6,0)*R(0,-j*pi/2,pi),
                    8.6,8,12,dusk,M.Brick)
            end
        end
    end
    local tower=base*F(73,155,-216)*R(0,-.24,0)
    b("Watchtower",tower*F(0,2,0),13,28,13,slate,M.Brick)
    b("Battlement",tower*F(0,16,0),16,2.5,16,snow,M.Snow)
    for _,s in {-1,1} do
        b("Window",tower*F(s*3,9,6.54),2.2,7,.2,warm,M.Neon)
    end
    peak(tower*F(0,29,0),8,8,12,14,dusk,basalt,M.Slate)

    -- Rock shelves overlap in plan and height so the bridge feet terminate
    -- in stone. The gap over the right shelf exposes the cascade from spawn.
    for _,p in {
        {-108,122,195,53,.12},{-42,105,192,32,-.19},{-8,88,177,59,.074},
        {45,121,191,62,.17},{95,156,204,52,-.09},{-82,79,151,64,-.2},
        {-37,65,146,54,.12},{30,64,148,51,-.15},{86,83,148,52,.22},
    } do
        local f=base*F(p[1],p[2],-p[3])*R(0,p[5]*1.6,p[5])
        b("Escarpment",f*F(0,-68,0),p[4],136,32,dusk,M.Rock)
        b("Snow shelf",f,p[4]+1,2.4,33,snow,M.Snow)
        b("Rock face",f*F(-p[4]*.16,-45,11)*R(0,.39,-.13),
            p[4]*.52,77,17,slate,M.Rock)
    end

    local falls=base*F(59,123,-161)
    for j=-3,3 do
        local f=falls*F(j*3.05,-33,1.2*math.cos(j*2))*R(-.087,0,j*.022)
        b("Cascade",f,3.6,69-1.25*math.abs(j),3,
            j%2==0 and rgb(126,187,236) or snow,M.Ice).Transparency=.14
    end
    b("Crest foam",falls*F(0,.4,-2),22,2.5,13,snow,M.Snow)
    b("Spray",falls*F(0,-64,6),25,4,13,ice,M.Ice)

    for _,p in {
        {-80,84,143,25},{-70,81,141,18},{-59,77,142,27},
        {-45,66,140,18},{32,119,179,16},
        {41,121,179,21},{69,78,136,21},{78,81,139,29},
    } do
        local h=p[4]
        local f=base*F(p[1],p[2]-3,-p[3])*R(0,.21,0)
        peak(f*F(0,h*.75,0),h*.28,h*.28,h*.75,6,rgb(41,75,82),rgb(25,53,66),M.Grass)
        peak(f*F(0,h,0),h*.22,h*.22,h*.63,6.2,rgb(54,91,94),rgb(39,63,80),M.Grass)
    end
end


local function garden(b,base,s)
    -- Seven keyed stones trace each bed. Leave the arrival rows clear.
    local first
    for i=0,6 do
        local a=(i-3)*.247
        local f=base*F(s*(24.6-11.2*math.cos(a)),0,34.4-11.2*math.sin(a))*R(0,-s*a,0)
        first=first or f
        b("Kerbstone",f*F(0,.48,0),1.16,.96,2.79,i%3==1 and sand or rgb(163,144,128),M.Brick)
        b("Bullnose",f*F(0,1.045,0),1.46,.25,2.75,i%3==0 and chalk or rgb(215,195,166))
        b("Snowbank",f*F(s*3.28,.49,0)*R(.065*math.cos(i),0,s*.1),5.36,1.08,2.88,ivory,M.Snow)
        if i%2==0 then
            local h=1.55+.55*math.cos(i*2.3+s)
            local rock=f*F(s*3.1,1.26,.34)*R(.27*math.sin(i+1),i*.79+s*.22,s*.32)
            b("Glacial rock",rock,3.4,h,2.46,i%4==0 and slate or shadow,M.Rock)
            b("Snow shelf",rock*F(0,h*.48,0),3.14,.38,2.3,rgb(227,234,249),M.Snow)
        else
            local bush=f*F(1.77*s,1.38,0)
            for j=-1,1 do
                local leaf=bush*F(s*.37*math.abs(j),.12-j*.08,j*.93)*R(j*.51,i*.79+j,.58*s)
                b("Juniper",leaf,1.26,1.76-.4*math.abs(j),1.28,
                    j==0 and rgb(41,87,65) or rgb(70,115,69),M.Grass)
            end
            b("Winter bloom",bush*F(-.39*s,.71,.36)*R(.37,.4,.48),.41,.48,.56,warm,M.SmoothPlastic)
        end
    end
    -- Caged lanterns face the arriving player and light the nearest snow and stone.
    local f=first*R(0,-s*.741,0)
    b("Lantern pier",f*F(0,.83,0),2.2,1.66,2.2,sand,M.Brick)
    b("Pier cap",f*F(0,1.77,0),2.48,.28,2.48,chalk)
    b("Lantern sill",f*F(0,2.01,0),1.83,.24,1.83,bronze,M.Metal)
    local lamp=b("Amber glass",f*F(0,2.91,0),1.34,1.61,1.34,rgb(255,218,139),M.Neon)
    for _,x in {-1,1} do
        for _,z in {-1,1} do
            b("Lantern mullion",f*F(.69*x,2.91,.69*z),.15,1.72,.15,bronze,M.Metal)
        end
    end
    b("Lamp hood",f*F(0,3.79,0),1.89,.23,1.89,bronze,M.Metal)
    b("Hood step",f*F(0,3.97,0),1.26,.18,1.26,gilt,M.Metal)
    b("Acorn",f*F(0,4.22,0)*R(0,0,pi/4),.43,.43,.45,bronze,M.Metal)
    light(lamp,warm,18,3.1)
end

local function paving(b,base)
    -- A diagonal bond tapers into smaller setts near the arrival. Vary the
    -- joints, rock and colour deterministically so every client agrees.
    local field=base*F(0,0,34)*R(0,.31,0)
    local breaks={-45,-36,-27,-19,-12,-7,-2,2.25,5.75,9,12.5,16,19,22.5,26}
    local counts={6,6,6,6,5,5,5,5,5,5,4,3,3,2}
    local widths={94,90,84,78,69,60,51,44,39,34,30,24,18,14}
    local colours={rgb(157,146,144),rgb(145,137,139),rgb(147,144,154),rgb(164,154,145),rgb(131,130,143)}
    for i,count in counts do
        local z=(breaks[i]+breaks[i+1])*.5
        local start=-z*.32-widths[i]/2
        local step=widths[i]/count
        local left=start
        for j=1,count do
            local right=start+step*(j+(j==count and 0 or .27*math.sin(i*5.1+j*2.13)))
            local tone=colours[1+(i*i+3*j+i*j)%#colours]
            b("Flagstone",field*F((left+right)*.5,.006,z),right-left-.08,.066,breaks[i+1]-breaks[i]-.082,
                tone,(i+2*j)%4==0 and M.Cobblestone or M.Pavement)
            left=right
        end
    end
    -- Native thin cylinders form the flush inlay. The paired wedges meet
    -- along each ray, with a pale sunlit facet and a darker brass facet.
    local centre=base*F(0,0,20)
    local function disc(d,y,tint,material)
        b("Inlaid roundel",centre*F(0,y,0)*R(0,0,pi/2),.05,d,d,tint,material)
    end
    disc(24,.03,rgb(98,79,64),M.Metal)
    disc(23.44,.043,rgb(205,161,94),M.Metal)
    disc(21.85,.056,night,M.Slate)
    disc(20.98,.069,rgb(94,88,100),M.Marble)
    for k=0,7 do
        local major=k%2==0
        local len,w=major and 8.45 or 5.54,major and 1.96 or 1.36
        local f=centre*R(0,pi*k/4,0)
        for _,side in {-1,1} do
            local ray=f*F(side*w*.5,major and .101 or .085,1.46+len*.5)*R(0,pi,side*pi/2)
            b("Paving wedge",ray,.048,w,len,side==1 and rgb(255,223,138) or rgb(203,133,58),M.Metal)
        end
    end
    disc(5.1,.116,gilt,M.Metal)
    disc(3.9,.13,rgb(255,231,163),M.Marble)
    local shift=layout.gardenShift
    for _,s in {-1,1} do garden(b,base*F(s*shift.outward,0,shift.arrival),s) end
end

local function spire(b,f,c,h,play)
    -- Four tapered facets meet on a single waist. The foot sinks into the snow.
    local lightWing=c==wings[1].fire
    local shade=lightWing and rgb(227,120,26) or rgb(102,46,194)
    local white=lightWing and ivory or rgb(234,209,255)
    for _,j in {-1,1} do
        for _,v in {-1,1} do
            local dy=v==1 and .61 or .39
            local p=f*F(j*h*.098,v*h*dy*.5,0)*R(0,-j*pi*.5,v>0 and 0 or pi)
            b("Alpine wedge",p,h*.26,h*dy,h*.196,j==v and c or shade,M.Neon,play)
        end
    end
    local stem=b("Crystal",f*F(0,-.045*h,.132*h)*R(0,0,pi/4),.135*h,.135*h,.1,white,M.Neon,play)
    light(stem,c,11,1.8)
end

local function heraldry(b,front,c,side)
    local day=side==1
    -- Upright glass sits inside the stepped roof, clear of the near cornice.
    local frame=front*F(0,62,1.8)
    local pane=day and rgb(247,164,58) or rgb(83,39,157)
    local trim=day and bronze or rgb(116,99,172)
    local rim=day and chalk or rgb(181,165,207)
    local cloth=day and rgb(184,103,26) or rgb(59,25,100)
    local function seal(f,r,depth,tint,mat)
        -- Native cylinders share the same primitive as the brass floor inlay.
        return b("Inlaid roundel",f*R(0,pi/2,0),depth,2*r,2*r,tint,mat)
    end
    local function badge(f,scale,ground)
        local gem
        if day then
            if scale<1 then
                for k=0,3 do
                    b("Solar ray",f*R(0,0,k*pi/4),.17,4.24,.1,c.glass,M.Neon)
                end
            else
                for k=0,7 do
                    local ray=f*R(0,0,k*pi/4)
                    local len=scale*(k%2==0 and 3.66 or 2.91)
                    for _,j in {-1,1} do
                        local t=ray*F(j*.32*scale,1.88*scale+len*.5,0)*R(0,-j*pi*.5,0)
                        b("Alpine wedge",t,scale*.38,len,scale*.64,j==1 and c.glass or c.fire,M.Neon)
                    end
                end
            end
            seal(f*F(0,0,.16*scale),2.24*scale,.4*scale,gilt,M.Metal)
            gem=seal(f*F(0,0,.36*scale),1.91*scale,.26*scale,c.glass,M.Neon)
        else
            -- The smaller inlaid pane sits slightly proud of the silver crescent.
            gem=seal(f,3.88*scale,.36*scale,c.glass,M.Neon)
            seal(f*F(1.11*scale,1.11*scale,.26*scale),3.36*scale,.22*scale,ground,M.Slate)
        end
        return gem
    end
    -- One stepped stone tympanum on the shared centerline of all three ranks.
    local ground=day and rgb(105,48,23) or rgb(44,22,91)
    seal(frame*F(0,0,-9),15.1,17,trim,M.Brick)
    seal(frame*F(0,0,-.5),14.1,1.4,pane,M.Neon)
    seal(frame*F(0,0,.09),13.45,.85,ground,M.Slate)
    for n=0,23 do
        local f=frame*R(0,0,n*pi/12)
        b("Archivolt",f*F(0,15.06,.12),3.88,2.37,2.54,n%3==0 and rim or c.stone,M.Limestone)
        b("Enamel border",f*F(0,13.78,.78),3.52,.41,.64,trim,M.Metal)
        if n%3==0 then
            b("Boss",f*F(0,15.14,1.48)*R(0,0,pi/4),1.22,1.22,.62,c.glass,M.Neon)
        end
    end
    for _,j in {-1,1} do
        local rake=frame*F(j*17,10.6,-7.4)*R(0,0,-j*.47)
        b("Pediment",rake,39,2,21,c.stone,M.Limestone)
        b("Rake flashing",rake*F(0,-1,10.4),39,.56,.81,trim,M.Metal)
        b("Snow mantle",rake*F(0,1.39,0),39,.82,21.34,ivory,M.Snow)
        b("Haunch",frame*F(j*19,-9,-9),14,6.6,20,c.stone,M.Brick)
        b("Cornice",frame*F(j*19,-5.47,-8.88),14.4,.92,20.65,rim,M.Limestone)
    end
    light(badge(frame*F(0,0,2.46),day and 2.25 or 2.63,ground),c.fire,30,3)
    local label=cartouche(b,front*F(0,46.4,4),26,5.4)
    local faction=title(label,.055,.86,c.name,c.glass,Enum.Font.Garamond,.015,.64)
    faction.TextScaled=true
    local shop=title(label,.245,.48,"HEROES",ivory,Enum.Font.GothamBold,.665,.32)
    shop.TextScaled=true
    shop.BackgroundColor3=day and rgb(67,37,26) or rgb(44,30,74)
    shop.BackgroundTransparency=0
    shop.BorderSizePixel=0
    -- Keep both standards outside the clear opening, on the tower faces.
    for _,j in {-1,1} do
        local out=j==(day and -1 or 1)
        local f=front*F(j*(out and 119 or 34.2)- (day and -40.5 or 40.5),35.8,out and 5.54 or -8.46)
        b("Rod",f*F(0,7.83,0),7.2,.4,.45,gilt,M.Metal)
        b("Pennant",f,5.98,15.52,.29,cloth,M.Fabric)
        b("Tail",f*F(0,-7.72,0)*R(0,0,pi/4),4.2,4.2,.25,cloth,M.Fabric)
        for _,v in {-1,1} do
            b("Braid",f*F(v*2.71,0,.18),.14,15.5,.09,day and gilt or rim,M.Metal)
        end

    end
end

-- The hall ridge, heraldry and every exhibit row share local u=40.5.
-- One mirrored arch replaces the two unequal front spans in the lobby only.
local function showcaseArch(b,axis,c,pale,dark,edge,glass,drift)
    local half=78.5
    local curve={{74,40.15},{68,41.65},{61,42.86},{53,43.88},{44,44.68},
        {34,45.31},{23,45.75},{12,46.01},{0,46.1}}
    b("Scotia",axis*F(0,47.23,1.87),157,1.44,2.52,dark,M.Brick)
    b("Drip moulding",axis*F(0,48.18,2.41),157,.61,2.74,pale,M.Limestone)
    b("Snow lip",axis*F(0,48.71,2.54),157.15,.57,3.13,drift,M.Snow)
    for k=-9,9 do
        b("Cornice ashlar",axis*F(k*8.25,47.45,3.18),8.12,.83,k%2==0 and .77 or .5,
            k%3==0 and pale or c.stone,M.Limestone)
    end
    for _,j in {-1,1} do
        local x,y=half,38.2
        for k,p in curve do
            local dx,dy=x-p[1],p[2]-y
            local len=math.sqrt(dx*dx+dy*dy)
            local mid,level=(x+p[1])*.5,(y+p[2])*.5
            local stone=axis*F(j*mid,level,0)*R(0,0,-j*math.atan2(dy,dx))
            b("Outer vault",stone*F(0,2.53,-7.12)*R(.30,0,0),len+.68,3.41,19.1,dark,M.Brick)
            b("Outer course",stone*F(0,.25,1.92),len-.11,2.94,k%2==0 and 2.68 or 2.37,
                k%3==1 and c.stone or pale,M.Limestone)
            b("Soffit ribbon",stone*F(0,-1.08,3.23),len+.12,.45,.64,edge,M.Metal)
            b("Recess course",stone*F(0,1.79,-2.76),len-.1,2.86,2.64,c.stone,M.Limestone)
            b("Intrados",stone*F(0,5.73,-15.18),len+.35,2.21,2.28,pale,M.Limestone)
            if level<45.4 then
                b("Spandrel",axis*F(j*mid,(level+48)*.5,-1),dx+.06,48-level,3.2,c.stone,M.Brick)
            end
            x,y=p[1],p[2]
        end
        -- Recess the spring back to the end wall. The existing inner gate
        -- tower sits 3.8 studs inboard and 14 studs farther back than the outer.
        local spring=axis*F(j*half,38.2,0)
        b("Springer",spring*F(0,3.91,-6),4.4,9.3,19.4,c.stone,M.Limestone)
        b("Spring fillet",spring*F(0,-.87,-6),4.62,.47,19.6,edge,M.Metal)
        local tab=axis*F(j*53,44.15,3.64)*R(0,0,pi/4)
        b("Brooch",tab,2.82,2.82,.84,dark,M.Slate)
        b("Brooch rim",tab*F(0,0,.46),2.15,2.15,.38,edge,M.Metal)
        b("Brooch jewel",tab*F(0,0,.73),1.19,1.19,.39,glass,M.Neon)
    end
    local key=axis*F(0,44.65,3.39)
    b("Shared spring",key,4.14,4.05,1.52,pale,M.Limestone)
    b("Shared fillet",key*F(0,-1.87,0),4.93,.48,1.86,edge,M.Metal)
    b("Shared jewel",key*F(0,-2.14,.82)*R(0,0,pi/4),1.54,1.54,.68,glass,M.Neon)
end

local function gallery(b,base,i,c,court)
    local s=i==1 and -1 or 1
    local front=base*F(s*layout.originX,0,-layout.originN)*R(0,-s*layout.yaw,0)
    -- Keep the high roof over the tiered displays.
    local lift=8
    local pale=i==1 and chalk or rgb(189,183,209)
    local dark=i==1 and rgb(133,100,81) or rgb(66,63,93)
    local edge=i==1 and gilt or rgb(177,150,223)
    -- Both bays share one clear span. The stair-facing stonework rises
    -- toward the rear so the vault follows the sloping line of sight.
    local porch=front*F(0,10.55,-3)
    b("Porch vault",porch*F(0,39.1,-8.3)*R(.34,0,0),64,2.55,19,c.stone,M.Brick)
    b("Snow coping",porch*F(0,40.44,-8.3)*R(.34,0,0),64.8,.48,19.4,ivory,M.Snow)
    for _,j in {-1,1} do
        if court then
            local x0,y0=32,j==s and 35.4 or 25.3
            for k,p in {{29.75,28.6},{25.55,31.25},{20.1,33.12},{13.95,34.48},{7.18,35.12},{0,35.34}} do
                local dx,dy=x0-p[1],p[2]-y0
                if j==s then p[2]=35.4+(p[2]-35.34)*.04 end
                local f=porch*F(j*(x0+p[1])*.5,(y0+p[2])*.5,0)*R(0,0,-j*math.atan2(dy,dx))
                local len=math.sqrt(dx*dx+dy*dy)
                -- Narrow recessed mortar gaps reveal a darker radial undercourse.
                b("Stone reveal",f*F(0,2.68,-6.5)*R(.32,0,0),len+.76,3.38,17.8,dark,M.Brick)
                b("Voussoir",f*F(0,.07,1.72),len-.12,2.65,k%2==0 and 1.72 or 1.47,
                    k%3==1 and pale or c.stone,k%3==0 and M.Slate or M.Limestone)
                b("Inner moulding",f*F(0,-1.17,2.47),len+.16,.39,.54,edge,M.Metal)
                b("Vault rib",f*F(0,5.68,-14.31),len+.7,2.52,2.84,pale,M.Limestone)
                x0,y0=p[1],p[2]
            end
        end
        -- Only the terminal walls reach grade at the front. Both standards
        -- and the paired lanterns follow these same end walls.
        local post=front*F(j*(j==s and 119 or 34.2),0,j==s and -2 or -16)
        b("Gate tower",post*F(0,19+lift/2,-4),7.5,38+lift,16,c.stone,M.Brick,false)
        b("Buttress",post*F(0,15+lift/2,4.7),6,30+lift,5.1,c.stone,M.Limestone,false)
        -- Carved blind lancet between the lantern bracket and the pennant.
        -- The projecting limestone frame encloses a recessed enamel field.
        local relief=post*F(0,15.64,7.25)
        local enamel=i==1 and rgb(104,58,34) or rgb(51,35,86)
        b("Pier reveal",relief*F(0,3.06,.04),4.92,6.1,.23,dark,M.Slate)
        b("Enamel tablet",relief*F(0,3.03,.145),3.82,5.62,.14,enamel,M.Marble)
        b("Lancet tympanum",relief*F(0,5.71,.09)*R(0,0,pi/4),3.38,3.38,.22,enamel,M.Marble)
        for _,v in {-1,1} do
            local jamb=relief*F(v*2.33,3,.21)
            b("Rebated jamb",jamb,.87,6.04,.87,pale,M.Limestone)
            b("Fluted arris",jamb*F(-v*.24,0,.46),.17,5.84,.15,edge,M.Metal)
            local gable=relief*F(v*1.17,7.09,.21)*R(0,0,-v*pi/4)
            b("Mitred brow",gable,3.89,.82,.91,pale,M.Limestone)
            b("Brow fillet",gable*F(0,-.21,.47),3.32,.15,.12,edge,M.Metal)
            b("Pier bead",post*F(v*2.29,4.3,7.32),.47,5.14,.36,pale,M.Marble)
        end
        b("Pier sill",relief*F(0,.22,.32),5.74,.52,1.13,edge,M.Metal)
        -- Use a single jewel instead of repeating the great hall insignia.
        local jewel=relief*F(0,3.68,.34)*R(0,0,pi/4)
        b("Pier bezel",jewel,2.05,2.05,.39,edge,M.Metal)
        b("Pier inlay",jewel*F(0,0,.23),1.41,1.41,.23,enamel,M.Slate)
        b("Inlaid crystal",jewel*F(0,0,.41),.89,.89,.26,c.glass,M.Neon)
        for _,height in {2.7,6.8,10.9} do
            b("Pier course",post*F(0,height,7.28),5.92,.19,.18,dark,M.Slate)
        end
        for _,y in {1.3,7.3,15.2,30.1+lift} do
            b("Stone course",post*F(0,y,4.7),6.48,.8,5.6,pale)
        end
        b("Capital",post*F(0,38.4+lift,-2),8.97,2.24,17.65,pale)
        b("Snow",post*F(0,39.68+lift,-2),9.25,.67,17.96,ivory,M.Snow)
        -- Stepped belfries break the long snowline, with a clear lantern bracket.
        local h=j==s and 8.8 or 6.6
        b("Belfry",post*F(0,39.86+lift+h*.5,-1.52),6.12,h,6.5,c.stone,M.Brick)
        b("Belfry cap",post*F(0,39.86+lift+h,-1.52),7.35,1.2,7.6,pale)
        b("Snow crest",post*F(0,40.62+lift+h,-1.52),7.75,.63,8.12,ivory,M.Snow)
        b("Spire niche",post*F(0,39.44+lift+h*.5,1.89),4.2,h-.85,.41,dark,M.Slate)
        spire(b,post*F(0,39.02+lift+h*.5,3.48),c.fire,h-.84)
        b("Bracket",post*F(0,14.83,8.26),.56,.61,3.3,bronze,M.Metal)
        lantern(b,post*F(0,13,9.26),i==1 and warm or c.glass,true)
        if court then
            b("Spandrel",porch*F(j*28.25,37,-4.8)*R(.29,0,0),
                10.6,6.6,11.6,c.stone,M.Brick)
        end
    end
    heraldry(b,front*F(s*40.5,0,0),c,i)

    if not court then
    local room=front*F(s*40.5,0,0)
    local marble=i==1 and rgb(194,167,138) or rgb(139,139,172)
    local recess=i==1 and rgb(66,40,38) or rgb(36,27,67)
    local height=0
    for flight,r in layout.stairs do
        local nextFlight=layout.stairs[flight+1]
        local finish=nextFlight and nextFlight.start or 129
        local start=r.start+12
        height+=r.rise
        for k=1,12 do
            local y=height-r.rise+k*r.rise/12
            b("Marble stair",room*F(0,y-.57,-r.start-k+.5),157,1.14,1,
                k==12 and pale or k%4==0 and c.stone or marble,M.Marble)
        end
        b("Terrace",room*F(0,height-.6,-(start+finish)*.5),157,1.2,finish-start,marble,M.Marble)
        b("Landing band",room*F(0,height-.47,-start+1.03),156.8,.82,.16,dark,M.Slate)
        b("Guiding seam",room*F(0,height-.28,-start+1.13),156.6,.14,.08,c.fire,M.Neon)
    end

    -- A continuous barrel climbs above the two terraces. Every transverse
    -- arch spans the entire room, with its weight carried by the end walls.
    local pitch=math.atan2(32,110)
    local run=math.sqrt(110*110+32*32)
    local roof=room*F(0,69,-74)*R(pitch,0,0)
    local vault=i==1 and rgb(133,97,76) or rgb(70,62,103)
    local soffit=i==1 and rgb(95,64,53) or rgb(44,38,77)
    local snowcap=rgb(218,228,245)
    local curve={{70,5},{56,9},{39,12},{20,13.5},{0,14}}
    for _,j in {-1,1} do
        local a,h=78.5,0
        for n,point in curve do
            local x,y=point[1],point[2]
            local dx,dy=a-x,y-h
            local mid,level=(a+x)*.5,(h+y)*.5
            local rise=dy*math.cos(pitch)
            local span=math.sqrt(dx*dx+rise*rise)
            local panel=roof*F(j*mid,level*math.cos(pitch),-level*math.sin(pitch))
                *R(0,0,-j*math.atan2(rise,dx))
            b("Vault shell",panel,span+.39,2.2,run+1.75,n%2==0 and vault or soffit,M.Brick)
            b("Snow mantle",panel*F(0,1.34,0),span+.29,.56,run+1.87,snowcap,M.Snow)
            for _,z in {-36,0,36} do
                local truss=panel*F(0,-1.98,z+level*math.sin(pitch))
                b("Stone arch rib",truss,span+1.01,2.9,3.1,c.stone,M.Limestone)
                b("Bronze intrados",truss*F(0,-1.54,0),span+.34,.35,1.62,edge,M.Metal)
            end
            -- The ends are closed with actual sloping stone, above the
            -- entrance sightline and above the rear wall respectively.
            for _,endAt in {{19,53},{128,85}} do
                local gable=room*F(j*mid,endAt[2],-endAt[1])
                b("Gable block",gable*F(0,h*.5-.94,0),dx,h+1.88,2.14,vault,M.Brick)
                b("Alpine wedge",gable*F(0,level,0)*R(0,-j*pi/2,0),2.14,dy,dx,vault,M.Brick)
            end
            a,h=x,y
        end
    end
    b("Ridge beam",roof*F(0,14*math.cos(pitch)-1.78,-14*math.sin(pitch)),3.2,1.87,run,bronze,M.Metal)
    for _,x in {-38,119} do
        local wall=front*F(s*x,0,-74)
        b("Stone flank",wall*F(0,26.5,0),2.8,53,110,c.stone,M.Brick,false)
        b("Alpine wedge",wall*F(0,69,0)*R(0,pi,0),2.8,32,110,c.stone,M.Brick,false)
        local inside=wall*R(0,(x<0 and s or -s)*pi/2,0)
        local ledge=inside*F(0,66,1.64)*R(0,0,(x<0 and s or -s)*pitch)
        b("Spring ledge",ledge,run,2.51,2.9,pale,M.Limestone)
        b("Spring fillet",ledge*F(0,-1.56,.17),run,.61,2.98,edge,M.Metal)
        -- Shallow engaged corbels, with no posts on the viewing floor.
        for _,z in {-36,0,36} do
            local level=69-z*math.sin(pitch)
            local post=wall*F(0,level,z*math.cos(pitch))*R(0,(x<0 and s or -s)*pi/2,0)
            b("Springer",post*F(0,-5,2),6.2,3.4,4.2,dark,M.Limestone)
            b("Haunch",post*F(0,-10,1.85),4.32,8,2.8,vault,M.Brick)
            b("Wall fillet",post*F(0,-14,1.83),4.82,.8,3.3,edge,M.Metal)
            local lamp=post*F(0,-18,2.03)
            b("Sconce niche",lamp,3.38,7.7,1.18,soffit,M.Slate)
            local pane=b("Sconce lens",lamp*F(0,0,.72),1.47,5.43,.41,c.glass,M.Neon)
            b("Sconce base",lamp*F(0,-3.65,.1),3.65,.71,1.74,edge,M.Metal)
            light(pane,c.fire,23,1.42)
        end
    end

    -- Five equal shrines follow the authoritative Legendary row at depth
    -- 105. Even the forwardmost impost is behind the figures and plinths.
    b("Apse",room*F(0,42.5,-128),158,85,2,night,M.Brick,false)
    b("Rear frieze",room*F(0,83.8,-126),153,3,3,c.stone,M.Limestone)
    b("Cornice",room*F(0,82.14,-125.5),153,.56,3.4,edge,M.Metal)
    local bay=18.5
    local spring=65
    for k=0,5 do
        local shaft=room*F(s*(k-2.5)*bay,0,-124.7)
        -- Reuse exactly three camera stops as structural stone shafts.
        local camera=nil
        if k==2 or k==3 or k==5 then camera=false end
        b("Ashlar pier",shaft*F(0,47.5,0),3.6,53,4,dark,M.Limestone,camera)
        b("Reeded shaft",shaft*F(0,43,2),2.34,42,1.34,c.stone,M.Marble)
        b("Gilt reed",shaft*F(0,43,2.71),.45,40,.21,edge,M.Metal)
        b("Plinth block",shaft*F(0,23,0),5.08,4.22,6.1,pale,M.Limestone)
        b("Impost",shaft*F(0,spring-.83,0),5.34,2.63,6.18,pale,M.Limestone)
        b("Impost fillet",shaft*F(0,spring-2.33,0),4.8,.6,5.94,edge,M.Metal)
    end
    for k=-2,2 do
        local niche=room*F(s*k*bay,spring,-124.7)
        b("Velvet niche",niche*F(0,-15,-1.9),bay-2.67,58,.49,recess,M.Fabric)
        for _,j in {-1,1} do
            local a,h=bay*.5,0
            for n,p in {{8.1,5.9},{5.12,10.6},{0,14.2}} do
                local u,y=p[1],p[2]
                local dx,dy=a-u,y-h
                local width=math.sqrt(dx*dx+dy*dy)
                local key=niche*F(j*(a+u)*.5,(y+h)*.5,0)*R(0,0,-j*math.atan2(dy,dx))
                b("Apse arch",key,width+.46,2.26,5,n==2 and pale or c.stone,M.Limestone)
                b("Polished archivolt",key*F(0,-.74,2.58),width+.32,.38,.42,edge,M.Metal)
                a,h=u,y
            end
        end
        b("Key block",niche*F(0,13.91,2.46),2.29,3.48,1.41,pale,M.Marble)
        local lantern=b("Votive",niche*F(0,11.36,2.38),1.01,2.21,1.01,c.glass,M.Neon)
        b("Votive trim",niche*F(0,10.15,2.38),1.53,.42,1.53,edge,M.Metal)
        light(lantern,c.fire,21,1.7)
    end
    -- Fold the masonry back toward the outer wall instead of repeating
    -- empty hero bays. These end returns have no query or touch surface.
    for _,j in {-1,1} do
        local wing=room*F(j*62.38,52,-122)*R(0,-j*.197,0)
        b("Splayed return",wing,32.98,62,3.48,vault,M.Brick)
        for _,y in {-24,-20,11,26} do
            b("Return course",wing*F(0,y,1.96),32.98,1.34,1.1,c.stone,M.Limestone)
        end
    end
    -- The outer galleries share the hall rake. All relief projects outwards
    -- from existing collision walls. None of these trims is a query surface.
    local ashlar=i==1 and rgb(176,142,110) or rgb(116,112,149)
    local basalt=i==1 and rgb(90,65,57) or rgb(55,51,82)
    local copper=i==1 and rgb(117,82,54) or rgb(72,66,108)
    local glassTint=i==1 and rgb(250,161,63) or rgb(146,111,229)
    local function elevation(at,span,n,baseY,slope)
        local step=span/n
        local direction=math.atan(slope)
        local total=span/math.cos(direction)
        for _,a in {{3.2,6.4,7.3,basalt},{7.04,1.3,8.1,pale},{13.7,2.32,5.51,ashlar},
            {15.05,.53,6.34,edge}} do
            b("Fortress course",at*F(0,a[1],1.23),span,a[2],a[3],a[4],M.Limestone)
        end
        local eave=at*F(0,baseY,1.6)*R(0,0,direction)
        for _,a in {{-5.2,2.3,4.5,basalt},{-3.9,.63,5.1,edge},{-1.5,4.3,6.7,pale},{1.1,1.05,7.2,snowcap}} do
            b("Corbel course",eave*F(0,a[1],0),total+.4,a[2],a[3],a[4],a[1]>0 and M.Snow or M.Limestone)
        end
        for k=0,n do
            local x=step*k-span*.5
            local h=baseY+slope*x
            local f=at*F(x,0,3.61)
            -- Deep splayed feet, battered shoulders and a metal neck below
            -- each projecting snow cap. The upper shaft is continuous.
            b("Flank pier",f*F(0,h*.5,0),4.85,h,6.05,ashlar,M.Brick)
            b("Battered foot",f*F(0,10.3,2.91),6.66,20.6,7.26,basalt,M.Limestone)
            b("Alpine wedge",f*F(0,25,4.55)*R(0,pi,0),6.59,9.1,3.94,pale,M.Limestone)
            b("Pier collar",f*F(0,20.36,2.86),7.27,1.55,7.8,pale,M.Limestone)
            b("Eave bracket",f*F(0,h-2.51,.7),6.36,6.7,7.61,c.stone,M.Limestone)
            b("Cornice neck",f*F(0,h-5.7,.72),6.61,.87,7.86,edge,M.Metal)
            b("Eave drift",f*F(0,h+1.39,.69),6.96,1.41,8.13,snowcap,M.Snow)
            if k==n then break end
            local center=x+step*.5
            local top=baseY+slope*center-8.9
            local sill=math.max(18,top-33)
            local frame=at*F(center,sill,1.54)
            local height=top-sill
            -- A pair of leaded lights, beneath a framed oculus. Native glass
            -- sits on opaque stone reveals to retain contrast at low quality.
            b("Spandrel",frame*F(0,(top+15-sill*2)*.5,0),step-4.94,top-15,.87,
                k%2==0 and vault or dark,M.Brick)
            b("Lancet recess",frame*F(0,height*.5,.79),13.44,height,1.33,basalt,M.Slate)
            b("Splayed sill",frame*F(0,0,1.74),16.2,1.74,3.81,pale,M.Limestone)
            for _,j in {-1,1} do
                b("Leaded glass",frame*F(j*2.55,(height-7)*.5,1.68),4.14,height-8,.71,
                    k%2==0 and glassTint or c.fire,M.Glass)
                b("Stone jamb",frame*F(j*6.15,(height-5.7)*.5,1.59),1.74,height-5.7,2.65,pale,M.Limestone)
                b("Mitred arch",frame*F(j*3.08,height-3.13,1.59)*R(0,0,-j*.732),9.33,1.68,2.66,pale,M.Limestone)
            end
            b("Lead transom",frame*F(0,(height-7)*.57,2.12),10.67,.68,.64,copper,M.Metal)
            local ring=frame*F(0,height-5,1.58)*R(0,pi/2,0)
            b("Inlaid roundel",ring,1.05,5.91,5.91,edge,M.Metal)
            b("Inlaid roundel",ring*F(-.61,0,0),.64,4.24,4.24,c.glass,M.Neon)
        end
    end
    for _,j in {-1,1} do
        local wall=front*F(s*(40.5+j*78.5),0,-74)*R(0,s*j*pi/2,0)
        elevation(wall,110,4,69,s*j*32/110)
    end
    elevation(room*F(0,0,-128)*R(0,pi,0),157,6,85,0)

    -- A raised pitched roof lantern breaks the long snow plane. Use the
    -- barrel's exact normal and depth so both ends bed into its ridge.
    local slope=math.atan2(32,110)
    local nave=room*F(0,69,-74)*R(slope,0,0)
    local ridge=nave*F(0,14*math.cos(slope)+2.51,-14*math.sin(slope))
    b("Lantern footing",ridge*F(0,-.83,0),36.6,4.92,102,basalt,M.Brick)
    b("Lantern cornice",ridge*F(0,1.52,0),37.86,1.14,103,pale,M.Limestone)
    for _,j in {-1,1} do
        -- Solid gable under the glazing, carried to both ends of the nave.
        b("Alpine wedge",ridge*F(j*9,8,0)*R(0,-j*pi/2,0),101,12,18,copper,M.Slate)
        local rake=ridge*F(j*9,8,0)*R(0,0,-j*math.atan2(12,18))
        b("Lantern lead",rake,22.36,1.37,103.6,basalt,M.Metal)
        for k=-2,2 do
            local lightFrame=rake*F(0,.72,k*19.62)
            b("Nave pane",lightFrame,14.46,.54,15.46,glassTint,M.Glass)
            b("Nave transom",lightFrame*F(0,.33,0),.58,.54,15.64,edge,M.Metal)
            b("Nave mullion",lightFrame*F(0,.34,0),14.54,.58,.72,copper,M.Metal)
        end
        for k=0,5 do
            b("Roof truss",rake*F(0,1.04,(k-2.5)*19.62),22.63,1.05,1.11,ashlar,M.Limestone)
        end
        b("Lantern frost",rake*F(j*9.25,1.04,0),3.38,1.14,103.2,snowcap,M.Snow)
        for _,x in {39,70} do
            local rise=x==39 and 12 or 5
            local fold=nave*F(j*x,rise*math.cos(slope)+1.77,-rise*math.sin(slope))
            b("Vault flashing",fold,2.69,1.19,114.66,copper,M.Metal)
            b("Fold crest",fold*F(0,.7,0),.81,.42,114.65,edge,M.Metal)
        end
        local endcap=ridge*F(0,6.26,50.63*j)*R(0,j==1 and 0 or pi,0)
        b("Inlaid roundel",endcap*R(0,pi/2,0),1.21,7.14,7.14,edge,M.Metal)
        b("Inlaid roundel",endcap*F(0,0,.74)*R(0,pi/2,0),.79,5.78,5.78,c.glass,M.Neon)
    end
    b("Crown rail",ridge*F(0,14.82,0),3.76,2.12,104.4,copper,M.Metal)
    b("Crown drift",ridge*F(0,16,0),3.94,.91,105.04,snowcap,M.Snow)
    -- Window galleries face the aisle. All of their ornament sits against
    -- the two perimeter walls, behind the closest edge of the end displays.
    for _,j in {-1,1} do
        local wall=room*F(j*78.5,0,-74)*R(0,-j*pi/2,0)
        for _,d in {-1,1} do
            local pane=wall*F(d*18,31,1.61)
            b("Choir screen",pane,24,29,.52,vault,M.Brick)
            b("Spandrel silk",pane*F(0,-1,.34),20,26,.32,soffit,M.Fabric)
            for k=-1,1 do
                local h=k==0 and 18 or 13
                local stem=pane*F(k*5.7,-10,.66)
                b("Leaded niche",stem*F(0,h*.5,0),4.37,h,.34,dark,M.Slate)
                b("Opalescent glass",stem*F(0,h*.5,.2),3.11,h-.68,.19,c.fire,M.Glass)
                b("Gilded head",stem*F(0,h,.26)*R(0,0,pi/4),3.09,3.09,.53,edge,M.Metal)
                b("Niche cusp",stem*F(0,h,.49)*R(0,0,pi/4),1.82,1.82,.24,c.glass,M.Neon)
            end
            b("Choir sill",pane*F(0,-10.5,.81),22,1.3,2.37,pale,M.Marble)
        end
        local aisle=room*F(j*62.38,52,-122)*R(0,-j*.197,0)
        local standard=aisle*F(0,-1,2.14)
        b("Apse standard",standard,13,28,.48,c.cloth,M.Fabric)
        b("Pointed silk",standard*F(0,-14,0)*R(0,0,pi/4),9.17,9.17,.45,c.cloth,M.Fabric)
        -- Woven lozenges echo the faceted crystals without repeating the crest.
        local silk=i==1 and rgb(122,50,23) or rgb(43,21,75)
        local thread=i==1 and rgb(255,219,146) or rgb(215,193,255)
        b("Standard rail",standard*F(0,14,.34),16,.83,.95,edge,M.Metal)
        b("Silk panel",standard*F(0,1,.27),8.8,25.9,.09,silk,M.Fabric)
        for _,v in {-1,1} do
            b("Brocade",standard*F(v*6,0,.36),.38,28,.31,edge,M.Metal)
            b("Hem braid",standard*F(v*3,-16.94,.32)*R(0,0,v*pi/4),8.55,.38,.16,edge,M.Fabric)
            b("Chevron",standard*F(v*2.25,-10.17,.39)*R(0,0,v*pi/4),6.36,.66,.12,edge,M.Fabric)
            b("Seed stitch",standard*F(0,1+v*7.32,.42)*R(0,0,pi/4),1.88,1.88,.18,thread,M.Fabric)
        end
        local motif=standard*F(0,1,.43)*R(0,0,pi/4)
        b("Lozenge",motif,6.34,6.34,.19,edge,M.Fabric)
        b("Damask",motif*F(0,0,.17),5.11,5.11,.17,c.cloth,M.Fabric)
        b("Woven heart",motif*F(0,0,.33),2.72,2.72,.16,thread,M.Fabric)
    end
    -- Drum foundations support the corner keeps below the ledge.
    for _,p in {{84,22,22},{-84,129,54},{84,129,54},{0,143,58}} do
        local f=room*F(s*p[1],0,-p[2])*R(0,pi/8,0)
        local width=p[1]==0 and 22.5 or 16.64
        for _,band in {{.5,1,1},{.12,.24,1.16},{.91,.09,1.1}} do
            local y,h,w=p[3]*band[1],p[3]*band[2],width*band[3]
            for k=0,1 do
                b("Keep foundation",f*F(0,y,0)*R(0,k*pi/4,0),w,h,w*.414,
                    band[2]==1 and slate or c.stone,M.Brick)
                b("Keep return",f*F(0,y,0)*R(0,k*pi/4,0),w*.414,h,w,
                    band[2]==1 and slate or c.stone,M.Brick)
            end
        end
    end
    -- A second shallow vault carries the long side return above the aisle.
    -- Ends at gallery depth 20. Nothing descends into the exhibition floor.
    end
    local side=front*F(s*75.25,0,-3)
    local drift=rgb(232,239,255)
    local lead=i==1 and rgb(75,61,63) or rgb(50,47,84)
    local glass=i==1 and rgb(255,185,79) or rgb(177,125,255)
    local slope=side*F(0,49.34,-7.5)*R(math.atan2(4.8,19),0,0)
    b("Outer roof",slope,87.5,2.24,19.52,lead,M.Slate)
    b("Outer snow",slope*F(0,1.37,0),87.7,.65,19.85,drift,M.Snow)
    if not court then
        showcaseArch(b,front*F(s*40.5,0,-3),c,pale,dark,edge,glass,drift)
        for _,j in {-1,1} do
            for _,u in {12.8,25,37.25} do
                b("Roof flashing",slope*F(j*u,1.72,0),.61,.39,19.64,lead,M.Slate)
            end
        end
    else
        -- Cut the cornice back under the snow so the alternating headers
        -- stand proud of a continuous dark bedding joint.
        b("Scotia",side*F(0,47.23,1.87),87.5,1.44,2.52,dark,M.Brick)
        b("Drip moulding",side*F(0,48.18,2.41),87.5,.61,2.74,pale,M.Limestone)
        b("Snow lip",side*F(0,48.71,2.54),87.65,.57,3.13,drift,M.Snow)
        for k=-5,5 do
            b("Cornice ashlar",side*F(k*7.95,47.45,3.18),7.82,.83,k%2==0 and .77 or .5,
                k%3==0 and pale or c.stone,M.Limestone)
        end
        for _,j in {-1,1} do
            -- Sweep the inner end upwards to the adjoining bay. The two ends
            -- of this vault are intentionally different, mirrored per faction.
            local joint=j==-s
            local lastX,lastY=43.75,joint and 44.4 or 38.2
            local arc=joint and {{39,44.91},{32.5,45.32},{25,45.65},{17,45.88},{8.6,46.04},{0,46.1}}
                or {{39,40.68},{32.5,42.88},{25,44.32},{17,45.39},{8.6,45.94},{0,46.1}}
            for k,pt in arc do
                local dx,dy=lastX-pt[1],pt[2]-lastY
                local f=side*F(j*(lastX+pt[1])*.5,(lastY+pt[2])*.5,0)*R(0,0,-j*math.atan2(dy,dx))
                local len=math.sqrt(dx*dx+dy*dy)
                b("Outer vault",f*F(0,2.53,-7.12)*R(.30,0,0),len+.68,3.41,19.1,dark,M.Brick)
                b("Outer course",f*F(0,.25,1.92),len-.11,2.94,k%2==0 and 2.68 or 2.37,
                    k%3==1 and c.stone or pale,M.Limestone)
                b("Soffit ribbon",f*F(0,-1.08,3.23),len+.07,.45,.64,edge,M.Metal)
                b("Recess course",f*F(0,1.79,-2.76),len-.1,2.86,2.64,c.stone,M.Limestone)
                b("Intrados",f*F(0,5.73,-15.18),len+.35,2.21,2.28,pale,M.Limestone)
                lastX,lastY=pt[1],pt[2]
            end
            if joint then
                -- The shared keystone is entirely above the new spring.
                local join=side*F(j*43.45,45.62,3.39)
                b("Shared spring",join,4.14,3.72,1.52,pale,M.Limestone)
                b("Shared fillet",join*F(0,1.21,0),4.93,.48,1.86,edge,M.Metal)
                b("Shared jewel",join*F(0,-.24,.82)*R(0,0,pi/4),1.54,1.54,.68,glass,M.Neon)
            else
                b("Alpine wedge",side*F(j*34.25,44.95,-4.6)*R(0,j*pi*.5,pi),12.7,5.8,19,c.stone,M.Brick)
            end
            for _,u in {12.8,25,37.25} do
                b("Roof flashing",slope*F(j*u,1.72,0),.61,.39,19.64,lead,M.Slate)
            end
            local tab=side*F(j*29.3,joint and 46.52 or 44.98,3.64)*R(0,0,pi/4)
            b("Brooch",tab,2.82,2.82,.84,dark,M.Slate)
            b("Brooch rim",tab*F(0,0,.46),2.15,2.15,.38,edge,M.Metal)
            b("Brooch jewel",tab*F(0,0,.73),1.19,1.19,.39,glass,M.Neon)
        end
    end
    if court then return end
    -- Light each tier from the aisle. Spread the two pools on each level
    -- evenly around the new 40.5 axis. Retain six lights and one shadow map.
    local keyTint=i==1 and rgb(255,217,158) or rgb(209,194,255)
    local crownTint=i==1 and rgb(255,183,82) or rgb(183,139,255)
    for n,p in {{6,17,23,58,2.45},{75,17,23,58,2.45},
                {9,30,64,55,2.69},{72,30,64,55,2.69},
                {10.5,55,103,57,3.72},{70.5,55,103,57,3.72}} do
        local l=b("High window",front*F(s*p[1],p[2],-p[3]),.1,.1,.1,c.fire,M.Neon)
        l.Transparency=1
        light(l,n>4 and crownTint or keyTint,p[4],p[5],n==1)
    end
end

local function lectern(b,base)
    local play={kind="play"}
    local gate=base*F(0,0,-17)
    local snow=rgb(222,231,252)
    local honey,pearl=rgb(255,184,73),rgb(255,241,200)
    -- Turn the kit's round inlay upright for the heraldry and practice shield.
    local function roundel(f,d,tint,material,hit)
        return b("Inlaid roundel",f*R(0,pi/2,0),.10,d,d,tint,material,hit)
    end
    -- All added relief is non-queryable. Preserve the existing targets behind it.
    local basalt=rgb(74,64,73)
    local champagne=rgb(242,207,145)
    -- Rake the gate from the left. This light leaves with Crossroads.
    local key=b("Gate light",gate*F(-5,18,14),.1,.1,.1,warm,M.Neon)
    key.Transparency=1
    light(key,rgb(255,208,144),32,3.25,true)
    -- A low staircase on both sides of the through passage follows Plaza.floor.
    for _,s in {-1,1} do
        for i=1,6 do
            b("Approach",gate*F(0,i*.25,-4.5+s*(17.5-i*2)),27,i*.5,2.04,
                i%2==0 and rgb(168,154,144) or rgb(131,128,137),M.Marble,play)
            if s==1 then
                b("Step moulding",gate*F(0,i*.5-.085,14-i*2),26.98,.16,.16,
                    (i==1 or i==6) and honey or champagne,
                    (i==1 or i==6) and M.Neon or M.Marble,play)
            end
        end
        -- Flush scored borders follow both approaches, leaving the route open.
        for j=1,13 do
            local z=-18.9+(j-1)*2.4
            local y=math.min(3,math.ceil((12-z)/2)*.5,math.ceil((21+z)/2)*.5)
            local f=gate*F(s*12.72,y,z)
            b("Paving edge",f,1.5,.17,2.34,basalt,M.Slate,play)
            b("Glazed fillet",f*F(-s*.54,.11,0),.21,.07,2.32,honey,M.Neon,play)
            b("Lozenge",f*F(s*.13,.103,0)*R(0,pi/4,0),.49,.066,.49,champagne,M.Metal,play)
        end
        for j=-1,1 do
            b("Waymark",gate*F(s*1.84,3.07,-4.5+j*2.5)*R(0,s*.36,0),3.94,.1,.43,honey,M.Neon,play)
        end
    end
    b("Landing",gate*F(0,1.5,-4.5),27,3,9,chalk,M.Marble,play)
    b("Finish inlay",gate*F(0,3.06,-8.78),15.86,.11,.28,champagne,M.Metal,play)
    -- Floating lettering only. No opaque panel or overhead structure.
    local shade=b("Match clock",gate*F(0,11.9,-4.5),26.5,15.6,.12,ink,M.Slate)
    shade.Transparency=1
    local time=face(shade,424,250,220)
    time.Enabled=false
    local word=title(time,0,.54,"TOWER",rgb(255,246,207),Enum.Font.GothamBlack)
    local clock=title(time,.54,.46,"--:--",rgb(255,206,99),Enum.Font.GothamBlack)
    for _,label in {word,clock} do
        label.TextScaled=true
        local outline=Instance.new("UIStroke")
        outline.Color=rgb(22,14,29)
        outline.Thickness=5
        outline.Parent=label
    end
    for _,s in {-1,1} do
        b("Landing verge",gate*F(s*8.76,3.05,-4.5),.38,.1,8.88,gilt,M.Metal,play)
        b("Landing seam",gate*F(s*7.97,3.05,-4.5),.14,.1,8.88,basalt,M.Slate)
        b("Kiosk",base*F(s*23,8,-24.2),12.6,16,6,shadow,M.Brick,false)
        b("Cornice",base*F(s*23,16.4,-24.2),13.4,1.35,7.6,chalk)
        b("Hood",base*F(s*23,17.1,-24.2),13.7,.63,7.83,snow,M.Snow)
        for _,edge in {-1,1} do
            -- The alcove is deeper at the foot than at the cornice.
            -- Return the edges forward around the old tablet, keeping all
            -- gilding beyond its text and the score columns.
            local jamb=base*F(s*23+edge*6.42,0,-19.35)
            b("Kiosk socle",jamb*F(0,1.49,0),1.1,2.98,2.13,sand,M.Brick)
            b("Kiosk capital",jamb*F(0,15.1,0),1.14,1.25,2.22,chalk,M.Limestone)
            b("Kiosk lamp",jamb*F(0,8.42,.46),.53,2.05,.67,pearl,M.Neon)
            b("Kiosk lamp cap",jamb*F(0,9.56,.46),.88,.31,.94,bronze,M.Metal)
            b("Kiosk lamp shoe",jamb*F(0,7.28,.46),.88,.31,.94,bronze,M.Metal)
            b("Kiosk jamb",base*F(s*23+edge*6.26,9,-20.12),.78,13.42,1.43,sand,M.Limestone)
        end
        b("Overhanging coping",base*F(s*23,15.84,-20.11),13.92,.47,2.84,sand,M.Marble)
        b("Snow cornice",base*F(s*23,16.24,-20.11),13.94,.39,2.97,snow,M.Snow)
    end
    local station={}
    for _,v in layout.stations do if not v.code then station[v.kind]=v end end
    local scores=station.scores
    local board=cartouche(b,base*F(23,8.7,-20.6),11.6,12.3,scores)
    board.Brightness=1.4
    title(board,.03,.14,"LEADERBOARD",warm,Enum.Font.GothamBlack).TextScaled=true
    local mode=title(board,.18,.09,"PRACTICE",rgb(188,220,249))
    local personal=rgb(130,255,227)
    local rows={}
    for i=1,5 do
        local y=.292+(i-1)*.136
        if i>1 then
            b("Score rule",base*F(23,14.85-(y-.0115)*12.3,-19.79),10.86,.061,.07,bronze,M.Metal,scores)
        end
        local tint=i==1 and warm or ivory
        local rank=title(board,y,.113,tostring(i),ink,Enum.Font.GothamBlack,.05,.105)
        rank.TextScaled=true
        rank.BackgroundColor3=i==1 and warm or rgb(188,220,249)
        rank.BackgroundTransparency=0
        rank.BorderSizePixel=0
        rows[i]={
            title(board,y,.113,"",tint,nil,.225,.395,Enum.TextXAlignment.Left),
            title(board,y,.113,"",tint,Enum.Font.GothamBlack,.65,.28,Enum.TextXAlignment.Right),
        }
    end
    local target=station.target
    local lesson=cartouche(b,base*F(-23,8.7,-20.6),11.6,12.3,target)
    lesson.Brightness=1.4
    title(lesson,.035,.155,"PRACTICE",warm,Enum.Font.GothamBlack).TextScaled=true
    local damage=title(lesson,.79,.132,"Tap to spar",ivory,Enum.Font.GothamBlack)
    for _,s in {-1,1} do
        b("Practice arch",base*F(-23+s*4.67,11.46,-19.61)*R(0,0,-s*.79),3.09,.83,.73,sand,M.Limestone,target)
    end
    for _,s in {-1,1} do
        b("Practice reveal",base*F(-23+s*5.42,8.18,-19.28),.65,4.78,1.13,chalk,M.Limestone)
    end
    local shield=base*F(-23,8.7,-19.66)
    local vermilion=rgb(214,72,31)
    for i,tint in {pearl,vermilion,pearl,vermilion} do
        roundel(shield*F(0,0,i*.094),5.55-i*1.14,tint,M.Neon,target)
    end
    for _,s in {-1,1} do
        b("Bench",base*F(s*23,1.12,-21.5),11.6,2.24,3,shadow,M.Slate,false)
        b("Sill",base*F(s*23,2.25,-21.5),11.9,.38,3.5,sand)
    end
    return function(state)
        local hub=state.hub
        clock.Text="DEFENCE"
        damage.Text=hub.dummy and tostring(hub.damage).." damage" or "Tap to spar"
        local m=state.mastery or {localOnly=true,top={}}
        mode.Text=m.stale and "REFRESHING" or m.localOnly and "PRACTICE   /   SERVER" or "PRACTICE   /   ALL TIME"
        for i,row in rows do
            local r=m.top[i]
            local tint=r and r.tag==m.tag and personal or i==1 and warm or ivory
            if row[1].TextColor3~=tint then
                row[1].TextColor3,row[2].TextColor3=tint,tint
            end
            row[1].Text=r and (r.tag==m.tag and "You" or r.tag) or (i==1 and "No scores" or "—")
            row[2].Text=r and tostring(r.best) or "—"
        end
    end
end

-- Fine cut mouldings sit against rough stone. Keep dyed cloth, signs,
-- heraldry, station fittings and every emissive surface on their own finish.
local masonryFinish={}
local function surface(names,material,low,high,shade,light)
    local recipe={material,low,high,shade,light}
    for _,name in names do masonryFinish[name]=recipe end
end
surface({"Gate tower","Belfry","Stone flank","Flank pier","Gable block",
    "Keep foundation","Keep return","South parapet","Boundary"},
    M.Brick,rgb(66,58,66),rgb(214,193,168),.24,.09)
surface({"Battered foot","Plinth block","Fortress course","Springer",
    "Haunch","Pier course","Stone reveal","Lancet recess","Scotia"},
    M.Granite,rgb(33,36,56),rgb(124,127,153),.38,.12)
surface({"Voussoir","Outer course","Cornice ashlar","Return course",
    "Apse arch","Stone arch rib","Eave bracket","Stone course","Buttress"},
    M.Limestone,rgb(87,68,63),rgb(250,225,187),.23,.18)
surface({"Impost","Vault rib","Rebated jamb","Mitred brow","Stone jamb",
    "Splayed sill","Mitred arch","Splayed return","Intrados","Pier collar",
    "Spring ledge","Drip moulding","Belfry cap","Lantern cornice"},
    M.Marble,rgb(146,149,177),rgb(255,248,223),.12,.31)
surface({"Sconce niche","Spire niche","Recess course","Outer vault",
    "Porch vault","Landing band","Pier reveal","Spandrel"},
    M.Slate,rgb(22,24,42),rgb(82,89,119),.42,.16)
-- Wide recessed panels read as stained oak between narrow stone ribs.
surface({"Vault shell","Choir screen"},M.WoodPlanks,
    rgb(45,27,34),rgb(143,94,64),.39,.22)
surface({"Roof truss","Ridge beam"},M.Wood,
    rgb(57,32,28),rgb(169,102,56),.61,.38)
surface({"Terrace","Marble stair"},M.Marble,
    rgb(71,68,87),rgb(205,199,190),.20,.10)
surface({"Marble paving"},M.Pavement,
    rgb(48,49,67),rgb(112,122,148),.28,.07)
surface({"Outer snow","Snow coping","Snow mantle","Snow lip","Eave drift",
    "Lantern frost","Crown drift","Snow crest","Snow"},M.Snow,
    rgb(162,187,224),rgb(249,251,255),.32,.42)
surface({"Roof flashing","Vault flashing","Crown rail","Lantern lead",
    "Nave mullion","Lead transom"},M.Metal,
    rgb(39,52,65),rgb(130,103,82),.38,.18)
surface({"Bronze intrados","Inner moulding","Brow fillet","Fold crest",
    "Cornice neck","Soffit ribbon","Spring fillet","Wall fillet","Impost fillet",
    "Nave transom","Polished archivolt","Gilt reed","Fluted arris"},M.Metal,
    rgb(139,93,55),rgb(255,222,157),.13,.28)

local function dressHall(make)
    return function(name,at,w,h,d,tint,material,target)
        local r=masonryFinish[name]
        if r and material~=M.Neon and material~=M.Glass then
            -- Sample broad weathering and individual cuts at different scales.
            -- World coordinates keep the same patina when the lobby reloads.
            local p=at.Position
            local grain=math.sin(p.X*.137+p.Z*.089+p.Y*.203)
            local cut=math.sin(p.Z*.761-p.X*.647+p.Y*1.819+w*.517+d*.363)
            local blend=.5+.24*grain+.26*cut
            local cool=tint.B>tint.R
            local shade=r[2]
            local highlight=if cool then rgb(211,212,252) else r[3]
            if r[1]==M.Snow or r[1]==M.Pavement then
                shade,highlight=r[2],r[3]
            elseif cool then
                shade=r[2]:Lerp(ink,.49)
            end
            tint=tint:Lerp(shade,r[4]*(1-blend)):Lerp(highlight,r[5]*blend)
            material=r[1]
        end
        return make(name,at,w,h,d,tint,material,target)
    end
end

-- Reuse the lobby arches, lanterns and heraldry above the court seating.
function A.grandstand(parent,frame,i)
    local s=i==1 and -1 or 1
    local axis=F(s*layout.originX,0,-layout.originN)*R(0,-s*layout.yaw,0)*F(s*40.5,0,0)
    local c=table.clone(wings[i])
    if i==1 then c.cloth=rgb(175,108,34) end
    gallery(dressHall(buildPart(parent,nil)),frame*axis:Inverse(),i,c,true)
end
function A.hall(parent,hits)
    local b=dressHall(buildPart(parent,hits))
    local base=F(0,0,-layout.center/16)
    b("Marble paving",base*F(0,-.6,1),495,1.2,286,rgb(100,102,116),M.Pavement)
    Environment.mount(parent,base,function(group)
        local original=buildPart(group,nil)
        mountain(original,base)
        paving(original,base)
    end)
    local brand=b("Hero Wars fallback",base*F(0,58,-22)*R(math.rad(11),0,0),31.5,10,.12,ink,M.Slate)
    brand.Transparency=1
    local sign=face(brand,756,240,206)
    local label=title(sign,.18,.64,"HERO WARS",ivory,Enum.Font.GothamBlack)
    label.TextStrokeColor3=ink
    label.TextStrokeTransparency=0
    local leaf=Instance.new("UIGradient",label)
    leaf.Rotation=90
    leaf.Color=ColorSequence.new(ivory,warm)
    for i,c in wings do
        local colour=table.clone(c)
        if i==1 then colour.cloth=rgb(175,108,34) end
        gallery(b,base,i,colour)
    end
    -- Leave the arrival apron open behind the player. The short returns
    -- carry the existing lamps at x=103 through 171 on the two snow beds.
    for _,s in {-1,1} do
        b("South parapet",base*F(s*139,1.7,96),82,3.4,3,sand,M.Brick,false)
    end
    for _,s in {-1,1} do
        b("Boundary",base*F(178*s,1.6,49),4,3.2,94,shadow,M.Brick,false)
    end
    return lectern(b,base)
end

-- Inscriptions stay in world space. They share the plinth width, stay
-- below the boots and disappear in depth behind any nearer architecture.
function A.plinth(parent,p,tier,name,hits)
    local b=buildPart(parent,hits)
    local base=F(p.modelX/16,0,-p.modelY/16)*R(0,p.yaw or 0,0)
    local h=p.lift
    local legend=tier=="Legendary"
    local width=legend and (p.side and 15 or 12) or 10.6
    local c=wings[p.side or p.t]
    local rim=tier=="Free" and rgb(177,196,215) or legend and gilt or c.fire
    local start=p.courtFloor or (p.side and layout.floor(p.y,p.x) or 0)
    local target=hits and p or nil
    local high=legend and p.side
    local modelFrame=base
    if high then
        -- The boots start at h + .35. Keep the broad cap just behind their
        -- centerline, including the angled nameplate. Leave the lower base
        -- projecting into the aisle only below the viewing rays.
        base=modelFrame*F(0,0,-4.36)
    end
    local lit=p.side and (legend or tier=="Pass")
    local stone=p.side==1 and rgb(194,163,124) or rgb(114,106,150)
    local trim=p.side==1 and gilt or rgb(193,174,233)
    if high then
        -- Flute the side of each gallery plinth. The separate figure target stays at the model.
        for _,s in {-1,1} do
            local jamb=base*F(s*6.34,(start+h-3.8)*.5,3.72)
            b("Display shoulder",jamb,1.02,h-start-4,.52,stone,M.Limestone)
            b("Golden flute",jamb*F(0,0,.3),.19,h-start-5,.11,trim,M.Metal)
        end
    end
    local footing=high and base*F(0,0,.98) or base
    b("Foot",footing*F(0,start+.27,0),width+.38,.54,high and 9.76 or 7.8,shadow,M.Slate,target)
    b("Dado",base*F(0,(start+h)*.5,0),width-.48,h-start,7.18,
        high and stone or legend and c.stone or tier=="Pass" and night or slate,
        high and M.Brick or M.Marble,target)
    if lit then
        -- A thin seam under the slate cap leaves the whole silhouette above it clear.
        b("Crown",base*F(0,h-.035,0),width,high and .34 or .24,7.84,
            high and c.glass or c.fire,M.Neon,target)
    else
        b("Crown",base*F(0,h-.13,0),width,.52,7.84,rim,M.Metal,target)
    end
    local band=b("Lip",base*F(0,h+.18,0),width+.24,.2,8,ink,M.Slate,target)
    if high then
        -- The narrow enamel insert leaves both stone shoulders visible. The
        -- two ribs meet at a suspended jewel below the name, above the stairs.
        local top=h-4.32
        local drop=4.2
        local spread=3.08
        local jewel=top-drop
        local foot=start+1.58
        local enamel=p.side==1 and rgb(115,69,40) or rgb(58,39,99)
        b("Inlaid field",base*F(0,(foot+top)*.5,3.64),6.5,top-foot,.16,enamel,M.Marble,target)
        for _,s in {-1,1} do
            local rib=base*F(s*spread*.5,top-drop*.5,3.77)*R(0,0,-s*math.atan(spread/drop))
            b("Rib",rib,.32,math.sqrt(drop*drop+spread*spread),.2,trim,M.Metal,target)
        end
        b("Plinth belt",base*F(0,start+1,.48),width,1.2,8.88,c.stone,M.Limestone,target)
        b("Capital",base*F(0,h-4.06,0),width,.62,7.82,trim,M.Metal,target)
        b("Facet",base*F(0,jewel,3.88)*R(0,0,pi/4),2.44,2.44,.24,trim,M.Metal,target)
        b("Plinth jewel",base*F(0,jewel,4.01)*R(0,0,pi/4),1.67,1.67,.23,c.fire,M.Neon,target)
        local source=b("Display light",modelFrame*F(0,h+3,3.75),.1,.1,.1,c.fire,M.Neon)
        source.Transparency=1
        light(source,c.fire,h>43 and 22 or 17,h>43 and 3.1 or 2.1)
    elseif legend then
        b("Inlaid field",base*F(0,(h+start)*.5,3.64),width-2,h-start-.5,.16,c.cloth,M.Fabric,target)
        for _,s in {-1,1} do
            b("Rib",base*F(s*(width*.5-.42),(h+start)*.5,3.64),.34,h-start,.55,gilt,M.Metal,target)
        end
    end
    -- The raised row looks down toward the viewer. Keep the exact two text
    -- slots and the selectable face on each stand, including the draft court.
    local y=h-(high and 1.99 or lit and 1.47 or 1.34)
    local frame=base*F(0,y,3.9)
    if high then frame=frame*R(.16,0,0) end
    local plate=b(p.code or "Chance",frame,width-.58,high and 3.54 or lit and 2.56 or 2.34,.24,ink,M.Slate,target)
    local gui=face(plate,high and 720 or 560,high and 177 or lit and 143 or 128,high and 145 or 105)
    local heroName=title(gui,.04,.48,name,ivory)
    local status=title(gui,lit and .525 or .55,lit and .43 or .395,"",tier=="Free" and rgb(165,226,221) or c.glass)
    if p.side then
        -- The lobby's two existing lines retain all live status and price text.
        -- Draft stands have no side and keep their original presentation.
        heroName.TextScaled=true
        heroName.BackgroundColor3=rgb(17,23,40)
        heroName.BackgroundTransparency=0
        heroName.BorderSizePixel=0
        status.TextColor3=legend and rgb(255,230,152) or tier=="Pass" and rgb(223,215,255) or rgb(175,255,224)
        status.BackgroundColor3=legend and rgb(66,40,17) or tier=="Pass" and rgb(44,29,76) or rgb(13,55,53)
        status.BackgroundTransparency=0
        status.BorderSizePixel=0
        status.TextScaled=true
    end
    if hits then
        local body=legend and 15 or 10.6
        local hit=b("Figure",modelFrame*F(0,h+body/2,0),width,body,6,ink,M.Slate,p)
        hit.Transparency=1
        hit.CastShadow=false
    end
    return status,band
end

-- Studio previews quote each faction separately. Outside Studio,
-- defer to the actual marketplace quote.
function A.caption(code,locked,taken,rights)
    if taken then return "TAKEN" end
    local tier=Tiers.byCode[code]
    if tier=="Free" then return "FREE" end
    local pass=tier=="Pass"
    local label=pass and "PASS" or "LEGENDARY"
    local quote
    if rights and rights.test and game:GetService("RunService"):IsStudio() then
        quote=pass and "250 R$" or "100 R$"
    elseif prices and locked then
        local amount=prices.hero(rights,code,Tiers.team[code],pass)
        if amount then quote=amount:gsub("Robux","R$") end
    end
    return label..(quote and "  "..quote or "")..(locked and "  ·  LOCKED" or "  ·  OPEN")
end
return A
