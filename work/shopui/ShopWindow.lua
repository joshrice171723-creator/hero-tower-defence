-- Single-vendor shop. Selecting an offer never submits a purchase.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C=require(Shared:WaitForChild("Catalog"))
local Rules=require(Shared:WaitForChild("ShopRules"))
local U=require(script.Parent:WaitForChild("FrostUI"))
local Icons=require(script.Parent:WaitForChild("Icons"))
local Stats=require(script.Parent:WaitForChild("ShopStats"))
local Portrait=require(script.Parent:WaitForChild("ShopIllustration"))
local Text=game:GetService("TextService")
local Window={}
local Tween=game:GetService("TweenService")
local rgb,px=Color3.fromRGB,UDim2.fromOffset
local box=U.rect
local navy,deep,gold,cyan=rgb(9,18,30),rgb(26,46,67),rgb(255,211,118),rgb(109,231,255)
local edge=rgb(63,103,153)
local themes={ngme=rgb(4,158,141),nC16=rgb(116,61,210),n006=rgb(185,88,32),
    n00C=rgb(187,55,25),n00B=rgb(97,73,186),nC12=rgb(36,118,155)}
local function label(p,s,x,y,w,h,size,color,align)
    return U.textAt(p,s,x,y,w,h,size,color or U.text,size>=25 and Enum.Font.GothamBold or Enum.Font.GothamMedium,align)
end
local function frame(p,name,x,y,w,h,r,top,bottom)
    local f=U.round(box(p,name,x,y,w,h,top),r)
    if bottom then U.shade(f,top,bottom) end
    return f
end
local function clock(t)
    t=math.max(0,math.ceil(t))
    return string.format("%d:%02d",math.floor(t/60),t%60)
end
local function format(n)
    local s=tostring(math.floor(n or 0))
    return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function def(id) return C.items[id] or C.units[id] end
local function price(p,d,x,y,w,h)
    local wood=(d.wood or 0)>0
    local tw=math.min(w,wood and 168 or 94,wood and h*5.8 or h*3.4)
    local start=x+(w-tw)/2
    local size=math.min(h,tw*(wood and .19 or .35),33)
    local width=wood and tw/2 or tw
    local fields={}
    for i,k in {"gold","wood"} do
        if i==2 and not wood then break end
        local left=start+(i-1)*width
        Icons.draw(p,k,"",left,y+(h-size)/2,size,size)
        fields[k]=label(p,format(i==1 and d.cost or d.wood),left+size+2,y,width-size-3,h,math.min(h*.82,24),nil,"left")
    end
    return function(u)
        fields.gold.TextColor3=u.gold<(d.cost or 0) and U.rose or U.text
        if fields.wood then fields.wood.TextColor3=u.wood<d.wood and U.rose or U.text end
    end
end
local function locked(s,v,id)
    local d=def(id)
    if Rules.retire[id] and s.time>=Rules.retire[id] then return "Retired" end
    local start=Rules.unlock[id] or 0
    if v.code~="nC05" and id~="n000" and (d.stock or 0)>0 and (d.restock or 0)>0 then
        start=math.max(start,d.stockStart or 0)
    end
    if s.time<start then return "Unlocks "..clock(start),start-s.time end
    local due=v.refill and v.refill[id]
    if due and due>s.time then return "Restock "..clock(due-s.time) end
end
local function blocked(s,v,id)
    local u,d=s.self,def(id)
    local status=locked(s,v,id)
    if status then return status end
    if v.readyAt and v.readyAt>s.time then return "Building "..clock(v.readyAt-s.time) end
    if not u.alive then return "Awaiting respawn" end
    if s.duel or (v.code=="nC05" and s.nextDuel and s.nextDuel-s.time<=2) then return "Closed for duel" end
    if math.max(u.frozenUntil or 0,u.stunUntil or 0)>s.time then return "Unable to trade" end
    if u.gold<(d.cost or 0) then return "Need "..format(math.ceil(d.cost-u.gold)).." gold" end
    if u.wood<(d.wood or 0) then return "Need "..format(math.ceil(d.wood-u.wood)).." wood" end
    local team=s.teams[u.t]
    if (id=="hpea" or id=="hsor") and team.tier>=10 then return "Maximum rank" end
    if (id=="e001" or id=="u001") and (team.guardian or team.guardians==0) then return "No guardian available" end
    if C.items[id] then
        if u.formCode=="E002" or u.formCode=="U002" or u.formCode=="H00I" then return "Return to normal form" end
        if not Rules.tomes[id] then
            for i=1,6 do if not (u.items[i] or u.items[tostring(i)]) then return end end
            return "Inventory full"
        end
    elseif d.building then
        local old=C.units[v.code]
        local credit=table.find(old.upgrades,id) and old.building and math.max(0,old.food) or 0
        if u.food+math.max(0,d.food)-credit>Rules.foodLimit then return "Supply limit" end
    end
