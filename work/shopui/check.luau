
local function vec(x,y) return {X=x,Y=y} end
local Vector2={new=vec}
local UDim2={fromScale=vec,new=vec,fromOffset=vec}
local UDim={new=vec}
local Color3={fromRGB=vec,new=vec}
local ColorSequence={new=vec}
local Enum=setmetatable({},{__index=function() return {} end})
local nodes={}
local function event() return {Connect=function(self,f) self.f=f end} end
local Instance={new=function(t,p)
 local b={Activated=event(),Destroying=event(),AbsoluteSize=vec(1366,768),AbsoluteWindowSize=vec(680,410),CanvasPosition=vec(0,0),GetPropertyChangedSignal=event,ClearAllChildren=function()end,FindFirstChild=function()end}
 if p then p[t]=b end
 table.insert(nodes,b)
 return b
end}
local U={storefronts={},gem=function()end,shade=function()end}
local Pieces={preview=function()end}
local Gallery={art=function()return nil,true,80 end}
local Icons={draw=function()end}
local Art={item=function()return true end}
local Faces={}
local Rules={tomes={tdex=true}}
local C={units={},items={tdex={desc="Gain agility"}}}
for _,id in {"ngme","nC12","n006","n00C","n00B"} do C.units[id]={shop={}} end
C.units.ngme.shop={"tdex"}
local Tiers={groups={{Free={"A","B","C"},Pass={"D"},Legendary={"E"}}}}
local function load()
local rgb = Color3.fromRGB
local night, panel, slate = rgb(7,14,29), rgb(9,18,30), rgb(26,46,67)
local edge, lit, teal = rgb(63,103,153), rgb(109,231,255), U.card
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
local tabs = {"Hero Shop","Item Shop","Backpack"}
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
return function(parent,send)
	local root = box(parent,"HeroDraft",night)
	root.Size = UDim2.fromScale(1,1)
	local gradient = Instance.new("UIGradient",root)
	root.BackgroundColor3 = Color3.new(1,1,1)
	gradient.Color = ColorSequence.new(rgb(20,39,63),night)
	gradient.Rotation = 80
	local banner = box(root,"Header",slate,gold)
	U.shade(banner,rgb(117,58,48),slate)
	U.gem(banner,17,20,14,U.frost)
	local title = label(root,"Hero Duel",gold,25)
	local timer = label(root,"",lit,21,center)
	local balance = label(root,"",gold,18,right)
	local squad = box(root,"Squad",panel,edge)
	local heading = label(squad,"",gold,15)
	local cards = {}
	local page,slot,state = 1,1,nil
	local refresh
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = gold
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = root
	local offsets,filters = {},{1,1,1}
	local function scrollKey() return page*10+filters[page] end
	local atlas,image,unit,atlasKey
	local function release()
		if atlas then atlas:Destroy() end
		atlas,image,atlasKey=nil,nil,nil
	end
	root.Destroying:Connect(release)
	local function switch(to,filter)
		offsets[scrollKey()] = scroll.CanvasPosition.Y
		page = to
		if filter then filters[page]=filter end
		refresh(true)
	end
	for i=1,3 do
		local b = box(squad,"Hero"..i,slate,edge,function()
			if state.teams[state.side].heroes[i] then
				slot = i
				refresh(false)
			else
				switch(1)
			end
		end)
		cards[i] = {
			b=b, art=box(b,"Portrait",night,edge),
			number=label(b,tostring(i),gold,14,center),
			name=label(b,"",ink,18), stats=label(b,"",dim,13),
		}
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
		if not team.ready and #team.heroes == 3 then send("ready") end
	end)
	local readyText = label(ready,"Ready",night,17,center)
	readyText.Size = UDim2.fromScale(1,1)
	local lastKey
	refresh = function(restore)
		if not state then return end
		local team = state.teams[state.side]
		local heroes = team.heroes
		slot = math.clamp(slot,1,math.max(1,#heroes))
		local hero = heroes[slot]
		local size = root.AbsoluteSize
		local w,h = math.floor(size.X),math.floor(size.Y)
		if w < 1 or h < 1 then return end
		local compact = h < 490
		local stacked = w < 620 and h >= 490
		local pad = compact and 7 or math.clamp(math.floor(w*.018),10,26)
		local width = math.min(w-2*pad,1230)
		local x = math.floor((w-width)/2)
		local top = compact and 49 or 65
		local bottom = h-pad-(compact and 44 or 56)
		local header = math.min(width,w-x-108)
		place(banner,x,3,width,top-10)
		place(title,x+31,5,header*.43-31,top-12)
		place(timer,x+header*.43,5,header*.23,top-12)
		place(balance,x+header*.66,5,header*.34,top-12)
		local sw = stacked and width or math.floor(width*.34)
		local sh = stacked and math.clamp(math.floor(h*.22),116,202) or bottom-top
		place(squad,x,top,sw,sh)
		local head = compact and 25 or 34
		place(heading,10,2,sw-20,head-4)
		heading.Text = team.name.."   /   "..#heroes.." OF 3"
		local selected = {}
		for i,c in ipairs(cards) do
			local cw = stacked and math.floor((sw-32)/3) or sw-16
			local ch = stacked and sh-head-8 or math.floor((sh-head-24)/3)
			place(c.b,8+(stacked and (i-1)*(cw+8) or 0),head+(stacked and 0 or (i-1)*(ch+8)),cw,ch)
			local u = heroes[i]
			local on = u and i==slot
			c.b.BackgroundColor3 = on and teal or slate
			c.b.UIStroke.Color = on and lit or edge
			local a = stacked and math.min(ch-38,cw-10) or math.min(ch-8,math.floor(cw*.36))
			place(c.art,stacked and (cw-a)/2 or 5,stacked and 4 or (ch-a)/2,a,a)
			place(c.number,3,2,16,16)
			local tx = stacked and 4 or a+10
			local tw = cw-tx-4
			place(c.name,tx,stacked and ch-34 or ch*.17,tw,stacked and 17 or ch*.32)
			place(c.stats,tx,stacked and ch-17 or ch*.52,tw,stacked and 14 or ch*.28)
			c.name.TextXAlignment = stacked and center or Enum.TextXAlignment.Left
			c.stats.TextXAlignment = c.name.TextXAlignment
			c.name.Text = u and u.name or "Pick hero"
			c.stats.Text = u and (stacked and (countItems(u.items).." items") or (u.maxHp.." HP   "..u.maxMp.." MP")) or "Open slot"
			if u then selected[u.code]=i end
			local code = u and u.code
			if code ~= c.code or c.side ~= state.side then
				c.code,c.side = code,state.side
				local old = c.art:FindFirstChild("ModelPreview")
				if old then old:Destroy() end
				if u then Pieces.preview(c.art,code,state.side,false) end
			end
		end
		local px = stacked and x or x+sw+pad
		local py = stacked and top+sh+pad or top
		local pw = x+width-px
		local bh = compact and 32 or 40
		local bw = (pw-16)/3
		for i,b in ipairs(buttons) do
			place(b,px+(i-1)*(bw+8),py,bw,bh)
			b.BackgroundColor3 = i==page and teal or panel
			b.UIStroke.Color = i==page and lit or edge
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
			end
		end
		if #labels>0 then sy+=bh+2 end
		place(target,px,sy,pw,compact and 19 or 26)
		target.Text = page==1 and "Choose 3 in battle order. Tap again to remove."
			or (hero and ((page==2 and "Buying for " or "Equipping ")..hero.name.."   •   "..countItems(hero.items).."/6 slots") or "Pick a hero first")
		sy+=compact and 22 or 29
		place(scroll,px,sy,pw,bottom-sy)
		local rw = math.min(width*.34,200)
		place(ready,x+width-rw,bottom+6,rw,h-bottom-pad-6)
		local ok = #heroes==3 and not team.ready
		ready.BackgroundColor3 = ok and gold or slate
		readyText.TextColor3 = ok and night or ink
		readyText.Text = team.ready and "Ready ✓" or (ok and "Ready" or "Pick 3 heroes")
		place(notice,x,bottom+4,width-rw-9,(h-bottom-pad)*.52)
		place(enemy,x,bottom+(h-bottom-pad)*.55,width-rw-9,(h-bottom-pad)*.43)
		local key = {w,h,scrollKey(),slot,table.concat(team.bag or {},"|"),team.gold,tostring(team.ready),state.side}
		for _,u in ipairs(heroes) do
			table.insert(key,u.code)
			table.insert(key,table.concat(u.items,"|"))
		end
		for _,v in ipairs(state.options) do table.insert(key,v.code..tostring(v.locked)) end
		for _,v in ipairs(state.shop) do table.insert(key,v.code..v.cost..v.vendor) end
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
		if page==1 then
			local tier = tiers[filters[1]]
			local list = Tiers.groups[state.side][tier]
			local nextKey = state.side..tier
			if nextKey~=atlasKey then
				release()
				atlas,image,unit=Gallery.art(list,Faces,state.side,tier)
				atlasKey=nextKey
			end
			cols=math.clamp(math.floor((pw-5)/128),2,5)
			cell=math.floor((pw-10-(cols-1)*8)/cols)
			row=math.clamp(math.floor((bottom-sy-4)/math.ceil(#list/cols))-8,compact and 110 or 139,215)
			local options={}
			for _,v in ipairs(state.options) do options[v.code]=v end
			for index,code in ipairs(list) do
				local v=options[code]
				if not v then continue end
				local pick=selected[code]
				local canPick=not team.ready and not v.locked and (pick or #heroes<3)
				local b=entry(code,pick,function() if canPick then send("pick",code) end end)
				b.AutoButtonColor=not not canPick
				b.UICorner.CornerRadius=UDim.new(0,13)
				local art=place(box(b,"Portrait",panel,edge),4,4,cell-8,row-56)
				U.shade(art,tier=="Legendary" and rgb(90,57,42) or rgb(28,57,93),rgb(3,10,26))
				local d=math.min(cell-10,row-58)
				local ax,ay=(cell-8-d)/2,(row-56-d)/2
				if image then
					local portrait=place(Instance.new("ImageLabel"),ax,ay,d,d)
					portrait.BackgroundTransparency=1
					portrait.ImageRectSize=Vector2.new(unit,unit)
					portrait.ImageRectOffset=Vector2.new((index-1)%5*unit,math.floor((index-1)/5)*unit)
					portrait.ImageContent=image
					portrait.Parent=art
				else
					Icons.draw(art,"hero",code,ax,ay,d,d)
				end
				place(label(b,v.name,ink,17,center),3,row-51,cell-6,22)
				local strip=place(box(b,"State",panel,edge),5,row-27,cell-10,22)
				local status=v.locked and "Locked" or pick and ("✓  "..pick.."  •  Remove") or #heroes==3 and "Squad full" or "Select hero"
				place(label(strip,status,pick and lit or canPick and gold or dim,14,center),2,0,cell-14,22)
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
				action(b,v.cost.." G",cell-74,68,room and team.gold>=v.cost,function() send("buy",slot,v.code) end)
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
		enemy.Text = other.name..(other.ready and "   •   Ready" or "   •   Choosing heroes")
		refresh(false)
	end
end

end
local result
local function click(name)
 for i=#nodes,1,-1 do local b=nodes[i] if b.Name==name and b.Activated.f then b.Activated.f() return end end
 error(name)
end
local team={name="Test",heroes={},gold=400,bag={"Shield"}}
local hero={code="A",name="Hero",items={"Boots","","","","",""},skills={},maxHp=100,maxMp=100}
local snapshot={teams={team,{name="Enemy"}},side=1,phase="draft",time=60,message="",options={},shop={{code="tdex",name="Book",vendor="Books",cost=100}}}
for _,id in {"A","B","C","D","E"} do table.insert(snapshot.options,{code=id,name=id,locked=id=="D"}) end
local refresh=load()({},function(...)result=table.concat({...},"/") end)
refresh(snapshot)
click("A") assert(result=="pick/A")
team.heroes={hero}
refresh(snapshot)
click("Filter2") click("D") assert(result=="pick/A")
click("Filter3") click("E") assert(result=="pick/E")
click("Item Shop") click("100 G") assert(result=="buy/1/tdex")
click("Backpack") click("Stash") assert(result=="stash/1/1")
click("Equip") assert(result=="equip/1/1")
click("Sell") assert(result=="sell/1/1")
for _,size in {vec(390,844),vec(720,320),vec(1024,768)} do
 nodes[1].AbsoluteSize=size
 click("Hero Shop") click("Filter1") click("Item Shop") click("Backpack")
end
print("Draft interactions and three resize paths passed")
