-- The server owns skill ranks, targets, timed effects and created units.
local C = require("./Catalog")
local book = require("./SpellBook")
local Ground=require("./GroundSignals")
local Layout=require("./Layout")
local Spells = {}

local function dist2(a,b)
	return (a.x-b.x)^2 + (a.y-b.y)^2
end
local function within(u,x,y,r)
	return (u.x-x)^2 + (u.y-y)^2 <= r*r
end
local function present(E,u)
	return u and u.alive and E.units[u.uid] == u
end
local function errorCast(E,u,msg)
	if u.player then E.say(msg,u) end
	return false
end
local function rank(u,code)
	return (u.ranks and u.ranks[code]) or 0
end
local function stats(id,l)
	return book[id].stats[l or 1]
end
local function duration(row,u)
	return u.hero and row.heroDur or row.dur
end
local function setRank(u,k,n)
	u.skills[k] = n
	u.ranks[u.abilityCodes[k]] = n
end

function Spells.init(E,u)
	local stats = C.units[u.code]
	u.ranks, u.skills, u.abilityCodes, u.cds = {}, {}, {}, {}
	u.effects, u.buff = {}, {}
	u.rootUntil,u.sleepUntil,u.channelUntil,u.hiddenUntil,u.magicImmuneUntil = 0,0,0,0,0
	u.formCode,u.burn,u.arrows,u.cloak,u.resumeArrows = nil,nil,nil,nil,nil
	if not stats then return end
	for i,code in stats.skills or {} do
		u.abilityCodes[i],u.cds[i]=code,0
		setRank(u,i,0)
	end
	local first = stats.initialSkill
	if first and u.abilityCodes[first] then
		setRank(u,first,1)
		u.skillPoints=math.max(0,(u.skillPoints or 1)-1)
	end
	for _,code in stats.abilities or {} do
		u.ranks[code] = 1
		local s=book[code]
		if s and s.target and s.target ~= "passive" and not table.find(u.abilityCodes,code) then
			local k = #u.abilityCodes+1
			u.abilityCodes[k],u.skills[k],u.cds[k] = code,1,0
		end
	end
	-- Only the untargeted War Cry variants. Nil means this hero has no switch.
	u.warCrySlot=table.find(u.abilityCodes,"ACro") or table.find(u.abilityCodes,"Aroa")
	u.autoWarCry=u.warCrySlot~=nil and true or nil
	u.autoAiming,u.skipCry=nil,nil
	if rank(u,"Avul")>0 then u.invulnUntil=1e9 end
end

function Spells.learn(E,u,slot)
	if not u.hero or (u.skillPoints or 0)<1 then return false end
	local code = u.abilityCodes[slot]
	local s = book[code]
	if not s or s.innate or u.skills[slot]>=s.max then return false end
	local need = s.req+2*u.skills[slot]
	if u.level<need then return errorCast(E,u,"Requires level "..need..".") end
	setRank(u,slot,u.skills[slot]+1)
	-- Only the two existing on-hit toggles. Rank upgrades respect an explicit OFF.
	if u.player and u.skills[slot]==1 and (code=="AHca" or code=="AHfa") then
		if u.alive then u.arrows=code else u.resumeArrows=code end
	end
	u.skillPoints-=1
	return true
end

function Spells.revive(E,u)
	if rank(u,"AOre")==0 then return false end
	local slot=table.find(u.abilityCodes,"AOre")
	if not slot or u.cds[slot]>E.time then return false end
	u.cds[slot]=E.time+book.AOre.cd
	Spells.onDeath(E,u,nil)
	u.respawnAt=E.time+stats("AOre").a
	return true
end

function Spells.hidden(E,u,observer)
	if not u or (u.hiddenUntil or 0)<=E.time or (u.revealedUntil or 0)>E.time then return false end
	if not observer then return true end
	if observer.t==u.t then return false end
	for _,v in E.near(u.x,u.y,900) do
		if v.t==observer.t and (v.scout or rank(v,"Atru")+rank(v,"Adts")+rank(v,"Ault")>0 or (v.bonus and (v.bonus.detect or 0)>0)) then
			return false
		end
	end
	return true
end

local function refresh(E,u)
	local b={}
	for _,eff in u.effects do
		for k,n in eff.stats do b[k]=(b[k] or 0)+n end
	end
	u.buff=b
	E.recalc(u)
end
local function buff(E,u,id,life,stats,sticky)
	u.effects[id]={untilTime=E.time+life,stats=stats,sticky=sticky}
	refresh(E,u)
end
local function expire(E,u,id)
	u.effects[id]=nil
	if id=="AOwk" then u.hiddenUntil=0 end
	if id=="AEme" then u.formCode=nil end
	if id=="Alsh" then u.cloak=nil end
end
local function halt(E,u,life)
	u.stunUntil=math.max(u.stunUntil,E.time+life)
	u.channelUntil=0
end
local function slow(E,u,life,n,attack)
	if u.slowUntil<E.time or u.slow<=n then
		u.slow,u.slowUntil=n,E.time+life
	end
	if attack then buff(E,u,"chill",life,{haste=-attack}) end
end
local function warded(E,u)
	return (u.magicImmuneUntil or 0)>E.time or u.effects.ACam or rank(u,"ACmi")>0 or u.invulnUntil>E.time
end
local function hostile(E,u,v)
	return v.t~=u.t and v.t~=0 and v.alive and not v.protected and (not E.duel or v.inDuel) and not warded(E,v)
end
local function burn(E,src,v,id,amount,seconds)
	local pulse={untilTime=E.time+seconds+.1,stats={},source=src,damage=amount,nextHit=E.time+1}
	v.effects[id]=pulse
