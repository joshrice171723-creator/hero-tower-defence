local Routes=require(game:GetService("ReplicatedStorage").Shared.AtlasRoutes)
-- Server-only ownership of the three live simulators. Matchmaking, progression
-- and payouts stay in SeriesHost. Clients send controls and readiness only.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local S,R,W=Rep.Shared,Rep.RingCommon,Rep.SlayerCommon
local Root=script.Parent
local Config=require(S.ArenaConfig)
local Catalog=require(S.Catalog)
local DuelServer=require(Root.DuelServer)
local RingSessions=require(Root.RingHost.RingSessions)
local RingStage=require(R.RingStage)
local RingKits=require(R.RingKits)
local RingEngine=require(R.RingEngine)(RingStage,RingKits)
local RingRoster=require(R.RingRoster)
local SlayerRoster=require(W.SlayerRoster)
local function includesHero(roster,code)
    for _,hero in roster do if hero.code==code then return true end end
    return false
end
local Wind=require(Root.Wind)
local WindMap=require(W.DuelMap)
local Match=require(Root.SlayerHost.SlayerMatch)
local Wire=require(W.SlayerWire)

local Combat={}
Combat.__index=Combat
local duelArt={1,2,3,1,3}
local ringArt={2,3,4,7,6}
local versusSeconds=3
local loadSeconds=100
local function remote(event)
    return function(p,...)
        if p.Parent==Players then event:FireClient(p,...) end
    end
end
local tell,sendRing,sendWind=remote(S.SeriesEvent),remote(R.RingEvent),remote(W.SlayerEvent)

-- Reserve a deterministic roster for the whole encounter. Changing difficulty
-- never changes a companion, an enemy, a hero's attributes or a map.
local pool={}
for _,code in Config.order do
    local d=assert(Catalog.units[code],"Missing hero "..code)
    if not table.find(d.skills or {},"AOre") then table.insert(pool,code) end
