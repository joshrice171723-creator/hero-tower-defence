local now=9000000
local history,pool={},{}
local function add(id,rating,age)
 local p={UserId=id}
 history[id]={rating=rating}
 pool[p]={teams={{p=p,userId=id}},phase="queue",size=1,ranked=true,time=120-age,queuedAt=now-age}
 return p
end
local a,b=add(1,1500,70),add(2,1600,0)
assert(not Rating.pick(pool,history,now))
assert(Rating.pick(pool,history,now+10)==a)
local c=add(3,1502,0)
local first,second=Rating.pick(pool,history,now+10)
assert(first==a and second==c)
history[3].rivals={["1"]=now+500}
assert(not Rating.pick(pool,history,now))
history[3].rivals=nil
for key,value in {lockUntil=now+1,duelOwner="other"} do
 history[1][key]=value
 assert(not Rating.pick(pool,history,now))
 history[1][key]=nil
end
local clone=add(1,1500,1)
assert(not Rating.pick(pool,history,now))
pool[clone]=nil
pool[a].time=0
assert(not Rating.pick(pool,history,now))
pool[a].time=50
pool[c].rankKey="pending"
assert(not Rating.pick(pool,history,now))
assert(not Rating.pick(pool,history,now+120))
print("PASS mutual window, oldest/closest, rivals, locks, duplicate handles, expiry, reservation")
local db={rows={}}
function db:UpdateAsync(key,fn)
 if self.fail==key then self.fail=nil error("dropped") end
 local row=fn(self.rows[key])
 self.rows[key]=row
 return row
end
local ledger=Ledger.new(db,function()return now end,Rating)
local ids={1,2}
assert(not ledger:claim("same",{1,1}))
ledger:user(2,function(r)r.rating=1600 return r end)
assert(not ledger:claim("gap",ids,50))
assert(not ledger:recover(1).duelOwner and not ledger:recover(2).duelOwner)
local h=ledger:claim("A",ids,100)
assert(h and not ledger:claim("B",ids,100))
local m={ranked=true,phase="fight",size=1,teams={{userId=1,side=1},{userId=2,side=2}}}
m.practice=true
assert(not Rating.plan(m,1,h,"A",now))
m.practice=nil
m.teams[2].bot=true
assert(not Rating.plan(m,1,h,"A",now))
m.teams[2].bot=nil
local ops=Rating.plan(m,1,h,"A",now)
db.fail="user_2"
assert(not pcall(ledger.resolve,ledger,"A","commit",ops))
assert(db.rows.user_1.duelOwner=="A" and db.rows.user_1.season.games==1)
ledger:recover(2)
local _,rows=ledger:resolve("A","commit",ops)
for _,id in ids do assert(rows[id].played==1 and rows[id].season.games==1 and not rows[id].duelOwner) end
assert(not ledger:claim("repeat",ids,300))
now+=901
assert(ledger:claim("expires",ids,300))
assert(ledger:recover(1).duelOwner=="expires")
now+=121
assert(not ledger:recover(2).duelOwner and not ledger:recover(1).duelOwner)
print("PASS fresh gap, duplicate ownership, bot exclusion, partial commit, recovery, repeat and lease expiry")
for i=2,10 do
 now+=901
 local key="match"..i
 local fresh=assert(ledger:claim(key,ids,300))
 local state
 state,rows=ledger:resolve(key,"commit",Rating.plan(m,1,fresh,key,now))
 assert(state=="committed")
 local progress=Rating.progress(rows[1],now)
 assert(progress.games==i and (progress.rating~=nil)==(i>=5))
 assert(progress.banners[1].owned==(i>=5) and progress.banners[2].owned==(i==10))
end
local board=Rating.standings({b,a},rows,now)
assert(#board==2 and board[1].id==1 and board[1].wins==10 and not board[1].rivals)
local nextSeason=Rating.progress(rows[1],now+90*86400)
assert(nextSeason.games==0 and nextSeason.remaining==5 and nextSeason.banners[2].owned)
m.teams[1].left=true
local op=Rating.plan(m,2,rows,"quit",now)[1]
local quit=Rating.apply(rows[1],op,now)
assert(Rating.progress(quit,now).rating==quit.rating and quit.rating<rows[1].rating)
assert(quit.season.games==10 and quit.lockUntil>now)
print("PASS placements, server standings, permanent cosmetic flags, rollover and forfeit lock")