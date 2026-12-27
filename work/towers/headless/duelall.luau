for trial=1,25 do
local a,b={UserId=1,DisplayName="A"},{UserId=2,DisplayName="B"}
local hub={join=function() end,leave=function() end}
local queue={hub=hub,users={[a]={match=hub,inLobby=true},[b]={match=hub,inLobby=true}}}
local latest={}
local s=require("./DuelServer").new(queue,{FireClient=function(_,p,v) latest[p]=v end})
s:input(a,"join")
s:input(b,"join")
for _,p in {a,b} do
 local n=0
 for k=1,3 do local o=latest[p].options[(trial+k-2)%25+1]
  if not o.locked and n<3 then s:input(p,"pick",o.code) n+=1 end
 end
 s:input(p,"buy",1,"rhth")
 s:step(.1)
 local t=latest[p].teams[latest[p].side]
 print(t.heroes[1].name,t.gold,#latest[p].shop,#latest[p].options,t.heroes[1].items[1])
 assert(t.gold==4500)
 s:input(p,"sell",1,1)
 s:step(.1)
 assert(latest[p].teams[latest[p].side].gold==4750)
 s:input(p,"ready")
end
s:step(.1)
assert(latest[a].phase=="fight")
s:input(a,"swap",2)
s:step(.1)
assert(latest[a].teams[1].active==2)
for i=1,250 do
 if latest[a].phase=="ended" then print("ended",i,latest[a].winner) break end
 for _,p in {a,b} do
  if i%40==0 then s:input(p,"swap",(i/40)%3+1) end
  local team=latest[p].teams
  local me=team[latest[p].side]
  local rival=team[3-latest[p].side]
  local d=rival.heroes[rival.active].pos-me.heroes[me.active].pos
  local aim=vector.normalize(d)
  if vector.magnitude(d)>3 then s:input(p,"move",aim.X,aim.Z) else s:input(p,"move",0,0) end
  s:input(p,"jump")
  s:input(p,"attack",aim)
  s:input(p,"cast",i%4+1,aim)
 end
 s:step(.1)
end

end
