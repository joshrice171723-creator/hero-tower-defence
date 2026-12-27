import re

def splice(s,start,end,new):
    i=s.index(start)
    return s[:i]+new+s[s.index(end,i):]

def server(s):
    s=s.replace('p=p,side=side','p=p,userId=p and p.UserId,side=side')
    s=splice(s,'local function draft','    local E=Engine.new','local function initDraft(m)\n')
    s=splice(s,'    if not opponent then','local function place','''end
local function fill(m,t)
    for _,code in Tiers.groups[t.side].Free do
        if #t.heroes==3 then break end
        local found=false
        for _,u in t.heroes do if u.code==code then found=true end end
        if not found then pick(m,t,code) end
    end
    t.ready=true
end
local function draft(m)
    m.phase,m.time="draft",60
    initDraft(m)
    for i=1,m.size*2 do
        local t=m.teams[i]
        if not t then
            t=team(nil,2-i%2)
            t.slot=i
            t.name="Bot "..i
            m.teams[i]=t
            fill(m,t)
            for j in t.heroes do
                for _,item in {"rhth","I002","I001"} do purchase(m,t,j,item) end
            end
        end
    end
end
local function spawnAt(m,t)
    return Map.spawn(t.side)+V(0,0,(math.ceil(t.slot/2)-(m.size+1)/2)*8)
end

''')
    s=s.replace('local function act(','''local function targetFor(E,u,aim)
    local best,score
    local aimed=typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05
    for _,v in E.contestants do
        if v.t==u.t or not v.alive then continue end
        local d=v.pos-u.pos
        local n=d.Magnitude
        local cost=n
        if not visible(E,u,v) then cost+=10000
        elseif aimed and n>.01 then
            local dot=aim.Unit:Dot(d.Unit)
            local angle=math.rad(if u.range<=220 then 28 else 1.6)+math.atan2(2.35,math.max(1,n))
            if dot<math.cos(angle) then cost+=5000 else cost+=(1-dot)*500 end
        end
        if not score or cost<score then best,score=v,cost end
    end
    return best or E.contestants[3-u.t]
end

local function act(''')
    s=s.replace('local u,v=E.contestants[side],E.contestants[3-side]','local u=E.contestants[t.slot]\n        local v=targetFor(E,u)',1)
    s=s.replace('local u,v=E.contestants[side],E.contestants[3-side]','''local u=E.contestants[t.slot]
            if t.out or not u.alive then return end
            local v=targetFor(E,u,if action=="attack" or action=="release" then a else b)''')
    s=s.replace('if not t.p then\n            local diff','if not t.p and v.alive then\n            local diff')
    s=s.replace('local v=E.contestants[3-pet.t]', '''if not pet.pos then
            for _,owner in E.contestants do
                if owner.uid==pet.summoner then pet.pos=owner.pos pet.vy=0 break end
            end
            if not pet.pos then continue end
        end
        local v=targetFor(E,pet)''').replace('        if not pet.pos then pet.pos=E.contestants[pet.t].pos pet.vy=0 end','')
    s=s.replace('    -- Spell companions','''    for i,u in E.contestants do
        if not u.alive then continue end
        for j=i+1,#E.contestants do
            local v=E.contestants[j]
            if not v.alive or math.abs(u.pos.Y-v.pos.Y)>4 then continue end
            local diff=u.pos-v.pos
            local flat=V(diff.X,0,diff.Z)
            if flat.Magnitude>=3 then continue end
            local push=(if flat.Magnitude>.001 then flat.Unit else V(1,0,0))*((3-flat.Magnitude)*.5)
            place(u,Map.move(u.pos,u.pos+push,E.broken))
            place(v,Map.move(v.pos,v.pos-push,E.broken))
        end
    end
    -- Spell companions''')
    s=s.replace('E.contestants[t.side]','E.contestants[t.slot]').replace('"fight",300','"fight",0').replace('{},true,1e6','{},true,math.huge').replace('Map.spawn(side)','spawnAt(m,t)')
    s=s.replace('        activate(m,t,1,spawnAt(m,t))','''        activate(m,t,1,spawnAt(m,t))
        if t.left then
            t.out=true
            for _,h in t.heroes do h.alive,h.inDuel,h.hp=false,false,0 end
        end''')
    s=splice(s,'    local lost,score','local function view','''    local remaining={0,0}
    for _,t in m.teams do
        if t.out then continue end
        local active=t.heroes[t.active]
        if not active.alive and not active.revivePos then
            dropGear(m,active)
            active.hp=0
            local nextIndex
            for i,u in t.heroes do if u.hp>0 then nextIndex=i break end end
            if nextIndex then
                activate(m,t,nextIndex,spawnAt(m,t))
                t.swapAt=m.E.time+.6
            else
                t.out=true
                active.inDuel=false
                for _,pet in m.E.units do if pet.summoner==active.uid then m.E.remove(pet) end end
            end
        end
        if not t.out then remaining[t.side]+=1 end
    end
    if remaining[1]==0 or remaining[2]==0 then
        finish(m,if remaining[1]==remaining[2] then 0 elseif remaining[1]>0 then 1 else 2)
    end
end

''')
    s=s.replace('    local waiting\n','    local waiting={}\n')
    s=s.replace('        for i,t in m.teams do state.teams[i]=view(t,m.E and m.E.time or 0) end','''        state.size,state.ranked,state.roster=m.size,m.ranked,{}
        state.fighters,state.remaining={},{0,0}
        for i,t in m.teams do
            state.roster[i]=t.name
            if m.phase=="queue" then continue end
            local info=view(t,m.E and m.E.time or 0)
            state.teams[i]=info
            if m.phase=="fight" then
                local h=info.heroes[info.active]
                state.fighters[i]={code=h.code,pos=h.pos,facing=h.facing,strike=h.strike,
                    side=t.side,name=h.name,playerName=t.name,out=t.out or false,hp=h.hp,maxHp=h.maxHp,charging=h.charging}
                if not t.out then state.remaining[t.side]+=1 end
            end
        end''')
    s=s.replace('            packet.side=i','''            packet.side,packet.slot=t.side,i
            local other=3-t.side
            if m.phase=="fight" then other=targetFor(m.E,m.E.contestants[i]).duelSlot end
            packet.target=other
            packet.teams={}
            packet.teams[t.side]=state.teams[i]
            packet.teams[3-t.side]=state.teams[other]''').replace('    t.active=index','    u.duelSlot=t.slot\n    t.active=index')
    s=splice(s,'        if waiting==m','        if restore and','''        for i,t in m.teams do
            if t.p~=p then continue end
            if m.phase=="queue" then
                table.remove(m.teams,i)
                for k,entry in m.teams do
                    local fresh=team(entry.p,2-k%2)
                    fresh.slot=k
                    m.teams[k]=fresh
                end
                if #m.teams==0 then waiting[m.key]=nil end
            else
                t.p=nil
                if m.phase=="ended" then break end
                t.left=true
                if m.phase=="draft" then fill(m,t)
                else
                    t.out=true
                    local active=t.heroes[t.active]
                    if active.alive then dropGear(m,active) end
                    for _,u in t.heroes do u.hp,u.alive,u.inDuel,u.revivePos=0,false,false,nil end
                    for _,pet in m.E.units do if pet.summoner==active.uid then m.E.remove(pet) end end
                end
                local survivor=false
                for _,mate in m.teams do
                    if mate.side==t.side and not mate.left and not mate.out then survivor=true end
                end
                if not survivor then finish(m,3-t.side) end
            end
            break
        end
''')
    s=splice(s,'            if waiting then','            players[p]=m','''            local size=if a==2 or a==3 or a==5 then a else 1
            local ranked=b==true
            local key=size+(if ranked then 10 else 0)
            m=waiting[key]
            if not m then
                m={teams={},phase="queue",time=if Studio then 8 else 20,fx={},key=key,size=size,ranked=ranked}
                waiting[key]=m
                matches[m]=true
            end
            local i=#m.teams+1
            local entry=team(p,2-i%2)
            entry.slot=i
            m.teams[i]=entry
            if i==size*2 then
                waiting[key]=nil
                draft(m)
            end
''')
    s=s.replace('        local side=if m.teams[1].p==p then 1 else 2\n        local t=m.teams[side]','''        local t
        for _,entry in m.teams do if entry.p==p then t=entry break end end
        if not t then return end
        local side=t.side''')
    s=s.replace('if m.teams[3-side].ready then fight(m) end','for _,entry in m.teams do if not entry.ready then return end end\n                fight(m)')
    s=s.replace('                m.time-=.1','''                if m.phase=="queue" and m.ranked then break end
                if m.phase~="fight" then m.time-=.1 end''')
    s=splice(s,'                    if m.phase=="queue" and Studio','                        fight(m)','''                    if m.phase=="queue" then
                        waiting[m.key]=nil
                        draft(m)
                    elseif m.phase=="draft" then
                        for _,t in m.teams do fill(m,t) end
''')
    return s

