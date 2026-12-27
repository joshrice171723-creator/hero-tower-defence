local function battleGates(root,hits)
    local Pieces=require(script.Parent.Pieces)
    local Pilot=require(script.Parent.Pilot)
    local F,R,rgb,M=CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
    local pi=math.pi
    local gilt,bronze,ink=rgb(231,177,85),rgb(144,84,43),rgb(28,32,53)
    local oak,walnut,linen=rgb(142,85,58),rgb(83,46,44),rgb(255,234,186)
    local steel,snow=rgb(185,198,219),rgb(232,243,255)
    local fabrics={rgb(33,100,161),rgb(158,53,45)}
    for index,g in Plaza.duelGates do
        local model=Instance.new("Model")
        model.Name=g.title.." - "..g.attendant
        local site={kind="signup",index=index,x=g.x*16,y=Plaza.center+g.n*16}
        local base=F(g.x,0,-site.y/16)*R(0,math.rad(g.yaw),0)
        local cloth=fabrics[index]
        local shade=cloth:Lerp(ink,.56)
        local function register(p)
            if p:IsA("BasePart") then
                p.Anchored=true
                p.CanCollide,p.CanTouch,p.CanQuery=false,false,true
                hits[p]=site
            end
        end
        local function part(name,f,w,h,d,c,mat)
            local p=Instance.new("Part")
            p.Name,p.Size,p.CFrame=name,V(w,h,d),base*f
            p.Color,p.Material=c,mat or M.Wood
            p.CastShadow=math.min(w,h,d)>.38 and mat~=M.Neon
            register(p)
            p.Parent=model
            return p
        end
        local function inscription(board,title,tint)
            local gui=Instance.new("SurfaceGui")
            gui.Face,gui.Adornee=Enum.NormalId.Back,board
            gui.LightInfluence,gui.Active,gui.MaxDistance=0,false,160
            gui.CanvasSize=Vector2.new(960,math.round(960*board.Size.Y/board.Size.X))
            gui.Parent=board
            local text=Instance.new("TextLabel")
            text.BackgroundTransparency=1
            text.Size,text.Position=UDim2.fromScale(.94,.86),UDim2.fromScale(.03,.07)
            text.TextScaled,text.TextColor3,text.Text=true,tint,title
            text.Font=Enum.Font.GothamBold
            text.Parent=gui
        end
        -- The marker is the customer's position. Keep the aisle in front clear.
        part("Slate footing",F(0,.24,-6.8),15,.48,8.4,ink,M.Slate)
        part("Timber floor",F(0,.55,-6.8),14.6,.23,8.1,oak,M.WoodPlanks)
        part("Runner",F(0,.15,-1.13),6,.09,3.1,shade,M.Fabric)
        for _,s in {-1,1} do
            part("Runner braid",F(2.76*s,.21,-1.13),.15,.04,3.05,gilt,M.Fabric)
            local post=F(6.63*s,0,-4.2)
            part("Carved upright",post*F(0,5.7,0),.82,10.8,.82,walnut)
            part("Reed",post*F(0,5.6,.42),.19,9.3,.09,oak)
            for _,y in {1.1,3.4,9.75,10.5} do
                part("Ferrule",post*F(0,y,0),1.09,.31,1.09,gilt,M.Metal)
            end
            part("Knee brace",post*F(-s*1.1,9.45,0)*R(0,0,s*.78),.49,3.35,.57,oak)
            local lamp=post*F(-s*1.32,7.08,.62)
            part("Suspension",lamp*F(0,1.7,0),.12,2.24,.12,bronze,M.Metal)
            local glass=part("Honey glass",lamp,.7,1.21,.7,linen,M.Neon)
            if s==-1 then
                local light=Instance.new("PointLight")
                light.Brightness,light.Range,light.Color=1.15,12,linen
                light.Parent=glass
            end
            for _,j in {-1,1} do
                part("Lamp cap",lamp*F(0,j*.66,0),.98,.19,.98,bronze,M.Metal)
                part("Cage",lamp*F(j*.34,0,.35),.084,1.27,.084,gilt,M.Metal)
            end
        end
        part("Backcloth",F(0,5.95,-10.68),14,10.6,.3,shade,M.Fabric)
        for i=-4,4 do
            local strip=F(i*1.86,12.11,-6.67)*R(.29,0,0)
            local c=i%2==0 and cloth or shade
            part("Striped pavilion",strip,1.865,.34,10,c,M.Fabric)
            part("Snow mantle",strip*F(0,.22,-3.55),1.866,.17,2.84,snow,M.Snow)
            local tip=F(i*1.86,10.27,-1.87)
            part("Valance",tip,1.86,.94,.19,c,M.Fabric)
            part("Fold",tip*F(0,-.41,0)*R(0,0,pi/4),1.29,1.29,.18,c,M.Fabric)
            part("Tassel",tip*F(0,-1.29,0)*R(0,0,pi/4),.24,.24,.2,gilt,M.Metal)
        end
        local crest=F(0,12.42,-2.14)
        part("Carved fascia",crest,16.3,3.31,.52,bronze)
        part("Gold leaf",crest*F(0,0,.29),16,3.04,.14,gilt,M.Metal)
        inscription(part("Enamel",crest*F(0,0,.4),15.63,2.66,.14,ink,M.Slate),g.title,g.color)
        for _,s in {-1,1} do
            local endcap=crest*F(8*s,0,.44)*R(0,0,pi/4)
            part("Sign brooch",endcap,1.35,1.35,.31,gilt,M.Metal)
            part("Cabochon",endcap*F(0,0,.21),.83,.83,.24,g.color,M.Neon)
        end
        local desk=F(0,0,-3.94)
        part("Panelled counter",desk*F(0,1.91,0),12.55,2.51,2.12,walnut,M.WoodPlanks)
        part("Brass nosing",desk*F(0,3.16,0),13.21,.2,2.67,gilt,M.Metal)
        part("Writing surface",desk*F(0,3.39,0),13.37,.33,2.78,oak)
        part("Apron",desk*F(0,1.94,1.1),8.8,2.31,.16,cloth,M.Fabric)
        inscription(part("Keeper",desk*F(0,2,1.22),8.46,1.61,.14,ink,M.Slate),g.attendant,linen)
        for _,s in {-1,1} do
            local mount=desk*F(s*5.22,1.92,1.17)*R(0,0,pi/4)
            part("Escutcheon",mount,1.24,1.24,.22,gilt,M.Metal)
            part("Inlay",mount*F(0,0,.15),.85,.85,.17,shade,M.Slate)
            local page=desk*F(2.21+s*.69,3.69,.1)*R(0,-.09,s*.11)
            part("Register",page,1.39,.18,1.83,linen,M.Sandstone)
            for j=-2,2 do
                part("Ledger line",page*F(0,.1,j*.27),.95,.023,.048,bronze)
            end
        end
        part("Quill",desk*F(3.94,4.34,.24)*R(0,0,-.43),.17,1.64,.15,linen,M.Fabric)
        part("Inkwell",desk*F(3.66,3.81,.24),.53,.5,.53,ink,M.Glass)
        local display=desk*F(-3.5,3.56,0)
        if index==1 then
            for _,s in {-1,1} do
                local sword=display*F(.71*s,.83,0)*R(0,0,.67*s)
                part("Practice blade",sword*F(0,.69,0),.31,2.32,.31,linen)
                part("Guard",sword*F(0,-.37,0),1.15,.21,.47,gilt,M.Metal)
                part("Grip",sword*F(0,-.79,0),.25,.73,.25,walnut)
            end
        elseif index==2 then
            for k=-1,1 do
                local tower=display*F(k*1.18,0,0)
                local h=k==0 and 2.44 or 1.56
                part("Model keep",tower*F(0,h/2,0),1.08,h,1.14,steel,M.Brick)
                part("Arrow slit",tower*F(0,h-.55,.58),.2,.49,.04,ink,M.Slate)
                for _,s in {-1,1} do part("Merlon",tower*F(.4*s,h+.21,0),.38,.42,1.24,snow,M.Limestone) end
            end
        end
        model.Parent=root
        local team=Tiers.team[g.code]
        local actor,anchor,offset
        local archer=index==1
        local function pose(now)
            local phase=now*(archer and 1.65 or 1.31)+index*2
            local breath=math.sin(phase)*.045
            local turn=math.sin(phase*.57)*.052
            actor:PivotTo(anchor*F(0,breath,0)*R(0,turn,0)*offset)
        end
        local nextPose=0
        local motion=game:GetService("RunService").Heartbeat:Connect(function()
            if not actor or not model.Parent then return end
            local now=os.clock()
            if now<nextPose then return end
            nextPose=now+1/15
            pose(now)
        end)
        model.Destroying:Once(function()
            motion:Disconnect()
        end)
        -- Reuse the painted stand geometry without allocating another mesh or atlas.
        local function galleryHero()
            local pieces=workspace:FindFirstChild("Frostbound pieces")
            local hall=pieces and pieces:FindFirstChild("Crossroads")
            if not hall then return end
            for _,stand in hall:GetChildren() do
                if not stand:IsA("Model") or stand:GetAttribute("GalleryHero")~=g.code
                    or stand:GetAttribute("GalleryState")~="Detailed" then continue end
                local valid,parts=pcall(Pilot.standParts,g.code,stand)
                if not valid then continue end
                local pivot=stand:GetPivot()
                local hero=Instance.new("Model")
                hero.Name=g.attendant
                hero.WorldPivot=F()
                for _,part in parts do
                    if part:GetAttribute("ArtStorage")~="Opaque" or part.TextureContent.SourceType.Name~="Opaque"
                        or part.Transparency~=0 or part.LocalTransparencyModifier~=0 or not part.Archivable then
                        hero:Destroy()
                        return
                    end
                    local copy=part:Clone()
                    copy:ClearAllChildren()
                    copy.CFrame=pivot:ToObjectSpace(part.CFrame)
                    copy.Parent=hero
                end
                local complete=pcall(Pilot.standParts,g.code,hero)
                if complete then return hero end
                hero:Destroy()
            end
        end
        local function mount()
            local hero=galleryHero()
            local source="Gallery"
            if not hero then
                if actor then return false end
                local preview,view,_rig,_size,_center,ready=Pieces.preview(nil,g.code,team,false,true)
                preview.Parent=nil
                view:Destroy()
                hero=preview
                source=ready and "Preview" or "Standby"
            end
            if not model.Parent then hero:Destroy() return false end
            local box,size=hero:GetBoundingBox()
            local center=box.Position
            -- The desk ends at 3.95 and the hanging trim starts near 7.4.
            -- Align the top even when the bow or shield limits the scale.
            local scale=math.min(6.6/size.Y,8.6/size.X,5.75/size.Z)
            hero:ScaleTo(hero:GetScale()*scale)
            anchor=base*F(0,3.95,-7.15)*R(0,pi,0)
            offset=F(-center.X*scale,3.43-(center.Y+size.Y/2)*scale,-center.Z*scale)
            for _,p in hero:GetDescendants() do register(p) end
            if actor then
                for _,p in actor:GetDescendants() do hits[p]=nil end
                actor:Destroy()
            end
            actor=hero
            pose(os.clock())
            hero.Parent=model
            model:SetAttribute("AttendantSource",source)
            return source=="Gallery"
        end
        task.defer(function()
            while model.Parent do
                if mount() then return end
                task.wait(1)
            end
        end)
    end
end

