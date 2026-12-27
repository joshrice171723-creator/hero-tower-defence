local wingedSheet=require(script.Parent.Crown).wingedSheet
-- The server owns picks, prices, inventory and ready status.
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Catalog)
local Rules = require(Shared.ShopRules)
local Tiers = require(Shared.HeroTiers)
local Gallery = require(script.Parent.HeroGallery)
local Faces = require(script.Parent.PortraitData)
local U = require(script.Parent.FrostUI)
local Art = require(script.Parent.ShopIllustration)
local Icons = require(script.Parent.Icons)
local rgb = Color3.fromRGB
local night, panel, slate = rgb(5,5,24), rgb(14,21,58), rgb(23,36,82)
local edge, lit, teal = rgb(80,102,158), rgb(148,231,255), rgb(119,45,190)
local gold, ink, dim = rgb(255,211,118), rgb(235,242,251), rgb(161,184,207)
local function place(o,x,y,w,h)
	o.Position = UDim2.fromOffset(x,y)
	o.Size = UDim2.fromOffset(math.max(1,w),math.max(1,h))
	return o
end
local function box(parent,name,color,outline,click)
	local b = Instance.new(click and "TextButton" or "Frame")
	b.Name = name
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	if click then
		b.Text = ""
		b.Activated:Connect(click)
	end
	if outline then
		Instance.new("UICorner",b).CornerRadius = UDim.new(0,6)
		local line = Instance.new("UIStroke",b)
		line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		line.Color = outline
        if name~="Portrait" and name~="Art" then
            line.Thickness=1.4
            local rim=Instance.new("UIGradient",line)
            rim.Rotation=90
            rim.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.52,rgb(147,157,201)),
                ColorSequenceKeypoint.new(1,rgb(250,227,200))})
            local enamel=Instance.new("UIGradient",b)
            enamel.Rotation=90
            enamel.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,rgb(171,188,254)),
                ColorSequenceKeypoint.new(.07,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.49,rgb(202,213,255)),
                ColorSequenceKeypoint.new(.51,rgb(166,182,238)),
                ColorSequenceKeypoint.new(.93,rgb(100,117,192)),
                ColorSequenceKeypoint.new(1,rgb(59,65,133))})
        end
	end
	b.Parent = parent
	return b
end
local function label(parent,str,color,size,align)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = str
	t.TextScaled = true
	t.TextColor3 = color
	t.Font = Enum.Font.GothamBold
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	Instance.new("UITextSizeConstraint",t).MaxTextSize = size
	t.Parent = parent
	return t
end
local center,right = Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local tabs = {"Hero Shop","Item Shop","Backpack","Presets"}
local tiers = {"Free","Pass","Legendary"}
local categories = {"Tomes","Gear","Spells","All"}
local category,storefront = {},{}
for vendor,group in {ngme=1,nC12=2,n006=2,n00C=3,n00B=3} do
	for _,code in C.units[vendor].shop do
		category[code]=group
		storefront[code]=U.storefronts[vendor]
	end
end
local function countItems(items)
	local count = 0
	for _,item in ipairs(items) do
		if item ~= "" then count += 1 end
	end
	return count
end
-- Stretch the two plain rails and the middle row only.
local function wingedBorder(host)
    local sheet=wingedSheet(host)
    if not sheet then return end
    local xs,ys={0,132,254,706,828,960},{0,130,235,346}
    local parts={}
    for j=1,3 do
        for i=1,5 do
            local p=Instance.new("ImageLabel")
            p.BackgroundTransparency=1
            p.ImageContent=sheet
            p.ImageRectOffset=Vector2.new(xs[i],ys[j])
            p.ImageRectSize=Vector2.new(xs[i+1]-xs[i],ys[j+1]-ys[j])
            p.Parent=host
            table.insert(parts,p)
        end
    end
    return function(w,h,k)
        local corner,half=math.round(132*k),math.round(226*k)
        local x={0,corner,math.floor(w/2)-half,math.floor(w/2)+half,w-corner,w}
        local y={0,math.round(130*k),h-math.round(111*k),h}
        for j=1,3 do
            for i=1,5 do
                place(parts[(j-1)*5+i],x[i],y[j],x[i+1]-x[i],y[j+1]-y[j])
            end
        end
    end
