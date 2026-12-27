from pathlib import Path
from hashlib import sha256
import xml.etree.ElementTree as ET

base = Path.home() / 'Downloads' / 'Hero Tower Defence v03.30 PRIVATE.rbxlx'
out = Path('outputs/Hero Tower Defence v03.31.rbxlx')
original = base.read_bytes()
assert sha256(original).hexdigest() == 'b94a4164b80e79045878af305393b5ad2b3e7f5eaeccb04bc9ba348e4f5de42a'
begin = original.index(b'<![CDATA[',original.index(b'<string name="Name">HubScene</string>'))+9
end = original.index(b']]></string>',begin)
old = original[begin:end].decode()
src = old
def replace(start,stop,code):
    global src
    i=src.index(start)
    j=src.index(stop,i)
    src=src[:i]+code+src[j:]

replace('local swingSigns=', '-- Local waiting outfit',Path('work/Locomotion.luau').read_text()+'\n')
replace('local function place(a,frame)', 'local function dress', '''local function place(a,frame,dt)
    a.marker.CFrame=frame*CFrame.new(0,-2.5,0)
    if a.body then
        local contact=if dt then groundOffset(a,dt) else 0
        a.body.CFrame=frame*CFrame.new(0,a.offset+contact,0)
    end
end
''')
replace('        elseif v:IsA("Motor6D")', '    h.DisplayDistanceType', '''        elseif v:IsA("Motor6D") or v:IsA("AnimationConstraint") then
            local name=v.Name:gsub(" ","")
            if jointNames[name] and not v:FindFirstAncestorOfClass("Accessory") then joints[name]=v end
        end
    end
''')
replace('    model.Parent=root','    undressWaiting(a)', '''    model.Name="LobbyAvatar_"..a.userId
    model.Parent=root
    locomotion(a,h)
    a.failed=nil
''')
src=src.replace('a.avatar,a.body,a.joints=nil,nil,nil','a.avatar,a.body,a.joints,a.tracks,a.track,a.state=nil,nil,nil,nil,nil,nil')
replace('            model=Players:CreateHumanoidModelFromUserIdAsync', '            if visitors[u.uid]~=a', '''            -- Use the visitor's equipped body, layered clothing, accessories
            -- and rig. If the direct lookup fails, retry from their description.
            local loaded,rig=pcall(Players.CreateHumanoidModelFromUserIdAsync,Players,a.userId)
            if visitors[u.uid]~=a then
                if loaded and rig then rig:Destroy() end
                return
            end
            if loaded and rig then
                model=rig
            else
                local desc=Players:GetHumanoidDescriptionFromUserIdAsync(a.userId)
                if visitors[u.uid]~=a then desc:Destroy() return end
                model=Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R15)
                desc:Destroy()
            end
''')
src=src.replace('a.retry=os.clock()+15','a.retry=os.clock()+(u.mine and 4 or 15)')
replace('        if a.from and a.elapsed<.1 then','        if id==uid then', '''        local frame=a.frame
        if a.from and a.elapsed<.1 then
            a.elapsed=math.min(.1,a.elapsed+dt)
            frame=a.from:Lerp(a.goal,a.elapsed*10)
        end
        local delta=frame.Position-a.frame.Position
        local step=math.sqrt(delta.X^2+delta.Z^2)
        if a.tracks then animate(a,dt,step,frame) end
        if a.waiting then
            a.phase+=step*.63
            local swing=a.height>0 and .48 or step>.0001 and math.sin(a.phase)*.62 or 0
            winterPose(a.waiting,frame,swing)
        end
        place(a,frame,dt)
        a.frame=frame
''')
assert src.count('local function locomotion(')==1 and 'swingSigns' not in src
assert original.count(b'v03.30')==3
new = (original[:begin]+src.encode()+original[end:]).replace(b'v03.30',b'v03.31')
import importlib,subprocess,sys
for module in ['towers','coverage','paving','castle','fx','biomes']:
    if '--partial' in sys.argv and not Path('work',module+'.py').exists():continue
    new=importlib.import_module(module).patch(new)
