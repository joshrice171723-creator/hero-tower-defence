# Applied to DuelClient after impact.lua has been inserted.
if name == "DuelClient":
    change("light.Range=9 light.Brightness=2.7", "light.Range=7 light.Brightness=e.critical and 2 or 1.15")
    change("sparks:Emit(e.critical and 26 or 12)", """sparks:Emit(e.critical and 10 or 5)
        -- One expanding rim per confirmed hit. Billboard scale is in studs.
        local rim=Instance.new("BillboardGui",p)
        rim.Size=UDim2.fromScale(.65,.65)
        rim.MaxDistance=100
        local disc=Instance.new("Frame",rim)
        disc.BackgroundTransparency=1 disc.Size=UDim2.fromScale(1,1)
        Instance.new("UICorner",disc).CornerRadius=UDim.new(.5,0)
        local edge=Instance.new("UIStroke",disc)
        edge.Color=c edge.Thickness=e.critical and 2.5 or 1.5 edge.Transparency=.18
        local diameter=e.critical and 5 or 3.35
        tween:Create(rim,TweenInfo.new(.19),{Size=UDim2.fromScale(diameter,diameter)}):Play()
        tween:Create(edge,TweenInfo.new(.19),{Transparency=1}):Play()
        -- Spread tapered streaks around the camera's sight line.
        local basis=F(at)*workspace.CurrentCamera.CFrame.Rotation
        local count=e.critical and 7 or 4
        for i=1,count do
            local ray=basis*R(0,0,math.pi*2*i/count+.38)*R(.25+i%3*.21,0,0)
            local shard=gem(scene,V(.09,.7,.09),c,ray*F(0,.6,0),Enum.PartType.Block)
            tween:Create(shard,TweenInfo.new(.18+i%3*.025),{
                CFrame=ray*F(0,diameter*(.57+i%3*.13),0),
                Size=V(.05,.15,.05),Transparency=1
            }):Play()
            game.Debris:AddItem(shard,.26)
        end""")
    before('            local tag=Instance.new("BillboardGui",p)', '''            if reticle and reticle.Parent then
                local old=reticle:FindFirstChild("Contact")
                if old then old:Destroy() end
                local mark=Instance.new("Frame",reticle)
                mark.Name="Contact" mark.BackgroundTransparency=1
                mark.Size=UDim2.fromScale(1,1)
                for i=1,4 do
                    local angle=45+90*i
                    local dx,dy=math.cos(math.rad(angle)),math.sin(math.rad(angle))
                    local tickMark=Instance.new("Frame",mark)
                    tickMark.AnchorPoint=Vector2.new(.5,.5)
                    tickMark.Size=px(e.critical and 10 or 7,2)
                    tickMark.Rotation=angle tickMark.BorderSizePixel=0
                    tickMark.BackgroundColor3=c tickMark.ZIndex=reticle.ZIndex+1
                    tickMark.Position=UDim2.new(.5,dx*12,.5,dy*12)
                    tween:Create(tickMark,TweenInfo.new(.18),{
                        Position=UDim2.new(.5,dx*20,.5,dy*20),BackgroundTransparency=1
                    }):Play()
                end
                game.Debris:AddItem(mark,.2)
            end
''')
