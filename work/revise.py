from pathlib import Path
def patch(name, fn):
 p=Path('work/'+name)
 s=p.read_text(encoding='utf8')
 p.write_text(fn(s),encoding='utf8')
def server(s):
 s=s.replace('local shop,vendors', '''-- Individual tuning is copied once per design. Catalog and lane combat remain unchanged.
local duelDesigns={}
for _,list in C.heroes do
    for _,code in list do
        local d=table.clone(C.units[code])
        d.pace=1.22
        d.chargeTime=1.05
        d.powerBonus=if d.range and d.range>220 then .75 else 1.1
        duelDesigns[code]=d
    end
end
local shop,vendors''')
 s=s.replace('u.player=t.p','u.player=t.p\n    u.duelDesign=duelDesigns[code]')
 s=s.replace('    local seen=visible', '''    local power=0
    if action=="release" then
        if not u.chargeStart then return end
        power=math.clamp((E.time-u.chargeStart)/u.duelDesign.chargeTime,0,1)
        u.chargeStart=nil
        action="attack"
    elseif action=="attack" and u.chargeStart then return end
    local seen=visible''')
 s=s.replace('math.rad(7)+math.atan2(2.5','math.rad(if u.range<=220 then 28 else 1.6)+math.atan2(2.35')
 s=s.replace('E.duelSwing(u,v)','E.duelSwing(u,v,1+power*(u.duelDesign and u.duelDesign.powerBonus or 0))')
 s=s.replace('    if u.slowUntil>E.time then speed', '''    if u.duelDesign then
        speed*=u.duelDesign.pace
        if u.chargeStart then
            speed*=.72
            if E.time-u.chargeStart>6 or u.stunUntil>E.time or u.frozenUntil>E.time then u.chargeStart=nil end
        end
    end
    if u.slowUntil>E.time then speed''')
 s=s.replace('old.channelUntil=0','old.channelUntil=0 old.chargeStart=nil').replace('u.alive,u.inDuel,u.vy=true,true,0','u.alive,u.inDuel,u.vy=true,true,0\n    u.chargeStart=nil')
 s=s.replace('skills={},items={},level=u.level','skills={},items={},range=(u.range+24)/scale,melee=u.range<=220,chargeTime=u.duelDesign.chargeTime,charging=u.chargeStart and math.clamp((now-u.chargeStart)/u.duelDesign.chargeTime,0,1),level=u.level')
 s=s.replace('            elseif action=="move" then','''            elseif action=="charge" then
                if u.alive and not u.chargeStart and math.max(u.stunUntil,u.frozenUntil,u.channelUntil)<=E.time then u.chargeStart=E.time end
            elseif action=="cancel" then u.chargeStart=nil
            elseif action=="move" then''')
 s=s.replace('if action=="attack" then a else b','if action=="attack" or action=="release" then a else b')
 return s
patch('DuelServer.luau',server)
def build(s):
 s=s.replace("edit('    function E.step()", """edit('    local function swing(u,v)','    local function swing(u,v,duelPower)')
edit('        local flight\\n        if u.range>220 then','        if E.heroDuel and duelPower then amount*=duelPower end\\n        local flight\\n        if u.range>220 then')
edit('function Motion.cast(a,now)','function Motion.duelStrike(a,now) begin(a,now,false) end\\nfunction Motion.cast(a,now)')
edit('if champion then return m,viewport,portraitRig,size,box.Position end','if champion then return m,viewport,portraitRig,size,box.Position,mounted end')
a=data.index(b'    for label,view in previews do')
b=data.index(b'    for _,entry in stands do',a)
retry=data[a:b]
edit('function P.update(s,center)','function P.duelPreviews()\\n'+retry.decode()+'end\\nfunction P.update(s,center)')
edit('    function E.step()""")
 s=s.replace("data=data.replace(b'v03.31'", """import duelhud,duelfx
data=duelfx.patch(duelhud.patch(data))
data=data.replace(b'v03.31'""").replace('v03.32','v03.33')
 return s
patch('release.py',build)
