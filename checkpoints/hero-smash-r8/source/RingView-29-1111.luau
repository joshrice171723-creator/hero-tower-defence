-- Static gameplay contours with independent client-side atmosphere.
-- The painted contours, three-dimensional ledges and simulation share a 160 x 90 plane.
local RS=game:GetService("ReplicatedStorage")
local Stage=require(RS.RingCommon.RingStage)
local Bank=require(script.Parent.RingMeshBank)
local Gui=game:GetService("GuiService")
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local metal,light=Enum.Material.Metal,Enum.Material.Neon
local gold,iron=rgb(239,176,71),rgb(99,65,52)
local pi=math.pi
local View={}
View.__index=View
local function block(parent,title,size,cf,color,mat)
    local p=Instance.new("Part")
    p.Name=title
    p.Anchored,p.Locked,p.CastShadow=true,true,false
    p.CanTouch,p.CanCollide,p.CanQuery=false,false,false
    p.CFrame,p.Size,p.Color,p.Material=cf,size,color,mat or metal
    p.Parent=parent
    return p
end
local function screen(self,id)
    local picture=block(self.model,"Painted horizon",V(176,99,.1),F(0,0,-60.05),rgb(14,20,37))
    picture.Transparency=1
    self.plate=picture
    local pane=Instance.new("SurfaceGui")
    pane.Name=Stage.names[id]
    pane.Face=Enum.NormalId.Back
    pane.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    pane.CanvasSize=Vector2.new(1672,941)
    pane.LightInfluence=0
    pane.Brightness=1
    pane.MaxDistance=1800
    pane.ClipsDescendants=true
    pane.Parent=picture
    return pane
end
local function layer(self,id,bank)
    local label=assert(Stage.art[id],"Missing Ringout painting")
    local pane=screen(self,id)
    for i=1,2 do
        local p=Instance.new("ImageLabel")
        p.Name="Plate"..i
        p.BackgroundTransparency=1
        p.Size=UDim2.fromScale(.5,1)
        p.Position=UDim2.fromScale(.5*(i-1),0)
        p.ImageContent=bank:picture(label..i)
        p.Parent=pane
    end
end
local function piece(self,name)
    local model=Instance.new("Model")
    model.Name=name
    model.Parent=self.model
    self.bank:place(name,model,Vector3.zero,Vector3.one,false)
    local items={}
    for _,part in model:GetChildren() do table.insert(items,{p=part,cf=part.CFrame}) end
    return function(cf,alpha)
        for _,o in items do
            o.p.CFrame=cf*o.cf
            o.p.Transparency=alpha or 0
        end
    end
end
local function hoist(self)
    local move=piece(self,"Sling")
    local links={}
    -- Alternate each link by ninety degrees. The cable follows the actual top eye.
    for i=1,8 do
        local chain={}
        for _,s in {-1,1} do
            table.insert(chain,{p=block(self.model,"Chain rail",V(.115,.89,.15),F(),iron),offset=F(s*.21,0,0)})
            table.insert(chain,{p=block(self.model,"Bronze pin",V(.49,.145,.16),F(),gold),offset=F(0,s*.45,0)})
        end
        table.insert(links,chain)
    end
    local anchor=V(10.5,22.5,0)
    return function(t)
        local x,y=Stage.sling(t)
        move(F(x-6.6,y-2.71,0))
        local axis=V(x,y+12.49,0)-anchor
        local spin=math.atan2(axis.X,-axis.Y)
        for i,pair in links do
            local frame=F(anchor+axis*((i-.5)/8))*R(0,0,spin)*R(0,i%2*1.34+.15,0)
            for _,m in pair do m.p.CFrame=frame*m.offset end
        end
    end
end
local function bridge(self)
    local l=piece(self,"BridgeL")
    local r=piece(self,"BridgeR")
    local fragments=piece(self,"BridgeLinks")
    local a,b=F(-17.15,1,0),F(29.38,-5.7,0)
    local flares={}
    for _,holder in {a,b} do
        local p=block(self.model,"Bridge bell",V(.61,.96,.63),holder*F(0,3.5,1.7),rgb(255,185,60),light)
        p.Shape=Enum.PartType.Ball
        local glow=Instance.new("PointLight")
        glow.Range=12
        glow.Color=rgb(255,131,28)
        glow.Parent=p
        table.insert(flares,{part=p,lamp=glow})
    end
    return function(t)
        local angle,warn=Stage.bridge(t)
        -- The hanging fragments are scenery. Fade both decks with the
        -- support cutoff so no opaque planks remain across an open gap.
        local fade=math.clamp((angle-.46)/(Stage.bridgeLimit-.46),0,1)
        l(a*R(0,0,-angle)*a:Inverse(),fade)
        r(b*R(0,0,angle)*b:Inverse(),fade)
        fragments(F(0,-45*angle*angle,-.1)*R(0,.2*angle,-angle*.64),math.clamp(.60+angle,0,1))
        for _,pair in flares do
            local f=warn*(.85+.15*math.cos(t*14))
            pair.lamp.Brightness=3*f
            pair.part.Transparency=1-f
        end
    end
end
-- The artist-painted platform surfaces remain the simulation ground.
-- Remove diagnostic-looking landing strips rather than creating extra collision.
local function ledges(self)
    if self.id==2 then
        for _,s in Stage.sample(self.id,0) do
            if s.id==26 then
                local width=math.sqrt((s.b-s.a)^2+(s.d-s.c)^2)
                local x=(s.a+s.b)*.5
                block(self.model,"Altar cap",V(width+1.6,.87,.8),F(x-.8,s.c-.435,-.6),rgb(146,116,103),Enum.Material.Slate)
                block(self.model,"Altar bracket",V(width+.8,.46,.7),F(x-1.35,s.c-1.1,-.7),rgb(89,66,68),metal)
                block(self.model,"Gilt inset",V(width+.82,.11,.2),F(x-.62,s.c-.67,-.14),gold,metal)
            end
        end
    end
    return function() end