end
local function opponents(mode,stage,foe,n)
    assert(table.find(pool,foe),"Ineligible featured rival")
    local roster={foe}
    local start=mode*11+stage*7
    for k=1,#pool do
        local code=pool[(start+k-1)%#pool+1]
        if not table.find(roster,code) then table.insert(roster,code) end
        if #roster>=n then return roster end
    end
    error("Insufficient non-reviving heroes")
end
local function single(code)
    assert(code,"Missing lead")
    return {code}
end
local function indexed(n,limit)
    return type(n)=="number" and n%1==0 and n>=1 and n<=limit
end
local function settle(round,winner,issue)
    if round.winner~=nil then return end
    round.winner,round.issue=winner,issue
    round.hold=if issue then 0 else 3
end

local function duel(self,r)
    local pair=r.pair
    pair.arena,pair.layout=r.slot and r.slot.arena or duelArt[r.stage] or r.layout,r.layout
    if pair.training then
        pair.codes={single(r.teams[1][1]),{"Hmkg"}}
    else
        pair.codes={r.teams[1],r.teams[2] or opponents(1,r.stage,r.foe,3)}
    end
    for _,p in pair.players do tell(p,"duel",pair.arena,pair.campaign,pair.training) end
    self.duel:arenaBegin(pair)
end

local function ring(self,r)
    local pair=r.pair
    -- Keep the public stage on the match so results can reopen the selected card.
    pair.stage=pair.endgameStage or r.practiceStage or ringArt[r.stage] or r.layout
    local codes
    pair.ringTrio=if pair.scenario then #pair.scenario.rivals>1 else not pair.training and not pair.lesson and not pair.onboarding
    if pair.scenario then
        codes={single(r.teams[1][1]),table.clone(pair.scenario.rivals)}
    elseif pair.ringTrio then
        local rivals=if pair.endgame then pair.endgameRivals elseif not r.solo then r.teams[2] elseif pair.regionalNode then assert(RingStage.regionalNode(pair.regionalNode)).rivals elseif pair.campaign then assert(Config.smashCampaignRivals(pair.tier,r.stage),"Invalid Smash campaign encounter") else opponents(2,r.stage,r.foe,3)
        codes={r.teams[1],rivals}
    else
        codes={single(r.teams[1][1]),single(if r.solo then r.foe else r.teams[2][1])}
    end
    pair.rows={}
    for i=1,2 do
        local expected=if pair.scenario then (if i==1 then 1 else #pair.scenario.rivals) elseif i==2 and pair.endgame then (if pair.endgame=="boss" then 5 else 10) elseif pair.ringTrio then 3 else 1
        assert(#codes[i]==expected,"Incomplete Ringout team")
        local seen={}
        pair.rows[i]={}
        for slot,code in codes[i] do
            assert(not seen[code],"Duplicate Ringout hero")
            seen[code]=true
            local kit=pair.kits[i]
            -- Solo opponents mirror the slot's equipment without changing the chosen rival.
            if r.solo and i==2 and type(kit)=="table" then
                kit=table.clone(kit)
                local hero=table.clone(assert(kit.heroes[slot] or kit.heroes[1],"Missing mirrored gear"))
                hero.code=code
                kit.heroes={hero}
            end
            local row=self.duel:arenaLead(code,kit)
            pair.rows[i][slot]=assert(row[1],"Missing Ringout hero")
        end
    end
    r.session=RingSessions(RingEngine,RingRoster,sendRing,function(_,winner,issue)
        settle(r,winner,issue)
    end,r.serial*10,function() return workspace:GetServerTimeNow() end,RingKits)
    for _,p in pair.players do
        tell(p,"ring",{stage=pair.stage,codes=codes,vsUntil=r.vsUntil,campaign=pair.campaign,
            leadOnly=not pair.ringTrio,lesson=pair.lesson,onboarding=pair.onboarding,scenario=pair.scenario and {key=pair.scenario.key,headline=pair.scenario.headline,kind=pair.scenario.kind,limit=pair.scenario.limit},training=pair.training,
            vesperVariant=pair.vesperVariant,simpleRing=pair.simpleRing,awaitReady=true,showcase=pair.showcase==true,endgame=pair.endgame})
    end
end

local function slayer(self,r)
    local pair=r.pair
    local records,codes={},{{},{}}
    local bots=if r.solo then opponents(3,r.stage,r.foe,7) else nil
    for i=1,8 do
        local p=pair.players[i]
        local side=if i<=4 then 1 else 2
        local slot=(i-1)%4+1
        local code=if p then r.teams[i][1] elseif i==5 then bots[1] elseif i<=4 then bots[i] else bots[i-1]
        local kit=if p then pair.kits[i] else pair.kits[1]
        records[i]={code=code,lineup=self.duel:arenaLead(code,kit)}
        codes[side][slot]=code
    end
    local lobby=Wind.new(Match,Wire,sendWind,function(winner) settle(r,winner) end,records,r.serial,true)
    r.wind=lobby
    lobby.arenaStage=r.layout
    lobby.arenaRules={tier=pair.tier,campaign=pair.campaign,leadOnly=true}
    for i,p in pair.players do assert(lobby:reserve(p,i,records[i].lineup),"Invalid Slayer seat") end
    for i,p in pair.players do
        tell(p,"slayer",{lineup=single(records[i].code),codes=codes,vsUntil=r.vsUntil,
            arenaStage=r.layout,campaign=pair.campaign,leadOnly=true})
    end
end
local startMode={duel,ring,slayer}

local function progressCredit(pair)
    local result={}
    for i,proof in pair.progressSeats or {} do
        result[i]={participated=proof.hit or proof.windows>=3,ringouts=proof.ringouts,
            combatHit=proof.hit==true,resultRingouts=proof.resultRingouts,rivalKOs=proof.lostToRival,
            damageDealt=proof.damage and math.round(proof.damage*10)/10,
            matchSeconds=pair.matchSeconds and math.round(pair.matchSeconds*10)/10}
    end
    if pair.onboarding and result[1] then result[1].onboardingTiming=pair.onboardingTiming end
    if pair.scenario and result[1] then
        result[1].scenarioSucceeded=pair.scenarioSucceeded==true;result[1].scenarioTiming=pair.scenarioTiming
        if pair.masteryProof then
            result[1].masteryDamage=pair.masteryProof.damage
            if pair.scenarioSucceeded then result[1].participated=true end
        end
    end
    if pair.endgame and pair.soloProof and result[1] then
        result[1].soloClears=pair.soloProof.clears
        result[1].resultRingouts=pair.soloProof.clears
        result[1].soloTimedOut=pair.soloTimedOut==true
        result[1].soloTotal=pair.soloProof.total
    end
    return result
end
function Combat:outcome(id)
    local r=self.live[id]
    if r and r.winner~=nil and not r.issue then return r.winner,r.pair.active,progressCredit(r.pair) end
    return nil
end

function Combat:stop(id)
    local r=self.live[id]
    if not r then return end
    self.live[id]=nil
    for _,p in r.pair.players do
        if self.seats[p] and self.seats[p].round==r then
            self.seats[p]=nil
            if p.Parent==Players then p:SetAttribute("ArenaCampaign",false) end
        end
    end
    if r.pair.match then self.duel:arenaEnd(r.pair) end
    if r.session then r.session.drop(r.pair) end
    -- Never fill a vacated competitive seat. A private room retires as a unit.
    if r.wind then r.wind.simulation=nil end
end
function Combat:start(match,finish)
    local mode,players=match.mode,match.players
    -- New reservation gate only. Existing simulation, cleanup and rewards stay intact.
    if mode~=2 or match.kind=="cup" then return false,"This mode is coming soon." end
    local endgame=match.kind=="endgame"
    local solo=match.kind=="campaign" or match.kind=="training" or match.kind=="practice" or match.kind=="scenario" or match.kind=="mastery" or endgame
    local n=if solo then 1 elseif mode==3 then 8 else 2
    local stage=match.stage or match.map or 1
    local tier=match.tier or 2
    if not indexed(mode,3) or not indexed(stage,Routes.last[mode] or 5) or not indexed(tier,3)
        or #players~=n or self.live[match.id] then return false,"Invalid combat request." end
    local definition
    if endgame then
        definition=if match.endgame=="boss" or match.endgame=="survival" then Config.endgame(match.endgame) else nil
        local expected=if match.endgame=="boss" then 5 else 10
        if not definition or match.stage~=1 or match.map~=1 or tier~=definition.tier or match.lesson or match.showcase
            or not indexed(definition.stage,#RingStage.names) or #definition.heroes~=expected
            or (match.ringStage~=nil and match.ringStage~=definition.stage) then
            return false,"Invalid solo challenge."
        end
        local seen={}
        for _,code in definition.heroes do
            if seen[code] or not Catalog.units[code] or not includesHero(RingRoster,code) then
                return false,"Invalid solo rival."
            end
            seen[code]=true
        end
        local team=match.teams and match.teams[1]
        if type(team)~="table" or #team~=3 then return false,"Invalid solo lineup." end
        table.clear(seen)
        for _,code in team do
            if seen[code] or not includesHero(RingRoster,code) then return false,"Invalid solo lineup." end
            seen[code]=true
        end
    elseif match.endgame~=nil then return false,"Invalid solo challenge." end
    if match.onboarding and (mode~=2 or match.kind~="campaign" or stage~=1 or tier~=1
        or n~=1 or match.lesson or match.showcase or match.ringStage or match.endgame) then
        return false,"Invalid first battle."
    end
    local smashTraining=mode==2 and match.kind=="training"
    local mastery=match.kind=="mastery" and Config.mastery(match.masteryKey)
    local scenario=if mastery then mastery else match.kind=="scenario" and Config.scenario(match.scenarioKey)
    if match.kind=="scenario" and (not scenario or not scenario.enabled or mode~=2 or n~=1 or stage~=1 or tier~=1
        or match.ringStage~=Config.resolveScenario(RingStage,match.scenarioKey,match.ringStage) or match.onboarding or match.regionalNode
        or (match.capture and not game:GetService("RunService"):IsStudio())) then
        return false,"Invalid scenario."
    end
    if match.kind=="mastery" and (not mastery or mode~=2 or n~=1 or stage~=1 or tier~=1
        or match.ringStage~=Config.resolveMastery(RingStage,match.masteryKey) or match.teams[1][1]~=mastery.hero
        or match.onboarding or match.regionalNode or match.capture) then return false,"Invalid mastery trial." end
    local regional=match.regionalNode and RingStage.regionalNode(match.regionalNode)
    if match.regionalNode and (not regional or mode~=2 or match.kind~="campaign" or n~=1
        or match.ringStage~=regional.mapId or stage~=regional.node or tier~=Config.regionalTier(match.regionalNode) or match.onboarding) then
        return false,"Invalid regional arena."
    end
    if match.ringStage~=nil and (mode~=2 or (match.kind~="practice" and not smashTraining and not endgame and not regional and not scenario) or match.lesson
        or not indexed(match.ringStage,if regional or scenario then #RingStage.names else RingStage.trainingCount or #RingStage.names)) then
        return false,"Invalid Smash arena."
    end
    if match.showcase and (not smashTraining or not solo or n~=1) then return false,"Invalid move showcase." end
    local lead=match.teams and match.teams[1] and match.teams[1][1]
    if smashTraining and (not indexed(match.ringStage,#RingStage.names) or type(lead)~="string"
        or not Config.levels[lead] or not includesHero(RingRoster,lead) or match.lesson) then
        return false,"Invalid Smash training selection."
    end
    if mode==3 and match.kind=="training" and (type(lead)~="string"
        or not Config.levels[lead] or not includesHero(SlayerRoster,lead)) then
        return false,"Invalid Slayer training selection."
    end
    local variant=match.vesperVariant
    if variant~=nil and (not smashTraining or lead~="Vesp"
        or (variant~="original" and variant~="smash")) then
        return false,"Invalid Vesper appearance."
    end
    if smashTraining and lead=="Vesp" and variant==nil then variant="original" end
    local pair={arenaV2=true,players=table.clone(players),active=table.create(n,false),tier=tier,
        training=match.kind=="training",campaign=match.kind=="campaign" or match.kind=="training" or match.kind=="scenario" or match.kind=="mastery" or endgame,
        onboarding=match.onboarding==true,regionalNode=match.regionalNode,scenario=scenario,mastery=mastery,capture=match.capture==true,
        endgame=if endgame then match.endgame else nil,
        endgameStage=definition and definition.stage,endgameRivals=definition and table.clone(definition.heroes),
        endgameTimeLimit=definition and definition.timeLimit,
        kits={},cap=5000,starter=false,lesson=mode==2 and match.kind=="practice" and match.lesson==true,
        vesperVariant=variant,showcase=match.showcase==true,simpleRing=mode==2 and (match.kind=="pvp"
            or (match.kind=="practice" and not match.lesson))}
    pair.skyDrops=mode==2 and not pair.onboarding and (match.kind=="campaign" or match.kind=="practice" and not pair.lesson)
    local route=Routes.get(mode,stage)
    local atlasAllowed=(match.kind=="practice" and mode==3) or (match.kind=="pvp" and mode~=2)
    if stage>5 and (not route or not atlasAllowed) then
        return false,"Invalid map for this mode."
    end
    local campaignRivals=if regional then regional.rivals elseif mode==2 and match.kind=="campaign" then Config.smashCampaignRivals(tier,stage) else nil
    if mode==2 and match.kind=="campaign" and not campaignRivals then return false,"Invalid Smash campaign encounter." end
    local chosen=if scenario then scenario.rivals[1] elseif definition then definition.heroes[1] elseif campaignRivals then campaignRivals[1] elseif route then route[3] else Config.foes[mode][stage]
    if pair.showcase then chosen=if lead=="Hmkg" then "Emoo" else "Hmkg" end
    if solo then
        -- Authored endgame rivals may have an AOre trait. RingSessions already
        -- sets noRevive for arena bots; do not reject their actual hero rows.
        local authored=definition or scenario
        if authored then
            if not Catalog.units[chosen] or not includesHero(RingRoster,chosen) then
                return false,"Unavailable opponent."
            end
        elseif not table.find(pool,chosen) then return false,"Unavailable opponent." end
    end
    local busy={}
    for i,p in players do
        if p.Parent~=Players or busy[p] or self.seats[p] or not match.teams[i] then return false,"Invalid combat seat." end
        busy[p]=true
        if not pair.campaign and not pair.simpleRing then
            local kit=match.kits and match.kits[i] or 1
            if type(kit)=="table" then
                if not self.duel:shopValid(kit) then return false,"Invalid saved loadout." end
                for slot,hero in kit.heroes do
                    if match.teams[i][slot]~=hero.code then return false,"Saved lineup changed." end
                end
            elseif not indexed(kit,3) then
                return false,"Invalid combat kit."
            end
            pair.kits[i]=kit
        end
    end
    if not pair.campaign and solo then pair.kits[2]=pair.kits[1] end
    self.serial+=1
    local r={mode=mode,id=match.id,serial=self.serial,stage=stage,solo=solo,teams=match.teams,
        foe=chosen,pair=pair,finish=finish,age=0,awake={},ready={},practiceStage=match.ringStage,
        vsUntil=workspace:GetServerTimeNow()+(if pair.campaign then 0 elseif match.kind=="practice" and route then 3 else versusSeconds)}
    r.slot=if match.kind=="campaign" then Config.campaignSlot(mode,stage) else nil
    r.layout=if r.slot then r.slot.layout elseif mode==2 and route then route.ringStage else stage
    self.live[r.id]=r
    for i,p in players do
        self.seats[p]={round=r,index=i,credit=120,at=os.clock()}
        p:SetAttribute("ArenaCampaign",pair.campaign or pair.simpleRing)
    end
    local ok,why=pcall(startMode[mode],self,r)
    if not ok then
        self:stop(r.id)
        warn("Arena start",mode,stage,why)
        return false,"Could not prepare the arena."
    end
    return true
end

local function all(players,ready)
    for i in players do if not ready[i] then return false end end
    return true
end
local function deploy(r)
    if r.deployed or not all(r.pair.players,r.ready) then return end
    -- RingSessions owns one synchronized countdown after all assets are ready.
    -- No overlapping start-of-request VS timer or second countdown.
    if not r.session and workspace:GetServerTimeNow()<r.vsUntil then return end
    if r.session then
        for i,p in r.pair.players do r.session.receive(p,"ready",r.ready[i]) end
    else
        -- Avoid the legacy first-ready warmup. No fight, seat replacement
        -- or input window until all eight competitive clients are present.
        for _,seat in r.wind.slots do seat.ready=true end
        WindMap.inStage(r.layout,r.wind.reset,r.wind,false)
    end
    r.deployed=true
end

local function duelInput(self,r,i,p,op,a,b)
    local pair=r.pair
    local m=pair.match
    if op=="leave" and pair.training then settle(r,0,"Training ended") return end
    if type(op)~="table" or op.round~=m.token then return end
    if pair.training and (op.kind=="resetTraining" or op.kind=="editTraining") then
        if r.age<(r.nextReset or 0) then return end
        r.nextReset=r.age+.65
        if op.kind=="editTraining" then settle(r,0,"Training ended") return end
        self.duel:arenaEnd(pair,true)
        self.duel:arenaBegin(pair)
        r.loadedAt=r.age
        return
    end
    local team=m.teams[i]
    local f=m.E.contestants[i]
    local oldMove,oldJump,oldDash=team.moveAck,team.jumpAck,team.dashAck
    local swap,hold,cast,attack=team.active,team.holdAck,f.casting,f.intent
    self.duel:input(p,op,a,b)
    if not m.staging and f.alive and (team.moveAck~=oldMove and team.dir.Magnitude>.1
        or team.jumpAck~=oldJump or team.dashAck~=oldDash or team.active~=swap
        or team.holdAck~=hold or f.casting~=cast or f.intent~=attack) then pair.active[i]=true end
end
local function ringInput(_,r,i,p,op,key,a,b,c)
    local pair=r.pair
    if op=="awake" then
        r.awake[i]=true
        if not pair.room and all(pair.players,r.awake) then r.session.start(pair) end
    elseif op=="loadFailed" and not r.deployed and pair.room and key==pair.room.key
        and pair.room.phase=="loading" then
        -- An initial visual failure cannot strand the lobby. An in-progress
        -- rated match cannot be cancelled for credit by forging this packet.
        settle(r,0,"Smash assets could not load.")
    elseif op=="ready" and pair.room and key==pair.room.key then
        r.ready[i]=key
        -- After the first round the next hero room has its own readiness gate.
        if r.deployed then r.session.receive(p,"ready",key) end
    elseif r.deployed and (op=="input" or op=="use") then r.session.receive(p,op,key,a,b,c) end
end
local function windInput(_,r,i,p,op,key,a,b,c)
    local lobby=r.wind
    local seat=lobby.clients[p]
    if op=="join" and not seat.sent then lobby:receive(p,"join") return end
    if key~=seat.key or not seat.sent then return end
    if op=="ready" then r.ready[i]=key return end
    if not r.deployed then return end
    if op=="sync" then lobby:receive(p,op,key) return end
    if op~="input" or type(a)~="string" then return end
    local sim=lobby.simulation
    if WindMap.inStage(r.layout,sim.input,sim,i,a,b,c) and a~="cancel"
        and (a~="move" or sim.teams[i].dir.Magnitude>.1) then r.pair.active[i]=true end
end
local function permit(t,cost)
    local now=os.clock()
    t.credit=math.min(120,t.credit+120*(now-t.at))
    t.at=now
    if t.credit<cost then return false end
    t.credit-=cost
    return true
end
function Combat:remount(p)
    local seat=self.seats[p]
    if not seat or not permit(seat,8) then return end
    local r=seat.round
    local room=r.pair.room
    if r.winner==nil and room and room.phase=="loading" then
        r.ready[seat.index]=nil
        room.ready[seat.index]=nil
        sendRing(p,"prep",room.key,room.id,room.heroes,seat.index,false,false,room.cursor)
    end
end
local function bind(self,event,mode,input)
    event.OnServerEvent:Connect(function(p,...)
        local t=self.seats[p]
        if not t or t.round.mode~=mode or t.round.winner~=nil or not permit(t,1) then return end
        local ok,reason=pcall(input,self,t.round,t.index,p,...)
        if not ok and not t.reported then
            t.reported=true
            warn("Arena control",mode,reason)
        end
    end)
end

local function update(self,r,dt)
    r.age+=dt
    if r.winner~=nil then r.hold-=dt return end
    if r.mode==1 then
        local winner=self.duel:arenaStep(r.pair,dt)
        r.deployed=not r.pair.match.staging
        if winner~=nil then settle(r,winner) end
    else
        deploy(r)
        if r.session then r.session.update(dt)
        elseif r.deployed then WindMap.inStage(r.layout,r.wind.step,r.wind,dt) end
    end
    if not r.deployed and r.age-(r.loadedAt or 0)>loadSeconds then settle(r,0,"Loading timed out.") end
end
function Combat:step(dt)
    for _,r in self.live do
        local ok,reason=pcall(update,self,r,dt)
        if not ok then
            warn("Arena simulation stopped",r.mode,reason)
            settle(r,0,"Arena interrupted.")
        end
        if r.winner~=nil and r.hold<=0 and self.live[r.id]==r then
            self:stop(r.id)
            r.finish(r.winner,r.pair.active,r.issue,nil,progressCredit(r.pair))
        end
    end
end
function Combat.new()
    local self=setmetatable({live={},seats={},serial=0,duel=DuelServer.new({users={}},S.DuelEvent)},Combat)
    bind(self,S.DuelEvent,1,duelInput)
    bind(self,R.RingEvent,2,ringInput)
    bind(self,W.SlayerEvent,3,windInput)
    return self
end
return Combat
