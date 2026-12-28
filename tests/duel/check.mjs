import {LuauState} from 'luau-web'
import fs from 'node:fs'
let l=await LuauState.createAsync()
const main=fs.readFileSync('live/src/ServerScriptService/Main.server.luau','utf8')
l.loadstring(main,'Main',true)
const first=main.match(/^local nextVerdant=.*$/m)[0]
const advance=main.match(/E\.verdant=nextVerdant\s+nextVerdant=not nextVerdant/)[0]
await l.loadstring(`
for roll=0,1 do
    local calls=0
    local Random={new=function() return {NextInteger=function(_,lo,hi)
        assert(lo==0 and hi==1)
        calls+=1
        return roll
    end} end}
    ${first}
    for match=1,6 do
        local E={}
        ${advance}
        assert(E.verdant==(match%2==roll))
    end
    assert(calls==1)
end
`,'terrain',true)()
console.log('PASS both terrain starts, six alternating matches each, one roll per server')
let s=fs.readFileSync('live/src/StarterPlayer/StarterPlayerScripts/DuelDraft.luau','utf8')
l.loadstring(s,'draft',true)
console.log('compiled')
let f=s.slice(s.indexOf('local function renderContents'),s.indexOf('local function releaseShell'))
let run=l.loadstring(`
local Wardrobe={icon=function()end}
local drawHero=function()end
local page,slot=1,1
local state={side=1,shop={},presets={{side=0,label="Empty"},{side=1,label="Saved",codes={"a","b","c"}}}}
local filters={1,1,1,1}
local function scrollKey() return page*10+filters[page] end
local offsets={}
local scroll={ZIndex=9,GetChildren=function() return {} end,CanvasPosition={Y=0},AbsoluteWindowSize={Y=437},ClearAllChildren=function() end}
local function stub(...) return {} end
local UDim2,Vector2={fromOffset=stub},{new=stub}
local Enum={Font={}}
local rgb,label=stub,stub
local function place(b,x,y,w,h) assert(w>0 and h>0) return b end
local calls={}
local function box(_,name,_,_,fn) if fn then calls[name]=fn end return {} end
local function send(...) calls.sent={...} end
local category,storefront,C,Rules,Art={},{},{items={}},{tomes={}},{item=function()return true end}
local function countItems()return 1 end
for i=1,3 do
 local code="test"..i
 C.items[code]={name=code,desc="info"}
 category[code]=i
 table.insert(state.shop,{code=code,name=code,vendor=code,cost=i})
end
local hero={name="Hunter",items={"test1","","","","",""},skills={{name="Dash"}}}
local team={gold=5000,bag={"test2"}}
local heroes={hero,hero,hero}
${f}
for _,styled in {true,false} do
 for p=2,4 do
  page=p
  for i=1,(p==2 and 4 or 1) do
   filters[p]=i
   calls={}
   renderContents(team,heroes,hero,styled and 999 or 460,false,true,{},styled)
   if p==2 then
    for k=1,3 do
     local fn=calls[k.." G"]
     assert((fn~=nil)==(i==4 or i==k))
     if fn then fn() assert(calls.sent[1]=="buy" and calls.sent[3]=="test"..k) end
    end
   elseif p==3 then
    for _,n in {"Equip","Stash","Sell"} do calls[n]() assert(calls.sent[1]==string.lower(n)) end
   else
    calls.Save() assert(calls.sent[1]=="savePreset")
    calls.Replace() assert(calls.sent[2]==2)
    calls.Load() assert(calls.sent[1]=="loadPreset")
   end
  end
 end
end
return "PASS four item filters, buy, equip, stash, sell, save, replace and load in both layouts"
`,'test',true)
console.log(await run())