end
local function distant(s,v)
    -- The builder is the purchasing actor for construction, not the hero.
    if v.owner==s.self.uid and #(C.units[v.code].builds or {})>0 then
        for _,hire in s.self.hires or {} do
            if hire.uid==v.uid and hire.role=="builder" then return false end
        end
    end
    return (s.self.x-v.x)^2+(s.self.y-v.y)^2>Rules.radius^2
end
local function bar(p,x,y,w,h,angle,c)
    local b=frame(p,"Detail",x-w/2,y-h/2,w,h,math.min(w,h)*.26,c)
    b.Rotation=angle
    return b
end
local function blades(p,x,y,d)
    for _,k in {-1,1} do
        local f=box(p,"Blade",x-d/2,y-d/2,d,d)
        f.Rotation=44*k
        bar(f,d*.5,d*.41,d*.17,d*.67,0,gold)
        bar(f,d*.5,d*.39,d*.1,d*.59,0,U.text)
        bar(f,d*.5,d*.82,d*.11,d*.29,0,rgb(191,108,34))
        bar(f,d*.5,d*.7,d*.49,d*.10,0,gold)
        U.kite(f,d*.5,d*.7,d*.12,U.frost)
    end
end
local function heading(f,w,h,v,color,close,target)
    local header=frame(f,"Header",3,3,w-6,h-3,14,color:Lerp(deep,.43),deep)
    box(header,"Edge",4,h-5,w-14,2,U.edge)
    local compact=w<740
    local d=math.min(h-14,compact and 33 or 48)
    if v.code=="nC05" then
        blades(header,10+d/2,h/2-2,d)
    elseif v.code=="nC15" then U.sigil(header,10+d/2,h/2,d*.85,U.sun)
    elseif v.code=="nC16" then U.crescent(header,10+d/2,h/2,d)
    elseif v.code=="ngme" then
        local x=10+d/2
        local y=h/2
        bar(header,x,y-d*.19,d*.3,d*.38,0,U.frost)
        bar(header,x,y-d*.35,d*.41,d*.13,0,gold)
        local glass=frame(header,"Vial",x-d*.32,y-d*.15,d*.64,d*.59,d*.3,U.frost,rgb(5,85,124))
        U.stroke(glass,U.text,1)
        U.gem(header,x,y+d*.13,d*.29,gold)
    elseif #C.units[v.code].upgrades>0 or #C.units[v.code].builds>0 then
        local x=10+d/2
        bar(header,x,h/2,d*.56,d*.62,0,gold)
        for i=-1,1 do bar(header,x+d*i*.21,h/2-d*.32,d*.15,d*.18,0,gold) end
        bar(header,x,h/2+d*.19,d*.17,d*.26,0,deep)
    else U.glyph(header,"bag",10+d/2,h/2,d) end
    local left=math.floor(w*(compact and .405 or .48))
    local title=U.storefronts[v.code]
    local unitDef=C.units[v.code]
    local twoLines=title and left-d-22>=200
    local shopName=label(header,title or unitDef.name,d+16,1,left-d-22,twoLines and h*.54 or h-5,compact and 21 or h*.39,nil,"left")
    shopName.Font=Enum.Font.GothamBold
    if twoLines then
        label(header,unitDef.desc,d+16,h*.54,left-d-22,h*.35,16,U.text,"left")
    end
    local side=math.max(target,h-22)
    local x=U.button(header,"×",w-h+(h-side)/2-3,(h-side)/2-2,side,side,close,rgb(224,51,49),U.text,h*.53)
    U.stroke(x,rgb(255,162,126),2)
    x.Name="Close"
    local unit=(w-h-left-6)/3
    local fields={}
    for i,k in {"gold","wood","food"} do
        local width=unit-5
        local pill=frame(header,k,left+(i-1)*unit,h*.18,width,h*.62,12,deep,navy)
        U.stroke(pill,U.edge,1)
        local icon=math.min(width*.36,h*.58)
        if k=="food" then
            local a=frame(pill,"Supply",4,h*.31-icon*.23,icon*.67,icon*.51,14,rgb(255,182,58),rgb(160,51,5))
            bar(pill,icon*.84,h*.31-icon*.22,icon*.33,icon*.11,-32,U.text)
            for _,dy in {-.34,-.23} do frame(pill,"Bone",icon*.85,h*.31+icon*dy,icon*.17,icon*.17,6,U.text) end
            bar(a,icon*.26,icon*.14,icon*.21,icon*.06,0,gold)
            a.Rotation=-32
            U.stroke(a,rgb(255,226,159),1)
        else Icons.draw(pill,k,"",1,h*.31-icon/2,icon,icon) end
        fields[k]=label(pill,"",icon+2,0,width-icon-5,h*.62,h*.32)
    end
    return function(u)
        fields.gold.Text=format(u.gold)
        fields.wood.Text=format(u.wood)
        fields.food.Text=format(u.food).."/"..Rules.foodLimit
    end
