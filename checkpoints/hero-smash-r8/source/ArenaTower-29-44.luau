-- One local view per seat. The server, never a client-side prediction, owns battle state.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RunService=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Rules=require(Shared.TowerRules)
local C=require(Shared.ArenaConfig)
local Diorama=require(script.Parent.TowerDiorama)
local UI=require(script.Parent.FrostUI)
local Arena={}
Arena.__index=Arena
local D=UDim2.fromOffset
local hex=Color3.fromHex
local sky,ivory,gold,ink,cyan,red=hex("B1D8ED"),hex("FFF2CD"),hex("FFD27A"),hex("0B1527"),hex("69F2E7"),hex("FF8278")
local border,sapphire,slate,rose,shine=hex("537895"),hex("204986"),hex("182F4C"),hex("65243D"),hex("F3FDFF")
local function widget(parent,class,name,color)
	local a=Instance.new(class)
	a.Name=name
	a.BorderSizePixel=0
	a.BackgroundColor3=color or ink
	a.BackgroundTransparency=if color then 0 else 1
	a.Size=UDim2.fromScale(1,1)
	if class=="TextButton" then
		a.Text=""
		a.AutoButtonColor=true
		a.Active=true
	end
	a.Parent=parent
	return a
end
local function frame(p,n,c)
	return widget(p,"Frame",n,c)
end
local function place(a,x,y,w,h)
	a.Position=D(math.round(x),math.round(y))
	a.Size=D(math.max(1,math.round(w)),math.max(1,math.round(h)))
end
local function box(parent,class,name,color,edge,r)
	local f=widget(parent,class,name,color)
	UI.round(f,r or 9)
	local stroke=UI.stroke(f,edge or border,1.4)
	local grad=Instance.new("UIGradient")
	grad.Color=ColorSequence.new(hex("FFFFFF"),hex("989FBA"))
	grad.Rotation=90
	grad.Parent=f
	return f,stroke
end
local function label(parent,name,text,color,max,font)
	local a=widget(parent,"TextLabel",name)
	a.TextColor3=color
	a.Text=text
	a.TextSize=max
	a.TextScaled=true
	a.Font=font or Enum.Font.GothamBold
	local limit=Instance.new("UITextSizeConstraint")
	limit.MinTextSize=9
	limit.MaxTextSize=max
	limit.Parent=a
	return a
end
local function button(parent,name,title,color,edge)
	local a=box(parent,"TextButton",name,color,edge)
	local t=label(a,"Caption",title,ivory,17)
	t.Size=UDim2.new(1,-10,1,-6)
	t.Position=D(5,3)
	return a
end
local function teamScore(parent,title,tint)
	local a=box(parent,"Frame",title,slate,border)
	local score=label(a,"Integrity",title,tint,18)
	local stops=label(a,"Intercepted","",sky,13)
	local track=frame(a,"Health track",ink)
	local fill=frame(track,"Core health",tint)
	UI.round(track,3)
	UI.round(fill,3)
	return {box=a,score=score,track=track,fill=fill,stops=stops,title=title,tint=tint}
end
local function positionScore(a,x,y,w,h)
	place(a.box,x,y,w,h)
	place(a.score,5,1,w-10,h*.43)
	place(a.track,9,h*.49,w-18,5)
	place(a.stops,4,h*.49+6,w-8,h*.51-7)
end
local function updateScore(a,value,count)
	a.score.Text=a.title.."  "..value
	a.fill.Size=UDim2.fromScale(value/Rules.CORE,1)
	a.fill.BackgroundColor3=if value<=30 then red else a.tint
	a.stops.Text=count.." stopped"
end

local function card(parent,code,slot)
	local a,outline=box(parent,"TextButton",C.names[code],slate,border)
	local face=frame(a,"Portrait",ink)
	UI.round(face,7)
	face.ClipsDescendants=true
	local fallback=label(face,"Number",tostring(slot),gold,23)
	local name=label(a,"Hero",C.names[code],ivory,17)
	local skill=label(a,"Ability","",sky,13)
	local progress=frame(a,"Cooldown",cyan)
	UI.round(progress,2)
	return {code=code,role=Rules.roles[code],box=a,outline=outline,face=face,name=name,skill=skill,progress=progress,number=fallback}
