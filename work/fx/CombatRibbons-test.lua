local Cinder=require(script.Parent:WaitForChild("CinderVowFX"))
local Night=require(script.Parent:WaitForChild("TyrantFX"))
local Regent=require(script.Parent:WaitForChild("RegentFX"))
-- Native tapered geometry, no texture, emitter, connection or independent clock.
-- Borrow trace parts as parents. Return both attachments before part reuse.
local Profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local Ribbon={}
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local touch=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
local pool={}
local up=V(0,1,0)
local function orient(at,tangent)
    local axis=tangent.Unit
    local normal=if math.abs(axis.Y)>.96 then V(1,0,0) else up
    local z=axis:Cross(normal).Unit
    return CFrame.fromMatrix(at,axis,z:Cross(axis),z)
end
local function line(j,index,a,b,axis0,axis1,curve,width0,width1,c1,c2,alpha,steps)
    local slot=j.lines and j.lines[index]
    if not slot then
        local cap=if touch.TouchEnabled then 12 else 20
        -- Keep at least four quarter arcs available for the player's stomp.
        if not j.wave then cap-=4 end
        for i=1,cap do
            slot=pool[i]
            if not slot then
                local beam=Instance.new("Beam")
                beam.FaceCamera=true
                beam.LightEmission=.18
                beam.LightInfluence=0
                beam.Enabled=false
                slot={beam=beam,a=Instance.new("Attachment"),b=Instance.new("Attachment")}
                beam.Attachment0,beam.Attachment1=slot.a,slot.b
                pool[i]=slot
            end
            if not slot.used then break end
        end
        if not slot or slot.used then return end
        slot.used=true
        j.lines=j.lines or {}
        j.lines[index]=slot
        local holder=j.p or j.parts[1]
        slot.a.Parent,slot.b.Parent,slot.beam.Parent=holder,holder,holder
    end
    local b0=slot.beam
    slot.a.WorldCFrame=orient(a,axis0)
    slot.b.WorldCFrame=orient(b,axis1)
    b0.CurveSize0,b0.CurveSize1=curve,curve
    b0.Width0,b0.Width1=width0,width1
    if slot.c1~=c1 or slot.c2~=c2 then
        b0.Color=ColorSequence.new(c1,c2)
        slot.c1,slot.c2=c1,c2
    end
    b0.Segments=steps
    b0.Transparency=NumberSequence.new(math.clamp(alpha,0,1))
    b0.Enabled=true
end
-- Ulic uses the same capped, preemptible action beams as other traces.
function Ribbon.scribeStroke(j,...)
    if j.scribe and not quiet() and not touch.TouchEnabled then line(j,...) end
end
-- OC32 uses the same capped beam allocator and release path.
Ribbon.veilLine=line
function Ribbon.release(j)
    if j.cinderBurst then Cinder.release(j) end
    if not j.lines then return end
    for _,s in j.lines do
        s.beam.Enabled=false
        s.used=false
        s.a.Parent,s.b.Parent,s.beam.Parent=nil,nil,nil
    end
    j.lines=nil
end

function Ribbon.cinderRift(j,age)
    return Cinder.rift(j,age,line,Ribbon.release)
end

