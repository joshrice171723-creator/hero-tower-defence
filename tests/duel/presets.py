"""Run from repo root with luau-web. No Roblox service calls."""
from pathlib import Path
exec(Path("tests/duel/parity.py").read_text().split('\nrun("""')[0])
fixture=fixture.replace("local Server=(function()", """
local clock=0
local os={clock=function() clock+=10 return clock end,time=os.time}
local Instance={new=function()return {}end}
local db={reads=0,writes=0}
function db:GetAsync(id,options)
 assert(id=="1" and options.UseCache==false)
 self.reads+=1
 if self.offline then error("offline") end
 return self.row
end
function db:UpdateAsync(id,callback)
 assert(id=="1")
 self.writes+=1
 if self.offline then error("offline") end
 local row=callback(self.row)
 if row then self.row=row end
 if self.lost then self.lost=false error("lost reply") end
 return row
end
task.wait=noop
task.defer=function(fn,...) fn(...) end
local universe,mockPlaceId,creator=0,0,0
local opened={}
local function boot(simulation)
""").replace("local sessionRows={}", """
local Studio=simulation
local sessionRows={}
local game=setmetatable({GameId=universe,PlaceId=mockPlaceId,CreatorId=creator,GetService=function(_,key)
 if key=="DataStoreService" then
  table.insert(opened,"requested")
  return {GetDataStore=function(_,name)opened[#opened]=name return db end}
 end
 return game:GetService(key)
end},{__index=game})
""").replace("end)()\nlocal hub=", "end\nlocal Server=boot(false)\nlocal hub=")
run("""
local function open(fresh)
 if fresh~=nil then
  server=boot(fresh).new({hub=hub,users=users},{FireClient=function(_,who,data) if who==p then packet=data end end})
 end
 users[p].inLobby=true
 input("presets")
end
local function pickThree()
 for i=1,3 do input("pick",C.heroes[1][i]) end
end
open(false)
pickThree()
input("buy",1,"tdx2")
input("buy",2,"bspd")
input("stash",2,1)
input("buy",3,"I002")
local gold=packet.teams[1].gold
assert(gold<5000 and #packet.teams[1].bag==1)
input("savePreset",2) assert(db.writes==0)
db.lost=true
input("savePreset",1)
assert(packet.message=="Saved preset 1." and db.writes==2)
local saved=db.row.slots["1"]
assert(saved.heroes[1].books[1]=="tdx2" and saved.bag[1]=="bspd" and saved.heroes[3].gear[1]=="I002")
open(false)
input("loadPreset",1)
local t=packet.teams[1]
assert(packet.message=="Loaded preset 1" and #t.heroes==3 and t.gold==gold and t.heroes[3].itemCodes[1]=="I002" and #t.bag==1)
print("PASS actual editor, restart, tome + gear + stash, lost acknowledgement",gold)
db.row={slots={["1"]=saved,["2"]=saved},count=2,receipts={paid=true},other="keep"}
input("buy",1,"tdx2")
input("savePreset",1)
assert(db.row.count==2 and db.row.slots["2"]==saved and db.row.receipts.paid and db.row.other=="keep")
db.row={slots={["1"]=saved},count=1}
input("savePreset",1)
assert(string.find(packet.message,"another server") and db.row.slots["1"]==saved)
db.offline=true
input("savePreset",1)
assert(string.find(packet.message,"not confirmed"))
open(false)
assert(#packet.presets==0 and string.find(packet.message,"Could not load"))
db.offline=false
db.row={version=90,slots={},count=1}
open(false)
assert(#packet.presets==0)
db.row={slots={["1"]={heroes="bad"},["2"]=saved},count=2}
open(false)
input("loadPreset",2)
assert(packet.message=="Loaded preset 2")
input("savePreset",1)
assert(db.row.slots["1"].heroes=="bad")
print("PASS receipt merge, slot conflict, outage, unknown version, malformed sibling")
local reads,writes=db.reads,db.writes
local deferred
task.defer=function(fn) deferred=fn end
input("savePreset",2)
assert(packet.message=="Saving…" and db.writes==writes)
server:leave(p)
deferred()
assert(db.writes==writes+1)
task.defer=function(fn,...) fn(...) end
reads,writes=db.reads,db.writes
print("PASS pending write survives player departure")
for _,name in opened do assert(name=="HTD_DuelPresets_v1") end
local before=#opened
open(true)
pickThree()
input("savePreset",1)
assert(string.find(packet.message,"Play stops"))
server:leave(p)
open()
input("loadPreset",1)
assert(packet.message=="Loaded preset 1")
open(true)
assert(packet.presets[1].side==0 and db.reads==reads and db.writes==writes)
print("PASS Studio same-server rejoin, restart resets, no DataStore access")
for _,ids in {{0,0,0},{42,139143472131925,0},{10796113915,42,0},{42,139143472131925,12278421654},{10796113915,42,12278421654},{10796113915,139143472131925,42}} do
 universe,mockPlaceId,creator=table.unpack(ids)
 open(true)
 pickThree()
 input("savePreset",1)
 assert(string.find(packet.message,"Play stops") and #opened==before)
end
universe,mockPlaceId,creator=10796113915,139143472131925,0
open(false)
pickThree()
input("savePreset",1)
assert(#opened==before and string.find(packet.message,"Play stops"))
db.row=nil
open(true)
pickThree()
input("savePreset",1)
assert(packet.message=="Saved preset 1." and db.writes==writes+1)
open(true)
input("loadPreset",1)
assert(packet.message=="Loaded preset 1")
creator=12278421654
open(true)
assert(packet.presets[1].side==1)
open(false)
assert(packet.presets[1].side==1)
print("PASS Studio zero creator only at exact DEV IDs, live zero denied, verified owner accepted")
db.offline=true
open(true)
assert(#packet.presets==0 and string.find(packet.message,"Could not load"))
for i=before+1,#opened do assert(opened[i]=="HTD_DEV_DuelPresets_v1") end
print("PASS all three ID mismatches, isolated DEV restart, private server, storage disabled and production routing")
""")