end
local function embers(self)
    local motes={}
    for i=1,28 do
        local cherry=self.id==2
        local p=block(self.model,cherry and "Ginkgo" or "Cinder",cherry and V(.54,.26,.08) or V(.11,.32,.11),F(),
            if i%3==0 then rgb(255,114,40) else rgb(255,201,92),if cherry then Enum.Material.SmoothPlastic else light)
        p.Transparency=1
        table.insert(motes,p)
    end
    return function(t)
        local reduced=Gui.ReducedMotionEnabled
        for i,p in motes do
            if reduced then p.Transparency=1 continue end
            local a=i*2.3999
            local phase=(t*(.085+.025*math.cos(a))+a)%1
            local x=63*math.sin(a)+phase*9+4.35*math.sin(2*a+t)
            local y=if self.id==2 then 35-68*phase else -35+phase*53
            p.CFrame=F(x,y,-10-3*(i%4))*R(t*.3+a,t*2+a,t+a)
            p.Transparency=1-.72*math.clamp(math.min(phase,1-phase)*8,0,1)
        end
    end
end
-- Optional atmosphere is loaded after all required surfaces and meshes.
-- The same owner releases the atlas with the existing arena bank.
local function mountSky(self,id)
    local controller = script:FindFirstChild(if id==1 then "StormSky" else "SanctumSky")
    if not controller then return end
    local overlay = Instance.new("Frame")
    overlay.Name = "Atmosphere"
    overlay.BackgroundTransparency = 1
    overlay.Size = UDim2.fromScale(1,1)
    overlay.ZIndex = 2
    local ok,draw = pcall(function()
        return require(controller)(overlay,self.bank)
    end)
    if not ok then
        overlay:Destroy()
        warn("Ringout | keeping original horizon",draw)
        return
    end
    overlay.Parent = self.plate:FindFirstChildOfClass("SurfaceGui")
    local epoch = os.clock()
    self.sky = function()
        local success,reason = pcall(draw,os.clock()-epoch,Gui.ReducedMotionEnabled,self.skyX or 0,self.skyY or 0)
        if not success then
            self.sky = nil
            overlay:Destroy()
            warn("Ringout | returning to original horizon",reason)
        end
    end
end

-- The optional atmosphere uses a local clock. Physical layers use the
-- exact simulation seconds interpolated for both fighters by RingClient.
local function mountPainted(self,id,name,physical)
    local required=physical and id>=4 and id<=6
    local controller=script:FindFirstChild(name)
    if not controller then
        assert(not required,"A moving platform renderer is missing")
        return
    end
    local overlay=Instance.new("Frame")
    overlay.Name=if physical then "Platforms" else "Atmosphere"
    overlay.BackgroundTransparency=1
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=if physical then 3 else 2
    overlay.Parent=self.plate:FindFirstChildOfClass("SurfaceGui")
    local ok,draw,dispose=pcall(function()
        return require(controller)(overlay,self.bank,id,Stage)
    end)
    local cleaned=false
    local function release()
        if cleaned then return end
        cleaned=true
        if type(dispose)=="function" then pcall(dispose) end
        overlay:Destroy()
    end
    if not ok or type(draw)~="function" or self.closed then
        release()
        if required then error(tostring(draw or "No platform renderer")) end
        if not ok and not self.closed then warn("Ringout | using painted stage",draw) end
        return
    end
    local epoch=os.clock()
    local function update(t)
        if cleaned then return end
        local seconds=if physical then t else os.clock()-epoch
        local success,why=pcall(draw,seconds,Gui.ReducedMotionEnabled,self.skyX or 0,self.skyY or 0,t)
        if not success then
            release()
            if required then error(tostring(why)) end
            warn("Ringout | keeping painted stage",why)
        end
    end
    table.insert(self.paint,{update=update,release=release})