-- Trace from the actual pre-contact edge to the posed edge. Shoulder-relative
-- tangents bend the broad back and fine cutting edge around the same swing.
local amber,pearl,blue=rgb(241,94,8),rgb(255,211,122),rgb(36,130,222)
function Ribbon.cut(j,age)
    local a=j.source.actor
    local peak=a.motionContactAt and a.motionContactAt-j.start or .125
    if age>=peak+.21 or a.pulse~=j.start or a.retired or not a.m.Parent then return false end
    local tip=a.tracePulse==j.start and a.tracePoint
    if not tip then return true end
    local hub=a.traceHub
    if not j.first or age<peak*.42 then
        j.first,j.hub=tip,hub
        -- Anticipation lives on the blade, never at a predicted target.
        local edge=tip-hub
        if edge.Magnitude>.2 and not quiet() then
            local profile=Profiles.get(a)
            line(j,1,tip-edge*.33,tip,edge,edge,0,.05,.42,profile and profile.low or blue,
                profile and profile.high or pearl,.22,2)
        end
        return true
    end
    if not j.edge or age<=peak+.054 then
        if (tip-j.first).Magnitude>17 then return false end
        j.edge,j.pivot=tip,hub
    end
    local d=j.edge-j.first
    local len=d.Magnitude
    if len<.22 then return true end
    local v,w=j.first-j.hub,j.edge-j.pivot
    if v.Magnitude<.1 or w.Magnitude<.1 then return false end
    local t0=d-v.Unit*d:Dot(v.Unit)
    local t1=d-w.Unit*d:Dot(w.Unit)
    if t0.Magnitude<.06 then t0=d end
    if t1.Magnitude<.06 then t1=d end
    local k=math.clamp((age-peak)/.21,0,1)
    local scale=math.clamp(len/5,.5,1.2)*(1-k*.72)
    if Regent.active(a) and not quiet() then
        return Regent.cut(j,line,t0,t1,v.Unit,w.Unit,len,k,scale)
    end
    if Cinder.active(a) and not quiet() then
        return Cinder.cut(j,line,v,w,t0,t1,len,scale,k)
    end
    if Night.active(a) and not quiet() then
        -- All three layers converge on the posed cutting edge. Bank the
        -- arc around the shoulder and taper both ends instead of adding
        -- a straight extension beyond the weapon.
        local radius=math.min(6.4,.64*len)
        local fade=.055+.945*k*k
        local width=math.min(3.32,scale*3.22)
        line(j,1,j.first,j.edge,t0,t1,radius,.065,width,
            rgb(69,19,137),rgb(188,64,255),fade,13)
        line(j,2,j.first+v.Unit*.18,j.edge,t0,t1,radius+.29,.06,width*.34,
            rgb(146,82,255),rgb(255,216,255),fade,13)
        line(j,3,j.first-v.Unit*.97,j.edge-w.Unit*.78,t0,t1,radius*.8,.046,width*.4,
            rgb(45,15,108),rgb(97,150,250),.25+.75*k*k,11)
        return true
    end
    local d=Profiles.get(a)
    local cool=a.artTeam==2
    if a.visualTier=="Legendary" and not quiet() then scale*=1.38 end
    line(j,1,j.first,j.edge,t0,t1,.48*len,.045,1.57*scale,
        d and d.low or cool and rgb(79,36,166) or blue,d and d.high or cool and blue or amber,.1+.9*k*k,9)
    if not quiet() then
        line(j,2,j.first+v.Unit*.16,j.edge+w.Unit*.68,t0,t1,.55*len,.025,.39*scale,
            blue,cool and rgb(59,231,250) or pearl,.07+.93*k*k,9)
        local follow=t1.Unit+up*(d and d.bend or .68)
        local tip=j.edge+follow.Unit*math.min(3.15,len*.47)
        line(j,3,j.edge,tip,t1,follow,1.26,1.57*scale,.03,
            d and d.low or cool and blue or amber,d and d.high or cool and rgb(48,218,250) or pearl,.1+.9*k*k,5)
    end
    return true
end

-- Share the existing beam cap. One curved taper per bright shard while
-- capacity permits. The planar fracture still reads if ribbons are busy.
function Ribbon.regent(j,age)
    if quiet() or age>=.36 then
        if j.lines then Ribbon.release(j) end
        return
    end
    Regent.impact(j,line,age/.36)
end
function Ribbon.scar(j,f,age,t,reach)
    if quiet() or touch.TouchEnabled then return end
    local fire=j.ground=="fire"
    local lift=math.sin(math.pi*t)
    local heavy=j.heavy
    local arc=if fire then .72 elseif heavy then .19 else 1.27
    local root=f*V(-arc*.42,.17,-.51)
    local tip=f*V(arc*.57,.12+lift*(fire and 2.65 or heavy and .61 or 1.15),-reach)
    local axis=f.LookVector
    local side=f.RightVector
    local x=axis-side*arc
    local z=if fire then up+side*.52 else axis+side*arc+up*.19
    line(j,1,root,tip,x,z,reach*.39,heavy and 1.28 or .93,.025,
        j.p.Color,j.tip,.06+.94*age^1.69,7)
