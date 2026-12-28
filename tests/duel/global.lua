local db,boards,wire,signatures={},{},{},{}
local now,serial=1700000000,0
local function clone(t)
 if type(t)~="table" then return t end
 local copy={}
 for k,v in t do copy[k]=clone(v) end
 return copy
end
local function guid() serial+=1 return "test-"..serial end
local pool={}
function pool:UpdateAsync(k,fn,ttl)
 assert(ttl==180)
 if self.down then error("outage") end
 fn(clone(db[k])) -- simulate discarded transaction
 local nextState=fn(clone(db[k]))
 db[k]=clone(nextState)
 return nextState
end
local function board(s)
 if boards[s] then return boards[s] end
 local rows={}
 local map={}
 function map:UpdateAsync(k,fn,ttl)
  assert(ttl==2592000)
  local row,score=fn(rows[k] and rows[k].value)
  if row then rows[k]={value=row,sortKey=score} end
 end
 function map:GetRangeAsync(direction,count)
  assert(direction=="desc" and count==10)
  local all={}
  for _,r in rows do table.insert(all,r) end
  table.sort(all,function(a,b)return a.sortKey>b.sortKey end)
  while #all>count do table.remove(all) end
  return all
 end
 boards[s]=map
 return map
end
local function server(job,private)
 return Global.new({enabled=true,job=job,place=42,currentPlace=private and 42 or 11,
  privateId=private,clock=function()return now end,guid=guid,pool=pool,rating=Rating,
  board=board,descending="desc",reserve=function()return "secret","reserved" end,
  send=function(place,p,code,data)
    assert(place==42 and code=="secret" and not data.code and not data.rating)
    wire[p.UserId]=data
  end,
  sign=function(body)local id=guid() signatures[id]=body return id end,
  verify=function(body,sig)return signatures[sig]==body end})
end
assert(not Global.new({}) and not Global.roblox({}))
local a,b=server("one"),server("two")
local dest,split=server("three","reserved"),server("four","reserved")
local x,y={UserId=1},{UserId=2}
local low,high={rating=1500},{rating=1600}
local t=assert(a:join(1,low))
assert(not b:join(1,low) and not b:cancel(1,t))
now+=10
local u=assert(b:join(2,high))
assert(not a:pair())
now+=9
assert(a:poll(1,t)=="searching" and not b:pair())
now+=1
local nonce=assert(a:pair())
assert(not b:pair() and a:poll(1,t)=="ready")
assert(a:transfer(x,t) and not a:transfer(x,t) and b:transfer(y,u))
assert(not a:admit(x,wire[1]) and not dest:admit(y,wire[1]))
assert(not server("wrong","wrong"):admit(x,wire[1]))
assert(not dest:admit(x,{nonce=nonce,signature="forged"}))
assert(dest:admit(x,wire[1]) and not split:admit(y,wire[2]))
assert(not dest:take(nonce,x,y) and dest:admit(y,wire[2]))
assert(not dest:take(nonce,x,x))
local result=assert(dest:take(nonce,y,x))
assert(result.window==100 and result.key==nonce and result.ids[1]==1)
assert(not dest:take(nonce,x,y) and not dest:admit(x,wire[1]) and not a:cancel(1,t))
print("PASS disabled, duplicate, widening, retries, signed seat, split job, one handoff")

now+=121
t=assert(b:join(1,low))
assert(not a:cancel(1,t))
now+=20
local replacement=assert(a:join(1,low))
assert(not b:cancel(1,t))
u=assert(b:join(2,low))
local reserve=a.reserve
a.reserve=function()
 assert(b:cancel(2,u))
 return "orphan","unused"
end
assert(not a:pair() and not a:poll(1,replacement))
a.reserve=reserve
local function pair()
 t=assert(a:join(1,low))
 u=assert(b:join(2,low))
 nonce=assert(a:pair())
end
pair()
now+=45
assert(not b:transfer(y,u))
pair()
local send=b.send
b.send=function()error("failed")end
assert(not b:transfer(y,u) and not a:poll(1,t))
b.send=send
pair()
assert(a:transfer(x,t) and dest:admit(x,wire[1]))
assert(dest:depart(1,nonce) and not b:transfer(y,u))
pool.down=true
assert(not a:join(1,low))
pool.down=false
print("PASS reconnect, stale cancel, reserve race, transfer expiry, failure, departure, outage")

t=assert(a:join(1,low))
for i=1,11 do now+=10 assert(a:poll(1,t)) end
now+=10
assert(not a:poll(1,t))
for i=1,16 do assert(a:join(i,low)) end
assert(not b:join(17,low))
now+=20
assert(b:join(17,low))
local season=Rating.progress({},now).season
local function profile(n,score)
 return {played=n,season={id=season,games=n,wins=2,draws=0,rating=score}}
end
assert(not a:publish(1,profile(4,1800)))
for i=1,12 do assert(a:publish(i,profile(5,1500+i))) end
assert(b:publish(1,profile(6,1700)) and a:publish(1,profile(5,1900)))
local rows=assert(dest:standings())
assert(#rows==10 and rows[1].rating==1700 and rows[2].id==12 and not rows[1].version)
now+=90*86400
assert(#b:standings()==0)
print("PASS hard timeout, capacity, standings order, stale write, rollover")

local durable={rows={user_2={rating=1800}}}
function durable:UpdateAsync(k,fn)
 self.rows[k]=fn(clone(self.rows[k]))
 return clone(self.rows[k])
end
local ledger=Ledger.new(durable,function()return now end,Rating)
local function arrive()
 now+=121
 pair()
 assert(a:transfer(x,t) and b:transfer(y,u))
 assert(dest:admit(x,wire[1]) and dest:admit(y,wire[2]))
end
arrive()
assert(not dest:claim(ledger,nonce,x,y))
assert(not durable.rows.user_1.duelOwner and not durable.rows.user_2.duelOwner)
durable.rows.user_2=nil
arrive()
local match=assert(dest:claim(ledger,nonce,x,y))
assert(match.profiles[1].duelOwner==nonce and match.expiry>now)
assert(not dest:claim(ledger,nonce,x,y))
assert(not ledger:claim("second",{1,3},50))
ledger:resolve(match.key,"cancel")
assert(not durable.rows.user_1.duelOwner and not durable.rows.user_2.duelOwner)
print("PASS real Ledger claim, stale skill rejection, duplicate ownership and release")