end
-- Projected onto z=0, the back face at z=-60 spans exactly 160 by 90.
-- Keep the backdrop independent of the simulation and extend its colour
-- behind unusual aspect ratios rather than stretching collision coordinates.
-- Native 2D regional canvas. The exact same segment endpoints drive render
-- and server contact. No editable meshes or per-stage texture allocations.
local function regionalCanvas(board,id)
    local d=assert(Stage.regional(id))
    local accent=Color3.fromHex(d.tone)
    local root=Instance.new("Frame")
    root.Name="RegionalArena"
    root.Size=UDim2.fromScale(1,1)
    root.BackgroundColor3=rgb(11,19,35)
    root.ClipsDescendants=true
    root.Parent=board
    local image=Instance.new("ImageLabel")
    image.Name="AtlasDerivedBackdrop"
    image.BackgroundTransparency=1
    local shared=RS.Shared
    local function approvedImage(key)
        local value=tostring(shared:GetAttribute(key) or "")
        if #value<=19 and value:match("^[1-9]%d*$") then return "rbxassetid://"..value end
    end
    image.Image=approvedImage("MenuImage_campaign_world_final") or "rbxassetid://74703870257918"
    image.ScaleType=Enum.ScaleType.Stretch
    local zoom=2.45
    image.Size=UDim2.fromScale(zoom,zoom)
    image.Position=UDim2.fromScale(math.clamp(.5-d.crop[1]*zoom,1-zoom,0),math.clamp(.5-d.crop[2]*zoom,1-zoom,0))
    image.ImageColor3=rgb(185,192,208)
    image.Parent=root
    -- Stage plates fill the authored board. Keep the old crop behind them while loading.
    local horizon=Instance.new("ImageLabel")
    horizon.Name="StageHorizon"
    horizon.BackgroundTransparency=1
    horizon.Size=UDim2.fromScale(1,1)
    horizon.ScaleType=Enum.ScaleType.Stretch
    horizon.Parent=root
    local attribute="MenuImage_region_stage_"..id
    local function showLoaded()
        image.Visible=horizon.Image=="" or not horizon.IsLoaded
    end
    local function bindHorizon()
        if not root.Parent then return end
        -- Match ArenaArt.id without requiring a menu or converting long IDs to floats.
        horizon.Image=approvedImage(attribute) or ""
        showLoaded()
    end
    horizon:GetPropertyChangedSignal("IsLoaded"):Connect(showLoaded)
    bindHorizon()
    local wash=Instance.new("Frame")
    wash.Size=UDim2.fromScale(1,1)
    wash.BackgroundColor3=rgb(13,21,39)
    wash.BackgroundTransparency=.67
    wash.BorderSizePixel=0
    wash.Parent=root
    local fog=Instance.new("UIGradient")
    fog.Rotation=90
    fog.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.85),NumberSequenceKeypoint.new(.58,.28),NumberSequenceKeypoint.new(1,0)})
    fog.Parent=wash
    local function frame(name,color,z)
        local f=Instance.new("Frame")
        f.Name=name;f.BackgroundColor3=color;f.BorderSizePixel=0;f.ZIndex=z or 3;f.Parent=root
        return f
    end
    local title=Instance.new("TextLabel")
    title.Name="RegionalLandmark"
    title.BackgroundTransparency=1
    title.Position=UDim2.fromScale(.02,.025)
    title.Size=UDim2.fromScale(.96,.09)
    title.Text=d.region:upper().."  ·  "..d.name
    title.TextColor3=accent:Lerp(Color3.new(1,1,1),.4)
    title.TextStrokeTransparency=.4
    title.TextScaled=true
    title.Font=Enum.Font.Garamond
    title.ZIndex=4
    title.Parent=root
    -- Surface, facing, deep shadow, hardware. The order follows the 15 regional materials.
    local palette=({
        {"FFF1BC","B99A69","382C33","EFB852"}, -- limestone
        {"C8F4F7","648AA3","182C44","85CAD0"}, -- wet slate
        {"CEEF95","707C54","233636","BCA564"}, -- moss granite
        {"FFE0D6","BC818B","492D4C","EBA76D"}, -- rose stone
        {"F0FFFF","6CBCDF","214279","98F7FF"}, -- lake ice
        {"FAFCFF","8398B1","2E3D5A","BEDCEF"}, -- snow granite
        {"E4F8FF","94AABB","39485D","E0BD75"}, -- high pass
        {"FFE8A3","CB854F","5D3542","FFBD59"}, -- bronze sandstone
        {"FFD892","AE7547","44283B","CD8C43"}, -- ochre
        {"BEFFF1","478F91","14394B","F4D88B"}, -- turquoise
        {"FFB559","6B3944","1B1629","FF6027"}, -- volcanic obsidian
        {"FFD289","5D565C","191724","D48C54"}, -- forged metal
        {"FAC59D","66535C","202136","DC7254"}, -- basalt
        {"F6EFFF","988BD1","403468","FFE2A9"}, -- aether stone
        {"EBC9FF","614785","251534","DA80FF"}, -- violet obsidian
    })[d.regionId]
    local top,stone,dark,metal=Color3.fromHex(palette[1]),Color3.fromHex(palette[2]),Color3.fromHex(palette[3]),Color3.fromHex(palette[4])
    local ivory=rgb(255,255,255)
    local crystal=d.regionId==5 or d.regionId==14 or d.regionId==15
    local forge=d.regionId==11 or d.regionId==12 or d.regionId==13
    local key=ColorSequenceKeypoint.new
    local function grade(parent,angle,stops)
        local g=Instance.new("UIGradient")
        g.Rotation=angle
        g.Color=ColorSequence.new(stops)
        g.Parent=parent
    end
    local function detail(host,name,color,size,pos,z)
        local f=Instance.new("Frame")
        f.Name=name
        f.BorderSizePixel=0
        f.BackgroundColor3=color
        f.Size=size
        f.Position=pos
        f.ZIndex=z
        f.Parent=host
        return f
    end
    local function dress(body,seg)
        local course=detail(body,"Masonry",ivory,UDim2.fromScale(1,1),UDim2.fromScale(0,0),1)
        course.BackgroundTransparency=1
        local face=detail(course,"Facets",ivory,UDim2.new(1,-4,.56,0),UDim2.new(0,2,.26,0),1)
        -- Recessed joints and a light-catching bevel. Build once, then inherit the deck transform.
        local count=math.clamp(math.round((seg.b-seg.a)/(if forge then 13 else 9)),2,7)
        local stops={key(0,dark)}
        for j=1,count-1 do
            local u=(j+.09*math.sin(j*7+seg.id))/count
            local joint=if forge then metal else dark
            table.insert(stops,key(u-.032/count,stone))
            table.insert(stops,key(u,joint))
            table.insert(stops,key(u+.033/count,top))
        end
        table.insert(stops,key(1,stone))
        grade(face,if crystal then 6 else 0,stops)
        face.BackgroundTransparency=if crystal then .28 else .47
        local size=if seg.kind=="stable" then 25 else 11
        for j=1,3 do
            local q=j/4
            local cut=detail(course,"Corbel",ivory,UDim2.fromOffset(size,size),UDim2.fromScale(q,.78),2)
            cut.AnchorPoint=Vector2.new(.5,.5)
            cut.Rotation=45
            grade(cut,if crystal then 0 else 45,{key(0,metal),key(.46,stone),key(.49,dark),key(.82,dark),key(1,metal)})
            local gem=detail(cut,"Inset",metal,UDim2.fromScale(.4,.4),UDim2.fromScale(.3,.3),3)
            gem.BackgroundTransparency=if forge or crystal then .08 else .48
        end
        return course
    end
    local platforms={}
    for _,seg in d.segments do
        local body=frame("Platform"..seg.id,ivory,5)
        local edge=Instance.new("UIStroke")
        edge.Color=dark
        edge.Thickness=1.5
        edge.Parent=body
        grade(body,90,{key(0,top),key(.16,metal),key(.2,dark),key(.29,stone),key(.77,dark),key(.84,stone),key(1,dark)})
        local course=dress(body,seg)
        local cap=frame("Footing"..seg.id,top,6)
        grade(cap,90,{key(0,ivory),key(.48,ivory),key(1,rgb(165,155,159))})
        local trim=frame("LowerTrim"..seg.id,ivory,5)
        grade(trim,90,{key(0,metal),key(.26,stone),key(1,dark)})
        local bolts={}
        for i=1,3 do
            local bolt=frame("PlatformInlay",top,7)
            bolt.AnchorPoint=Vector2.new(.5,.5)
            bolt.Rotation=if forge then 0 else 45
            table.insert(bolts,bolt)
        end
        platforms[seg.id]={body=body,cap=cap,trim=trim,bolts=bolts,edge=edge,course=course}
    end
    local lava=frame("MagmaSurface",rgb(239,87,27),4)
    lava.Visible=false
    local lavaGradient=Instance.new("UIGradient")
    lavaGradient.Rotation=90
    lavaGradient.Color=ColorSequence.new(rgb(255,224,109),rgb(127,17,16))
    lavaGradient.Parent=lava
    local boundaryWest=frame("ClosingWest",rgb(111,49,154),4)
    local boundaryEast=frame("ClosingEast",rgb(111,49,154),4)
    boundaryWest.BackgroundTransparency=.5;boundaryEast.BackgroundTransparency=.5
    boundaryWest.Visible=false;boundaryEast.Visible=false
    local wind=frame("WindWarning",accent,4)
    wind.Size=UDim2.fromScale(1,.027);wind.BackgroundTransparency=.4;wind.Visible=false
    local waypoint=frame("MasteryCheckpoint",rgb(250,218,117),8)
    waypoint.Visible=false
    waypoint.BackgroundTransparency=.65
    local marker=Instance.new("UICorner");marker.CornerRadius=UDim.new(1,0);marker.Parent=waypoint
    local markerEdge=Instance.new("UIStroke");markerEdge.Color=rgb(255,244,179);markerEdge.Thickness=4;markerEdge.Parent=waypoint
    local crystals={}
    for i=1,3 do
        local f=frame("BreakableCrystal"..i,accent,8)
        f.Rotation=45;f.Visible=false
        local st=Instance.new("UIStroke");st.Color=Color3.new(1,1,1);st.Thickness=3;st.Parent=f
        crystals[i]=f
    end
    local function px(x)return (x/160+.5)*1672 end
    local function py(y)return (.5-y/90)*941 end
    local view={}
    function view:draw(t,state,f)
        for _,v in platforms do v.body.Visible=false;v.cap.Visible=false;v.trim.Visible=false;for _,b in v.bolts do b.Visible=false end end
        local function drawSegment(seg,ghost)
            local v=platforms[seg.id]
            if not v then return end
            local a,b=px(seg.a),px(seg.b)
            local c,e=py(seg.c),py(seg.d)
            local span=math.sqrt((b-a)^2+(e-c)^2)
            local angle=math.deg(math.atan2(e-c,b-a))
            -- Move each strip along the deck normal so its rotated top meets the contact line.
            local nx,ny=(c-e)/span,(b-a)/span
            local height=if seg.oneWay then 18 else 38
            local x,y=(a+b)/2,(c+e)/2
            local alpha=if ghost then .78 else 0
            local color=if seg.warning then rgb(255,100,64) elseif seg.mechanic=="bounce" then rgb(115,232,187) else top
            for _,o in {v.body,v.cap,v.trim} do o.AnchorPoint=Vector2.new(.5,.5);o.Rotation=angle;o.Visible=true end
            v.body.Size=UDim2.fromOffset(span,height)
            v.body.Position=UDim2.fromOffset(x+nx*height/2,y+ny*height/2)
            v.body.BackgroundTransparency=alpha
            v.course.Visible=not ghost
            v.edge.Transparency=if ghost then .87 else .08
            v.cap.Size=UDim2.fromOffset(span,5)
            v.cap.Position=UDim2.fromOffset(x+nx*2.5,y+ny*2.5)
            v.cap.BackgroundColor3=color
            v.cap.BackgroundTransparency=if ghost then .82 else 0
            v.trim.Size=UDim2.fromOffset(span-4,4)
            v.trim.Position=UDim2.fromOffset(x+nx*(height-4),y+ny*(height-4))
            v.trim.BackgroundTransparency=alpha
            for i,bolt in v.bolts do
                local q=i/4
                bolt.Size=UDim2.fromOffset(5,5)
                bolt.Position=UDim2.fromOffset(a+(b-a)*q+nx*height*.52,c+(e-c)*q+ny*height*.52)
                bolt.Visible=not ghost
            end
        end
        for _,s in f.segments do drawSegment(s,false) end
        for _,s in f.ghosts or {} do drawSegment(s,true) end
        lava.Visible=f.lavaY~=nil
        if f.lavaY then lava.Position=UDim2.fromOffset(0,py(f.lavaY));lava.Size=UDim2.fromOffset(1672,math.max(0,941-py(f.lavaY))) end
        boundaryWest.Visible=f.blastX~=nil and f.blastX<80;boundaryEast.Visible=boundaryWest.Visible
        if boundaryWest.Visible then
            boundaryWest.Position=UDim2.fromScale(0,0);boundaryWest.Size=UDim2.fromOffset(px(-f.blastX),941)
            boundaryEast.Position=UDim2.fromOffset(px(f.blastX),0);boundaryEast.Size=UDim2.fromOffset(1672-px(f.blastX),941)
        end
        wind.Visible=f.wind~=nil and f.wind~=0
        if wind.Visible then wind.Position=UDim2.fromScale(0,.18+.025*math.sin(t*2)) end
        waypoint.Visible=f.waypoint~=nil
        if f.waypoint then
            local z=f.waypoint
            local diameter=z.r*2*1672/160
            waypoint.Size=UDim2.fromOffset(diameter,diameter)
            waypoint.Position=UDim2.fromOffset(px(z.x)-diameter/2,py(z.y)-diameter/2)
            waypoint.BackgroundTransparency=.60+.12*math.sin(t*5)
        end
        for i,v in crystals do
            local z=f.targets and f.targets[i]
            v.Visible=z~=nil and z.hp>0
            if v.Visible then
                v.Position=UDim2.fromOffset(px(z.x)-17,py(z.y)-17);v.Size=UDim2.fromOffset(34,34)
                v.BackgroundTransparency=.1+(1-z.hp/(z.maxHp or f.config.targetHP))*.5
            end
        end
    end
    local changed=shared:GetAttributeChangedSignal(attribute):Connect(bindHorizon)
    function view:close()
        changed:Disconnect()
        root:Destroy()
    end
    return view
