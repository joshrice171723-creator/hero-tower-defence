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

local function trial(k,v,frame)
 local d=C.mastery(k)
 local r,b,tick=begin(d)
 local p,q=r.state.players[1],r.state.players[2]
 local key=C.masteryByHero[d.hero][7].skillKey or "Q"
 local action,hit
 for i=1,(if v==4 then 2400 else 1750) do
  local x,y=q.x-p.x,q.y-p.y
  local a=math.abs(x)
  local u={x=if a>3 then math.sign(x) else 0,gesture="tap"}
  if math.abs(p.x)>42 and p.x*x>0 then u.x=-math.sign(p.x) end
  if i%5==1 then
   if v==4 and q.pct<90 and a<11 then u.attack=true
   elseif v==4 and a>=11 and a<27 and (p.cd.E or 0)==0 then u.E=true
   elseif v==1 and a<28 and (p.cd[key] or 0)==0 then u[key]=true
   elseif a<14 then u.heavy=true;u.y=if v==2 then 1 elseif v==3 then -1 else 0 end
  end
  if not p.ground and p.y< -16 and p.vy<0 then
   u={x=-math.sign(p.x),jump=p.airJump and i%2==1,special=not p.airJump,y=1}
  elseif p.ledge then u={y=1}
  elseif y>9 and a<25 and p.ground and i%2==1 then u.jump=true end
  tick(u)
  if not action and (q.moveKey or q.action=="attackCharge" or q.action=="heavyCharge") then action=i end
  if not hit and b.masteryProof.damage>0 then hit=i end
  if r.phase~="fight" then break end
 end
 assert(b.scenarioSucceeded and r.elapsed==frame,k)
 print(k,v,r.elapsed,C.masteryMedal(d,r.elapsed/60,b.masteryProof.damage),action or 0,hit or 0)
end
local frames={{681,1208,595,905,648,1658,136,932,1330,1403,807,1022,314,1050,1410,532},{1109,1740,1446},{522,361},{1453,1973,1472,1874,1100}}
for v,keys in {
 {"h00p","u008","hc06","uc13","h00u","ec01","e00c","ec11","u005","oc35","e00b","uc31","ec36","hc22","ec02","oc32"},
 {"uc07","oc26","uc28"},
 {"hc08","ulic_launch"},
 {"vesper_ringout","o009","hc23","hc33","ulic"}
} do
 for i,k in keys do trial(if string.find(k,"_") then k else k.."_rival",v,frames[v][i]) end
end

local function attempt(v)
 local d=C.mastery("h00s_rival")
 local r,b,tick=begin(d)
 local p,q=r.state.players[1],r.state.players[2]
 for i=1,3100 do
  local x,y=q.x-p.x,q.y-p.y
  local a=math.abs(x)
  local u={x=if a>v then math.sign(x) elseif a<v-6 then -math.sign(x) else 0,gesture="tap"}
  if math.abs(p.x)>34 and p.x*u.x>0 then u.x=-math.sign(p.x) end
  if i%5==1 then
   if (p.cd.Q or 0)==0 and a<68 and math.abs(y)<8 then u.x=math.sign(x) u.Q=true
   elseif (p.cd.E or 0)==0 then u.E=true
   elseif a<13 then u.x=math.sign(x) u.heavy=true
   elseif a<47 then u.x=math.sign(x) u.attack=true end
  end
  if p.ledge then u={y=1}
  elseif not p.ground and p.y< -10 and p.vy<0 then
   u={x=-math.sign(p.x),jump=p.airJump and i%2==1,special=not p.airJump,y=1}
  elseif y>6 and p.ground and i%2==1 then u.jump=true end
  tick(u)
  if r.phase~="fight" then break end
 end
 assert(r.elapsed==2285 and C.masteryMedal(d,r.elapsed/60,b.masteryProof.damage)==2)
 print("h00s_rival",5,r.elapsed,2)
 return b.scenarioSucceeded
end
assert(attempt(16))
