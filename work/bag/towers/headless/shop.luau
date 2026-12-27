local a,b={UserId=1,DisplayName="A"},{UserId=2,DisplayName="B"}
local hub={join=function() end,leave=function() end}
local queue={hub=hub,users={[a]={match=hub,inLobby=true},[b]={match=hub,inLobby=true}}}
local latest={}
local s=require("./DuelServer").new(queue,{FireClient=function(_,p,v) latest[p]=v end})
s:input(a,"join")
s:input(b,"join")
s:input(a,"pick",latest[a].options[1].code)
for _,it in latest[a].shop do
 s:step(.1)
 local t=s.players[a].teams[1]
 t.gold=5000
 t.heroes[1].items={}
 s:input(a,"buy",1,it.code)
 if not it.cost or it.cost<=0 or t.gold~=5000-it.cost or it.code=="tgxp" then print(it.code,it.cost,t.gold) end
end
print(#latest[a].shop)