end

local function canvas(self,id)
    local pane=screen(self,id)
    pane.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local board=Instance.new("Frame")
    board.BackgroundTransparency=1
    board.Name="Board"
    board.Size=UDim2.fromOffset(1672,941)
    board.ClipsDescendants=true
    board.Parent=pane
    local accent=Color3.fromHex(Stage.design(id).tone)
    local tint=rgb(11,19,38):Lerp(accent,.14)
    block(self.model,"Sky extension",V(640,540,.2),F(0,0,-61),tint,light)
    self.canvas=if Stage.regional(id) then regionalCanvas(board,id) else require(script.Parent.RingCanvas).new(board,id)
end

local function releaseCue(self)
    if self.cueHUD and self.cueHUD.stageCue==self.stageCue then self.cueHUD.stageCue=nil end
    if self.stageCue then self.stageCue:Destroy() end
    self.cueHUD,self.stageCue,self.lessonCue=nil,nil,nil
end

local function bindCue(self,hud)
    if self.cueHUD==hud and self.stageCue and self.stageCue.Parent==hud.roundUI then return end
    releaseCue(self)
    local label=Instance.new("TextLabel")
    label.Name="StageMechanicCue"
    label.AnchorPoint=Vector2.new(.5,0)
    label.BackgroundColor3=rgb(9,13,27)
    label.BackgroundTransparency=.18
    label.BorderSizePixel=0
    label.Font=Enum.Font.GothamBold
    label.TextColor3=rgb(255,249,230)
    label.TextStrokeTransparency=.8
    label.TextWrapped=true
    label.TextScaled=false
    label.Text=""
    label.Visible=false
    label.ZIndex=2
    label.Active=false
    local round=Instance.new("UICorner")
    round.CornerRadius=UDim.new(0,6)
    round.Parent=label
    label.Parent=hud.roundUI
    self.cueHUD,self.stageCue=hud,label
    self.lessonCue=hud.roundUI:FindFirstChild("SmashLesson")
    hud.stageCue=label
