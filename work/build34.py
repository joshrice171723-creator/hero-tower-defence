from pathlib import Path
import re,subprocess,hashlib,zipfile,xml.etree.ElementTree as ET
import teamplay,presets,newgait,greenfire,court
base=Path('Hero Tower Defence v03.33.rbxlx').read_bytes()
assert hashlib.sha256(base).hexdigest()=='9a51edfb9c279654f97d8089edbf66ed0527aa2cb95dd166af1f6d10d6e5ebea'
data=base
for mod in (teamplay,presets,newgait,greenfire,court):
 data=mod.patch(data)
def lua(n):return Path(n+'.lua').read_text(encoding='utf-8-sig')+'\n'
def change(a,b):
 global s
 assert s.count(a)==1,(name,a,s.count(a))
 s=s.replace(a,b)
def before(a,b): change(a,b+a)
def after(a,b):change(a,a+b)
def module(data,name):
 m=re.search(rb'<string name="Name">'+name.encode()+rb'</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',data,re.S)
 assert m,name
 return m
for name in ['Pilot','DuelMap','HubLayout','HubScene','SocialHub','Field','DuelClient','DuelServer','PlazaArt','Hud','Engine','Crown','DuelDraft','HeroAccess','HeroTiers']:
 m=module(data,name)
 s=m[1].decode().replace('\r\n','\n')
 if name=='DuelMap':
  before('        if w>=12 and d>=10 then pave',lua('stone'))
 if name=='HubLayout':before('return Plaza\n',lua('gates'))
 if name=='HubScene':
  before('local function build()',lua('gateart').replace('M.Leather','M.Wood'))
  after('updateBoard=PlazaArt.hall(root,hits)','\n    battleGates(root,hits)')
 if name=='SocialHub':
  change('local status={transfer=', 'local status={gate=Plaza.gateAt(a.seat.x,a.seat.y),transfer=')
  before('    function hub.leave(p)','''    function hub.gate(p)
        local a=members[p]
        if a and not a.ticket and not a.trial then return Plaza.gateAt(a.seat.x,a.seat.y) end
    end
''')
 if name=='Field':change('and not (s.queue and (s.queue.position or 0)>0))','and not (s.queue and (s.queue.position or 0)>0),s,transmit)')
 if name=='PlazaArt':
  change('clock.Text=hub.left and string.format("00:%02d",hub.left) or "Waiting"','clock.Text="DEFENCE"')
  change('local word=title(time,0,.54,"PLAY"','local word=title(time,0,.54,"TOWER"')
 if name=='Hud':
  change('local clock=hub.left and string.format("%d:%02d",floor(hub.left/60),hub.left%60) or "Fields busy"','local clock="Tower Defence"')
  change('"Next match   "..clock','"Step onto a portal"')
  change('"Play to pick a hero  ·  "..clock','"Step onto a portal to choose a battle"')
 if name=='Engine':
  after('        b.hp-=n\n','        if E.duelContact and a and a.t~=b.t and b.hero then E.duelContact(a,b,n,critical) end\n')
  before('        local duelDeadline=E.duelEnd','        local shotStart,shotEnd=E.heroDuel and u.pos,E.heroDuel and v.pos\n')
  before('            local keepStealth=u.player' ,'            if E.duelPath and flight and not E.duelPath(shotStart,shotEnd,v) then return end\n')
 if name=='DuelServer':
  before('local function finish(m,winner)',lua('rank'))
  after('local function finish(m,winner)','\n    Rank.finish(m,winner)')
  before('        if editors[p] or action=="presets"', '''
        if action=="join" then

            if b==true and not Rank.ready(p) then return end
        end
''')
  before('            elseif action=="charge" then',lua('actions'))
  after('    local desired=V(u.x/scale,pos.Y,(u.y-origin)/scale)+dir*(speed*.1/scale)','''
    if (u.dashSteps or 0)>0 then
        if speed>0 then desired=pos+u.dash end
        u.dashSteps-=1
    end''')
  after('    local nextPos=Map.move(pos,V(desired.X,y,desired.Z),E.broken)','''
    if u.dash then
        E.dashFX(u,pos,nextPos)
        if u.dashSteps==0 then u.dash=nil end
    end''')
  after('    old.channelUntil=0 old.chargeStart=nil',' old.dash=nil old.dashSteps=0')
  before('    E.heroDuel=function() tick(m) end','''    m.assists={}
    E.duelPath=function(start,finish,v)
        if not start or not finish or not v.pos then return true end
        return (finish-v.pos).Magnitude<=3 and Map.clear(start+eye,finish+eye,E.broken)
    end
    E.dashFX=function(u,p,q) table.insert(m.fx,{kind="dash",side=u.t,pos=p,target=q}) end
    E.duelContact=function(a,b,n,critical)
        local t=a.duelSlot and m.teams[a.duelSlot]
        if not t or not b.pos then return end
        t.combo=if t.lastHit and E.time-t.lastHit<1.45 then t.combo+1 else 1
        t.lastHit=E.time
        t.totalDamage=(t.totalDamage or 0)+n
        if b.hp<=0 then t.knockouts=(t.knockouts or 0)+1 end
        if #m.fx<40 then table.insert(m.fx,{kind="contact",source=a.duelSlot,target=b.pos,name=b.name,amount=n,critical=critical==true,chain=t.combo,ko=b.hp<=0}) end
    end
''')
  after('    local function tick(m)\n' if '    local function tick(m)\n' in s else 'local function tick(m)\n','''    for i=#m.assists,1,-1 do
        local a=m.assists[i]
        if m.E.time>=a.time then
            table.remove(m.assists,i)
            if a.target.alive and (a.target.pos-a.to).Magnitude<4 and Map.clear(a.from+eye,a.target.pos+eye,m.E.broken) then
                m.E.hit(a.by,a.target,a.power,"attack")
            end
        end
    end
''')
  after('state.roster[i]=t.name','\n            state.scores=state.scores or {} state.scores[i]={side=t.side,k=t.knockouts or 0,points=100*(t.knockouts or 0)+math.floor((t.totalDamage or 0)/100)}')
  after('packet.side,packet.slot=t.side,i','\n            packet.dash=math.max(0,(t.dashAt or 0)-(m.E and m.E.time or 0)) packet.assist=math.max(0,(t.assistAt or 0)-(m.E and m.E.time or 0))')
  after('side=t.side,name=h.name,playerName=t.name',' ,charging=h.charging')
 if name=='DuelClient':
  after('    m.Parent=scene view:Destroy()\n    if old then old.model:Destroy() end\n',lua('scale'))
  before('    local target=s.teams[3-s.side]',lua('plates'))
  change('if slot~=state.slot then','if false and slot~=state.slot then')
  before('local function clear()',lua('gateui'))
  after('local function clear()','\n    updateGate(false)')
  change('lobby=function(show) join.Visible=show and not phase end','lobby=function(show,s,transmit) updateGate(show and not phase,s,transmit) end')
  after('local function effect(e)\n',lua('impact'))
  before('local function battle()', 'local firstPerson=false\n')
  after('    Map.build(scene,script.Parent)' if '    Map.build(scene,script.Parent)' in s else '    local court=Map.build(scene,script.Parent)','''
    buttons.combo=text(screen,"",0,0,232,35,gold)
    buttons.combo.Position=UDim2.new(.5,-116,.28,0) buttons.combo.Visible=false
    buttons.hints=text(screen,"",0,0,460,24,ice)
    buttons.hints.Position=UDim2.new(.5,-230,1,-171)
    buttons.board=text(screen,"",0,0,190,80,ice)
    buttons.board.Position=UDim2.new(1,-200,0,98)
    buttons.board.BackgroundTransparency=.5 buttons.board.TextSize=13''')
  before('    buttons.updateHero(active)','''    local rows={"HERO DUEL    •    KOs    PTS"}
    for i,score in s.scores or {} do table.insert(rows,string.format("%s %s    %d    %d",score.side==s.side and "+" or "–",s.roster[i]:sub(1,12),score.k,score.points)) end
    buttons.board.Size=px(190,20*#rows+8)
    buttons.board.Text=table.concat(rows,"\\n")
    buttons.hints.Text=string.format("C  Step %s     Z / X  Assist %s     V  View     RMB  Charge",s.dash>0 and math.ceil(s.dash).."s" or "",s.assist>0 and math.ceil(s.assist).."s" or "")
    if os.clock()>(buttons.comboUntil or 0) then buttons.combo.Visible=false end
''')
  before('    elseif k==keys.B then toggle()', '''    elseif k==keys.V then firstPerson=not firstPerson
    elseif k==keys.C then send("dash",aim)
    elseif k==keys.Z or k==keys.X then send("assist",k==keys.Z and 1 or 2,aim)
''')
  change('local arm=look:VectorToWorldSpace(V(2.35,1.45,10.5))','''local arm=if firstPerson then look.LookVector*.12 else look:VectorToWorldSpace(V(2.35,1.45,10.5))
    if mine.firstPerson~=firstPerson then
        mine.firstPerson=firstPerson
        for _,p in mine.model:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier=firstPerson and 1 or 0 end end
    end''')
  change('V(2.35,1.45,10.5)','V(3.35,1.85,12.6)')
  change('    local eye=mine.pos+V(0,3.6,0)','    local eye=mine.pos+V(0,if firstPerson then 4.7 else 3.6,0)')
  change('    if mine.firstPerson~=firstPerson then','    local conceal=firstPerson or not Map.clear(eye,eye+arm*.55,s.broken)\n    if mine.firstPerson~=conceal then')
  change('mine.firstPerson=firstPerson','mine.firstPerson=conceal')
  change('p.LocalTransparencyModifier=firstPerson and 1 or 0','p.LocalTransparencyModifier=conceal and 1 or 0')
  change('.."   •   Lobby in "..s.time.."s"','.."   •   Level "..(P:GetAttribute("DuelLevel") or 1).."   •   Lobby in "..s.time.."s"')
 if name=='DuelDraft':s='local wingedSheet=require(script.Parent.Crown).wingedSheet\n'+s
 if name=='Crown':before('return Crown\n',lua('winged').replace('__ARCHER_TEXTURE__',__import__('base64').b64encode(Path('desk.zst').read_bytes()).decode()))
 exec(Path('extras.py').read_text())
 data=data[:m.start(1)]+s.encode()+data[m.end(1):]
data=data.replace(b'v03.33',b'v03.37')
out=Path('Hero Tower Defence v03.37.rbxlx')
def scripts(blob):
 return {p.findtext('string[@name="Name"]'):p.findtext('string[@name="Source"]') for p in ET.fromstring(blob).iter('Properties') if p.find('string[@name="Source"]') is not None}
old=scripts(base)
new=scripts(data)
assert old.keys()==new.keys()
changed=[k for k in new if old[k]!=new[k]]
print(changed)
for k in changed:Path(k+'.luau').write_text(new[k])
subprocess.run(['./luau-compile','--null',*[k+'.luau' for k in changed]],check=True)
out.write_bytes(data)
with zipfile.ZipFile('update.zip','w',compression=zipfile.ZIP_DEFLATED) as z:
 for k in changed:z.writestr(k,module(data,k)[1])
 z.writestr('sha',hashlib.sha256(data).hexdigest())
print(hashlib.sha256(data).hexdigest())