end
local function positionCard(a,x,y,w,h)
	place(a.box,x,y,w,h)
	local small=w<127
	local face=math.clamp(math.floor(math.min(w*.33,h-14)),26,61)
	local rowX=face+11
	local rowW=w-rowX-4
	place(a.face,6,math.floor((h-face-3)/2),face,face)
	if a.portrait then
		a.portrait.AnchorPoint=Vector2.new(.5,.5)
		a.portrait.Position=UDim2.fromScale(.5,.5)
		a.portrait.Size=D(face,face)
	end
	a.name.Text=if small then string.match(C.names[a.code],"%S+") else C.names[a.code]
	place(a.name,rowX,3,rowW,h*.47)
	place(a.skill,rowX,h*.5-1,rowW,h*.38)
end

local function createModal(self)
	local shade=widget(self.root,"TextButton","Confirm exit",ink)
	shade.Visible=false
	shade.Modal=true
	shade.BackgroundTransparency=0
	shade.Size=UDim2.new(1,360,1,280)
	shade.Position=D(-180,-140)
	shade.ZIndex=19
	local sheet=box(shade,"Frame","Retreat",slate,gold,13)
	sheet.AnchorPoint=Vector2.new(.5,.5)
	sheet.Position=UDim2.fromScale(.5,.5)
	sheet.Size=D(312,162)
	sheet.Active=true
	local title=label(sheet,"Title","Leave the defence?",ivory,27,Enum.Font.Garamond)
	place(title,10,8,292,34)
	local body=label(sheet,"Consequence",if self.data.pvp then "You forfeit this match and earn no XP." else "Earlier campaign victories stay saved.",sky,14)
	body.TextWrapped=true
	place(body,17,44,278,44)
	local stay=button(sheet,"Stay","Keep playing",sapphire,cyan)
	place(stay,14,100,147,48)
	local leave=button(sheet,"Leave","Leave",rose,red)
	place(leave,171,100,127,48)
	require(script.Parent.ArenaExit)(self.root,sheet,title,body,stay,leave,if self.data.pvp then "TOWER DEFENCE   /   PvP" else "TOWER DEFENCE   /   CAMPAIGN")
	stay.Activated:Connect(function() shade.Visible=false end)
	leave.Activated:Connect(function()
		if self.exiting then return end
		self.exiting=true
		self.leave()
	end)
	self.confirm=shade
end

function Arena:layout()
	if self.dead then return end
	local size=self.root.AbsoluteSize
	local w,h=math.floor(size.X),math.floor(size.Y)
	if w<1 or h<1 then return end
	local pad=if w<640 then 5 else 10
	local gap=if w<640 then 5 else 8
	local top=math.clamp(math.floor(h*.105),44,66)
	local bottom=math.clamp(math.floor(h*.164),51,80)
	local tip=if h<225 then 0 else math.clamp(math.floor(h*.058),20,29)
	self.tipBox.Visible=tip>0
	local control=math.clamp(math.floor(w*.082),46,80)
	local score=math.clamp(math.floor(w*(if self.rival then .201 else .248)),77,239)
	local first=pad
	positionScore(self.score,first,pad,score,top)
	local middle=pad+score+gap
	local endX=w-pad-control*2-gap
	place(self.exit,w-pad-control,pad,control,top)
	place(self.help,endX,pad,control,top)
	if self.rival then
		endX-=score+gap
		positionScore(self.rival,endX,pad,score,top)
	end
	local titleW=endX-middle-gap
	place(self.title,middle,pad,titleW,top)
	place(self.mapName,6,1,titleW-12,top*.55)
	place(self.wave,6,top*.51,titleW-12,top*.45)
	local row=math.min(w-2*pad,1040)
	local buttonW=math.floor(row*.244)
	local cardW=math.floor((row-buttonW-3*gap)/3)
	local offset=math.floor((w-row)*.5)
	local rowY=h-bottom-pad
	for i,a in self.cards do positionCard(a,offset+(cardW+gap)*(i-1),rowY,cardW,bottom) end
	place(self.cast,offset+3*(cardW+gap),rowY,buttonW,bottom)
	place(self.castName,4,4,buttonW-8,bottom*.48)
	place(self.castStatus,4,bottom*.5,buttonW-8,bottom*.4)
	local tipW=math.min(row,641)
	place(self.tipBox,(w-tipW)*.5,rowY-tip-5,tipW,tip)
	self.scene:layout(w,h,top+pad+2,bottom+pad+tip+7)
	local target=math.clamp(math.floor(self.scene.scale*10),44,112)
	local badge=math.clamp(math.floor(self.scene.scale*4.23),18,32)
	for i,p in self.pads do
		local x,y=self.scene:padPosition(i)
		-- Keep two independent 44 px hit areas even on short gesture-inset screens.
		-- The visible sigil stays on its physical plinth.
		local rowCenter=(top+pad+rowY-tip-5)*.5
		local hitY=if i%2==1 then math.min(y,rowCenter-target*.5-1) else math.max(y,rowCenter+target*.5+1)
		place(p.hit,x-target*.5,hitY-target*.5,target,target)
		local dy=if self.occupied[i] then math.floor(target*.31) else 0
		place(p.mark,(target-badge)*.5,(target-badge)*.5+dy+y-hitY,badge,badge)
	end
	self.titleWidth=titleW