end

local function updateCue(self,t,state)
    local hud,label=self.cueHUD,self.stageCue
    if not hud or not label then return end
    if not hud.roundUI.Visible or (hud.settings and hud.settings.panel.Visible)
        or (self.lessonCue and self.lessonCue.Visible) then
        label.Visible=false
        return
    end
    local l,top,r=hud:safeRect()
    local origin=hud.roundUI.AbsolutePosition
    local leftCard,rightCard=hud.cards[1].root,hud.cards[2].root
    local leftEdge=leftCard.AbsolutePosition.X-origin.X+leftCard.AbsoluteSize.X
    local rightEdge=rightCard.AbsolutePosition.X-origin.X
    local cardTop=math.min(leftCard.AbsolutePosition.Y,rightCard.AbsolutePosition.Y)-origin.Y
    local cardBottom=math.max(leftCard.AbsolutePosition.Y+leftCard.AbsoluteSize.Y,
        rightCard.AbsolutePosition.Y+rightCard.AbsoluteSize.Y)-origin.Y
    local width=math.min(330,rightEdge-leftEdge-16)
    local x,y=(leftEdge+rightEdge)*.5,cardTop+5
    local compact=width<245
    if compact then
        width=math.min(300,r-l-20)
        x=(l+r)*.5
        -- The compact series layout reserves a full header row above its
        -- timer and controls. Reuse it instead of covering the playing plane.
        local firstControl=math.huge
        for _,button in {hud.clock or hud.leave,hud.settings and hud.settings.button,hud.seriesLeave} do
            if button and button.Visible then
                firstControl=math.min(firstControl,button.AbsolutePosition.Y-origin.Y)
            end
        end
        y=if firstControl-top>=35 then top+4 else cardBottom+5
    end
    if width<180 or y<top or y>hud.roundUI.AbsoluteSize.Y*.58 then
        label.Visible=false
        return
    end
    local text,urgent=Stage.cue(self.id,t,state,self.stageFrame)
    if label.Text~=text then label.Text=text end
    local color=if urgent then gold else rgb(255,249,230)
    if label.TextColor3~=color then label.TextColor3=color end
    local size=UDim2.fromOffset(width,if compact then 29 else 30)
    local pos=UDim2.fromOffset(x,y)
    if label.Size~=size then label.Size=size end
    if label.Position~=pos then label.Position=pos end
    local points=if compact then 12 else 14
    if label.TextSize~=points then label.TextSize=points end
    label.Visible=text~=""
end

function View:bindHUD(hud)
    bindCue(self,hud)
    if not self.canvas then return end
    self.wideState=nil
    self.frameHUD=hud
    if not self.savedMasks then
        self.savedMasks={}
        for i,mask in hud.masks do
            self.savedMasks[i]=mask.Visible
            mask.Visible=false
        end
    end
