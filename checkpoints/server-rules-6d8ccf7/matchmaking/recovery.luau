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
  read=function(k)return copy(data[k]) end,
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

onWrite=function()assert(a.cancel(people[1]))end
assert(a.enqueue(v,group(1),key) and not next(held) and not next(data[key]))
local function connect()
 assert(a.enqueue(v,group(1),key))
 assert(not a.enqueue(v,{{player={UserId=1},hero=v.hero},{player={UserId=9},hero=v.hero}},key))
 assert(b.enqueue(v,group(3),key))
 b.step() a.step()
 return trips[#trips].token
end
local hint=connect()
assert(not a.failed(people[1],{pool=key,id="wrong",attempt=1},true))
assert(a.failed(people[1],hint,true))
assert(#trips==3 and trips[3].players[1]==people[1] and not a.failed(people[1],hint,true))
assert(a.failed(people[1],trips[3].token,true))
assert(not held[people[1]] and not held[people[2]] and b.cancel(people[3]))
hint=connect()
assert(a.failed(people[1],hint,false) and #trips==5 and b.cancel(people[3]))
hint=connect()
local x=build("slot-"..created,"destination")
for i=1,2 do a.drop(people[i]) held[people[i]]=nil end
assert(x.arrive(people[1],hint))
x.drop(people[1]) held[people[1]]=nil
assert(b.cancel(people[3]) and not x.arrive(people[1],nil))
x.step()
hint=connect()
local dest=build("slot-"..created,"destination2")
local m=Party.menu({
 available=function(p)return held[p]==nil end,owned=function(_,h)return h==v.hero end,
 refresh=function()end,returnOnly=true,enqueue=function(w,s)return dest.enqueue(w,s,key)end
})
restore=m.recover canRetry=m.canRetry
for i=1,2 do a.drop(people[i]) held[people[i]]=nil assert(dest.arrive(people[i],hint)) end
local function view(i)return m.view(people[i])end
local function op(i,k)
 local arg={action=k,epoch=view(i).epoch}
 if k=="ready" then arg.ready=true arg.hero=v.hero end
 return m.command(people[i],arg)
end
local epoch=view(1).epoch
assert(dest.cancel(people[2]))
assert(b.cancel(people[3]) and not next(held))
assert(view(1).leader and not view(2).leader and #view(1).roster==2 and not view(1).ready and not view(2).ready)
assert(view(1).roster[2].hero==v.hero and view(1).settings.stage==18)
assert(not m.command(people[1],{epoch=epoch,action="leave"}))
assert(not op(1,"queue") and op(1,"ready") and not op(1,"queue") and op(2,"ready"))
assert(not op(2,"queue") and op(1,"queue") and held[people[1]] and held[people[2]])
assert(dest.cancel(people[1]) and started==0 and not next(held))
print("RECOVERY PASS late write, duplicate identity, one passenger, stale retry, permanent failure, cancelled reconnect, restored pair, fresh consent, leader retry")
