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

for key,recipe in {ec29_chain={301},edem_chain={217},ec14_chain={232},hamg_rival={881},e00a_focus={277,"123",0,11},hc06_focus={230,"123",22,11},uc09_focus={400,"213",22,11},ec11_focus={165,"123",22,23},ec14_focus={336,"213",12,11}} do
 local d=C.mastery(key)
 local r,pair,tick=begin(d)
 local p,q=r.state.players[1],r.state.players[2]
 local front,wake=false,nil
 for i=1,recipe[1] do
  local u={}
  if recipe[2] then
   local zs=Engine.objectiveTargets(r.state)
   for j=1,#zs do
    local z=zs[tonumber(recipe[2]:sub(j,j))]
    if r.state.ringMap.targetHP[z.index]<=0 then continue end
    local x,y=z.x-p.x,z.y-p.y-4
    u.x=if math.abs(x)>3 then math.sign(x) else 0
    u.attack=math.abs(x)<recipe[4] and i%(if key=="e00a_focus" then 5 else 4)==1
    u.gesture="tap"
    u.jump=i%2==1 and (p.ground and (recipe[3]==0 or math.abs(x)>recipe[3]) or p.y< -13 and p.vy<0)
    if math.abs(y)>5 and math.abs(x)<10 then u.y=math.sign(y) end
    break
   end
   if p.ledge then u={y=1} end
  elseif d.kind=="combo" then
   local x=q.x-p.x
   front=front or x< -5
   u.x=if not front then 1 elseif math.abs(x)>3 then math.sign(x) else 0
   if front and math.abs(x)<9 and i%4==1 then u.attack=true;u.gesture="tap";u.y=0 end
   if not p.ground and p.vy<0 and p.y< -13 then u.jump=i%2==1;u.x=-math.sign(p.x) end
  else
   local x=q.x-p.x
   u.x=if math.abs(x)>2 then math.sign(x) else 0
   if p.x*x>0 and math.abs(p.x)>36 then u.x=-math.sign(p.x) end
   if i%4==1 and math.abs(x)<16 then u.heavy=true;u.gesture="tap" end
   if p.y< -16 and not p.ground and p.vy<0 then u={x=-math.sign(p.x),jump=p.airJump and i%2==1,special=not p.airJump,y=1}
   elseif p.ledge then u={y=1} end
  end
  tick(u)
  if not wake and (q.moveKey or q.action=="attackCharge") then wake=i end
  if r.phase~="fight" then break end
 end
 assert(pair.scenarioSucceeded and r.elapsed==recipe[1],key)
 print(key,r.elapsed,C.masteryMedal(d,r.elapsed/60,pair.masteryProof.damage),wake)
end
