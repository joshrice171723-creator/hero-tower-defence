    local s=t.heroes[t.active]
    local Art=require(script.Parent.ShopIllustration)
    local Icons=require(script.Parent.Icons)
    local C=require(S.Catalog)
    local panel=Instance.new("ScrollingFrame",screen)
    bagPanel=panel
    panel.Position=UDim2.new(1,-14,.46,0) panel.AnchorPoint=Vector2.new(1,.5)
    panel.Size=px(424,512) panel.BackgroundColor3=navy panel.BackgroundTransparency=.055
    local fit=Instance.new("UIScale",panel)
    fit.Scale=math.min(1,(screen.AbsoluteSize.X-25)/424,(screen.AbsoluteSize.Y-152)/512)
    panel.BorderSizePixel=0 panel.ScrollBarThickness=5 panel.ZIndex=15
    Instance.new("UICorner",panel).CornerRadius=UDim.new(0,10)
    text(panel,"BACKPACK   •   Combat stays live",12,10,350,32,gold)
    text(panel,"×",370,10,38,32,ice,function() bagOpen=false inventory() end)
    local detail=text(panel,s.name.."    /    Select gear to move or inspect",12,48,396,54,ice)
    local selected,chosen
    local function tile(x,y,code,i,equipped)
        local tint=if not code or code=="" then rgb(81,101,126) else equipped and ice or gold
        local box
        local function choose()
            if equipped and selected and selected~=i then
                send("order",selected,i) selected=nil
                return
            end
            if not code or code=="" then return end
            if chosen then chosen.UIStroke.Thickness=1 end
            chosen=box chosen.UIStroke.Thickness=3
            local data=C.items[code]
            detail.Text=data.name.."   •   "..(data.desc or "")
            if equipped then
                if selected==i then send("stash",t.active,i) selected=nil return end
                selected=i
            else
                selected=nil send("equip",t.active,i)
            end
        end
        box=text(panel,"",x,y,60,63,tint,choose)
        box.BackgroundColor3=if equipped then rgb(28,65,98) else rgb(61,47,94)
        if code and code~="" then
            local art=Instance.new("Frame",box)
            art.Size=px(54,54) art.Position=px(3,3) art.BackgroundTransparency=1
            if not Art.item(art,code) then Icons.draw(art,"item",code,0,0,54,54) end
            box.MouseEnter:Connect(function() local d=C.items[code] detail.Text=d.name.."   •   "..(d.desc or "") end)
        end
        local key=text(box,tostring(i),2,43,19,18,tint)
        key.TextSize=12 key.ZIndex=19
    end
    text(panel,s.name.."   /   EQUIPPED",12,112,396,26,ice)
    for i=1,6 do tile(12+(i-1)*67,145,h.itemCodes[i],i,true) end
    text(panel,"Pick two slots to swap. Tap the same slot twice to stash.",12,216,396,39,ice)
    text(panel,"SHARED GEAR   /   Tap an item to equip",12,266,396,26,gold)
    for i,code in t.bagCodes or {} do tile(12+((i-1)%6)*67,300+math.floor((i-1)/6)*68,code,i,false) end
    local y=300+math.max(1,math.ceil(#t.bag/6))*68
    if #t.bag==0 then text(panel,"Stashed gear is safe when a hero falls.",12,304,396,50,ice) end
    text(panel,"HERO STATS    /    "..s.name,12,y+5,396,28,gold)
    text(panel,string.format("STR %d     AGI %d     INT %d     DEF %.1f\\nATK %d     %.2fs per hit     Range %.1f",s.str,s.agi,s.int,s.armor,s.damage,s.interval,s.range),12,y+39,396,55,ice)
    panel.CanvasSize=px(0,y+110)
