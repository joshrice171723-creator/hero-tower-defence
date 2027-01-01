-- One approved master has its own embedded dialogue. No seek or restart at scene boundaries.
local Root=script.Parent
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local U=require(Root.SeriesUI)
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local Film={}
local function selected()
    local uri=Shared:GetAttribute("GuideFilm")
    if type(uri)~="string" then return end
    if uri:match("^rbxassetid://[1-9]%d*$") or (Run:IsStudio() and uri:match("^rbxtemp://.+")) then return uri end
end
function Film.available() return selected()~=nil end
function Film.play(gui)
    local uri=selected()
    if not uri then return false end
    local layer=U.layer(gui,"CrossroadsFilm",72)
    local previous=Gui.SelectedObject
    local done=false
    local function finish() done=true end
    local ok,reason=pcall(function()
        local root=U.box(layer,"Backdrop",U.night)
        local title=U.at(U.label(root,"Opening","HERO SMASH ARENA",23,U.gold,Enum.TextXAlignment.Center),0,.4,1,.2)
        local screen=U.make("VideoFrame",root,"Movie",{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
            Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),Video=uri,Looped=false,Volume=.85})
        U.make("UIAspectRatioConstraint",screen,"Wide",{AspectRatio=16/9,AspectType=Enum.AspectType.FitWithinMaxSize})
        local skip=U.button(root,"Exit","Exit",finish)
        skip.AnchorPoint=Vector2.new(1,0)
        skip.Size=UDim2.fromOffset(100,46)
        skip.Position=UDim2.new(1,-16,0,16)
        skip.ZIndex=5
        skip.Selectable=true
        -- Keep controller navigation on Exit without turning every keystroke into a skip.
        if Input:GetLastInputType().Name:match("^Gamepad") then
            Gui.SelectedObject=skip
        end
        screen.Ended:Connect(finish)
        local deadline=os.clock()+6
        repeat Run.Heartbeat:Wait() until screen.IsLoaded or done or os.clock()>deadline
        if done or not screen.IsLoaded then return end
        title.Visible=false
        screen:Play()
        local moved,last=os.clock(),-1
        while not done and screen.Parent do
            Run.Heartbeat:Wait()
            if screen.TimePosition~=last then moved,last=os.clock(),screen.TimePosition end
            if os.clock()-moved>6 then break end
        end
    end)
    local focused=Gui.SelectedObject
    if focused and focused:IsDescendantOf(layer) then
        Gui.SelectedObject=if previous and previous:IsDescendantOf(game) then previous else nil
    end
    layer:Destroy()
    if not ok then warn("Intro playback unavailable",reason) end
    if not ok or not done then return false end
    return true
end
return Film

