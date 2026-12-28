-- Optional Roblox host. All parents and dependencies are supplied by the caller.
-- Mount only into a blank, full-viewport Frame with a synthetic frame and callback.
return function(Hud, Fusion, U, Crown, parent, first, action)
    local px, rgb = UDim2.fromOffset, Color3.fromRGB
    local coal, navy, steel, gold = rgb(6,14,25), rgb(25,46,65), rgb(100,138,162), rgb(240,201,127)
    local sun = Crown.team(1)
    local root = U.rect(parent,"Pilot",0,0,1,1)
    local tray = U.round(U.rect(root,"DuelKit",0,0,440,96,navy),6)
    U.shade(tray,navy,coal)
    U.stroke(tray,steel,1)
    local controls, fills, labels, overlays = {}, {}, {}, {}
    local function label(p,text,x,y,w,h,color)
        return U.textAt(p,text,x,y,w,h,14,color,Enum.Font.GothamBold)
    end
    for i,name in Hud.names do
        if i<=2 then
            local meter = U.rect(root,name,0,0,112,34)
            controls[i] = meter
            fills[i] = Crown.meter(meter,112,34,if i==1 then rgb(30,142,117) else rgb(39,104,203))
            labels[i] = label(meter,"",2,0,108,34,U.text)
        else
            local team = i==15
            local b = U.button(root,if team then "Team" else "",0,0,if team then 46 else 44,
                if team then 92 else 44,function() action(name) end,
                if team then sun.field else navy,if team then sun.light else U.text,13)
            controls[i] = b
            if not team then
                b.UIStroke.Color = if i<=8 then sun.edge else steel
                U.shade(b,if i<=8 then rgb(41,69,89) else navy,coal)
                -- Abstract slot ids stand in for spell and equipment art.
                label(b,name,1,24,42,18,U.text)
                overlays[i] = U.round(U.rect(b,"Cooldown",1,1,42,42,coal),5)
                overlays[i].BackgroundTransparency = .38
                labels[i] = label(b,"",1,4,42,20,gold)
            end
        end
    end
    local function write(i,value)
        if i=="layout" then
            tray.Position, tray.Size = px(value.left,value.top), px(value.width,96)
            for j,box in value.boxes do
                controls[j].Position = px(box.x,box.y)
            end
        elseif i<=2 then
            fills[i].Size = px(108*value/100,30)
            labels[i].Text = Hud.names[i].." "..value.."/100"
        else
            overlays[i].Visible = value~=""
            labels[i].Text = value
        end
    end
    local view = Hud.mount(Fusion,first,write,action)
    local function resize()
        local size = parent.AbsoluteSize
        root.Visible = size.X>=360 and size.Y>=320
        if root.Visible then
            root.Size = px(size.X,size.Y)
            view.resize(size.X,size.Y)
        end
    end
    resize()
    local connection = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    return {update=view.update, destroy=function()
        connection:Disconnect()
        view.destroy()
        root:Destroy()
    end}
end