def splice(old,newtext):
    global new
    assert new.count(old)==1,old
    new=new.replace(old,newtext)
splice(b'local function makeSession(id)',b'''-- Alternate completed match starts. New reserved servers use the queue bell.
local nextVerdant=game:GetService("RunService"):IsStudio() or math.floor(os.time()/30)%2==0
local function makeSession(id)''')
splice(b'E=Engine.new(roster,prep.mode,say,fx)',b'''E=Engine.new(roster,prep.mode,say,fx)
    E.verdant=nextVerdant
    nextVerdant=not nextVerdant''')
splice(b'heroes=cache[t].heroes,phase=E.phase,mode=E.mode,',b'heroes=cache[t].heroes,phase=E.phase,mode=E.mode,verdant=E.verdant,')
splice(b'    World.setDuel(s.duel)',b'''    if s.verdant~=nil then World.setBiome(s.verdant) end
    World.setDuel(s.duel)''')
splice(b'if u.range>220 then E.fx("bolt",u.x,u.y,v.x,v.y,u.t) end',b'''local flight
        if u.range>220 then
            local speed=if siege and d.siegeMissileSpeed then d.siegeMissileSpeed else d.missileSpeed
            -- Reserve a full snapshot interval plus visible flight, even on zero-speed templates.
            local seconds=if (speed or 0)>0 then math.sqrt(dist2(u,v))/speed else .3
            flight=math.max(3,math.ceil(seconds*10))*.1
            E.fx("bolt",u.x,u.y,v.x,v.y,u.t,flight-.14)
        end''')
splice(b'''        local speed=if siege and d.siegeMissileSpeed then d.siegeMissileSpeed else d.missileSpeed
        if (speed or 0)>0 and u.range>220 then
            E.after(math.sqrt(dist2(u,v))/speed,impact)''',b'''        if flight then
            E.after(flight-1e-6,impact)''')
assert new.count(b'local function fx(key,x,y,x2,y2,t)')==2
new=new.replace(b'local function fx(key,x,y,x2,y2,t)',b'local function fx(key,x,y,x2,y2,t,flight)').replace(b'{key,x,y,x2 or x,y2 or y,t or 0}',b'{key,x,y,x2 or x,y2 or y,t or 0,flight}')
splice(b'function P.effect(key,x,y,x2,y2,t)',b'function P.effect(key,x,y,x2,y2,t,flight)')
splice(b'TowerSpellFX.play(parent,towerCode,start,finish,floor)',b'TowerSpellFX.play(parent,towerCode,start,finish,floor,flight)')
splice(b'function FX.play(parent,code,from,resolvedAt,groundY)',b'function FX.play(parent,code,from,resolvedAt,groundY,flight)')
splice(b'travel=if still then .17 else spec.travel',b'travel=flight or (if still then .17 else spec.travel)')
splice(b'trail.Lifetime=if still then .08 else .17',b'trail.Lifetime=if still then .025 else .048')
splice(b'math.min(.34,11/math.max(1,j.length))',b'math.min(.20,4.5/math.max(1,j.length))')
splice(b'WeaponFX.crystal(x,y,t),shooter) then',b'WeaponFX.crystal(x,y,t),shooter,flight) then')
splice(b'function Art.flash(key,a,b,team,source,rig,crystal,shooter)',b'function Art.flash(key,a,b,team,source,rig,crystal,shooter,flight)')
splice(b'travel=n>.4 and .17 or 0,parts=take',b'travel=flight or (n>.4 and .17 or 0),parts=take')
splice(b'local travel=.17\n        Tween:Create(p,TweenInfo.new(travel',b'local travel=flight or .17\n        Tween:Create(p,TweenInfo.new(travel')
splice(b'Debris:AddItem(p,.18)\n        if key=="bolt"',b'Debris:AddItem(p,travel+.01)\n        if key=="bolt"')
splice(b'-- Both Hearts and their eight fixed guards retain the triple-height',b'-- The keeps rise above the curtain walls. The guards use a shorter')
splice(b'local scale=V(width,3,width)',b'local scale=V(width,if heart then 1.65 else 1.22,width)')
splice(b'turret.WorldPivot=pivot+V(0,2*pivot.Y,0)',b'turret.WorldPivot=pivot+V(0,(scale.Y-1)*pivot.Y,0)')
splice(b'if y then m:SetAttribute(name,y*3) end',b'if y then m:SetAttribute(name,y*scale.Y) end')
splice(b'return if heart then 71.5 else top*3',b'return (if heart then 71.5/3 else top)*scale.Y')
anchor=b'local function play(a,stage,at,finish,id,now,key)'
splice(anchor,Path('work/relief.luau').read_bytes()+b'\n'+anchor)
splice(b'    load(j,name,now)\nend\nfunction FX.sync',b'''    load(j,name,now)
    if not j.part then
        if stage=="flight" then
            local owner=root
            task.delay(.17,function()
                if root==owner and not j.part and design(j.actor) then relief(j,key) end
            end)
        else
            relief(j,key)
        end
    end
end
function FX.sync''')
splice(b'HeroFX.launch(key,start,finish,shooter,rig,os.clock())',b'HeroFX.launch(key,start,finish,shooter,rig,os.clock(),flight)')
splice(b'function FX.launch(key,start,finish,a,rig,now)',b'function FX.launch(key,start,finish,a,rig,now,flight)')
splice(b'play(a,"flight",start,finish,a.typed,now,key)',b'play(a,"flight",start,finish,a.typed,now,key,flight)')
splice(anchor,b'local function play(a,stage,at,finish,id,now,key,flight)')
splice(b'local j={actor=a,stage=stage,from=at,to=finish,birth=now,size=size,color=color,life=life}',b'''local j={actor=a,stage=stage,from=at,to=finish,birth=now,size=size,color=color,
        flight=flight or .17,life=life+math.max(0,(flight or .17)-.17)}''')
