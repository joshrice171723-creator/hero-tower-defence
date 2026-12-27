local choice
local function closeDesk()
    if choice then choice:Destroy() choice=nil end
end
local function updateGate(show,s)
    if not show or not s or not s.hub then closeDesk() end
end
-- Authored sprite sheet. One image backs the frame, three actions and close.
local function archerDesk(host,s)
    local art=require(script.Parent.Crown).wingedSheet(host,true)
    if not art then return false end
    local function sprite(parent,name,box,x,y,w,h,action)
        local b=Instance.new(action and "ImageButton" or "ImageLabel")
        b.Name=name b.BackgroundTransparency=1
        b.ImageContent=art
        b.ImageRectOffset=Vector2.new(box[1],box[2])
        b.ImageRectSize=Vector2.new(box[3],box[4])
        b.Size=px(w,h)
        b.AnchorPoint=Vector2.new(.5,.5)
        b.Position=px(x+w/2,y+h/2)
        if action then
            local scale=Instance.new("UIScale",b)
            local function animate(to)
                game:GetService("TweenService"):Create(scale,TweenInfo.new(.11,Enum.EasingStyle.Quad),{Scale=to}):Play()
            end
            b.MouseEnter:Connect(function() animate(1.055) end)
            b.MouseLeave:Connect(function() animate(1) end)
            b.Activated:Connect(action)
        end
        b.Parent=parent
        return b
    end
    local panel=sprite(host,"BattleDesk",{0,0,960,346},0,0,960,346)
    panel.Active=true
    panel.Position=UDim2.fromScale(.5,.51)
    local scale=Instance.new("UIScale",panel)
    local function fit()
        scale.Scale=math.min(1,host.AbsoluteSize.X/976,host.AbsoluteSize.Y/370)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    local function caption(parent,value,x,y,w,h,size,tint)
        local label=Instance.new("TextLabel")
        label.Name="Caption" label.BackgroundTransparency=1
        label.Text=value label.Font=Enum.Font.GothamBlack
        label.TextColor3=tint or Color3.new(1,1,1)
        label.TextSize=size label.Size=px(w,h) label.Position=px(x,y)
        label.TextStrokeColor3=rgb(5,6,27) label.TextStrokeTransparency=.1
        label.Parent=parent
        return label
    end
    sprite(panel,"Close",{721,375,229,234},849,63,58,59,closeDesk)
    local title=caption(panel,"HERO DUEL",526,63,264,50,37)
    local trim=Instance.new("Frame",panel)
    trim.BackgroundColor3=gold trim.BorderSizePixel=0
    trim.Position=px(550,116) trim.Size=px(216,2)
    for _,x in {550,766} do
        local endcap=Instance.new("Frame",panel)
        endcap.Size=px(7,7) endcap.Position=px(x-3,114) endcap.Rotation=45
        endcap.BackgroundColor3=gold endcap.BorderSizePixel=0
    end
    local row=Instance.new("Frame",panel)
    row.Size=UDim2.fromScale(1,1) row.BackgroundTransparency=1
    local Crown=require(script.Parent.Crown)
    local theme=Crown.team(2)
    local function key(label,x,y,w,h,action,raised)
        local b=text(row,"",x,y,w,h,theme.edge,action)
        b.Name=label
        caption(b,label,0,0,w,h,raised and 24 or 20,raised and gold or theme.light)
        Crown.key(b,w,h,theme,raised)
    end
    local main
    local function sizes(ranked)
        row:ClearAllChildren()
        title.Text=ranked and "RANKED" or "CASUAL"
        local desc=caption(row,ranked and ("Level "..(P:GetAttribute("DuelLevel") or 1).."   /   Team size") or "Team size",408,126,500,30,20,ice)
        for i,n in {1,2,3,5} do
            key(n.."v"..n,408+(i-1)*128,164,116,66,function()
                if ranked and not P:GetAttribute("DuelLevel") then desc.Text="Level loading. Try again shortly." return end
                closeDesk() send("join",n,ranked)
            end,true)
        end
        key("Back",582,242,152,47,main,false)
    end
    main=function()
        row:ClearAllChildren()
        title.Text="HERO DUEL"
        for i,label in {"Casual","Ranked","Loadouts"} do
            local b=sprite(row,label,{11+(i-1)*237,375,229,234},408+(i-1)*172,132,156,160,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end)
            caption(b,label,0,112,156,29,i==3 and 20 or 22)
        end
    end
    main()
    return true
