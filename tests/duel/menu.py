from pathlib import Path
import subprocess
src=next(Path('live').rglob('DuelClient.luau')).read_text()
q=Path('tests/duel/exitUI.luau')
q.write_text("""
local function stub()return {} end
local function px(x,y)return {X=x,Y=y} end
local controls,labels,packet={},{}
local wh
local function obj()return {AbsoluteSize=wh,GetPropertyChangedSignal=function()return {Connect=stub}end}end
local function box(parent,name,a,b,fn)
 local o=obj() if fn then o.click=fn controls[string.match(name,"^(.-)  /  ") or name]=o end return o
end
local function label(p,val) local o={Text=val} table.insert(labels,o) return o end
local script={Parent={}}
local function require()return {box=box,label=label,border=function()return stub end}end
local UDim2,Vector2,Instance={fromScale=px},{new=px},{new=obj}
local rgb=stub local UIS={} local leave={}
local Enum={MouseBehavior={Default=0},TextXAlignment={},Font={}}
local padFocus=stub local closeDesk=stub
local function send(...)packet={...}end
local P={GetAttribute=stub} P.GetAttribute=function()return 1 end
local function honorsPanel()return stub end
local lessons={{"Move"}}
local function check()
 local scale=math.min(1.42,wh.X/432,wh.Y/312)
 for name,b in controls do
  local x,y,w,h=b.Position.X,b.Position.Y,b.Size.X,b.Size.Y
  assert(w*scale>=44 and h*scale>=44 and x>=0 and y>=0 and x+w<=420 and y+h<=300,name)
  for other,t in controls do if name~=other then
   assert(x+w<=t.Position.X or y+h<=t.Position.Y or t.Position.X+t.Size.X<=x or t.Position.Y+t.Size.Y<=y,name)
  end end
 end
end
"""+src[src.index('local function duelSheet('):src.index('local function updateGate(')]+src[src.index('local function resultMenu('):src.index('local function searchPanel(host)')]+"""
for _,v in {{440,320},{568,320},{750,369},{844,320},{984,748},{1738,768}} do
 wh=px(v[1],v[2]) controls={} practiceMenu() check()
 for _,n in {"Course","Calm","Duelist","Expert"} do controls[n].click() assert(packet[1]=="join" and packet[2]=="practice" and packet[3]==n) end
 for _,mode in {"practice","course","casual","ranked","set"} do
  controls={} labels={}
  local practice=mode=="practice" or mode=="course"
  local s={winner=2,side=1,time=practice and 90 or 12,practice=practice,drill={blocks=1,finishers=2,misses=3},honors={},lesson=mode=="course" and 1 or nil,series=mode=="set",canVote=true,token=17,score="1 - 2",ranked=mode=="ranked",duelStatus={settlement="committed"}}
  local update=resultMenu(obj(),s,false) update(s) check()
  state=s assert(string.find(labels[2].Text,"Automatic lobby return in "..s.time.."s",1,true))
  assert(UIS.MouseIconEnabled and UIS.MouseBehavior==0 and not leave.Visible)
  controls["Lobby now"].click() assert(packet[1]=="leave")
  if practice then controls[s.lesson and "Retry course" or "Rematch"].click() assert(packet[1]=="again") end
  if mode=="practice" then controls.Redraft.click() assert(packet[1]=="retryPractice") end
  if s.series then controls["Request casual rematch"].click() assert(packet[1]=="setAgain" and packet[2]==17) end
 end
 print("PASS mock difficulty/results actions, countdown and button bounds",v[1],v[2])
end
""")
try:subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
finally:q.unlink()