end

function Ribbon.splash(j,f,r,age)
    local a=f*R(0,-.54,0)
    local b=f*R(0,.54,0)
    line(j,1,a*V(0,.16,-r),b*V(0,.16,-r),-a.RightVector,-b.RightVector,
        r*.369,.91,.06,j.p.Color,j.tip,.12+.88*age^2,9)
end

function Ribbon.ember(j,size,age,cool)
    if quiet() or touch.TouchEnabled then Ribbon.release(j) return end
    local f=j.frame
    local heel=f*V(0,.18,.55*size)
    local tip=f*V(.42*j.side*size,(1.28+age*1.35)*size,(2.74+age)*size)
    local tail=-f.LookVector
    line(j,1,heel,tip,tail+up*.13,up+tail*.51,1.45*size,1.04*size,.015,
        cool and rgb(50,184,255) or rgb(255,177,23),cool and rgb(111,40,231) or rgb(216,45,12),.08+.92*age^2.4,8)
end

-- A snap of colored vapor follows the path's true parabolic tangent.
function Ribbon.wake(j,t,rise,color)
    if quiet() or touch.TouchEnabled or t<.09 then return end
    local v=j.b-j.a
    -- Bound the wake in world units even on long cross-lane flights.
    local u=math.max(0,t-math.min(.34,11/math.max(1,j.length)))
    local function point(q) return j.a+v*q+up*(4*rise*q*(1-q)) end
    local function axis(q) return v+up*(4*rise*(1-2*q)) end
    if axis(u).Magnitude<.001 or axis(t).Magnitude<.001 then return end
    local tail=point(u)
    if j.link and u<.21 and (j.link-tail).Magnitude<5 then
        local weight=1-u/.21
        tail+=(j.link-tail)*weight
    end
    line(j,1,tail,point(t),axis(u),axis(t),j.length*(t-u)/3,.03,(j.legend and 1.32 or .87)*j.scale,
        j.legend and j.design.low or rgb(55,40,136),color,.29+.33*t*t,6)
end

local fissure,slate=rgb(29,53,95),rgb(47,115,169)
local powder,glacial=rgb(182,224,252),rgb(66,196,242)
function Ribbon.quake(j,age)
    if age>=.73 then return false end
    local low=quiet()
    local t=math.min(1,age/.27)
    local radius=1.5+(j.wave-1.5)*t
    local fade=math.clamp((age-.28)/.45,0,1)
    local center=j.a+up*j.floor
    -- Irregular fragments loft at the front and settle quickly. Position
    -- the existing parent part before writing any world-space attachments.
    -- Reserve one piece for the compressed snow directly under the
    -- planted feet. The outer four curves still stop at the ranked radius.
    local stamp=j.parts[1]
    local width=math.min(j.wave*2,3.6+5.3*math.min(1,t*2))
    stamp.Shape=Enum.PartType.Cylinder
    stamp.Material=Enum.Material.SmoothPlastic
    stamp.CFrame=F(center)*R(0,0,math.pi/2)
    stamp.Size=V(.06,width,width)
    local dark=j.crack and j.crack.low or fissure
    local spark=j.crack and j.crack.high or glacial
    stamp.Color=dark
    stamp.Transparency=.51+.49*math.min(1,age/.53)
    for i=2,6 do
        local p=j.parts[i]
        local yaw=i*math.pi*.4+.18*math.sin(i*5)
        local lift=if low then 0 else (1.15+i%3*.72)*math.sin(t*math.pi)
        p.Shape=Enum.PartType.Wedge
        p.Material=Enum.Material.SmoothPlastic
        p.Size=V(1.27+.49*(i%3),1.08+.23*(i%2),2.7)*(1-.52*fade)
        p.CFrame=F(center)*R(0,yaw,0)*F(0,.15+lift,-radius*(.71+.06*(i%4)))*R(t*1.7,.45,i*.7)
        p.Color=i%2==0 and powder or slate
        p.Transparency=math.min(1,.12+.88*math.max(0,(age-.12)/.29))
    end
    local phase=.12
    for i=1,4 do
        local angle=i*math.pi/2+phase
        local v=V(math.cos(angle),0,math.sin(angle))
        local w=V(-v.Z,0,v.X)
        line(j,i,center+v*radius,center+w*radius,w,-v,radius*.552285,
            1.04-.53*t,.84-.42*t,slate,spark,.06+.94*math.clamp((age-.22)/.17,0,1),9)
    end
    local count=if low or touch.TouchEnabled then 3 else 6
    for i=1,count do
        local theta=i*math.pi*2/count+.12*math.cos(i)
        local d=V(math.cos(theta),0,math.sin(theta))
        local side=V(-d.Z,0,d.X)*(i%2==0 and 1 or -1)
        local ray=radius*(.91+.074*math.sin(i*2.4))
        local start=center+d*1.18
        local bend=center+(d*.52+side*.09)*ray
        local tip=center+d*ray
        local alpha=.08+.92*fade^1.7
        local vein=if j.crack and i%2==0 then spark else slate
        line(j,3+2*i,start,bend,d-side,d+side*.2,.16*ray,.67,.35,dark,vein,alpha,3)
        line(j,4+2*i,bend,tip,d-side,d+side*.47,.17*ray,.41,.04,vein,dark,alpha,3)
    end
    return true
