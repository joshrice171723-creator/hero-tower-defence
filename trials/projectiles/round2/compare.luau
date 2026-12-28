-- Side view in studs. Both orbs use a point center and identical 30 Hz ticks.
local FC=modules.init
local origin=V(0,4,0)
local dt,T=1/30,.8
local function path(s,t)
    local u=t/T
    return V(30*t,4*(1-u)+4*s.lift*u*(1-u),0)
end

-- First intersection along a segment. The native variant sweeps in the
-- translating face's reference frame. The mock engine sees an end pose.
local function sweep(s,p,d,k,relative)
    local best,kind=math.huge,nil
    local function consider(f,name,height)
        local y=p.Y+d.Y*f
        if f>=-1e-9 and f<=1+1e-9 and f<best and y>=-1e-8 and y<=height then
            best,kind=math.clamp(f,0,1),name
        end
    end
    if d.Y<0 then consider(-p.Y/d.Y,"ground",1e-8) end
    consider((s.wall-p.X)/d.X,"blocker",s.height)
    local shift=if relative then s.v*dt else 0
    consider((s.x+s.v*k*dt-shift-p.X)/(d.X-shift),"shield",5.8)
    if kind then return {Instance=kind,Position=p+d*best} end
end

-- Independent continuous reference from x(t) = 30t and known face motion.
local function exact(s)
    if s.mode=="visual" then return "end",T end
    local label,t="ground",T
    if s.wall/30<t and path(s,s.wall/30).Y<=s.height then label,t="blocker",s.wall/30 end
    local when=s.x/(30-s.v)
    if when<t and path(s,when).Y<=5.8 then label,t="shield",when end
    return label,t
end

local caster=FC.new()
local test,tick
function workspace:Raycast(p,d)
    test.queries+=1
    if test.mode~="visual" then return sweep(test,p,d,tick,false) end
end
function caster.LengthChanged(c,p,dir,len)
    local endPoint=p+dir*len
    if test.mode=="visual" then
        local u=math.clamp(endPoint.X/24,0,1)
        endPoint=V(endPoint.X,4*(1-u)+test.lift*math.sin(math.pi*u),0)
    end
    test.fastPoint=endPoint
end
function caster.Hit(c,hit)
    assert((test.fastPoint-hit.Position).Magnitude<1e-7)
    test.fastHit=hit.Instance
end
function caster.CastTerminating() test.stopped=true end
caster:Init("BulkMoveTo",false)
local function record(s,arm,k,p,event)
    local t=p.X/30
    print(string.format("%s,%s,%d,%s,%d,%.10f,%.10f,%s,%.10f,%s,%.10f,%.6f,%.6f,%.6f,%.6f,%d",
        s.mode,s.code,s.index,arm,k,p.X,p.Y,event or "-",t,s.truth,s.time,s.x,s.v,s.wall,s.height,
        if arm=="fast" then s.queries elseif s.mode=="visual" then 0 else k))
end
local function run(s)
    test=s
    s.queries=0
    s.lift=modules.TowerSpellProfiles[s.code].lift
    s.truth,s.time=exact(s)
    local visual=s.mode=="visual"
    local behavior=FC.newBehavior()
    behavior.FastCastEventsConfig.UseLengthChanged=true
    behavior.MaxDistance=if visual then 24-1e-8 else 60
    behavior.Acceleration=V(0,if visual then 0 else -8*s.lift/T^2,0)
    local velocity=V(30,if visual then 0 else (4*s.lift-4)/T,0)
    caster:RaycastFire(origin,velocity.Unit,velocity,behavior)
    if visual then
        clock=0
        assert(FX.play({Parent=workspace},s.code,origin,V(24,0,0),0,T))
    end
    local native,matched
    for k=1,24 do
        tick=k
        local p,q=path(s,(k-1)*dt),path(s,k*dt)
        if not native then
            local point=q
            if visual then
                clock=k*dt
                RS.RenderStepped.fire()
                point=active[1].orb.CFrame.Position
                if k==24 then native="end" end
            else
                local hit=sweep(s,p,q-p,k,true)
                if hit then point,native=hit.Position,hit.Instance end
            end
            record(s,"native",k,point,native)
            if native then
                assert(native==s.truth and math.abs(point.X/30-s.time)<1e-7)
            end
        end
        if not s.stopped then
            RS.Heartbeat.fire(dt)
            if visual and s.stopped then s.fastHit="end" end
            record(s,"fast",k,s.fastPoint,s.fastHit)
            if visual then assert((s.fastPoint-active[1].orb.CFrame.Position).Magnitude<1e-7)
            else
                local control=sweep(s,p,q-p,k,false)
                assert((control and control.Instance)==s.fastHit)
                assert(((control and control.Position or q)-s.fastPoint).Magnitude<1e-7)
            end
        end
    end
    assert(native and s.stopped and s.fastHit and next(caster.BaseCast.Actives)==nil)
    if visual then
        clock=3
        RS.RenderStepped.fire()
        assert(#active==0 and count.folders==0)
    end
end
print("mode,code,index,arm,step,x,y,event,contact_s,truth,true_s,shield_x,v,wall,height,queries")
for _,code in {"hctw","owtw"} do
    for i=0,23 do
        local x=17.1+i*.125
        run({mode="moving",code=code,index=i,x=x,v=-16,wall=20,height=0})
        run({mode="blocked",code=code,index=i,x=x,v=-8,wall=8.3+i*.18,height=6.2})
        run({mode="clear",code=code,index=i,x=20+i*.1,v=9,wall=6+i*.1,height=1.3})
    end
    run({mode="visual",code=code,index=0,x=17.1,v=-16,wall=8.3,height=6.2})
end
caster:Destroy()
assert(not RS.Heartbeat.fire)