splice(b'task.delay(.17,function()\n                if root==owner',b'task.delay(j.flight,function()\n                if root==owner')
splice(b'local f=math.clamp(age/.17,0,1)',b'local f=math.clamp(age/j.flight,0,1)')
splice(b'(age-.17)/.16',b'(age-j.flight)/.16')
splice(b'(age-.17)/(j.life-.17)',b'(age-j.flight)/(j.life-j.flight)')
splice(b'-- .17s visual flight',b'-- shared visual flight')
splice(b'    local dice=Random.new(27293)',b'''    -- Both halves retain a ground surface when optional relief meshes are unavailable.
    if not Art.has("Snow silk") then
        for i=-6,5 do for j=-6,5 do
            local tile=part("Meadow soil",CF(i*64+32,-.035,j*64+32),64,.085,64,snow,M.Grass)
            tile.Transparency=if verdant then 0 else 1
        end end
    end
    local dice=Random.new(27293)''')
splice(b'if turf[n] or p.Material==M.Snow then',b'if turf[n] or n=="Meadow soil" or p.Material==M.Snow then')
splice(b'winterColors[p]={p.Color,p.Material}',b'''winterColors[p]={p.Color,p.Material}
        if n=="Meadow soil" then p.Transparency=0 end''')
splice(b'if p.Parent then p.Color,p.Material=old[1],old[2] end',b'''if p.Parent then
                p.Color,p.Material=old[1],old[2]
                if p.Name=="Meadow soil" then p.Transparency=1 end
            end''')
splice(b'        if u.bot and u.hero then bot(u,v) end',b'''        -- Prefer a legal hero already in weapon reach, even partway through
        -- a wave. Preserve explicit orders, current hero locks and duel rules.
        if human and u.hero and not u.manual and not duel and not warm
            and (not trainingBase or advance or u.hold)
            and (not v or not v.hero or dist2(u,v)>reach(u,v)^2) then
            local nearest,best=nil,math.huge
            local minimum=C.units[u.code].minRange^2
            for _,enemy in E.heroes do
                if enemy.t==u.t or not enemy.alive then continue end
                local distance=dist2(u,enemy)
                if distance>=minimum and distance<=reach(u,enemy)^2 and distance<best
                    and valid(u,enemy) then
                    nearest,best=enemy,distance
                end
            end
            if nearest then
                v=nearest
                u.target,u.path,u.blockedSince=v.uid,nil,nil
            end
        end
        if u.bot and u.hero then bot(u,v) end''')
