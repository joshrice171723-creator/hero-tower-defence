-- Frostbound
-- The HUD only submits intent. Every combat value and lobby choice comes back from the server.
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local textService = game:GetService("TextService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("Catalog"))
local spells = require(shared:WaitForChild("SpellBook"))
local U = require(script.Parent:WaitForChild("FrostUI"))
local Icons=require(script.Parent:WaitForChild("Icons"))
local Art=require(script.Parent:WaitForChild("ShopIllustration"))
local Crown=require(script.Parent:WaitForChild("Crown"))
local Hud = {}
local UnitPanel=require(script.Parent:WaitForChild("UnitPanel"))
local SkillIntent=require(script.Parent:WaitForChild("SkillIntent"))
local rules=require(shared:WaitForChild("ShopRules"))
local function isPassiveItem(id)
	return rules.equipment[id] or id=="ankh" or id=="I00Z"
end
local rect, panel, label, button, scroll = U.rect,U.panel,U.textAt,U.button,U.scroll
local px = UDim2.fromOffset
local floor, max, min, clamp = math.floor, math.max, math.min, math.clamp
local keySlots = {"1","2","3","4","5","6"}
local teamNames = {"SUN","MOON"}
local routeNames = {"Inside","Middle","Outside"}
local attr = {str="Strength", agi="Agility", int="Intelligence"}
local modes = {"Regular","Random","Enemy"}
local send, focus, aim, cameraAction, hudTap
local viewport, stage, layer, W, H, narrow
local guiService=game:GetService("GuiService")
local hudScale=1
local S, view, modal, modalKey, page, shopUid, circleCode
local armed, slot, hover, toast, tip, toastEnd, detail
local inspectSeq=0
local ui:any = {}
local repickSeconds = 150
local refresh, show, resize
local defaultList = {}
local introSeen,briefed=false,false
-- Occupy the existing hint area only until the first match, preview or dismissal.
local function firstMatch(hint,width,height)
    local tip=panel(hint,"FirstMatch",0,0,width,height,U.ink,U.edge)
    tip.ZIndex=5
    local touch=input.TouchEnabled
    local lines={S.hub and "Press Play, then pick a hero." or "Choose a hero, then a mode.",
        touch and "Tap ground to move or an enemy to attack." or "Move with WASD. Click an enemy to attack.",
        touch and "Tap + to learn. Tap a skill to use it." or "Click + to learn. Press 1–6 to use skills.",
        "Take a portal. Destroy the enemy Heart."}
    for i,text in ipairs(lines) do
        label(tip,text,8,(i-1)*height/4,width-85,height/4,16,i==4 and U.sun or U.text,U.bold,"left")
    end
    button(tip,"Got it",width-72,(height-44)/2,65,44,function()
        briefed=true
        ui.guideOpen=false
        tip.Visible=false
    end,U.card,U.frost,15)
    return tip
end

local function at(t,i)
	return t and (t[i] or t[tostring(i)])
end
local function asTime(sec)
	sec = max(0,math.ceil(sec or 0))
	return string.format("%d:%02d",floor(sec/60),sec%60)
end
local function mySeat()
	for _,p in ipairs(S.players or defaultList) do
		if p.id == player.UserId then return p end
	end
	return {}
end
local function canRepick()
	return S.self and S.self.alive~=false and not S.self.repicked and not S.duel
		and S.mode=="Regular" and S.time<repickSeconds and not mySeat().random
end
local function fmt(n)
	return tostring(math.round((n or 0)*10)/10)
end
local function nameOf(code)
	local obj = C.units[code] or C.items[code]
	return obj and obj.name or code or "Unknown"
end
local function spell(code)
	return spells[code] or (C.spells or {})[code] or {name=code or "Locked"}
end
local function paragraph(p,str,x,y,w,size,color)
	if not str or str == "" then return 0 end
	local h = textService:GetTextSize(str,size,U.body,Vector2.new(w-3,5000)).Y + 5
	label(p,str,x,y,w,h,size,color or U.muted,U.body,"left",true)
	return h
end
local function tab(p,str,x,y,w,h,selected,fn,color)
	local tone = color or U.frost
	local b = button(p,str,x,y,w,h,fn,selected and tone:Lerp(U.ink,.78) or U.card,selected and tone or U.text)
	if selected then rect(b,"Active",0,h-3,w,3,tone) end
	return b
end

-- The 3D selection pens remain interactive under all decorative labels.
local plaque=U.plaque
local soundOn=true
local music=require(script.Parent:WaitForChild("FrostMusic"))
local function action(parent,name,x,y,w,h,style,cb,sz)
	local f=plaque(parent,name,x,y,w,h,style,cb)
	label(f,name,7,2,w-14,h-8,sz or 21,U.text,U.bold).Name="Caption"
	return f
end
-- The console uses the same input callbacks and owner snapshot as the field.
local rgb=Color3.fromRGB
local coal,navy,steel,ice,gold=rgb(6,14,25),rgb(25,46,65),rgb(100,138,162),rgb(185,232,247),rgb(240,201,127)
local function well(p,name,x,y,w,h,edge,callback)
	local f=callback and button(p,"",x,y,w,h,callback,navy,U.text,17) or U.round(rect(p,name,x,y,w,h,navy),6)
	f.Name=name
	U.shade(f,callback and rgb(41,69,89) or name=="BattleConsole" and rgb(34,61,83) or navy,coal)
	if callback then
		f.UICorner.CornerRadius=UDim.new(0,6)
		f.UIStroke.Color=edge
		f.Caption.Font=Enum.Font.GothamBold
		if f.Caption:FindFirstChildOfClass("UIStroke") then f.Caption.UIStroke.Enabled=false end
	else U.stroke(f,edge,1) end
	rect(f,"Lip",5,1,w-10,1,ice).BackgroundTransparency=.43
	if w>=40 then rect(f,"Bevel",5,h-3,w-10,1,steel).BackgroundTransparency=.52 end
	return f
end
local function hintFor(b,name,text)
	b.MouseEnter:Connect(function() hover={"command",name,text} end)
	b.MouseLeave:Connect(function() if hover and hover[2]==name then hover=nil end end)
end
local function legend(p,text,x,y,w,h,size,col,alignment)
	return label(p,text,x,y,w,h,size,col,Enum.Font.GothamBold,alignment)
end
-- The artwork is rasterized from the same ID, sockets and textures as the
-- battlefield. Decode one tile per visible portrait, independent of Pilot.
local faces=require(script.Parent:WaitForChild("PortraitData"))
local function portrait(parent,code,team,x,y,side)
	local key=team==2 and faces[code.."2"] and code.."2" or code
	local tile=faces[key]
	local texture,photo
	if tile then
		local ok=pcall(function()
			local codec=game:GetService("EncodingService")
			local data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(tile[2])),Enum.CompressionAlgorithm.Zstd)
			local size=Vector2.new(tile[1],tile[1])
			texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
			texture:WritePixelsBuffer(Vector2.zero,size,data)
			photo=U.round(rect(parent,"Portrait_"..key,x,y,side,side,nil,"ImageLabel"),side/2)
			photo.Active=false
			photo.ImageContent=Content.fromObject(texture)
		end)
		if ok then
			photo.Destroying:Connect(function() texture:Destroy() end)
			return photo
		end
		if photo then photo:Destroy() end
		if texture then texture:Destroy() end
	end
	-- Never suggest a different unit when the editable-image budget is full.
	local d=C.units[code]
	if d and d.hero then return legend(parent,nameOf(code),x+side*.08,y,side*.84,side,16,U.frost) end
	local mark=legend(parent,string.upper(nameOf(code):sub(1,2)),x,y,side,side,21,U.frost)
	return mark
end
local function glyphButton(kind,x,y,d,cb,round)
	local b=round and well(layer,kind,x,y,d,d,steel,cb) or plaque(layer,kind,x,y,d,d,"cyan",cb,d*.26)
	U.glyph(b,kind,d/2,d*.46,d*.60)
	return b
end
local function queueAction(op)
    if S.queue then send("queue",op,S.queue.epoch) end
end
local function nextHuman()
    if S.queue then queueAction(S.queue.position>0 and "cancel" or "wait") end
end
local function nextText()
    local q=S.queue
    if not q then return "" end
    if q.pool then return q.position>0 and "Leave queue" or "Wait for Players" end
    if q.position>0 then return "Cancel queue  #"..q.position.." / "..q.waiting end
    return "Next human match  ·  "..q.waiting
end
-- The exit command is scoped to the owner and the currently displayed match.
local function closeExit()
    local dialog=ui.exit
    if not dialog then return end
    ui.exit=nil
    dialog:Destroy()
    if S.queue and S.self then send("queue","stay",S.queue.epoch,S.self.uid) end
end
local function returnLobby()
    if ui.menu then ui.menu.Visible=false end
    if S.training then send("training","exit","",S.training.session) return end
    if not S.queue then return end
    if S.warmup then send("queue","returnWarm",S.queue.epoch,S.warmup.token) return end
    if not S.self or S.phase=="ended" then queueAction("returnIdle") return end
    if ui.exit then return end
    local epoch,owner=S.queue.epoch,S.self.uid
    send("queue","askExit",epoch,owner)
    local shade=rect(layer,"Leave match",0,0,W,H,U.ink)
    shade.Active,shade.ZIndex,shade.BackgroundTransparency=true,16,.23
    ui.exit=shade
    local w=min(464,W-24)
    local card=panel(shade,"Confirm",(W-w)/2,(H-198)/2,w,198,U.dark,U.edge)
    label(card,"Return to Lobby?",12,12,w-24,36,25,U.sun,U.bold)
    local humans=0
    for _,v in ipairs(S.heroes) do if not v.bot then humans+=1 end end
    local note=humans>1 and "AI will take over your hero. Other players keep playing." or "This solo match will end."
    label(card,note.." You won’t earn a win or practice XP for leaving.",18,48,w-36,80,17,U.text,U.body,nil,true)
    button(card,"Stay in match",12,136,w*.48-12,46,closeExit,U.card,U.text,16)
    ui.confirm=button(card,"Return to Lobby",w*.5,136,w*.5-12,46,function()
        if not ui.exit or not S.self or S.self.uid~=owner or not S.queue or S.queue.epoch~=epoch then return end
        if not S.queue.exitToken then
            send("queue","askExit",epoch,owner)
            ui.confirm.Caption.Text="Confirm again"
            return
        end
        send("queue","confirmExit",epoch,owner,S.queue.exitToken)
        ui.confirm.Caption.Text="Returning…"
    end,U.sun,U.ink,16)
end
local compactHUD=false
local function utilities(x,y,d,battle)
	local muted
	local speaker=glyphButton("sound",x,y,d,function()
		soundOn=not soundOn
		muted.Visible=not soundOn
		send("sound",soundOn)
	end,battle)
	muted=U.round(rect(speaker,"Muted",d*.46,d*.10,d*.08,d*.74,U.rose),4)
	muted.Rotation=45
	muted.Visible=not soundOn
	local gearX=x+d+9
	local gear=glyphButton("gear",gearX,y,d,function()
		if ui.camera then ui.camera.Visible=false end
		ui.menu.Visible=not ui.menu.Visible
	end,battle)
	if battle then glyphButton("scroll",gearX+d+9,y,d,function() show("guide") end,true)
    else ui.lobbyGear,ui.lobbySound=gear,speaker end
	local height=battle and 350 or 302
	local box=plaque(layer,"Settings",battle and 12 or W-363,y+d+9,350,height,"blue",nil,19)
	ui.menu=box
	box.Active,box.Visible,box.ZIndex=true,false,6
	if battle then
		ui.stats=label(box,"",12,5,326,22,17,U.text,U.bold)
		ui.resources=label(box,"",12,27,204,21,15,U.frost,U.bold)
		ui.critChance=label(box,"",220,27,118,21,15,U.sun,U.bold)
		ui.mobility=label(box,"",12,48,326,21,15,U.frost,U.bold)
		ui.utility=action(box,"Guide",16,74,154,49,"cyan",function()
			if S.self and S.self.warCrySlot then send("warCryAuto",not S.self.autoWarCry)
			else show("guide") end
		end)
		action(box,"Bag",180,74,154,49,"cyan",function() show("bag") end)
		action(box,"Ping map",180,134,154,46,"cyan",function()
			ui.menu.Visible=false
			if armed then aim(nil) end
			ui.pingUntil=os.clock()+6
			refresh()
		end)
		ui.route=action(box,"Route",16,134,154,46,"slate",function()
			send("route",(S.teams[S.self.t].route or 2)%3+1)
		end).Caption
		ui.openRepick=function()
            if S.warmup then queueAction("draft")
            elseif S.self.tokenPack then
                box.Visible=true
                local free=canRepick() and function() show("repick") end
                ui.repickPanel=require(script.Parent.RepickPanel)(box,S.self.tokenPack,free,send,ui.repickPanel)
            else show("repick") end
        end
        ui.change=action(box,"Repick",16,191,154,46,"amber",ui.openRepick,16)
        local camera=plaque(box,"Camera options",0,0,350,height,"blue",nil,19)
        ui.camera=camera
        camera.Visible,camera.Active,camera.ZIndex=false,true,10
        action(box,"Camera",180,191,154,46,"cyan",function() camera.Visible=true end)
        label(camera,"Camera • v03.33",16,9,318,26,20,U.text,U.bold)
        local hint=input.TouchEnabled and "Drag to pan • Pinch to zoom • Twist to orbit" or "Arrows to pan • Wheel to zoom • Right-drag to orbit"
        label(camera,hint,10,37,330,24,15,U.frost,U.bold)
        for n,entry in ipairs({{"Orbit left","left"},{"Orbit right","right"},{"Tilt higher","higher"},{"Tilt lower","lower"},{"Zoom in","near"},{"Zoom out","far"},{"Follow","follow"},{"Reset","reset"}}) do
            local cmd=entry[2]
            action(camera,entry[1],16+(n-1)%2*164,59+math.floor((n-1)/2)*47,154,44,"cyan",function()
                cameraAction(cmd)
                if cmd=="reset" or cmd=="follow" then camera.Visible=false box.Visible=false end
            end,18)
        end
        if input.TouchEnabled then
            local toggle
            toggle=action(camera,"Compact HUD",180,296,154,44,"cyan",function()
                compactHUD=not compactHUD
                toggle.Name=compactHUD and "Full HUD" or "Compact HUD"
                toggle.Caption.Text=toggle.Name
                camera.Visible=false
                box.Visible=false
                ui.rebuildConsole()
            end,17)
            if compactHUD then toggle.Name="Full HUD" toggle.Caption.Text=toggle.Name end
        end
        action(camera,"Done",16,296,input.TouchEnabled and 154 or 318,44,"green",function()
            camera.Visible=false
            box.Visible=false
        end)
        if music.enabled then
            action(camera,"Back",16,248,154,44,"slate",function() camera.Visible=false end)
            music.control(action,camera,180,248,154,44)
        else
            action(camera,"Back",16,248,318,44,"slate",function() camera.Visible=false end)
        end
		ui.duel=label(box,"",12,249,326,31,19,U.text,U.bold)
        ui.nextHuman=action(box,"Next match",16,287,154,46,"cyan",nextHuman,15)
        action(box,"Return to Lobby",180,287,154,46,"amber",returnLobby,15)
	else
		label(box,S.hub and "Crossroads  /  Standard picks" or S.queue and S.queue.pool and "Shared queue  /  Standard picks" or "Hero selection vote",12,1,326,24,18,U.text,U.bold)
		label(box,S.hub and "Bots fill empty seats" or "Handicap  •  Base gold per troop",12,68,326,22,17,U.text,U.bold)
		ui.modes,ui.handicaps={},{}
		for i,m in ipairs(modes) do
			local x1=14+(i-1)*109
			ui.modes[i]=action(box,m,x1,25,102,42,"cyan",function() send("mode",m) end,17)
			local title=({"Base","Pro -1","Godlike -2"})[i]
			ui.handicaps[i]=action(box,title,x1,90,102,42,"slate",function() send("handicap",i-1) end,17)
		end
		if music.enabled then
            label(box,"v03.33 • Fast Match",12,135,167,36,15,U.sun,U.bold)
            music.control(action,box,181,135,153,36)
        else
            label(box,"Hero Tower Defence v03.33   •   Fast Match",11,140,328,30,16,U.sun,U.bold)
        end
		label(box,"Shop unlocks at "..asTime(rules.first)..", "..asTime(rules.siege).." and "..asTime(rules.late),11,173,328,29,16,U.text,U.bold)
		ui.unpick=action(box,"Unpick",16,214,151,49,"amber",function() send("unpick"); box.Visible=false end)
		ui.ready=action(box,"Ready",181,214,151,49,"green",function()
            if S.hub then box.Visible=false
            else send("ready",not mySeat().ready) end
        end)
		ui.instructions=label(box,"",10,267,330,22,15,U.text,U.bold)
	end
end
local function attackStyle(range)
	return range>160 and "Ranged" or "Melee"
end
local function primaryText(d)
	return attr[d.primary] or "Unknown"
end
local function statNotes(d,range)
	local kind=d.attackType=="hero" and "Hero" or d.attackType or "Unknown"
	return {
		{"Primary • "..primaryText(d),"Each point of your primary attribute also adds 1 to basic attack damage before dice and modifiers."},
		{"Strength","Each point adds 25 max HP and 0.05 HP per second."},
		{"Agility","Each point adds 0.3 armor and 2 percentage points to attack speed. The agility armor contribution starts at −2. Haste shares the speed cap."},
		{"Intelligence","Each point adds 15 max MP and 0.05 MP per second. Spell effects depend on the skill. Intelligence is not a universal spell damage bonus."},
		{attackStyle(range).." • Range "..fmt(range),"Range above 160 counts as ranged for combat effects. At 160 or below it counts as melee."},
		{"Weapon type • "..kind,kind=="Hero" and "Hero attacks deal 50% against fortified armor and 5% against divine armor before armor reduction. Other armor types take 100% before modifiers." or "Weapon damage uses the target’s armor type and armor value."},
		{"Magic weapons and spells","Magic is a weapon type and still uses armor. Spell damage skips armor points and applies 75% against heroes or 5% against divine armor before resistance. Spell immunity blocks spell damage."},
	}
end
local function topVisible(visible)
	if ui.top then for _,widget in ui.top do widget.Visible=visible end end
end
local function closeHelp()
	if ui.help then ui.help:Destroy() ui.help=nil topVisible(true) end
end
local function explain(code,range)
	local d=C.units[code]
	if not d or not d.hero or ui.help or modal or armed then return end
	if ui.menu then ui.menu.Visible=false end
	local w,h=min(520,W-32),min(490,H-34)
	local shade=rect(layer,"StatHelp",0,0,W,H,U.ink)
	shade.Active=true
	shade.BackgroundTransparency=.35
	shade.ZIndex=12
	ui.help=shade
	topVisible(false)
	local box=panel(shade,"Attributes",(W-w)/2,(H-h)/2,w,h,U.dark,U.edge)
	label(box,d.name.."   •   Stats",14,6,w-130,43,22,U.sun,U.bold,"left")
	button(box,"Close ×",w-106,6,96,44,closeHelp,U.card,U.text,18)
	local list=scroll(box,10,56,w-20,h-67)
	local y=0
	for _,note in statNotes(d,range or d.range) do
		label(list,note[1],6,y,w-44,25,19,U.frost,U.bold,"left")
		y+=27
		y+=paragraph(list,note[2],6,y,w-44,17)+12
	end
	list.CanvasSize=px(0,y)
end
local function previewSkill()
	if ui.previewIndex==0 then
		ui.extra.Text="Skills   •   Tap to inspect   ›"
		ui.effect.Text=ui.skillNames
		return
	end
	local o=ui.book[ui.previewIndex]
	if not o then return end
	ui.extra.Text=ui.previewIndex.."/"..#ui.book.."   "..o.name.."   •   "..(o.target or "Skill").."   ›"
	ui.effect.Text=o.desc or ""
end
local Gallery=require(script.Parent.HeroGallery)
local plaza=require(shared.HubLayout)
local Tiers=require(shared.HeroTiers)
local Stands=require(shared.Selection)
local function nearby(seat)
    if not seat.selecting or seat.choice==nil or not seat.pen then return end
    local nearest,limit=nil,288^2
    for _,pad in Stands.court[seat.pen] do
        if not pad.code then continue end
        local d=(seat.x-pad.x)^2+(seat.y-pad.y)^2
        if d>=limit then continue end
        local taken=false
        for _,other in S.players do if other.code==pad.code then taken=true break end end
        if not taken then nearest,limit=pad.code,d end
    end
    return nearest
