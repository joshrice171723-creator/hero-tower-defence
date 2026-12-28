from pathlib import Path
import subprocess
client=next(Path('live').rglob('DuelClient.luau')).read_text()
draft=next(Path('live').rglob('DuelDraft.luau')).read_text()
p=Path('tests/duel/searchUI.luau')
stub=Path('tests/duel/menu.py').read_text().split('q.write_text("""')[1].split('local function check()')[0]
p.write_text(stub+'''
local buttons,phase,screen={},nil,nil
local root,canvas,state
local C={units={HC10={primary="agi"}}}
local initial=true
local service={GetCoreGuiEnabled=function()return initial end,SetCoreGuiEnabled=function(_,_,enabled) initial=enabled end}
local game={GetService=function()return service end}
Enum.CoreGuiType={Backpack=1}
script.Destroying={Connect=stub}
local function place(o,x,y,w,h) o.Position=px(x,y) o.Size=px(w,h) return o end
local function focusSlot(i) end
local function wingedBorder() end
local function clear() buttons={} end
local gui,base,join={},{},{}
local G={FindFirstChild=function()return base end}
UDim2.new=stub UDim2.fromOffset=px
'''+draft[draft.index('    local function inspectSlot'):draft.index('    local function renderContents')]+client[client.index('local function searchPanel'):client.index('    if phase=="ready" then',client.index('local function refresh(s,notice)'))]+'''
end
duelBackpack(true) assert(not initial) duelBackpack(true)
duelBackpack(false) assert(initial)
initial=false duelBackpack(true) duelBackpack(false) assert(not initial)
print("PASS CoreGui Backpack saved across phases, restored only if enabled")
local active='''+client.split('    active=')[-1].split(',\n')[0]+'''
for _,v in {{320,300},{440,320},{568,320},{750,369},{844,320},{984,748},{1738,768}} do
 wh=px(v[1],v[2])
 refresh({phase="queue",series=true,searchElapsed=68})
 assert(not active() and base.Enabled and not leave.Visible)
 assert(string.find(buttons.search.Text,"1:08"))
 local b=controls.CancelSearch
 assert(b.Size.Y>=44 and b.Position.X+b.Size.X<=wh.X and b.Position.X>=buttons.search.Position.X+buttons.search.Size.X)
 refresh({phase="queue",series=true,searchElapsed=69})
 assert(controls.CancelSearch==b)
 b.click() assert(packet[1]=="cancelSearch")
 refresh(false) assert(not active() and base.Enabled)
 root=obj() canvas=obj() canvas.Name=wh.X<1100 and "Pocket" or "Royal"
 local stats={low=20,high=25,rate=1,dps=22.5,chance=0,drain=0}
 state={side=1,teams={{heroes={{name="Frost",code="HC10",level=10,baseStats=stats,loadoutStats=stats}}}}}
 labels={} inspectSlot(1)
 assert(#labels==51 and controls.CloseProfile.Size.Y>=44)
 print("PASS queue refresh, elapsed, cancel, active, lobby HUD, profile 15 rows",wh.X,wh.Y)
end
''')
subprocess.run(['node','tests/duel/run.mjs',str(p)],check=True)
p.unlink()