end
local function stockOf(v)
    local ids=table.clone(C.units[v.code].shop)
    if v.code=="nC05" then
        local first={"n009","n007","opeo","h009","ogru","nhea"}
        local ordered={}
        for _,id in first do if table.find(ids,id) then table.insert(ordered,id) end end
        for _,id in ids do if not table.find(first,id) then table.insert(ordered,id) end end
        return ordered
    end
    return ids
end
local function art(p,id,t,x,y,w,h,info)
    local f=frame(p,"Artwork",x,y,w,h,11,rgb(2,9,31),navy)
    f.ClipsDescendants=true
    Portrait.draw(f,id,t,info)
    return f
end
local statColors={Health=rgb(255,84,96),Damage=rgb(255,168,50),Armor=rgb(101,184,255),
    ["Attack range"]=rgb(209,151,255),["Move speed"]=U.frost}
local function statIcon(b,key,y)
    local c=statColors[key] or U.edge
    if key=="Health" then
        U.kite(b,15,y+2,11,c)
        for _,x in {6,13} do frame(b,"Heart",x,y-7,10,10,6,rgb(255,139,145),c) end
    elseif key=="Damage" then
        for i=0,3 do bar(b,15,y,4,20,i*45,c) end
        U.kite(b,15,y,8,U.sun)
    elseif key=="Armor" then
        U.kite(b,15,y+2,11,c)
        frame(b,"Shield",7,y-8,16,12,3,U.frost,c)
        bar(b,15,y,2,12,0,U.text)
    elseif key=="Attack range" then
        local ring=U.round(box(b,"Range",8,y-7,14,14),9)
        U.stroke(ring,c,2)
        bar(b,15,y,22,2,-45,gold)
        U.kite(b,22,y-7,5,U.sun)
    elseif key=="Move speed" then
        for i=0,2 do bar(b,16-i,y-5+i*5,17-i*3,4,-19,c) end
    else U.gem(b,15,y,11,c) end