end
return function(parent,send)
	local root = box(parent,"HeroDraft",night)
	root.Size = UDim2.fromScale(1,1)
	local gradient = Instance.new("UIGradient",root)
	root.BackgroundColor3 = Color3.new(1,1,1)
	gradient.Color = ColorSequence.new(rgb(20,39,63),night)
	gradient.Rotation = 80
	root.Active=true
    local frame=box(root,"WingedBorder",night)
    frame.BackgroundTransparency=1
    local border
    local title = label(root,"Hero Duel",gold,25)
	title.Font=Enum.Font.GothamBlack
    title.TextStrokeTransparency=.3
    local timer = label(root,"",lit,21,center)
	local balance = label(root,"",gold,18,right)
	local squad = box(root,"Squad",panel,edge)
	local heading = label(squad,"",gold,15)
	local cards = {}
	local page,slot,state = 1,1,nil
    local pinned=false
    local function goldTrim(b)
        local inset=box(b,"GoldInset",night)
        inset.BackgroundTransparency=1
        inset.Position=UDim2.fromOffset(4,4)
        inset.Size=UDim2.new(1,-8,1,-8)
        Instance.new("UICorner",inset).CornerRadius=UDim.new(0,4)
        local stroke=Instance.new("UIStroke",inset)
        stroke.Color=gold
        stroke.Transparency=.32
        return inset
    end
	local refresh
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = gold
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = root
	local offsets,filters = {},{1,1,1,1}
	local function scrollKey() return page*10+filters[page] end
	local sheets,artSide={},nil
    local function release()
        for _,sheet in sheets do
            if sheet.texture then sheet.texture:Destroy() end
        end
        table.clear(sheets)
        artSide=nil
        for _,c in ipairs(cards) do
            if c.face then c.face:Destroy() c.face=nil end
            c.code=nil
        end
    end
    local function drawHero(host,code,ax,ay,d)
        local tier=Tiers.byCode[code]
        local list=Tiers.groups[state.side][tier]
        local index=table.find(list,code)
        local sheet=sheets[tier]
        if not sheet then
            local texture,image,unit=Gallery.art(list,Faces,state.side,tier)
            sheet={texture=texture,image=image,unit=unit}
            sheets[tier]=sheet
        end
        if sheet.image then
            local unit=sheet.unit
            local portrait=place(Instance.new("ImageLabel"),ax,ay,d,d)
            portrait.BackgroundTransparency=1
            portrait.ImageRectSize=Vector2.new(unit,unit)
            portrait.ImageRectOffset=Vector2.new((index-1)%5*unit,math.floor((index-1)/5)*unit)
            portrait.ImageContent=sheet.image
            portrait.Parent=host
        else
            Icons.draw(host,"hero",code,ax,ay,d,d)
        end
    end
    root.Destroying:Connect(release)
	local function switch(to,filter)
		offsets[scrollKey()] = scroll.CanvasPosition.Y
		page = to
		if filter then filters[page]=filter end
		refresh(true)
	end
	local function focusSlot(i)
        slot,pinned=i,true
        refresh(false)
    end
    local remove=box(squad,"RemoveHero",rgb(85,26,51),rgb(218,128,145),function()
        local team=state.teams[state.side]
        local current=team.heroes[slot]
        if current and not team.ready then
            pinned=false
            send("pick",current.code)
        end
    end)
    local removeLabel=label(remove,"Remove",ink,14,center)
    removeLabel.Size=UDim2.fromScale(1,1)
    for i=1,3 do
        local b=box(squad,"Hero"..i,slate,edge,function()
            if state.teams[state.side].heroes[i] then
                focusSlot(i)
            else
                pinned=false
                switch(1)
            end
        end)
        local art=box(b,"Portrait",night,edge)
        local badge=box(b,"Number",panel,gold)
        local number=label(badge,tostring(i),gold,15,center)
        number.Size=UDim2.fromScale(1,1)
        cards[i]={b=b,art=art,badge=badge,number=number,trim=goldTrim(b),
            name=label(b,"",ink,20),stats=label(b,"",rgb(207,223,255),16)}
    end
    local buttons = {}
	for i,text in ipairs(tabs) do
		local b = box(root,text,slate,edge,function() switch(i) end)
		local l = label(b,text,ink,16,center)
		l.Size = UDim2.new(1,-6,1,-4)
		l.Position = UDim2.fromOffset(3,2)
		buttons[i] = b
	end
	local sub = {}
	for i=1,4 do
		local b = box(root,"Filter"..i,panel,edge,function() switch(page,i) end)
		local l = label(b,"",ink,15,center)
		l.Size = UDim2.new(1,-6,1,-4)
		l.Position = UDim2.fromOffset(3,2)
		sub[i]={button=b,caption=l}
	end
	local target = label(root,"",lit,15)
	local notice = label(root,"",ink,15)
	local enemy = label(root,"",dim,13)
	local ready = box(root,"Ready",gold,gold,function()
		local team = state.teams[state.side]
		if state.editor then send("leave") elseif not team.ready and #team.heroes == 3 then send("ready") end
	end)
	local readyText = label(ready,"Ready",night,17,center)
    local factionButton=box(root,"ChangeFaction",panel,edge,function() send("changeFaction") end)
    local factionLabel=label(factionButton,"",gold,14,center)
    factionLabel.Size=UDim2.fromScale(1,1)
	readyText.Size = UDim2.fromScale(1,1)
	local lastKey
	refresh = function(restore)
		if not state then return end
		local team = state.teams[state.side]
		local heroes = team.heroes
		if artSide~=state.side or slot>#heroes then pinned=false end
        slot = math.clamp(slot,1,math.max(1,#heroes))
        local replacing=#heroes==3 or pinned
        local destination=replacing and slot or #heroes+1
		local hero = heroes[slot]
		local size = root.AbsoluteSize
		local w,h = math.floor(size.X),math.floor(size.Y)
		if w < 1 or h < 1 then return end
		local compact = h < 490
		local stacked = w < 620 and h >= 490
		local pad = compact and 7 or math.clamp(math.floor(w*.018),10,26)
		local outer=math.min(w,1380)
        local k=math.min(outer/960,h/940,1.12)
        local margin=math.ceil(55*k)
        local width=outer-2*margin
        local x=math.floor((w-width)/2)
        place(frame,x-margin,0,outer,h)
        if border==nil then border=wingedBorder(frame) or false end
        if border then border(outer,h,k) end
        local y=math.ceil(100*k)+3
        local bar=compact and 33 or 45
        local top=y+bar+pad
        local bottom=h-margin-(compact and 44 or 56)
        local inset=math.ceil(30*k)
        local header=width-2*inset
        place(title,x+inset,y,header*.34,bar)
        place(timer,x+header*.35+inset,y,header*.30,bar)
        factionButton.Visible=state.editor==true
        timer.Visible=not state.editor
        place(factionButton,x+inset+header*.35,y,header*.30,bar)
        factionLabel.Text=state.side==1 and "Switch to Dark" or "Switch to Light"
        title.Text=state.editor and "Duel presets" or "Hero Duel"
		place(balance,x+inset+header*.66,y,header*.34,bar)
		local sw = stacked and width or math.floor(width*.34)
		local sh = stacked and math.clamp(math.floor(h*.22),116,202) or bottom-top
		place(squad,x,top,sw,sh)
		local head = compact and 33 or 42
		local rw=math.min(108,math.floor(sw*.42))
        remove.Visible=hero~=nil and not team.ready and page==1 and replacing
        removeLabel.Text="Remove "..slot
        place(remove,sw-rw-8,4,rw,head-9)
        place(heading,10,2,sw-20-(remove.Visible and rw or 0),head-4)
		heading.Text = team.name.."   /   "..#heroes.." OF 3"
		if artSide~=state.side then
            release()
            artSide=state.side
        end
        local selected = {}
		for i,c in ipairs(cards) do
			local cw = stacked and math.floor((sw-32)/3) or sw-16
			local ch = stacked and sh-head-8 or math.floor((sh-head-24)/3)
			place(c.b,8+(stacked and (i-1)*(cw+8) or 0),head+(stacked and 0 or (i-1)*(ch+8)),cw,ch)
			local u = heroes[i]
			local on=i==(page==1 and destination or slot)
            c.trim.Visible=on
            c.b.BackgroundColor3=on and rgb(76,43,145) or u and slate or panel
            c.b.UIStroke.Color=on and gold or edge
            c.b.UIStroke.Thickness=on and 2.5 or 1
            c.badge.BackgroundColor3=on and gold or panel
            c.number.TextColor3=on and night or ink
            c.name.TextColor3=on and gold or ink
            local a=math.max(1,stacked and math.min(ch-46,cw-16) or math.min(ch-16,math.floor(cw*.38)))
            c.art.Visible=u~=nil
            place(c.art,stacked and (cw-a)/2 or 8,stacked and 7 or (ch-a)/2,a,a)
            local n=math.clamp(math.floor(ch*.28),17,26)
            place(c.badge,6,6,n,n)
            local tx=stacked and 6 or a+16
            local tw=cw-tx-7
            place(c.name,tx,stacked and ch-38 or ch*.16,tw,stacked and 17 or ch*.35)
            place(c.stats,tx,stacked and ch-21 or ch*.52,tw,stacked and 14 or ch*.29)
            c.name.TextXAlignment=stacked and center or Enum.TextXAlignment.Left
            c.stats.TextXAlignment=c.name.TextXAlignment
            c.name.Text=u and u.name or (on and "Pick hero" or "Open slot")
            c.stats.Text=u and (u.maxHp.." HP   "..u.maxMp.." MP") or ""
            if u then selected[u.code]=i end
			local code = u and u.code
			if code~=c.code or c.diameter~=a then
                if c.face then c.face:Destroy() c.face=nil end
                c.code,c.diameter=code,a
                if code then
                    c.face=place(box(c.art,"HeroArt",night),0,0,a,a)
                    c.face.BackgroundTransparency=1
                    drawHero(c.face,code,0,0,a)
                end
            end
        end
        local px = stacked and x or x+sw+pad
		local py = stacked and top+sh+pad or top
		local pw = x+width-px
		local bh = compact and 32 or 40
		local bw = (pw-24)/4
		for i,b in ipairs(buttons) do
			place(b,px+(i-1)*(bw+8),py,bw,bh)
			b.BackgroundColor3 = i==page and teal or panel
			b.UIStroke.Color = i==page and gold or edge
            b.UIStroke.Thickness=i==page and 2 or 1
            b:FindFirstChildOfClass("TextLabel").TextColor3=i==page and gold or ink
		end
		local labels = page==1 and tiers or page==2 and categories or {}
		local sy = py+bh+6
		local fw = (pw+6)/math.max(1,#labels)-6
		for i,v in ipairs(sub) do
			v.button.Visible = labels[i]~=nil
			if labels[i] then
				local on = filters[page]==i
				place(v.button,px+(i-1)*(fw+6),sy,fw,bh-3)
				v.caption.Text = labels[i]
				v.caption.TextColor3 = on and gold or ink
				v.button.BackgroundColor3 = on and teal or panel
				v.button.UIStroke.Color = on and gold or edge
                v.button.UIStroke.Enabled=on
                v.button.BackgroundTransparency=on and .12 or .62
			end
		end
		if #labels>0 then sy+=bh+2 end
		place(target,px,sy,pw,compact and 19 or 26)
		target.Text = page==1 and (replacing and ("Replacing slot "..slot.."   •   "..hero.name) or ("Choose a hero for slot "..destination))
			or (hero and ((page==2 and "Buying for " or "Equipping ")..hero.name.."   •   "..countItems(hero.items).."/6 slots") or "Pick a hero first")
		sy+=compact and 22 or 29
		place(scroll,px,sy,pw,bottom-sy)
		local rw = math.min(width*.34,200)
		place(ready,x+width-rw-inset,bottom+6,rw,h-bottom-margin-6)
		local ok = #heroes==3 and not team.ready
		ready.BackgroundColor3 = state.editor and teal or ok and gold or slate
		readyText.TextColor3 = ok and not state.editor and night or ink
		readyText.Text = state.editor and "Close" or team.ready and "Ready ✓" or (ok and "Ready" or "Pick 3 heroes")
		place(notice,x+inset,bottom+4,width-rw-2*inset-9,(h-bottom-margin)*.52)
		place(enemy,x+inset,bottom+(h-bottom-margin)*.55,width-rw-2*inset-9,(h-bottom-margin)*.43)
		local key = {w,h,scrollKey(),slot,destination,table.concat(team.bag or {},"|"),team.gold,tostring(team.ready),state.side}
		for _,u in ipairs(heroes) do
			table.insert(key,u.code)
			table.insert(key,table.concat(u.items,"|"))
		end
		for _,v in ipairs(state.options) do table.insert(key,v.code..tostring(v.locked)) end
		for _,v in ipairs(state.shop) do table.insert(key,v.code..v.cost..v.vendor) end
		if page==4 then
            table.insert(key,tostring(state.slotSale))
            for _,v in ipairs(state.presets or {}) do table.insert(key,v.side..v.label) end
            target.Text="Load a matching faction. Replace overwrites the saved squad."
        end
        local signature = table.concat(key,"/")
		if lastKey==signature and not restore then return end
		lastKey = signature
		local offset = restore and (offsets[scrollKey()] or 0) or scroll.CanvasPosition.Y
		scroll:ClearAllChildren()
		local y,col = 2,0
		local cols = math.max(1,math.floor((pw-6)/246))
		local cell = math.floor((pw-10-(cols-1)*8)/cols)
		local row = compact and 40 or 49
		local function newline()
			if col>0 then col=0 y+=row+8 end
		end
		local function section(text)
			newline()
			place(label(scroll,text,gold,15),3,y,pw-14,24)
			y+=28
		end
		local function entry(name,chosen,fn)
			local b = box(scroll,name,chosen and teal or slate,chosen and lit or edge,fn)
			place(b,2+col*(cell+8),y,cell,row)
			col+=1
			if col==cols then newline() end
			return b
		end
		local function action(b,text,x,w,enabled,fn)
			local active = enabled and not team.ready
			local button = box(b,text,panel,active and gold or edge,function()
				if active then fn() end
			end)
			button.AutoButtonColor=active
			place(button,x,5,w,row-10)
			place(label(button,text,active and gold or dim,14,center),2,1,w-4,row-12)
		end
		if page==4 then
            cols,cell,row=1,pw-10,compact and 54 or 64
            section("One free preset  •  Save three heroes, tomes, gear and backpack")
            for index,build in ipairs(state.presets or {}) do
                local b=entry("Preset"..index,false)
                local bw=math.min(82,cell*.23)
                local tw=cell-2*bw-22
                local faction=build.side==1 and "Light" or "Dark"
                place(label(b,"#"..index.."  "..(build.side==0 and "Empty" or faction),gold,16),7,2,tw,row*.44)
                place(label(b,build.label,ink,14),7,row*.45,tw,row*.49)
                action(b,"Load",cell-2*bw-10,bw,build.side==state.side,function() send("loadPreset",index) end)
                action(b,build.side==0 and "Save" or "Replace",cell-bw-5,bw,#heroes==3,function() send("savePreset",index) end)
            end
            local extra=entry("ExtraSlot",false)
            action(extra,state.slotSale and "Add preset  •  500 Robux" or "Extra preset  •  500 Robux  •  Unavailable",5,cell-10,state.slotSale,function() send("extraSlot") end)
        elseif page==1 then
			local tier = tiers[filters[1]]
			local list = Tiers.groups[state.side][tier]
			cols=math.clamp(math.floor((pw-5)/128),2,5)
			cell=math.floor((pw-10-(cols-1)*8)/cols)
			row=math.clamp(math.floor((bottom-sy-4)/math.ceil(#list/cols))-8,compact and 110 or 139,215)
			local options={}
			for _,v in ipairs(state.options) do options[v.code]=v end
			for index,code in ipairs(list) do
				local v=options[code]
				if not v then continue end
				local pick=selected[code]
				local canPick=not team.ready and not v.locked
                local b=entry(code,pick,function()
                    if pick then
                        focusSlot(pick)
                    elseif canPick then
                        if replacing then send("replace",slot,code)
                        else send("pick",code) end
                    end
                end)
                b.AutoButtonColor=canPick or pick~=nil
                b.UICorner.CornerRadius=UDim.new(0,9)
                b.UIStroke.Color=pick and gold or edge
                b.UIStroke.Thickness=pick and 2 or 1
                local art=place(box(b,"Portrait",panel,edge),4,4,cell-8,row-56)
				U.shade(art,tier=="Legendary" and rgb(90,57,42) or rgb(28,57,93),rgb(3,10,26))
				local d=math.min(cell-10,row-58)
				local ax,ay=(cell-8-d)/2,(row-56-d)/2
				drawHero(art,code,ax,ay,d)
                place(label(b,v.name,ink,17,center),3,row-51,cell-6,22)
				local status=pick and ("Slot "..pick) or v.locked and "Locked"
                    or team.ready and "Ready" or replacing and ("Replace "..slot) or "Select hero"
                place(label(b,status,pick and gold or canPick and lit or dim,14,center),3,row-29,cell-6,23)
            end
        elseif page==2 then
			cols=math.max(1,math.floor((pw-4)/315))
			cell=math.floor((pw-10-(cols-1)*8)/cols)
			row=compact and 72 or 86
			local vendor
			for _,v in ipairs(state.shop) do
				local group=category[v.code]
				if filters[2]~=4 and group~=filters[2] then continue end
				if vendor~=v.vendor then
					vendor=v.vendor
					section(storefront[v.code] or vendor)
				end
				local b=entry(v.code,false)
				local d=math.min(row-14,math.floor(cell*.2))
				local art=place(box(b,"Art",panel,edge),6,(row-d)/2,d,d)
				if not Art.item(art,v.code) then Icons.draw(art,"item",v.code,0,0,d,d) end
				local tx=d+13
				local tw=cell-tx-81
				place(label(b,v.name,ink,16),tx,4,tw,22)
				local desc=place(label(b,C.items[v.code].desc or "",dim,14),tx,26,tw,row-30)
				desc.TextWrapped=true
				desc.Font=Enum.Font.GothamMedium
				local room=hero and (Rules.tomes[v.code] or countItems(hero.items)<6)
				action(b,if v.code=="tgxp" then "Max level" else v.cost.." G",cell-74,68,room and v.code~="tgxp" and team.gold>=v.cost,function() send("buy",slot,v.code) end)
			end
		else
			cols=math.max(1,math.floor((pw-4)/316))
			cell=math.floor((pw-10-(cols-1)*8)/cols)
			row=52
			local bag=team.bag or {}
			section("Shared backpack  •  "..#bag.." items")
			for index,item in ipairs(bag) do
				local b=entry("Bag"..index,false)
				place(label(b,item,ink,16),9,4,cell-96,row-8)
				action(b,"Equip",cell-80,74,hero and countItems(hero.items)<6,function() send("equip",slot,index) end)
			end
			if hero then
				section(hero.name.."  •  Equipped")
				for index,item in ipairs(hero.items) do
					local b=entry("Slot"..index,false)
					local occupied=item~=""
					place(label(b,index.."   "..(occupied and item or "Empty"),occupied and ink or dim,16),9,4,cell-(occupied and 137 or 18),row-8)
					if occupied then
						action(b,"Stash",cell-120,58,true,function() send("stash",slot,index) end)
						action(b,"Sell",cell-56,50,true,function() send("sell",slot,index) end)
					end
				end
				section("Skills")
				for _,ability in ipairs(hero.skills) do
					place(label(entry("Skill",false),ability.name,ink,16),9,4,cell-18,row-8)
				end
			end
		end
		newline()
		scroll.CanvasSize = UDim2.fromOffset(0,y)
		scroll.CanvasPosition = Vector2.new(0,math.clamp(offset,0,math.max(0,y-scroll.AbsoluteWindowSize.Y)))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() refresh(false) end)
	return function(snapshot)
		state = snapshot
		root.BackgroundTransparency=state.editor and .72 or 0
        root.Visible = state.phase=="draft"
		if not root.Visible then
			release()
			lastKey=nil
			scroll:ClearAllChildren()
			return
		end
		local team,other = state.teams[state.side],state.teams[3-state.side]
		local seconds = math.max(0,math.ceil(state.time))
		timer.TextColor3 = seconds<=10 and U.rose or lit
		timer.Text = string.format("%d:%02d",math.floor(seconds/60),seconds%60)
		balance.Text = team.gold.." GOLD"
		notice.Text = state.message~="" and state.message or "Your three heroes share one gold supply."
		enemy.Text = state.editor and "Switching factions clears unsaved changes." or other.name..(other.ready and "   •   Ready" or "   •   Choosing heroes")
		refresh(false)
	end
end

