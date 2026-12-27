    local viewport=camera.ViewportSize
    local inset2=game:GetService("GuiService"):GetGuiInset()
    for i,other in s.fighters do
        local actor=actors[i]
        if i==s.slot or not actor then continue end
        if not actor.nameplate then
            actor.nameplate=text(screen,"",0,0,144,23,other.side==s.side and ice or gold)
            actor.nameplate.AnchorPoint=Vector2.new(.5,1)
            actor.nameplate.BackgroundTransparency=.29
            actor.nameplate.TextSize=12
            actor.model.Destroying:Once(function() actor.nameplate:Destroy() end)
        end
        local point=actor.pos+V(0,6.3,0)
        local pos,on=camera:WorldToViewportPoint(Map.offset+point)
        actor.nameplate.Visible=on and pos.Z<104 and Map.clear(from,actor.pos+V(0,3.8,0),s.broken)
        if actor.nameplate.Visible then
            actor.nameplate.Position=px(pos.X-inset2.X,pos.Y-inset2.Y)
            actor.nameplate.Text=string.format("%s  %s   %d%%",other.side==s.side and "+" or "◆",other.name,math.ceil(100*other.hp/other.maxHp))
        end
    end
