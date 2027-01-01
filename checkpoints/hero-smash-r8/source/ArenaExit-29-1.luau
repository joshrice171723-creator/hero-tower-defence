-- A shared exit confirmation. Paint past the safe area, keep every control inside it.
local px=UDim2.fromOffset
local function label(host,name,text,color,font)
    local l=Instance.new("TextLabel")
    l.Name=name
    l.Text=text
    l.TextColor3=color
    l.Font=font
    l.BackgroundTransparency=1
    l.Parent=host
    return l
end
return function(root,card,title,detail,stay,leave,context,moves)
    card.AnchorPoint=Vector2.new(.5,.5)
    card.Position=UDim2.fromScale(.5,.5)
    card.BackgroundTransparency=0
    card.BackgroundColor3=Color3.fromRGB(15,27,49)
    local gradient=card:FindFirstChildWhichIsA("UIGradient") or Instance.new("UIGradient")
    gradient.Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(115,145,194))
    gradient.Rotation=80
    gradient.Parent=card
    local gold=Color3.fromRGB(255,213,118)
    local subtitle=label(card,"Context",context,Color3.fromRGB(104,243,245),Enum.Font.GothamBlack)
    local rule=Instance.new("Frame")
    rule.BackgroundColor3=gold
    rule.BorderSizePixel=0
    rule.Name="Accent"
    rule.Parent=card
    title.Font=Enum.Font.GothamBlack
    title.TextColor3=gold
    detail.TextWrapped=true
    title.TextScaled=true
    detail.TextScaled=true
    local function cap(o,max)
        local c=o:FindFirstChildWhichIsA("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
        c.MaxTextSize=max
        c.Parent=o
    end
    local function layout()
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        if w<150 or h<120 then return end
        card.Size=px(w,h)
        local bw=math.min(660,math.floor(w*.87))
        local x=math.round((w-bw)/2)
        local scale=math.clamp(h/360,.78,1.7)
        local th=math.clamp(math.floor(h*.155),34,72)
        local bh=math.clamp(math.floor(h*.16),48,74)
        local dh=math.clamp(math.floor(h*.157),46,82)
        local lh=math.floor(26*scale)
        local extra=if moves then 48+math.floor(5*scale) else 0
        local top=math.floor((h-lh-th-dh-bh-28*scale-extra)*.5)
        if moves then top=math.max(2,top) end
        subtitle.Position=px(x,top)
        subtitle.Size=px(bw,lh)
        subtitle.TextSize=math.floor(14*scale)
        title.Position=px(x,top+lh)
        title.Size=px(bw,th)
        cap(title,math.round(32*scale))
        local y=top+lh+th+math.floor(8*scale)
        rule.Position=px(w/2-28*scale,y)
        rule.Size=px(56*scale,3)
        detail.Position=px(x,y+5)
        detail.Size=px(bw,dh)
        cap(detail,math.round(16*scale))
        local gap=math.round(12*scale)
        local half=math.floor((bw-gap)*.5)
        stay.Position=px(x,y+dh+20*scale)
        leave.Position=px(x+half+gap,y+dh+20*scale)
        stay.Size=px(half,bh)
        leave.Size=px(half,bh)
        if moves then
            moves.Position=px(x,y+dh+20*scale+bh+math.floor(5*scale))
            moves.Size=px(bw,48)
        end
    end
    local watch=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    card.Destroying:Once(function() watch:Disconnect() end)
    layout()
end
