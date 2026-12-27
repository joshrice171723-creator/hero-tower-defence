    if e.kind=="assist" or e.kind=="dash" then
        local start=Map.offset+e.pos
        local finish=Map.offset+e.target
        local col=e.side==1 and gold or ice
        if e.kind=="assist" then
            shift(start,col)
            local model,view,_,bounds=Pieces.preview(screen,e.code,e.side,false,true)
            if model then
                model.Parent=scene view:Destroy() model:ScaleTo(5.85/math.max(1,bounds.Y))
                model:PivotTo(CFrame.lookAt(start,finish))
                game.Debris:AddItem(model,.42)
            end
            DuelArt.duelFlash(scene,"bolt",start+V(0,3,0),finish+V(0,2.4,0),col,.27)
        elseif (finish-start).Magnitude>.05 then
            for i=1,5 do
                local p=gem(scene,V(.08,.08,(finish-start).Magnitude),col,CFrame.lookAt((start+finish)/2,finish)*F((i-3)*.45,1+i*.44,0),Enum.PartType.Block)
                game:GetService("TweenService"):Create(p,TweenInfo.new(.17),{Transparency=1}):Play()
                game.Debris:AddItem(p,.19)
            end
        end
        return
    end
    if e.kind=="contact" then
        local c=e.critical and gold or Color3.fromRGB(255,232,182)
        local at=Map.offset+e.target+V(0,2.7,0)
        local p=gem(scene,V(.1,.1,.1),c,F(at))
        p.Transparency=1
        local light=Instance.new("PointLight",p) light.Color=c light.Range=9 light.Brightness=2.7
        local tween=game:GetService("TweenService")
        tween:Create(light,TweenInfo.new(.17),{Brightness=0}):Play()
        local sparks=Instance.new("ParticleEmitter",p)
        sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
        sparks.Lifetime=NumberRange.new(.11,.35) sparks.Speed=NumberRange.new(7,26)
        sparks.Acceleration=V(0,-42,0) sparks.SpreadAngle=Vector2.new(180,180)
        sparks.Color=ColorSequence.new(Color3.new(1,1,1),c)
        sparks.LightEmission=1 sparks.Size=NumberSequence.new(.58,0) sparks.Rate=0 sparks:Emit(e.critical and 26 or 12)
        game.Debris:AddItem(p,.52)
        if e.source==state.slot then
            local tag=Instance.new("BillboardGui",p)
            tag.Size=px(110,32) tag.StudsOffset=V(0,2.8,0)
            local number=text(tag,tostring(math.ceil(e.amount)),0,0,110,32,c)
            number.BackgroundTransparency=1 number.TextStrokeTransparency=.2 number.UIStroke.Enabled=false number.TextSize=23
            tween:Create(tag,TweenInfo.new(.46),{StudsOffset=V(0,5,0)}):Play()
            buttons.combo.Visible=true
            buttons.combo.Text=e.ko and ("KNOCKOUT   /   "..e.name) or e.chain.." HIT"..(e.chain==1 and "" or "S")
            buttons.combo.TextColor3=e.ko and gold or ice
            buttons.comboUntil=os.clock()+(e.ko and 1.65 or .83)
        end
        return
    end


