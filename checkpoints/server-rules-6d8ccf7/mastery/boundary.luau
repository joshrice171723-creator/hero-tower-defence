--engine
local function begin(def)
 local player={}
 local pair={arenaV2=true,players={player},active={false},tier=1,campaign=true,stage=def.mapId,mastery=def,scenario=def,
   rows={{{code=def.hero}},{{code=def.rivals[1]}}}}
 local result={}
 local api=Sessions(Engine,Roster,function()end,function(_,winner,issue)result.winner,result.issue=winner,issue end,1,nil,Kits)
 api.start(pair)
 local room=pair.room
 api.receive(player,"ready",room.key)
 for _=1,120 do if room.phase=="fight" then break end api.update(1/60) end
 assert(room.phase=="fight")
 local function tick(u) api.receive(player,"input",room.key,u) api.update(1/60) end
 return room,pair,tick,result
end
for tick=89,93 do
 local trial=C.mastery("vesper_triplejump")
 local room,pair,step=begin(trial)
 for i=1,tick do step({jump=i==tick-30 or i==tick-15 or i==tick}) end
 assert(pair.scenarioSucceeded and room.elapsed==tick and pair.masteryProof.tripleJump)
end
--profile
local d=P.newProfile()
d.commerce.regionProgress={version=1,clears=75}
d.commerce.campaignXp=2000
local n,bad,records=0,0,0
local function settle(trial,t,damage)
 local m={mode=2,kind="mastery",masteryVersion=trial.version,masteryKey=trial.key,ringStage=trial.mapId,teams={{trial.hero}}}
 local op={side=1,winner=1,active=true,participated=true,scenarioSucceeded=true,matchSeconds=math.round(t/6)/10,masteryProofKey=trial.key,masteryTicks=t,masteryDamage=damage,receipt="edge_"..t}
 local data=Progress.copy(d)
 local r=assert(P.reward(data,m,op),trial.key)
 assert(r.xp==0)
 local actual=C.masteryMedal(trial,t/60,damage)
 n+=1
 if actual~=r.masteryMedal then bad+=1 end
 if r.personalBestMs~=math.round(t*1000/60) then records+=1 end
 if trial.key=="vesper_triplejump" and t<94 then print("Vesper",t,r.masteryMedal,r.personalBestMs) end
end
for _,trial in C.masteryDefinitions do
 if trial.damageMedals then
  for _,x in {0,.01,5,5.01,15,15.01} do settle(trial,trial.limit*60,x) end
 else
  for _,limit in {trial.platinum,trial.gold,trial.silver} do
   for offset=-1,3 do
    local tick=math.round(limit*60)+offset
    if tick<=trial.limit*60 then settle(trial,tick,0) end
   end
  end
 end
end
print("Settlement probes",n,"wrong medal",bad,"wrong ms",records)
assert(bad==0 and records==0)