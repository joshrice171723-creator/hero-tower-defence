local a,b={UserId=1,DisplayName="A"},{UserId=2,DisplayName="B"}
local hub={join=function() end,leave=function() end}
local queue={hub=hub,users={[a]={match=hub,inLobby=true},[b]={match=hub,inLobby=true}}}
local latest={}
local s=require("./DuelServer").new(queue,{FireClient=function(_,p,v) latest[p]=v end})
s:input(a,"join")
s:input(b,"join")
local m=s.players[a]
assert(m.time==60)
local t=m.teams[1]
for _,p in {a,b} do
 for i=1,3 do s:input(p,"pick",latest[p].options[i].code) end
end
local function input(action,i,j) s:input(a,action,i,j) end
local code=t.heroes[1].code
input("buy",1,"rhth")
input("stash",1,1)
input("pick",code)
assert(t.gold==4500 and #t.bag==1)
input("pick",code)
input("equip",3,1)
input("sell",3,1)
assert(t.gold==4750 and #t.bag==0)
s:step(.1)
local hp=t.heroes[1].maxHp
input("buy",1,"tstr")
assert(t.heroes[1].maxHp==hp+25)
for i=1,6 do input("buy",1,"rhth") end
input("buy",2,"rhth")
input("stash",2,1)
input("equip",1,1)
assert(#t.bag==1)
s:step(.1)
input("ready")
s:input(b,"ready")
s:step(.1)
local u=t.heroes[1]
assert(u.tomes.str==1 and u.level==10 and u.items[6])
u.hp,u.mp=50,5
u.itemTimers.rhth=30
input("stash",1,2)
input("equip",1,2)
assert(u.hp==50 and u.mp==5 and u.itemCds[2]==30)
input("equip",2,1)
assert(#t.bag==1)
u.alive,u.hp,u.revivePos=false,0,{u.x,u.y}
u.respawnAt=100
s:step(.1)
assert(#m.loot==0)
u.revivePos=nil
s:step(.1)
assert(#m.loot==6 and t.active==2 and not u.items[1])
local v=m.teams[2].heroes[1]
s:input(b,"loot",1)
assert(#m.loot==6)
v.pos=m.loot[1].pos
s:input(b,"loot",1)
s:input(b,"loot",1)
assert(#m.loot==5 and #m.teams[2].bag==1)
s:input(b,"equip",1,1)
assert(v.itemTimers.rhth==30)
print("inventory, resurrection, death and pickup passed")
