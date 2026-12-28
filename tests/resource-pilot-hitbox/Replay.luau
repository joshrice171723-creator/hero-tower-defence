local Mock = require("./Mock")
local Pinned = require("./Pinned")
local V = Mock.V
local zero,forward = V(0,0,0),V(1,0,0)
local function noop() end
local function damage(_,_,_,n) return n end
local Catalog={units={trial={hero=true,range=120,minRange=0,damage=10,armor=2,hp=100,cooldown=1}}}
local Spells={init=function(_,u) u.effects={} end, hidden=function(_,v) return v.hidden end,
    onDamage=damage, step=noop, onAttack=noop}
local Economy={init=noop,onDamage=damage,onAttack=noop}
local Map={clear=function(a,b,cover) return not cover.wallX or b.X<cover.wallX end}
local Engine,act,resolveBasic,targetFor=Pinned.baseline(Catalog,Spells,Economy,Map,V,Mock.typeof)

-- Start each test with a fresh state. Input contains aim only.
local function start(f)
    local E=Engine.new({},"Trial",nil,nil,100)
    local u,v=E.spawn("trial",1,0,0),E.spawn("trial",2,72,0)
    E.contestants={u,v}
    E.broken=Mock.scene()
    E.heroDuel=function() resolveBasic(E,u) end
    u.pos,u.facing,u.player,u.inDuel,u.duelSlot=zero,forward,"owner",true,1
    u.duelDesign={powerBonus=1.1}
    v.pos,v.inDuel,v.duelSlot=V(6,0,0),true,2
    local owners={owner=u}
    local sender=f.sender or "owner"
    local arrival=math.ceil((f.delay or 0)/100)*100
    for _=1,arrival/100 do E.step() end
    if owners[sender]==u and f.round~=0 and not f.claim then
        act(E,u,targetFor(E,u),"attack",nil,f.aim or forward,true)
        if f.repeatInput then act(E,u,v,"attack",nil,forward,true) end
    end
    return E,u,v,owners,arrival
end

local function replay(f)
    local E,u,v,owners,arrival=start(f)
    local scene=E.broken
    local out={id=f.id,base=0,point=0,raw=0,wall=0,unique=0,gated=0,casts=0,impact=-1}
    local intent=u.intent
    if not intent then return out end
    for _=1,2 do E.step() end
    assert(u.intent==intent and v.hp==100)
    local clock=Mock.scheduler()
    local api=Pinned.hitbox(clock.game,scene,clock.task,{zero=zero,one=V(1,1,1)},clock.os)
    local weapon=Mock.weapon(f.parts or 1)
    local box=api.new(weapon,{FilterDescendantsInstances={}})
    assert(#api:GetHitboxesFromInstance(weapon)==1)
    local radius=.4
    box:SetCastData({CastType=api.CastTypes.Spherecast,Radius=radius})
    box.FilterPartsHit=f.filter or false
    local seen={}
    box:OnHit(function(hit)
        if hit.Instance==scene.wall then out.wall+=1 return end
        assert(hit.Instance==scene.target)
        out.raw+=1
        if seen[v.uid] then return end
        seen[v.uid]=true
        out.unique+=1
    end)
    box:HitStart()
    local step=f.step or 20
    for ms=step,100,step do
        local fraction=ms/100
        local x=f.x or 6
        local z=f.z or 0
        if f.cross then z=-8+16*fraction end
        if f.escape then x=6+math.clamp((arrival+200+ms-300)/50,0,1)*8 end
        v.pos=V(x,0,z)
        v.x,v.y=x*12,z*12
        scene.center=v.pos
        scene.wallX=f.wallX
        local tip=forward*(9.25*fraction)
        for _,part in weapon:GetDescendants() do part.WorldPosition=tip end
        if (tip-v.pos).Magnitude<=scene.targetRadius+radius then out.point=1 end
        clock.tick(ms)
    end
    box:HitStop()
    box:Destroy()
    clock.flush()
    assert(next(api:GetActiveInstances())==nil)
    if f.interrupt then u.stunUntil=1 end
    if f.hidden then v.hidden=true end
    if f.depart then owners.owner=nil end
    E.step()
    assert(not u.intent and math.abs(E.time-intent.due)<1e-6)
    out.casts=scene.casts
    out.impact=math.round(E.time*1000)
    out.base=(100-v.hp)/10
    assert(out.base==0 or out.base==1)
    -- Shadow decision only. Require the actual server damage receipt for this intent.
    if seen[v.uid] and owners.owner==u and targetFor(E,u)==v and out.base==1 then
        out.gated=1
    end
    return out
end

-- Expected outcomes are explicit so accidental changes fail the run.
-- Columns after the case are game hits, point overlap, raw target callbacks,
-- wall callbacks, gated hits, number of spherecasts, and resolution time in ms.
local cases={
    {{id="straight"},1,1,1,0,1,5,300},
    {{id="fast_tip",step=100},1,0,1,0,1,1,300},
    {{id="cross_20",cross=true},0,1,1,0,0,5,300},
    {{id="cross_100",cross=true,step=100},0,0,0,0,0,1,300},
    {{id="tangent",z=2.75},1,0,1,0,1,5,300},
    {{id="outside_sphere",z=2.76},1,0,0,0,0,5,300},
    {{id="cone_only",z=4.5},1,0,0,0,0,5,300},
    {{id="reach",x=12},1,1,1,0,1,5,300},
    {{id="outside_reach",x=12.01},0,0,0,0,0,5,300},
    {{id="clear_miss",z=8},0,0,0,0,0,5,300},
    {{id="overlap",x=2},1,1,0,0,0,5,300},
    {{id="double",parts=2,repeatInput=true},1,1,2,0,1,10,300},
    {{id="filter",parts=2,filter=true},1,1,1,0,1,10,300},
    {{id="wall_single",x=6.48,wallX=3,step=100},0,0,0,1,0,1,300},
    {{id="wall_split",x=6.48,wallX=3},0,1,1,1,0,5,300},
    {{id="wall_behind",wallX=9},1,1,1,1,1,5,300},
    {{id="stun",interrupt=true},0,1,1,0,0,5,300},
    {{id="hidden",hidden=true},0,1,1,0,0,5,300},
    {{id="departure",depart=true},1,1,1,0,0,5,300},
    {{id="unknown_sender",sender="guest"},0,0,0,0,0,0,-1},
    {{id="wrong_round",round=0},0,0,0,0,0,0,-1},
    {{id="client_claim",claim=true},0,0,0,0,0,0,-1},
    {{id="invalid_aim",aim=zero},0,0,0,0,0,0,-1},
    {{id="delay_0",escape=true},1,1,1,0,1,5,300},
    {{id="delay_50",escape=true,delay=50},0,0,0,0,0,5,400},
    {{id="delay_150",escape=true,delay=150},0,0,0,0,0,5,500},
}
print("case,game_hits,point_overlap,raw_target,wall_callbacks,unique_target,gated_hits,casts,impact_ms")
for _,row in cases do
    local r=replay(row[1])
    local actual={r.base,r.point,r.raw,r.wall,r.gated,r.casts,r.impact}
    print(table.concat({r.id,r.base,r.point,r.raw,r.wall,r.unique,r.gated,r.casts,r.impact},","))
    for i,n in actual do
        assert(n==row[i+1],r.id.." column "..i.." expected "..row[i+1].." got "..n)
    end
    assert(r.unique==math.min(1,r.raw))
end
