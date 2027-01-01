--profile
local data=P.newProfile()
local serial=0
local function settle(i,winner)
    serial+=1
    local m={kind="campaign",regionalNode=i,tier=C.regionalTier(i),
        mode=2,stage=(i-1)%5+1,map=(i-1)%5+1,
        ringStage=i+17,teams={C.starters}}
    return P.reward(data,m,{receipt="region"..serial,
        winner=winner,side=1,active=true,participated=true,
        combatHit=true,damageDealt=40,rivalKOs=1,
        matchSeconds=25,utc=1780000000})
end
for i=1,5 do
    assert(C.regionalReady(data,i) and not C.regionalReady(data,i+1)
        and not settle(i+1,1))
    assert(not C.unlocked(data,2))
    local r=assert(settle(i,1))
    assert(P.valid(data) and r.fresh and r.xp==40
        and C.unlocked(data,2)==(i==5) and r.unlocked==(i==5))
    local replay=assert(settle(i,1))
    assert(replay.xp==0 and #replay.newHeroes==0
        and C.regionalClears(data)==i and data.commerce.campaignXp==i*40)
end
assert(P.owned(data).Hamg and P.owned(data).Otch and P.owned(data).E00A and P.owned(data).U008)
for j,i in {1,2,3,6,6} do
    assert(settle(i,2).xp==(if j==4 then 30 else 0) and P.valid(data))
end
print("GATES PASS 5 wins +200, 5 replay wins +0, 5 skips rejected, 3 cleared defeats +0, 2 stage 6 defeats +30 total")
