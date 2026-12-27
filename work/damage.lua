    if e.kind=="contact" and e.source==state.slot then
        local label=Instance.new("TextLabel",screen)
        label.AnchorPoint=Vector2.new(.5,1)
        label.Size=px(142,43)
        local pos,visible=workspace.CurrentCamera:WorldToViewportPoint(Map.offset+e.target+V(0,5.3,0))
        local inset=game:GetService("GuiService"):GetGuiInset()
        local x=visible and pos.X-inset.X or screen.AbsoluteSize.X*.5+66
        local y=visible and pos.Y-inset.Y or screen.AbsoluteSize.Y*.48
        x=math.clamp(x+33*(e.chain%3-1),70,screen.AbsoluteSize.X-70)
        y=math.clamp(y,110,screen.AbsoluteSize.Y-70)
        label.Position=px(x,y)
        label.BackgroundTransparency=1 label.TextStrokeTransparency=.05
        label.Font=Enum.Font.GothamBlack label.TextSize=e.critical and 36 or 29
        label.TextColor3=e.critical and gold or Color3.new(1,1,1)
        label.Text=(e.critical and "CRIT " or "")..math.ceil(e.amount)
        label.ZIndex=11
        game:GetService("TweenService"):Create(label,TweenInfo.new(.87,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {Position=px(x+14,y-76),TextTransparency=.46,TextStrokeTransparency=.45}):Play()
        game.Debris:AddItem(label,.89)
        buttons.hit.Visible=true buttons.hit.Text="×   "..math.ceil(e.amount).." DMG"
        buttons.hitUntil=os.clock()+.52
    end
