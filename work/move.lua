    local movement={ [keys.W]=true,[keys.S]=true,[keys.A]=true,[keys.D]=true }
    local function pushMove()
        if phase~="fight" then return end
        local d=V(held(keys.D)-held(keys.A),0,held(keys.S)-held(keys.W))+touchDir
        if UIS:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then d=V() fire=false end
        local dir=R(0,yaw,0):VectorToWorldSpace(d/math.max(1,d.Magnitude))
        send("move",dir.X,dir.Z) lastMove=os.clock()
    end
    UIS.InputBegan:Connect(function(i)
        if movement[i.KeyCode] then task.defer(pushMove) end
    end)
    UIS.InputEnded:Connect(function(i)
        if movement[i.KeyCode] then task.defer(pushMove) end
    end)