end
local LobbyOffer=require(script.Parent.LobbyOffer)
function Hud.focusStand(id)
    if view=="lobby" and not S.hub then ui.displayId=id end
end
function Hud.inspectStand(code)
    if view~="lobby" or ui.gallery or Hud.blocked() then return end
    local seat=mySeat()
    local pad=Stands.showcase[code]
    if not seat.selecting or seat.choice==nil or not pad or pad.t~=seat.pen then return end
    ui.guideOpen=false
    ui.suppressed,ui.moreOpen,ui.playOpen=nil,false,false
    circleCode=code
    refresh()
end
local function closeGallery()
    local gallery=ui.gallery
    ui.gallery=nil
    if gallery then gallery.shade:Destroy() end
end
local heroSummary
local function makePens()
	local lobby=view=="lobby"
	local s=clamp(W/1340,.78,1.14)
	local d=64*s
	if lobby then
        -- Only this initial decision stops draft input. Wait for a real server choice, including Auto (0).
        local w,top=310,narrow and 176 or 126
        local teamScale=input.TouchEnabled and min(1/hudScale,(W-16)/446,(H-16)/174) or 1
        ui.teamScale=teamScale
local box=well(layer,"Team choice",(W-446)/2,(H-169)/2,446,169,ice)
        if teamScale~=1 then
            box.Position=px((W-446*teamScale)/2,(H-169*teamScale)/2)
            local factor=Instance.new("UIScale")
            factor.Scale=teamScale
            factor.Parent=box
        end
        
box.Active,box.ZIndex=true,15
        ui.teamBox=box
        ui.question=legend(box,"Choose your team",18,10,410,34,24,gold)
        for i,name in {"Sun","Moon","Auto"} do
            local t=i%3
            local accent=({U.sun,U.moon,U.frost})[i]
            local b=button(box,name,14+(i-1)*142,55,134,58,function()
                if not ui.teamBox.Visible then return end
                ui.switching=false
                send("team",t)
            end,navy,accent,19)
            b.UIStroke.Color=accent
            U.shade(b,accent:Lerp(navy,.68),coal)
            ui["side"..t]=b
        end
        ui.cancelTeam=button(box,"Cancel",146,121,154,45,function()
            ui.switching=false
            refresh()
        end,navy,U.text,16)
        ui.changeTeam=button(layer,"Change team",14,12,127,46,function()
            closeGallery()
            ui.board.Visible=false
            ui.guideOpen=false
            ui.switching=true ui.moreOpen=false ui.playOpen=false
            refresh()
        end,navy,ice,16)
        ui.guide=button(layer,"Guide",14,top-50,200,44,function()
            closeGallery()
            ui.board.Visible=false
            ui.guideOpen=not ui.guideOpen
            ui.moreOpen=false
            refresh()
        end,navy,U.text,15)
        ui.more=button(layer,"More",281,12,75,46,function()
            closeGallery()
            ui.board.Visible=false
            ui.guideOpen=false
            ui.playOpen=false
            ui.moreOpen=not ui.moreOpen
            refresh()
        end,navy,U.text,16)
        function ui.openRoster(freeFirst,initial)
            if ui.gallery then closeGallery() return end
            if view~="lobby" or S.phase~="lobby" or mySeat().choice==nil or ui.teamBox.Visible then return end
            ui.menu.Visible=false
            ui.board.Visible=false
            ui.guideOpen=false
            ui.moreOpen,ui.playOpen=false,false
            circleCode=nil
            ui.gallery=Gallery.open(layer,W,H,mySeat().pen,function()
                closeGallery()
                refresh()
            end,faces,freeFirst,ui.offer,portrait,heroSummary,refresh,initial,S.hub~=nil,hudScale)
            refresh()
        end
        ui.galleryButton=button(layer,"Hero Shop",148,12,126,46,function()
            if not S.hub then ui.openRoster(false) return end
            ui.moreOpen,ui.board.Visible=false,false
            local back=S.hub.gallery
            local wing=S.hub.team or (mySeat().x>0 and 2 or 1)
            send("hubMove",back and 0 or plaza.wings[wing]*16,plaza.center+(back and -44*16 or plaza.galleryEntry),S.queue.epoch)
            refresh()
        end,navy,U.sun,17)
        ui.profile=button(layer,"Practice mastery",14,top,200,44,function()
            closeGallery()
            ui.guideOpen=false
            ui.board.Visible=not ui.board.Visible
            refresh()
        end,U.dark,U.sun,15)
        ui.board=well(layer,"Practice board",14,top+48,w,244,ice)
        ui.board.Visible=false
        ui.board.Active=true
        ui.board.ZIndex=7
        ui.best=label(ui.board,"",8,4,w-16,235,15,U.text,U.bold)
		local utilitySize=input.TouchEnabled and clamp(math.ceil(44/hudScale),46,80) or 46
        utilities(W-23-2*utilitySize,12,utilitySize,false)
    else
        button(layer,"Return to Lobby",14,16,164,43,returnLobby,U.card,U.text,16)
	end
	local w=min(W-32,365*s)
	local h=50*s
	if lobby then w=narrow and W-28 or min(W-738,360) h=42 end
    local top=well(layer,"Choose",W/2-w/2,lobby and (narrow and 66 or 14) or (narrow and 85 or 6),w,h,steel)
    ui.stepTitle=top
	ui.title=legend(top,"",8,2*s,w-16,24*s,22*s,gold)
	ui.subtitle=legend(top,"",8,26*s,w-16,20*s,17*s,ice)
	-- Leave the lobby start control its own column, including on landscape touch.
	local bw=narrow and min(W-24,650*s) or min(W-648*s-40,558*s)
	local extraWidth=min(W-24,bw*1.22)
	local bh=112*s
	local hint=well(layer,"FieldHint",(W-bw)/2,H-bh-15,bw,bh,ice)
	ui.hint=hint
	local stamp=well(hint,"PickState",8*s,7*s,92*s,98*s,steel)
	ui.stamp=stamp
	ui.faceSize=68*s
	ui.state=legend(stamp,"",2,2,92*s-4,94*s,18*s,gold)
	ui.headline=legend(hint,"",108*s,5*s,bw-118*s,34*s,29*s,U.text)
	ui.details=button(hint,"",104*s,33*s,bw-128*s,43*s,function()
		if ui.summaryCode then explain(ui.summaryCode) end
	end,U.ink,U.text,20*s)
	ui.details.BackgroundTransparency=1
	ui.details.Caption.Font=Enum.Font.GothamBold
	ui.details.Caption.UIStroke.Enabled=false
	ui.details.Caption.Size=px(bw-138*s,26*s)
	ui.details.Caption.Position=px(5*s,9*s)
	ui.detail=ui.details.Caption
	ui.attributes=legend(hint,"",104*s,74*s,bw-118*s,27*s,21*s,ice)
	ui.preview=button(layer,"",(W-extraWidth)/2,H-bh-79,extraWidth,60,function()
		if not ui.book or #ui.book==0 then return end
		ui.previewIndex=(ui.previewIndex+1)%(#ui.book+1)
		ui.previewUntil=os.clock()+3
		previewSkill()
	end,U.ink,U.frost,18)
	ui.extra=ui.preview.Caption
	ui.extra.Font=Enum.Font.GothamBold
	ui.extra.UIStroke.Enabled=false
	ui.extra.Position=px(6,2)
	ui.extra.Size=px(extraWidth-12,25)
	ui.effect=label(ui.preview,"",6,24,extraWidth-12,35,17,U.text,U.body)
	ui.effect.TextWrapped=true
	if lobby then
		ui.social=S.hub~=nil
		ui.firstMatch=firstMatch(hint,bw,bh)
        ui.title.Position,ui.title.Size=px(8,0),px(w-16,42)
        ui.subtitle.Visible=false
        ui.offer=LobbyOffer.mount(layer,W,H,narrow,portrait,heroSummary,explain,send,refresh,function()
            ui.suppressed=circleCode or nearby(mySeat()) or mySeat().code
            circleCode=nil
            refresh()
        end)
        local pw=282
        local x=narrow and (W-pw)/2 or W-pw-16
        ui.options=button(layer,"Play",x,H-68,pw,52,function()
            if S.hub and not S.hub.side then
                ui.switching=true
                refresh()
                return
            end
            if mySeat().selecting then ui.openRoster(true) return end
            ui.playOpen=not ui.playOpen
            ui.guideOpen,ui.moreOpen,ui.board.Visible=false,false,false
            refresh()
        end,U.mint,U.ink,22)
        ui.choose=button(layer,"Change hero",x,H-296,pw,52,function()
            send("unpick")
        end,U.mint,U.ink,18)
        ui.play=button(layer,"Quick match",x,H-239,pw,52,function()
            if S.hub then
                local party=S.hub.party
                send("queue",(S.queue.position>0 or party and party.ready) and "cancel" or "ready",S.queue.epoch,S.hub.round)
            elseif S.queue and S.queue.pickSeconds then queueAction("leaveCourt")
            elseif S.phase=="countdown" and mySeat().ready then queueAction("cancel")
            else queueAction("quick") end
        end,navy,U.text,16)
        ui.spar=button(layer,"Warm-up",x,H-182,pw,52,function()
            queueAction("warm")
        end,navy,U.sun,16)
        if S.hub then
            ui.partyPanel=require(script.Parent:WaitForChild("PartyPanel")).mount(layer,W,H,send,U,hudScale)
            ui.factions={}
            for side=1,2 do
                ui.factions[side]=button(layer,"Team",0,0,128,46,function()
                    if not S.hub then return end
                    local nextTeam=S.hub.team==side and 0 or side
                    send("preference",nextTeam,S.queue.epoch,S.hub.round)
                end,navy,U.text,16)
            end
            ui.studioAnchor=rect(layer,"TrainingAnchor",0,0,128,50)
            ui.jump=button(layer,"Jump",W-90,H-152,74,52,function()
                if not Hud.walkBlocked() then send("jump",S.queue.epoch) end
            end,navy,U.text,16)
            ui.browse=button(layer,"Hero shop",0,0,120,46,function() ui.openRoster(false) end,navy,U.sun,16)
        end
        ui.match=button(layer,"Wait for players",x,H-125,pw,52,nextHuman,navy,U.frost,16)
		ui.bottom=H-bh-15
		ui.playGap=98
		ui.hintX,ui.extraX=(W-bw)/2,(W-extraWidth)/2
	end
end
local circleHint="Tap or click a sigil to walk there"
heroSummary=function(d)
	local style=attackStyle(d.range)
	local detail="Primary: "..primaryText(d).."  •  "..style.." "..fmt(d.range).."  [?]"
	local stats="STR "..fmt(d.str).."    AGI "..fmt(d.agi).."    INT "..fmt(d.int)
	-- Match Spells.init order, including active abilities granted at spawn.
	local skills,seen,book={},{},{}
	for _,id in ipairs(d.skills or defaultList) do
		table.insert(skills,spell(id).name)
		table.insert(book,spell(id))
		seen[id]=true
	end
	for _,id in ipairs(d.abilities or defaultList) do
		local o=spells[id]
		if o and o.target and o.target~="passive" and not seen[id] then
			table.insert(skills,o.name)
			table.insert(book,o)
			seen[id]=true
		end
	end
	local split=#skills>4 and 4 or 3
	for i=2,#skills do
		skills[i]=(i==split and "\n" or "   /   ")..skills[i]
	end
	return detail,stats,table.concat(skills),book
end
local function penSummary()
	local seat=view=="lobby" and mySeat() or S.self
	local selected=view=="lobby" and seat.code or nil
	local code=selected or circleCode
	local pen=seat.pen or seat.t
	local faction=pen==1 and "SUN" or pen==2 and "MOON" or ""
	local taken=0
	if not code and pen then
		for _,q in ipairs(view=="lobby" and S.players or S.heroes) do
			local hero=C.units[q.code]
			if hero and hero.team==pen and (view=="lobby" or q.uid~=seat.uid) then taken=taken+1 end
		end
	end
	if ui.summaryShown and ui.summaryCode==code and ui.summaryMode==S.mode and
		ui.summaryTaken==taken and ui.summaryPen==pen and ui.summaryPick==selected then return end
	ui.summaryShown,ui.summaryCode,ui.summaryMode=true,code,S.mode
	ui.summaryTaken,ui.summaryPen,ui.summaryPick=taken,pen,selected
	local d=C.units[code]
	ui.preview.Visible=false
	if ui.reveal then ui.reveal:Cancel() ui.reveal=nil end
	if ui.face then ui.face:Destroy() ui.face=nil end
	ui.stamp.UIStroke.Color=steel
	ui.state.Position=px(2,2)
	ui.state.Size=px(ui.faceSize*1.35-4,ui.faceSize*1.38)
	ui.extra.Text=""
	if d and d.hero then
		local side=ui.faceSize
		ui.face=portrait(ui.stamp,code,d.team,side*.175,side*.04,side)
		-- Class tint supplements the primary and weapon text. One reveal per changed preview.
		ui.stamp.UIStroke.Color=d.primary=="str" and U.rose or d.primary=="agi" and U.mint or ice
		if not game:GetService("GuiService").ReducedMotionEnabled then
			local finish=ui.face.Position
			ui.face.Position=px(side*.175,side*.105)
			ui.reveal=game:GetService("TweenService"):Create(ui.face,
				TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=finish})
			ui.reveal:Play()
		end
		ui.state.Position=px(2,side*1.065)
		ui.state.Size=px(side*1.35-4,side*.32)
		ui.state.Text=faction.." "..(selected and "PICKED" or "OPEN")
		ui.headline.Text=d.name
		local detail,stats,names,book=heroSummary(d)
		ui.detail.Text,ui.attributes.Text=detail,stats
		ui.book=book
		ui.previewIndex=0
		ui.skillNames=names
		ui.preview.Visible=#book>0
		previewSkill()
	elseif code=="?" then
		ui.state.Text=faction.."\n?"
		ui.headline.Text="Random hero"
		ui.detail.Text="Walk here for an open hero"
		ui.attributes.Text=view=="lobby" and "+250 starting gold" or "Repick from this faction"
    end
    ui.hint.Visible=code~=nil
end
-- Compact bottom dock. Never require More to begin or cancel a match.
local function socialDock(hub,seat,claimed,queued,choosingTeam)
    local open=not (choosingTeam or ui.gallery or ui.menu.Visible or ui.help or ui.guideOpen)
    local extra=open and ui.moreOpen and not queued and not ui.board.Visible
    local main=open and not ui.moreOpen and not ui.board.Visible
    -- W,H are measured inside the inset viewport. Keep the centre clear on
    -- short landscape screens and reserve a single row for the main actions.
    local wideTouch=main and input.TouchEnabled and not narrow
    local height=input.TouchEnabled and math.clamp(math.ceil(44/hudScale),50,84) or 50
    local gap=height+6
    local y=H-height-18
    -- UI.textAt uses TextScaled with a fixed maximum. Adjust that maximum
    -- in local coordinates so small safe viewports keep legible captions.
    local typeScale=clamp(1/hudScale,1,1.85)
    local function dock(b,visible,x,y,w,title,primary)
        b.Visible=visible==true
        if not visible then return end
        b.Position,b.Size=px(math.floor(W/2+x),y),px(w,height)
        b.Caption.Size=px(w-10,height-2)
        local play=primary and b==ui.play
        local picked=primary and not play
        local accent=b==ui.factions[2] and U.moon or U.frost
        b.Caption.Text,b.Caption.Font=title,Enum.Font.GothamBold
        b.Caption.UITextSizeConstraint.MaxTextSize=math.ceil((play and 21 or picked and 17 or 16)*typeScale)
        b.BackgroundColor3=play and rgb(255,206,91) or picked and accent:Lerp(U.ink,.74) or rgb(18,45,73)
        b.Caption.TextColor3=play and U.ink or picked and accent or U.text
        local stroke=b.Caption:FindFirstChildOfClass("UIStroke")
        if stroke then stroke.Enabled=not play end
        b.UIStroke.Color=play and rgb(255,239,168) or picked and accent or rgb(102,158,191)
        b.UIStroke.Thickness=primary and 2.2 or 1.5
    end
    ui.stepTitle.Visible=main
    local titleW=math.min(W-2*(max(74,height)+22),420,math.ceil(280*typeScale))
    local titleH=math.ceil(34*math.min(typeScale,1.48))
    local titleY=y-(wideTouch and 0 or gap)-titleH-6
    ui.stepTitle.Position,ui.stepTitle.Size=px((W-titleW)/2,titleY),px(titleW,titleH)
    ui.title.Position,ui.title.Size=px(6,0),px(titleW-12,titleH)
    ui.title.TextScaled=true
    ui.title.UITextSizeConstraint.MaxTextSize=math.ceil(16*typeScale)
    ui.title.Font=Enum.Font.GothamBold
    local clock=hub.left and string.format("%d:%02d",floor(hub.left/60),hub.left%60) or "Fields busy"
    local party=hub.party
    local grouped=party and #party.roster>0
    ui.title.Text=hub.dummy and (clock.."  ·  "..hub.damage.." damage") or not hub.left and "Fields busy"
        or "Next match   "..clock
    if main and not hub.transfer and not hub.dummy and not hub.gallery and not queued and math.abs(seat.x)<20*16 and seat.y<plaza.center-25*16 then
        ui.stepTitle.Visible=false
    end
    if main and not hub.transfer and not hub.dummy and not hub.gallery and not queued then
        if grouped then
            ui.stepTitle.Visible=true
            ui.title.Text=party.all and (party.leader and "Open Party to start" or "Waiting for leader")
                or not party.leader and not party.ready and "Leader sets team · Ready?"
                or party.ready and "Waiting for teammates" or "Pick a side · Press Ready"
        elseif not briefed and hub.left and ui.stepTitle.Visible then
            ui.title.Text=wideTouch and "Pick a hero after Play" or "Play to pick a hero  ·  "..clock
        end
    end
    ui.question.Text="Choose a roster to view"
    ui.side1.Caption.Text,ui.side2.Caption.Text="Light","Dark"
    ui.side0.Visible=false
    ui.side1.Position,ui.side2.Position=px(84,55),px(228,55)
    for side,b in ui.factions do
        local on=hub.team==side
        local title=(on and "✓ " or "")..(side==1 and "Light" or "Dark")
        local x=wideTouch and (side==1 and -232 or 106) or (side==1 and -152 or 4)
        dock(b,main,x,wideTouch and y or y-gap,wideTouch and 126 or 148,title,on)
    end
    dock(ui.play,main,-98,y,196,queued and "Queued · Cancel" or grouped and "Ready" or wideTouch and ("PLAY   "..clock) or "PLAY",not queued)
    ui.options.Visible=false
    dock(ui.more,open and not queued,wideTouch and 240 or 106,y,104,ui.moreOpen and "Back" or "More")
    dock(ui.galleryButton,(main and not queued) or extra,wideTouch and -344 or -210,y,104,hub.gallery and "Return" or "Gallery")
    ui.changeTeam.Visible=false
    dock(ui.choose,extra and claimed,-210,y-gap,132,"Change hero")
    dock(ui.spar,extra and claimed,-72,y-gap,128,"Warm-up")
    ui.match.Visible=false
    dock(ui.guide,extra,-210,y-2*gap,132,"Guide")
    dock(ui.profile,extra,-72,y-2*gap,128,"Scores")
    dock(ui.browse,extra and not claimed,62,y-2*gap,148,"Hero shop")
    ui.studioAnchor.Position,ui.studioAnchor.Size=px(W/2-72,y-220),px(128,50)
    ui.board.Position=px((W-310)/2,y-256)
    ui.jump.Visible=main and input.TouchEnabled
    local jumpSize=input.TouchEnabled and max(74,height) or 74
    ui.jump.Size,ui.jump.Caption.Size=px(jumpSize,height),px(jumpSize-10,height-2)
    ui.jump.Position=px(W-jumpSize-16,y-gap-height-8)
    if ui.jump.Visible then ui.jump.Caption.UITextSizeConstraint.MaxTextSize=math.ceil(16*typeScale) end
    ui.lobbyGear.Visible,ui.lobbySound.Visible=not ui.gallery and not choosingTeam,not ui.gallery and not choosingTeam
end