end
local function clear(E,v)
	for id,eff in v.effects do
		if not eff.sticky then expire(E,v,id) end
	end
	if v.sleepUntil>E.time and v.stunUntil==v.sleepUntil then v.stunUntil=0 end
	v.rootUntil,v.slowUntil,v.sleepUntil,v.hiddenUntil,v.revealedUntil=0,0,0,0,0
	refresh(E,v)
end

-- Expiring corpse snapshots avoid retaining removed unit tables.
local function graves(E,u,own,limit)
	local found={}
	local dead=E.spellGraves or {}
	for i=#dead,1,-1 do
		local g=dead[i]
		if g.untilTime<E.time then
			table.remove(dead,i)
		elseif (not own or u.t==g.t) and dist2(u,g)<=900^2 then
			table.insert(found,g)
			table.remove(dead,i)
			if #found>=limit then break end
		end
	end
	return found
end
function Spells.onDeath(E,u,killer)
	if not u.hero and not u.summoner and not u.building and u.t~=0 and not u.noCorpse
		and rank(u,"ACmi")==0 and u.code~="h00I" and u.code~="h00K" then
		E.spellGraves=E.spellGraves or {}
		table.insert(E.spellGraves,{x=u.x,y=u.y,code=u.code,t=u.t,untilTime=E.time+30})
		if #E.spellGraves>150 then table.remove(E.spellGraves,1) end
	end
	if u.boundSpirit then
		local owner=E.units[u.summoner]
		if present(E,owner) then E.kill(owner,killer) end
	end
	u.channelUntil,u.hiddenUntil,u.magicImmuneUntil,u.sleepUntil,u.rootUntil=0,0,0,0,0
	u.autoAiming,u.skipCry=nil,nil
	u.resumeArrows=u.player and u.arrows or nil
	u.burn,u.arrows,u.formCode,u.cloak=nil,nil,nil,nil
	u.stunUntil,u.slowUntil,u.silenceUntil,u.revealedUntil=0,0,0,0
	u.effects,u.buff={},{}
	if u.hero then E.recalc(u) end
end

local function summon(E,u,code,x,y,life,tag)
	local v=E.spawn(code,u.t,x,y)
	v.summoner,v.noLane,v.summonType = u.uid,true,tag
	v.summonEnd = E.time+life
	v.ownerCode,v.summoned = u.code,true
	v.inDuel,v.duelPet=u.inDuel,u.inDuel
	return v
end
local function pets(E,u,tag,remove)
	local list={}
	for _,v in E.units do
		if v.alive and v.summoner==u.uid and v.summonType==tag then table.insert(list,v) end
	end
	if remove then for _,v in list do E.remove(v) end end
	return list
end
local function total(u)
	return u.str+u.agi+u.int
end
local function count(u,thresholds)
	local n=0
	for _,value in thresholds do
		if total(u)>=value then n+=1 end
	end
	return n
end
local function group(E,u,tag,types,x,y,life)
	local list={}
	for i,code in types do
		local a=math.pi*2*i/#types
		local v=summon(E,u,code,x+75*math.cos(a),y+75*math.sin(a),life,tag)
		table.insert(list,v)
	end
	return list
end

-- These public points already appear in FX. Attach visible caster identity
-- only for witnessed casts. Never identify a unit standing inside the spell.
local function castPointReceipt(E,u,x,y,kind)
	local mark=Ground.capture(E,u,u)
	if mark then
		mark.x,mark.y=math.round(x),math.round(y)
		Ground.confirm(mark,kind)
	end
end

local function castSummon(E,u,code,l,x,y,dead)
	local r=stats(code,l)
	if code=="AHwe" then
		summon(E,u,({"hwat","hwt2","hwt3"})[l],u.x+70,u.y,r.dur,code)
	elseif code=="AOmi" then
		pets(E,u,code,true)
		clear(E,u)
		u.invulnUntil=math.max(u.invulnUntil,E.time+r.d)
		local fakes=group(E,u,code,table.create(r.a,"osw1"),u.x,u.y,r.dur)
		for _,v in fakes do
			v.illusion=true
			v.formCode=u.code
			buff(E,v,"illusion",r.dur,{
				hp=u.maxHp-v.maxHp,armor=u.armor-v.armor,speed=u.speed-v.speed,
				range=u.range-v.range,damage=-v.damage,
			},true)
			v.hp=u.hp
		end
	elseif code=="AOsf" then
		pets(E,u,code,true)
		group(E,u,code,table.create(r.b,"osw"..l),u.x,u.y,r.dur)
	elseif code=="ANdp" then
		local army={}
		for i=1,math.random(r.b,r.c) do
			army[i]=if i==1 then "nbal" else "nfel"
		end
		local duel=E.duel
		E.after(r.dur,function()
			if present(E,u) and duel==E.duel then
				group(E,u,code,army,x,y,60)
				if u.code=="UC28" then castPointReceipt(E,u,x,y,"silkHatch") end
			end
		end)
	elseif code=="AUin" then
		for _,v in E.near(x,y,r.area) do
			if hostile(E,u,v) and not v.building then
				halt(E,v,duration(r,v))
				E.hit(u,v,r.a,"spell")
			end
		end
		group(E,u,code,table.create(1+count(u,{350,500,650,750}),"ninf"),x,y,r.b)
	elseif code=="AEst" or code=="Ahwd" then
		local scout=code=="AEst"
		local v=summon(E,u,"ohwd",x,y,r.dur,code)
		v.scout= scout
		v.noAttack=true
		v.rootUntil=v.summonEnd
		if scout then v.invulnUntil=v.summonEnd v.scoutFollow=true end
	elseif code=="AIir" then
		local troops
		if u.t==1 then
			troops={"hmpr","hmpr","ehpr","hmpr","ehpr","hmpr","ehpr","hmpr","ehpr"}
			local n=count(u,{1,150,250,350,450,550,650,750,850})
			while #troops>n do table.remove(troops) end
		else
			troops=table.create(1+count(u,{300,450,600,725,850}),"nrvi")
		end
		group(E,u,code,troops,u.x,u.y,r.dur)
	elseif code=="AIfs" then
		local previous=pets(E,u,code,true)
		if u.code=="U006" then
			local stone=#previous>0 and previous[1].code=="ugar"
			if #previous>0 then
				for _,old in previous do
					local v=summon(E,u,stone and "ugrm" or "ugar",old.x,old.y,old.summonEnd-E.time,code)
					v.hp=v.maxHp*(old.hp/old.maxHp)
					if stone then v.rootUntil=v.summonEnd end
				end
			else
				group(E,u,code,table.create(1+count(u,{300,500,700}),"ugar"),u.x,u.y,r.dur)
			end
		else
			local v=summon(E,u,"H00J",u.x+60,u.y,1e8,code)
			v.level=u.level
			v.ranks.AEev,v.ranks.AEmb=3,3
			v.boundSpirit=true
			local n=math.floor((u.int-(u.bonus.int or 0))/3)
			buff(E,v,"spirit",1e8,{hp=25*n,str=n-1,agi=n-1,damage=n,armor=n*.3},true)
			v.hp=v.maxHp
		end
	elseif code=="Arai" then
		local g=dead[1]
		for _,v in group(E,u,code,{"U002","U002"},g.x,g.y,r.dur) do
			local k=math.floor(u.maxMp/900)
			v.level=k+1
			buff(E,v,"undead",r.dur,{hp=(6+16*k)*25,damage=6+16*k,armor=(6+20*k)*.3},true)
			v.hp=v.maxHp
		end
	elseif code=="AUan" or code=="AHre" then
		for _,g in dead do
			if code=="AUan" then
				local v=summon(E,u,g.code,g.x,g.y,r.dur,code)
				v.invulnUntil=v.summonEnd
			else
				E.spawn(g.code,u.t,g.x,g.y)
			end
		end
	else
		return false
	end
	E.fx("blink",x,y,x,y,u.t)
	if u.code=="UC28" and code=="ANdp" then castPointReceipt(E,u,x,y,"silkGate") end
	return true
