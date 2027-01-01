-- Resolve the current rendered fighter only after Roblox delivers public chat.
do
    local chat = game:GetService("TextChatService")
    local tags = game:GetService("CollectionService")
    chat.MessageReceived:Connect(function(message)
        local channels = chat:FindFirstChild("TextChannels")
        local source = message.TextSource
        if not source or message.Status ~= Enum.TextChatMessageStatus.Success
            or not channels or not message.TextChannel or message.TextChannel ~= channels:FindFirstChild("RBXGeneral")
            or message.Text == "" then return end
        local player = game.Players:GetPlayerByUserId(source.UserId)
        if not player or player.Character then return end
        for _, model in tags:GetTagged("ArenaChatSpeaker") do
            if model:IsDescendantOf(workspace) and model:GetAttribute("ChatOwner") == source.UserId then
                local head = model:FindFirstChild("Head", true)
                if head and not head:IsA("BasePart") then head = head:FindFirstChildWhichIsA("BasePart",true) end
                if not head then
                    head = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                end
                if head then chat:DisplayBubble(head, message.Text) end
                return
            end
        end
    end)
end

do
    local chat = game:GetService("TextChatService")
    local input = game:GetService("UserInputService")
    local player = game:GetService("Players").LocalPlayer
    local gui = Instance.new("ScreenGui")
    gui.Name = "ArenaEnterChat"
    gui.DisplayOrder = 500
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")
    local box = Instance.new("TextBox")
    box.Name = "PublicChat"
    box.AnchorPoint = Vector2.new(.5,0)
    box.Position = UDim2.fromScale(.5,.1)
    box.Size = UDim2.new(.68,0,0,42)
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize = Vector2.new(420,42)
    limit.Parent = box
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 17
    box.TextColor3 = Color3.new(1,1,1)
    box.BackgroundColor3 = Color3.fromRGB(16,25,46)
    box.PlaceholderColor3 = Color3.fromRGB(199,217,240)
    box.PlaceholderText = "Public chat   •   Enter to send"
    box.Text = ""
    box.Visible = false
    box.ClearTextOnFocus = false
    box.MaxVisibleGraphemes = -1
    box.Parent = gui
    Instance.new("UICorner",box)
    local border = Instance.new("UIStroke")
    border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    border.Color = Color3.fromRGB(255,205,103)
    border.Thickness = 2
    border.Parent = box
    local allowed = false
    task.spawn(function()
        local ok, canChat = pcall(chat.CanUserChatAsync,chat,player.UserId)
        allowed = ok and canChat
    end)
    local bar = chat:FindFirstChildOfClass("ChatInputBarConfiguration")
    local armed = false
    input.InputBegan:Connect(function(key, processed)
        if key.KeyCode ~= Enum.KeyCode.Return then return end
        armed = allowed and not processed and not input:GetFocusedTextBox()
            and not box.Visible and not (bar and bar.IsFocused)
            and gui.Parent:GetAttribute("SmashMenuOpen")~=true
            and not game:GetService("GuiService").MenuIsOpen
    end)
    input.InputEnded:Connect(function(key)
        if key.KeyCode ~= Enum.KeyCode.Return or not armed then return end
        armed = false
        if gui.Parent:GetAttribute("SmashMenuOpen")==true or input:GetFocusedTextBox() or (bar and bar.IsFocused) or game:GetService("GuiService").MenuIsOpen then return end
        box.Visible = true
        box:CaptureFocus()
    end)
    box.FocusLost:Connect(function(submit)
        armed = false
        local message = box.Text
        box.Visible = false
        box.Text = ""
        if not submit or not message:find("%S") then return end
        local channels = chat:FindFirstChild("TextChannels")
        local public = channels and channels:FindFirstChild("RBXGeneral")
        if not public then return end
        local ok, result = pcall(public.SendAsync,public,message)
        if not ok or (result and result.Status ~= Enum.TextChatMessageStatus.Success) then
            public:DisplaySystemMessage("Chat message could not be sent.")
        end
    end)
end


-- Use native chat for message delivery, filtering and account permissions.
do
    local chat = game:GetService("TextChatService")
    local playerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local function configure(item)
        if item:IsA("ChatInputBarConfiguration") then
            item.Enabled = playerGui:GetAttribute("SmashMenuOpen")~=true
        elseif item:IsA("ChatWindowConfiguration") and game:GetService("ReplicatedStorage").Shared:GetAttribute("SmashMenuFirst")~=false then
            item.Enabled = playerGui:GetAttribute("SmashMenuOpen")~=true
        elseif item:IsA("BubbleChatConfiguration") then
            item.Enabled = true
            item.BubbleDuration = 5
            item.MaxBubbles = 2
            item.MaxDistance = 160
            item.MinimizeDistance = 110
        end
    end
    chat.ChildAdded:Connect(configure)
    playerGui:GetAttributeChangedSignal("SmashMenuOpen"):Connect(function()
        for _,item in chat:GetChildren() do configure(item) end
    end)
    for _, item in chat:GetChildren() do
        configure(item)
    end