end
function View:close()
    if self.closed then return end
    releaseCue(self)
    if self.frameHUD then
        if self.savedMasks then
            for i,visible in self.savedMasks do self.frameHUD.masks[i].Visible=visible end
            self.savedMasks=nil
        end
        self.frameHUD:layout()
        self.frameHUD=nil
    end
    self.closed=true
    if self.canvas then
        local ok,why=pcall(self.canvas.close,self.canvas)
        self.canvas=nil
        if not ok then warn("Ring canvas release",why) end
    end
    if self.paint then
        for _,layer in self.paint do layer.release() end
        self.paint=nil
    end
    self.sky=nil
    self.model:Destroy()
    self.bank:clear()
end
function View.new(id)
    local self=setmetatable({model=Instance.new("Model"),id=id,bank=Bank.new()},View)
    local ok,err=pcall(function()
        self.model.Name=Stage.names[id]
        if id>=8 then
            canvas(self,id)
        else
            layer(self,id,self.bank)
        end
        if id<=2 then
            self.bank:read(if id==1 then "Cargo" else "Bridge")
            self.motion=if id==1 then hoist(self) else bridge(self)
            self.ledges=ledges(self)
            self.particles=embers(self)
            self.bank:releaseTemplates()
            mountSky(self,id)
        elseif id<=7 then
            self.paint={}
            mountPainted(self,id,"StageMotion",false)
            mountPainted(self,id,"MovingArt",true)
        end
        self.model:SetAttribute("ActiveSurfaceTriangles",self.bank.placed)
        self.model:SetAttribute("RingIndex",id)
        self:draw(0)
        self.model.Parent=workspace
    end)
    if not ok then self:close() error(err) end
    return self
end

-- The camera, renderer, poses and shadows read a single immutable frame.
-- Network packets can update map state at an unchanged match time.
function View:segments(t,state)
    if self.sampledAt~=t or self.sampledState~=state then
        if self.canvas then
            self.stageFrame=Stage.frame(self.id,t,state)
            self.contours=self.stageFrame.segments
        else
            self.contours=Stage.sample(self.id,t,state)
        end
        self.sampledAt,self.sampledState=t,state
    end
    return self.contours
end
function View:surfaceAt(x,y,ground)
    if self.closed then return nil end
    self:segments(self.contourTime or 0,self.mapState)
    local best
    for _,r in self.contours do
        if r.b-r.a>.001 and x>=r.a and x<=r.b then
            local h=r.c+(r.d-r.c)*(x-r.a)/(r.b-r.a)
            if ground==r.id and math.abs(y-h)<2 then return h end
            if h<=y+.22 and (not best or h>best) then best=h end
        end
    end
    return best
end

function View:draw(t,state)
    if self.closed then return end
    self.mapState=state
    self.contourTime=t
    if self.canvas then
        self:segments(t,state)
        updateCue(self,t,state)
        self.canvas:draw(t,state,self.stageFrame)
        return
    end
    updateCue(self,t,state)
    if self.motion then
        self.motion(t)
        self.ledges(t)
        self.particles(t)
    elseif self.paint then
        for _,layer in self.paint do layer.update(t) end
    end
    if self.sky then self.sky() end
end
-- A fighter's feet and the painted floor are both on z=0. Use the actual
-- letterboxed viewport and the currently visible controls for composition.
local function blockArea(f,g,origin)
    if not g or not g.Visible then return end
    local size=g.AbsoluteSize
    if size.X<=0 or size.Y<=0 then return end
    f.count+=1
    local rect=f.blocks[f.count] or {}
    f.blocks[f.count]=rect
    local pos=g.AbsolutePosition-origin
    rect.l,rect.r=pos.X,pos.X+size.X
    rect.t,rect.b=pos.Y,pos.Y+size.Y
end
local function controlAreas(f,hud,skills,settings,items,dt)
    local panel=hud.roundUI
    local size=panel.AbsoluteSize
    f.refresh-=dt
    if f.refresh>0 and f.w==size.X and f.h==size.Y and f.touch==hud.mobile then return end
    f.refresh=.12
    f.w,f.h,f.touch,f.count=size.X,size.Y,hud.mobile,0
    local origin=panel.AbsolutePosition
    blockArea(f,hud.clock or hud.leave,origin)
    blockArea(f,hud.stageCue,origin)
    blockArea(f,settings.button,origin)
    blockArea(f,hud.seriesLeave,origin)
    for _,card in hud.cards do blockArea(f,card.root,origin) end
    if hud.mobile and hud.touch.Visible then
        blockArea(f,hud.thumb,origin)
        for _,button in hud.keys do blockArea(f,button,origin) end
    end
    blockArea(f,skills.bar,origin)
    if skills.bar.Visible then blockArea(f,skills.info,origin) end
    if items and items.Visible and not items.Active then
        -- The transparent rack spans the screen. Frame only the painted
        -- gear and item buttons, leaving the fight between them unobstructed.
        for _,button in items:GetChildren() do
            if button:IsA("GuiButton") then blockArea(f,button,origin) end
        end
    else
        blockArea(f,items,origin)
    end
end
local function clampCenter(x,lo,hi)
    if lo>hi then return (lo+hi)*.5 end
    return math.clamp(x,lo,hi)
end
local function damp(x,target,band,rate,dt)
    local distance=target-x
    if math.abs(distance)<=band then return x end
    return x+(distance-math.sign(distance)*band)*(1-math.exp(-rate*dt))