end

local channels={AHbz="frost",ANrf="fire",AOeq="burst",AUdd="poison",AEsb="storm",AEtq="heal"}
local function channel(E,u,id,l,x,y)
	local r=stats(id,l)
	local rain=id=="AHbz" or id=="ANrf"
	local interval=if rain then r.cast elseif id=="AOeq" then r.a else r.b
	local seconds=if rain then r.a*interval else r.dur
	local pulses=math.floor(seconds/interval)
	u.channelUntil=E.time+seconds+.05
	u.goal,u.target,u.manual=nil,nil,nil
	local stop=u.channelUntil
	local i=0
	local function pulse()
		if not present(E,u) or u.channelUntil~=stop or u.stunUntil>E.time or u.silenceUntil>E.time or (E.duel and not u.inDuel) then return end
		i+=1
		E.fx(channels[id],x,y,x,y,u.t)
		if u.code=="OC32" and id=="ANrf" then
			castPointReceipt(E,u,x,y,"OC32Sky")
		elseif u.code=="UC28" and id=="AHbz" then
			castPointReceipt(E,u,x,y,"silkIce")
		end
		local nearby=E.near(x,y,r.area)
		local share=1
		if rain then
			local targets=0
			for _,v in nearby do if hostile(E,u,v) then targets+=1 end end
			if targets>0 then share=math.min(1,r.f/(targets*r.b)) end
		end
		for _,v in nearby do
			if id=="AEtq" then
				if v.t==u.t and not v.building then E.heal(v,r.a) end
			elseif hostile(E,u,v) then
				if id=="AOeq" then
					if v.building then E.hit(u,v,r.b*interval,"spell") else slow(E,v,interval+.1,r.c) end
				elseif id=="AUdd" then
					E.hit(u,v,r.a*v.maxHp,"pure")
				elseif id=="AEsb" then
					E.fx("bolt",v.x,v.y,v.x,v.y,u.t)
					E.hit(u,v,r.a*(v.building and r.c or 1),"spell")
				else
					if r.e>0 and not v.building then burn(E,u,v,id,r.e,duration(r,v)) end
					E.hit(u,v,r.b*share*(v.building and r.d or 1),"spell")
				end
			end
		end
		if i<pulses then E.after(interval,pulse)
		elseif pulses*interval>=seconds then u.channelUntil=0 end
	end
	E.after(interval,pulse)
end

local function lightning(E,u,l,first)
	local v=first
	local prev=u
	local struck={}
	local row=stats("AOcl",l)
	local amount=row.a
	for _=1,row.b do
		Ground.confirm(Ground.capture(E,u,v),"storm")
		E.fx("storm",prev.x,prev.y,v.x,v.y,u.t)
		struck[v]=true
		E.hit(u,v,amount,"spell")
		amount*=1-row.c
		prev,v=v,nil
		local r=row.area^2+1
		for _,other in E.near(prev.x,prev.y,row.area) do
			if not struck[other] and not other.building and hostile(E,u,other) then
				local d=dist2(prev,other)
				if d<r then v,r=other,d end
			end
		end
		if not v then break end
	end
end
local function wave(E,u,id,l,x,y)
	local nx,ny=x-u.x,y-u.y
	local length=math.sqrt(nx*nx+ny*ny)
	if length<1 then nx,ny,length=0,1,1 end
	nx,ny=nx/length,ny/length
	local fan=id=="AUcs"
	local row=stats(id,l)
	local power,reach=row.a,row.c
	E.fx(fan and "poison" or "beam",u.x,u.y,u.x+reach*nx,u.y+reach*ny,u.t)
	local victims={}
	for _,v in E.near(u.x,u.y,reach+150) do
		if not hostile(E,u,v) or (fan and v.building) then continue end
		local dx,dy=v.x-u.x,v.y-u.y
		local p=dx*nx+dy*ny
		local w=row.area+math.clamp(p/reach,0,1)*(row.d-row.area)
		if p>=-32 and p<=reach and math.abs(dx*ny-dy*nx)<=w then table.insert(victims,v) end
	end
	table.sort(victims,function(a,b) return dist2(a,u)<dist2(b,u) end)
	local budget=row.b
	for _,v in victims do
		if budget<=0 then break end
		E.hit(u,v,math.min(budget,power),"spell")
		budget-=power
	end