end

-- Each mode mounts only after its predecessor relinquishes the camera and input.
local Run=game:GetService("RunService")
local Player=game:GetService("Players").LocalPlayer
local gui=Player:WaitForChild("PlayerGui")
local S=script.Parent
if not game:IsLoaded() then game.Loaded:Wait() end
-- PlayerScripts can start running before Roblox finishes cloning the art modules.
-- Match by name and hierarchy. Default PlayerModule and camera scripts may also be present.
local function awaitAssets(template,copy)
    for _,item in template:GetChildren() do
        if item:IsA("ModuleScript") or item:IsA("Folder") then
            local target=copy:WaitForChild(item.Name)
            if #item:GetChildren()>0 then awaitAssets(item,target) end
        end
    end
end
-- Menu-first waits only its lightweight startup graph; do not force
-- cloning/preloading the thousands of battle/gallery asset modules.
local rep=game:GetService("ReplicatedStorage")
local deadline=os.clock()+20
local function required(parent,name,class)
    if not parent then return nil end
    local child=parent:FindFirstChild(name) or parent:WaitForChild(name,math.max(.05,deadline-os.clock()))
    if child and (not class or child:IsA(class)) then return child end
    return nil
end
local function startupFailed()
    local failure=Instance.new("ScreenGui")
    failure.Name="ArenaStartupUnavailable"
    failure.ResetOnSpawn=false
    failure.DisplayOrder=300
    failure.Parent=gui
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundColor3=Color3.fromRGB(9,16,36)
    label.TextColor3=Color3.fromRGB(255,239,195)
    label.TextSize=22
    label.TextWrapped=true
    label.Text="Arena resources did not finish loading. Rejoin to try again."
    label.Parent=failure
    warn("SmashMenu: required startup module did not replicate within the bounded wait")
