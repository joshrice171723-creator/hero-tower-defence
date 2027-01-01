-- Shared lobby host owns matchmaking, rewards, exit and disconnect policy.
-- Server owns both lanes. Clients may only acknowledge loading, move or cast.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rules=require(Shared.TowerRules)
local C=require(Shared.ArenaConfig)
local Tower={}
Tower.__index=Tower
local STEP=1/Rules.HZ
local LOAD_TIMEOUT=30

local function index(n,max)
	return type(n)=="number" and n>=1 and n<=max and n%1==0
end

local function remove(self,m)
	self.matches[m.id]=nil
	for _,player in m.players do self.seated[player]=nil end
end

local function activity(m)
	local active={}
	for i,s in m.seats do active[i]=s.actions>0 end
	return active
end

function Tower:outcome(id)
	local m=self.matches[id]
	if m and m.ended then return Rules.winner(m.seats),activity(m) end
	return nil
end

local function finish(self,m,winner,issue)
	if self.matches[m.id]~=m then return end
	remove(self,m)
	-- A yielding save must never hold up another match.
	local stats={}
	for i,seat in m.seats do
		stats[i]={wave=seat.wave,core=seat.core,stops=seat.stops,escaped=seat.captainEscaped==true}
	end
	task.defer(m.finish,winner,activity(m),issue,stats)
end

local function command(self,player,id,op,slot,pad)
	local link=self.seated[player]
	if not link or id~=link.match.id then return end
	local m,number=link.match,link.number
	if op=="ready" then
		m.ready[number]=true
		return
	end
	if m.loading or link.tokens<1 or m.ended then return end
	link.tokens-=1
	Rules.act(m.seats[number],op,slot,pad)
end

function Tower.new()
	local event=Shared:FindFirstChild("ArenaTowerEvent")
	if not event then
		event=Instance.new("RemoteEvent")
		event.Name="ArenaTowerEvent"
		event.Parent=Shared
	end
	local self=setmetatable({event=event,matches={},seated={}},Tower)
	self.connection=event.OnServerEvent:Connect(function(...) command(self,...) end)
	return self
end

function Tower:start(match,callback)
	if not match or type(match.id)~="number" or self.matches[match.id] or type(callback)~="function" then
		return false,"Invalid Tower match."
	end
	local pvp=match.kind=="pvp"
	if match.mode~=4 or not (pvp or match.kind=="campaign") or #match.players~=(if pvp then 2 else 1) then
		return false,"Tower requires one defender team per player."
	end
	local stage=if pvp then match.map else match.stage
	local tier=if pvp then 2 else match.tier
	if not index(stage,if pvp then 4 else 5) or not index(tier,3) then
		return false,"Invalid Tower battlefield."
	end
	local m={id=match.id,players=table.clone(match.players),loading=true,ready={},seats={},time=0,clock=0,frame=0,finish=callback}
	local present={}
	for i,player in m.players do
		if self.seated[player] or present[player] or not player.Parent then return false,"Defender unavailable." end
		present[player]=true
		local team=match.teams[i]
		local kit=if pvp then match.kits[i] else 0
		if type(team)~="table" or #team~=3 or (pvp and not index(kit,3)) then
			return false,"Choose a team of three defenders."
		end
		local seen={}
		for j=1,3 do
			local code=team[j]
			if not Rules.roles[code] or seen[code] then return false,"Choose three different defenders." end
			seen[code]=true
		end
		m.seats[i]=Rules.new(stage,tier,{team[1],team[2],team[3]},kit,pvp)
	end
	self.matches[m.id]=m
	for i,player in m.players do
		self.seated[player]={match=m,number=i,tokens=10}
		local other=m.players[3-i]
		local s=m.seats[i]
		Shared.SeriesEvent:FireClient(player,"towerFight",{
			id=m.id,stage=stage,tier=tier,map=C.maps[4][stage],boss=C.foes[4][stage],
			team={s.heroes[1].code,s.heroes[2].code,s.heroes[3].code},kit=s.kit,
			pvp=pvp,rival=if other then other.DisplayName else nil,
			initial=Rules.snapshot(s,m.seats[3-i]),
		})
	end
	return true
end

function Tower:stop(id)
	local m=self.matches[id]
	if m then remove(self,m) end
end

local function stepOne(self,m,dt)
	m.time+=dt
	if m.loading then
		for i in m.players do
			if not m.ready[i] then
				if m.time>=LOAD_TIMEOUT then finish(self,m,0,"A Tower battlefield did not load.") end
				return
			end
		end
		m.loading=false
	end
	if m.ended then
		if m.time>=m.ended then finish(self,m,Rules.winner(m.seats)) end
		return
	end
	m.clock+=math.min(dt,.3)
	for _,player in m.players do
		local link=self.seated[player]
		link.tokens=math.min(10,link.tokens+dt*8)
	end
	local publish=false
	while m.clock>=STEP do
		m.clock-=STEP
		m.frame+=1
		local over=Rules.tickAll(m.seats)
		if m.frame%2==0 then publish=true end
		if over then
			m.ended=m.time+.95
			publish=true
			break
		end
	end
	if publish then
		for i,s in m.seats do
			self.event:FireClient(m.players[i],m.id,Rules.snapshot(s,m.seats[3-i]))
		end
	end
end

function Tower:step(dt)
	for _,m in self.matches do
		local ok,reason=pcall(stepOne,self,m,dt)
		if not ok then
			warn("Tower simulation stopped",reason)
			finish(self,m,0,"Tower match could not continue.")
		end
	end
end

function Tower:destroy()
	self.connection:Disconnect()
	table.clear(self.seated)
	table.clear(self.matches)
end

return Tower