end

function Arena:note(text)
	self.noteUntil=os.clock()+1.22
	self.notice=text
end
function Arena:canAct()
	return not self.dead and not self.exiting and not self.confirm.Visible and not self.state.over
end
function Arena:choose(slot)
	if not self:canAct() then return end
	self.selected=slot
	self.scene:select(slot)
	self:note(self.cards[slot].role.hint)
	self:sync()
end
function Arena:move(pad)
	if not self:canAct() then return end
	local index=self.selected
	local h=self.state.heroes[index]
	local other=self.occupied[pad]
	if other==index then
		self.scene:select(index)
		self:note("Tap another pedestal to move. Two heroes can swap.")
		return
	end
	local target=if other then self.state.heroes[other] else nil
	if h[4]>0 or (target and target[4]>0) then
		self:note("That defender is stunned.")
	elseif h[3]>0 or (target and target[3]>0) then
		self:note("Wait for movement to recover.")
	else
		self.event:FireServer(self.data.id,"move",index,pad)
		self.scene:select(index)
	end
end
local function inRange(s,h,stage,role)
	local pad=Rules.pads[h[1]]
	for _,m in s.mobs do
		local x,z=Rules.point(stage,m[3],m[4])
		if (x-pad[1])^2+(z-pad[2])^2<=role.range^2 then return true end
	end
	return false
end
function Arena:use()
	if not self:canAct() then return end
	local u=self.state.heroes[self.selected]
	if u[4]>0 then self:note("Stunned! Watch for a red pedestal.")
	elseif u[5]>0 then self:note("Wait for your defender to land.")
	elseif u[2]>0 then self:note("Your ability is recovering.")
	elseif not inRange(self.state,u,self.data.stage,self.cards[self.selected].role) then
		self.scene:select(self.selected)
		self:note("No target in reach. Move closer or wait for the next enemy.")
	else
		self.event:FireServer(self.data.id,"cast",self.selected)
		self.noteUntil=0
	end
end
local function clock(ticks)
	return string.format("%.1fs",ticks/Rules.HZ)
end

