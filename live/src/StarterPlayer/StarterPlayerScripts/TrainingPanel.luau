-- Studio only. The field still owns input, camera, live unit models, aim and effects.
local S=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C=require(S:WaitForChild("Catalog"))
local groups=require(S:WaitForChild("TrainingRoster")).groups
local Panel={}
local rgb,px=Color3.fromRGB,UDim2.fromOffset
local ink,blue,teal,white,gold=rgb(13,26,44),rgb(40,65,91),rgb(16,112,113),rgb(230,245,255),rgb(255,211,126)
local screen,root,launch,board,small,leaveSmall,picker,list,scale,pickScale
local title,summary,result,damage,detail,description,cast,manual,enemyBtn,toggle
local state,send,aim,focus,lastSession
local skills,targets={},{}
local selected,index,folded="still",1,false
local choose,redraw
local function box(parent,class,x,y,w,h,color)
    local obj=Instance.new(class)
    obj.BorderSizePixel=0
    obj.BackgroundColor3=color or ink
    obj.Size=px(w,h)
    obj.Position=px(x,y)
    obj.Active=true
    obj.Parent=parent
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,7)
    corner.Parent=obj
    return obj
end
local function text(parent,caption,x,y,w,h,size,fn)
    local obj=box(parent,fn and "TextButton" or "TextLabel",x,y,w,h,blue)
    obj.Text=caption
    obj.Font=fn and Enum.Font.GothamBold or Enum.Font.GothamMedium
    obj.TextSize=size
    obj.TextWrapped=true
    obj.TextColor3=white
    if fn then obj.Activated:Connect(fn) else obj.BackgroundTransparency=1 end
    return obj
end
local function order(op,code)
    if not state.training and not state.trainingAvailable then return end
    if state.training then aim(nil) end
    send("training",op,code or "",state.training and state.training.session or 0)
    picker.Visible=false
end
local function get(id)
    for _,v in ipairs(state.units) do if v.uid==id then return v end end
end
local function current()
    local u=state.self
    local id=u.abilityCodes[index]
    return C.spells[id],id
end
local function destination(s)
    if s.target=="self" then return state.self,"Self" end
    local key=selected
    if s.target=="ally" then
        if not state.training.ally then return state.self,"Self" end
        key="ally"
    elseif s.target=="enemy" and key=="ally" then key="still" end
    local label=if state.training.enemy then "Enemy" elseif key=="moving" then "Moving" elseif key=="ally" then "Ally" else "Still"
    return get(state.training[key]),label