end

-- A shattering perimeter for authenticated Snapfreeze only. Same trace,
-- floor and four pooled curves. Nothing is left behind as a hazard.
function Ribbon.rime(j,t)
    if t>.58 then Ribbon.release(j) return end
    local c=V(j.b.X,j.floor+.11,j.b.Z)
    local r=j.rime*(if quiet() then 1 else math.min(1,.17+2.8*t))
    for i=1,4 do
        local v=V(math.cos(i*math.pi/2),0,math.sin(i*math.pi/2))
        local w=V(-v.Z,0,v.X)
        line(j,i,c+v*r,c+w*r,w,-v,r*.552285,.78,.16,slate,glacial,
            .09+.91*(t/.58)^2,9)
    end
end
function Ribbon.fan(j,t,row)
    local path=j.b-j.a
    local left=up:Cross(path)
    if left.Magnitude<.01 then return end
    for i=1,2 do
        local side=left.Unit*(i*2-3)
        local start=j.a+side*(row.area/16)
        local goal=j.b+side*(row.d/16)
        local ray=goal-start
        line(j,i,start,start+ray*math.max(.01,t),ray,ray,0,.45,1.06,
            j.design and j.design.low or rgb(61,39,121),j.design and j.design.high or rgb(129,238,186),.08+.67*t*t,1)
    end
end
-- Terrain-local impact, never a damage radius. A short front peels up,
-- expands through a little more than half a hero height and collapses.
function Ribbon.eclipse(j,age)
    if age>=.75 or quiet() then Ribbon.release(j) return end
    local t=age/.75
    local k=1-(1-t)^3
    local r=.54+4.04*k
    local lift=math.sin(t*math.pi)
    local n=touch.TouchEnabled and 3 or 4
    -- The source receipt supplies a point, never a target ID. A brief
    -- angled cutting flash lives above that point, clear of the floor.
    if n==4 and t<.6 then
        local horizontal=V(math.cos(j.yaw),0,-math.sin(j.yaw))
        local axis=V(-math.sin(j.yaw),0,-math.cos(j.yaw))
        local at=j.base+up*3.2
        local q=t/.6
        local sweep=up*.71+horizontal*.49+axis*.59
        local low=at-sweep*(3.03+1.2*q)
        local high=at+sweep*(4.71+2.06*q)
        local edge=up*.82-horizontal*.39+axis*.46
        line(j,5,low,high,sweep,edge,2.33,1.68*(1-q)+.04,.04,
            rgb(88,9,185),rgb(255,144,253),.04+.96*q*q,8)
        line(j,6,low+up*.13,high+up*.09,sweep,edge,2.51,.82*(1-q)+.04,.03,
            rgb(255,253,241),rgb(148,229,255),.025+.975*q,8)
        line(j,7,at,at+edge*(3.51+q*1.16),sweep,edge,1.31,1.26*(1-q)+.04,.03,
            rgb(255,191,252),rgb(111,31,241),.1+.9*q,6)
    elseif j.lines then
        for i=5,7 do if j.lines[i] then j.lines[i].beam.Enabled=false end end
    end
    local step=math.pi*2/n
    for i=1,n do
        local a=j.yaw+step*i+.1
        local b=a+step*.88
        local h=(i%2==0 and 1.72 or .84)*lift
        local start=j.base+V(math.cos(a)*r,.21+h,math.sin(a)*r)
        local finish=j.base+V(math.cos(b)*r,.12+.17*lift,math.sin(b)*r)
        local v=V(-math.sin(a),.39*lift,math.cos(a))
        local w=V(-math.sin(b),-.31*lift,math.cos(b))
        line(j,i,start,finish,v,w,r*4/3*math.tan(step*.22),1.61*(1-t)+.14,.04,
            rgb(102,32,224),i%2==0 and rgb(108,220,255) or rgb(255,147,255),.12+.88*t*t,8)
    end
