from pathlib import Path
import subprocess
src=next(Path('live').rglob('DuelClient.luau')).read_text()
f=src[src.index('local function duelConsole'):src.index('local viewChoice')]
h=src[src.index('local label=active.name'):src.index('    local rows={"SQUADS')]
lua="""
local function stub(...) return {} end
local function signal() return {Connect=stub} end
local seen={}
local function ui(p,name,x,y,w,h)
 if p and p.w then assert(x>=0 and y>=0 and x+w<=p.w+1 and y+h<=p.h+1,tostring(name)) end
 local o={w=w,h=h,Caption={FindFirstChildOfClass=function()end},UIStroke={},UICorner={},InputBegan=signal(),MouseButton2Click=signal(),Activated=signal(),FindFirstChildOfClass=stub}
 table.insert(seen,o) return o
end
local function round(t)return t end
local U={button=ui,rect=ui,textAt=ui,round=round,shade=stub,stroke=stub,meter=stub,mark=stub,team=function()return {}end,draw=stub,item=stub}
local function require()return U end
local function rgb()return {} end
local script={Parent={}}
local UIS={}
local S={}
local Enum={PreferredInput={Touch=1},Font={},TextXAlignment={}}
local fitLine=stub local UDim={new=stub}
local UDim2={new=stub}
local function px()return 0 end
local buttons={clock={},heroLine={},enemyLine={},heroLineBar={},enemyLineBar={},status={Position=0}}
"""+f+"""
for _,key in {"enemyLine","heroLine"} do
 buttons[key].GetAttribute=stub buttons[key].SetAttribute=stub buttons[key.."Portrait"]={ClearAllChildren=stub}
end
local active={code="A",hp=962,maxHp=1450,name="Argent Knight",mp=400,maxMp=420,skills={{code="A",cd=0}},itemCodes={},itemCooldowns={0,0,0,0,0,0}}
local rival={code="B",name="Horn Warchief",hp=1380,maxHp=2575}
local team={heroes={active,active,active},active=1}
local enemy={heroes={{hp=0},rival,rival},active=2}
local s={elapsed=20,remaining={3,2},side=1}
for _,mode in {0,1} do
 UIS.PreferredInput=mode
 local update=duelConsole({w=450,h=96},1)
 active.skills[1].cd=7.9
 update(active)
 local countdown
 for _,o in seen do if o.Name=="SlotState" and o.Text=="7.9" then countdown=o end end
 assert(countdown and countdown.Visible and countdown.ZIndex==16)
 active.skills[1].cd=0 active.skills[1].mode="ON" update(active)
 assert(countdown.Text=="ON")
 active.skills[1].mode=nil update(active)
 assert(not countdown.Visible)
end
"""+h+"""
assert(string.find(buttons.enemyLine.Text,"1380 / 2575"))
assert(string.find(buttons.enemyLine.Text,"Rival 2/3") and string.find(buttons.heroLine.Text,"You 3/3"))
print("PASS mocked HUD normal/touch tray children and target",buttons.enemyLine.Text)
"""
p=Path('tests/duel/hud.luau');p.write_text(lua)
subprocess.run(['node','tests/duel/run.mjs',str(p)],check=True)
p.unlink()
