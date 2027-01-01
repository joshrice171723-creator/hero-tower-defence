-- Shared by the match simulator, prediction, and the painted stage canvas.
-- There is no independent visual clock. All durations are in match seconds.
local maps = require(script.Parent.RingTerrains)
local Motion = {}
local pi, sin, cos = math.pi, math.sin, math.cos
local clamp, min, max = math.clamp, math.min, math.max
local sx, sy = 160 / 1672, 90 / 941
local function worldX(x) return (x - 836) * sx end
local function worldY(y) return (470.5 - y) * sy end
local function point(x,y,r)
    r = r or 0
    return {px=x,py=y,pr=r,x=worldX(x),y=worldY(y),r=r*sx}
end
local function mark(p,r)
    return point(p[1],p[2],r or p[3])
end
local function marks(list,r)
    local out=table.create(#list)
    for i,v in list do out[i]=mark(v,r) end
    return out
end
local function ease(t,a,b)
    local u=clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end
local function rotate(x,y,pivot,angle)
    local c,s=cos(angle),sin(angle)
    local dx,dy=x-pivot[1],y-pivot[2]
    return pivot[1]+dx*c-dy*s,pivot[2]+dx*s+dy*c
end

-- Bend numbers are permanent. A disappearing stroke must never renumber the
-- next surface or a rider could be carried off by a different line.
local traces={}
for id,map in maps do
    local g={ranges={},surface={},fixed={},points={}}
    local nextID=1
    for j,line in map.floor do
        local pts=line.points
        local p,q=pts[1],pts[#pts]
        local range={first=nextID,last=nextID+#pts-2,
            center={(p[1]+q[1])*.5,(p[2]+q[2])*.5},dist={0},len=0}
        if id==13 then range.center=map.parts.pivot end
        if id==17 and j>=3 then range.center=map.parts.pivots[j-2] end
        if id==16 and j==1 then range.center=map.parts.root end
        for n=1,#pts-1 do
            local a,b=pts[n],pts[n+1]
            local dx,dy=b[1]-a[1],b[2]-a[2]
            range.len+=math.sqrt(dx*dx+dy*dy)
            range.dist[n+1]=range.len
            local ink=line.type=="ink"
            local moving=line.type=="moving"
            local through=line.type=="oneWay" or ink or (id==14 and j<5) or (id==17 and j<3)
            g.fixed[nextID]=table.freeze({
                id=nextID,surface=j,gravity=if line.type=="inverted" then -1 else 1,
                a=worldX(a[1]),b=worldX(b[1]),c=worldY(a[2]),d=worldY(b[2]),
                leftJoin=n>1,rightJoin=n<#pts-1,
                stable=not ink and not moving,oneWay=through,moving=moving,ink=ink,
            })
            g.surface[nextID]=j
            nextID+=1
        end
        g.ranges[j]=range
        g.points[j]=pts
    end
    traces[id]=g
end

function Motion.design(id)
    return maps[id]
end

function Motion.surfaceOf(id,segment)
    return traces[id].surface[segment]
end

function Motion.pivot(id,which)
    local center=traces[id].ranges[which].center
    return center[1],center[2]
end

local function transform(f,j,dx,dy,angle)
    f.transforms[j]={dx,dy,angle}
    local g=traces[f.id]
    local pivot=g.ranges[j].center
    local points=g.points[j]
    local changed=table.create(#points)
    for n,p in points do
        local x,y=rotate(p[1],p[2],pivot,angle)
        changed[n]={x+dx,y+dy}
    end
    f.pixels[j]=changed
end

-- The top of the ice patches is a polyline. Compute the tangent envelope for
-- a rolling disk rather than burying it in steep slopes on the outside banks.
local function rollingCenter(line,x,r)
    local best=math.huge
    for n=1,#line-1 do
        local a,b=line[n],line[n+1]
        if a[1]>x+r or b[1]<x-r then continue end
        local m=(b[2]-a[2])/(b[1]-a[1])
        local u=clamp(x-m*r/math.sqrt(1+m*m),a[1],b[1])
        local contact=a[2]+m*(u-a[1])
        best=min(best,contact-math.sqrt(max(0,r*r-(u-x)^2)))
    end
    return best
end

-- Grow each ink stroke by arc length. Retain the original indices for each
-- covered bend. Both the visible brush edge and the contact share this clip.
local function stroke(f,j,amount,reverse)
    f.ink[j]=amount
    f.inkReverse[j]=reverse
    if amount<=0 then
        f.active[j]=false
        f.pixels[j]={}
        return
    end
    if amount>=1 then return end
    local range=traces[f.id].ranges[j]
    local pts=f.pixels[j]
    local out={}
    local start=if reverse then (1-amount)*range.len else 0
    local finish=if reverse then range.len else amount*range.len
    for n=1,#pts-1 do
        local a,b=range.dist[n],range.dist[n+1]
        local lo,hi=max(start,a),min(finish,b)
        if hi-lo<.0001 then continue end
        local p,q=pts[n],pts[n+1]
        local function at(distance)
            local u=(distance-a)/(b-a)
            return {p[1]+u*(q[1]-p[1]),p[2]+u*(q[2]-p[2])}
        end
        if #out==0 then
            f.offsets[j]=n-1
            out[1]=at(lo)
        end
        out[#out+1]=at(hi)
    end
    f.pixels[j]=out
    f.active[j]=#out>1
end

local motion={}

function motion.train(f,p,s)
    local u=f.phase
    f.braked=s.brakeCycle==f.cycle
    f.brakeOpen=not f.braked and u>=2 and u<4
    f.drop=if f.braked then 0 else p.travel*(ease(u,4,5)-ease(u,8,10))
    f.wheel=point(p.wheel[1],p.wheel[2]+f.drop,p.zoneRadius)
    transform(f,2,0,f.drop,0)
end

function motion.ice(f,p,s)
    local clock=f.time+(s.iceBias or 0)
    local pass=math.floor(clock/4)
    local u=.5-.5*cos(pi*clock/4)
    local x=p.fromX+u*(p.toX-p.fromX)
    local y=rollingCenter(f.pixels[1],x,p.radius)
    f.ball=point(x,y,p.radius)
    f.ball.pass=pass
    f.ball.dir=if pass%2==0 then 1 else -1
    f.reverseAllowed=s.iceReversed~=pass
end

function motion.hook(f,p)
    local angle=p.maxAngle*sin(2*pi*f.phase/6)
    f.angle=angle
    f.pivot=mark(p.pivot)
    f.hook=point(p.pivot[1]+p.rope*sin(angle),p.pivot[2]+p.rope*cos(angle),p.catchRadius)
    f.landings=marks(p.landings)
end

function motion.mine(f,p,s)
    local u=f.phase
    f.valves=marks(p.valves,37)
    f.drained=s.drainCycle==f.cycle
    f.drainOpen=not f.drained and u>=4 and u<10
    local peak=p.high
    if f.drained then
        -- Opening a valve late bleeds the pressure away without a visual jump.
        local age=if s.drainAt then f.time-s.drainAt else 1
        peak=p.high+(p.drained-p.high)*ease(age,0,.45)
    end
    f.lavaPx=p.low+(peak-p.low)*(ease(u,6,10)-ease(u,13,17))
    f.lavaY=worldY(f.lavaPx)
end

function motion.ink(f,p,s)
    f.rings=marks(p.rings,38)
    local age=if s.inkAt then f.time-s.inkAt else -1
    f.inkReady=age<0 or age>=14
    f.inkAge=if f.inkReady then -1 else age
    f.inkSide=s.inkSide or 1
    f.ink,f.inkReverse,f.drying={},{},{}
    if not f.inkReady then f.phase=age end
    for j=3,5 do
        local rank=if f.inkSide==2 then 5-j else j-3
        local reverse=(j==4)~=(f.inkSide==2)
        local progress=if f.inkReady then 0 else clamp((age-.8-rank*1.2)/1.2,0,1)
        local dry=if f.inkReady then 0 else clamp(age-9-rank,0,1)
        f.drying[j]=dry
        stroke(f,j,if dry>=1 then 0 else progress,reverse)
    end
end

function motion.sword(f,p,s)
    -- The illustration is inclined. The neutral balance must be level in world space.
    f.tilt=clamp(s.tilt or 0,-p.limit,p.limit)
    f.angle=math.rad(f.tilt-p.restAngle)
    f.pivot=mark(p.pivot)
    transform(f,1,0,0,f.angle)
end

function motion.wheel(f,p,s)
    local age=if s.reverseAt then f.time-s.reverseAt else -1
    local quarter=p.period/4
    -- A one-second light chase precedes each six-second counter-rotation.
    -- Accumulate completed reversals so a second star strike stays continuous.
    local spent=if s.reverseAt then max(0,(s.reverseCount or 1)-1)*quarter+clamp(age-1,0,quarter) else 0
    f.rotation=2*pi*(f.time-2*spent)/p.period
    f.star=mark(p.star,39)
    f.pivot=mark(p.pivot)
    f.starReady=age<0 or age>=p.period
    f.reverseCue=age>=0 and age<1
    f.reversing=age>=1 and age<quarter+1
    for j=1,4 do
        local cx,cy=Motion.pivot(f.id,j)
        local x,y=rotate(cx,cy,p.pivot,f.rotation)
        transform(f,j,x-cx,y-cy,0)
    end
end

function motion.city(f,p)
    f.gates=marks(p.gates,53)
    f.landings={mark(p.from),mark(p.to)}
end

function motion.titan(f,p)
    local u=f.phase
    f.ripple=if u>=4 and u<5.5 then (u-4)/1.5 else nil
    f.lift=ease(u,5.5,6.35)-ease(u,7.4,9)
    f.flick=u>=6.3 and u<6.65
    local points={}
    for n,a in f.pixels[1] do
        local weight=clamp((p.root[1]-a[1])/(p.root[1]-p.tip[1]),0,1)^1.35
        local y=p.flick*f.lift*weight
        points[n]={a[1]+y*.24,a[2]-y}
    end
    f.pixels[1]=points
    f.tail=mark(points[1])
    f.tailRoot=mark(p.root)
end

function motion.scarab(f,p,s)
    f.pivots=marks(p.pivots,39)
    f.bumpers=marks(p.bumpers)
    f.flips={}
    for i=1,2 do
        local start=s.flipAt and s.flipAt[i]
        local u=if start then f.time-start else 4
        local amount=ease(u,.45,.73)-ease(u,1.14,2)
        local angle=(if i==1 then -1 else 1)*math.rad(p.turn)*amount
        f.flips[i]={ready=u>=4,age=u,fire=u>=.45 and u<.78,angle=angle}
        transform(f,i+2,0,0,angle)
    end
end

local function contact(f,g)
    local out={}
    local byID={}
    for j,pts in f.pixels do
        local range=g.ranges[j]
        local first=range.first+(f.offsets[j] or 0)
        for i=1,#pts-1 do
            local k=first+i-1
            local fixed=g.fixed[k]
            local row=fixed
            if pts~=g.points[j] or f.id==12 or f.id==16 then
                row=table.clone(fixed)
                local a,b=pts[i],pts[i+1]
                row.a,row.b=worldX(a[1]),worldX(b[1])
                row.c,row.d=worldY(a[2]),worldY(b[2])
                row.leftJoin,row.rightJoin=i>1,i<#pts-1
            end
            out[#out+1]=row
            byID[k]=row
        end
    end
    local function dock(a,b)
        local left,right=byID[g.ranges[a].last],byID[g.ranges[b].first]
        if not left or not right then return end
        if math.abs(left.b-right.a)>.0001 or math.abs(left.d-right.c)>.0001 then return end
        left.rightDock,right.leftDock=right.id,left.id
        left.rightJoin,right.leftJoin=true,true
    end
    if f.id==16 then dock(1,2) dock(2,3) end
    if f.id==12 then dock(1,3) dock(5,2) end
    f.segments=out
    f.byID=byID
end

local empty=table.freeze({})
function Motion.frame(id,time,state)
    local map=maps[id]
    if not map then return nil end
    local t=time or 0
    local g=traces[id]
    local f={id=id,kind=map.id,time=t,phase=t%map.total,cycle=math.floor(t/map.total),
        pixels=table.clone(g.points),active=table.create(#map.floor,true),offsets={},transforms={}}
    motion[map.id](f,map.parts,state or empty)
    contact(f,g)
    return f
end

function Motion.transform(id,t,which,state)
    local f=Motion.frame(id,t,state)
    local delta=f.transforms[which]
    if delta then return delta[1],delta[2],delta[3] end
    if id==16 and which==1 then
        local tip=maps[id].parts.tip
        return f.tail.px-tip[1],f.tail.py-tip[2],0
    end
    return 0,0,0
end

function Motion.spawn(id,side,time,state)
    local spec=maps[id].spawns[side]
    local j=spec[2]+1
    local gravity=spec[3] or 1
    local pixels=maps[id].floor[j].points
    local frame=Motion.frame(id,time,state)
    for i=1,#pixels-1 do
        local a,b=pixels[i],pixels[i+1]
        if spec[1]>=a[1] and spec[1]<=b[1] then
            -- A material point on the roof, not a fixed world X, so respawns
            -- follow the correct wheel cabin and the tilting sword.
            local u=(spec[1]-a[1])/(b[1]-a[1])
            local p,q=frame.pixels[j][i],frame.pixels[j][i+1]
            return worldX(p[1]+(q[1]-p[1])*u),worldY(p[2]+(q[2]-p[2])*u)+3*gravity,gravity
        end
    end
    error("Ringout spawn outside its traced surface")
end

return table.freeze(Motion)
