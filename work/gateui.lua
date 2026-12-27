local gate,choice
local function closeDesk()
    if choice then choice:Destroy() choice=nil end
    gate=nil
end
local function updateGate(show,s,transmit)
    if not show or not s or not s.hub then closeDesk() end
end
local function talk(index,s,transmit)
    if phase or not s.hub or s.queue.position>0 then return end
    closeDesk()
    local g=require(S.HubLayout).duelGates[index]
    if not g then return end
    gate=index
    choice=Instance.new("Frame",gui)
    choice.Name="SignUp" choice.Size=px(552,196) choice.BackgroundColor3=navy choice.BackgroundTransparency=.04
    choice.AnchorPoint=Vector2.new(.5,.5) choice.Position=UDim2.fromScale(.5,.59)
    Instance.new("UICorner",choice).CornerRadius=UDim.new(0,12)
    local outline=Instance.new("UIStroke",choice) outline.Thickness=2 outline.Color=gold
    Instance.new("UIScale",choice).Scale=math.min(1,workspace.CurrentCamera.ViewportSize.X/585)
    local name=text(choice,g.attendant.."    /    "..g.title,14,10,468,38,gold)
    name.TextSize=18 name.UIStroke.Enabled=false
    text(choice,"×",493,11,43,36,ice,closeDesk)
    local prompt=text(choice,"",14,53,524,61,ice)
    prompt.UIStroke.Enabled=false prompt.TextSize=16
    local function sizes(ranked)
        for _,child in choice:GetChildren() do if child.Name=="Option" then child:Destroy() end end
        prompt.Text=ranked and ("Ranked   •   Level "..(P:GetAttribute("DuelLevel") or 1).."    /    How many fighters per side?") or "How many fighters per side? Bots can fill empty spots."
        for i,size in {1,2,3,5} do
            local b=text(choice,size.."v"..size,14+(i-1)*133,122,124,53,gold,function()
                if ranked and not P:GetAttribute("DuelLevel") then prompt.Text="Your Level is still loading. Try again or choose Casual." return end
                closeDesk() send("join",size,ranked)
            end)
            b.TextSize=18
        end
    end
    if index==1 then
        prompt.Text="Ready to fight? Pick a duel or prepare your trio here."
        for i,label in {"Casual","Ranked","Loadouts"} do
            local b=text(choice,label,14+(i-1)*177,122,169,53,gold,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end)
            b.TextSize=18 b.Name="Option"
        end
    else
        prompt.Text="The road needs defending. Shall I put your name down?"
        text(choice,"Join Tower Defence",14,122,329,53,gold,function()
            closeDesk() transmit("queue","ready",s.queue.epoch,s.hub.round)
        end)
        text(choice,"Maybe later",351,122,185,53,ice,closeDesk)
    end
end