local hubEpoch,hubSerial
local function updatePens()
    local rights=S.queue and S.queue.collection
    if ui.gallery then
        if S.phase~="lobby" or mySeat().choice==nil or not mySeat().selecting or ui.menu.Visible or ui.gallery.team~=mySeat().pen then closeGallery() end
    end
    if view=="lobby" and circleCode then
        local seat=mySeat()
        local pad=Stands.showcase[circleCode]
        if not seat.selecting or seat.choice==nil or not pad or pad.t~=seat.pen or ui.switching or ui.gallery then
            circleCode=nil
        else
            for _,other in S.players do if other.code==circleCode then circleCode=nil break end end
        end
    end
    local code=circleCode
    local tier=code and Tiers.byCode[code]
    local unlocked=tier and Tiers.available(code,rights,S.mode=="Enemy")
    if ui.lastAccess~=unlocked then ui.summaryShown=false ui.lastAccess=unlocked end
    if view=="circle" then penSummary() end
    if tier and ui.summaryCode==code then
        ui.state.Text=(unlocked and (rights and rights.test and tier~="Free" and "TEST " or "") or "LOCKED ")..tier
    end
	if view=="circle" then
		if S.self.pickKey then
            ui.title.Text="Choose a hero  •  "..asTime(S.self.pickUntil-S.time)
            ui.subtitle.Text=input.TouchEnabled and "Tap a hero to spend 1 token" or "Click to spend 1 token  •  X cancels"
            return
        end
        ui.title.Text="Choose a new hero"
		ui.subtitle.Text=circleHint..(S.self.pickUntil and "   "..asTime(S.self.pickUntil-S.time) or "")
		return
	end
	local seat=mySeat()
	local ready=0
	for _,p in ipairs(S.players) do
		if p.ready then ready+=1 end
	end
	local claimed=seat.code~=nil and not seat.selecting
	local countdown=S.phase=="countdown"
	local enemy=S.mode=="Enemy"
	ui.title.Text=not seat.id and "All seats taken" or countdown and "Battle starts in "..math.ceil(S.remaining or 0) or
		claimed and (seat.ready and "Hero chosen!" or "Ready to play?") or enemy and "Pick for your rival" or "Choose your hero"
	ui.subtitle.Text=ready.." ready"
	if not seat.id then ui.subtitle.Text="Waiting for a seat" end
    local counts={0,0}
    for _,v in ipairs(S.players) do if v.choice~=nil then counts[v.t]+=1 end end
    for i=1,2 do
        ui["side"..i].Caption.Text=(seat.choice==i and "✓ " or "")..(i==1 and "Sun " or "Moon ")..counts[i].."/5"
    end
    ui.side0.Caption.Text=seat.choice==0 and (seat.t==1 and "Auto Sun" or "Auto Moon") or "Auto"
    local m=S.mastery
    if m and m.played then briefed=true end
    local waiting=seat.id~=nil and seat.choice==nil
    local switching=ui.switching and not countdown and seat.choice~=nil and (seat.selecting or S.hub~=nil)
    local choosingTeam=waiting or switching==true
    ui.teamBox.Visible=choosingTeam
    if ui.lobbyGear then ui.lobbyGear.Visible=not choosingTeam ui.lobbySound.Visible=not choosingTeam end
    ui.question.Text=seat.blocked and (seat.blocked==1 and "Sun full · Choose a team" or "Moon full · Choose a team") or "Choose your team"
    ui.cancelTeam.Visible=switching==true
    local boxHeight=switching and 174 or 128
    ui.teamBox.Size=px(446,boxHeight)
    ui.teamBox.Position=px((W-446*ui.teamScale)/2,(H-boxHeight*ui.teamScale)/2)
    ui.stepTitle.Visible=not choosingTeam
    ui.changeTeam.Visible=not choosingTeam and seat.choice~=nil and not countdown and seat.selecting==true
    ui.changeTeam.Caption.Text=seat.t==1 and "Sun  ·  Change" or "Moon  ·  Change"
    ui.changeTeam.Caption.TextColor3=seat.t==1 and U.sun or U.moon
    ui.more.Visible=not choosingTeam and seat.choice~=nil
    ui.guide.Visible=ui.more.Visible and ui.moreOpen==true
    ui.galleryButton.Visible=ui.changeTeam.Visible
    if choosingTeam then ui.board.Visible=false ui.guideOpen=false ui.menu.Visible=false end
    ui.firstMatch.Visible=ui.guideOpen==true
    ui.hint.Visible=ui.firstMatch.Visible
    ui.preview.Visible=false
    if ui.chosenCode~=seat.code then
        ui.chosenCode=seat.code
        ui.playOpen=claimed
        ui.moreOpen,ui.guideOpen=false,false
    end
    local closeBy=nearby(seat)
    if ui.suppressed and closeBy~=ui.suppressed and seat.code~=ui.suppressed then ui.suppressed=nil end
    local pick=code or seat.code or closeBy
    if S.hub then pick=nil end
    if not code and pick==ui.suppressed then pick=nil end
    if choosingTeam or ui.gallery or ui.menu.Visible or ui.firstMatch.Visible or ui.moreOpen or ui.board.Visible
        or (narrow and ui.playOpen) or (S.queue and S.queue.parked) then pick=nil end
    if ui.gallery then ui.gallery.step(seat,S) else ui.offer.update(pick,seat,S) end
    if m and m.xp then
        local level=1+math.floor(m.xp/100)
        ui.profile.Caption.Text=string.format("Lv %d   •   %d / %d XP   ›",level,m.xp,level*100)
        local lines={m.localOnly and "My records  ·  This server" or "My records  ·  All time",
            string.format("Solo   %d wins   •   %d hero kills",m.soloWins or 0,m.soloKills or 0),
            string.format("Casual   %d wins   •   %d hero kills",m.casualWins or 0,m.casualKills or 0),
            "Practice top 5",
            "Solo against AI   /   Unranked",
            string.format("Best %d    •    Today %d / 300 XP",m.best,m.used)}
        if m.status~="" then table.insert(lines,m.status) end
        if m.stale then table.insert(lines,"Leaderboard refreshing") end
        if #m.top==0 then table.insert(lines,"No scores yet") end
        for i,row in ipairs(m.top) do
            table.insert(lines,i.."    "..(row.tag==m.tag and "You" or "Player "..row.tag).."    "..row.best)
        end
        table.insert(lines,"Finish a solo match with 4 active 30s rounds.")
        ui.best.Text=table.concat(lines,"\n")
    else
        ui.profile.Caption.Text="Practice  •  "..(m and m.status or "Loading")
        ui.best.Text="Waiting for your practice profile"
    end
	for i,m in ipairs(modes) do
		ui.modes[i].Visible=not (S.queue and S.queue.pool)
        ui.modes[i].Caption.Text=m..(seat.mode==m and " •" or "")
		ui.modes[i].Caption.TextColor3=m==S.mode and U.sun or U.text
		ui.handicaps[i].Caption.TextColor3=(seat.handicap or 0)==i-1 and U.sun or U.text
	end
	ui.unpick.Visible=claimed and S.mode~="Random"
	ui.ready.Visible=claimed
	ui.ready.Caption.Text=seat.ready and "Unready" or "Ready"
    local q=S.queue
    local available=not choosingTeam and not ui.offer.confirming and not ui.gallery
        and not ui.menu.Visible and not ui.help and not ui.moreOpen and not ui.firstMatch.Visible
        and not (q and q.parked)
    local queued=q and q.position>0
    local choosing=available and seat.choice~=nil and not queued and not seat.blocked
    local expanded=choosing and claimed and not countdown and ui.playOpen==true
    ui.options.Visible=choosing and not countdown
    ui.options.Caption.Text=expanded and "Back" or claimed and "Play" or "Play  ·  Choose hero"
    ui.options.BackgroundColor3=expanded and U.card or U.mint
    ui.options.Caption.TextColor3=expanded and U.text or U.ink
    ui.choose.Visible=expanded and S.mode~="Random"
    ui.play.Visible=choosing and claimed and (expanded or countdown)
    ui.play.Position=px(narrow and (W-282)/2 or W-298,countdown and H-68 or H-239)
    ui.spar.Visible=expanded
    ui.match.Visible=available and q~=nil and (expanded or queued)
    ui.match.Caption.Text=queued and nextText() or "Wait for Players"
    if narrow and ui.match.Visible then ui.offer.root.Visible=false end
    ui.play.Caption.Text=countdown and seat.inRound and "Unready" or "Quick Match"
    ui.spar.Caption.Text="Warm-up"
    if claimed and not countdown then ui.title.Text=C.units[seat.code].name.."  ·  Choose mode" end
    if q then
        ui.profile.Visible=ui.guide.Visible and not q.parked
        if seat.selecting and not countdown and seat.choice~=nil then ui.title.Text=enemy and "Pick for your rival" or "Choose a hero first" end
        if q.position>0 and not countdown then ui.title.Text="Waiting for another player" end
        if countdown and not seat.inRound then
            ui.title.Text=(seat.ready and "Standby" or claimed and "Join now" or "Pick a hero").."   ·   "..math.ceil(S.remaining).."s"
            if seat.ready then ui.play.Caption.Text="Standby  ·  Cancel" end
        end
        ui.subtitle.Text=string.format("%d ready",q.ready)
        if enemy and not countdown and seat.selecting then ui.title.Text="Rival pick · Free heroes" end
        if not seat.id then ui.title.Text="All seats taken" ui.subtitle.Text="Queue for the next opening" end
        if q.parked then
            ui.title.Text="Lobby  ·  Both fields busy"
            ui.state.Text="LOBBY"
            ui.detail.Text=""
            ui.subtitle.Text="Choose a team when a field opens"
            ui.profile.Visible=false
            ui.board.Visible=false
        end
    end
	if narrow then
		local dy=(ui.play.Visible or ui.match.Visible) and ui.playGap or 0
		ui.hint.Position=px(ui.hintX,ui.bottom-dy)
		ui.preview.Position=px(ui.extraX,ui.bottom-dy-64)
	end
    if q and q.pickSeconds then
        ui.switching,ui.teamBox.Visible,ui.changeTeam.Visible=false,false,false
        ui.options.Visible,ui.match.Visible,ui.spar.Visible,ui.choose.Visible=false,false,false,false
        ui.ready.Visible,ui.unpick.Visible=false,false
        ui.play.Visible=available
        ui.play.Position=px((W-282)/2,H-68)
        ui.play.Caption.Text="Return to hall"
        if not ui.focus then
            local w=math.min(430,W-28)
            ui.focus=well(layer,"Display",math.floor((W-w)/2),H-127,w,47,steel)
            ui.focusLine=legend(ui.focus,"",8,3,w-16,41,18,U.text)
        end
        ui.focus.Visible=available and not claimed and not pick
        if ui.focus.Visible then
            local id=ui.displayId
            if id and Tiers.team[id]==seat.pen then
                local locked=not Tiers.available(id,q.collection,enemy)
                local caption=require(script.Parent.PlazaArt).caption(id,locked,false,q.collection)
                ui.focusLine.Text=C.units[id].name.."    /    "..caption
            else
                ui.focus.Visible=false
            end
        end
        ui.galleryButton.Caption.Text="Heroes"
        ui.galleryButton.Position=px(14,12)
        ui.more.Position=px(148,12)
        if input.TouchEnabled and not narrow then
            local height=math.clamp(math.ceil(44/hudScale),52,80)
            local y=H-height-16
            ui.play.Position,ui.play.Size=px((W-282)/2,y),px(282,height)
            ui.play.Caption.Size=px(272,height-2)
            ui.galleryButton.Size,ui.more.Size=px(126,height),px(110,height)
            ui.galleryButton.Caption.Size,ui.more.Caption.Size=px(116,height-2),px(100,height-2)
            ui.galleryButton.Position=px(W-258,y)
            ui.more.Position=px(W-124,y)
            ui.focus.Position=px((W-430)/2,y-54)
        end
        if input.TouchEnabled and narrow then
            local height=clamp(math.ceil(44/hudScale),52,80)
            ui.galleryButton.Size,ui.more.Size=px(140,height),px(110,height)
            ui.galleryButton.Caption.Size,ui.more.Caption.Size=px(130,height-2),px(100,height-2)
            ui.galleryButton.Position,ui.more.Position=px(14,12),px(162,12)
            ui.stepTitle.Position=px(14,height+20)
            ui.play.Position,ui.play.Size=px((W-282)/2,H-height-16),px(282,height)
            ui.play.Caption.Size=px(272,height-2)
            ui.focus.Position=px((W-430)/2,H-height-70)
        end
        ui.title.Text=(claimed and "Waiting for picks" or (seat.t==1 and "Light" or "Dark").." · Pick hero").." · "..q.pickSeconds.."s"
        ui.instructions.Text="Walk to a hero or choose from the roster. Unpicked players return to the plaza."
        return
    end
    if S.hub then
        local hub=S.hub
        if queued then ui.moreOpen,ui.board.Visible=false,false end
        socialDock(hub,seat,claimed,queued,choosingTeam)
        if hub.transfer then
            ui.title.Text=hub.transfer
            ui.play.Caption.Text=hub.transfer=="Matching" and "Cancel" or "Joining…"
            for _,b in ui.factions do b.Visible=false end
        end
        if ui.partyPanel and hub.party then
            ui.partyPanel(hub.party,q.epoch,ui.play.Visible and not hub.transfer,queued)
            if hub.party.ready and not queued and not hub.transfer then ui.play.Caption.Text="Ready ✓ · Undo" end
        end
        for i,b in ui.modes do b.Visible=false ui.handicaps[i].Visible=false end
        ui.ready.Visible,ui.unpick.Visible=false,claimed and not queued
        ui.instructions.Text="Choose your hero after joining a match."
        if hubEpoch~=q.epoch then hubEpoch,hubSerial=q.epoch,0 end
        if hub.serial~=hubSerial then
            hubSerial=hub.serial
            closeGallery()
            ui.switching,ui.teamBox.Visible,ui.menu.Visible=false,false,false
            if hub.offer=="scores" then
                ui.board.Visible,ui.moreOpen,ui.playOpen=true,true,false
            elseif hub.offer and seat.selecting and not queued then
                ui.openRoster(hub.offer=="Free",hub.offer)
            end
        end
        return
    end
	ui.instructions.Text=enemy and "Your rival chooses the hero you play." or S.mode=="Random" and "Random heroes selected." or "The ? sigil gives a random hero and 250 gold."
end

-- Combat -------------------------------------------------------------------------
-- Static relief uses the same 384 x 384 pathing grid and 14 road segments
-- as World. Only the current Frame contributes actors and structures.
local chart={}
do
    local layout=require(shared.Layout)
    local arena=layout.regions.DuelArea
    function chart.project(x,y)
        return .5+x/12288,.5-y/12288
    end
    function chart.unproject(u,v)
        return clamp((u-.5)*12288,-6143,6143),clamp((.5-v)*12288,-6143,6143)
    end
    local roads={
        {-273,174,-267,263,true,true},{-267,263,237,265,true,true},
        {237,265,237,84,true,true},{237,84,237,-87,true,false},
        {237,-87,-267,-87,true,false},{-267,-87,-273,3,true,false},
        {-267,263,193,225,false,true},{193,225,193,84,false,true},
        {193,84,193,-49,false,false},{193,-49,-267,-87,false,false},
        {-267,263,279,289,false,true},{279,289,279,84,false,true},
        {279,84,279,-111,false,false},{279,-111,-267,-87,false,false},
    }
    local texture
    local function relief()
        if texture~=nil then return texture end
        local image
        local ok,result=pcall(function()
            local ground=require(shared.TerrainData)
            local size=Vector2.new(128,128)
            image=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
            local pixels=buffer.create(128*128*4)
            local north={}
            for y=0,127 do
                local west=false
                for x=0,127 do
                    local open=ground.walkable(x*96-6096,6096-y*96)
                    local rim=open and (not west or not north[x])
                    -- Packed RGBA, little endian. The lit lip follows walkable cells.
                    local color=rim and 0xffa99b76 or open and 0xff72553a
                        or (north[x] or west) and 0xff281708 or 0xff412816
                    buffer.writeu32(pixels,4*(128*y+x),color)
                    west,north[x]=open,open
                end
            end
            image:WritePixelsBuffer(Vector2.zero,size,pixels)
            return Content.fromObject(image)
        end)
        if not ok and image then image:Destroy() end
        texture=ok and result or false
        return texture
    end
    function chart.paint(m,size,uv)
        local land=relief()
        m.BackgroundColor3=rgb(22,40,65)
        m.UIStroke.Color=rgb(142,185,209)
        if land then
            local backdrop=rect(m,"Snowfield",0,0,size,size,nil,"ImageLabel")
            backdrop.ImageContent=land
            U.round(backdrop,8)
        end
        -- Vector lanes and marker layers survive a denied image allocation.
        for pass=1,2 do
            for _,row in roads do
                local a,b=uv(row[1]*16,-row[2]*16)
                local x,y=uv(row[3]*16,-row[4]*16)
                local dx,dy=x-a,y-b
                local thick=row[5]
                local width=pass==1 and (thick and 4 or 2.5) or (thick and 2 or 1)
                local color=pass==1 and rgb(27,51,70) or thick and rgb(208,228,232) or rgb(137,171,194)
                local line=rect(m,"Lane",(a+x)/2,(b+y)/2,math.sqrt(dx*dx+dy*dy)+width/2,width,color)
                line.AnchorPoint=Vector2.new(.5,.5)
                line.Rotation=math.deg(math.atan2(dy,dx))
            end
        end
        local left,top=uv(arena[1],arena[4])
        local right,bottom=uv(arena[3],arena[2])
        rect(m,"Duel court",left,top,right-left,bottom-top,rgb(88,127,150))
        for t,key in {"LightTel_Copy","DarkTel_Copy"} do
            local px,py=uv(layout.center(layout.regions[key]))
            rect(m,"Arrival",px-1.5,py-1.5,3,3,U.team[t]).ZIndex=4
        end
        for _,g in layout.gates do
            local px,py=uv(layout.center(layout.regions[g[2]]))
            local mark=rect(m,"Portal",px-2,py-2,4,4,U.team[g[1]])
            mark.Rotation=45
            mark.ZIndex=4
        end
    end
    local towers=require(script.Parent.TowerProfiles)
    function chart.beacon(dot,a,own)
        local base=a.code=="hhou" or a.code=="uzig"
        local tower=a.building and towers[a.code]
        local kind=own and "Focus" or base and "Keep" or tower and "Turret" or a.hero and "Hero" or "Dot"
        local color=U.team[a.t] or U.muted
        local d=own and 11 or base and 10 or a.hero and 7 or tower and 6 or 3
        local edge=dot:FindFirstChildOfClass("UIStroke")
        if not edge and kind~="Dot" then edge=U.stroke(dot,U.ink,1) end
        if edge then
            edge.Enabled=kind~="Dot"
            edge.Color=own and U.text or rgb(8,19,33)
            edge.Thickness=own and 2 or 1
        end
        local mark=dot:FindFirstChild("Mark")
        if not mark and (base or tower or own) then
            mark=rect(dot,"Mark",0,0,1,1,U.ink)
        end
        if mark then
            mark.Visible=own or base or (tower~=nil and tower~=false)
            mark.ZIndex=own and 7 or base and 5 or 4
            mark.Size=px(own and 4 or base and 4 or 2,own and 4 or base and 6 or 3)
            mark.Position=px(own and 3.5 or base and 3 or 2,own and 3.5 or base and 4 or 0)
            mark.BackgroundColor3=own and U.ink or base and rgb(26,37,52) or rgb(11,31,54)
        end
        dot.BackgroundColor3=color
        dot.ZIndex=own and 7 or a.hero and 6 or base and 5 or tower and 4 or a.building and 2 or 3
        return d
    end
end
local function makeMap(p,x,y,size)
	local m=button(p,"",x,y,size,size,function() end,U.ink)
	m.Name="TacticalMap"
	m.AutoButtonColor=false
	local function uv(a,b)
		local x,y=chart.project(a,b)
		return x*size,y*size
	end
	chart.paint(m,size,uv)
	m.Activated:Connect(function(obj)
		if not obj or m.AbsoluteSize.X<=0 then return end
		local pos=obj.Position
        if ui.touchPage then pos=Vector2.new(pos.X,pos.Y)-guiService:GetGuiInset() end
		local u=(pos.X-m.AbsolutePosition.X)/m.AbsoluteSize.X
		local v=(pos.Y-m.AbsolutePosition.Y)/m.AbsoluteSize.Y
		if u<0 or u>1 or v<0 or v>1 then return end
		local mx,my=chart.unproject(u,v)
		if not mx then return end
		if ui.pingUntil and os.clock()<ui.pingUntil and view=="fight" and S.self then
			ui.pingUntil=nil
			send("ping",mx,my,S.self.uid,S.time)
		else focus(mx,my) end
	end)
	ui.map,ui.mapCoords,ui.dots,ui.mapCorners=m,uv,{},{}
	ui.ping=label(m,"!",0,0,24,24,22,U.ink,U.bold)
	ui.ping.BackgroundTransparency=0
	ui.ping.BackgroundColor3=U.sun
	ui.ping.ZIndex=8
	ui.ping.Visible=false
	U.round(ui.ping,12)
	U.stroke(ui.ping,U.ink,2)
	ui.mapSize=size