end

local function talk(index,s,transmit)
    if phase or not s.hub or s.queue.position>0 then return end
    local g=require(S.HubLayout).duelGates[index]
    if not g then return end
    closeDesk()
    local Crown=require(script.Parent.Crown)
    local theme=Crown.team(index==1 and 2 or 1)
    choice=Instance.new("TextButton")
    choice.Name="SignUp"
    choice.Size=UDim2.fromScale(1,1)
    choice.BackgroundColor3=rgb(4,7,23)
    choice.BackgroundTransparency=.48
    choice.AutoButtonColor=false
    choice.Text=""
    choice.Parent=gui
    choice.Activated:Connect(closeDesk)
    if index==1 and archerDesk(choice,s) then return end
    local panel=Instance.new("Frame",choice)
    panel.Active=true
    panel.Name="BattleDesk"
    panel.Size=px(658,224)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.54)
    panel.BackgroundTransparency=1
    local vp=workspace.CurrentCamera.ViewportSize
    Instance.new("UIScale",panel).Scale=math.min(1.22,vp.X/688,vp.Y/292)
    Crown.frame(panel,658,224,theme)
    local function label(parent,title,x,y,w,h,size,col)
        local v=text(parent,title,x,y,w,h,col)
        v.BackgroundTransparency=1 v.UIStroke.Enabled=false v.TextSize=size
        return v
    end
    local function key(parent,title,x,y,w,h,fn,primary)
        local b=text(parent,"",x,y,w,h,theme.edge,fn)
        b.Name=title
        local caption=label(b,title,0,0,w,h,18,primary and gold or theme.light)
        caption.Name="Caption"
        Crown.key(b,w,h,theme,primary)
        return b
    end
    local medallion=text(panel,"",29,25,146,146,theme.edge)
    Crown.portrait(medallion,146,theme)
    local texture
    local ok=pcall(function()
        local tile=require(script.Parent.PortraitData)[g.code]
        local codec=game:GetService("EncodingService")
        local raw=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(tile[2])),Enum.CompressionAlgorithm.Zstd)
        local size=Vector2.new(tile[1],tile[1])
        texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
        texture:WritePixelsBuffer(Vector2.zero,size,raw)
        local face=Instance.new("ImageLabel")
        face.Size=px(132,132) face.Position=px(7,7) face.BackgroundTransparency=1
        face.ImageContent=Content.fromObject(texture)
        Instance.new("UICorner",face).CornerRadius=UDim.new(.5,0)
        face.Parent=medallion
    end)
    if texture then panel.Destroying:Once(function() texture:Destroy() end) end
    if not ok then require(script.Parent.Icons).draw(medallion,"hero",g.code,8,8,130,130) end
    if index~=1 then label(panel,g.attendant,10,175,184,30,16,theme.light) end
    local title=label(panel,g.title,198,19,370,44,28,gold)
    title.TextXAlignment=Enum.TextXAlignment.Left
    key(panel,"X",594,16,46,43,closeDesk,false)
    local prompt=label(panel,"",198,66,432,42,16,ice)
    prompt.TextXAlignment=Enum.TextXAlignment.Left
    local row=Instance.new("Frame",panel)
    row.BackgroundTransparency=1 row.Position=px(198,118) row.Size=px(434,80)
    local function sizes(ranked)
        row:ClearAllChildren()
        prompt.Text=ranked and ("Ranked   /   Level "..(P:GetAttribute("DuelLevel") or 1)) or "Casual   /   Choose team size"
        for i,size in {1,2,3,5} do
            key(row,size.."v"..size,(i-1)*110,0,102,62,function()
                if ranked and not P:GetAttribute("DuelLevel") then prompt.Text="Level loading. Try again shortly." return end
                closeDesk() send("join",size,ranked)
            end,true)
        end
        key(panel,"Back",474,18,100,40,function() talk(index,s,transmit) end,false)
    end
    if index==1 then
        prompt.Text="Battle mode and loadouts"
        for i,name in {"Casual","Ranked","Loadouts"} do
            key(row,name,(i-1)*147,0,139,68,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end,i==1)
        end
    else
        prompt.Text="Match registration"
        key(row,"Join Tower Defence",0,0,274,68,function()
            closeDesk() transmit("queue","ready",s.queue.epoch,s.hub.round)
        end,true)
        key(row,"Cancel",284,0,148,68,closeDesk,false)
    end
end
