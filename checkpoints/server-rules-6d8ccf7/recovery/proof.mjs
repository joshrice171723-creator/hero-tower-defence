import {LuauState} from 'luau-web'
import fs from 'node:fs'
import assert from 'node:assert/strict'
const host=fs.readFileSync('source/SeriesHost.luau','utf8')
const receipt=host.slice(host.indexOf('    function Commerce.onShopReceipt'),host.indexOf('\nend\n\nlocal function closeShop'))
assert(receipt.length>500 && fs.readFileSync('qa/receipts.luau','utf8').includes(receipt),'Receipt fixture needs regeneration for changed host')
const vm=await LuauState.createAsync({print:console.log})
const src=fs.readFileSync('source/ArenaCombat.luau','utf8')
const s=src.slice(src.indexOf('local function indexed('),src.indexOf('local function duel('))
await vm.loadstring(`local Config={ruleVersion=1}; local RingEngine,Combat={},{}
`+s+`
local rule=table.freeze({mode="campaign",id="test",version=1,timerTicks=3600})
assert(not Combat:supportsRule(rule) and not Combat:battleCapabilities())
local function test(p)
  local round={pair={rules=rule,ruleProof=p}}
  settle(round,1)
  return round
end
local valid={id="test",version=1,ticks=3600,complete=true,winner=1}
local r=test(valid)
assert(r.winner==1 and not r.issue)
settle(r,2,"duplicate")
assert(r.winner==1 and not r.issue)
assert(test(nil).issue)
local count=1
for _,change in {{id="bad"},{version=2},{winner=2},{complete=false},{ticks=0},{ticks=3601},{ticks=1.5}} do
 local p=table.clone(valid)
 for k,v in change do p[k]=v end
 local z=test(p)
 assert(z.issue and z.winner==0)
 count+=1
end
local legacy={pair={}}
settle(legacy,1)
assert(legacy.winner==1 and not legacy.issue)
print("invalid rejected",count,"valid at bound, duplicate, legacy, absent hooks passed")
`,'proof',true)()
vm.destroy()