end
function Hud.teamPing(x,y)
	if view~="fight" or not ui.map then return end
	local a,b=ui.mapCoords(x,y)
	ui.ping.Position=px(clamp(a-12,0,ui.mapSize-24),clamp(b-12,0,ui.mapSize-24))
	ui.ping.Visible=true
	ui.clearPing=os.clock()+3
end
local function updateMap(u)
	if ui.clearPing and os.clock()>=ui.clearPing then ui.ping.Visible=false ui.clearPing=nil end
	local dots=ui.dots
	local i=0
	for _,a in ipairs(S.units or defaultList) do
		if (a.hp or 1)>0 and (a.hero or a.building or a.t~=0) then
			i+=1
			local dot=dots[i]
			if not dot then
				dot=rect(ui.map,"Beacon",0,0,4,4,U.text)
				dots[i]=dot
			end
			local own=a.uid==u.uid
			local x,y=ui.mapCoords(a.x,a.y)
			local d=chart.beacon(dot,a,own)
			dot.Visible=true
			dot.Size=px(d,d)
			dot.Position=px(x-d/2,y-d/2)
			-- Beacons are reused across snapshots, including for non-heroes.
			local sunHero=a.hero and a.t==1
			local corner=ui.mapCorners[i]
			if sunHero and not corner then
				U.round(dot,d/2)
				ui.mapCorners[i]=dot.UICorner
			elseif corner then
				corner.CornerRadius=UDim.new(0,sunHero and d/2 or 0)
			end
			dot.Rotation=a.hero and not sunHero and 45 or 0
		end
	end
	for j=i+1,#dots do dots[j].Visible=false end
end

local function meter(p,x,y,w,h,col,resource)
	local m=rect(p,"Meter",x,y,w,h)
	local fill=Crown.meter(m,w,h,col)
	local icon=resource and w>=h+111 and min(21,h*.74) or 0
	if icon>0 then Crown.mark(m,resource,h/2,h/2,icon,U.text) end
	local left=icon>0 and h or 2
	local txt=resource and legend(m,"",left,0,w-left-3,h,max(13,math.ceil(h*.66)),U.text)
	if txt then
        txt.Name=resource.."Value"
        txt.TextStrokeColor3=coal
        txt.TextStrokeTransparency=.28
    end
	return function(value,capacity)
		fill.Size=px((w-4)*clamp(value/max(capacity,1),0,1),h-4)
		if txt then txt.Text=resource.." "..math.ceil(max(value,0)).."/"..math.ceil(capacity) end
	end,m
end
local tooltip
local function skillData(u,i)
	local id=at(u.abilityCodes,i)
	local o=id and spells[id]
	if not o or not o.max or not o.req then return nil,0,false end
	local level=at(u.skills,i)
	local needed=o and o.req+2*(level or 0)
	local canLearn=o and level~=nil and u.hero and not u.selecting and not S.warmup and S.phase=="fight"
		and not o.innate and level<o.max and (u.skillPoints or 0)>0 and u.level>=needed
	return o,level or 0,canLearn,needed
end
local function rankUp(i,id)
	local u=S and S.self
	if not u or Hud.blocked() or at(u.abilityCodes,i)~=id then return end
	local _,_,ok=skillData(u,i)
	if not ok then return end
	local lock=ui.learning
	if lock and lock.points==u.skillPoints and os.clock()<lock.untilAt then return end
	ui.learning={points=u.skillPoints,untilAt=os.clock()+.65}
	send("learn",i)
end
local function details(i)
	ui.skillUntil=os.clock()+3.5
	ui.skillInfo=i
	hover=nil
	tooltip()
end
local function targetSkill(i,id)
    local u=S and S.self
    if not u or not u.alive or modal or S.phase~="fight" or at(u.abilityCodes,i)~=id then return end
    if (at(u.skills,i) or 0)<1 then details(i) return end
    ui.skillInfo=nil
    hover=nil
    aim("cast",i)
end
local function activate(action,i)
	local u=S and S.self
	if not u or S.phase~="fight" then return end
	local id=action=="cast" and at(u.abilityCodes,i)
    local selfCast=SkillIntent.selfDefault(id)
    if armed==action and slot==i and not selfCast then aim(nil); return end
	if action=="cast" then
		local o,lv=skillData(u,i)
		if not o then return end
		if lv==0 or o.target=="passive" then
			if not hover or hover[1]~="cast" or hover[2]~=i then details(i) end
			return
		end
	    if selfCast then
            if not u.alive then return end
            ui.skillInfo=nil
            hover=nil
            aim(nil)
            send("cast",i,u.x,u.y,u.uid)
            return
        end
    elseif at(u.items,i) and isPassiveItem(at(u.items,i).code) then
		show("bag")
		return
	elseif not at(u.items,i) then
		show("shop")
		return
	end
	ui.skillInfo=nil
	aim(action,i)
end
local function crossbar(p,x,y,d,actionName,i)
	local skill=actionName=="cast"
	local held=false
	local b=well(p,actionName..i,x,y,d,d,steel,function()
		if not held then activate(actionName,i) end
	end)
	local theme=ui.theme
	local tagSize=skill and clamp(d*.27,14,20) or clamp(d*.24,12,15)
	if not skill then
		-- Dark recessed sockets keep items distinct from the illuminated spells.
		U.round(rect(b,"Socket",2,2,d-4,d-4,coal),4)
		Crown.mark(b,"Bag",d*.5,(d-tagSize)*.5,d-tagSize-4,rgb(40,60,82))
	end
	local art=rect(b,"Art",0,0,d,d)
	local shade=U.round(rect(b,"Cooldown",0,0,d,d,coal),6)
	if not skill then b.MouseButton2Click:Connect(function() if not modal and (not hudTap or hudTap()) then show("bag") end end) end
	local timer=skill and Crown.timer(b,d)
	local tagWidth=skill and tagSize+3 or d-4
	local tag=U.round(rect(b,"Key",skill and 1 or 2,d-tagSize-1,tagWidth,tagSize,coal),3)
	if skill then U.stroke(tag,theme.edge,1.5) end
	legend(tag,skill and keySlots[i] or input.KeyboardEnabled and "Shift+"..i or tostring(i),1,0,tagWidth-2,tagSize,skill and 16 or 12,U.text)
	local count=legend(b,"",1,1,d-2,skill and min(d*.29,18) or tagSize,15,U.text)
	count.Name="SlotState"
	count.BackgroundColor3=coal
	count.ZIndex=2
	U.round(count,3)
	local cue=b.UIStroke
	if skill then
		b.MouseButton2Click:Connect(function()
			if not S.self or modal or (hudTap and not hudTap()) then return end
			local u=S.self
			local id=at(u.abilityCodes,i)
			if SkillIntent.selfDefault(id) then
                targetSkill(i,id)
            elseif u.warCrySlot==i then
				send("warCryAuto",not u.autoWarCry)
			elseif (id=="AHca" or id=="AHfa") and (at(u.skills,i) or 0)>0 then
				activate("cast",i)
			end
		end)
	end
	local last,icon,deadline,duration
	local function enter()
		if not input.MouseEnabled then return end
		ui.skillInfo=nil
		hover={actionName,i}
		if skill then tooltip() end
	end
	local function leave()
		if hover and hover[1]==actionName and hover[2]==i then hover=nil end
		if skill then tooltip() end
	end
	b.MouseEnter:Connect(enter)
	b.MouseLeave:Connect(leave)
	local learn
	if skill then
		-- A sibling above the slot owns its own press. It cannot bubble to cast.
		local size=ui.touchFactor and 44 or input.TouchEnabled and 36 or clamp(d*.39,23,29)
		local left=ui.touchFactor and x+(d-size)/2 or input.TouchEnabled and x+d-size+1 or x+d-size
		local top=ui.touchFactor and -46 or y+d-size
		learn=button(p,"+",left,top,size,size,function() rankUp(i,last) end,gold,coal,25)
		learn.Name="RankUp"..i
		learn.Caption.Font=Enum.Font.GothamBold
		learn.ZIndex=5
		learn.Visible=false
		learn.MouseEnter:Connect(enter)
		learn.MouseLeave:Connect(leave)
		b.InputBegan:Connect(function(event)
			if event.UserInputType==Enum.UserInputType.Touch or event.UserInputType==Enum.UserInputType.MouseButton1 then held=false end
		end)
		b.TouchLongPress:Connect(function(_,phase)
			if phase==Enum.UserInputState.Begin and not Hud.blocked() then
				held=true
				details(i)
			end
		end)
	end
	return function(u)
		local it=at(u.items,i)
		local id=skill and at(u.abilityCodes,i) or (not skill and it and it.code)
		if id~=last then
			if icon then icon:Destroy() end
			icon=id and (not skill and Art.item(art,id) or Icons.draw(art,skill and "skill" or "item",id,0,0,d,d))
			last=id
			deadline,duration=nil,nil
		end
		local cd=id and at(if skill then u.cds else u.itemCds,i) or 0
		local remaining=cd-S.time
		local cooling=remaining>0
		local locked,passive,ready=false,not skill and id and isPassiveItem(id) or false,false
		if skill then
			local ability,lv,canLearn=skillData(u,i)
			-- Freeze the rank duration for this deadline even if the hero later learns a rank.
			if deadline~=cd then
				deadline=cd
				duration=ability and (at(ability.cdRanks,lv) or ability.cd)
				if id=="AEme" and u.code=="EC14" then duration=150 end
			end
			timer(remaining,duration)
			passive=ability and ability.target=="passive"
			learn.Visible=canLearn==true
			locked=lv==0
			ready=canLearn
		end
		-- The last second uses tenths, rounded up so a live deadline never reads zero.
		local countdown
		if cooling then
			countdown=remaining<1 and string.format("%.1fs",math.ceil(remaining*10)/10) or math.ceil(remaining).."s"
		end
		count.Position=cooling and px(d*.14,d*.33) or px(1,1)
		count.Size=cooling and px(d*.72,d*.33) or px(d-2,skill and min(d*.25,17) or tagSize)
		count.UITextSizeConstraint.MaxTextSize=cooling and 21 or skill and 14 or 15
		shade.Visible=cooling or locked
		-- Show only toggles confirmed in the personal snapshot.
		local active=skill and id and u.alive and (u.arrows==id or (id=="AEim" and u.burn))
		local cry=skill and u.warCrySlot==i
		local auto=skill and not locked and u.alive and not cooling and (cry or id=="AHca" or id=="AHfa")
		if cry then active=u.alive and u.autoWarCry end
		count.BackgroundTransparency=(locked or cooling or active or auto or passive) and .12 or 1
		count.TextColor3=locked and (ready and gold or ice) or cooling and U.text or passive and ice or active and U.mint or U.text
		count.BackgroundColor3=cooling and rgb(24,53,86) or active and rgb(8,56,58) or coal
		shade.BackgroundTransparency=cooling and .34 or ready and .94 or .62
		count.Text=locked and (ready and "LEARN" or "LOCKED") or countdown or passive and (skill and "PASSIVE" or "AUTO") or auto and (active and "AUTO" or "OFF") or active and "ON" or (not skill and it and (it.charges or 0)>0 and "×"..it.charges or skill and input.TouchEnabled and SkillIntent.selfDefault(id) and "Hold: aim" or "")
		local selected=armed==actionName and slot==i
		cue.Color=selected and U.frost or active and U.mint or ready and theme.edge or cooling and ice or skill and theme.shadow or steel
		cue.Thickness=(selected or active or ready) and 2.5 or 1
        if skill and ((u.duelAuto and u.duelAuto[id]) or (cry and u.autoWarCry) or u.arrows==id and id) then
            cue.Color=gold
            cue.Thickness=3
        end
	end
end
-- Standard weapon roll before hit modifiers. The server owns the effective stats.
local function weaponRoll(u)
	local d=C.units[u.code]
	if not d or not u.damage then return "—" end
	if not d.dice or not d.sides or d.sides<1 or d.dice==0 then return fmt(u.damage) end
	return fmt(u.damage+d.dice).."–"..fmt(u.damage+d.dice*d.sides)
end
-- Unmodified, current-level reference from Engine.recalc. The owner snapshot
-- supplies the effective values, including caps, passives, tomes and timed effects.
local function baseStats(u)
	local d=C.units[u.code]
	local base={code=u.code}
	for _,k in {"str","agi","int"} do
		base[k]=floor((d[k] or 0)+(u.level-1)*(d[k.."Gain"] or 0)+.00001)
	end
	base.damage=(d.damage or 0)+(base[d.primary] or 0)
	base.armor=(d.armor or 0)+base.agi*.3-2
	return base
end
local function signed(l,text,n)
	l.RichText=true
	local delta=math.round(n*100)/100
	local color=delta>0 and "#86FF99" or "#FF948D"
	local change=delta==0 and "" or ' <font color="'..color..'">'..(delta>0 and "+" or "")..delta.."</font>"
	l.Text=text..change
end
local function layout(w,h,portrait,touch)
	local stacked=portrait or w<900
	local height=stacked and 164 or clamp(floor(h*.235),touch and 176 or 166,194)
	local lower=stacked and (touch and 194 or 172) or height
	local total=stacked and height+lower or height
	local mw=floor(w*(stacked and .30 or .167))
	local hero=floor(w*(stacked and .32 or .244))
	local bag=floor(w*(stacked and .27 or .106))
	local commands=stacked and w-bag or floor(w*.286)
	local stats=w-mw-hero-(stacked and 0 or bag+commands)
	return {stacked=stacked,y=h-total,h=height,total=total,mw=mw,hero=hero,stats=stats,
		bag=bag,commands=commands,lower=lower,second=stacked and height or 0}
end
local function identity(root,x,w,h)
	local t=ui.theme
	local p=rect(root,"Identity",x+7,10,w-16,h-18)
	w-=16 h-=18
	local touch=input.TouchEnabled
    local primaryX=touch and floor(w*.44) or 0
    local name=legend(p,"",0,0,touch and primaryX-5 or w,touch and 44 or h*.155,touch and 19 or 24,t.light)
	name.Font=Enum.Font.Merriweather
    local primary=button(p,"",primaryX,touch and 0 or h*.165,w-primaryX,touch and 44 or h*.165,function()
		if S.self then explain(S.self.code,S.self.range) end
	end,t.field,t.light,16)
	primary.Caption.Font=Enum.Font.GothamBold
	primary.Caption.UIStroke.Enabled=false
	primary.UIStroke.Color=t.steel
	primary.UICorner.CornerRadius=UDim.new(0,3)
	hintFor(primary,"Attributes","View your primary attribute, weapon type and spell rules.")
	local split=floor(w*.56)
	rect(p,"Rule",split,h*.36,1,h*.35,t.steel)
	local colors={STR=rgb(255,139,110),AGI=rgb(123,245,186),INT=rgb(146,191,255)}
	local function stat(k,x,y,width,height)
		-- Prioritize numeric width for base values and signed modifiers.
        local icon=width>=108 and min(height-2,width*.145,19) or 0
		local tint=colors[k] or t.light
        if icon>0 then Crown.mark(p,k,x+icon/2,y+height/2,icon,tint) end
        local start=icon>0 and icon+3 or 0
		local labelWidth=min(k=="Armor" and 43 or 31,(width-start)*(k=="ATK" and .30 or .4))
		legend(p,k,x+start,y,labelWidth,height,14,tint,"left")
		return legend(p,"",x+start+labelWidth,y,width-start-labelWidth,height,17,U.text,"right")
	end
	local row=h*.13
    local top=h*.345
    local atk=stat("ATK",0,top,split-6,row)
    local armor=stat("Armor",0,top+row,split-6,row)
    local interval=legend(p,"",0,top+2*row,split-6,row,15,t.light,"left")
    interval.Name="AttackInterval"
    local attrs={}
    for i,k in {"str","agi","int"} do
        attrs[k]=stat(string.upper(k),split+6,top+(i-1)*row,w-split-6,row)
    end
    local effects=legend(p,"",0,h*.735,w,h*.125,15,U.text)
    effects.Name="CombatStats"
    rect(p,"Rule",0,h*.865,w,1,t.steel)
    ui.status=legend(p,"",0,h*.875,w,h*.125,15,t.light)
    ui.identity=function(u)
		name.Text=nameOf(u.code)
		primary.Caption.Text="Primary: "..primaryText(C.units[u.code]).."  [?]"
		local base=baseStats(u)
		signed(atk,weaponRoll(base),u.damage-base.damage)
		signed(armor,fmt(base.armor),u.armor-base.armor)
		-- Owner snapshot, seconds per ordinary swing. Never display a next-hit countdown.
		local seconds=u.cooldown
		local value=type(seconds)=="number" and seconds>0 and seconds<math.huge and string.format("%.2fs",seconds) or "—"
		interval.Text=value.." / attack"
        -- Only the authoritative owner snapshot knows current slows, crit
        -- eligibility and whether a lifesteal effect actually applies.
        local crit=u.critPercent and fmt(u.critPercent).."%" or "—"
        local speed=u.moveSpeed and fmt(u.moveSpeed) or "—"
        local steal=u.lifeSteal and u.lifeSteal>0 and (w<245 and "   Leech " or "   Life steal ")..fmt(u.lifeSteal).."%" or ""
        effects.Text="Crit "..crit.."   Move "..speed..steal
		for key,l in attrs do signed(l,fmt(base[key]),u[key]-base[key]) end
	end
end
local function commandCard(root,x,y,w,h,touchRack)
	local p=rect(root,"Commands",x+10,y+(touchRack and compactHUD and 4 or 10),w-21,h-19)
	w-=21 h-=19
	local step=(w+6)/4
	local row=touchRack and 44 or input.TouchEnabled and 43 or floor((h-12)*.25)
	local artHeight=touchRack and -6 or h-2*row-12
	local function command(i,title,kind,help)
		local wide=i>4
		local col=wide and (i-5)*2 or i-1
		local width=step*(wide and 2 or 1)-6
		local b=well(p,kind,col*step,artHeight+6+(wide and row+6 or 0),width,row,steel,function()
			if not S.self or not S.self.alive or modal then return end
			if kind=="stop" then aim(nil) send("stop")
			elseif kind=="hold" then aim(nil) send("hold",0,0,S.self.uid,S.time)
			elseif armed==kind then aim(nil)
			else aim(kind) end
		end)
		local t=ui.theme
		Crown.key(b,width,row,t,kind=="attack")
		local d=min(row*.63,23)
		local tint=kind=="attack" and t.light or ice
		b.Caption.Text=title
		b.Caption.UITextSizeConstraint.MaxTextSize=15
		if kind=="stop" then
			b.Caption.TextWrapped=true
			local left=width>=78 and 26 or 2
			if left>2 then Crown.mark(b,kind,14,row*.5,21,tint) end
			b.Caption.Position=px(left,0)
			b.Caption.Size=px(width-left-2,row-1)
		elseif wide or width>=86 then
			local x=wide and (width<160 and 15 or width*.12) or width*.17
			Crown.mark(b,kind,x,row*.48,d,tint)
			b.Caption.Position=px(x+d*.52,1)
			b.Caption.Size=px(width-x-d*.52-4,row-3)
			b.Caption.TextWrapped=wide and width<156
		else
			Crown.mark(b,kind,width/2,row*.29,row*.5,tint)
			b.Caption.Position=px(1,row*.51)
			b.Caption.Size=px(width-2,row*.46)
		end
		hintFor(b,title,help)
		return b.UIStroke,b
	end
	local move=command(1,"Move","move","Choose ground to walk there. WASD also moves your hero.")
	local stop=command(2,touchRack and "Stop" or "Cancel Order","stop","Stop the current move or attack (Q). Idle heroes can still attack nearby foes.")
	local hold=command(3,"Defend","hold","Stay in position and attack enemies within range without chasing.")
	local attack=command(4,"Attack","attack","Choose an enemy to pursue and attack repeatedly.")
	local advance=command(5,touchRack and "Attack move" or "Attack Along Path","advance","Choose ground. Fight enemies on the way, then resume moving.")
	local points=well(p,"SkillPoints",2*step,artHeight+row+12,2*step-6,row,steel)
	local available=legend(points,"",4,0,2*step-14,row,15,ui.theme.light)
	ui.dock=rect(p,"Skills",0,0,w,max(1,artHeight))
	ui.hotX,ui.hotWidth,ui.dockHeight=0,w,artHeight
	ui.hotOrigin=x+10
	ui.actives={}
	ui.orders=function(u)
		ui.identity(u)
		local mode=u.orderMode
		available.Text=(touchRack and "Points  " or "Skill points  ")..fmt(u.skillPoints)
		points.UIStroke.Color=u.skillPoints>0 and ui.theme.edge or steel
		hold.Color=mode=="hold" and U.mint or steel
		advance.Color=armed=="advance" and ice or mode=="advance" and U.mint or steel
		move.Color=armed=="move" and ice or (not mode and u.manual and not u.target) and U.mint or steel
		attack.Color=armed=="attack" and ice or (not mode and u.manual and u.target~=nil) and U.mint or steel
		local state=not u.alive and "Fallen" or armed=="move" and "Choose ground" or armed=="attack" and "Choose enemy"
			or armed=="advance" and "Choose destination" or armed and "Targeting"
			or mode=="hold" and "Defending" or mode=="advance" and "Attack Along Path" or u.manual and (u.target and "Attacking" or "Moving")
			or u.target and "Auto attack" or "Idle"
		ui.status.Text="Status   •   "..state
	end