end
local shared=required(rep,"Shared","Folder")
if not shared then startupFailed() return end
local menuFirst=shared:GetAttribute("SmashMenuFirst")~=false
if not menuFirst then
    awaitAssets(game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"),S)
else
    for _,name in {"SeriesUI","ReelSound","ArenaShell","ArenaArt","LobbyPlayer","LeaveMatch","DragonGuide","ArenaExit"} do
        if not required(S,name,"ModuleScript") then startupFailed() return end
    end
    local ring=required(rep,"RingCommon","Folder")
    for _,name in {"RingKits","RingStage","RingMotion","RingTerrains"} do
        if not required(ring,name,"ModuleScript") then startupFailed() return end
    end
    for _,name in {"ArenaConfig","CombatGuide"} do
        if not required(shared,name,"ModuleScript") then startupFailed() return end
    end
    if not required(shared,"SeriesEvent","RemoteEvent") then startupFailed() return end
end
local U=require(S:WaitForChild("SeriesUI"))
local SFX=require(S:WaitForChild("ReelSound")).SFX
if not menuFirst then SFX.preload() end
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local bus=Shared:WaitForChild("SeriesEvent")
local Shell=require(S.ArenaShell)
local shell=Shell.new(gui,bus)
script.Destroying:Connect(function() shell:destroy() end)
local Input=game:GetService("UserInputService")
local Starter=game:GetService("StarterGui")
local lights=game:GetService("Lighting")
local root=U.layer(gui,"HeroCircuit",68)
local loading,text,line
if menuFirst and Shell.loadingCurtain then
    loading,text,line=Shell.loadingCurtain(root)
else
    loading=U.box(root,"Curtain",U.night)
    text=U.at(U.label(loading,"Title","HERO SMASH ARENA",23,U.paper,Enum.TextXAlignment.Center),0,.45,1,.1)
    line=U.at(U.label(loading,"Detail","Opening the gates",15,U.teal,Enum.TextXAlignment.Center),0,.56,1,.07)
end
loading.Visible=false
local screen,cleanup
local active,lobby,bins,account,visitors="boot"
local versions=0
local previous={}
local player=require(S:WaitForChild("LobbyPlayer")).new(script)
local arenaName,ringName="Sunfall","StormRaid"
local preferences={muted=false,volume=50,playlist={},inMatches=false}
local function playMusic(mode)
    player:route(if mode=="towerFight" then "lobby" else mode,arenaName,ringName)
end
local Comic
local function ensureComic()
    if Comic then return Comic end
    Comic=require(S:WaitForChild("ComicBridge")).new(gui,function() return preferences.muted end,false,function(on) player:duck(on) end,
        function() return script:GetAttribute("RaptorMuted")==true end)
    return Comic
end
if not menuFirst then ensureComic() end
script.Destroying:Connect(function() if Comic then Comic:destroy() end end)
local cutTicket=0
local function cover(kind,data)
    cutTicket+=1
    local ticket=cutTicket
    -- Leave the outgoing result in place as the ink closes. An exit cancels a pending swap.
    -- A solid backing covers the old scene before its resources are freed.
    -- Never ask the outgoing ring to coexist with eight more portrait images.
    if kind=="slayer" and cleanup then
        local mask=U.layer(gui,"InkCut",66)
        mask.ScreenInsets=Enum.ScreenInsets.None
        local b=U.box(mask,"Ink",U.night)
        b.Size=UDim2.fromScale(1,1)
        local release=cleanup
        cleanup=nil
        local done,err=pcall(release)
        if not done then warn("Ring release",err) end
        Run.Heartbeat:Wait()
        if ticket~=cutTicket then mask:Destroy() return false end
        task.delay(.2,function() mask:Destroy() end)
    end
    ensureComic()
    local smash=menuFirst and kind=="ring" and data and data.codes and not data.showcase
    -- ComicBridge owns the audio and readiness listeners. ReelArt.lineup
    -- skips nil rows, so its old unfiltered cards never get created.
    local presentation=data
    if smash then
        presentation=table.clone(data)
        presentation.codes=nil
    end
    local ok,clash=pcall(Comic.begin,Comic,kind,presentation)
    if not ok then Comic:clear() warn("Comic transition",clash)
    elseif kind~="ring" then task.wait(.116) end
    if smash and ticket==cutTicket then
        local client=S.RingApp.RingClient
        local layer,phaseLink,stateLink,callLink,call
        local paint
        local function clearVS()
            if phaseLink then phaseLink:Disconnect() phaseLink=nil end
            if stateLink then stateLink:Disconnect() stateLink=nil end
            if callLink then callLink:Disconnect() callLink=nil end
            if layer then layer:Destroy() layer=nil end
        end
        local function compose()
            local Art=require(S.ArenaArt)
            local C=require(Shared.ArenaConfig)
            local stage=require(rep.RingCommon.RingStage)
            local leads={}
            for i=1,2 do
                leads[i]=data.codes[i] and data.codes[i][1]
                if not leads[i] or not Art.key(leads[i]) then return end
            end
            if ticket~=cutTicket then return end
            local state=shell.ctx.state
            local access=state and (if data.campaign and state.campaignOwned then state.campaignOwned else state.owned)
            local function known(code) return access~=nil and access[code]==true end
            local rgb=Color3.fromRGB
            local gold=rgb(255,211,108)
            local ink=rgb(6,12,32)
            local white=rgb(255,249,228)
            local logoKey=if Art.id("home-logo-stacked") then "home-logo-stacked" else "home-logo"
            layer=U.layer(gui,"SmashFaceoff",67)
            layer.Enabled=false
            local main=U.box(layer,"Arena",ink)
            main.ClipsDescendants=true
            local function title(host,name,str,x,y,w,h,size,color)
                local label=U.at(U.label(host,name,str,size,color,Enum.TextXAlignment.Center),x,y,w,h)
                label.Font=Enum.Font.GothamBlack
                label.TextScaled=true
                label.TextTruncate=Enum.TextTruncate.None
                label.TextStrokeColor3=ink
                label.TextStrokeTransparency=.12
                U.make("UITextSizeConstraint",label,"Limit",{MinTextSize=10,MaxTextSize=size})
                return label
            end
            local function panel(host,name,x,y,w,h,tint,accent)
                local frame=U.at(U.box(host,name,Color3.new(1,1,1)),x,y,w,h)
                U.grad(frame,tint,ink,65)
                U.round(frame,6)
                local rim=U.line(frame,accent,2,.03)
                U.grad(rim,Color3.new(1,1,1),rgb(156,126,114),65)
                return frame
            end
            local function portraitAt(parent,name,code,x,y,d,accent)
                local frame=U.rect(U.box(parent,name,Color3.new(1,1,1)),x-d/2,y-d/2,d,d)
                local visible=known(code)
                U.grad(frame,if visible then accent:Lerp(ink,.38) else rgb(54,70,109),ink,70)
                U.round(frame,9)
                local outer=U.line(frame,gold,3,.1)
                U.grad(outer,white,rgb(156,98,37),80)
                local inset=U.at(U.box(frame,"Bevel",ink,1),.015,.015,.97,.97)
                U.line(inset,accent,1,.23)
                if not visible then
                    -- Darkness and real portrait-specific alpha mask, never a
                    -- substituted colored portrait or leaked locked identity.
                    local halo=U.at(U.box(frame,"UnrevealedHalo",rgb(47,66,105),.16),.09,.09,.82,.82)
                    U.round(halo,math.floor(d*.43))
                    U.line(halo,accent,2,.52)
                    U.grad(halo,rgb(81,94,133),rgb(11,19,41),90)
                end
                local key=Art.key(code)
                if not key then return end
                if not visible then key=key:gsub("^hero%-","silhouette-",1) end
                local face=Art.image(frame,key,true)
                face.Size=UDim2.new(1,-12,1,-12)
                face.Position=UDim2.fromOffset(6,6)
                U.round(face,6)
                if not visible then
                    face.ImageColor3=rgb(0,0,0)
                    -- The ready splash can last less than a CDN load. Use only
                    -- the existing low-memory alpha fallback before fight start.
                    if not face.IsLoaded and Art.ensureLocal and Art.hasLocal(key) then Art.ensureLocal(face) end
                    local mark=title(frame,"Unknown","?",.37,.74,.26,.19,math.clamp(math.floor(d*.17),18,50),gold)
                    mark.TextStrokeTransparency=.05
                end
            end
            local function teamName(i)
                -- Comic.seat is populated by the existing authoritative prep packet.
                local seat=Comic.seat
                if not seat and data.campaign then seat=1 end
                if not seat then return "TEAM "..i end
                return if i==seat then "YOUR TEAM" else "RIVAL TEAM"
            end
            local names={}
            local function updateTeams()
                for i,label in names do label.Text=teamName(i) end
            end
            local number,clock
            local function bindCount()
                for i=1,2 do
                    if client:GetAttribute("Hero"..i)~=leads[i] then clearVS() return end
                end
                local hud=gui:FindFirstChild("Ringout")
                local round=hud and hud:FindFirstChild("Round")
                call=round and round:FindFirstChild("Call")
                if not call then clearVS() return end
                -- This text already uses the actual RingSessions.goAt deadline.
                if callLink then callLink:Disconnect() end
                callLink=call:GetPropertyChangedSignal("Text"):Connect(function()
                    if number then number.Text=call.Text end
                end)
                updateTeams()
                if clock then
                    local preparing=clock:FindFirstChild("Preparing")
                    if preparing then preparing:Destroy() end
                    number=title(clock,"Remaining",call.Text,.045,.03,.91,.94,88,gold)
                end
            end
            paint=function()
                local size=main.AbsoluteSize
                local portrait=size.Y>size.X
                local width,height=math.max(1,size.X),math.max(1,size.Y)
                local old=main:FindFirstChild("Sides")
                if old then old:Destroy() end
                local sides=U.box(main,"Sides",nil,1)
                local sw,sh=if portrait then width else width*.5,if portrait then height*.407 else height
                for i=1,2 do
                    local first=i==1
                    local code=leads[i]
                    local tint=if first then rgb(125,29,28) else rgb(67,32,134)
                    local edge=if first then rgb(255,154,65) else rgb(104,201,255)
                    local side=U.rect(U.box(sides,"Side"..i,Color3.new(1,1,1)),if first or portrait then 0 else sw,
                        if first or not portrait then 0 else height-sh,sw,sh)
                    side.ClipsDescendants=true
                    U.grad(side,tint,ink,if first then 42 else 138)
                    local backdrop=Art.image(side,"home-background")
                    backdrop.ImageTransparency=.59
                    local cx=if portrait then (if first then .303 else .697) else (if first then .42 else .58)
                    local team=panel(side,"TeamBanner",cx-.255,.026,.51,.076,tint,edge)
                    names[i]=title(team,"TeamName",teamName(i),.035,.07,.93,.86,32,white)
                    local d=math.min(sw*(if portrait then .525 else .70),sh*(if portrait then .60 else .505))
                    local cy=if portrait then .458 else .394
                    portraitAt(side,"LeadPortrait",code,cx*sw,cy*sh,d,edge)
                    local plateW=if portrait then .56 else .71
                    local nameY=if portrait then .785 else .655
                    local plate=panel(side,"Nameplate",cx-plateW/2,nameY,plateW,if portrait then .18 else .12,tint,gold)
                    title(plate,"Rank","LEAD",.05,.02,.90,.30,16,gold)
                    title(plate,"HeroName",if known(code) then string.upper(C.names[code]) else "UNREVEALED",
                        .035,.31,.93,.64,37,white)
                    local row=data.codes[i]
                    local n=#row-1
                    if n>0 and n<=2 then
                        local rx=if portrait then (if first then .79 else .21) else cx
                        local a=math.min(sh*(if portrait then .254 else .139),sw*(if portrait then .276 else .196))
                        title(side,"Reserves","RESERVES",rx-.18,if portrait then .121 else .786,.36,
                            if portrait then .089 else .05,18,edge)
                        for j=1,n do
                            local offset=(j-(n+1)/2)*(a+math.max(6,a*.14))
                            local x=rx*sw+(if portrait then 0 else offset)
                            local y=if portrait then sh*.536+offset else sh*.911
                            portraitAt(side,"Reserve"..j,row[j+1],x,y,a,edge)
                        end
                    end
                end
                if not portrait then
                    local seam=U.at(U.box(sides,"Clash",gold),.5,.5,.003,1.4)
                    seam.AnchorPoint=Vector2.new(.5,.5)
                    seam.Rotation=6
                    U.line(seam,rgb(255,137,39),4,.44)
                end
                local crest=U.at(U.box(sides,"Brand",nil,1),if portrait then .019 else .393,
                    if portrait then .417 else .017,if portrait then .266 else .214,if portrait then .088 else .189)
                Art.image(crest,logoKey,true)
                local badge=if portrait then math.min(width*.21,height*.098) else math.min(width*.205,height*.285)
                local mark=U.rect(U.box(sides,"Versus",nil,1),width*.5-badge/2,height*(if portrait then .453 else .398)-badge/2,badge,badge)
                local vsText=title(mark,"VsFallback","VS",0,.13,1,.74,math.max(28,math.floor(badge*.61)),white)
                vsText.Font=Enum.Font.Garamond
                U.grad(vsText,rgb(255,244,172),rgb(197,114,27),90)
                local badgeArt=Art.image(mark,"r3-vs-badge",true)
                if not badgeArt.IsLoaded and Art.ensureLocal and Art.hasLocal("r3-vs-badge") then Art.ensureLocal(badgeArt) end
                local function badgeReady()
                    vsText.Visible=not (badgeArt.IsLoaded or badgeArt:GetAttribute("LocalImage")==true)
                end
                badgeReady()
                badgeArt:GetPropertyChangedSignal("IsLoaded"):Connect(badgeReady)
                local cw=if portrait then .306 else .176
                clock=panel(sides,"Countdown",if portrait then .675 else .5-cw/2,
                    if portrait then .421 else .606,cw,if portrait then .084 else .167,rgb(43,48,79),gold)
                if call then
                    number=title(clock,"Remaining",call.Text,.045,.03,.91,.94,88,gold)
                else
                    title(clock,"Preparing","PREPARING ARENA",.055,.12,.89,.76,23,white).TextWrapped=true
                end
                local region=stage.regional(data.stage)
                local caption=stage.names[data.stage]
                if caption then
                    local band=panel(sides,"ArenaName",if portrait then .07 else .366,
                        if portrait then .516 else .823,if portrait then .86 else .268,
                        if portrait then .066 else .133,rgb(32,42,72),gold)
                    title(band,"Region",if region then string.upper(region.region) else "ARENA",.03,.046,.94,.32,17,gold)
                    title(band,"Stage",caption,.025,.38,.95,.56,27,white)
                end
            end
            local function render(fn)
                local worked,why=pcall(fn)
                if not worked then clearVS() warn("Smash faceoff",why) end
            end
            paint()
            main:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if layer then render(paint) end end)
            layer.Enabled=true
            if ok and clash and clash.gui then clash.gui.Enabled=false end
            phaseLink=client:GetAttributeChangedSignal("Phase"):Connect(function()
                local phase=client:GetAttribute("Phase")
                if ticket~=cutTicket or phase=="fight" or phase=="failed" or phase=="error" or phase=="result"
                    or phase=="menu" or phase=="waiting" then
                    clearVS()
                elseif phase=="count" then
                    if active=="ring" then render(bindCount) else clearVS() end
                elseif phase=="loading" or phase=="prepared" then updateTeams() end
            end)
            stateLink=root:GetAttributeChangedSignal("State"):Connect(function()
                if ticket~=cutTicket or active~="ring" then clearVS() end
            end)
            task.delay(105,clearVS)
        end
        local rendered,why=pcall(compose)
        if not rendered then clearVS() warn("Smash faceoff",why) end
    end
    return ticket==cutTicket
