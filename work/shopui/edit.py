from pathlib import Path
p=Path('work/DuelDraft.luau')
s=p.read_text(encoding='utf8')
s=s.replace('local rgb =', '''local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Catalog)
local Rules = require(Shared.ShopRules)
local Tiers = require(Shared.HeroTiers)
local Gallery = require(script.Parent.HeroGallery)
local Faces = require(script.Parent.PortraitData)
local U = require(script.Parent.FrostUI)
local Art = require(script.Parent.ShopIllustration)
local Icons = require(script.Parent.Icons)
local rgb =''')
s=s.replace('rgb(14,28,48), rgb(26,47,72)','rgb(9,18,30), rgb(26,46,67)').replace('rgb(51,76,102), rgb(100,228,242), rgb(19,73,92)','rgb(63,103,153), rgb(109,231,255), U.card').replace('rgb(244,198,112)','rgb(255,211,118)')
s=s.replace('local tabs = {"Heroes","Shop","Inventory"}','''local tabs = {"Hero Shop","Item Shop","Backpack"}
local tiers = {"Free","Pass","Legendary"}
local categories = {"Tomes","Gear","Spells","All"}
local category = {}
for vendor,group in {ngme=1,nC12=2,n006=2,n00C=3,n00B=3} do
	for _,code in C.units[vendor].shop do category[code]=group end
end''')
s=s.replace('local title = label(root,"HERO DUEL",gold,27)\n	title.Font = Enum.Font.Garamond','''local banner = box(root,"Header",slate,gold)
	U.shade(banner,rgb(117,58,48),slate)
	U.gem(banner,17,20,14,U.frost)
	local title = label(root,"Hero Duel",gold,25)''')
s=s.replace('local offsets = {}','''local offsets,filters = {},{1,1,1}
	local function scrollKey() return page*10+filters[page] end
	local atlas,image,unit,atlasKey
	local function release()
		if atlas then atlas:Destroy() end
		atlas,image,atlasKey=nil,nil,nil
	end
	root.Destroying:Connect(release)''').replace('local function switch(to)','local function switch(to,filter)').replace('offsets[page]', 'offsets[scrollKey()]').replace('page = to','page = to\n		if filter then filters[page]=filter end')
s=s.replace('local target =', '''local sub = {}
	for i=1,4 do
		local b = box(root,"Filter"..i,panel,edge,function() switch(page,i) end)
		local l = label(b,"",ink,15,center)
		l.Size = UDim2.new(1,-6,1,-4)
		l.Position = UDim2.fromOffset(3,2)
		sub[i]={button=b,caption=l}
	end
	local target =''')
s=s.replace('place(title,x,5,header*.43,top-12)','place(banner,x,3,width,top-10)\n		place(title,x+31,5,header*.43-31,top-12)').replace('local compact = h < 490','local compact = h < 490').replace('local stacked = w < 620 and h >= 490','local stacked = w < 620 and h >= 490')
i=s.index('		place(target,');j=s.index('		place(scroll,',i)
s=s[:i]+'''		local labels = page==1 and tiers or page==2 and categories or {}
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
'''+s[j:]
s=s.replace('local key = {w,h,page,slot,','local key = {w,h,scrollKey(),slot,table.concat(team.bag or {},"|"),')
i=s.index('		local function tile(');j=s.index('		newline()\n		scroll.CanvasSize',i)
s=s[:i]+'''		local function entry(name,chosen,fn)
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
					section(vendor)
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
'''+s[j:]
s=s.replace('if not root.Visible then return end','if not root.Visible then\n			release()\n			lastKey=nil\n			scroll:ClearAllChildren()\n			return\n		end').replace('timer.Text = string.format','timer.TextColor3 = seconds<=10 and U.rose or lit\n		timer.Text = string.format')
p.write_text(s,encoding='utf8')
