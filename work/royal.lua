    -- Native buttons, independently placed sprites, live server state.
    local atlas,canvas,signature,failed
    local function royal(team,heroes,destination,replacing,w,h)
        if not state.editor or page~=1 or w/h<1.18 or failed then return false end
        if not atlas then
            local ok,result=pcall(plates)
            if not ok then failed=true warn("Preset artwork",result) return false end
            atlas=result
        end
        if not freeArt[state.side] then
            local ok,err=pcall(illustrated,state.side)
            if not ok then failed=true warn("Roster portraits",err) return false end
        end
        local tier=tiers[filters[1]]
        local key={state.side,w,h,destination,tier,team.gold,state.message or ""}
        local selected,options={},{}
        for i,u in heroes do
            selected[u.code]=i
            table.insert(key,u.code..u.maxHp.."/"..u.maxMp)
        end
        for _,v in state.options do options[v.code]=v table.insert(key,v.code..tostring(v.locked)) end
        local id=table.concat(key,"|")
        if canvas and signature==id then return true end
        if canvas then canvas:Destroy() end
        signature=id
        if artSide~=state.side then release() artSide=state.side end
        local function node(class,parent,x,y,dx,dy,z)
            local n=Instance.new(class)
            n.BackgroundTransparency=1 n.BorderSizePixel=0 n.ZIndex=z or 2
            place(n,x,y,dx,dy) n.Parent=parent
            return n
        end
        canvas=node("Frame",root,0,0,1672,941,3)
        canvas.Name="RoyalRoster"
        local blur=Instance.new("BlurEffect")
        blur.Name="Roster focus"
        blur.Size=13
        blur.Parent=workspace.CurrentCamera
        canvas.Destroying:Once(function() blur:Destroy() end)
        canvas.AnchorPoint=Vector2.new(.5,.5)
        canvas.Position=UDim2.fromScale(.5,.5)
        Instance.new("UIScale",canvas).Scale=math.min(w/1672,h/941)
        local function sprite(x,y,dx,dy,a,b,c,d,z)
            a,b,c,d=a or x,b or y,c or dx,d or dy
            local first
            for i=1,2 do
                local origin=(i-1)*836
                local left,right=math.max(origin,a),math.min(origin+836,a+c)
                if right>left then
                    local n=node("ImageLabel",canvas,x+dx*(left-a)/c,y,dx*(right-left)/c,dy,z)
                    n.ImageContent=atlas[i]
                    n.ImageRectOffset=Vector2.new(left-origin,b)
                    n.ImageRectSize=Vector2.new(right-left,d)
                    first=first or n
                end
            end
            return first
        end
        local function shade(n,colors,angle)
            local g=Instance.new("UIGradient",n)
            g.Rotation=angle or 90
            local keys={}
            for i,col in colors do table.insert(keys,ColorSequenceKeypoint.new((i-1)/(#colors-1),col)) end
            g.Color=ColorSequence.new(keys)
            return g
        end
        local function rim(n,selected)
            Instance.new("UICorner",n).CornerRadius=UDim.new(0,16)
            local stroke=Instance.new("UIStroke",n)
            stroke.Thickness=selected and 4 or 3
            stroke.Color=Color3.new(1,1,1)
            shade(stroke,selected and {rgb(255,182,52),rgb(255,252,186),rgb(254,145,25),rgb(255,245,182)} or {rgb(250,251,255),rgb(92,105,147),rgb(221,234,255),rgb(83,92,134),rgb(233,236,255)},65)
        end
        local function inkbox(x,y,dx,dy,z,color)
            local n=node("Frame",canvas,x,y,dx,dy,z)
            n.BackgroundTransparency=0 n.BackgroundColor3=color or rgb(9,13,42)
            return n
        end
        local ivory=rgb(255,248,227)
        local amber=rgb(255,213,104)
        local function words(value,x,y,dx,dy,size,tint,z)
            local n=node("TextLabel",canvas,x,y,dx,dy,z or 7)
            n.Font=Enum.Font.Garamond n.TextColor3=tint or ivory
            n.TextStrokeTransparency=.22 n.TextStrokeColor3=rgb(3,3,17)
            n.Text=value n.TextScaled=true
            Instance.new("UITextSizeConstraint",n).MaxTextSize=size
            return n
        end
        local function hit(name,x,y,dx,dy,fn)
            local b=node("TextButton",canvas,x,y,dx,dy,12)
            b.Name=name b.Text="" b.Activated:Connect(fn)
            b.MouseEnter:Connect(function() b.BackgroundColor3=amber b.BackgroundTransparency=.93 end)
            b.MouseLeave:Connect(function() b.BackgroundTransparency=1 end)
        end
        local function glow(x,y,dx,dy)
            for i=4,1,-1 do
                local n=node("Frame",canvas,x,y,dx,dy,6)
                Instance.new("UICorner",n).CornerRadius=UDim.new(0,22)
                local edge=Instance.new("UIStroke",n)
                edge.Color=i==1 and rgb(255,239,144) or rgb(255,161,24)
                edge.Thickness=({3,7,12,19})[i]
                edge.Transparency=({.02,.49,.8,.93})[i]
            end
        end
        -- Art rails leave the real lobby visible at the perimeter.
        sprite(0,0,1672,941)
        hit("Close",1552,55,80,72,function() send("leave") end)
        hit("Faction",442,100,192,76,function() send("changeFaction") end)
        if state.side==2 then
            inkbox(464,120,114,37,4)
            words("Dark",463,118,116,39,29)
        end
        if team.gold~=5000 then
        inkbox(1447,108,102,55,4)
        local amount=tostring(team.gold):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
        words(amount,1446,107,106,55,35,amber)
        end
        for i,name in tabs do hit(name,641+182*(i-1),94,181,97,function() switch(i) end) end
        if #heroes~=3 then
        inkbox(396,217,72,44,4)
        words(#heroes.."/3",397,215,70,47,35,amber)
        end
        for i,name in tiers do
            local x=({750,963,1184})[i]
            hit(name,x,208,({190,211,288})[i],65,function() switch(1,i) end)
        end
        if filters[1]~=3 then
            inkbox(1184,254,336,19,3)
            sprite(1184,255,336,13,620,255,190,13,4)

            sprite(filters[1]==1 and 713 or 942,254,264,26,1187,254,275,26,4)
        end
        local function portrait(code,x,y,d,wide)
            local p=node("Frame",canvas,x,y,wide or d,d,5)
            local tierName=Tiers.byCode[code]
            if tierName=="Free" then
                local index=table.find(Tiers.groups[state.side].Free,code)-1
                local img=node("ImageLabel",p,0,0,wide or d,d,5)
                img.ImageContent=illustrated(state.side)
                img.ImageRectOffset=Vector2.new(index%5*200+2,math.floor(index/5)*200+2)
                img.ImageRectSize=Vector2.new(196,196)
                img.ScaleType=Enum.ScaleType.Crop
            else
                drawHero(p,code,0,0,d)
            end
            for _,n in p:GetDescendants() do
                if n:IsA("GuiObject") then
                    n.ZIndex=5
                    if n:IsA("ImageLabel") then
                        n.Size=UDim2.fromScale(1,1)
                        n.ScaleType=Enum.ScaleType.Crop
                        Instance.new("UICorner",n).CornerRadius=UDim.new(0,12)
                        if wide and wide>190 then
                            local fade=Instance.new("UIGradient",n)
                            fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.70,0),NumberSequenceKeypoint.new(1,1)})
                        end
                    end
                end
            end
        end
        local function badge(i,x,y)
            sprite(x-6,y-7,54,65,72,({298,475,651})[i],54,65,8)
        end
        inkbox(58,270,530,530,3)
        for i=1,3 do
            local y=({278,454,631})[i]
            local u=heroes[i]
            local active=i==destination
            local sy=active and 454 or 278
            local bg=inkbox(73,y+5,494,152,4,Color3.new(1,1,1))
            shade(bg,active and {rgb(121,70,191),rgb(56,25,120),rgb(31,12,78),rgb(100,40,164)} or {rgb(51,79,131),rgb(18,31,65),rgb(11,19,45),rgb(30,46,87)})
            rim(bg,active)
            local function trim(dx,dy,ww,hh,ax,ay)
                sprite(dx,y+dy,ww,hh,ax,sy+ay,ww,hh,6)
            end
            if not active then
                trim(90,0,457,7,90,0)
                trim(90,155,457,7,90,155)
                trim(69,23,6,115,69,23)
                trim(565,23,7,115,565,23)
            else
                trim(90,0,457,7,90,0)
                trim(90,155,457,7,90,155)
            end
            local scene=sprite(79,y+10,481,142,275,sy+12,264,43,5)
            local haze=Instance.new("UIGradient",scene)
            haze.Rotation=90
            haze.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.6,.72),NumberSequenceKeypoint.new(1,.48)})
            Instance.new("UICorner",scene).CornerRadius=UDim.new(0,12)
            if u then
                portrait(u.code,80,y+10,142,202)
                words(string.upper(u.name),268,y+42,283,50,31,ivory)
                sprite(286,y+101,29,28,291,378,29,28,6)
                words(u.maxHp.." HP",316,y+97,100,35,23)
                sprite(420,y+99,24,31,421,376,24,31,6)
                words(u.maxMp.." MP",445,y+97,102,35,23)
            else
                words(active and "Choose a hero" or "Open slot",120,y+54,390,56,34,active and amber or ivory)
            end
            badge(i,84,y+24)
            if active then
                glow(73,y+5,494,152)
                local shine=inkbox(89,y+4,460,3,7,Color3.new(1,1,1))
                local g=Instance.new("UIGradient",shine)
                g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.43,1),NumberSequenceKeypoint.new(.5,.02),NumberSequenceKeypoint.new(.57,1),NumberSequenceKeypoint.new(1,1)})
                g.Offset=Vector2.new(-.55,0)
                game:GetService("TweenService"):Create(g,TweenInfo.new(2.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true,.45),{Offset=Vector2.new(.55,0)}):Play()
            end
            hit("Slot"..i,68,y,503,164,function()
                if u then focusSlot(i) else pinned=false refresh(false) end
            end)
        end
        inkbox(592,281,1023,444,3)
        local list=Tiers.groups[state.side][tier]
        local tall=#list<=5
        local legend={HC10=603,EC02=805,HC24=1003,HC33=1205,EC14=1405}
        for index,code in list do
            local v=options[code]
            if not v then continue end
            local pick=selected[code]
            local x=603+200*((index-1)%5)
            local y=284+(tall and 0 or math.floor((index-1)/5)*218)
            local height=tall and 432 or 213
            local src=legend[code]
            local active=pick==destination
            if src then
                if code=="HC33" and active then
                    sprite(x-10,y-11,218,450,1195,273,218,450,5)
                else
                    sprite(x,y,199,height,src,284,199,432,4)
                end
                if code=="HC33" and not active then
                    sprite(x,y,199,42,603,284,199,42,5)
                    for _,side in {0,1} do sprite(x+side*188,y+42,11,288,603+side*188,326,11,288,5) end
                    sprite(x,y+330,199,102,603,614,199,102,5)
                    inkbox(x+14,y+341,170,44,6)
                    words(v.name,x+12,y+344,174,36,25)
                end
            else
                local backing=inkbox(x+8,y+6,182,height-17,4,Color3.new(1,1,1))
                shade(backing,{rgb(55,67,127),rgb(22,33,74),rgb(10,14,42),rgb(37,45,92)})
                rim(backing,active)
                portrait(code,x+11,y+9,height-63,176)
                words(v.name,x+13,y+height-54,172,40,24,ivory)
            end
            if pick then
                if active and code~="HC33" then glow(x+8,y+(src and 19 or 6),182,height-(src and 35 or 17)) end
                if not (code=="HC33" and active and pick==2) then badge(pick,x+76,y+7) end
            elseif v.locked then
                inkbox(x+26,y+height*.44,147,40,8)
                words("Locked",x+27,y+height*.44,145,40,26,amber,9)
            end
            hit(code,x,y,199,height,function()
                if pick then focusSlot(pick)
                elseif not v.locked and not team.ready then
                    if replacing then send("replace",slot,code) else send("pick",code) end
                end
            end)
        end
        if not (replacing and heroes[destination].code=="HC33") then
        local foot=inkbox(823,764,597,38,4,Color3.new(1,1,1))
        Instance.new("UICorner",foot).CornerRadius=UDim.new(0,10)
        shade(foot,{rgb(9,12,40),rgb(10,13,41),rgb(22,24,55)})
        words(replacing and ("Choose a hero to replace "..heroes[destination].name) or ("Choose a hero for slot "..destination),826,761,599,46,30,ivory)
        end
        if state.message and state.message~="" and state.message~="Studio presets last for this session." then words(state.message,622,808,940,39,24,amber) end
        return true
    end