end

local function shift(E,u)
	local stats={}
	local ratio=u.hp/u.maxHp
	if u.code=="EC14" then
		local agi,int = u.agi-(u.bonus.agi or 0),u.int-(u.bonus.int or 0)
		stats.agi=int-math.floor((agi+int)/15)
		stats.str=math.floor(int/3)
		stats.range=50-u.range
		local wolf=C.units.E002
		local original=C.units[u.code]
		stats.speed=wolf.speed-original.speed
		-- The actor keeps its inventory and progression. Shift its attack to the form's primary attribute.
		stats.damage=wolf.damage-original.damage+u.agi+stats.agi-u.int
			+(wolf.dice*(wolf.sides+1)-original.dice*(original.sides+1))/2
		u.formCode="E002"
		E.after(30,function()
			if present(E,u) and u.formCode=="E002" and u.player then E.say("30 seconds left in wolf form.",u) end
		end)
	else
		stats.hp=500
		stats.range=math.max(0,600-u.range)
	end
	buff(E,u,"AEme",60,stats,true)
	if u.formCode=="E002" then u.hp=u.maxHp*ratio else E.heal(u,500) end
end
local function castArea(E,u,id,l,x,y)
	local r=stats(id,l)
	if channels[id] then
		channel(E,u,id,l,x,y)
	elseif id=="AOsh" or id=="AOs2" or id=="AUcs" then
		wave(E,u,id,l,x,y)
	elseif id=="AEme" then
		shift(E,u)
	elseif id=="AHav" then
		buff(E,u,id,r.dur,{hp=r.b,armor=r.a,damage=r.c},true)
		E.heal(u,r.b)
		u.magicImmuneUntil=E.time+r.dur
	elseif id=="AOwk" then
		local life=if u.inDuel then 4 else r.dur
		buff(E,u,id,life,{speed=C.units[u.code].speed*r.b})
		u.hiddenUntil=E.time+life
	elseif id=="AOww" then
		buff(E,u,id,r.dur,{},true)
		u.magicImmuneUntil=E.time+r.dur
	elseif id=="ACds" then
		u.invulnUntil=math.max(u.invulnUntil,E.time+r.dur)
	elseif id=="Adis" then
		for _,v in E.near(x,y,r.area) do
			if v.building then continue end
			clear(E,v)
			if (v.summoner or v.temporaryLife) and v.t~=u.t then E.hit(u,v,r.b,"spell") end
		end
	elseif id=="ACro" or id=="Aroa" then
		Ground.confirm(Ground.capture(E,u,u,false,true),"cry")
		for _,v in E.near(x,y,r.area) do
			if v.t==u.t and not v.building then buff(E,v,"ACro",r.dur,{power=r.a}) end
		end
	elseif id=="AHtc" or id=="ACtc" or id=="AOws" or id=="AOw2" then
		for _,v in E.near(x,y,r.area) do
			if hostile(E,u,v) and not v.building then
				if id=="AHtc" or id=="ACtc" then slow(E,v,duration(r,v),r.c,r.d)
				else halt(E,v,duration(r,v)) end
				E.hit(u,v,r.a,"spell")
			end
		end

	else
		return false
	end
	E.fx(id=="AOwk" and "blink" or "burst",x,y,x,y,u.t)
	return true
end

local function castTarget(E,u,id,l,v)
	local mark=id~="AUfn" and id~="AOcl" and Ground.capture(E,u,v)
	local fx="bolt"
	local r=stats(id,l)
	local life=duration(r,v)
	if id=="AHtb" or id=="ANfb" then
		halt(E,v,life)
		E.hit(u,v,r.a,"spell")
		fx=id=="AHtb" and "storm" or "fire"
	elseif id=="ANfd" then
		E.hit(u,v,r.c,"spell")
		fx="beam"
	elseif id=="AEer" then
		v.rootUntil=E.time+life
		burn(E,u,v,id,r.a,life)
		fx="poison"
	elseif id=="AEmb" then
		local amount=math.min(r.a,v.mp)
		v.mp-=amount
		E.hit(u,v,amount,"spell")
		fx="beam"
	elseif id=="AHhb" or id=="AUdc" then
		if v.t==u.t then E.heal(v,r.a) fx="heal" else E.hit(u,v,r.a*.5,"spell") end
	elseif id=="AUfn" then
		for _,other in E.near(v.x,v.y,r.area) do
			if hostile(E,u,other) and not other.building then
				slow(E,other,duration(r,other),.5,.25)
				E.hit(u,other,r.a+(v==other and r.b or 0),"spell")
			end
		end
		fx="frost"
	elseif id=="AUfu" then
		buff(E,v,id,r.a,{armor=r.b})
		fx="frost"
	elseif id=="AUsl" then
		life=if v.inDuel then math.min(life,4) else life
		halt(E,v,life)
		v.sleepUntil=E.time+life
		v.invulnUntil=math.max(v.invulnUntil,E.time+r.a)
	elseif id=="AOcl" then
		lightning(E,u,l,v)
		return true
	elseif id=="ACcy" then
		life=if v.inDuel then math.min(life,4) else life
		halt(E,v,life)
		v.invulnUntil=E.time+life
	elseif id=="ACsw" or id=="ACcr" then
		slow(E,v,life,r.a,r.b)
		if id=="ACcr" then buff(E,v,id,life,{power=-r.c}) end
	elseif id=="ACcs" or id=="Acrs" then
		buff(E,v,"ACcs",life,{miss=r.a})
	elseif id=="ACam" then
		buff(E,v,id,life,{})
	elseif id=="ACbl" or id=="Ablo" then
		buff(E,v,"ACbl",life,{haste=r.a,speed=C.units[v.code].speed*r.b})
	elseif id=="ACif" then
		buff(E,v,id,life,{power=r.a,armor=r.b})
	elseif id=="ACrj" then
		buff(E,v,id,life,{regen=r.a/life})
		fx="heal"
	elseif id=="ACuf" then
		buff(E,v,id,life,{haste=r.a})
		v.effects[id].source=u
		v.effects[id].damage=r.b
		v.effects[id].nextHit=E.time+1
	elseif id=="Alsh" then
		v.cloak=u
		buff(E,v,id,life,{})
		fx="storm"
	else
		return false
	end
	if mark and (v~=u or fx=="bolt") then
		local tint=if fx~="bolt" then fx elseif id=="AHhb" then "radiance" elseif id=="AUdc" then "decay"
			elseif v.t==u.t then "guard" else "control"
		Ground.confirm(mark,tint)
	end
	E.fx(fx,u.x,u.y,v.x,v.y,u.t)
	return true
