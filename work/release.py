from pathlib import Path
import subprocess,hashlib,xml.etree.ElementTree as ET
from movement import patch
base=Path('outputs/Hero Tower Defence v03.31.rbxlx').read_bytes()
data=patch(base)
def edit(a,b):
 global data
 a=a.encode()
 assert data.count(a)==1,(a,data.count(a))
 data=data.replace(a,b.encode())
edit('a.speed,a.lastStep,a.phase=0,0,0','a.speed,a.lastStep,a.phase,a.stride=0,0,0,0')
edit('winterColors[p]={p.Color,p.Material}', '''winterColors[p]={p.Color,p.Material}
        if (n=="Snow silk" or n=="Settled snow") and p:IsA("MeshPart") then
            winterColors[p][3]=p.TextureContent
            p.TextureContent=Content.none
            p.Material=if dark then M.Slate else M.Grass
        end''')
edit('p.Color,p.Material=old[1],old[2]','p.Color,p.Material=old[1],old[2]\n                if old[3] then p.TextureContent=old[3] end')
edit('    local function swing(u,v)','    local function swing(u,v,duelPower)')
edit('        local flight\n        if u.range>220 then','        if E.heroDuel and duelPower then amount*=duelPower end\n        local flight\n        if u.range>220 then')
edit('function Motion.cast(a,now)','function Motion.duelStrike(a,now) begin(a,now,false) end\nfunction Motion.cast(a,now)')
edit('if champion then return m,viewport,portraitRig,size,box.Position end','if champion then return m,viewport,portraitRig,size,box.Position,mounted end')
a=data.index(b'    for label,view in previews do')
b=data.index(b'    for _,entry in stands do',a)
retry=data[a:b]
edit('function P.update(s,center)','function P.duelPreviews()\n'+retry.decode()+'end\nfunction P.update(s,center)')
edit('    function E.step()','    E.duelSwing=swing\n    function E.step()')
edit('        Spells.step(E,.1)','        Spells.step(E,.1)\n        if E.heroDuel then E.heroDuel() return end')
edit('local function enter(p)\n    if cluster and cluster.battle then','''local duelEvent=Instance.new("RemoteEvent")
duelEvent.Name="DuelEvent"
local duel=require(script.Parent:WaitForChild("DuelServer")).new(queue,duelEvent)
duelEvent.OnServerEvent:Connect(function(p,a,b,c)
    duel:input(p,a,b,c)
end)
duelEvent.Parent=S
Run.Heartbeat:Connect(function(dt) duel:step(dt) end)
local function enter(p)
    if cluster and cluster.battle then''')
edit('Players.PlayerRemoving:Connect(function(p)\n    local user=queue.users[p]','Players.PlayerRemoving:Connect(function(p)\n    duel:leave(p)\n    local user=queue.users[p]')
edit('bus.OnServerEvent:Connect(function(p,...)\n    local user=queue.users[p]','bus.OnServerEvent:Connect(function(p,...)\n    if duel:contains(p) then return end\n    local user=queue.users[p]')
edit('local HubScene=require(script.Parent:WaitForChild("HubScene"))','''local HubScene=require(script.Parent:WaitForChild("HubScene"))
local TagDuel=require(script.Parent:WaitForChild("DuelClient"))''')
for anchor in ['local function hubKeys(_,phase,key)','Run:BindToRenderStep("FrostboundCamera",Enum.RenderPriority.Camera.Value+1,function(dt)','Users.InputBegan:Connect(function(i,busy)','Users.InputChanged:Connect(function(i,busy)','Users.InputEnded:Connect(function(i,busy)','bus.OnClientEvent:Connect(function(kind,s,blob,flashes)']:
 edit(anchor,anchor+'\n    if TagDuel.active() then return'+(' Enum.ContextActionResult.Pass' if 'hubKeys' in anchor else '')+' end')
edit('    state=s\n    music.sync(s)','    state=s\n    TagDuel.lobby(s.hub~=nil and not s.hub.gallery and not Hud.walkBlocked() and not (s.queue and (s.queue.position or 0)>0))\n    music.sync(s)')
for name,sibling in [('DuelServer','Engine'),('DuelDrops','Engine'),('DuelMap','Catalog'),('DuelClient','HubScene'),('DuelDraft','HubScene')]:
 i=data.index(('<string name="Name">'+sibling+'</string>').encode())
 i=data.rindex(b'<Item class="ModuleScript"',0,i)
 code=Path('work/'+name+'.luau').read_text(encoding='utf-8-sig')
 assert ']]>' not in code
 node=f'<Item class="ModuleScript" referent="HTD332{name}"><Properties><string name="Name">{name}</string><string name="Source"><![CDATA[{code}]]></string></Properties></Item>\n'
 data=data[:i]+node.encode()+data[i:]
import duelhud,duelfx,destruct
data=destruct.patch(duelfx.patch(duelhud.patch(data)))
data=data.replace(b'v03.31',b'v03.33')
dest=Path('work/release')
dest.mkdir(exist_ok=True)
def scripts(b):
 r={}
 def walk(o,parent):
  n=o.findtext('Properties/string[@name="Name"]') or ''
  src=o.findtext('Properties/string[@name="Source"]')
  if src:r[parent+'/'+n]=src
  for c in o.findall('Item'):walk(c,parent+'/'+n)
 walk(ET.fromstring(b),'')
 return r
old=scripts(base)
files=[]
new=scripts(data)
assert len(new)==len(old)+5
for n,v in new.items():
 if old.get(n)!=v:
  print(n)
  p=dest/(n.split('/')[-1]+'.luau')
  p.write_text(v,encoding='utf8')
  files.append(p)
subprocess.run(['../../2026-12-25/thi/work/RC/tools/luau/luau-compile.exe','--null',*files],check=True)
out=Path('outputs/Hero Tower Defence v03.33.rbxlx')
out.write_bytes(data)
print(len(data),hashlib.sha256(data).hexdigest())