end
-- A soft horizontal fringe prevents vertical pops at button corners.
local function safeBand(f,hero,floorY,cx,k)
    local x=f.w*.5+(hero.x-cx)*k
    local radius,fade=3*k+2,math.max(k*6,18)
    local top,bottom=0,f.h
    local head,feet=0,f.h
    for i=1,f.count do
        local a=f.blocks[i]
        local distance=math.max(a.l-x,x-a.r)
        if distance<radius+fade then
            local weight=math.clamp(1+(radius-distance)/fade,0,1)
            local core=math.clamp(1+(2*k+1-distance)/(2*k),0,1)
            if a.t+a.b<f.h then
                head=math.max(head,(a.b+1)*core)
                top=math.max(top,(a.b+5)*weight)
            else
                feet=math.min(feet,f.h-(f.h-a.t+1)*core)
                bottom=math.min(bottom,f.h-(f.h-a.t+5)*weight)
            end
        end
    end
    if hero.gravity==-1 then
        return floorY+2+(top-f.h*.5)/k,hero.y-10+(bottom-f.h*.5)/k,
            hero.y-1.25+(head-f.h*.5)/k,hero.y-7.75+(feet-f.h*.5)/k
    end
    return hero.y+10+(top-f.h*.5)/k,floorY-2+(bottom-f.h*.5)/k,
        hero.y+7.75+(head-f.h*.5)/k,hero.y+1.25+(feet-f.h*.5)/k
end
-- Only sample a nearby landing when airborne. This reads simulation contours
-- at the displayed time, never a screenshot, a future frame or a physics ray.
local function landingHeight(view,f,state,p,dt)
    local g=p.gravity or 1
    if f.gravity~=g then f.gravity,f.floor,f.untilFloor=g,nil,0 end
    f.untilFloor-=dt
    if p.ground or (p.vy or 0)*g>10 then
        f.floor=nil
        f.untilFloor=0
    elseif f.untilFloor<=0 then
        f.untilFloor=.08
        f.floor=nil
        local x=p.x+math.clamp((p.vx or 0)*.14,-7,7)
        for _,r in view:segments(state.time,state.ringMap) do
            if r.stable~=false and (not r.gravity or r.gravity==g) and x>=r.a and x<=r.b and r.b-r.a>.001 then
                local y=r.c+(r.d-r.c)*(x-r.a)/(r.b-r.a)
                local delta=(p.y-y)*g
                if delta>=-.1 and delta<=19 and (not f.floor or (y-f.floor)*g>0) then f.floor=y end
            end
        end
    end
    return if g==-1 then math.max(p.y,f.floor or p.y) else math.min(p.y,f.floor or p.y)
end
-- Reserve just the horizontal span of each visible top control. Ignore a
-- distant platform above the frame when the camera follows a low landing.
local function upperClearance(view,state,f,k,cx,cy)
    local limit=-math.huge
    for _,s in view:segments(state.time,state.ringMap) do
        if s.b<=s.a then continue end
        local l,r=f.w*.5+(s.a-cx)*k,f.w*.5+(s.b-cx)*k
        if l>=f.w or r<=0 then continue end
        for i=1,f.count do
            local b=f.blocks[i]
            if b.b<f.h*.46 and b.l<r and b.r>l then
                local slope=(s.d-s.c)/(r-l)
                local left=s.c+math.max(0,b.l-l)*slope
                local right=s.d-math.max(0,r-b.r)*slope
                local top=math.max(left,right)
                if f.h*.5-(math.min(left,right)-cy)*k>=-4 then
                    limit=math.max(limit,top+(b.b+6-f.h*.5)/k)
                end
            end
        end
    end
    return limit
end
-- Static full-stage composition for the countdown and reduced-motion view.
-- Hold the adjustment until a resize. Do not chase an orbiting car.
function View:wide(state,hud,skills,settings,items)
    if not self.canvas then return 1,0,0 end
    local size=hud.roundUI.AbsoluteSize
    local f=self.wideState
    if not f or f.w~=size.X or f.h~=size.Y or f.touch~=hud.mobile then
        f={blocks={},refresh=0}
        self.wideState=f
        controlAreas(f,hud,skills,settings,items,0)
        local k=math.min(f.w/160,f.h/90)
        f.y=if k>.01 then math.clamp(upperClearance(self,state,f,k,0,0),0,8) else 0
    end
    return 1,0,f.y