end

function Spells.cast(E,u,slot,x,y,target)
	if not present(E,u) or E.phase~="fight" or (E.duel and not u.inDuel) then return false end
	if u.frozenUntil>E.time or u.stunUntil>E.time or u.silenceUntil>E.time then return false end
	local code=u.abilityCodes[slot]
	local s=book[code]
	if not s or s.target=="passive" then return false end
	local l=u.skills[slot]
	if not l or l<1 then return errorCast(E,u,"Learn "..s.name.." first.") end
	if u.cds[slot]>E.time then return errorCast(E,u,s.name.." is recharging.") end
	if u.effects.AOww or u.formCode=="E002" then return false end
	if E.duel and code=="Ahwd" then return errorCast(E,u,"Healing wards are sealed in the arena.") end
	local r=s.stats[l]
	local cost,cd=r.mana,r.cd
	local kind=s.target
	if kind=="self" then
		x,y=u.x,u.y
	elseif kind=="point" then
		if type(x)~="number" or type(y)~="number" or not within(u,x,y,r.range) then
			return errorCast(E,u,"Cast closer to your hero.")
		end
		if Layout.zone(x,y)~=Layout.zone(u.x,u.y) then return false end
	else
		if type(target)~="table" or not present(E,target) then
			return errorCast(E,u,"Select a unit for "..s.name..".")
		end
		if target.protected or target.t==0 then return false end
		if target.building and code~="ANfd" then return errorCast(E,u,"Choose a living unit.") end
		if kind=="ally" and target.t~=u.t then return errorCast(E,u,"Select an ally.") end
		if kind=="enemy" and target.t==u.t then return errorCast(E,u,"Select an enemy.") end
		if E.duel and not target.inDuel then return false end
		if Layout.zone(target.x,target.y)~=Layout.zone(u.x,u.y) then return false end
		if code=="ANfd" and (target.code=="nC15" or target.code=="nC16") then return false end
		if target.t~=u.t and (warded(E,target) or Spells.hidden(E,target,u)) then return errorCast(E,u,"Target is protected.") end
		if dist2(u,target)>r.range^2 then return errorCast(E,u,"Target out of range.") end
		x,y=target.x,target.y
	end
	if code=="AHca" or code=="AHfa" then
		if u.bot and u.arrows then return false end
		u.arrows=if u.arrows==code then nil else code
		Ground.cast(E,u,code,u.arrows~=nil)
		if u.player then E.say(s.name..(u.arrows and " enabled." or " disabled."),u) end
		return true
	elseif code=="AEim" and u.burn then
		if u.bot then return false end
		u.burn=nil
		Ground.cast(E,u,code,false)
		u.cds[slot]=E.time+cd
		return true
	end
	if u.mp<cost then return errorCast(E,u,"Requires "..cost.." mana.") end
	local dead
	if code=="AHre" or code=="AUan" or code=="Arai" then
		dead=graves(E,u,code=="AHre",code=="Arai" and 1 or 6)
		if #dead==0 then return errorCast(E,u,"No fallen troops in range.") end
	end
	u.channelUntil=0
	if u.effects.AOwk then expire(E,u,"AOwk") refresh(E,u) end
	u.hiddenUntil=0
	if code=="AEim" then
		u.burn=true
	elseif kind=="self" or kind=="point" then
		if not castArea(E,u,code,l,x,y) and not castSummon(E,u,code,l,x,y,dead) then return false end
	elseif not castTarget(E,u,code,l,target) then
		return false
	end
	if code=="AEme" and u.code=="EC14" then cd=150 end
	u.mp=math.max(0,u.mp-cost)
	Ground.cast(E,u,code,true)
	u.cds[slot]=E.time+cd
	return true
end

local function wake(E,u)
	if u.sleepUntil>E.time then
		if u.stunUntil==u.sleepUntil then u.stunUntil=0 end
		u.sleepUntil=0
	end
