--host --party --profile --repository
local function fresh()
 local d=P.newProfile()
 d.done[1][2]=5
 return d
end
for _,regional in {true,false} do
 for _,xp in {1940,1950,1960,1970,2000} do
  local d=fresh()
  local c=P.ensureCommerce(d)
  c.regionProgress={version=1,clears=49}
  c.campaignXp=xp c.xpBoost=1
  local match={kind="campaign",mode=2,tier=2,stage=1,teams={C.starters}}
  if regional then match.regionalNode=50 match.stage=5 match.ringStage=67 end
  local r=assert(P.reward(d,match,{side=1,winner=1,active=true,participated=true,utc=1780000000,receipt="qa-xp"}))
  assert(r.xp==math.min(60,2000-xp) and c.xpBoost==(if xp>=1960 then 1 else 0) and P.valid(d))
 end
end
print("XP PASS 10/10 capped regional and legacy rewards")
for _,mode in {"expiredClose","lateTransform","retryAtExpiry","retryClose","takeover"} do
 local clock,calls,fail,stall,lost=0,0,false,false,0
 local db={}
 function db:GetAsync()return Progress.copy(self.row)end
 function db:UpdateAsync(k,fn)
  calls+=1
  if fail then fail=false error("temporary failure") end
  if stall then clock+=2 end
  local row=fn(self:GetAsync())
  if row then self.row=Progress.copy(row) end
  return row
 end
 local r=Repo.new({db=db,legacy={GetAsync=function()return nil end},guid=function()return "A"end,
 now=function()return clock end,wait=function(n)clock+=n end,spawn=function(f)f()end,report=function()end,
 lost=function()lost+=1 end,committed=function()end},P,Progress.copy,{})
 local h=assert(r:open(44))
 P.ensureCommerce(h.data).receipts.test="key"
 calls=0
 clock=if mode=="expiredClose" then 150 elseif mode=="retryClose" then 10 else 149
 fail=mode=="retryAtExpiry" or mode=="retryClose"
 stall=mode=="lateTransform"
 if mode=="takeover" then db.row.owner="B";db.row.expires=300 end
 if mode=="lateTransform" or mode=="retryAtExpiry" then r:changed(h,true) else r:close(h) end
 local paid=r:paidReceipt(h,"test","key")
 assert(not r:busy() and not r:usable(h))
 assert(paid==(mode=="retryClose") and (db.row.data.commerce.receipts.test=="key")==paid)
 if mode=="expiredClose" then assert(calls==0) end
 if mode=="takeover" then assert(db.row.owner=="B" and db.row.expires==300) end
 if mode=="retryClose" then assert(calls==2 and db.row.owner=="" and db.row.expires==0) end
 assert(lost==(if mode=="lateTransform" or mode=="retryAtExpiry" then 1 else 0))
end
print("LEASE PASS 5/5 expiry, stalled transform, retry, valid close, takeover")
local function setup()
 t=100
 local s,seats,starts={},{},{}
 for i=1,4 do
  local p={UserId=i,SetAttribute=function()end,DisplayName="person "..i}
  seats[i]={player=p,hero="Hmkg"}
  s[p]={state="lobby",account={data=fresh()}}
 end
 local m=Matches.new({sessions=s,C=C,Queue=Queue,P=P,public=true,int=Progress.int,copy=Progress.copy,
  repo={usable=function(_,a)return a~=nil end},stage=function(p,k)s[p].state=k end,
  lobby=function(p)s[p].state="lobby"end,send=function()end,notify=function()end,report=error,
  utc=function()return 1780000000 end,now=os.clock,guid=function()return "qa" end,randomMap=function()return 2 end,
  combat={supportsRule=function()return true end,start=function(_,match)table.insert(starts,match)return true end}})
 return m,s,seats,starts,seats[1].player,seats[2].player
end
for i=1,8 do
 local m,s,seats,starts,a,b=setup()
 local v={hero="Hmkg",stage=18,format="2v2",objective="stock",stocks=3,seconds=180,gear="none",difficulty=2}
 local admitted
 if i==1 then seats[4].player.UserId=2
 elseif i==2 then seats[2]=nil
 elseif i==3 then s[b].checkingTransfer=true
 elseif i==4 then s[a].departing=true
 elseif i==5 then s[a].transfer={}
 elseif i==6 then seats={seats[1]} end
 if i==5 or i==8 then m.regional(a,1,C.starters)
 elseif i==4 then admitted=m.battle(v,{seats[1]},function()return true end)
 else admitted=m.battle(v,seats) end
 assert((#starts==1)==(i>=6) and (i>=6 or not admitted),"admission "..i)
end
print("ADMISSION PASS 5 refusals, 3 legal starts using a supported stub adapter")
for i=1,10 do
 local m,s,seats,starts,a,b=setup()
 m.queue(a,2,C.starters)
 assert(s[a].ticket)
 if i==8 then t=131 end
 if i==1 then s[a]=nil
 elseif i==2 then s[a].ticket=table.clone(s[a].ticket)
 elseif i==3 then b.UserId=a.UserId
 elseif i==4 then s[a].account=table.clone(s[a].account)
 elseif i==9 then s[a].checkingTransfer=true end
 if i~=6 then m.queue(b,2,C.starters) end
 m.tick(t)
 if i<=4 or i==9 then
  assert(s[b].state==(if i==3 then "lobby" else "queue") and not s[b].offer)
 elseif i==6 then
  t=129.99 m.practice(a) assert(#starts==0)
  t=130 m.practice(a) m.practice(a)
  assert(#starts==1 and starts[1].kind=="practice" and #starts[1].players==1)
 else
  local id=s[a].offer.id
  if i==5 then
   s[b]=nil m.tick(t) m.response(a,"accept",id)
   assert(s[a].state=="queue" and not s[a].offer)
  elseif i==7 then
   m.response(a,"accept",id) m.response(a,"accept",id) t+=15 m.tick(t)
   assert(s[a].ticket and not s[b].ticket)
   m.queue(b,2,C.starters) m.tick(t)
   m.response(a,"accept",id) assert(not s[a].offer.accepted[a])
   m.leave(a) assert(not s[a].ticket and s[b].state=="queue")
  elseif i==8 then
   m.practice(a) m.response(a,"accept",id) m.response(b,"accept",id)
   assert(#starts==1 and starts[1].kind=="pvp" and #starts[1].players==2)
  else
   m.response(b,"decline",id) m.response(a,"accept",id)
   assert(not s[b].ticket and s[a].state=="queue")
  end
 end
 assert(i==6 or i==8 or #starts==0)
end
print("SEARCH PASS 10/10 session, identity, offer, opt-in, timeout, duplicates and late response")