end
local function cycle()
    local id=state.training.enemy or state.self.code
    local pool={}
    if state.training.enemy then
        for _,group in ipairs(groups) do
            for _,code in ipairs(group.ids) do table.insert(pool,code) end
        end
    else
        for _,team in ipairs(C.heroes) do
            for _,code in ipairs(team) do table.insert(pool,code) end
        end
    end
    order(state.training.enemy and "enemy" or "switch",pool[table.find(pool,id)%#pool+1])
end
local function buildPicker()
    picker=box(screen,"Frame",0,0,530,452)
    picker.AnchorPoint=Vector2.new(.5,.5)
    picker.Position=UDim2.fromScale(.5,.5)
    picker.Visible=false
    pickScale=Instance.new("UIScale",picker)
    local caption=text(picker,"",12,7,420,33,18)
    caption.TextColor3=gold
    text(picker,"Close",444,7,74,32,14,function() picker.Visible=false end)
    local tabs=box(picker,"Frame",10,45,510,35)
    list=box(picker,"ScrollingFrame",10,89,510,353)
    list.ScrollBarThickness=5
    list.ScrollingDirection=Enum.ScrollingDirection.Y
    choose=function(heroes,tab)
        local pages=heroes and {{name="Sun  /  25",ids=C.heroes[1]},{name="Moon  /  25",ids=C.heroes[2]}} or groups
        caption.Text=heroes and "Hero training   /   50 heroes" or "Opponent   /   choose a model"
        tabs:ClearAllChildren()
        list:ClearAllChildren()
        picker.Visible=true
        local width=math.floor(510/#pages)
        for i,page in ipairs(pages) do
            local b=text(tabs,page.name,(i-1)*width,0,width-4,35,14,function() choose(heroes,i) end)
            if tab==i then b.BackgroundColor3=teal end
        end
        local ids=pages[tab].ids
        list.CanvasPosition=Vector2.zero
        list.CanvasSize=px(0,math.ceil(#ids/2)*42)
        for i,id in ipairs(ids) do
            local name=C.units[id].name.."   ·   "..id
            local b=text(list,name,(i-1)%2*252,math.floor((i-1)/2)*42,248,38,14,function()
                order(heroes and (state.training and "switch" or "start") or "enemy",id)
            end)
            if state.training and id==(heroes and state.self.code or state.training.enemy) then b.BackgroundColor3=teal end
        end
    end
end
local function build()
    screen=Instance.new("ScreenGui")
    screen.Name="HeroTraining"
    screen.ResetOnSpawn=false
    screen.DisplayOrder=8
    screen.Parent=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    root=box(screen,"Frame",0,0,344,1)
    root.AnchorPoint=Vector2.new(1,0)
    root.Position=UDim2.new(1,-12,0,52)
    root.BackgroundTransparency=1
    scale=Instance.new("UIScale",root)
    launch=text(screen,"Hero training   •   Studio",18,103,226,42,16,function() choose(true,1) end)
    launch.BackgroundColor3=teal
    leaveSmall=text(root,"Return to Lobby",46,0,150,34,14,function() order("exit") end)
    small=text(root,"Show training",202,0,142,34,15,function() folded=false redraw() end)
    board=box(root,"Frame",0,0,344,486)
    local function button(label,x,y,w,fn)
        return text(board,label,x,y,w,31,14,fn)
    end
    title=text(board,"",8,4,145,35,14)
    title.TextColor3=gold
    button("Hide",155,5,49,function() folded=true redraw() end)
    button("Return to Lobby",208,5,128,function() order("exit") end)
    button("Heroes",8,42,76,function() choose(true,state.self.t) end)
    button("Enemies",88,42,83,function() choose(false,1) end)
    button("Refill",175,42,73,function() order("refill") end)
    button("Reset",252,42,84,function() order("reset") end)
    summary=text(board,"",7,77,330,22,14)
    result=text(board,"",7,99,330,23,14)
    result.TextColor3=gold
    damage=text(board,"",7,121,330,21,14)
    damage.TextColor3=rgb(124,239,204)
    for i,key in ipairs({"still","moving","ally"}) do
        targets[key]=button(({"Still","Moving","Hurt ally"})[i],8+(i-1)*111,147,106,function()
            selected=key
            redraw()
        end)
    end
    enemyBtn=button("",8,147,214,function() choose(false,1) end)
    toggle=button("",226,147,110,function() order("toggle") end)
    button("Attack",8,183,104,function()
        local a=state.training
        if selected=="ally" then selected="still" end
        aim(nil)
        send("attack",a[selected])
    end).BackgroundColor3=teal
    button("Stop",116,183,76,function() aim(nil) send("stop") end)
    button("Dummies",196,183,83,function() order("enemy","") end)
    button("Next",283,183,53,cycle)
    for i=1,6 do
        skills[i]=button("",8+(i-1)%2*166,222+math.floor((i-1)/2)*34,162,function()
            index=i
            redraw()
        end)
    end
    detail=text(board,"",8,326,328,40,14)
    detail.TextColor3=gold
    description=text(board,"",10,367,324,57,14)
    cast=button("",8,427,166,function()
        local s=current()
        local v=destination(s)
        if v and s.target~="passive" then
            aim(nil)
            send("cast",index,v.x,v.y,v.uid)
        end
    end)
    cast.BackgroundColor3=teal
    manual=button("Aim on field",178,427,158,function() aim("cast",index) end)
    text(board,"WASD / click move   •   Space follow   •   1–6 skills",6,462,332,19,13)
    buildPicker()
end
redraw=function()
    local a,u=state.training,state.self
    board.Visible=not folded
    small.Visible=folded
    leaveSmall.Visible=folded
    if folded then return end
    local d=C.units[u.code]
    title.Text=d.name.."  ·  "..u.code
    local dice=d.sides>0 and d.dice or 0
    summary.Text=string.format("Attack %.0f–%.0f   •   %.2fs   •   Range %d",u.damage+dice,u.damage+dice*d.sides,u.cooldown,u.range)
    result.Text=a.last and string.format("%s   •   Last hit %.1f   •   %s",a.victim,a.last,a.kind) or "Choose a target and attack or select a skill"
    if a.incoming then result.Text=string.format("Last dealt %.1f   •   Enemy hit %.1f",a.last or 0,a.incoming) end
    damage.Text=string.format("Total %.1f    •    DPS (last 5s) %.1f",a.total,a.dps)
    for key,b in targets do
        b.Visible=not a.enemy
        b.BackgroundColor3=key==selected and teal or blue
    end
    enemyBtn.Visible=a.enemy~=nil
    toggle.Visible=a.enemy~=nil
    if a.enemy then
        local e=C.units[a.enemy]
        enemyBtn.Text=e.name.."  ·  "..a.enemy
        toggle.Text=a.firing and "Firing ON" or "Firing OFF"
        toggle.BackgroundColor3=a.firing and rgb(152,61,53) or blue
        if e.range==0 then toggle.Visible=false if not a.last then result.Text="Passive model   •   No weapon" end end
    end
    for i,b in ipairs(skills) do
        local id=u.abilityCodes[i]
        b.Visible=id~=nil
        if id then
            b.Text=i.."   "..C.spells[id].name
            b.BackgroundColor3=i==index and teal or blue
        end
    end
    local s,id=current()
    local rank=u.skills[index]
    local r=s.stats[rank]
    local cd=id=="AEme" and u.code=="EC14" and 150 or r.cd
    local left=math.max(0,u.cds[index]-state.time)
    detail.Text=string.format("%s   •   Rank %d   •   %s\n%d MP    /    %gs cooldown    /    %g range",s.name,rank,s.target,r.mana,cd,r.range)
    description.Text=s.desc
    local passive=s.target=="passive"
    local _,label=destination(s)
    cast.Visible=not passive
    manual.Visible=not passive and s.target~="self"
    cast.Text=left>0 and string.format("Ready in %.1fs",left) or "Cast   /   "..label
    if passive then detail.Text=s.name.."   •   Rank "..rank.."   •   Passive" end
end
-- Player View filters the main HUD separately, so test the Studio overlay first.
local function contains(g,x,y)
    if not g.Visible then return false end
    local pos,size=g.AbsolutePosition,g.AbsoluteSize
    return x>=pos.X and y>=pos.Y and x<pos.X+size.X and y<pos.Y+size.Y
end
function Panel.captures(point,inset)
    if not screen or not screen.Enabled then return false end
    local x,y=point.X-inset.X,point.Y-inset.Y
    return contains(picker,x,y) or contains(launch,x,y)
        or (root.Visible and (contains(board,x,y) or contains(small,x,y) or contains(leaveSmall,x,y)))
end
function Panel.update(s,transmit,arm,center,dock,expanded)
    state,send,aim,focus=s,transmit,arm,center
    if not s.trainingAvailable and not s.training then
        if screen then screen.Enabled=false picker.Visible=false end
        lastSession=nil
        return
    end
    if not screen then build() end
    screen.Enabled=true
    local size=screen.AbsoluteSize
    pickScale.Scale=math.clamp(math.min((size.X-16)/530,(size.Y-12)/452),.45,1.16)
    scale.Scale=math.clamp(math.min((size.Y-182)/486,size.X/790),.48,1.1)
    launch.Visible=s.trainingAvailable==true and not expanded
    if launch.Visible and dock then
        local pos,bounds=dock.AbsolutePosition,dock.AbsoluteSize
        launch.Position=px(pos.X,pos.Y+bounds.Y+4)
        launch.Size=px(bounds.X,math.max(32,bounds.Y))
    end
    root.Visible=s.training~=nil
    if not s.training then
        if lastSession then picker.Visible=false lastSession=nil end
        return
    end
    if lastSession~=s.training.session then
        lastSession=s.training.session
        picker.Visible=false
        folded,selected,index=false,"still",1
        aim(nil)
        focus(s.self.x,s.self.y)
    end
    redraw()
end
return Panel
