local view = {enabled=true, follow=true}
local old = {uid=1,code="test",alive=true,maxHp=100,hp=100,xp=0,level=1,gold=0}
local function damage(now,amount)
    local after=table.clone(old)
    after.hp -= amount
    Pulse.sync(old, after, {}, now)
end

Pulse.reset()
damage(0,7)
assert(fieldOffset(.02,true,false,false)==0)
damage(0,8)
assert(fieldOffset(.02,true,false,false)~=0)
assert(fieldOffset(.02,false,false,false)==0)
assert(fieldOffset(.02,true,true,false)==0)
assert(fieldOffset(.02,true,false,true)==0)
options.CameraShake=false
assert(Pulse.offset(.02)==0)
options.CameraShake=true
gui.ReducedMotionEnabled=true
assert(Pulse.offset(.02)==0)
gui.ReducedMotionEnabled=false

local fx = Impulse.new()
local base = pose(31)
local function offset(now,v)
    local p,a=fx:apply(base,now,v or view)
    return p.X-base.X,a
end
assert(fx:hit(0,"damage",view))
assert(not fx:hit(.4,"damage",view))
assert(fx:hit(.401,"damage",view))
assert(fx:hit(0,"eclipse",view,-1))
assert(not fx:hit(.279,"eclipse",view,1))
assert(fx:hit(.28,"eclipse",view,1))
fx:reset()
assert(not fx:hit(0,"other",view))
assert(fx:hit(0,"damage",view))
local peak = offset(.032)
assert(peak>.06 and peak<.07 and offset(0)==0)
assert(offset(.088)<0 and offset(.15999)>-1e-7 and offset(.16)==0)
assert(math.abs(offset(.032,{enabled=true,follow=true,touch=true})-peak*.5)<1e-12)
for _,key in {"pov","duel"} do
    local v={enabled=true,[key]=true}
    local p,alpha=fx:apply(base,.032,v)
    assert(p==base and alpha==.16)
    v.touch=true
    local _,a=fx:apply(base,.032,v)
    assert(a==.08)
end
for _,v in {{follow=true},{enabled=true},{enabled=true,follow=true,reduced=true},
    {enabled=true,pov=true,systemReduced=true},{enabled=true,follow=true,choosing=true},
    {enabled=true,follow=true,aiming=true}} do
    fx:reset()
    assert(fx:hit(0,"damage",view))
    local p,a=fx:apply(base,.032,v)
    assert(p==base and a==0 and not fx:hit(.04,"eclipse",v,1))
    assert(offset(.05)==0)
end
for _,side in {-1,1} do
    fx:reset()
    fx:hit(0,"eclipse",view,side)
    assert(offset(.032)*side<0)
end
for _,fps in {30,60,120,240} do
    fx:reset()
    for i=1,240 do
        local now=i/fps
        fx:hit(now,"damage",view)
        fx:hit(now,"eclipse",view,-1)
        local fresh=pose(i)
        local p=fx:apply(fresh,now,view)
        assert(math.abs(p.X-i)<=.10)
        local touch=fx:apply(fresh,now,{enabled=true,follow=true,touch=true})
        assert(math.abs(touch.X-i)<=.05)
    end
    assert(offset(240/fps+.161)==0)
end
print("PASS DEV thresholds and gates, cooldowns, recovery, aim lock, accessibility, direction, 960 desktop + 960 touch samples")

local csv={"scenario,ms,dev_studs,shaker_studs,impulse_studs"}
for _,scenario in {"damage","eclipse","overlap","burst32"} do
    Pulse.reset()
    fx:reset()
    seed=12345
    local shaker=Shaker.new(201,function() end)
    local count=if scenario=="burst32" then 32 elseif scenario=="overlap" then 2 else 1
    for i=1,count do
        local eclipse = scenario=="eclipse" or i%2==0
        if eclipse then
            Pulse.eclipse(0,{Magnitude=1,Unit={Dot=function(_,right) return -right.X end}})
            fx:hit(0,"eclipse",view,-1)
        else
            damage(0,10)
            fx:hit(0,"damage",view)
        end
        shaker:ShakeOnce(1,12,0,if eclipse then .125 else .14,vec(.15,0,0),vec())
    end
    assert(#shaker._camShakeInstances==count)
    for frame=0,30 do
        local t=frame/120
        local dev=fieldOffset(t,true,false,false)
        local sample=shaker:Update(if frame==0 then 0 else 1/120)
        local candidate=offset(t)
        if t>=.16 then assert(dev==0 and candidate==0 and sample.X==0) end
        table.insert(csv,string.format("%s,%.3f,%.9f,%.9f,%.9f",scenario,t*1000,dev,sample.X,candidate))
    end
    assert(#shaker._camShakeInstances==0)
end
-- How sensitive is a raw one-shot stack to the phase sequence?
local sweep={"seed,shots,peak_studs"}
for id=1,128 do
    for _,shots in {1,32} do
        seed=id*12345
        local shaker=Shaker.new(201,function() end)
        for i=1,shots do
            shaker:ShakeOnce(1,12,0,if i%2==0 then .125 else .14,vec(.15,0,0),vec())
        end
        local high=0
        for frame=0,30 do
            local cf=shaker:Update(if frame==0 then 0 else 1/120)
            high=math.max(high,math.abs(cf.X))
        end
        table.insert(sweep,string.format("%d,%d,%.9f",seed,shots,high))
    end
end
return table.concat(sweep,"\n").."\n", table.concat(csv,"\n").."\n"
