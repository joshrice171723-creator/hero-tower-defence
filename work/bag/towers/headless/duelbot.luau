local p={UserId=1,DisplayName="A"}
local hub={join=function() end,leave=function() end}
local queue={hub=hub,users={[p]={match=hub,inLobby=true}}}
local last
local s=require("./DuelServer").new(queue,{FireClient=function(_,_,v) last=v end})
s:input(p,"join")
for i=1,82 do s:step(.1) end
assert(last.phase=="draft")
for _,code in {"Hmkg","H00P","HC06"} do s:input(p,"pick",code) end
s:input(p,"ready")
for i=1,600 do
 s:step(.1)
 if i%100==0 then print(i,last.phase,last.teams[2].heroes[1].pos,last.teams[1].heroes[1].hp) end
 if last.phase=="ended" then break end
end
assert(last.teams[1].heroes[1].hp<last.teams[1].heroes[1].maxHp)
s:input(p,"leave")
assert(not s:contains(p) and last==false)