def client(s):
    s=s.replace('local function spawnHero(side,h)','local function spawnHero(slot,h)\n    local side=h.side').replace('local old=actors[side]','local old=actors[slot]').replace('    actors[side]=a','''    actors[slot]=a
    if slot~=state.slot then
        local anchor=m:FindFirstChildWhichIsA("BasePart",true)
        if anchor then
            local tag=Instance.new("BillboardGui",anchor)
            tag.Size=px(140,23) tag.StudsOffsetWorldSpace=V(0,5,0) tag.MaxDistance=95
            text(tag,(side==state.side and "ALLY  " or "FOE  ")..h.playerName,0,0,140,23,side==state.side and ice or gold)
        end
    end''').replace('side==state.side and aim','side==state.slot and aim')
    s=s.replace('    Pilot.observe({','''    for i,h in s.fighters or {} do
        if i==s.slot or i==s.target or h.out then continue end
        local at=Map.offset+h.pos
        table.insert(units,{uid=100+i,t=h.side,hero=true,code=h.code,x=at.X*16,y=-at.Z*16})
    end
    Pilot.observe({''')
    s=splice(s,'    if phase=="queue" then buttons.info','    if phase=="ended" then','''    if phase=="queue" then
        buttons.info.Size=UDim2.new(.94,0,0,164)
        buttons.info.Position=UDim2.new(.03,0,.5,-82)
        buttons.info.Text=string.format("%s   %dv%d     •     %d / %d players\\n\\n%s\\n\\n%s",
            s.ranked and "RANKED" or "CASUAL",s.size,s.size,#s.roster,2*s.size,table.concat(s.roster,"   •   "),
            s.ranked and "Waiting for players" or "Bots will fill open slots")
        return
    end
''')
    s=splice(s,'    for i,t in s.teams do\n        local h=t.heroes','    for i,h in team.heroes do','''    for i,h in s.fighters do
        if h.out then
            if actors[i] then actors[i].model:Destroy() actors[i]=nil end
        elseif not actors[i] or actors[i].code~=h.code or (not actors[i].detail and Pilot.fieldReady({code=h.code,t=h.side,hero=true})) then
            spawnHero(i,h)
        end
    end
    local label=s.fighters[s.slot].out and "Spectating" or active.name
    buttons.status.Text=string.format("%s   %d / %d HP     •     %d vs %d\\n%s   %d / %d HP    %d MP",rival.name,rival.hp,rival.maxHp,s.remaining[s.side],s.remaining[3-s.side],label,active.hp,active.maxHp,active.mp)
''')
    s=s.replace('for i,t in s.teams do renderHero(i,t.heroes[t.active],dt,now) end\n    local mine=actors[s.side]','''for i,h in s.fighters do renderHero(i,h,dt,now) end
    local mine=actors[s.slot]
    if not mine then
        for i,h in s.fighters do
            if h.side==s.side and actors[i] then mine=actors[i] break end
        end
    end''').replace('actors[3-s.side]','actors[s.target]')
    s=s.replace('    local depth=math.max(1,(opponent-from):Dot(look.LookVector))','''    local alignment=-1
    for i,h in s.fighters do
        if h.side==s.side or h.out or not actors[i] then continue end
        local point=actors[i].pos+V(0,2.4,0)
        local dot=(point-from).Unit:Dot(look.LookVector)
        if dot>alignment and Map.clear(origin,point,s.broken) then
            alignment=dot opponent=point
        end
    end
    local depth=math.max(1,(opponent-from):Dot(look.LookVector))''')
    return s

def drops(s):
    s=s.replace('if (at-p).Magnitude<10 or (at-q).Magnitude<10 then continue end','''local occupied=false
            for _,u in m.E.contestants do
                if u.alive and (at-u.pos).Magnitude<10 then occupied=true break end
            end
            if occupied then continue end''')
    return splice(s,'        local first,second','            if (u.pos-d.pos)','''        local nearby={}
        for _,u in m.E.contestants do
            if u.alive and (u.pos-d.pos).Magnitude<=3 then table.insert(nearby,u) end
        end
        table.sort(nearby,function(x,y) return (x.pos-d.pos).Magnitude<(y.pos-d.pos).Magnitude end)
        for _,u in nearby do
''')

def patch(data):
    for name,fn in [('DuelServer',server),('DuelClient',client),('DuelDrops',drops)]:
        m=re.search(rb'<string name="Name">'+name.encode()+rb'</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',data,re.S)
        s=fn(m[1].decode().replace('\r\n','\n'))
        data=data[:m.start(1)]+s.encode()+data[m.end(1):]
    return data