end
local function heroBlock(root,x,w,h,stacked,touchRack)
	local d=touchRack and (compactHUD and 44 or 48) or stacked and 73 or min(h-25,floor(w*.435))
	local left=x+(stacked and (w-d)/2 or 12)
	local top=stacked and 11 or (h-d)/2+1
	local hero=well(root,"Focus",left,top,d,d,gold,function() cameraAction("follow") end)
	hintFor(hero,"Follow hero","Center the camera on your hero (Space).")
	Crown.portrait(hero,d,ui.theme)
	ui.art=rect(hero,"Portrait",0,0,d,d)
	ui.heroSize=d
	local loss=legend(hero,"",3,3,d-6,20,16,U.rose)
	loss.BackgroundColor3,loss.BackgroundTransparency=coal,.12
	loss.Visible,loss.Active,loss.ZIndex=false,false,4
	U.round(loss,4)
	-- Match Impact.health's hero loss threshold. Snapshot deltas cannot identify individual hits.
	local uid,code,capacity,hp,last,untilTime
	ui.showLoss=function(u,now)
		local same=uid==u.uid and code==u.code and capacity==u.maxHp and hp and u.alive
		if not same or now<last or now-last>.375 then
			untilTime=nil
		elseif now>last and hp-u.hp>=.035*u.maxHp and u.maxHp>0 then
			loss.Text="−"..math.round(hp-u.hp).." HP"
			untilTime=now+.65
		end
		loss.Visible=untilTime~=nil and now<untilTime
		uid,code,capacity,hp,last=u.uid,u.code,u.maxHp,u.alive and u.hp,now
	end
	ui.loss=loss
	local badge=(stacked or touchRack) and 24 or 34
	local rank=well(hero,"Level",(d-badge)/2,d-badge+5,badge,badge,ui.theme.edge)
	rank.ZIndex=3
	rank.UICorner.CornerRadius=UDim.new(0,badge/2)
	rank.UIStroke.Thickness=2
	ui.level=legend(rank,"",0,0,badge,badge,20,ui.theme.light)
	local start=stacked and x+8 or left+d+11
	local width=x+w-start-8
	local bh=touchRack and (compactHUD and 16 or 19) or stacked and 19 or clamp(floor(h*.17),23,32)
	local stride=touchRack and (compactHUD and 17 or 20) or stacked and 23 or bh+11
	local y=stacked and 93 or floor((h-2*stride-bh)/2)
	ui.hp=meter(root,start,y,width,bh,rgb(28,167,80),"HP")
	ui.mp=meter(root,start,y+stride,width,bh,rgb(19,125,227),"MP")
	ui.xp,ui.xpTrack=meter(root,start,y+2*stride,width,bh,ui.theme.edge:Lerp(coal,.40))
	ui.xpLabel=legend(root,"",start,y+2*stride,width,bh,15,U.text)
	ui.xpLabel.TextStrokeColor3=coal
	ui.xpLabel.TextStrokeTransparency=.65
	ui.xpMax=legend(root,"XP MAX",start,y+2*stride,width,bh,16,ui.theme.light)
end
local function mapBlock(root,w,h)
	local size=min(h-34,w-72)
	local x=floor((w-47-size)/2)
	local y=(h-size)/2+1
	local frame=rect(root,"MapFrame",x-6,y-6,size+12,size+12)
	Crown.frame(frame,size+12,size+12,ui.theme)
	makeMap(frame,6,6,size)
	local function key(i,title,text,cb)
		local step=(h-17)/3
		local b=well(root,title,w-51,12+(i-1)*step,43,step-5,steel,cb)
		Crown.key(b,43,step-5,ui.theme)
		local size=title=="Bag" and min(32,(step-5)*.54) or 20
		Crown.mark(b,title,21.5,(step-5)*(title=="Bag" and .30 or .32),size,ui.theme.light)
		b.Caption.Text=title
		b.Caption.Position=px(1,(step-5)*.56)
		b.Caption.Size=px(41,(step-5)*.41)
		b.Caption.UITextSizeConstraint.MaxTextSize=14
		hintFor(b,title,text)
	end
	key(1,"Hero","Follow your hero (Space).",function() cameraAction("follow") end)
	key(2,"Ping","Tap a map point to signal your team.",function()
		if armed then aim(nil) end
		ui.pingUntil=os.clock()+6
		refresh()
	end)
	key(3,"Bag","Review, use or sell inventory items.",function() show("bag") end)
end
local function bagBlock(root,x,y,w,h)
	local p=rect(root,"Inventory",x,y,w,h)
	local manage=button(p,input.KeyboardEnabled and "BAG / SELL [I]" or "BAG / SELL",8,9,w-16,17,function() show("bag") end,ui.theme.field,ui.theme.light,13)
	manage.Caption.Font=Enum.Font.GothamBold
	manage.Caption.UIStroke.Enabled=false
	-- Keep the same panel and header. Use three-pixel gutters between square slots.
	local gap=3
	local d=floor(min((w-16-gap)/2,(h-34-2*gap)/3))
	local origin=(w-2*d-gap)/2
	ui.items={}
	for i=1,6 do
		ui.items[i]=crossbar(p,origin+((i-1)%2)*(d+gap),27+floor((i-1)/2)*(d+gap),d,"use",i)
	end
end
local function releaseFace()
	if ui.lookFace then ui.lookFace:Destroy() ui.lookFace=nil end
end
local function clearInspection()
	if not detail then return end
	detail=nil
	releaseFace()
	if ui.inspect then ui.inspect.Visible=false end
	send("inspect",0)
end
local towerProfiles=require(script.Parent:WaitForChild("TowerProfiles"))
local function makeInspection(y)
	local w=min(390,W-24)
	local f=well(layer,"UnitInspector",12,y,w,122,ui.theme.edge)
	f.Active,f.Visible,f.ZIndex=true,false,4
	ui.inspect=f
	local close=well(f,"Dismiss",w-49,5,44,44,steel,clearInspection)
	close.Caption.Text="×"
	local inset=94
	if input.TouchEnabled then
		local scale=Instance.new("UIScale")
		scale.Scale=min(1/hudScale,(W-24)/w)
		scale.Parent=f
	end
	local track=rect(f,"Health",9,93,76,5,coal)
	local health=rect(track,"Remaining",0,0,76,5,U.mint)
	local title=legend(f,"",inset,4,w-inset-55,24,18,U.text,"left")
	local role=legend(f,"",inset,28,w-inset-55,20,14,ui.theme.light,"left")
	local life=legend(f,"",inset,52,w-inset-10,21,16,U.mint,"left")
	local weapon=legend(f,"",inset,74,w-inset-10,21,16,U.text,"left")
	local defense=legend(f,"",inset,95,w-inset-10,21,15,U.frost,"left")
	ui.drawInspection=function(a,v)
		local d=C.units[a.code]
		if not ui.lookFace then ui.lookFace=portrait(f,a.code,a.t,7,9,80) end
		local fraction=clamp(v.hp/max(1,v.maxHp),0,1)
		health.Size=px(76*fraction,5)
		health.BackgroundColor3=fraction<.25 and U.rose or U.mint
		title.Text=nameOf(a.code)
		local kind=a.hero and "Hero" or a.building and (towerProfiles[a.code] and "Tower" or "Building") or "Troop"
		local primary=a.hero and d and d.hero and attr[d.primary]
		role.Text=(teamNames[a.t] or "Neutral").."  /  "..kind..(a.building and "" or " Lv "..a.level)
			..(primary and "  /  "..primary or "")
		life.Text="HP "..math.ceil(v.hp).."/"..fmt(v.maxHp)..(v.mp and "     MP "..floor(v.mp).."/"..fmt(v.maxMp) or "")
		weapon.Text=v.range and ("ATK "..fmt(v.low)..(v.high~=v.low and "–"..fmt(v.high) or "").."     Range "..fmt(v.range)) or ""
		if v.range and (detail.lastStrike or 0)>S.time then weapon.Text=weapon.Text.."   • Strike" end
		defense.Text="Armor "..fmt(v.armor)..(d and d.attackType and v.range and "     Type "..d.attackType or "")
		if d and d.heroOnly and v.range then defense.Text=defense.Text.." • Heroes only" end
		defense.Position=px(inset,v.range and 95 or 74)
		f.Size=px(w,v.range and 122 or 101)
		f.Visible=true
	end
end
local function updateInspection()
	if not detail then return end
	local me=S.self
	local row=S.inspection
	local a
	for _,v in ipairs(S.units) do
		if v.uid==detail.actor.uid then a=v break end
	end
	if not me.alive or modal or armed or ui.menu.Visible or ui.help or not a
		or a.hp<=0 or a.code~=detail.actor.code or a.t~=detail.actor.t then clearInspection() return end
	-- This is the animation counter already in Frame, not confirmation of damage.
	if a.strike~=detail.actor.strike then detail.lastStrike=S.time+.5 end
	detail.actor=a
	if row and row.uid==a.uid and row.seq==detail.seq then
		detail.expiry=os.clock()+1
		ui.drawInspection(a,row)
	elseif ui.inspect.Visible then clearInspection() end
end
local function duelToggle(id)
    local u=S and S.self
    local flags=u and u.duelAuto
    if not flags or flags[id]==nil or modal or ui.help or ui.menu.Visible then return end
    send("duelAuto",id,not flags[id],u.uid,S.duelEnd)