end
function Spells.onDamage(E,a,u,damage,kind,keepStealth)
	local critical=false
	if damage<=0 or (a and a.illusion) then return 0 end
	if u.illusion then damage*=stats("AOmi").c end
	if kind=="spell" then
		if warded(E,u) then return 0 end
		damage*=1-math.clamp(u.bonus.resist or 0,0,1)
	elseif kind=="attack" and a then
		if a.effects.AOww then return 0 end
		local dodge=math.max(rank(u,"AEev")>0 and stats("AEev",rank(u,"AEev")).a or 0,rank(u,"ACev")*stats("ACev").a,u.bonus.evasion or 0)
		-- Keep the same two short-circuited rolls. Jinx never gets a dodge echo.
		local dodged=dodge>0 and math.random()<dodge
		if dodged or (a.buff.miss and math.random()<a.buff.miss) then
			local level=rank(u,"AEev")
			if dodged and level>0 and dodge==stats("AEev",level).a then
				-- Validate both witnesses. Only the defender's position leaves this branch.
				local echo=Ground.capture(E,u,a,true,true)
				if echo then
					echo.x,echo.y=math.round(u.x),math.round(u.y)
					Ground.confirm(echo,"slip")
				end
			end
			return 0
		end
		local multiplier=1+(a.buff.power or 0)
		if a.range>160 then multiplier+=a.buff.trueshot or 0 end
		damage*=math.max(.05,multiplier)
		if not keepStealth and a.hiddenUntil>E.time then
			if a.effects.AOwk then
				damage+=stats("AOwk",rank(a,"AOwk")).c
				expire(E,a,"AOwk")
				refresh(E,a)
			end
			a.hiddenUntil=0
		end
		if not u.building then
			local critRank=math.max(rank(a,"AOcr"),a.formCode=="E002" and 3 or 0)
			local crit=if critRank>0 then stats("AOcr",critRank) elseif rank(a,"ACct")>0 then stats("ACct") else nil
			if crit and math.random()<crit.a/100 then
				damage*=crit.b
				critical=true
				if rank(a,"AOcr")>0 then Ground.confirm(Ground.capture(E,a,u,true),"notch") end
				E.fx("burst",u.x,u.y,u.x,u.y,a.t)
			end
			if a.arrows and not keepStealth then
				local shot=stats(a.arrows,rank(a,a.arrows))
				if a.mp>=shot.mana and dist2(a,u)<=(shot.range+24)^2 then
					a.mp-=shot.mana
					damage+=shot.a
					-- Mana spent, independent of whether spell protection blocks chill.
					if a.arrows=="AHca" then Ground.confirm(Ground.capture(E,a,u),"barbs") end
					if a.arrows=="AHca" and not warded(E,u) then slow(E,u,duration(shot,u),shot.b,shot.c) end
				end
			end
			local bash=if rank(a,"ACbh")>0 then stats("ACbh") elseif rank(a,"ANbh")>0 then stats("ANbh") else nil
			if bash and math.random()<bash.a/100 then
				damage+=bash.c
				halt(E,u,duration(bash,u))
				Ground.confirm(Ground.capture(E,a,u,true),"clamp")
			end
			if a.range<=160 and a.alive then
				if u.effects.AUfu then slow(E,a,stats("AUfu").dur,.5,.25) end
				if a.buff.vamp then E.heal(a,math.min(u.hp,damage)*a.buff.vamp) end
				if u.buff.thorns then E.hit(u,a,damage*u.buff.thorns,"pure") end
			end
		end
	end
	if damage>0 then wake(E,u) end
	return math.max(0,damage),critical
end

-- Called only after a successful normal hit. Never acquire or redirect a target.
local function warCry(E,u,v)
	if not u.autoWarCry or not u.player or u.bot or not u.hero or not u.manual or u.target~=v.uid then return end
	if u.skipCry then u.skipCry=nil return end
	if u.autoAiming or u.selecting or u.transit or u.goal or u.channelUntil>E.time or u.formCode
		or u.hiddenUntil>E.time or u.effects.AOwk or u.effects.ACro then return end
	if not present(E,v) or not hostile(E,u,v) or not E.visible(u,v) then return end
	local i=u.warCrySlot
	local id=u.abilityCodes[i]
	if id~="ACro" and id~="Aroa" then return end
	local level=u.skills[i]
	if level<1 or u.cds[i]>E.time or u.mp<stats(id,level).mana then return end
	Spells.cast(E,u,i,u.x,u.y,u)
end

function Spells.onAttack(E,u,v)
	if not u.alive or u.illusion then return end
	if u.effects.AEme and u.formCode~="E002" then
		for _,other in E.near(v.x,v.y,200) do
			if other~=v and hostile(E,u,other) then E.hit(u,other,u.damage*.5,"spell") end
		end
	end
	local smash=stats("Awar")
	if rank(u,"Awar")>0 and math.random()<smash.a/100 then
		for _,other in E.near(v.x,v.y,smash.d) do
			if hostile(E,u,other) then E.hit(u,other,smash.b*(dist2(other,v)<=smash.c^2 and 1 or .5),"spell") end
		end
	end
	if not v.alive or v.building or warded(E,v) then return end
	if rank(u,"Aspo")>0 then
		local row=stats("Aspo")
		local life=duration(row,v)
		burn(E,u,v,"Aspo",row.a,life)
		slow(E,v,life,row.b,row.c)
	elseif rank(u,"Afrb")>0 then
		slow(E,v,stats("Afrb").dur,.5,.25)
	elseif rank(u,"AIos")>0 then
		local row=stats("AIos")
		slow(E,v,duration(row,v),row.a,row.b)
	elseif rank(u,"ACtc")>0 and (u.nextClap or 0)<=E.time and u.mp>=stats("ACtc").mana then
		u.mp-=stats("ACtc").mana
		u.nextClap=E.time+stats("ACtc").cd
		castArea(E,u,"ACtc",1,u.x,u.y)
	end
	if u.autoWarCry then warCry(E,u,v) end
end

