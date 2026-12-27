"""Add match-local destruction to the assembled duel modules."""
import re

def sub(s,a,b):
    if s.count(a)!=1: raise ValueError((a,s.count(a)))
    return s.replace(a,b)

def arena(s):
    for sig in ('floor(x,z,y','move(pos,desired','clear(a,b'):
        s=sub(s,'function Map.'+sig+')','function Map.'+sig+',broken)')
    s=re.sub(r'(?m)^( +)for _,c in cover do',r'\1for index,c in cover do\n\1    if broken and broken[index] then continue end',s)
    s=sub(s,'function Map.clear(a,b,broken)','''function Map.newCover()
    return table.create(#cover,false)
end
function Map.ground(at,broken)
    return V(at.X,Map.floor(at.X,at.Z,at.Y,broken),at.Z)
end
function Map.trace(a,b,broken)
    local first,nearest=nil,math.huge''')
    s=sub(s,'if lo<=hi then return false end','if lo<=hi and lo<nearest then first,nearest=index,lo end')
    return sub(s,'    return true\nend\n\n-- Sweep','''    if first then return first,a+d*nearest end
    return nil
end
function Map.clear(a,b,broken)
    return Map.trace(a,b,broken)==nil
end

-- Sweep''')

attack='''        if human and (not seen or dist>u.range+24 or dist<(C.units[u.code].minRange or 0))
            and not u.noAttack and E.time>=u.nextHit and typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05 then
            local start=u.pos+eye
            local index,point=Map.trace(start,start+aim.Unit*((u.range+24)/scale),E.broken)
            if index then
                u.facing=aim.Unit
                u.nextHit=E.time+u.cooldown
                u.strike=(u.strike or 0)+1
                local hits=(E.coverHits[index] or 0)+(if power>=.99999 then 3 else 1)
                E.coverHits[index]=hits
                E.broken[index]=hits>=3
                E.coverImpact(index,start,point,u.t,u.range<=220)
                return
            end
        end
'''

setup='''    E.broken,E.coverHits=Map.newCover(),{}
    E.coverImpact=function(index,start,point,side,melee)
        if E.broken[index] then
            for _,entries in {m.loot,m.drops or {}} do
                for _,entry in entries do entry.pos=Map.ground(entry.pos,E.broken) end
            end
        end
        if #m.fx<24 then
            table.insert(m.fx,{kind=if melee then "melee" else "bolt",side=side,
                pos=start,target=point,cover=index,hits=E.coverHits[index]})
        end
    end
'''

def server(s):
    for call in ['clear(u.pos+eye,v.pos+eye)','floor(u.pos.X,u.pos.Z,u.pos.Y)','floor(pos.X,pos.Z,pos.Y)','move(pos,V(desired.X,y,desired.Z))','floor(nextPos.X,nextPos.Z,math.max(pos.Y,y))']:
        s=sub(s,'Map.'+call,'Map.'+call[:-1]+',E.broken)')
    s=sub(s,'    m.E=E\n',setup+'    m.E=E\n')
    s=sub(s,'        if seen and not u.noAttack',attack+'        if seen and not u.noAttack')
    s=sub(s,'state.loot=m.loot or {}','state.broken=m.E and m.E.broken\n        state.loot=m.loot or {}')
    return sub(s,'id=m.nextLoot,pos=u.pos','id=m.nextLoot,pos=Map.ground(u.pos,m.E.broken)')

def drops(s):
    s=sub(s,'for i,at in Map.pickups do','for i,site in Map.pickups do\n            local at=Map.ground(site,m.E.broken)')
    s=sub(s,'pos=Map.pickups[i]','pos=Map.ground(Map.pickups[i],m.E.broken)')
    return sub(s,'d.pos+Vector3.yAxis)','d.pos+Vector3.yAxis,m.E.broken)')

visual='''local ramparts={}
local function syncCover(broken)
    for index,model in ramparts do
        if not broken or not broken[index] then continue end
        local cf,size=model:GetBoundingBox()
        local tween=game:GetService("TweenService")
        for i=1,12 do
            local dir=V(math.cos(i*2.4),0,math.sin(i*2.4))
            local at=cf.Position+dir*size*.35+V(0,(i%4-1.5)*size.Y*.2,0)
            local shard=gem(scene,V(1.9,1.4,1.6),if i%3==0 then ice else rgb(117,122,154),F(at),Enum.PartType.Block)
            shard.Material=Enum.Material.Slate
            local finish=V(at.X,Map.offset.Y+.45,at.Z)+dir*4
            tween:Create(shard,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
                {CFrame=F(finish)*R(i,2*i,1),Transparency=1}):Play()
            game.Debris:AddItem(shard,.52)
        end
        model:Destroy()
        ramparts[index]=nil
        -- Rebuild pickups at their new server heights before drawing this frame.
        for _,group in drops do group:Destroy() end
        for _,group in lootModels do group:Destroy() end
        drops,lootModels={},{}
    end
end
'''
def client(s):
    for call in ('Map.clear(origin,opponent)','Map.clear(eye,eye+arm*zoom)'):
        s=sub(s,call,call[:-1]+',s.broken)')
    s=sub(s,'local lootModels={}','')
    s=sub(s,'local function effect(e)','local lootModels={}\n'+visual+'local function effect(e)\n    if e.cover then\n        DuelArt.duelFlash(scene,e.kind,Map.offset+e.pos,Map.offset+e.target,e.side==1 and gold or ice,.12)\n        local wall=ramparts[e.cover]\n        local face=wall and wall:FindFirstChild("Cover")\n        if face then face.Color=if e.hits==1 then rgb(113,104,132) else rgb(83,66,93) end\n        return\n    end')
    s,n=re.subn(r'    Map\.build\(scene[^\n]*','''    local court=Map.build(scene,script.Parent)
    for _,model in court:GetChildren() do
        local index=model:GetAttribute("DuelCover")
        if index then ramparts[index]=model end
    end''',s)
    assert n==1
    s=sub(s,'        scene:Destroy() scene=nil','        table.clear(ramparts)\n        scene:Destroy() scene=nil')
    return sub(s,'items(active) inventory() updateDrops()','syncCover(s.broken)\n    items(active) inventory() updateDrops()')

def patch(data):
    for name,edit in (('DuelMap',arena),('DuelServer',server),('DuelDrops',drops),('DuelClient',client)):
        m=re.search(rb'<string name="Name">'+name.encode()+rb'</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',data,re.S)
        if not m: raise ValueError(name)
        data=data[:m.start(1)]+edit(m[1].decode().replace('\r\n','\n')).encode()+data[m.end(1):]
    return data