function Arena:sync()
	local s=self.state
	local occ={}
	local boss
	for _,m in s.mobs do
		if m[2]==4 then boss=m end
	end
	updateScore(self.score,s.core,s.stops)
	if self.rival then updateScore(self.rival,s.rivalCore,s.rivalStops) end
	local wave=if s.age<0 then "In "..math.ceil(-s.age/Rules.HZ).."s" else "Wave "..s.wave.." / 5"
	local prefix=if self.data.pvp then C.kits[self.data.kit] else C.tiers[self.data.tier]
	self.wave.Text=if (self.titleWidth or 0)>=144 then prefix.."   ·   "..wave else wave
	self.mapName.Text=if boss then C.names[self.data.boss] else self.data.map
	self.mapName.TextColor3=if boss then red else ivory
	for i,a in self.cards do
		local u=s.heroes[i]
		local selected=i==self.selected
		local inReach=inRange(s,u,self.data.stage,a.role)
		occ[u[1]]=i
		local stunned=u[4]>0
		local available=not stunned and u[5]==0 and u[2]==0 and inReach
		local color=if stunned then red elseif available then cyan else sky
		a.outline.Color=if selected then gold elseif available then cyan else border
		a.outline.Thickness=if selected then 2.4 else 1
		a.box.BackgroundColor3=if selected then sapphire else slate
		a.skill.Text=if stunned then "Stunned" elseif u[2]>0 then clock(u[2]) elseif available then "Ready" else a.role.title
		a.skill.TextColor3=color
		a.progress.BackgroundColor3=if available then cyan else border
		local duration=math.round(a.role.cool*(if self.data.kit==3 then .84 else 1))
		a.progress.Position=UDim2.new(0,6,1,-5)
		a.progress.Size=UDim2.new(math.clamp(1-u[2]/duration,0,1),-12*(1-u[2]/duration),0,3)
		if selected then
			self.castName.Text=a.role.cast
			self.castStatus.Text=if stunned then "Stun  "..clock(u[4]) elseif u[5]>0 then "Moving" elseif u[2]>0 then clock(u[2]) elseif available then "CAST" else "No target"
			self.cast.BackgroundColor3=if available then hex("146561") elseif stunned then rose else slate
			self.castEdge.Color=if available then gold else border
			self.castStatus.TextColor3=if available then gold else color
		end
	end
	local changed=false
	for i,p in self.pads do
		local owner=occ[i]
		local chosen=owner==self.selected
		local danger=s.warning==i
		local stunned=owner and s.heroes[owner][4]>0
		p.text.Text=if danger then "!" elseif owner then tostring(owner) else "+"
		p.text.TextColor3=if danger then ivory elseif chosen then gold else shine
		p.mark.BackgroundColor3=if danger or stunned then rose elseif owner then slate else sapphire
		p.outline.Color=if danger or stunned then red elseif chosen then gold elseif owner then sky else cyan
		if owner~=self.occupied[i] then changed=true end
	end
	self.occupied=occ
	if changed then self:layout() end
	local tip
	if s.over then
		if s.core==0 then
			tip=if self.data.pvp then "Core destroyed   ·   Waiting for the other lane" else "Core destroyed"
		elseif self.data.pvp then tip="Defence complete"
		elseif s.bossStopped then tip="Captain defeated   ·   Core defended"
		else tip="The captain reached the core" end
	elseif s.waiting then
		tip="Wave clear   ·   Waiting for the other lane"
	elseif s.warning>0 and occ[s.warning] then
		tip="Move "..C.names[self.cards[occ[s.warning]].code].." off the red circle!   "..clock(s.hitIn)
	elseif os.clock()<self.noteUntil then tip=self.notice
	elseif boss then tip="Stop "..C.names[self.data.boss].."   ·   "..math.ceil(boss[5]*100).."% health"
	elseif s.wave==5 then tip="Final wave   ·   Stop "..C.names[self.data.boss].." before the core"
	elseif s.age<0 or s.wave==1 then
		tip=if Input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
			then "1–3 select   ·   Click a pedestal to move   ·   E casts"
			else "Pick a hero. Tap a pedestal to move or Cast to attack."
	elseif s.heroes[self.selected][3]>0 then tip="Move again in "..clock(s.heroes[self.selected][3])
	elseif self.data.pvp then tip="Higher core health wins. Most stops break a tie."
	else tip=self.cards[self.selected].role.hint end
	self.tip.Text=tip
	self.tip.TextColor3=if s.warning>0 and occ[s.warning] then red else ivory
end