end
local function duelControls(center,y)
    local buttons={}
    ui.drawAuto=function(u)
        local flags=u.duelAuto
        local ids={}
        if flags and not modal and not ui.help and not ui.menu.Visible and not armed and not ui.skillInfo and not hover then
            table.insert(ids,{id="attack",title="Attack [T]"})
            for i=1,6 do
                local id=at(u.abilityCodes,i)
                if id and flags[id]~=nil then table.insert(ids,{id=id,title=spells[id].name..(input.TouchEnabled and "" or " Ctrl+"..i)}) end
            end
        end
        local w=min(138,(W-16)/max(1,#ids))
        for n,item in ids do
            local b=buttons[n]
            if not b then
                b=button(layer,"",0,y,100,44,function() duelToggle(buttons[n].Name) end,U.ink,gold,14)
                buttons[n]=b
            end
            b.Name=item.id
            b.Visible=true
            b.Size=px(w-4,44)
            b.Position=px(center+(n-1-#ids/2)*w,y)
            local on=flags[item.id]
            b.Caption.TextColor3=on and gold or U.muted
            b.Caption.Text=item.title.."\n"..(not on and "Auto OFF" or (u.hiddenUntil or 0)>S.time and "Auto paused" or "Auto ON")
        end
        for n=#ids+1,#buttons do buttons[n].Visible=false end
    end
end
-- One shared rack. Swapping views never recreates a slot or changes order intent.
local function touchConsole(previous)
    local g=require(script.Parent.TouchLayout)(W*hudScale,H*hudScale,compactHUD)
    local row=g.height-g.top
    local baseWidth=compactHUD and g.left or g.width
    local baseHeight=compactHUD and row or g.height
    local k=g.scale/hudScale
    local y=H-g.height*k
    local root=rect(layer,"BattleConsole",0,y,baseWidth,baseHeight,coal)
    root.Active=true
    local current
    ui.rebuildConsole=function()
        -- Preserve hire targeting, inspections, server state and open page.
        root:Destroy()
        ui.heroCode,ui.portrait,ui.hotbar,ui.skillCount=nil,nil,nil,nil
        ui.ordersY=touchConsole(current)
        refresh()
    end
    local scale=Instance.new("UIScale")
    scale.Scale=k
    scale.Parent=root
    U.shade(root,rgb(34,61,83),coal)
    rect(root,"Rim",0,0,baseWidth,2,ui.theme.edge)
    heroBlock(root,0,g.left,row-46,false,true)
    local pages,tabs={},{}
    local function surface(name,height)
        local top=g.height-height
        if height>row and g.top>0 then top=-height end
        local frame=rect(root,name,g.x,top,g.rack,height,coal)
        frame.Active=true
        pages[name]=frame
        return frame
    end
    local orders=surface("Orders",row)
    commandCard(orders,0,0,g.rack,row,true)
    local skills=surface("Skills",row)
    ui.dock.Parent=skills
    ui.dock.Position=px(3,compactHUD and 49 or 50)
    local slotHeight=compactHUD and 48 or 56
    ui.dock.Size=px(g.rack-6,slotHeight)
    ui.hotWidth,ui.dockHeight,ui.hotOrigin=g.rack-6,slotHeight,(g.x+3)*k
    ui.touchFactor=k
    ui.expandedHeight=g.top>0 and 182 or 182-row
    local bag=surface("Bag",row)
    local manage=button(bag,"Inventory  /  Move & sell",5,4,g.rack-10,44,function() show("bag") end,navy,gold,16)
    ui.items={}
    for i=1,6 do
        ui.items[i]=crossbar(bag,3+(i-.5)*g.stride-g.slot/2,compactHUD and 51 or 52,g.slot,"use",i)
    end
    local stats=surface("Stats",182)
    identity(stats,0,g.rack,182)
    local map=surface("Map",182)
    mapBlock(map,g.rack,182)
    ui.touchPages=pages
    local function selectPage(name)
        current=name
        for key,frame in pairs(pages) do frame.Visible=key==name end
        for key,b in pairs(tabs) do
            b.Caption.Text=key==name and "‹ Skills" or key
            b.BackgroundColor3=key==name and gold or navy
            b.Caption.TextColor3=key==name and U.ink or U.text
        end
    end
    for i,name in ipairs({"Orders","Bag","Stats","Map"}) do
        local b=button(root,name,4+(i-1)*g.tab,row-47,g.tab-4,44,function()
            ui.pingUntil=nil
            details(nil)
            selectPage(current==name and "Skills" or name)
        end,navy,U.text,15)
        b.Caption.Font=Enum.Font.GothamBold
        b.UIStroke.Color=steel
        tabs[name]=b
    end
    selectPage(previous or "Skills")
    -- Count sparse slots, including string keys from snapshots.
    local lastSlots
    ui.touchPage=function(pinging)
        local used=0
        for i=1,6 do if at(S.self.items,i) then used+=1 end end
        if lastSlots~=used then
            lastSlots=used
            manage.Caption.Text="Inventory   "..used.."/6   •   Move & sell"
            manage.UIStroke.Color=used==6 and gold or steel
        end
        if pinging and current~="Map" then selectPage("Map") end
        local back=tabs[current]
        if back then
            local points=S.self.skillPoints or 0
            back.Caption.Text=points>0 and "Skills +"..points or "‹ Skills"
        end
        return current=="Map" or current=="Stats"
    end
    return y
end

local function makeCombat()
	ui.teamId=S.self.t
	ui.theme=Crown.team(ui.teamId)
	local g=layout(W,H,narrow,input.TouchEnabled)
	local center=W/2
	local sw=g.stacked and min(W-26,274) or min(W*.325,360)
    local scoreZoom=input.TouchEnabled and max(1,1/hudScale) or 1
    if scoreZoom>1 then sw=min(250,sw/scoreZoom) end
	local y=g.stacked and 56 or 8
	local d=input.TouchEnabled and clamp(math.ceil(44/hudScale),44,84) or 40
	utilities(10,y,d,true)
	makeInspection(y+d+9)
    ui.units=UnitPanel.mount(layer,W,y+d+9,U,Art,send,focus,Hud.openShop,Hud.message,clearInspection,input.TouchEnabled and min(1,W*hudScale/386,(H-y-d-12)*hudScale/184)/hudScale or nil)
    duelControls(center,g.stacked and y+d+4 or 54)
	local score=well(layer,"Score",center-sw/2,6,sw,40,steel,function() show("score") end)
	Crown.score(score,sw,ui.theme,g.stacked)
    if scoreZoom>1 then
        local zoom=Instance.new("UIScale")
        zoom.Scale=scoreZoom
        zoom.Parent=score
    end
	ui.team1=legend(score,"",33,1,sw*.32-33,40,23,gold)
	ui.team2=legend(score,"",sw*.68,1,sw*.32-33,40,23,U.moon)
	ui.clock=legend(score,"",sw*.32,1,sw*.36,40,22,U.text)
	ui.clock.Font=Enum.Font.Merriweather
    if not S.warmup and not S.training then
        ui.clock.Size=px(sw*.36,23)
        legend(score,input.TouchEnabled and "Scores" or "Scores [G]",sw*.32,23,sw*.36,16,13,U.frost)
    end
    if S.warmup then
        local width=min(398,W-24)
        local strip=well(layer,"Warmup",center-width/2,g.stacked and 106 or 51,width,74,ice)
        local bw=(width-16)/3
        ui.warmLabel=label(strip,"",4,3,width-8,25,15,U.sun,U.bold)
        ui.warmReady=button(strip,"Ready",4,31,bw,38,function()
            queueAction((S.queue.position>0 or S.warmup.ready) and "cancel" or "quick")
        end,U.mint,U.ink,16)
        ui.warmSide=button(strip,"Switch",8+bw,31,bw,38,function()
            send("team",3-S.self.t)
        end,U.card,U.text,16)
        button(strip,"Return to Lobby",12+2*bw,31,bw,38,returnLobby,U.card,U.text,14)
    end
	local rw=g.stacked and min(W-3*d-55,310) or min(338,W*.32)
	local shopW=rw*.32
	local wallet=well(layer,"Resources",W-rw-9,y,rw-shopW-6,d,steel)
	local each=(rw-shopW-6)/2
	rect(wallet,"Rule",each,7,1,d-14,ui.theme.edge)
	for i,k in {"gold","wood"} do
		Icons.draw(wallet,k,"",(i-1)*each+2,(d-25)/2,25,25)
		ui[k]=legend(wallet,"",(i-1)*each+27,2,each-30,d-4,18,U.text)
	end
	local shop=well(layer,"Shop",W-shopW-9,y,shopW,d,ui.theme.edge,function() show("shop") end)
	Crown.key(shop,shopW,d,ui.theme,true)
	shop.Caption.Text="Shop"
	Crown.mark(shop,"Shop",17,d*.5,22,ui.theme.light)
	shop.Caption.Position=px(29,1)
	shop.Caption.Size=px(shopW-33,d-2)
	-- GetInsetArea uses the same core-safe origin as this ScreenGui. Position
	-- the existing widgets individually so gaps remain usable world space.
	ui.top={layer.sound,layer.gear,layer.scroll,score,wallet,shop}
	ui.placeTop=function()
        -- Position the enlarged score by its final footprint in stage units.
        local sw=sw*scoreZoom
		local area=guiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
		local left=max(9,math.ceil(area.Min.X/hudScale)+6)
		local right=min(W-9,floor((area.Max.X-98)/hudScale)-6)
		local high=math.ceil(area.Min.Y/hudScale)+6
		local span=3*d+18
		local available=floor(area.Max.Y/hudScale)-high
        local fits=high<0 and available>=40*scoreZoom and area.Max.Y>=-1 and right-left>=sw
		local full=fits and available>=d and right-left>=span+sw+rw+24
		local x=full and left or 10
		local edge=full and right or W-9
		local sy=fits and high or 5
		local sx=center-sw/2
		if fits then sx=clamp(sx,left+(full and span+12 or 0),right-sw-(full and rw+12 or 0)) end
		local row=full and high or 3
		if not full and (sx<x+span+6 or sx+sw>edge-rw-6) then row=max(row,sy+40*scoreZoom+12) end
		for i=1,3 do ui.top[i].Position=px(x+(i-1)*(d+9),row) end
		score.Position=px(sx,sy)
		wallet.Position=px(edge-rw,row)
		shop.Position=px(edge-shopW,row)
		local below=max(6,row+d+8)
        if input.TouchEnabled then below=min(below,H-356) end
		ui.menu.Position=px(x,below)
		ui.inspect.Position=px(12,below)
	end
	ui.placeTop()
	local ordersY=g.y
    if input.TouchEnabled then
        ordersY=touchConsole()
    else
    local root=rect(layer,"BattleConsole",0,g.y,W,g.total,coal)
	root.Active=true
	local bagX=g.stacked and 0 or W-g.commands-g.bag
	local seams=g.stacked and {} or {g.mw,bagX,W-g.commands}
	Crown.console(root,W,g.total,ui.theme,seams)
	if g.stacked then
		rect(root,"Divide",0,g.h,W,2,ui.theme.edge)
		rect(root,"Divide",g.bag,g.h,1,g.lower,ui.theme.edge)
	end
	mapBlock(root,g.mw,g.h)
	heroBlock(root,g.mw,g.hero,g.h,g.stacked)
	identity(root,g.mw+g.hero,g.stats,g.h)
	bagBlock(root,bagX,g.second,g.bag,g.lower)
	commandCard(root,W-g.commands,g.second,g.commands,g.lower)
    end
	local bw,bannerH=min(460,W-30),48
	ui.ordersY=ordersY
	ui.introUntil=not S.warmup and not S.training and not introSeen and S.time+7 or nil
    if not S.warmup and not S.training then introSeen=true briefed=true end
	ui.banner=button(layer,"",center-bw/2,ordersY-bannerH-9,bw,bannerH,function()
		if armed then aim(nil) elseif ui.pingUntil then ui.pingUntil=nil refresh() end
	end,coal,ice,18)
	ui.banner.Caption.TextWrapped=true
	ui.notice=label(layer,"",center-bw/2,ordersY-36,bw,29,17,U.text,U.bold)
	ui.notice.Active=false
	ui.notice.BackgroundColor3=U.ink
	ui.notice.BackgroundTransparency=.15
	U.round(ui.notice,8)
end
local function cancelHint()
    if input.TouchEnabled then return "Tap here to cancel" end
    if input.KeyboardEnabled and not ui.menu.Visible then return "X to cancel" end
    return "Click here to cancel"
end
local targetPrompts={
	ally="Select an ally", enemy="Select an enemy",
	point="Choose a point", unit="Select a unit",
}
local function targetPrompt(u)
	local id=armed=="cast" and at(u.abilityCodes,slot)
    if SkillIntent.selfDefault(id) then return SkillIntent.prompt(id).."  ·  "..cancelHint() end
    local ability=armed=="cast" and spell(id)
	return (ability and targetPrompts[ability.target] or "Select a target").."  ·  "..cancelHint()
end
local function combatStatus(u,now)
	local untilAt,title,castOnly
	if (u.stunUntil or 0)>now then untilAt,title=u.stunUntil,"Stunned"
	elseif (u.frozenUntil or 0)>now then untilAt,title=u.frozenUntil,"Frozen"
	elseif (u.silenceUntil or 0)>now then untilAt,title,castOnly=u.silenceUntil,"Silenced",true end
	if untilAt then
		return title.." "..math.ceil(untilAt-now).."s",not castOnly or armed=="cast"
	end
	-- Movement restrictions do not block targeting.
	if (u.rootUntil or 0)>now then return "Rooted "..math.ceil(u.rootUntil-now).."s",false end
	if (u.slowUntil or 0)>now and (u.slow or 0)>0 then return "Slowed "..math.ceil(u.slowUntil-now).."s",false end
end
local function armedPrompt(u,status,blocked)
	if armed=="attack" or armed=="move" or armed=="advance" then
		local text=armed=="attack" and "Attack • Select an enemy" or armed=="advance" and "Attack Along Path • Select ground" or "Move • Select ground"
		return (blocked and status or text).."  ·  "..cancelHint()
	end
	local item=armed=="use" and at(u.items,slot)
	local name=armed=="cast" and spell(at(u.abilityCodes,slot)).name or item and nameOf(item.code) or "Item"
	local heading=status and (name.."   •   "..status) or name
	local prompt=blocked and cancelHint() or targetPrompt(u)
	return heading.."\n"..prompt
end
local function updateExperience(u)
	local capped=u.level>=10
	ui.xpTrack.Visible=not capped
	ui.xpMax.Visible=capped
	ui.xpLabel.Visible=not capped
	local xp="MAX"
	if not capped then
		local nextXp=u.nextXp or 100*(u.level+1)
		ui.xp(u.xp or 0,nextXp)
		xp=fmt(u.xp).." / "..fmt(nextXp)
	end
	ui.xpLabel.Text="XP "..xp
	ui.resources.Text="Food "..fmt(u.food).."/15    •    XP "..xp
	ui.critChance.Text="Crit Chance "..(u.critPercent and fmt(u.critPercent).."%" or "—")
	ui.mobility.Text="Movement Speed "..(u.moveSpeed and fmt(u.moveSpeed) or "—")
		..(u.lifeSteal and u.lifeSteal>0 and "   •   Life Steal "..fmt(u.lifeSteal).."%" or "")
end
local function updateCombat()
	local u=S.self
	ui.clock.Text=asTime(floor(S.time))
    ui.nextHuman.Visible=S.queue~=nil and S.queue.pool~="battle"
    if S.warmup then
        local w=S.warmup
        ui.clock.Text=w.left>0 and asTime(w.left) or "Warm"
        ui.warmLabel.Text=string.format("WARM-UP   ·   %d ready   ·   Sun %d/5    Moon %d/5   ·   %d K",S.queue.ready,w.sun,w.moon,u.kills)
        ui.warmReady.Caption.Text=S.queue.transfer=="Joining battle" and "Joining..." or S.queue.position>0 and "Leave queue" or w.ready and "Unready" or "Ready to play"
        if S.queue.position>0 then ui.warmLabel.Text=S.queue.transfer or ("Waiting for players  ·  #"..S.queue.position) end
        ui.warmSide.Caption.Text=u.t==1 and "To Moon" or "To Sun"
    end
    if S.queue then
        ui.nextHuman.Caption.Text=S.queue.pool and nextText() or S.queue.position>0 and "Cancel queue  #"..S.queue.position or "Next match  ·  "..S.queue.waiting
    end
	local duelTime=S.duel and S.duelEnd or S.nextDuel
	ui.duel.Text=duelTime and (S.duel and "Duel ends " or "Next duel ")..asTime(duelTime-S.time) or "Battle"
	ui.team1.Text=fmt(S.teams[1].score)
	ui.team2.Text=fmt(S.teams[2].score)
	ui.change.Visible=S.warmup~=nil or canRepick() or u.tokenPack~=nil
	ui.change.Caption.Text=S.warmup and "Draft" or u.tokenPack and ("Repick  •  "..u.tokenPack.left) or "Repick "..asTime(repickSeconds-S.time)
	ui.gold.Text=fmt(u.gold)
	ui.wood.Text=fmt(u.wood)
	updateExperience(u)
	ui.route.Text="Route   /   "..(routeNames[S.teams[u.t].route] or "Middle")
	local visibleCode=u.formCode or u.code
	if ui.heroCode~=visibleCode then
		if ui.portrait then ui.portrait:Destroy() end
		ui.heroCode=visibleCode
		local size=ui.heroSize
		local bust=U.round(rect(ui.art,"HeroBust",7,7,size-14,size-14,navy),size/2)
		U.shade(bust,u.t==2 and Color3.fromRGB(107,58,171) or U.card,U.ink)
		U.stroke(bust,ui.theme.light,1)
		portrait(bust,visibleCode,u.t,0,0,size-14)
		ui.portrait=bust
	end
	ui.level.Text=tostring(u.level)
	ui.hp(u.hp,u.maxHp)
	ui.showLoss(u,S.time)
	ui.mp(u.mp,u.maxMp)
	ui.utility.Caption.Text=u.warCrySlot and (u.autoWarCry and "War Cry auto ON" or "War Cry auto OFF") or "Guide"
	updateInspection()
    ui.units.layout(ui.inspect.Position.Y.Offset,ui.ordersY)
    ui.units.update(S,not (modal or armed or ui.help or ui.exit or ui.menu.Visible or ui.skillInfo),detail~=nil)
	ui.orders(u)
    ui.drawAuto(u)
	ui.stats.Text="ATK "..weaponRoll(u).."  DEF "..fmt(u.armor).."  STR "..fmt(u.str).."  AGI "..fmt(u.agi).."  INT "..fmt(u.int)
	local count=1
	for i=1,6 do if at(u.abilityCodes,i) then count=i end end
	if ui.skillCount~=count then
		if ui.hotbar then ui.hotbar:Destroy() end
		ui.hotbar=rect(ui.dock,"Hotbar",ui.hotX,0,ui.hotWidth,ui.dockHeight)
		ui.skillCount=count
		local stride=ui.hotWidth/count
		local d=min(stride-5,ui.dockHeight)
		for i=1,count do
			ui.actives[i]=crossbar(ui.hotbar,(i-.5)*stride-d/2,(ui.dockHeight-d)/2,d,"cast",i)
		end
	end
	for i=1,count do ui.actives[i](u) end
	for i=1,6 do ui.items[i](u) end
	updateMap(u)
	local banner
	local status,blocked=combatStatus(u,S.time)
	if status and u.alive and not armed then ui.status.Text=status end
	if u.alive==false or u.hp<=0 then
		banner=u.respawnAt and ("Respawn in "..asTime(max(0,u.respawnAt-S.time))) or "Fallen"
	elseif armed then
		banner=armedPrompt(u,status,blocked)
	elseif status then banner=status
	elseif (u.invulnUntil or 0)>S.time then
		banner="Invulnerable "..math.ceil(u.invulnUntil-S.time).."s"
	elseif (u.magicImmuneUntil or 0)>S.time then
		banner="Spell immune "..math.ceil(u.magicImmuneUntil-S.time).."s"
	elseif ui.recentItem and os.clock()<ui.itemUntil and not (toast and toast.Visible) then
		banner="Purchased • "..ui.recentItem
	elseif ui.introUntil and S.time<ui.introUntil and not ui.hintOff and not u.manual and not u.target and not u.orderMode then
		if ui.introUntil-S.time>3 then
            banner=input.TouchEnabled and "Tap ground to move • Tap an enemy to attack" or "WASD to move • Click an enemy to attack • V for guide"
        elseif not ui.touchPages or ui.touchPages.Skills.Visible then
            banner="Take a portal • Destroy the enemy Heart"
            if (u.skillPoints or 0)>0 then
                for i=1,count do
                    local _,_,available=skillData(u,i)
                    if available then
                        banner=input.TouchEnabled and "Tap + above a skill to learn or upgrade" or "Click + on a skill to learn or upgrade"
                        break
                    end
                end
            end
        end
	end
	-- Only targeting needs a click surface. Passive notices never intercept a field tap.
	local open=not modal and not ui.help and not ui.menu.Visible and not ui.skillInfo and not hover
	local ping=ui.pingUntil and os.clock()<ui.pingUntil or false
	if not ping then ui.pingUntil=nil end
    if ui.touchPage then
        local expanded=ui.touchPage(ping)
        local offset=expanded and ui.expandedHeight*ui.touchFactor or 0
        ui.banner.Position=px(ui.banner.Position.X.Offset,max(0,ui.ordersY-57-offset))
        ui.notice.Position=px(ui.notice.Position.X.Offset,max(0,ui.ordersY-36-offset))
    end
	ui.banner.Visible=not modal and not ui.help and (armed~=nil or ping)
	ui.banner.Caption.Text=ping and ("Ping team on map  ·  "..cancelHint()) or armed and banner or ""
	ui.notice.Visible=open and not armed and not ping and banner~=nil
	ui.notice.Text=banner or ""
end
-- Detail panels ------------------------------------------------------------------
local ShopWindow=require(script.Parent:WaitForChild("ShopWindow"))
local function vendor(uid)
    local nearest,distance
    local u=S.self
    for _,v in S.shops or defaultList do
        if uid and v.uid~=uid then continue end
        local d=C.units[v.code]
        if (v.t==0 or v.t==u.t) and (not v.owner or v.owner==u.uid) and d and #d.shop>0
            and (v.owner or (#d.builds==0 and #d.upgrades==0)) then
            local squared=(v.x-u.x)^2+(v.y-u.y)^2
            if not nearest or squared<distance or (squared==distance and v.uid<nearest.uid) then
                nearest,distance=v,squared
            end
        end
    end
    return nearest
end
local function guide(p,w,h)
	local list=scroll(p,0,0,w,h)
	local yy=0
	local tips={
		{"01     Enter the lane","Use Front or Base in your home court. Step onto your team’s Return pad to go home. Use WASD, right-click or tap the ground to move. Attack repeats against the selected foe. Cancel Order (Q) clears orders. Idle heroes can attack again in range."},
		{"02     Win the siege","Escort troops down the main road to the enemy Heart. Both teams can buy at the four center shops. Godlike players can shift the wave inside or outside each bend."},
		{"03     Master your hero","Tap Primary [?] for attributes and damage rules. Choose + on a skill to learn or upgrade it. Hover or hold an icon for details. Defend attacks in range without chasing. Attack Along Path fights on the way to your destination. Tap a skill or press 1–6. Ally spells default to self. Right-click or hold and tap Target ally to aim. Dual spells can still target enemies. Winter Barbs and Sun Barbs start on when learned. Tap their slot to toggle. Right-click a supported skill to switch auto on or off. On touch, toggle War Cry in Settings. For a targeted ability, choose a unit or point next. Tap the targeting prompt to cancel."},
		{"04     Buy and sell","Select a shop or press B for the nearest one. Select an offer to inspect it. Travel opens that shop when you reach it. Hire a Mason or Mender at Troops & Builders. Select it on the field or use My Units [U]. Build towers from the Mason menu; select Repair and click a damaged friendly structure. Followers are individual hires, not marching army waves. Tap an item or press Shift + 1–6 to use it. Press I or tap Bag / Sell. Choose Move then a destination, or use 1–6 twice in Bag. Sell within 300 of an item vendor."},
		{"05     View the battle","Select a unit to inspect. Hostile taps also attack. Shift-click or long-press to inspect without orders. On the map, Sun heroes are circles and Moon heroes are diamonds. Your marker is larger and white. Tap the map to pan. For a team signal choose Ping map in the gear menu, then tap the map. Wheel or pinch to zoom. Pan with arrows, middle-drag or one finger. Hold right mouse and drag to orbit and tilt, or use Shift + middle-drag. Twist with two fingers to orbit. Use Gear > Camera on touch. Space or portrait follows. Home resets. Select the score or press G to view both teams and send gold to teammates."},
		{"06     Shortcuts","B   Shop      G   Scores      P   Repick      V   Guide      X   Close or cancel      ]   Change route"},
	}
	for _,q in ipairs(tips) do
		label(list,q[1],6,yy,w-22,25,19,U.sun,U.bold,"left")
		yy+=30
		yy+=paragraph(list,q[2],6,yy,w-22,17,U.text)+17
	end
	list.CanvasSize=px(0,yy)
end
-- Use the same score toggle and order handlers for touch, keyboard and results.
local function scoreSize(width,height,ended)
    -- Scale this modal independently. Give the roster the remaining space
    -- between fixed controls, including on very short landscape screens.
    local scale=hudScale
    if input.TouchEnabled then
        scale=min(max(hudScale,1),width*hudScale/410,height*hudScale/270)
    end
    local factor=scale/hudScale
    width,height=floor(width/factor),floor(height/factor)
    local wide=width>=888
    local w=min(width-24,wide and 930 or 570)
    local counts={0,0}
    for _,v in ipairs(S.heroes) do
        if counts[v.t] then counts[v.t]+=1 end
    end
    local first=44+counts[1]*50
    local second=44+counts[2]*50
    local body=wide and max(first,second) or first+10+second
    return w,min(height-16,body+(ended and 136 or 80)),wide,factor,first,body
end
local function scoreboard(p,w,h)
    local _,_,wide,_,first,body=scoreSize(W,H,S.phase=="ended")
    if body>h then
        p=scroll(p,0,0,w,h)
        p.CanvasSize=px(0,body)
        w-=9
    end
    local cw=wide and floor((w-10)/2) or w
    local rows,heads={},{}
    for t=1,2 do
        local x=wide and (t-1)*(cw+10) or 0
        local y=wide and 0 or (t-1)*(first+10)
        local tint=U.team[t]
        local head=rect(p,"Faction"..t,x,y,cw,42,U.card)
        U.shade(head,tint:Lerp(U.dark,.63),U.dark,0)
        local title=label(head,"",8,0,cw-201,42,17,tint,U.bold,"left")
        local totals=label(head,"",cw-193,0,185,42,15,U.text,U.bold,"right")
        local n=0
        for _,actor in ipairs(S.heroes) do
            if actor.t~=t then continue end
            n+=1
            local uid=actor.uid
            local mine=S.self and uid==S.self.uid
            local row=rect(p,"Slot"..uid,x,y+44+(n-1)*50,cw,47,mine and tint:Lerp(U.dark,.74) or U.card)
            portrait(row,actor.code,t,5,4,36)
            local name=label(row,"",48,1,cw-243,23,16,U.text,U.bold,"left")
            local role=label(row,"",48,23,cw-243,20,14,tint,U.body,"left")
            local kd=label(row,"",cw-193,2,110,43,15,U.text,U.bold)
            if cw<410 then
                name.TextScaled=false
                name.TextSize=14
                name.TextTruncate=Enum.TextTruncate.AtEnd
            end
            local gift=not S.warmup and not S.training and S.phase=="fight" and S.self and t==S.self.t and not mine
            if gift then
                button(row,"Give 50g",cw-79,1,76,45,function() send("give",uid,50) end,U.dark,U.sun,14)
            elseif mine then
                label(row,"YOU",cw-78,2,72,41,15,tint,U.bold)
            end
            rows[uid]={name=name,role=role,kd=kd}
        end
        heads[t]={title=title,totals=totals}
    end
    page.tick=function()
        local humans,bots={0,0},{0,0}
        for _,v in ipairs(S.heroes) do
            local row=rows[v.uid]
            if not row then continue end
            local count=v.bot and bots or humans
            count[v.t]+=1
            row.name.Text=v.bot and nameOf(v.code) or v.name
            row.role.Text=v.bot and ("AI  •  "..primaryText(C.units[v.code])) or nameOf(v.code)
            row.kd.Text=string.format("Lv %d  %d K  %d D",v.level,v.kills,v.deaths)
        end
        for t=1,2 do
            local team=S.teams[t]
            local head=heads[t]
            head.title.Text=teamNames[t].."    "..humans[t]..(humans[t]==1 and " player" or " players").."  ·  "..bots[t].." AI"
            head.totals.Text=string.format("Score %d  ·  Tier %d  ·  %d K",team.score,team.tier,team.kills)
        end
    end
end
local Stats=require(script.Parent:WaitForChild("ShopStats"))
local function itemText(id)
	local info=Stats.describe(id,nil,S)
	local lines={info.description}
	for _,row in info.rows do
		if row[1]~="Resale" then table.insert(lines,row[1].." "..row[2]) end
	end
	return table.concat(lines,"   •   ")
end
local function saleVendor()
	local u=S.self
	local best,distance
	for _,v in S.shops or defaultList do
		local d=C.units[v.code]
		if d and d.shop and C.items[d.shop[1]] and not v.readyAt and (v.t==0 or v.t==u.t)
			and (not v.owner or v.owner==u.uid) and (v.owner or (#d.builds==0 and #d.upgrades==0)) then
			local dist=(v.x-u.x)^2+(v.y-u.y)^2
			if not distance or dist<distance then best,distance=v,dist end
		end
	end
	return best,distance and distance<=300*300
end
local function bagDetails(p,w,h,u)
	local owner=page
	local version=u.bagVersion
	local moving,confirm,confirmAt,selected
	local rows={}
	local function current()
		return page==owner and modal=="bag" and S.self and S.self.uid==u.uid and S.self.bagVersion==version
	end
	local function ready()
		local hero=S.self
		return hero.alive and not S.duel and not hero.transit and hero.stunUntil<=S.time and hero.frozenUntil<=S.time
	end
	local function pick(i)
		if not current() or not ready() then return end
		confirm=nil
		if moving then
			if moving~=i then send("reorder",moving,i,nil,nil,version) end
			moving=nil
		elseif at(u.items,i) then moving,selected=i,i end
		owner.tick()
	end
	owner.pick=pick
	local function sell(i)
		if not current() or not ready() then return end
		local shop,near=saleVendor()
		local it=at(u.items,i)
		if not shop or not it or C.items[it.code].pawnable==false then return end
		moving=nil
		if not near then
			show(nil)
			send("move",shop.x,shop.y)
			Hud.message("Reopen Bag / Sell within 300 to sell.")
			return
		end
		local now=os.clock()
		if confirm~=i or now-confirmAt>4 then confirm,confirmAt=i,now
		elseif now-confirmAt>=.4 then
			confirm=nil
			send("sell",i,nil,nil,nil,version)
		end
		owner.tick()
	end
	local target=input.TouchEnabled and clamp(math.ceil(44/hudScale),52,84) or 48
	local cols=w<660 and h>=470 and 2 or 3
	local lines=6/cols
	local gap=8
	local width=floor((w+gap)/cols)-gap
	local height=clamp(floor((h-target-140)/lines)-gap,target,110)
	local gridH=(height+gap)*lines
	local actionY=h-target
	local textSize=clamp(math.ceil(13/hudScale),16,23)
	local status=legend(p,"",0,gridH,w,29,textSize,U.frost)
	local bodyH=actionY-gridH-35
	local step=(w+gap)/3
	local occupied=0
	for i=1,6 do
		local it=at(u.items,i)
		local d=it and C.items[it.code]
		local x=(i-1)%cols*(width+gap)
		local y=floor((i-1)/cols)*(height+gap)
		local b=button(p,"Slot"..i,x,y,width,height,function()
			if not current() then return end
			if moving then pick(i) return end
			selected,confirm=i,nil
			owner.tick()
		end,U.card,U.text,18)
		b.Caption.Visible=false
		local entry={item=it,slot=b}
		rows[i]=entry
		local icon=min(64,height-14,floor(width*.25))
		local left=icon+16
		local room=width-left-8
		if d then
			occupied+=1
			selected=selected or i
			Art.item(rect(b,"Art",8,(height-icon)/2,icon,icon),it.code)
			entry.auto=isPassiveItem(it.code)
			if d.pawnable~=false then
				local fraction=(d.charges or 0)>0 and it.charges/d.charges or 1
				entry.price=floor(d.cost*.5*fraction)
			end
			local info=scroll(p,0,gridH+29,w,bodyH)
			info.Name="ItemDetails"..i
			info.Visible=false
			local content=paragraph(info,itemText(it.code),6,1,w-22,textSize,U.text)
			info.CanvasSize=px(0,content+3)
			info.ScrollingEnabled=content+3>bodyH
			entry.info=info
		else
			legend(b,"+",8,(height-icon)/2,icon,icon,26,U.muted)
		end
		local title=legend(b,i.."   "..(d and d.name or "Empty"),left,4,room,height*.53-4,textSize+3,d and U.text or U.muted,"left")
		title.TextWrapped=true
		entry.state=legend(b,"",left,height*.53,room,height*.42,textSize,U.frost,"left")
	end
	selected=selected or 1
	local move=button(p,"Move",0,actionY,step-gap,target,function() pick(selected) end,U.card,U.frost,textSize+1)
	local use=button(p,"Use",step,actionY,step-gap,target,function()
		if not current() or not ready() or moving then return end
		local item=rows[selected]
		if not item.item then show("shop")
		elseif not item.auto then show(nil) activate("use",selected) end
	end,U.card,U.text,textSize+1)
	local resale=button(p,"Sell",step*2,actionY,step-gap,target,function()
		if not moving then sell(selected) end
	end,U.card,U.sun,textSize+1)
	owner.tick=function()
		if not current() then return end
		local shop,near=saleVendor()
		local can=ready()
		if not can then moving=nil end
		if not can or not near or (confirm and os.clock()-confirmAt>4) then confirm=nil end
		local r=rows[selected]
		owner.status.Text=occupied.."/6   •   "..(not can and "Paused" or near and "In range" or "Slots used")
		status.Text=moving and ("Slot "..moving.."  →  Choose a destination or cancel")
			or confirm and ("Sell "..nameOf(r.item.code).." for "..r.price.."g?")
			or not can and "Trade paused"
			or not r.item and "Empty slot  •  Visit a shop to find items"
			or not shop and "No item vendor available"
			or not near and r.price and ("Resale "..r.price.."g  •  Reopen Bag near "..(U.storefronts[shop.code] or nameOf(shop.code)))
			or (nameOf(r.item.code)..(input.TouchEnabled and "" or "   •   1–6 twice to move or swap"))
		for i,slot in rows do
			local active=i==selected
			slot.slot.UIStroke.Color=active and (confirm and U.sun or U.mint) or moving and U.frost or U.edge
			slot.slot.UIStroke.Thickness=active and 3 or 1
			if slot.info then slot.info.Visible=active end
			local charges=slot.item and (slot.item.charges or 0)>0 and "  ×"..slot.item.charges or ""
			local remaining=(at(S.self.itemCds,i) or 0)-S.time
			slot.state.Text=moving and (moving==i and "Cancel" or slot.item and "Swap" or "Move here")
				or not slot.item and "Available"
				or (slot.auto and "Equipped" or remaining>0 and math.ceil(remaining).."s" or "Usable")..charges
		end
		move.Visible=r.item~=nil
		move.Caption.Text=moving and "Cancel" or "Move"
		use.Visible=not moving
		use.AutoButtonColor=not r.auto
		local cd=(at(S.self.itemCds,selected) or 0)-S.time
		use.Caption.Text=not r.item and "Shop" or r.auto and "Equipped" or cd>0 and math.ceil(cd).."s" or "Use"
		use.Caption.TextColor3=r.auto and U.mint or U.text
		resale.Visible=not moving and r.item~=nil
		resale.UIStroke.Color=confirm and U.sun or U.ink
		resale.Caption.Text=not r.price and "No resale" or not can and "Paused" or not shop and "No vendor"
			or not near and "Travel to sell" or confirm and "Confirm "..r.price.."g" or "Sell "..r.price.."g"
	end
end
-- Collapse exact rank lists in the authored descriptions into one line of text.
local function skillCard(i)
	local u=S.self
	local o,lv,ready,need=skillData(u,i)
	if not o or not ui.skillCount or i>ui.skillCount then
		if tip then tip:Destroy() tip=nil end
		ui.skillInfo=nil
		return
	end
	local id=at(u.abilityCodes,i)
	local key=table.concat({"Skill",u.uid,id,i,lv,u.level,u.skillPoints,tostring(ready),tostring(ui.skillInfo==i)},"/")
	if tip and tip.Name==key then return end
	if tip then tip:Destroy() end
	local rank=max(1,lv)
	local compare=lv>0 and lv<o.max and not o.innate
	local changed=false
	local function pair(a,b)
		if compare and b and a~=b then
			changed=true
			return a.." → "..b
		end
		return tostring(a)
	end
	local effect=o.desc:gsub("%d[%d%.]*/%d[%d%./]*",function(series)
		local values=string.split(series,"/")
		if #values~=o.max then return series end
		return pair(values[rank],values[rank+1])
	end)
	local function metric(ranks,base,suffix)
		local value=at(ranks,rank) or base
		if not value or value<=0 then return end
		local after=at(ranks,rank+1)
		return pair(fmt(value),after and fmt(after))..suffix
	end
	local arrows=o==spells.AHfa or o==spells.AHca
	local target=o.target or "Skill"
	local badges={arrows and "Autocast" or target:sub(1,1):upper()..target:sub(2)}
	if o.target~="passive" then
		badges[#badges+1]=metric(o.manaRanks,o.mana,arrows and " MP/shot" or " MP")
		badges[#badges+1]=o==spells.AEme and u.code=="EC14" and "150s CD" or metric(o.cdRanks,o.cd,"s CD")
		if arrows or o.target~="self" then badges[#badges+1]=metric(o.rangeRanks,o.range," range") end
	end
	local theme=ui.theme
	local w=min(348,W-24)
	local card=panel(layer,key,0,0,w,100,coal,theme.edge)
	tip=card
	card.Active=false
	card.ZIndex=7
	local why=o.innate and "Innate" or lv>=o.max and "Max rank" or ready and "+ available"
		or S.warmup and "Warm-up" or (u.skillPoints or 0)==0 and "No points" or "Level "..need
	legend(card,o.name.."   "..lv.."/"..o.max,12,5,w-125,25,18,theme.light,"left")
	legend(card,why,w-109,6,97,23,14,ready and U.mint or U.muted,"right")
	local step=(w-20)/#badges
	for n,value in badges do
		local chip=U.round(rect(card,"Metric",12+(n-1)*step,33,step-4,22,theme.field),5)
		legend(chip,value,2,0,step-8,22,14,theme.light)
	end
	legend(card,SkillIntent.tags(id),12,59,w-24,20,14,theme.light,"left")
    local height=paragraph(card,effect,12,83,w-24,15,U.text)+89
    if SkillIntent.selfDefault(id) and lv>0 then
        if ui.skillInfo==i then
            card.Active=true
            button(card,SkillIntent.prompt(id),12,height,w-24,42,function()
                targetSkill(i,id)
            end,U.mint,U.ink,16)
            height+=49
        else
            legend(card,"Click or key: self   •   Right-click: "..SkillIntent.prompt(id),10,height,w-20,20,14,U.mint)
            height+=23
        end
    end
	if changed then
		legend(card,"Current → Rank "..(lv+1),12,height-4,w-24,18,13,gold,"left")
		height+=18
	end
	if ui.skillInfo==i and lv>0 and (u.warCrySlot==i or arrows) then
        card.Active=true
        button(card,"Toggle autocast",12,height,w-24,42,function()
            if not S.self or at(S.self.abilityCodes,i)~=id then return end
            details(nil)
            if S.self.warCrySlot==i then
                send("warCryAuto",not S.self.autoWarCry)
            else
                activate("cast",i)
            end
        end,U.mint,U.ink,16)
        height+=49
    end
    local anchor=ui.hotOrigin+(i-.5)*ui.hotWidth*(ui.touchFactor or 1)/ui.skillCount
	card.Size=px(w,height)
	card.Position=px(clamp(anchor-w/2,8,W-w-8),max(4,ui.ordersY-height-7))
end
local function panelSignature()
	local a={modal or "-"}
	local u=S.self
	if modal=="bag" then table.insert(a,u.bagVersion or "") end
	if modal=="bag" then
		table.insert(a,tostring(u.level))
		table.insert(a,tostring(u.skillPoints))
		for i=1,6 do
			local it=at(u.items,i)
			table.insert(a,table.concat({at(u.abilityCodes,i) or "",at(u.skills,i) or 0,it and it.code or "",it and it.charges or 0},"/"))
		end
	elseif modal=="shop" then
		table.insert(a,tostring(shopUid))
	elseif modal=="score" then
		for _,v in ipairs(S.heroes) do table.insert(a,v.uid.."/"..v.code) end
	end
	return table.concat(a,"|")
end
local function renderModal()
	local titles={score="Battle ledger",guide="Field guide",bag="Inventory"}
	local u=S.self
	local ended=S.phase=="ended"
	local w,h=min(W-32,930),min(H-34,670)
	local factor=1
    if modal=="score" then
        local wide
        w,h,wide,factor=scoreSize(W,H,ended)
    end
    local closeHeight=input.TouchEnabled and 48 or 41
    local bodyTop=66
    if modal=="bag" and not ended then
        -- Reserve room above the first row for a 44-pixel dismiss target.
        closeHeight=max(closeHeight,math.ceil(44/hudScale))
        bodyTop=max(bodyTop,closeHeight+6)
    end
    local hh=ended and h-136 or h-bodyTop-14
	if page then page.shade:Destroy() end
	local shade=rect(layer,"Modal",0,0,W,H,U.ink)
	shade.BackgroundTransparency=.28
	shade.Active=true
	shade.ZIndex=9
	page={shade=shade}
    if modal=="shop" then
        local v=vendor(shopUid)
        if not v then page.tick=function() show(nil) end; return end
        local function shopOrder(action,...)
            local id,uid=...
            if action=="buy" and uid==v.uid and table.find(C.units[v.code].builds or {},id) then
                show(nil)
                ui.units.place(uid,id)
                return
            end
            send(action,...)
        end
        page.tick,page.receipt=ShopWindow.mount(shade,W,H,v,S,function() return S,vendor(shopUid) end,shopOrder,function() show(nil) end,function() show("bag") end,hudScale)
        return
    end
	local f=panel(shade,"Window",(W-w*factor)/2,(H-h*factor)/2,w,h,U.dark,U.edge)
    if factor~=1 then
        local zoom=Instance.new("UIScale")
        zoom.Scale=factor
        zoom.Parent=f
    end
	U.shade(rect(f,"Frieze",0,0,w,59,U.card),U.card,U.dark,0)
	U.sigil(f,33,30,42,U.sun)
	local title=titles[modal]
    if modal=="score" then
        title=S.warmup and "Warm-up only" or S.training and "Training" or "Match scores"
    end
	if ended then
		local winner=teamNames[S.winner]
		title=winner and ((u and (u.t==S.winner and "Victory" or "Defeat") or "Final").."  /  "..winner.." wins") or "Match ended"
	end
	label(f,title,64,5,w*.5-65,49,30,U.text,U.head,"left")
	page.status=label(f,"",w*.5,7,w*.5-116,43,16,U.sun,U.bold,"right")
	if not ended then
		local closeTop=modal=="bag" and (bodyTop-closeHeight)/2 or 9
        button(f,"Close   ×",w-102,closeTop,92,closeHeight,function() show(nil) end,U.card,U.text)
    else
        local col=(w-40)/3
        if u then button(f,S.queue and S.queue.pool=="battle" and "Lobby" or "Play again",12,h-59,col,45,function() send("again") end,U.sun,U.ink,16) end
        button(f,"Return to Lobby",20+col,h-59,col,45,returnLobby,U.card,U.text,15)
        page.nextHuman=button(f,nextText(),28+col*2,h-59,col,45,nextHuman,U.card,U.text,15)
    end
	local body=rect(f,"Contents",14,bodyTop,w-28,hh)
	if modal=="guide" then guide(body,w-28,hh)
	elseif modal=="score" then scoreboard(body,w-28,hh)
	elseif modal=="bag" then bagDetails(body,w-28,hh,u)
	end
end
local function drawSpectator()
    ui.watchPlay=action(layer,"Return to Lobby",W/2-165,60,330,43,"green",returnLobby,17)
    ui.watchNext=action(layer,"Next human match",W/2-165,107,330,43,"cyan",nextHuman,17)
	button(layer,"Spectating    /    View scores",W/2-176,9,352,45,function() show("score") end,U.dark,U.sun,17)
	makeMap(layer,12,H-180,164)
end

tooltip=function()
	if ui.skillInfo and (armed or os.clock()>=ui.skillUntil) then ui.skillInfo=nil end
	local index=ui.skillInfo
	if modal or ui.help or ui.exit or ui.gallery or not S.self or view~="fight" or ui.menu.Visible then
		ui.skillInfo=nil
		if tip then tip:Destroy() tip=nil end
		return
	end
	if index then skillCard(index) return end
	if not hover or armed or not input.MouseEnabled then
		if tip then tip:Destroy() tip=nil end
		return
	end
	local action,i=hover[1],hover[2]
	local o,description
	if action=="command" then
		o={name=i}
		description=hover[3]
	elseif action=="cast" then
		skillCard(i)
		return
	else
		local it=at(S.self.items,i)
		o=it and C.items[it.code]
		description=o and itemText(it.code)
	end
	local key=o and o.name.."|"..(description or "")
	if tip and tip.Name==key then return end
	if tip then tip:Destroy(); tip=nil end
	if o then
		local w=400
		tip=panel(layer,key,0,0,w,100,U.dark)
		tip.Active=false
		tip.ZIndex=7
		label(tip,o.name,10,5,w-20,25,18,U.sun,U.bold,"left")
		local h=paragraph(tip,description,10,34,w-20,15,U.text)+44
		tip.Size=px(w,h)
		tip.Position=px(W/2-w/2,max(4,(ui.ordersY or H)-8-h))
	end
end

local function setView(which)
    closeGallery()
	clearInspection()
	if layer then layer:Destroy() end
	layer=rect(stage,"Scene",0,0,W,H)
	ui,view={},which
	circleCode,page,modalKey,hover,tip,detail,toast=nil,nil,nil,nil,nil,nil,nil
	if which=="lobby" or which=="circle" then
		modal,armed,slot,shopUid=nil,nil,nil,nil
		makePens()
	elseif which=="fight" then
		makeCombat()
	elseif which=="spectate" then
		modal=nil
		drawSpectator()
	elseif which=="ended" then
		modal,armed,slot="score",nil,nil
	end
end
refresh=function()
	if not S or not stage or not W then return end
	local which=S.phase=="ended" and "ended" or S.phase=="fight" and (S.self and "fight" or "spectate") or "lobby"
	if which=="fight" and S.self.selecting then which="circle" end
	if view~=which or (which=="lobby" and ui.social~=(S.hub~=nil)) or (which=="fight" and (ui.teamId~=S.self.t or (ui.warmLabel~=nil)~=(S.warmup~=nil))) then setView(which) end
	if view=="lobby" or view=="circle" then
		updatePens()
		return
	end
	if view=="fight" then topVisible(not modal and not ui.help and not ui.exit) updateCombat() Hud.matchCard()
	elseif view=="spectate" then
        updateMap({})
        ui.watchPlay.Visible=S.queue~=nil
        ui.watchNext.Visible=S.queue~=nil
        ui.watchNext.Caption.Text=nextText()
    end
	if modal then
		local key=panelSignature()
		if key~=modalKey then renderModal(); modalKey=key end
		if page.tick then page.tick() end
		if page and page.nextHuman and S.queue then
            local m=S.mastery
            local note=m and (m.status~="" and m.status or (m.xp and "Practice "..m.xp.." XP")) or ""
            page.status.Text=note.."  •  "..(S.queue.reset or 0).."s"
            page.nextHuman.Visible=S.queue.pool~="battle"
            page.nextHuman.Caption.Text=nextText()
        elseif page and page.status and (modal=="score" or not S.self) then page.status.Text=asTime(floor(S.time))

		end
	elseif page then page.shade:Destroy(); page,modalKey=nil,nil end
	tooltip()
	if toast and toastEnd and os.clock()>toastEnd then toast.Visible=false end
end

show=function(what)
	ui.pingUntil=nil
	if view=="ended" or view=="lobby" or view=="circle" then return end
	if (not S.self and what and what~="score" and what~="guide") then return end
	if what=="repick" and not canRepick() then
		Hud.message("Repicking is unavailable.")
		return
	end
	if ui.menu then ui.menu.Visible=false end
	if armed then aim(nil) end
	if page then page.shade:Destroy(); page=nil end
	if what=="repick" then
		send("repick")
		what=nil
	end
	ui.skillInfo=nil
	if what==modal then what=nil end
    if what=="shop" then
        local v=vendor(shopUid)
        shopUid=v and v.uid
        if not v then what=nil; Hud.message("No shop available.") end
    end
	modal,modalKey,hover=what,nil,nil
	if modal~="shop" then shopUid=nil end
	refresh()
end
resize=function()
	local size=viewport.AbsoluteSize
	if size.X<=1 or size.Y<=1 then return end
	narrow=size.X/size.Y<1.05
	local targetW,targetH=narrow and 550 or 980,narrow and 816 or 464
	local scale=min(1.4,size.X/targetW,size.Y/targetH,max(.86,size.Y/743))
	hudScale=scale
	W,H=floor(size.X/scale),floor(size.Y/scale)
	if stage then stage:Destroy() end
	stage=rect(viewport,"Layout",0,0,W,H)
	local factor=Instance.new("UIScale")
	factor.Scale=scale
	factor.Parent=stage
	view,layer=nil,nil
	refresh()
end

function Hud.start(sender,focusOn,arm,adjustCamera,allowRightClick)
	hudTap=allowRightClick
	cameraAction=adjustCamera
	send,focus,aim=sender,focusOn,arm
	local gui=Instance.new("ScreenGui")
	gui.Name="Frostbound"
	gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
	gui.ResetOnSpawn=false
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder=5
	gui.Parent=player:WaitForChild("PlayerGui")
	viewport=rect(gui,"Viewport",0,0,1,1)
	viewport.Size=UDim2.fromScale(1,1)
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	guiService.MenuOpened:Connect(closeGallery)
	input.InputBegan:Connect(function(event)
		if view~="fight" or not ui.skillInfo then return end
		local kind=event.UserInputType
        if tip and tip.Active then
            local offset=event.Position
            local origin=tip.AbsolutePosition+guiService:GetGuiInset()
            local size=tip.AbsoluteSize
            if offset.X>=origin.X and offset.X<=origin.X+size.X and offset.Y>=origin.Y and offset.Y<=origin.Y+size.Y then
                ui.skillUntil=os.clock()+3.5
                return
            end
        end
        if kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.MouseButton2 then
			details(nil)
		end
	end)
    guiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
		if ui.placeTop then ui.placeTop() end
	end)
	resize()
end
-- Reuse existing non-modal text. The next ordinary snapshot restores it.
function Hud.preparing(ready,total,seconds)
    local count=if total and total>0 then string.format("  %d/%d",ready,total) else ""
    local title="Preparing heroes"..count.."  ·  "..math.ceil(seconds).."s"
    if view=="lobby" and ui.title then
        ui.title.Text=title
        ui.subtitle.Text="Starting shortly"
    end
end
-- Resolve the award by server time and uid, not by parsing combat chat.
-- This passive strip belongs to the current safe-area layer. It cannot
-- intercept a command or move the field camera.
do
    local lastTime,lastId
    function Hud.duelNotice()
        local win=S.duelWin
        if S.phase~="fight" or S.duel then
            lastTime,lastId=nil,nil
            if ui.dismissDuel then ui.dismissDuel() end
            return
        end
        if not win or (lastTime==win.at and lastId==win.uid) then return end
        lastTime,lastId=win.at,win.uid
        local elapsed=S.time-win.at
        if elapsed<0 or elapsed>1.4 or not layer or not (view=="fight" or view=="spectate")
            or modal or ui.help or ui.exit or armed or (ui.menu and ui.menu.Visible) then return end
        local hero=C.units[win.code]
        if not hero then return end
        if ui.dismissDuel then ui.dismissDuel() end
        local still=guiService.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        local card=rect(layer,"DuelWinner",0,0,342,120)
        card.Active=false
        card.ZIndex=12
        local factor=Instance.new("UIScale")
        local size=min(1.15/hudScale,(W-20)/342,H*.295/120)
        factor.Scale=size
        factor.Parent=card
        local x=floor((W-342*size)/2)
        local y=ui.top and 8 or 62
        local function clear(widget)
            if not widget or not widget.Visible then return end
            local scale=widget:FindFirstChildOfClass("UIScale")
            local zoom=scale and scale.Scale or 1
            local left=widget.Position.X.Offset
            if left<x+342*size+4 and left+widget.Size.X.Offset*zoom>x-4 then
                y=max(y,widget.Position.Y.Offset+widget.Size.Y.Offset*zoom+10)
            end
        end
        if ui.top then for _,widget in ui.top do clear(widget) end end
        clear(ui.watchPlay)
        clear(ui.watchNext)
        clear(ui.feed)
        card.Position=px(x,y)
        local mine=S.self and S.self.uid==win.uid
        local ok,animate=pcall(function()
            local pieces=require(script.Parent.Pieces)
            return Crown.champion(card,win,hero.name,mine,still,pieces.champion)
        end)
        if not ok then
            card:Destroy()
            warn("Duel portrait unavailable",animate)
            return
        end
        -- Retain the ordinary winner announcement if the card couldn't mount.
        if toast and toast.Visible and toast.Announcement.Text==win.name.." won the arena and earned "..win.prize.." gold." then
            toast.Visible=false
        end
        local started=os.clock()
        local duration=2.8-elapsed
        local tick,interrupt
        local closed=false
        local function stop()
            if closed then return end
            closed=true
            if tick then tick:Disconnect() end
            if interrupt then interrupt:Disconnect() end
            if ui.dismissDuel==stop then ui.dismissDuel=nil end
            if card.Parent then card:Destroy() end
        end
        ui.dismissDuel=stop
        local nextPose=0
        local function showFrame()
            local age=os.clock()-started
            if not card.Parent or not layer or card.Parent~=layer or age>=duration or modal or armed or ui.help or ui.exit
                or (ui.menu and ui.menu.Visible) or S.phase~="fight" or S.duel then stop() return end
            if still or age<nextPose then return end
            nextPose=age+(input.TouchEnabled and 1/30 or 1/45)
            local intro=1-math.min(1,age/.21)
            local outro=math.max(0,(age-duration+.21)/.21)
            factor.Scale=size*(1-.055*intro^2-.09*outro^2)
            card.Position=px(x+(size-factor.Scale)*171,y-7*intro^2)
            animate(age)
        end
        tick=game:GetService("RunService").RenderStepped:Connect(showFrame)
        interrupt=input.InputBegan:Connect(function(e)
            local kind=e.UserInputType
            if kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.MouseButton2
                or kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.Keyboard or kind==Enum.UserInputType.Gamepad1 then stop() end
        end)
        showFrame()
    end
end

-- A read-only overlay. Keep world taps and clicks available under the card.
function Hud.matchCard()
    if not ui.top then return end
    local card=ui.matchCard
    if not card then
        local box=Instance.new("Frame")
        box.Name="HeroStandings"
        box.BackgroundColor3=Color3.fromRGB(9,19,37)
        box.BackgroundTransparency=.5
        box.BorderSizePixel=0
        box.Active=false
        box.Parent=layer
        Instance.new("UICorner",box).CornerRadius=UDim.new(0,7)
        card={box=box,rows={}}
        ui.matchCard=card
    end
    local box=card.box
    local shop=ui.top[6]
    box.Visible=shop.Visible and not S.warmup and S.heroes~=nil and #S.heroes>0
    if not box.Visible then return end
    local y=max(6,shop.Position.Y.Offset+shop.Size.Y.Offset+7)
    local console=layer:FindFirstChild("BattleConsole")
    local space=(console and console.Position.Y.Offset or H*.70)-y-7
    local w=clamp(floor(W*.21),184,248)
    local count=#S.heroes
    local h=clamp(floor(space/(1+count)),14,21)
    box.Position=px(W-w-9,y)
    box.Size=px(w,h*(count+1)+5)
    local function field(x,width,alignment)
        local l=Instance.new("TextLabel")
        l.BackgroundTransparency=1
        l.Font=Enum.Font.GothamBold
        l.TextStrokeTransparency=.52
        l.TextXAlignment=alignment
        l.TextTruncate=Enum.TextTruncate.AtEnd
        l.Parent=box
        l.Size=px(width,h)
        l.Position=px(x,2)
        return l
    end
    local function row(i,name,kills,points,tint)
        local r=card.rows[i]
        if not r then
            local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
            r={field(8,w-103,left),field(w-95,37,right),field(w-56,48,right)}
            card.rows[i]=r
        end
        for j,l in ipairs(r) do
            l.Visible=true
            l.Position=px(l.Position.X.Offset,2+(i-1)*h)
            l.Size=px(l.Size.X.Offset,h)
            l.TextSize=min(i==1 and 12 or 14,h-2)
            l.TextColor3=if j==1 or i==1 then tint else U.text
        end
        r[1].Text=name
        r[2].Text=tostring(kills)
        r[3].Text=tostring(points)
    end
    row(1,"HERO","KILLS","PTS",Color3.fromRGB(206,224,246))
    local n=1
    for team=1,2 do
        for _,hero in ipairs(S.heroes) do
            if hero.t~=team then continue end
            n+=1
            local d=C.units[hero.code]
            local name=d and d.name or hero.name or "Hero"
            if hero.uid==S.self.uid then name="• "..name end
            row(n,name,hero.kills or 0,hero.matchPoints or 0,
                team==1 and Color3.fromRGB(255,215,128) or Color3.fromRGB(215,180,255))
        end
    end
    for i=n+1,#card.rows do for _,l in ipairs(card.rows[i]) do l.Visible=false end end
end

-- Read the same credited totals as the scorecard. Never infer a kill from a hit.
do
    local previous
    function Hud.killNotice()
        local me=S.self
        if view~="fight" or S.phase~="fight" or not me or S.warmup then
            previous=nil
            if ui.kill then ui.kill.stop() end
            return
        end
        local old=previous
        previous={uid=me.uid,time=S.time or 0,h=me.kills or 0,m=me.unitKills or 0}
        if not old or old.uid~=me.uid or previous.time<old.time or ui.dismissDuel or S.duel then
            if ui.kill then ui.kill.stop() end
            return
        end
        local heroes,mobs=previous.h-old.h,previous.m-old.m
        if heroes<0 or mobs<0 or heroes+mobs==0 or not layer or modal or ui.help or ui.exit then return end
        local now=os.clock()
        local k=ui.kill
        if k and not k.card.Parent then k.stop() k=nil end
        if not k then
            local still=guiService.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
            local card=rect(layer,"PersonalKill",0,0,342,120)
            card.Active=false
            card.ZIndex=11
            local size=min(.76/hudScale,W*.34/342,H*.17/120)
            local scale=Instance.new("UIScale",card)
            scale.Scale=size
            local x=floor((W-342*size)/2)
            local y=7
            for _,g in ui.top or {} do
                local z=g:FindFirstChildOfClass("UIScale")
                if g.Visible then y=max(y,g.Position.Y.Offset+g.Size.Y.Offset*(z and z.Scale or 1)+6) end
            end
            card.Position=px(x,y)
            local ok,pose,caption=pcall(function()
                return Crown.champion(card,{t=me.t,code=me.code,kill=true},nameOf(me.code),true,still,require(script.Parent.Pieces).champion)
            end)
            if not ok or not caption then card:Destroy() return end
            k={card=card,h=0,m=0,caption=caption,start=now,pulse=now,untilAt=now+1}
            ui.kill=k
            local tick
            k.stop=function()
                if tick then tick:Disconnect() tick=nil end
                if ui.kill==k then ui.kill=nil end
                card:Destroy()
            end
            local nextPose=0
            tick=game:GetService("RunService").RenderStepped:Connect(function()
                local t=os.clock()
                if t>=k.untilAt or not card.Parent or card.Parent~=layer or ui.dismissDuel or modal or ui.help or ui.exit
                    or view~="fight" or (ui.menu and ui.menu.Visible) then k.stop() return end
                if still or t<nextPose then return end
                nextPose=t+1/30
                local pop=max(0,1-(t-k.pulse)/.17)
                local tail=max(0,1-(k.untilAt-t)/.16)
                scale.Scale=size*(1-.08*pop^2-.09*tail^2)
                card.Position=px(x+171*(size-scale.Scale),y-5*pop^2)
                pose(min(t-k.start,1.22))
            end)
        end
        k.h+=heroes
        k.m+=mobs
        k.pulse=now
        k.untilAt=now+(k.h>0 and 1.55 or .88)
        k.caption(k.h,k.m)
    end
end

function Hud.update(state)
	S=state
	if view=="fight" and armed and S.self and S.self.alive==false then
		-- Clear both input and HUD targeting. Hud.aiming refreshes the fight view.
		aim(nil)
	else
		refresh()
	end
	Hud.duelNotice()
    Hud.killNotice()
end
-- MouseLocation and TouchTap use viewport pixels. The inset ScreenGui reports
-- AbsolutePosition in GUI coordinates. Only opaque console bounds or active
-- top-level controls intercept the field, never the crest overhang.
function Hud.captures(point,inset)
    if view=="lobby" and ui.gallery then
        local panel=ui.gallery.shade
        local at,size=panel.AbsolutePosition,panel.AbsoluteSize
        local x,y=point.X-inset.X-at.X,point.Y-inset.Y-at.Y
        if x>=0 and x<size.X and y>=0 and y<size.Y then return true end
    end
	if view~="fight" or not layer then return nil end
	local x,y=point.X,point.Y
	if ui.touchPages then
        for _,frame in pairs(ui.touchPages) do
            local at,size=frame.AbsolutePosition,frame.AbsoluteSize
            if frame.Visible and x>=at.X+inset.X and x<at.X+inset.X+size.X
                and y>=at.Y+inset.Y and y<at.Y+inset.Y+size.Y then return true end
        end
    end
for _,g in layer:GetChildren() do
		if g:IsA("GuiObject") and g.Visible and (g.Active or g:IsA("GuiButton") or g:IsA("ScrollingFrame")) then
			local at,size=g.AbsolutePosition,g.AbsoluteSize
			if x>=at.X+inset.X and x<at.X+inset.X+size.X and y>=at.Y+inset.Y and y<at.Y+inset.Y+size.Y then return true end
		end
	end
	return false
end
function Hud.walkBlocked()
    if S and S.hub and ui and ui.gallery then return true end
    if ui and ui.teamBox and ui.teamBox.Visible then return true end
    if ui and ui.exit then return true end
	return not view or ui.help~=nil or modal~=nil or (ui.menu and ui.menu.Visible)
end
function Hud.blocked()
    if S and S.hub and ui and (ui.gallery or ui.menu.Visible) then return true end
    if ui and ui.teamBox and ui.teamBox.Visible then return true end
    if ui and ui.exit then return true end
    return not view or ui.help~=nil or modal~=nil
end
function Hud.hover(code)
	if ui.help or ui.gallery or view~="circle" then return end
	if code then ui.previewUntil=os.clock()+1.6
	elseif circleCode and os.clock()<(ui.previewUntil or 0) then return end
	if circleCode==code then return end
	circleCode=code
	penSummary()
end
function Hud.controlled()
    return view=="fight" and ui.units and ui.units.actor()
end
function Hud.returnHero()
    return view=="fight" and ui.units and ui.units.clear()
end
function Hud.unitClick(best,x,y,order,touch)
    if view~="fight" or not ui.units then return false end
    return ui.units.click(best,x,y,order,touch)
end
function Hud.aiming(action,i)
    if action then Hud.returnHero() end
	if action then ui.pingUntil=nil ui.skillInfo=nil hover=nil end
	armed,slot=action,i
	if view=="fight" then refresh() end
end
function Hud.openShop(uid)
    if view~="fight" or Hud.blocked() or not S.self or not vendor(uid) then return false end
    shopUid=uid
    show("shop")
    return true
end
function Hud.inspect(a)
	if ui.skillInfo or (hover and hover[1]=="cast") then details(nil) end
	if view~="fight" or Hud.blocked() or armed or not S.self or not S.self.alive then return end
	if not a or a.uid==S.self.uid or a.hp<=0 then clearInspection() return end
	Hud.returnHero()
	if detail and detail.actor.uid==a.uid and os.clock()<detail.sent+.15 then return end
	ui.inspect.Visible=false
	releaseFace()
	inspectSeq+=1
	detail={actor=a,seq=inspectSeq,sent=os.clock(),expiry=os.clock()+1}
	send("inspect",a.uid,inspectSeq,S.self.uid,S.time)
end
function Hud.inspected()
	if detail and os.clock()>=detail.expiry then clearInspection() end
	return detail and detail.actor
end
function Hud.receipt(id,uid)
    local d=C.items[id] or C.units[id]
    if not d then return end
    local message=id=="o00B" and "Building removed" or d.name.."  •  Order confirmed"
    if id=="opeo" or id=="o006" then
        ui.hintOff=true
        message=d.name.." hired • Units [U] → Build"
    elseif not rules.waves[id] and (id=="e001" or id=="u001" or table.find(C.units.nC05.shop,id)) then
        message=d.name.." hired • Select via Units [U]"
    end
    if C.items[id] then ui.recentItem=d.name ui.itemUntil=os.clock()+2.8 end
    if modal=="shop" and shopUid==uid and page and page.receipt then
        page.receipt(message)
    else Hud.message(message) end
end
function Hud.message(msg)
	if not layer then return end
	-- Economy.onDeath broadcasts a single plain-text line. Reuse one passive feed slot.
	if view=="fight" and type(msg)=="string" and msg:find(" defeated ",1,true) then
		if not ui.feed then
			local w=min(W*.46,330)
			local y=(narrow or W<900) and 107 or 58
			ui.feed=legend(layer,"",W-w-9,y,w,26,14,U.text)
			ui.feed.BackgroundColor3=coal
			ui.feed.BackgroundTransparency=.18
			ui.feed.Active=false
			U.round(ui.feed,5)
			U.stroke(ui.feed,steel,1)
		end
		local feed=ui.feed
        local standings=ui.matchCard and ui.matchCard.box
        if standings and standings.Visible then
            feed.Position=px(feed.Position.X.Offset,standings.Position.Y.Offset+standings.Size.Y.Offset+4)
        end
		feed.Text=msg
		feed.Visible=true
		ui.feedUntil=os.clock()+2.3
		task.delay(2.35,function()
			if ui.feed==feed and os.clock()>=ui.feedUntil then feed.Visible=false end
		end)
		return
	end
	if not toast then
		local w=min(W-24,365)
		local y=view=="fight" and ((narrow or W<900) and 139 or 89) or narrow and 164 or 90
		toast=panel(layer,"Message",view=="fight" and W-w-9 or W/2-w/2,y,w,36,coal,steel)
		toast.Active=false
		toast.ZIndex=15
		legend(toast,"",10,1,w-20,34,16,U.text).Name="Announcement"
	end
	toast.Announcement.Text=tostring(msg)
	toast.Visible=true
	toastEnd=os.clock()+2.8
	local source=toast
	task.delay(2.85,function()
		if toast==source and os.clock()>=toastEnd then toast.Visible=false end
	end)
end
local panels={I="bag",B="shop",G="score",V="guide",P="repick"}
local numbers={"One","Two","Three","Four","Five","Six"}
function Hud.key(key)
    if view=="circle" and S.self and S.self.pickKey and (key=="X" or key=="Escape") then
        send("cancelPick",S.self.pickKey)
        return true
    end
    if ui and ui.firstMatch and ui.firstMatch.Visible and (key=="Escape" or key=="X") then
        briefed=true ui.guideOpen=false ui.firstMatch.Visible=false return true
    end
    if ui and ui.gallery and (key=="Escape" or key=="X") then closeGallery() refresh() return true end
    if view=="lobby" and (key=="Escape" or key=="X") and not ui.help and not ui.menu.Visible then
        if ui.moreOpen or ui.playOpen then
            ui.moreOpen,ui.playOpen,ui.board.Visible=false,false,false
            refresh()
            return true
        elseif ui.offer.root.Visible then ui.offer.close() return true end
    end
    if ui and ui.teamBox and ui.teamBox.Visible then
        if ui.switching and (key=="Escape" or key=="X") then ui.switching=false refresh() end
        return true
    end
    if ui and ui.exit then
        if key=="X" or key=="Escape" then closeExit() end
        return true
    end
	if ui.help then
		if key=="X" or key=="Escape" then closeHelp() end
		return true
	end
	if ui.skillInfo and (key=="Escape" or key=="X") then details(nil) return true end
	if ui.pingUntil and (key=="X" or key=="Escape") then ui.pingUntil=nil refresh() return true end
	if (key=="X" or key=="Escape") and ui.menu and ui.menu.Visible then ui.menu.Visible=false; return true end
	if not S or not view or view=="lobby" or view=="circle" or view=="ended" then return false end
	if modal=="bag" and page and page.pick then
		local i=table.find(numbers,key)
		if i then page.pick(i) return true end
	end
	if key=="X" or key=="Escape" then
		if modal or armed then show(nil); return true end
		if detail then clearInspection() return true end
        if Hud.returnHero() then return true end
    elseif key=="U" and not modal and not armed and ui.units then return ui.units.cycle()
	elseif key=="P" and ui.openRepick and S.self and S.self.tokenPack then
        if modal or armed then show(nil) end
        ui.openRepick()
        return true
    elseif panels[key] then show(panels[key]); return true
	elseif not modal and S.self then
		local i=table.find(numbers,key)
		if i then
			if S.self.duelAuto and (input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.RightControl)) then
                duelToggle(at(S.self.abilityCodes,i))
                return true
            end
            local item=input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(Enum.KeyCode.RightShift)
			activate(item and "use" or "cast",i)
			return true
		end
		if key=="T" and S.self.duelAuto then duelToggle("attack") return true end
        if key=="RightBracket" then send("route",(S.teams[S.self.t].route or 2)%3+1); return true end
	end
	return false
end

-- Studio launch follows the scaled lobby row, including on compact displays.
function Hud.trainingDock()
    if view=="lobby" and ui.social then
        -- Leave a dedicated cell for the private Studio training launcher.
        return ui.studioAnchor,not ui.profile.Visible or ui.board.Visible or ui.gallery~=nil
    end
    if view=="lobby" and ui.profile then return ui.profile,not ui.profile.Visible or ui.teamBox.Visible or ui.board.Visible or ui.gallery~=nil end
end
return Hud