end
local matchLeave={}
local exit=U.button(root,"ExitRound","Leave",function() matchLeave.ask() end)
exit.Position=UDim2.new(1,-96,0,50)
exit.Size=UDim2.fromOffset(86,44)
exit.Visible=false
exit.Selectable=true
exit.SelectionOrder=1
matchLeave.button=exit
require(S.LeaveMatch).attach(matchLeave,root,
    function() return active=="ring" or active=="slayer" or active=="queue" end,
    function(open)
        exit.Visible=not open and matchLeave.active
        if matchLeave.pause then matchLeave.pause(open) end
    end,
    function() bus:FireServer("exit") end)
if menuFirst then
    matchLeave.openMoves=function(onClose)
        local code=matchLeave.movesCode and matchLeave.movesCode()
        if not code or active~="ring" then return nil end
        return shell:openMoves(code,{live=true,onClose=onClose})
    end
end
-- Keep help independent of the once-per-account automatic walkthrough.
local Raptor=require(S.DragonGuide)
local helper
local function closeHelp()
    Raptor.contextOpen=false
    if helper then helper:destroy() helper=nil end
end
local helpText={
    duel="Hero Duel! Each hero has one life. Select a teammate's portrait to swap before a knockout. Choose Attacks to learn your moves.",
    ring="Smash! Higher damage sends you farther. Build your rival's damage, then launch them off the edge. Save a jump to recover.",
    slayer="Slayer! Check the score above and the radar on the left. Stick with your team. First to 25 knockouts wins!",
}
local help
help=U.button(root,"RaptorHelp","Help",function()
    if helper then closeHelp() return end
    local line=helpText[active]
    if not line or (Comic and Comic.q) then return end
    local attacks=if active=="duel" then Raptor.attackHelp else nil
    if active=="duel" and not attacks then return end
    if attacks then attacks(false) end
    if (active=="slayer" or active=="duel") and Input.PreferredInput==Enum.PreferredInput.Touch then
        line..=if active=="slayer" then " Swipe toward a rival. Your aim follows nearby targets." else " Your aim follows your rival."
    end
    local function aim()
        if active=="duel" then
            local rail=gui:FindFirstChild("Fighters",true)
            if rail then
                for _,o in rail:GetDescendants() do
                    if o:IsA("GuiButton") and o.Visible and o:GetAttribute("HeroSlot") then
                        local visible=true
                        local container=o.Parent
                        while container and container:IsA("GuiObject") do
                            if not container.Visible then visible=false break end
                            container=container.Parent
                        end
                        if visible then return o end
                    end
                end
            end
            local kit=gui:FindFirstChild("DuelKit",true)
            if kit then return kit:FindFirstChild("cast1",true) or kit end
        elseif active=="ring" then
            local gameScreen=gui:FindFirstChild("Ringout")
            if gameScreen then return gameScreen:FindFirstChild("Damage",true) or help end
        elseif active=="slayer" then
            local match=gui:FindFirstChild("Match",true)
            if match then return match:FindFirstChild("Score",true) or help end
        end
        return help
    end
    local aimAt=aim()
    if active=="duel" and not aimAt:GetAttribute("HeroSlot") then
        line="These are your hero’s moves. Choose Attacks to learn when to use each one."
    end

    helper=Raptor.new(gui,{context=true,resolve=aim,exit=closeHelp,explain=attacks and function()
        closeHelp()
        if Raptor.attackHelp==attacks then attacks(true) end
    end})
    Raptor.contextOpen=true
    helper:show(aimAt,line,1,1,"help_"..active)
end)
help.Visible=false
help.Size=UDim2.fromOffset(58,44)
help.TextColor3=U.gold
local guiService=game:GetService("GuiService")
local function placeHelp()
    local w=root.AbsoluteSize.X
    local touch=Input.PreferredInput==Enum.PreferredInput.Touch
    help.Size=UDim2.fromOffset(44,44)
    help.Text="?"
    local bar=guiService.TopbarInset
    local inset=guiService:GetGuiInset()
    local origin=root.AbsolutePosition+inset
    local right=math.min(w,bar.Max.X-origin.X)
    if right<w*.72 then right=w end
    help.Position=UDim2.fromOffset(math.floor(right-50),5)
    if active=="slayer" then
        local scoreW=math.min(192,math.floor(w*.27))
        local row=if w<640 then 51 else 5
        exit.Size=UDim2.fromOffset(72,44)
        exit.Position=UDim2.fromOffset(math.round(w*.5-39+scoreW*.5+5),row)
        if touch then help.Position=UDim2.new(1,-53,0,55) end
    elseif active=="queue" then
        exit.Size=UDim2.fromOffset(86,44)
        exit.Position=UDim2.new(1,-96,0,50)
    end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHelp)
root:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeHelp)
guiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeHelp)
local function finishLeave()
    closeHelp()
    help.Visible=false
    matchLeave.retire()
    matchLeave.revealAfterIntro=nil
    matchLeave.entered=nil
    matchLeave.pause=nil
    matchLeave.movesCode=nil
    exit.Visible=false
end
local function modeLeave(a)
    local stamp=versions
    a.leavePrompt=matchLeave
    a.onResults=function() if stamp==versions then finishLeave() end end
end
Input.InputBegan:Connect(function(i,used)
    if matchLeave.active then matchLeave.input(i,used) end
end)
local function buttons(to)
    finishLeave()
    matchLeave.entered=os.clock()
    matchLeave.active=to=="ring" or to=="slayer" or to=="queue"
    exit.Visible=matchLeave.active
    placeHelp()
    playMusic(to)
end
local cachedBoard
Run.RenderStepped:Connect(function()
    -- The ready-up splash is full screen. Don't cover a hero with the Leave button.
    if active=="slayer" or active=="ring" then
        local hide=(Comic and Comic.q~=nil) or loading.Visible
        if hide and exit.Visible then exit.Visible=false matchLeave.revealAfterIntro=true end
        if not hide and matchLeave.revealAfterIntro then
            matchLeave.revealAfterIntro=nil
            exit.Visible=matchLeave.active and not matchLeave.panel
        end
    end
    local ready=active=="duel" and Raptor.attackHelp~=nil or (active=="ring" or active=="slayer") and exit.Visible
    local hud=active=="slayer" and gui:FindFirstChild("HeroSlayer")
    if hud and hud.Enabled and (not cachedBoard or not cachedBoard:IsDescendantOf(hud)) then
        cachedBoard=hud:FindFirstChild("Standings",true)
    end
    local board=hud and hud.Enabled and cachedBoard
    local duel=active=="duel" and gui:FindFirstChild("HeroDuel")
    local duelFrame=duel and duel:FindFirstChild("Frame")
    local covered=(board and board.Visible) or gui:FindFirstChild("MatchConfirmation")~=nil
        or (duelFrame and duelFrame:FindFirstChild("InventoryShield")~=nil)
    if active=="slayer" and matchLeave.active and not matchLeave.panel and not (Comic and Comic.q) then exit.Visible=not covered end
    local visible=ready and not covered and not (Comic and Comic.q) and not loading.Visible
    if visible and not help.Visible then placeHelp() end
    if help.Visible~=visible then help.Visible=visible end
    if helper and not visible then closeHelp() end
end)
local function swap(to)
    shell:detach()
    if to~="ring" and to~="slayer" then
        cutTicket+=1
        if Comic then Comic:cancel(to) end
    end
    versions+=1
    active=to
    buttons(to)
    root:SetAttribute("State",to)
    if cleanup then local release=cleanup cleanup=nil release() end
    if lobby then lobby:close() lobby=nil end
    if screen then screen:Destroy() screen=nil end
    for k,v in previous do lights[k]=v end
    table.clear(previous)
    Input.MouseBehavior=Enum.MouseBehavior.Default
    Input.MouseIconEnabled=true
    loading.Visible=false