end

-- Bowed wave fronts follow the confirmed AUcs segment and rank-stable
-- half-widths. The wing tips never claim which units took damage.
function Ribbon.nightGale(j,t,row)
    local path=j.b-j.a
    local span=up:Cross(path)
    if span.Magnitude<.01 then return end
    local z,x=path.Unit,span.Unit
    local width=(row.area+(row.d-row.area)*t)/16
    local front=j.a+path*t
    local back=math.min(width*.48,path.Magnitude*t*.67)
    for i=1,2 do
        local side=x*(if i==1 then 1 else -1)
        local fold=math.sin(t*math.pi)
        local tip=front+side*width-z*back+up*(.8+1.35*t+2.4*fold)
        local c=side+.33*z+up*(.24+fold*.57)
        local d=side*.39-z+up*(.55+fold*.36)
        -- Doubled curved wings shear off behind the moving crest. Never
        -- connect the wave to the caster with long, straight side rails.
        local echo=front-z*math.min(3.46,back)+up*.17
        line(j,i,echo,tip-z*1.31,c+up*.42,d-up*.57,width*.56,1.65,.06,
            rgb(56,15,106),rgb(153,71,240),.24+.41*t,10)
        line(j,2+i,front,tip,c,d,width*.47,2.74,.075,
            rgb(66,12,148),rgb(241,91,255),.08+.16*t,10)
        if not touch.TouchEnabled and not quiet() then
            line(j,4+i,front+up*.4,tip+up*.26,c,d,width*.49,.89,.04,
                rgb(249,187,255),rgb(69,210,255),.1+.26*t,9)
        end
    end
end
-- A rolling, split crest folds down over the last section of the
-- actual trace. Keep the footprint open, with no persistent perimeter.
function Ribbon.breaker(j,t)
    if quiet() then Ribbon.release(j) return end
    local delta=j.b-j.a
    local right=up:Cross(delta).Unit
    local f=delta.Unit
    local height=math.sin(t*math.pi)
    local spread=1-(1-t)^3
    for i=1,2 do
        local side=right*(i==1 and 1 or -1)
        local a=j.b-up*2.11-f*(1.73+5.8*spread)
        local b=j.b+side*(2.3+11.7*spread)-f*(.22+2.6*t)+up*(height*4.23-2.32)
        local start=side+up*(1.87*height)+f
        local finish=side*.3-f-up*height
        line(j,i,a,b,start,finish,5.61,2.4*(1-t)+.24,.08,
            rgb(62,12,131),rgb(208,74,255),.07+.93*t*t,13)
        if not touch.TouchEnabled then
            line(j,2+i,a+up*.41,b+up*.26,start,finish,5.86,.78,.04,
                rgb(117,228,255),rgb(249,199,255),.13+.87*t*t,13)
            local pull=f*.63+side*.41+up
            local crest=j.b+side*(1.1+6.4*t)-f*3+up*(7.4*height+.62)
            line(j,4+i,a,crest,pull,-side+up*.62,4.6,1.74*(1-t)+.12,.028,
                rgb(163,47,249),rgb(241,143,255),.14+.86*t,11)
        end
    end
end
-- EC02 borrows only idle curves from this same capped pool.
Ribbon.ec02Curve=line
Ribbon.wolfLine=line
Ribbon.silkLine=line
return Ribbon