end
local function details(parent,w,h,id,t,info,color,hint,target)
    parent:ClearAllChildren()
    local short=h<425
    local portraitH=math.floor(math.min(w*.64,h*(short and .30 or .37)))
    local portrait=art(parent,id,t,0,0,w,portraitH,info)
    if info.artId and (not C.units[info.artId].building or require(script.Parent.Towers).has(info.artId)) then
        local model,turn,toggle
        local function swap()
            if not model then
                model=frame(parent,"Rotation",0,0,w,portraitH,11,color,navy)
                turn=require(script.Parent.Pieces).preview(model,info.artId,t)
                if not turn then model:Destroy(); model=nil; return end
                for _,k in {-1,1} do
                    local b=U.button(model,k<0 and "‹" or "›",k<0 and 6 or w-42,portraitH/2-18,36,36,function() turn(k*math.pi/4) end,deep,cyan,26)
                    b.Name=k<0 and "TurnLeft" or "TurnRight"
                end
            else model.Visible=not model.Visible end
            portrait.Visible=not model.Visible
            toggle.Caption.Text=model.Visible and "Art" or "3D"
        end
        toggle=U.button(parent,"3D",w-49,5,43,28,swap,deep,cyan,16)
        toggle.Name="ToggleModel"
        toggle.ZIndex=3
    end
    local y=portraitH+3
    local titleH=short and 24 or 34
    label(parent,def(id).name,3,y,w-6,titleH,titleH*.79)
    y+=titleH
    label(parent,(info.level and "Level "..info.level.."  •  " or "")..info.role,0,y,w,21,17,gold)
    y+=23
    local list=U.scroll(parent,0,y,w,h-y)
    list.Name="Stats"
    local fs=target>0 and math.clamp(math.ceil(target*.30),16,22) or w<260 and 15 or 16
    local textH=Text:GetTextSize(info.description,fs,U.body,Vector2.new(w-22,1000)).Y+6
    U.textAt(list,info.description,6,1,w-22,textH,fs,U.muted,U.body,nil,true)
    local top=textH+4
    local rh=target>0 and target+4 or math.clamp(math.floor((h-y-top)/6),28,37)
    for _,row in info.rows do
        local b=U.button(list,"",3,top,w-15,rh-3,function() hint(row) end,deep)
        b.Name="Stat_"..row[1]
        b.MouseEnter:Connect(function() hint(row) end)
        b.MouseLeave:Connect(function() hint(nil,row) end)
        U.stroke(b,rgb(25,80,138),1)
        statIcon(b,row[1],(rh-3)/2)
        local split=math.floor((w-53)*(row[4] and .42 or .56))
        label(b,row[1],30,0,split,rh-3,w<260 and 14 or 16,U.muted,"left")
        local value=row[4] and row[4].." → "..row[2] or row[2]
        label(b,value,30+split,0,w-53-split,rh-3,17,row[4] and cyan or U.text,"right")
        top+=rh
    end
    list.CanvasSize=px(0,top+2)
end
local function offerHint(action,travel,reason,compact)
    if travel then return compact and "Opens on arrival" or "Shop reopens on arrival  •  No automatic purchase" end
    if reason then return compact and "Tap a stat" or "Select another offer or tap a stat for details" end
    if action=="Buy" then return compact and "Pick item → Buy" or "Select an item, then choose Buy" end
    if action=="Recruit" then return compact and "Pick unit → Recruit" or "Select a unit, then choose Recruit" end
    if action=="Build" then return compact and "Pick a site" or "Pick clear ground near this builder" end
    return compact and "Tap a stat" or "Select an offer  •  Tap a stat for details"
