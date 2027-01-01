--[[
First-victory QA | cloud-only offline result
ArenaProgress SHA-256 before and after bfdf913bcd67656f2f7deb74ac088d06db297f24572145ea8e88d8208f8c67d7
No runtime changes or rollback required. Place this file under qa/ in the
polish bundle with the mastery timing patch. Run node qa/run.mjs onboarding.
The --party harness flag loads Queue for Matches. No party cases were run.
ArenaMatches.firstBattle and .regional -> finish -> ArenaProgress.reward
-> ArenaRepository.changed and committedRevision. Stubbed combat callback
and store. Existing first eligible clear grants a new hero when available.
This test covers starter accounts and existing progress, not a universal
limit on natural unlocks from unrelated XP thresholds.
Observed:
Fresh Hmkg,H00P,Emoo
Quit and late result 0 receipts
Meaningful loss 30 XP, no hero. Inactive win 0 XP, no clear.
Onboarding Hamg Glass Magus 40 XP, 70 cumulative after loss.
Repeated callback, lost write acknowledgement, rejoin, duplicate receipt
and same-day replay passed. Replay 0 XP, 0 new heroes.
Separate fresh regional win Hamg 40 XP. Regional replay 0 XP, 0 heroes.
Veteran retained Hmkg,H00P,Emoo,Hamg,Otch,E00A. No first battle available.
Pre-owned Hamg -> Otch Horn Warchief.
Native DataStore, Roblox client and combined build not exercised.
]]
--profile --repository
local now,count,retries,writes=1780000000,0,0,0
local db={rows={}}
function db:GetAsync(k)return Progress.copy(self.rows[k])end
function db:UpdateAsync(k,fn)
 local row=fn(self:GetAsync(k))
 if row then self.rows[k]=Progress.copy(row) writes+=1 end
 if retries>0 then retries-=1 error("lost acknowledgement") end
 return row
end
local function server()
 return Repo.new({db=db,legacy={GetAsync=function()return nil end},
    guid=function()count+=1 return "worker-"..count end,now=function()return now end,
    wait=function(n)now+=n end,spawn=function(f)f()end,report=function()end,lost=function()end,
    committed=function()end},P,Progress.copy,{})
end
local x,y=server(),server()
--profile --repository --party --host
local repo=server()
local p={UserId=71,DisplayName="Test",SetAttribute=function()end}
local u={state="lobby",account=assert(repo:open(71))}
local report,callback,serial=nil,nil,0
local stub={supportsRule=function()return false end,stop=function()end,
 start=function(_,match,finish) callback=finish return true end}
local m=Matches.new({sessions={[p]=u},repo=repo,C=C,P=P,Queue=Queue,combat=stub,copy=Progress.copy,
 now=function()return now end,utc=function()return now end,guid=function()serial+=1 return "win"..serial end,
 report=error,notify=function()end,stage=function(_,v)u.state=v end,lobby=function(_,r)u.state="lobby";report=r end})
local function data()return u.account.data end
local function roster()
 local list={}
 for _,k in C.order do if P.owned(data())[k] then table.insert(list,k) end end
 return table.concat(list,",")
end
local initial=roster()
print("Fresh",initial)
assert(initial=="Hmkg,H00P,Emoo" and P.firstBattleAvailable(data()))
local function settle(winner,active)
 assert(u.match)
 report=nil
 callback(winner,{active},nil,nil,{{participated=active,combatHit=active,damageDealt=15,rivalKOs=1,matchSeconds=31}})
 assert(report and not u.match and P.valid(data()))
 return report
end
m.firstBattle(p)
assert(u.match.match.onboarding)
local late=callback
m.leave(p)
late(1,{true},nil,nil,{{participated=true}})
assert(not u.match and #data().receipts==0 and P.firstBattleAvailable(data()) and roster()==initial)
print("Quit and late result",#data().receipts)
m.firstBattle(p)
local r=settle(2,true)
print("Loss",r.xp)
assert(not r.firstVictory and roster()==initial and P.firstBattleAvailable(data()))
m.firstBattle(p)
r=settle(1,false)
assert(r.inactive and r.xp==0 and roster()==initial and P.firstBattleAvailable(data()))
m.firstBattle(p)
retries=1
r=settle(1,true)
assert(r.firstVictory and #r.newHeroes==1 and r.newHeroes[1]=="Hamg" and r.xp==40 and r.firstVictorySaved)
local total=data().commerce.campaignXp
print("Onboarding",r.newHeroes[1],C.names[r.newHeroes[1]],r.xp,total,roster())
local n=#data().receipts
callback(1,{true},nil,nil,{{participated=true}})
assert(#data().receipts==n and data().commerce.campaignXp==total)
repo:close(u.account)
local y=server()
local restored=assert(y:open(71))
assert(P.valid(restored.data) and restored.data.commerce.firstVictory and P.owned(restored.data).Hamg and restored.data.commerce.campaignXp==total)
assert(not P.reward(restored.data,{}, {receipt=restored.data.receipts[n]}))
y:close(restored)
u.account=assert(repo:open(71))
m.firstBattle(p)
assert(not u.match)
m.solo(p,"campaign",2,1,1,table.clone(C.starters),1)
r=settle(1,true)
assert(not r.firstVictory and #r.newHeroes==0 and r.xp==0)
print("Rejoin, duplicate receipt, replay",r.xp,#r.newHeroes)
repo:close(u.account)
u.account=assert(repo:open(72))
m.regional(p,1,C.starters)
r=settle(1,true)
assert(r.firstVictory and r.xp==40 and #r.newHeroes==1 and r.newHeroes[1]=="Hamg")
m.regional(p,1,C.starters)
r=settle(1,true)
assert(not r.firstVictory and #r.newHeroes==0 and r.xp==0 and C.regionalClears(data())==1)
print("Regional",roster(),data().commerce.campaignXp)
repo:close(u.account)
u.account=assert(repo:open(73))
data().done[1][2]=3
assert(P.valid(data()) and not P.firstBattleAvailable(data()))
local prior=roster()
m.firstBattle(p)
assert(not u.match and roster()==prior)
print("Veteran preserved",prior)
repo:close(u.account)
u.account=assert(repo:open(74))
data().commerce.earned.Hamg=true
assert(P.valid(data()) and P.firstBattleAvailable(data()))
m.firstBattle(p)
r=settle(1,true)
assert(r.firstVictory and #r.newHeroes==1 and r.newHeroes[1]~="Hamg")
print("Previously owned Glass Magus",r.newHeroes[1],C.names[r.newHeroes[1]])