-- Auras of the same type use the strongest source. Other types stack.
local auras={"AEah","AEar","AHab","AHad","AOae","AUau","AUav","ACac","Aakb"}
-- Allied display only. Recipients expose no source details.
-- Only positive, temporary combat effects. No stat deltas inferred from
-- equipment, passive aura collection, regeneration, debuffs or levelling.
local powerIds={"ACro","ACbl","ACif","ACuf","AHav","AEme","AUfu"}
local function empowered(u,e,now)
    if (u.roarUntil or 0)>now then return true end
    for _,id in powerIds do
        local effect=e[id]
        if effect and (effect.untilTime or 0)>now then
            local b=effect.stats
            if (b.hp or 0)>0 or (b.damage or 0)>0 or (b.power or 0)>0
                or (b.armor or 0)>0 or (b.haste or 0)>0
                or (b.str or 0)>0 or (b.agi or 0)>0 then return true end
        end
    end
    return false
end
function Spells.artMask(u,now,art)
    local e=u.effects
    if not e or not u.alive or u.selecting or u.building or u.hp<=0 then return 0 end
    local mask=0
    if e.aura then
        mask=2048
        for _,id in auras do
            if rank(u,id)>0 then mask=1024 break end
        end
    end
    -- Economy pulses independently. A held item alone does not prove reception.
    local b=u.bonus
    if u.hornAura or u.thornAura or u.leechAura then
        if (u.hornAura and b.horn) or (u.thornAura and b.thorns) or (u.leechAura and b.leech) then
            mask=1024
        elseif mask==0 then mask=2048 end
    end
    -- Only the existing visible allied snapshot builders supply art.
    -- An item in inventory or a unit code alone cannot certify an aura.
    if art and (mask==1024 or u.summonType=="Ahwd") then
        local tags={}
        if mask==1024 then
            if e.aura then
                for _,id in auras do
                    if rank(u,id)>0 then tags[id]=rank(u,id) end
                end
            end
            if u.hornAura and b.horn then tags.horn=1 end
            if u.thornAura and b.thorns then tags.thorns=1 end
            if u.leechAura and b.leech then tags.leech=1 end
        end
        -- Ahwd heals on a pulse. AEst shares its model but never heals.
        if u.summonType=="Ahwd" then tags.Aoar=1 end
        art.sources=art.sources or {}
        art.sources[tostring(u.uid)]=tags
    end
    if e.ACrj or (u.rejuvenationUntil or 0)>now then mask+=1 end
    if e.ACro or e.ACbl or e.ACif or e.ACuf or e.AHav or e.AEme or e.Alsh or e.AOwk
        or (u.roarUntil or 0)>now then mask+=2 end
    if e.ACam or e.AUfu or (u.magicImmuneUntil or 0)>now or u.invulnUntil>now then mask+=4 end
    if e.ACcs or e.ACcr or e.flare or e.chill or u.rootUntil>now or u.silenceUntil>now then mask+=8 end
    if u.burn or b.flames or e.AOww or e.Aspo or e.AEer or e.ANrf or (u.rainUntil or 0)>now then mask+=16 end
    if u.stunUntil>now then mask+=128 elseif u.frozenUntil>now then mask+=256 end
    if u.slowUntil>now and u.slow>0 then mask+=512 end
    -- High bits ride the existing allied, visible artFlags only.
    if u.hero and empowered(u,e,now) then mask+=4096 end
    if (u.magicImmuneUntil or 0)>now or rank(u,"ACmi")>0
        or (e.ACam and (e.ACam.untilTime or 0)>now) then mask+=8192 end
    if u.invulnUntil>now and u.invulnUntil<1e9 then mask+=16384 end
    if e.ACro and (e.ACro.untilTime or 0)>now then mask+=32768 end
    if (u.sleepUntil or 0)>now then mask+=65536 end
    if e.ACbl and (e.ACbl.untilTime or 0)>now then mask+=131072 end
    if u.hero and u.arrows=="AHca" then mask=bit32.bor(mask,32) end
    return mask
end
local function collect(E,source,bag)
	for _,id in auras do
		local l=rank(source,id)
		if l==0 then continue end
		for _,v in E.near(source.x,source.y,stats(id,l).area) do
			if v.t~=source.t or v.building or v.illusion then continue end
			local values=bag[v]
			if not values then values={} bag[v]=values end
			values[id]=math.max(values[id] or 0,l)
		end
	end
end
local function applyAura(E,u,values)
	local old=u.effects.aura
	if not values then
		if old then u.effects.aura=nil refresh(E,u) end
		return
	end
	local b={}
	if values.AEah then b.thorns=stats("AEah",values.AEah).a end
	if values.AEar then b.trueshot=stats("AEar",values.AEar).a end
	if values.AHab then b.manaRegen=stats("AHab",values.AHab).a end
	if values.AHad then b.armor=stats("AHad",values.AHad).a end
	if values.AOae or values.AUau then
		b.speed=(C.units[u.code].speed or 0)*.1*((values.AOae or 0)+(values.AUau or 0))
	end
	if values.AOae then b.haste=stats("AOae",values.AOae).b end
	if values.AUau then b.regen=stats("AUau",values.AUau).b end
	if values.AUav then b.vamp=stats("AUav",values.AUav).a end
	if values.ACac or values.Aakb then b.power=stats("ACac").a end
	if old then
		local changed=false
		for k,n in old.stats do if b[k]~=n then changed=true break end end
		if not changed then
			for k,n in b do if old.stats[k]~=n then changed=true break end end
		end
		if not changed then return end
	end
	buff(E,u,"aura",1e8,b,true)
end

local function pulse(E,u)
	if u.burn then
		local drain=stats("AEim",rank(u,"AEim")).b
		if u.mp<drain then u.burn=nil else u.mp-=drain end
	end
	local spin=u.effects.AOww
	if spin or u.burn or u.code=="ninf" then
		local row=if spin then stats("AOww") elseif u.burn then stats("AEim",rank(u,"AEim")) else stats("ANpi")
		local power=row.a
		for _,v in E.near(u.x,u.y,row.area) do
			if hostile(E,u,v) and (spin or not v.building) then E.hit(u,v,power,"spell") end
		end
		E.fx("fire",u.x,u.y,u.x,u.y,u.t)
	end
	if u.cloak then
		for _,v in E.near(u.x,u.y,stats("Alsh").area) do
			if v~=u and v.t~=0 and not v.building then E.hit(u.cloak,v,stats("Alsh").a,"spell") end
		end
	end
	if u.summonType=="Ahwd" then
		for _,v in E.near(u.x,u.y,stats("Aoar").area) do
			if v.t==u.t and not v.building then E.heal(v,stats("Aoar").a*v.maxHp) end
		end
	end
