"""Use BattleArt's existing projectile, melee, and impact drawings in the duel."""
import re

ART = """
-- Duel scenes have no lane snapshots. Keep their traces separate from lane jobs.
local duelJobs={}
function Art.duelFlash(parent,key,a,b,team,flight)
    if #duelJobs>=10 or (key~="bolt" and not palette[key]) then return end
    local n=(b-a).Magnitude
    local j={key=key,color=palette[key] or team,team=team,a=a,b=b,length=n,
        start=os.clock(),travel=if n>.4 then flight or .17 else 0,
        floor=b.Y-2.89,parts=take(6,"Duel "..key,true,parent)}
    table.insert(duelJobs,j)
    draw(j,j.start)
end
function Art.duelRender(now)
    for i=#duelJobs,1,-1 do
        local j=duelJobs[i]
        if not now or not draw(j,now) then
            retire(j)
            table.remove(duelJobs,i)
        end
    end
end
"""

def once(s,a,b):
    if s.count(a)!=1:
        raise ValueError((a,s.count(a)))
    return s.replace(a,b)

def edit(name,s):
    if name=='BattleArt':
        s=once(s,'local function take(count,name,cosmetic)','local function take(count,name,cosmetic,parent)')
        s=once(s,'p.Parent=root','p.Parent=parent or root')
        return once(s,'return Art\n' if s.endswith('return Art\n') else 'return Art',ART+'return Art\n')
    if name=='DuelServer':
        s=once(s,'function(kind,x,y,x2,y2,side)','function(kind,x,y,x2,y2,side,flight)')
        s=once(s,'{kind=kind,pos=', '{kind=kind,flight=if typeof(flight)=="number" then math.clamp(flight,.05,2) else nil,pos=')
        s=once(s,'    m.E=E\n','    E.duelEffectCount=function() return #m.fx end\n    m.E=E\n')
        return once(s,'if Spells.cast(E,u,i,target.x,target.y,target) then E.fx("cast",u.x,u.y,target.x,target.y,u.t) end','''local count=E.duelEffectCount()
        if Spells.cast(E,u,i,target.x,target.y,target) and E.duelEffectCount()==count then
            E.fx(if target==u then "guard" else "burst",u.x,u.y,target.x,target.y,u.t)
        end''')
    s=once(s,'local function effect(e)','local DuelArt=require(script.Parent.BattleArt)\nlocal function effect(e)')
    s=once(s,' or e.kind=="blink"','')
    a=s.index('    local c=e.side==1',s.index('local function effect(e)'))
    b=s.index('\nend',a)
    s=s[:a]+'''    DuelArt.duelFlash(scene,e.kind,start,finish,e.side==1 and gold or ice,e.flight)'''+s[b:]
    s=once(s,'        scene:Destroy() scene=nil','        DuelArt.duelRender(nil)\n        scene:Destroy() scene=nil')
    return once(s,'    for i,t in s.teams do renderHero','    DuelArt.duelRender(now)\n    for i,t in s.teams do renderHero')

def patch(data):
    for name in ('DuelClient','DuelServer','BattleArt'):
        m=re.search(rb'<string name="Name">'+name.encode()+rb'</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',data,re.S)
        if not m: raise ValueError(name)
        result=edit(name,m[1].decode().replace('\r\n','\n'))
        data=data[:m.start(1)]+result.encode()+data[m.end(1):]
    return data