splice(b'kills=u.kills,deaths=u.deaths,bot=u.bot,alive=u.alive}',b'kills=u.kills,matchPoints=40*(u.kills or 0)+(u.unitKills or 0),deaths=u.deaths,bot=u.bot,alive=u.alive}')
splice(b'function Hud.update(state)',Path('work/card.luau').read_bytes()+b'\nfunction Hud.update(state)')
splice(b'topVisible(not modal and not ui.help and not ui.exit) updateCombat()',b'topVisible(not modal and not ui.help and not ui.exit) updateCombat() Hud.matchCard()')
splice(b'local feed=ui.feed\n',b'''local feed=ui.feed
        local standings=ui.matchCard and ui.matchCard.box
        if standings and standings.Visible then
            feed.Position=px(feed.Position.X.Offset,standings.Position.Y.Offset+standings.Size.Y.Offset+4)
        end
''')
splice(b'function Hud.update(state)',Path('work/killcard.luau').read_bytes()+b'\nfunction Hud.update(state)')
splice(b'\tHud.duelNotice()\nend',b'\tHud.duelNotice()\n    Hud.killNotice()\nend')
splice(b'    text(isMine and "YOU WON THE DUEL"',b'    local heading=text(isMine and "YOU WON THE DUEL"')
splice(b'    text(name,34,29,23,white,Enum.Font.GothamBold)',b'    local main=text(name,34,29,23,white,Enum.Font.GothamBold)')
splice(b'    text(name~=heroName and heroName or (team==1',b'    local subtitle=text(name~=heroName and heroName or (team==1')
splice(b'''    if still then
        perform(1.22)
        return function() end
    end
    return function(t)
        perform(t)
        glint(t)''',b'''    local function caption(h,m)
        heading.Text=h>0 and (h==1 and "HERO KILL" or "MULTI KILL") or "LANE KILL"
        main.Text=heroName
        main.TextSize=19
        main.TextTruncate=Enum.TextTruncate.AtEnd
        local heroes=h==1 and "1 hero" or h.." heroes"
        local mobs=m==1 and "1 mob" or m.." mobs"
        subtitle.Text=if h==0 then mobs elseif m==0 then heroes else heroes.." + "..mobs
        local points=40*h+m
        gold.Text="+"..points..(points==1 and " POINT" or " POINTS")
    end
    if still then
        perform(1.22)
        return function() end,caption
    end
    return function(t)
        perform(t)
        glint(t)''')
splice(b'    end\nend\nreturn Crown\n',b'    end,caption\nend\nreturn Crown\n')
def scripts(data):
    root=ET.fromstring(data)
    return {(item.get('referent'),item.findtext('Properties/string[@name="Name"]')):item.findtext('Properties/string[@name="Source"]') for item in root.iter('Item') if item.get('class') in ('ModuleScript','Script','LocalScript')}
before,after=scripts(original),scripts(new)
assert before.keys()==after.keys()
changed=[k[1] for k in before if before[k]!=after[k]]
assert {'HubScene','Hud','HeroAbilityFX','Layout','Alpine','World','WinterArt'}<=set(changed)
runner=Path('../../2026-12-25/thi/work/RC/tools/luau/luau-compile.exe')
checks=Path('work/compiled')
checks.mkdir(exist_ok=True)
files=[]
for k,code in after.items():
    if before[k]!=code:
        path=checks/(k[1]+'.luau')
        path.write_text(code,encoding='utf8')
        files.append(path)
subprocess.run([runner,'--null',*files],check=True)
Path('work/HubScene.luau').write_text(src,encoding='utf8')
if '--partial' not in sys.argv:out.write_bytes(new)
print(out,len(new),sha256(new).hexdigest(),len(after),changed)