local function build(self,gui,portrait)
	local host=Instance.new("ScreenGui")
	host.Name="TowerDefence"
	host.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
	host.ClipToDeviceSafeArea=false
	host.ResetOnSpawn=false
	host.DisplayOrder=41
	host.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	self.host=host
	local root=frame(host,"Defence controls")
	root.Active=true
	self.root=root
	self.scene=Diorama.new(root,self.data)
	self.score=teamScore(root,"Core",cyan)
	if self.data.pvp then self.rival=teamScore(root,"Rival",red) end
	self.title=box(root,"Frame","Encounter",ink,border)
	self.mapName=label(self.title,"Stage",self.data.map,ivory,21,Enum.Font.GothamBlack)
	self.wave=label(self.title,"Wave","",gold,15)
	self.help=button(root,"Help","Help",sapphire,border)
	self.exit=button(root,"Exit","Exit",slate,border)
	self.tipBox=box(root,"Frame","Battle hint",ink,border,6)
	self.tipBox.BackgroundTransparency=.1
	self.tip=label(self.tipBox,"Hint","",ivory,15)
	self.tip.Position=D(6,1)
	self.tip.Size=UDim2.new(1,-12,1,-2)
	for i,code in self.data.team do
		local a=card(root,code,i)
		self.cards[i]=a
		a.box.Activated:Connect(function() self:choose(i) end)
	end
	self.cast,self.castEdge=box(root,"TextButton","Cast ability",sapphire,gold)
	self.castName=label(self.cast,"Name","",ivory,21)
	self.castStatus=label(self.cast,"State","",cyan,16)
	self.cast.Activated:Connect(function() self:use() end)
	for i=1,#Rules.pads do
		local hit=widget(root,"TextButton","Pedestal "..i)
		hit.ZIndex=3
		local mark,outline=box(hit,"Frame","Sigil",sapphire,cyan,32)
		local text=label(mark,"Position","+",shine,19)
		self.pads[i]={hit=hit,mark=mark,outline=outline,text=text}
		hit.Activated:Connect(function() self:move(i) end)
	end
	for _,object in root:GetChildren() do
		if object:IsA("GuiObject") and object~=self.scene.view and object.ZIndex<3 then object.ZIndex=5 end
	end
	createModal(self)
	self.exit.Activated:Connect(function() self.confirm.Visible=true end)
	self.help.Activated:Connect(function()
		if self.helpCallback then self.helpCallback()
		else self:note("Tap a hero, then move or cast. Protect the blue core.") end
	end)
	host.Parent=gui
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout() end)
	self:layout()
	self:sync()
	if portrait then
		for _,a in self.cards do
			task.defer(function()
				if self.dead then return end
				local ok,p=pcall(portrait,a.face,a.code,math.max(26,math.round(a.face.AbsoluteSize.X)))
				if ok and p and not self.dead then
					a.portrait=p
					a.number.Visible=false
					self:layout()
				end
			end)
		end
	end
end

function Arena.new(gui,payload,leaveCallback,portrait,helpCallback)
	local self=setmetatable({
		data=payload,leave=leaveCallback,helpCallback=helpCallback,state=payload.initial,
		selected=1,cards={},pads={},occupied={},noteUntil=0,connections={},
		event=Shared:WaitForChild("ArenaTowerEvent"),
	},Arena)
	local ok,err=pcall(build,self,gui,portrait)
	if not ok then
		self:destroy()
		error(err)
	end
	local function connect(signal,callback)
		table.insert(self.connections,signal:Connect(callback))
	end
	connect(self.event.OnClientEvent,function(id,state)
		if id~=self.data.id or self.dead or state.tick<self.state.tick then return end
		self.state=state
		self.scene:setSnapshot(state)
		self:sync()
	end)
	connect(RunService.RenderStepped,function(dt) self.scene:draw(dt) end)
	connect(Input.InputBegan,function(input,used)
		if used or Input:GetFocusedTextBox() or not self:canAct() then return end
		local key=input.KeyCode
		if key==Enum.KeyCode.One then self:choose(1)
		elseif key==Enum.KeyCode.Two then self:choose(2)
		elseif key==Enum.KeyCode.Three then self:choose(3)
		elseif key==Enum.KeyCode.E or key==Enum.KeyCode.ButtonX then self:use() end
	end)
	self.event:FireServer(self.data.id,"ready")
	return self
end

function Arena:destroy()
	if self.dead then return end
	self.dead=true
	for _,c in self.connections do c:Disconnect() end
	if self.scene then self.scene:destroy() end
	if self.host then self.host:Destroy() end
end
return Arena