end
function Window.mount(shade,W,H,v,initial,get,send,close,openBag,scale)
    local w,h=math.min(W-28,1160),math.min(H-30,705)
    local compact=w<740
    -- Reserve space for touch controls before sizing the offer grid.
    local target=game:GetService("UserInputService").TouchEnabled and math.clamp(math.ceil(44/(scale or 1)),52,82) or 0
    local headerH=math.max(target+12,math.clamp(math.floor(h*.12),51,77))
    local color=themes[v.code] or (v.t==2 and rgb(89,61,164) or rgb(26,92,164))
    local f=frame(shade,"ShopWindow",(W-w)/2,(H-h)/2,w,h,18,deep,navy)
    U.stroke(f,gold,2)
    local at=f.Position
    f.Position=at+px(0,10)
    Tween:Create(f,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=at}):Play()
    local updateHeader=heading(f,w,headerH,v,color,close,target)
    U.gem(f,w/2,0,17,U.frost)
    U.gem(f,w/2,h,16,U.frost)
    local top=headerH+13
    local lw=math.floor(w*(compact and .44 or .33))
    box(f,"Divider",lw+18,headerH+3,2,h-headerH-6,U.card)
    local bx=lw+29
    local rw=w-bx-11
    local bh=h-top-11
    local actionH=math.max(target,math.clamp(math.floor(bh*.118),46,66))
    local inspector=box(f,"Inspector",10,top,lw,bh-actionH-9)
    local ids=stockOf(v)
    local chosen=v.code=="nC05" and table.find(ids,"n007") and initial.time<Rules.retire.n007 and "n007" or ids[1]
    if locked(initial,v,chosen) then
        for _,id in ids do if not locked(initial,v,id) then chosen=id break end end
    end
    -- Keep the inspector and action fixed. Only the offer list scrolls.
    local footerH=target>0 and math.max(54,target) or 41
    local gridH=bh-footerH-2
    local gap=8
    local cols=math.min(#ids==5 and 3 or #ids,math.clamp(math.floor((rw-6)/164),1,4))
    local rows=math.ceil(#ids/cols)
    local cw=math.floor((rw-6)/cols)-gap
    local horizontal=cols==1 and compact and cw>=218
    local ch=horizontal and 96 or math.clamp(math.floor(gridH/rows)-gap,124,236)
    local canvasH=rows*(ch+gap)
    local grid=U.scroll(f,bx,top,rw,gridH)
    grid.Name="Offers"
    grid.CanvasSize=px(0,canvasH)
    grid.ScrollingEnabled=canvasH>gridH
    local cards={}
    local tick,render
    local hovered
    local function itemPreview(d,display)
        local parts={d.name}
        if d.cost~=nil then table.insert(parts,d.cost.."g") end
        if d.wood and d.wood>0 then table.insert(parts,d.wood.." wood") end
        local first=display.rows[1]
        if first and (Rules.tomes[d.id] or Rules.equipment[d.id]) and first[1]~="Inventory" then
            table.insert(parts,display.role.." • "..first[1].." "..first[2])
        else table.insert(parts,display.description) end
        return table.concat(parts,"   •   ")
    end
    local info,activeHint,signature,confirmUntil
    local receipt,receiptUntil=nil,0
    local tooltip=U.panel(f,"StatTip",bx,top,rw-5,90,navy,cyan)
    tooltip.ZIndex=6
    tooltip.Visible=false
    local dismiss
    local function hint(row,leaving)
        if leaving and activeHint~=leaving then return end
        activeHint=row
        tooltip.Visible=row~=nil
        if not row then return end
        for _,q in tooltip:GetChildren() do if q:IsA("GuiObject") and q~=dismiss then q:Destroy() end end
        local txt=row[3] or tostring(row[2])
        local side=math.max(32,target)
        local bodyY=side+9
        local textH=Text:GetTextSize(txt,16,U.body,Vector2.new(rw-40,2000)).Y+8
        local height=math.min(gridH,bodyY+textH+8)
        tooltip.Size=px(rw-5,height)
        tooltip.Position=px(bx,h-height-footerH-14)
        label(tooltip,row[1].."   "..row[2],10,4,rw-side-25,side,20,gold,"left")
        local body=U.scroll(tooltip,10,bodyY,rw-28,height-bodyY-6)
        body.CanvasSize=px(0,textH)
        body.ScrollingEnabled=textH>height-bodyY-6
        U.textAt(body,txt,0,0,rw-40,textH,16,U.text,U.body,"left",true)
    end
    local tipSide=math.max(32,target)
    dismiss=U.button(tooltip,"×",rw-tipSide-10,4,tipSide,tipSide,function() hint(nil) end,U.card)
    -- A capped Leaf is legal but consumes gold and stock without granting XP.
    -- Scope consent to this mounted vendor, current hero and offer.
    local leafAt,leafOwner
    local function cappedLeaf(u)
        return chosen=="tgxp" and u.level>=10
    end
    local function pendingLeaf(u)
        return leafAt and leafOwner==u.uid and os.clock()-leafAt<4
    end
    local action=U.button(f,"",10,h-actionH-11,lw,actionH,function()
        local s,current=get()
        if not current or current.uid~=v.uid or current.code~=v.code then close(); return end
        if distant(s,current) then close(); send("travelShop",current); return end
        if blocked(s,current,chosen) then leafAt=nil return end
        if cappedLeaf(s.self) then
            if not pendingLeaf(s.self) then
                leafAt,leafOwner=os.clock(),s.self.uid
                receiptUntil=0
                tick()
                return
            end
            if os.clock()-leafAt<.5 then return end -- reject a rapid double tap
        end
        leafAt=nil
        if chosen=="o00B" and (confirmUntil or 0)<os.clock() then
            confirmUntil=os.clock()+4
            tick()
            return
        end
        confirmUntil=nil
        send("buy",chosen,current.uid)
    end,deep)
    action.Name="Purchase"
    local rim=U.stroke(action,cyan,1.5)
    local gradient=Instance.new("UIGradient")
    action.BackgroundColor3=U.text
    gradient.Rotation=90
    gradient.Parent=action
    local buyColor=ColorSequence.new(rgb(32,149,221),rgb(15,68,152))
    local gray=ColorSequence.new(U.card,deep)
    local red=ColorSequence.new(rgb(236,96,55),rgb(142,29,30))
    local costBox=box(action,"Price",lw*.54,3,lw*.40,actionH-6)
    local footerY=h-11-footerH
    local sellWidth=openBag and C.items[ids[1]] and math.min(132,math.floor(rw*.36)) or 0
    if sellWidth>0 then
        U.button(f,"Bag / Sell",bx+rw-sellWidth,footerY,sellWidth,footerH,openBag,deep,gold,17)
    end
    local footer=label(f,"",bx,footerY,rw-sellWidth-5,footerH,19,U.muted)
    footer.TextWrapped=true
    local function selectOffer(id)
        chosen=id
        leafAt=nil
        hovered=nil
        receiptUntil=0
        confirmUntil=nil
        hint(nil)
        local s=get()
        info=Stats.describe(id,v.code,s)
        details(inspector,lw,bh-actionH-9,id,s.self.t,info,color,hint,target)
        costBox:ClearAllChildren()
        price(costBox,def(id),0,0,lw*.40,actionH-6)
        for code,c in cards do
            local selected=code==id
            c.line.Color=selected and cyan or edge
            c.line.Thickness=selected and 2.5 or 1
            c.check.Visible=selected
            c.face.BackgroundColor3=selected and U.card or deep
        end
    end
    render=function()
        grid:ClearAllChildren()
        table.clear(cards)
        local s=get()
        for i,id in ipairs(ids) do
            local d=def(id)
            local x=gap/2+((i-1)%cols)*(cw+gap)
            local y=gap/2+math.floor((i-1)/cols)*(ch+gap)
            local b=U.round(box(grid,"Offer_"..id,x,y,cw,ch,deep,"TextButton"),13)
            b.Text=""
            b.AutoButtonColor=false
            local line=U.stroke(b,edge,1)
            local display=Stats.describe(id,v.code,s)
            local pic=horizontal and ch-8 or math.floor(ch*.5)
            local left=horizontal and pic+9 or 5
            local width=cw-left-5
            local base=horizontal and 3 or pic+2
            local row=math.min(32,math.floor((ch-base-4)/3))
            local icon=art(b,id,s.self.t,4,4,horizontal and pic-2 or cw-8,pic-2,display)
            U.stroke(icon,edge,1)
            label(b,d.name,left,base,width,row,math.min(20,row)).Font=Enum.Font.GothamBold
            local updatePrice=price(b,d,left,base+row,width,row)
            local strip=frame(b,"Availability",left,base+2*row,width,row,7,deep,navy)
            U.stroke(strip,U.edge,1)
            local lockText=label(strip,"",3,0,width-6,row,math.min(16,row-1),U.muted)
            local check=frame(b,"Selected",horizontal and pic-25 or cw-31,6,25,25,8,cyan,U.edge)
            bar(check,9,14,9,4,45,navy)
            bar(check,16,12,14,4,-50,navy)
            cards[id]={strip=strip,lockText=lockText,line=line,check=check,face=b,price=updatePrice}
            b.Activated:Connect(function() selectOffer(id); tick() end)
            local preview=C.items[id] and itemPreview(d,display)
            b.MouseEnter:Connect(function()
                if chosen~=id then line.Color=gold end
                if preview and game:GetService("UserInputService").MouseEnabled then hovered=preview end
            end)
            b.MouseLeave:Connect(function()
                if hovered==preview then hovered=nil end
                line.Color=chosen==id and cyan or edge
            end)
        end
        selectOffer(chosen)
    end
    tick=function()
        local s,current=get()
        if not current or current.uid~=v.uid or current.code~=v.code then close(); return end
        local u=s.self
        local team=s.teams[u.t]
        local key=table.concat({team.tier,team.guardians or 0,Rules.stage(s)},":")
        if key~=signature then signature=key; render() end
        updateHeader(u)
        for id,c in cards do
            local reason=blocked(s,current,id)
            local selected=chosen==id
            c.lockText.Text=reason or (selected and "Selected" or "View details")
            c.lockText.TextColor3=reason and U.muted or selected and cyan or U.text
            c.strip.UIStroke.Color=selected and cyan or edge
            c.price(u)
        end
        local travel=distant(s,current)
        local reason=blocked(s,current,chosen)
        local warn=cappedLeaf(u) and not travel and not reason
        if not warn or not pendingLeaf(u) then leafAt=nil end
        local remove=chosen=="o00B"
        local verb=remove and (confirmUntil or 0)>os.clock() and "Confirm removal" or info.action
        if table.find(C.units[current.code].builds or {},chosen) then verb="Place" end
        if warn then verb=leafAt and "Confirm • 0 XP" or "Buy • 0 XP" end
        action.Caption.Text=travel and "Travel to shop" or reason or verb
        local priced=not travel and not reason and not remove and ((def(chosen).cost or 0)>0 or (def(chosen).wood or 0)>0)
        costBox.Visible=priced
        action.Caption.Size=px((priced and lw*.51 or lw)-10,actionH-2)
        action.Caption.Position=px(priced and lw*.064 or 5,1)
        action.Caption.UITextSizeConstraint.MaxTextSize=math.floor(actionH*.4)
        rim.Color=travel and cyan or reason and edge or (remove or warn) and U.rose or cyan
        gradient.Color=travel and buyColor or reason and gray or (remove or warn) and red or buyColor
        local _,remains=locked(s,current,chosen)
        local ends=Rules.retire[chosen]
        local retiring=ends and ends-s.time
        local status=offerHint(info.action,travel,reason,compact)
        local offer=def(chosen)
        local missingGold=math.ceil((offer.cost or 0)-u.gold)
        local missingWood=math.ceil((offer.wood or 0)-u.wood)
        if reason and string.sub(reason,1,5)=="Need " then
            local costs={}
            if (offer.cost or 0)>0 then table.insert(costs,format(offer.cost).." gold") end
            if (offer.wood or 0)>0 then table.insert(costs,format(offer.wood).." wood") end
            local cost="Price  "..table.concat(costs," + ")
            status=travel and ("Opens on arrival\n"..cost) or cost
            if not travel and missingGold>0 and missingWood>0 then
                action.Caption.Text="Need "..format(missingGold).." gold + "..format(missingWood).." wood"
            end
        end
        local prefix=""
        if remains and remains>0 then
            status="Unlocks in "..clock(remains)
        elseif retiring and retiring>0 then
            prefix=(compact and "" or "Available for ")..clock(retiring)..(compact and " left" or "")
        end
        if prefix~="" then status=prefix..(compact and "\n" or "    ")..status end
        if warn then
            status=leafAt and "Max level • Tap Confirm to spend gold and stock for 0 XP."
                or "Max level • Buying consumes gold and stock for 0 XP."
        end
        footer.TextColor3=os.clock()<receiptUntil and cyan or U.muted
        footer.Text=os.clock()<receiptUntil and receipt or (not warn and not travel and not reason and hovered) or status
    end
    return tick,function(text)
        receipt=text
        receiptUntil=os.clock()+2.3
        tick()
    end
end
return Window