end

local function companions(E,v)
	local owner=E.units[v.summoner]
	if not owner or owner.code~=v.ownerCode or (v.boundSpirit and not owner.alive)
		or E.time>=v.summonEnd or (v.duelPet and not E.duel) then
		E.remove(v)
		return
	end
	if v.scoutFollow and owner.alive then v.x,v.y=owner.x,owner.y end
	if not owner.alive or v.noAttack or v.rootUntil>E.time then return end
	local d=dist2(v,owner)
	if v.boundSpirit and d>=800^2 then
		E.warp(v,owner.x,owner.y)
		E.fx("blink",v.x,v.y,v.x,v.y,v.t)
	elseif d>1200^2 or (not v.target and d>315^2) then
		E.move(v,owner.x,owner.y)
	elseif owner.target and not v.target and E.units[owner.target] then
		E.attack(v,E.units[owner.target])
	end
	if v.boundSpirit and v.mp>=50 and (v.nextBurn or 0)<=E.time then
		local enemy=E.units[v.target]
		if present(E,enemy) and enemy.mp>0 and not enemy.building and dist2(v,enemy)<=300^2 and hostile(E,v,enemy) then
			castTarget(E,v,"AEmb",3,enemy)
			v.mp-=50
			v.nextBurn=E.time+5
		end
	end
end

local function helper(E,u)
	if u.stunUntil>E.time or u.silenceUntil>E.time or (u.nextSupport or 0)>E.time then return end
	local curse=rank(u,"Acrs")>0
	local blood=rank(u,"Ablo")>0
	local flare=u.code=="n00A" or u.code=="n00H"
	local medic=rank(u,"Ahea")>0 and not u.building
	local frenzy=rank(u,"ACuf")>0 and u.target
	if not (curse or blood or flare or medic or frenzy) then return end
	local id=if medic then "Ahea" elseif flare then "Afae" elseif curse then "Acrs" elseif frenzy then "ACuf" else "Ablo"
	local row=stats(id)
	if u.maxMp>0 and u.mp<row.mana then return end
	if frenzy and not u.effects.ACuf then
		castTarget(E,u,"ACuf",1,u)
		u.mp=math.max(0,u.mp-row.mana)
		u.nextSupport=E.time+row.dur
		return
	end
	local best,priority
	for _,v in E.near(u.x,u.y,row.range) do
		if v.building or v.t==0 or v.illusion then continue end
		local enemy=v.t~=u.t
		if enemy and (warded(E,v) or Spells.hidden(E,v,u)) then continue end
		local eligible=(curse and enemy and not v.effects.ACcs)
			or (flare and enemy and not v.effects.flare) or (blood and not enemy and not v.effects.ACbl)
			or (medic and not enemy and v.hp<v.maxHp-1)
		if not eligible then continue end
		local score=(v.hero and 2 or 0)+(1-v.hp/v.maxHp)
		if not best or score>priority then best,priority=v,score end
	end
	if not best then return end
	if medic then E.heal(best,row.a)
	elseif flare then
		buff(E,best,"flare",duration(row,best),{armor=-row.a})
		best.revealedUntil=best.effects.flare.untilTime
	else
		castTarget(E,u,id,1,best)
	end
	u.mp=math.max(0,u.mp-row.mana)
	u.nextSupport=E.time+row.cd
end

function Spells.step(E,dt)
	local update=(E.nextSpellUpdate or 0)<=E.time
	local second=(E.nextSpellPulse or 0)<=E.time
	local bag={}
	if update then E.nextSpellUpdate=E.time+.49 end
	if second then E.nextSpellPulse=E.time+.99 end
	for _,u in E.units do
		if not u.alive then continue end
		if u.resumeArrows then
			if u.player and rank(u,u.resumeArrows)>0 then u.arrows=u.resumeArrows end
			u.resumeArrows=nil
		end
		if E.duel and u.boundSpirit and not u.inDuel then
			local owner=E.units[u.summoner]
			if owner and owner.inDuel then
				u.inDuel=true
				E.warp(u,owner.x,owner.y)
			end
		end
		if E.duel and not u.inDuel then continue end
		if update and u.summonEnd then
			companions(E,u)
			if not u.alive then continue end
		end
		local dirty,ratio=false,nil
		for id,eff in u.effects do
			if eff.nextHit and eff.nextHit<=E.time+.0001 and eff.nextHit<=eff.untilTime+.0001 then
				eff.nextHit+=1
				E.hit(eff.source,u,eff.damage,"spell")
				if not u.alive then break end
			end
			if E.time+.0001>=eff.untilTime then
				if id=="AEme" and u.formCode=="E002" then
                    ratio=u.hp/u.maxHp
                    -- war3map.j 6749, natural expiry only.
                    if u.code=="EC14" then u.mp/=5 end
                end
				expire(E,u,id)
				dirty=true
			end
		end
		if not u.alive then continue end
		if dirty then refresh(E,u) end
		if ratio then u.hp=math.max(1,ratio*u.maxHp) end
		if second then pulse(E,u) end
		if update then
			collect(E,u,bag)
			if second and not u.hero and not u.illusion then helper(E,u) end
		end
	end
	if update then
		for _,v in E.units do
			if v.alive and (not E.duel or v.inDuel) and (bag[v] or v.effects.aura) then applyAura(E,v,bag[v]) end
		end
	end
end

return Spells
