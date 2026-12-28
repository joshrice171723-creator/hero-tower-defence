local FastCast=modules.init
local scene,now,queries,snapshot
local width=.2 -- half-width of a thin enemy plane
local function offset(s,t)
    local arrival=s.x/s.speed
    if s.kind=="depart" then return 20*t end
    if s.kind=="cross" or s.kind=="late" then
        -- Starts at the aim point, steps out and crosses back.
        local z=if s.kind=="late" then -.35 else 0
        if t<arrival/2 then return (z-30*arrival)*2*t/arrival end
        return z+60*(t-arrival)
    end
    return 0
end
-- Mock WorldRoot: nearest forward X-plane at current world snapshot.
function workspace:Raycast(p,d)
    queries+=1
    local x,kind=math.huge,nil
    if scene.x and math.abs(offset(scene,snapshot))<=width then x,kind=scene.x,"target" end
    if scene.wall and scene.wall<x then x,kind=scene.wall,"wall" end
    if x>=p.X and x<=p.X+d.X+1e-10 then
        return {Position=V(x,0,0),Instance=kind}
    end
end
local function eventCaster()
    local caster=FastCast.new()
    function caster.CastFire(c) c.UserData.cast=c end
    function caster.LengthChanged(c,p,dir,len,_,obj)
        local data=c.UserData
        data.tip=p+dir*len
        data.mid=obj.CFrame.Position
    end
    function caster.Hit(c,hit)
        local data=c.UserData
        assert(not data.hit and (data.tip-hit.Position).Magnitude<1e-7)
        data.hit=hit.Instance
    end
    function caster.CastTerminating(c)
        local data=c.UserData
        assert(not data.done)
        data.done=now
    end
    caster:Init("BulkMoveTo",false)
    return caster
end
local function fire(caster,speed,limit)
    local b=FastCast.newBehavior()
    b.MaxDistance=limit
    b.FastCastEventsConfig.UseLengthChanged=true
    b.CosmeticBulletTemplate=template
    b.CosmeticBulletContainer=workspace
    b.AutoIgnoreContainer=false
    b.Acceleration=V()
    b.UserData={}
    caster:RaycastFire(V(),V(1,0,0),speed,b)
    return b.UserData