end
local function curtain(a,b)
    loading.Visible=true text.Text=a line.Text=b or ""
end
pcall(function() Starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false) end)
pcall(function() Starter:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end)
local function showLobby()
    if account.music then
        local value=account.music
        preferences={muted=value.muted,volume=value.volume,playlist=table.clone(value.playlist),inMatches=value.inMatches}
    end
    SFX.setMuted(preferences.muted==true)
    player:configure(preferences)
    swap("lobby")

    local generation=versions
    local mounted
    if menuFirst then
        mounted={player=player,prefs=preferences}
        -- Legacy methods are intentionally inert in the UI-only path.
        function mounted:close() end
        function mounted:people() end
        function mounted:refresh() end
    else
        mounted=require(S.PlazaSeries).new(root,account,bins,shell.ctx,player,preferences)
    end
    if generation~=versions then mounted:close() return end
    lobby=mounted
    if visitors then lobby:people(visitors) end
    shell:attach(lobby)
    if gui:GetAttribute("ChooseTrainingHero") then
        gui:SetAttribute("ChooseTrainingHero",nil)
        shell:go(if menuFirst then "maps" else "trainingFighter",{mode=1})
    end
    loading.Visible=false
end
local function event(op,a,b,c)
    if op=="v2" then
        shell:update(a,b)
    elseif op=="people" then
        visitors=a
        if lobby then lobby:people(a) end
    elseif op=="music" and account and type(a)=="table" then
        account.music=a
    elseif op=="boards" then
        bins=a
        if lobby then lobby:refresh(bins) end
    elseif op=="duel" then
        arenaName=if a==2 then "Kasumi" elseif a==3 then "Orrery" else "Sunfall"
        Player:SetAttribute("ArenaCampaign",b==true)
        swap("duel")
    elseif op=="ring" then
        if menuFirst then
            local measured=gui:FindFirstChild("SmashMenuMetrics")
            local requested=gui:GetAttribute("SmashMenuFightRequestedAt")
            if measured and type(requested)=="number" then
                measured:SetAttribute("RingReceiptMs",math.floor((os.clock()-requested)*1000+.5))
                measured:SetAttribute("RingPreparedMs",-1)
                measured:SetAttribute("RingFightMs",-1)
                gui:SetAttribute("SmashMenuFightRequestedAt",nil)
                local module=S.RingApp.RingClient
                local phaseWatch
                phaseWatch=module:GetAttributeChangedSignal("Phase"):Connect(function()
                    local phase=module:GetAttribute("Phase")
                    if phase=="prepared" then
                        measured:SetAttribute("RingPreparedMs",math.floor((os.clock()-requested)*1000+.5))
                    elseif phase=="fight" then
                        measured:SetAttribute("RingFightMs",math.floor((os.clock()-requested)*1000+.5))
                        print("SmashMenu | genuine fight ready",measured:GetAttribute("RingFightMs"))
                        phaseWatch:Disconnect()
                    elseif phase=="error" or phase=="failed" then
                        measured:SetAttribute("RingFailure",phase)
                        phaseWatch:Disconnect()
                    end
                end)
                task.delay(100,function() if phaseWatch.Connected then phaseWatch:Disconnect() end end)
            end
        end
        Player:SetAttribute("ArenaCampaign",a.campaign==true or a.simpleRing==true)
        finishLeave()
        shell:detach()
        if not cover("ring",a) then return end
        ringName=if a.stage==2 then "FallingSanctum" else "StormRaid"
        swap("ring")
        for _,k in {"Ambient","OutdoorAmbient","ClockTime","Brightness","GlobalShadows"} do previous[k]=lights[k] end
        modeLeave(a)
        a.retry=function() bus:FireServer("remount") end
        local stamp=versions
        local handle=require(S.RingApp.RingClient)(a)
        if versions==stamp then cleanup=handle elseif handle then handle() end
    elseif op=="slayer" then
        Player:SetAttribute("ArenaCampaign",a.campaign==true)
        finishLeave()
        shell:detach()
        if not cover("slayer",a) then return end
        swap("slayer")
        a.comic=Comic
        modeLeave(a)
        local stamp=versions
        local handle=require(S.SlayerApp.SlayerClient)(a)
        if versions==stamp then cleanup=handle elseif handle then handle() end
    elseif op=="lobby" then
        account,bins=a,b
        showLobby()
    elseif op=="unavailable" or op=="retry" then
        swap("retry")
        curtain("Progress unavailable","Reconnect to load your saved heroes.")
        screen=U.at(U.button(root,"Retry","Retry",function() bus:FireServer("hello") end,true),.35,.67,.30,.12)
        screen.ZIndex=9
    end
end
bus.OnClientEvent:Connect(function(...)
    local ok,reason=pcall(event,...)
    if not ok then
        if Comic then Comic:clear() end
        warn("Series presentation",reason)
        root:SetAttribute("Problem",tostring(reason))
    end
end)
while not workspace.CurrentCamera do task.wait() end
workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
-- Prepare both the plaza and Hero Duel before sending the join handshake.
if not menuFirst then
    require(S:WaitForChild("Pilot")).prepare()
    local Duel=require(S:WaitForChild("DuelClient"))
    Duel.bindTagIntro(Comic)
else
    curtain("HERO SMASH ARENA","Loading your saved heroes")
    gui:SetAttribute("SmashMenuOpen",true)
end
bus:FireServer("hello")

