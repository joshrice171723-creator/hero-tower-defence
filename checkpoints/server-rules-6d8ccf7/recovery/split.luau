--party
-- MemoryStore yields across servers and serializes every returned table.
-- Test copies emulate the serialization boundary. The adapters are mocks.
local function copy(a)
 if type(a)~="table" then return a end
 local b={}
 for k,v in a do b[k]=copy(v) end
 return b
end
local data,held,trips,people,locked={},{},{},{},{}
local created,started,guid=0,0,0
local fail,restore,canRetry,onWrite=false
local events={}
local function build(private,job)
 return Queue.reserved({
  utc=function()return t end,guid=function()guid+=1 return "uid-"..guid end,
  spawn=function(f)f()end,private=private,job=job,
  update=function(k,fn,ttl)
   assert(ttl==120)
   if fail=="store" then error("unavailable") end
   local draft=fn(copy(data[k]))
   if onWrite then local f=onWrite onWrite=nil f() end
   data[k]=copy(draft)
   return copy(draft)
  end,
  read=function(k)if fail=="read" then error("read")end return copy(data[k]) end,
  reserve=function()created+=1 return "private-key","slot-"..created end,
  travel=function(access,players,hint)
   if fail=="travel" then error("teleport denied") end
   assert(access=="private-key" and #players==(if hint.attempt==2 then 1 else 2) and not hint.access and not hint.roster and not hint.settings)
   table.insert(trips,{players=players,token=hint})
  end,
  usable=function(p,hero,j)return not locked[p] and held[p]==j and hero=="Hmkg" end,
  hold=function(p,j)assert(not held[p]) held[p]=j end,
  release=function(p,j)assert(held[p]==j) held[p]=nil end,
  start=function(v,seats)
   assert(v.format=="2v2" and #seats==4)
   for i,s in seats do assert(s.player.UserId==i and not held[s.player]) end
   started+=1 return true
  end,
  recover=function(x,y,w)if restore then assert(restore(x,y,w)) end end,
  canRetry=function(s)return canRetry and canRetry(s) end,
  split=function(p,id)
   assert(not held[p] and not events[p])
   events[p]=id

  end,
  failed=function()error("unexpected failure")end
 })
end
local a,b=build("","source-1"),build("","source-2")
local v={stage=18,format="2v2",hero="Hmkg",stocks=3,seconds=180,objective="stock",difficulty=2,gear="none"}
local key=C.battleRule(Stage,v,{Hmkg=true}).id
local function group(i)
 local out={}
 for k=i,i+1 do
  people[k]={UserId=k,DisplayName="Player "..k}
  table.insert(out,{player=people[k],hero=v.hero})
 end
 return out
end


local function start()
 assert(a.enqueue(v,group(1),key) and b.enqueue(v,group(3),key))
 b.step() a.step()
 local dest=build("slot-"..created,"dest")
 local hint=trips[#trips].token
 for _,i in {1,4} do
  local p=people[i]
  local source=if i==1 then a else b
  source.drop(p) held[p]=nil
  assert(dest.arrive(p,hint))
 end
 return dest,hint
end
local dest,hint=start()
t+=4 fail="read" a.step() b.step() fail=false
assert(held[people[2]] and held[people[3]] and #trips==2 and not next(events))
assert(dest.cancel(people[1]))
assert(events[people[1]]==2 and events[people[4]]==3)
t+=6 a.step() b.step()
assert(not next(held) and events[people[2]]==1 and events[people[3]]==4)
assert(not a.failed(people[2],hint,true) and not dest.arrive(people[3],hint))
assert(#trips==2 and started==0)
dest,hint=start()
assert(a.failed(people[2],hint,true) and #trips==5)
assert(a.failed(people[2],trips[5].token,true))
dest.step() b.step()
assert(events[people[1]]==2 and events[people[2]]==1 and events[people[4]]==3)
t+=4 b.step()
assert(not next(held) and events[people[3]]==4 and started==0)
dest,hint=start()
t+=121 dest.step() a.step() b.step()
assert(not next(held) and events[people[1]]==2 and events[people[2]]==1 and events[people[3]]==4 and events[people[4]]==3)
assert(not next(data[key]) and started==0 and #trips==7)
print("SPLIT PASS cancellation, transient read fault, failed retry, lost seat expiry, original partners only, zero starts")

local l,r={UserId=11,DisplayName="A"},{UserId=22,DisplayName="B"}
local sa,sb={id=11,player=l,hero="Hmkg"},{id=22,player=r,hero="H00P"}
local busy=false
local function menu()
 return Party.menu({formats={"1v1","2v2"},returnOnly=true,available=function()return not busy end,
 owned=function()return true end,friends=function()return true end,refresh=function()end,enqueue=function()error("retry")end})
end
local function cmd(m,p,op,t)
 t=t or {};t.epoch=m.view(p).epoch;t.action=op;assert(m.command(p,t),op)
end
for _,p in {l,r} do
 local q=if p==l then r else l
 for _,source in {true,false} do
  local m=menu()
  if source then
   m.view(q) cmd(m,p,"create") cmd(m,p,"invite",{targetUserId=q.UserId})
   cmd(m,q,"accept",{nonce=m.view(q).invite})
   assert(m.configure(p,{format="2v2"}))
  else assert(m.recover(sa,sb,{format="2v2"})) end
  cmd(m,p,"ready",{ready=true,hero=if p==l then sa.hero else sb.hero})
  local old=m.view(p).epoch
  m.drop(q,source)
  local v=m.view(p)
  assert(#v.roster==0 and not v.settings and not v.ready and v.regroupUserId==q.UserId and not m.canRetry({sa,sb}))
  assert(m.split(p,q.UserId) and m.view(p).epoch==v.epoch)
  assert(not m.command(p,{epoch=old,action="create"}))
  cmd(m,p,"create")
  assert(not m.view(p).regroupUserId and not m.split(p,q.UserId))
 end
end
local m=menu()
busy=true;assert(not m.split(l,22));busy=false
assert(not m.split(l,11) and not m.split(l,0) and m.split(l,22))
busy=true;assert(not m.view(l).regroupUserId);busy=false
m.view(r);cmd(m,r,"create");cmd(m,r,"invite",{targetUserId=11})
local n=m.view(l).invite
assert(n and not m.split(l,22) and m.view(l).invite==n)
cmd(m,l,"accept",{nonce=n})
assert(not m.split(l,22) and m.configure(r,{format="2v2"}))
cmd(m,l,"ready",{ready=true,hero=sa.hero});cmd(m,r,"ready",{ready=true,hero=sb.hero})
assert(not table.find(m.view(r).actions,"queue") and not m.canRetry({sb,sa}))
m.drop(r);assert(#m.view(l).roster==1 and not m.view(l).regroupUserId)
cmd(m,l,"leave");assert(not m.view(l).regroupUserId)
assert(m.split(l,22) and m.recover(sa,sb,{format="2v2"}) and m.canRetry({sa,sb}))
cmd(m,l,"disband");assert(not m.view(l).regroupUserId)
print("REGROUP PASS source and destination drop, fresh invites and rooms, stale epoch, private retry denied")