end
local caster=eventCaster()
local function drained()
    local base=caster.BaseCast
    assert(next(base.Actives)==nil and #base.SerialSimulation.casts_ID==0)
    assert(count.cloned==count.destroyed)
end
local function simulate(s,hz,sample,hold)
    scene,now,queries=s,0,0
    local data=fire(caster,s.speed,s.limit or 50)
    for tick=1,hz do
        now=tick/hz
        snapshot=if hold then math.ceil(tick/4)/30 else now
        RS.Heartbeat.fire(1/hz)
        if sample then sample(data,now) end
        if data.done then break end
    end
    assert(data.done)
    drained()
    return data.hit or "miss",queries,data
end
local function baseline(s)
    local e=launch("hctw",s.x,s.speed)
    for tick=1,6 do e.tick(tick/10,offset(s,tick/10)) end
    assert(#e.pending==0 and e.hits<=1)
    return e.hits==1 and "target" or "miss"
end
local function report(fmt,...) print(string.format(fmt,...)) end
print("case,n,expected,DEV_matches,point30_matches,cast30_matches,cast120_matches,held120_matches,rays30,rays120,raysHeld")
for _,kind in {"static","cross","late","depart","wall","behind"} do
    local n,dev,point,a,b,h,qa,qb,qh=0,0,0,0,0,0,0,0,0
    local expected=if kind=="wall" then "wall" elseif kind=="late" or kind=="depart" then "miss" else "target"
    for _,speed in {120,300,480} do
        for i=1,40 do
            local x=speed*(2+(i-.5)/40)/30
            local wall=if kind=="wall" then x*.55 elseif kind=="behind" then x+1 else nil
            local s={kind=kind,speed=speed,x=x,wall=wall}
            n+=1
            if baseline(s)==expected then dev+=1 end
            -- Deliberately simple endpoint-only control, independent of DEV.
            local result="miss"
            for k=1,math.ceil(50*30/speed) do
                local p=k*speed/30
                if wall and math.abs(p-wall)<=.1 then result="wall" break end
                if math.abs(p-x)<=.1 and math.abs(offset(s,k/30))<=width then result="target" break end
            end
            if result==expected then point+=1 end
            local first,rays=simulate(s,30)
            qa+=rays
            if first==expected then a+=1 end
            local second,calls=simulate(s,120)
            qb+=calls
            if second==expected then b+=1 end
            local held,work=simulate(s,120,nil,true)
            qh+=work
            if held==expected then h+=1 end
            assert(held==first)
        end
    end
    if kind=="static" then assert(point<n and a==n and b==n and dev==n)
    elseif kind=="cross" then assert(a<b and b<n and dev==n)
    elseif kind=="late" then assert(b<n and dev==0)
    elseif kind=="depart" or kind=="wall" then assert(a==n and b==n and dev==0)
    else assert(a==n and b==n and dev==n) end
    report("%s,%d,%s,%d,%d,%d,%d,%d,%d,%d,%d",kind,n,expected,dev,point,a,b,h,qa,qb,qh)
end

-- Non-duel invalidation checks use the same DEV impact callback.
for _,reason in {"dead","removed","phase"} do
    local e,v=launch("owtw",24,0)
    if reason=="dead" then v.alive=false elseif reason=="removed" then e.units={} else e.phase="end" end
    e.tick(.3,0)
    assert(e.hits==0 and #e.pending==0)
end
print("invalidated DEV hits = 0/3")
for _,code in {"hctw","owtw"} do
    local profile=modules.TowerSpellProfiles[code]
    local e=launch(code,24,0)
    e.tick(.3,6)
    assert(e.hits==1 and math.abs(e.travel-.16)<1e-8)
    clock=0
    assert(FX.play({Parent=workspace},code,V(),V(e.x,0,0),0,e.travel))
    local job=active[1]
    local maxRaw,maxAligned,maxLift=0,0,0
    local function compare(data,t)
        clock=t
        RS.RenderStepped.fire()
        local goal=job.orb.CFrame.Position
        local u=math.clamp(data.tip.X/e.x,0,1)
        local aligned=data.tip+V(0,profile.lift*math.sin(math.pi*u),0)
        maxRaw=math.max(maxRaw,(goal-data.mid).Magnitude)
        maxAligned=math.max(maxAligned,(goal-aligned).Magnitude)
        maxLift=math.max(maxLift,goal.Y)
    end
    local result,_,data=simulate({speed=e.x/e.travel,x=e.x},120,compare)
    assert(result=="target" and maxAligned<1e-7 and maxRaw>.5 and job.landed)
    clock=job.landed+1.39
    RS.RenderStepped.fire()
    assert(#active==1)
    clock=job.landed+1.41
    RS.RenderStepped.fire()
    assert(#active==0 and count.folders==0)
    report("%s: peak %.4f studs, max raw center gap %.4f studs, max corrected gap %.8f studs, impact %.2f ms, DEV damage %.2f ms, strafe offset %.1f studs, folders at +1410 ms %d",
        profile.family,maxLift,maxRaw,maxAligned,1000*data.done,1000*e.impact,e.z,count.folders)
end
-- Range boundary and batch cleanup.
local _,_,expired=simulate({speed=480,limit=25},120)
local beyond=simulate({speed=480,limit=25,x=27},120)
report("25 stud limit: ended at %.2f studs in %.3f ms, 27 stud plane = %s",expired.tip.X,expired.done*1000,beyond)
assert(math.abs(expired.tip.X-28)<1e-8 and beyond=="target")
scene,now,queries={},0,0
local batch={}
for i=1,256 do batch[i]=fire(caster,120,12) end
for i=1,13 do now=i/120 RS.Heartbeat.fire(1/120) end
for _,data in batch do assert(data.done and not data.hit) end
drained()
report("normal drain: %d cloned, %d destroyed, 0 active including 256 simultaneous expiries",count.cloned,count.destroyed)
local interrupted=fire(caster,120,12)
local sim=caster.BaseCast.SerialSimulation
local obj=interrupted.cast.RayInfo.CosmeticBulletObject
caster:Destroy()
assert(not RS.Heartbeat.fire)
report("immediate Destroy: %d cosmetic remaining, %d simulation IDs, termination callback = %s",count.cloned-count.destroyed,#sim.casts_ID,tostring(interrupted.done~=nil))
assert(count.cloned-count.destroyed==1 and #sim.casts_ID==1 and not interrupted.done)
obj:Destroy() -- harness removes its orphaned stand-in
local safe=eventCaster()
local cancelled=fire(safe,120,12)
FastCast:TerminateCast(cancelled.cast)
RS.Heartbeat.fire(1/120)
assert(cancelled.done and count.cloned==count.destroyed and #safe.BaseCast.SerialSimulation.casts_ID==0)
safe:Destroy()
print("explicit terminate + one tick + Destroy: 0 cosmetics, 0 simulation IDs")
print("PASS (includes assertions reproducing observed limitations)")