end
function View.follow(view,state,seat,dt,reduced,hud,skills,settings,items)
    view.frameHUD=hud
    local p,q=state.players[seat],state.players[3-seat]
    if reduced or not p or p.concealed or (p.stocks or 1)<=0 or (p.respawn or 0)>0
        or (q and q.carryFrom and (q.respawn or 0)>0) then
        view.followState=nil
        if view.canvas and reduced then return view:wide(state,hud,skills,settings,items) end
        return 1,0,0
    end
    -- Never use a concealed rival's location, including during knockback.
    if not q or q.concealed or q.hidden==true or (q.stocks or 1)<=0 or (q.respawn or 0)>0 then q=p end
    local f=view.followState
    if not f then
        f={x=0,y=0,u=1,leadX=0,leadY=0,untilFloor=0,refresh=0,blocks={}}
        view.followState=f
    end
    dt=math.clamp(dt,0,1/12)
    controlAreas(f,hud,skills,settings,items,dt)
    local floorY=landingHeight(view,f,state,p,dt)
    local vx,vy=p.vx or 0,p.vy or 0
    f.leadX=damp(f.leadX,math.clamp(vx*.13,-7,7),0,9,dt)
    f.leadY=damp(f.leadY,math.clamp(vy*.078,-5.2,3.6),0,8,dt)
    local dx,dy=q.x-p.x,q.y-p.y
    local spreadX=math.clamp(math.sign(dx)*((q.vx or 0)-vx)*.1,0,13)
    local spreadY=math.clamp(math.sign(dy)*((q.vy or 0)-vy)*.08,0,10)
    local left=math.clamp(math.min(p.x,q.x)-6,-80,80)
    local right=math.clamp(math.max(p.x,q.x)+6,-80,80)
    local pg,qg=p.gravity or 1,q.gravity or 1
    local low=math.clamp(math.min(if pg<0 then p.y-9 else floorY,
        if qg<0 then q.y-9 else q.y)-2,-45,45)
    local high=math.clamp(math.max(if pg<0 then floorY+2 else p.y+11,
        if qg<0 then q.y+2 else q.y+11),-45,45)
    -- u is the fraction of the painting in view. The hard bounds include
    -- both bodies and the nearby landing even on a single-frame launch.
    local required=math.max((right-left)/160,(high-low)/90)
    local target=math.min(1,math.max(if f.touch then .625 else .66,
        (math.abs(dx)+spreadX+32)/145,(math.abs(dy)+spreadY+27)/(if f.touch then 69 else 76)))
    -- Blend toward full view in the last four studs before an edge.
    local gap=math.min(80+left,80-right,45-high,45+low)
    target=math.max(target,1-gap*.1)
    f.u=math.max(required,damp(f.u,target,.001,if target>f.u then 10 else 2.9,dt))
    local rw,rh=80*f.u,45*f.u
    local x1,x2=math.max(-80+rw,right-rw),math.min(80-rw,left+rw)
    local y1,y2=math.max(-45+rh,high-rh),math.min(45-rh,low+rh)
    local tx=clampCenter(p.x+.24*dx+f.leadX,x1,x2)
    local ty=p.y+3*pg+.21*dy+f.leadY
    f.x=clampCenter(damp(f.x,tx,.42,7.5,dt),x1,x2)
    local k=math.min(f.w/160,f.h/90)/f.u
    -- Use the edge behind controls when the normal view hides a local landing.
    -- Keep both in-bounds bodies inside the camera at every zoom level.
    local allowance=27*f.u
    local floorLimit,ceilingLimit=math.max(high-rh,y1-allowance),math.min(low+rh,y2+allowance)
    if k>.01 then
        local a,b,pa,pb=safeBand(f,p,floorY,f.x,k)
        if math.abs(p.y+4*pg)<=45 and math.abs(p.x)<=80 then
            -- A control may be taller than the old 12-unit overscan.
            -- Only borrow as much space behind it as the local hero needs.
            y1=math.max(floorLimit, math.min(y1,b))
            y2=math.min(ceilingLimit, math.max(y2,a))
        end
        if q~=p then
            -- Fit both torso intervals before trying to show the landing.
            local _,_,qa,qb=safeBand(f,q,q.y,f.x,k)
            local lo,hi=math.max(qa,floorLimit),math.min(qb,ceilingLimit)
            if lo<=hi then
                local lowP,highP=math.max(pa,floorLimit),math.min(pb,ceilingLimit)
                -- A large pan is only useful if it clears both fighters.
                local reach=45-rh+21*f.u
                local both=lowP<=hi and highP>=lo
                if lowP<=highP and (both or lowP<=reach and highP>=-reach)
                    and math.abs(p.y+4*pg)<=45 and math.abs(p.x)<=80 then
                    if both then
                        lo,hi=math.max(lo,lowP),math.min(hi,highP)
                    else
                        lo,hi=lowP,highP
                    end
                end
                y1,y2=math.min(y1,hi),math.max(y2,lo)
                a,b=math.clamp(a,lo,hi),math.clamp(b,lo,hi)
            end
        end
        ty=clampCenter(ty,a,b)
    end
    if view.canvas and k>.01 then
        local halfWidth=f.w*.5/k
        local maxPan=math.max(0,80-halfWidth)
        local cx=math.clamp(f.x,-maxPan,maxPan)
        local floorClearance=upperClearance(view,state,f,k,cx,clampCenter(ty,y1,y2))
        -- Keep local and opponent bodies in frame ahead of this preference.
        if floorClearance>y1 and floorClearance<=ceilingLimit then
            y1=floorClearance
            y2=math.max(y1,y2)
        end
    end
    ty=clampCenter(ty,y1,y2)
    -- Limit HUD-driven corrections. Physical framing still has priority.
    local delta=damp(f.y,ty,.58,7.2,dt)-f.y
    f.y=clampCenter(f.y+math.clamp(delta,-78*dt,78*dt),floorLimit,ceilingLimit)
    return 1/f.u,f.x,f.y
end
function View.camera(zoom,x,y,view)
    local cam=workspace.CurrentCamera
    if not cam then return end
    local size=cam.ViewportSize
    local aspect=size.X/math.max(1,size.Y)
    local z=math.clamp(zoom or 1,1,1.72)
    local dx,dy=80*(1-1/z),45*(1-1/z)
    local hud=view and view.frameHUD
    local extra=if hud then 27/z else 0
    x,y=math.clamp(x or 0,-dx,dx),math.clamp(y or 0,-dy-extra,dy+extra)
    if view and view.canvas then
        -- The camera is perspective. At the hero plane its actual horizontal
        -- half-width depends on device aspect, even at identical zoom.
        local halfWidth=math.max(80,45*aspect)/z
        local panX=math.max(0,80-halfWidth)
        x=math.clamp(x,-panX,panX)
    elseif hud then
        -- Clip only beyond the real painting. Physical platforms and actors
        -- continue to share the same projection.
        local base=math.min(size.X/160,size.Y/90)
        local edge=math.max(0,(size.Y-base*90)*.5)
        local top=math.ceil(edge+math.max(0,y-dy)*base*z)
        local bottom=math.ceil(edge+math.max(0,-y-dy)*base*z)
        if hud.masks[3].Size.Y.Offset~=top or hud.masks[4].Size.Y.Offset~=bottom then
            hud.masks[3].Size=UDim2.new(1,0,0,top)
            hud.masks[4].Position=UDim2.new(0,0,1,-bottom)
            hud.masks[4].Size=UDim2.new(1,0,0,bottom)
        end
    end
    cam.CameraType=Enum.CameraType.Scriptable
    cam.FieldOfViewMode=Enum.FieldOfViewMode.Vertical
    cam.FieldOfView=math.deg(2*math.atan(math.max(45,80/math.max(aspect,.1))/(600*z)))
    -- Keep the projected camera center registered even on the distant matte.
    if view then
        view.skyX,view.skyY=x,y
        view.plate.CFrame=F(-x*.1,-y*.1,-60.05)
    end
    cam.CFrame=F(x,y,600)
    cam.Focus=F(x,y,0)
end
return View
