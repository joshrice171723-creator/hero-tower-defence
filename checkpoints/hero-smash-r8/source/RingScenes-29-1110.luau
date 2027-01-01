-- Native art assembly. Rigid parts move about their physical pivots. All cues are local.
-- Only the simulation decides a hit, an attachment, a landing or an available route.
local RS=game:GetService("ReplicatedStorage")
local dimensions=require(RS.RingCommon.RingTextures)
local Scenes={}
local sin,cos,pi,abs,deg=math.sin,math.cos,math.pi,math.abs,math.deg
local sqrt,clamp,floor=math.sqrt,math.clamp,math.floor
local xy,at,rgb=Vector2.new,UDim2.fromOffset,Color3.fromRGB
local gold,ivory,turquoise,frost,rose=rgb(255,182,68),rgb(255,243,184),rgb(66,252,222),rgb(167,240,255),rgb(255,99,129)
local ember,red,sky=rgb(255,91,34),rgb(185,34,25),rgb(102,200,255)
local function pulse(t,speed) return .5+.5*sin(t*speed*2*pi) end
local function frame(self,name,z,color)
    local bar=self:frame(name,z)
    bar.BackgroundColor3=color
    bar.AnchorPoint=xy(.5,.5)
    bar.BackgroundTransparency=0
    return bar
end
local function setLine(bar,x,y,tx,ty,width)
    local a,b=tx-x,ty-y
    bar.Position=at((x+tx)*.5,(y+ty)*.5)
    bar.Size=at(math.max(1,sqrt(a*a+b*b)+1),width)
    bar.Rotation=deg(math.atan2(b,a))
end
local function shade(self,x,y,w,h,color,opacity,z)
    local e=self:flare("Aura",z or 4,x,y,w,color,opacity)
    e.Size=at(w,h)
    return e
end
local function spark(self,z,count,col)
    local a=table.create(count)
    for i=1,count do
        a[i]=self:flare("Flash",z,0,0,6+(i*17)%13,col,0)
    end
    return a
end
local function drift(self,count,col,vx,vy,z)
    local dots=spark(self,z or 2,count,col)
    return function(t)
        for i,dot in dots do
            local u=(t*.18+i*.617)%1
            local x=(i*611+vx*t+9*sin(i+t))%1672
            local y=(i*253+vy*t+11*cos(i*3+t))%941
            dot.Position=at(x,y)
            dot.ImageTransparency=1-.68*sin(pi*u)^2
        end
    end
end

-- Two concentric lit elements identify an object a strike can currently reach.
local function cue(self,col)
    local glow=self:flare("Aura",14,0,0,110,col,.5)
    local bezel=self:flare("Halo",15,0,0,76,ivory,1)
    local glint=self:flare("Flash",16,0,0,26,ivory,1)
    return function(mark,t,active,locked)
        local u=pulse(t,2)
        local c=if locked then turquoise else col
        local size=math.max(53,mark.pr*2)
        glow.Position=at(mark.px,mark.py)
        glow.Size=at(size*2.2,size*2.2)
        glow.ImageColor3=c
        glow.ImageTransparency=if active then .46-.24*u elseif locked then .49 else .87
        bezel.Position=glow.Position
        bezel.Size=at(size+8*u,size+8*u)
        bezel.Rotation=t*(if active then 77 else 21)
        bezel.ImageColor3=if locked then c else ivory
        bezel.ImageTransparency=if active then .06+.18*u elseif locked then .25 else .77
        glint.Position=at(mark.px+.47*size*cos(2*t),mark.py+.47*size*sin(2*t))
        glint.Size=at(16+21*u,16+21*u)
        glint.Visible=active
    end
end

local function chain(self,count,depth)
    local links={}
    local dark=rgb(48,26,22)
    for i=1,count do
        local body=self:flare("ChainLink",depth,0,0,22,dark,1)
        local edge=self:flare("ChainLink",depth+1,0,0,22,if i%2==1 then gold else rgb(162,91,52),1)
        links[i]={body,edge}
    end
    return function(x,y,bx,by,sag,flash)
        local a,b=bx-x,by-y
        local len=sqrt(a*a+b*b)/count
        for i,set in links do
            local u=(i-.5)/count
            local px,py=x+a*u,y+b*u+4*sag*u*(1-u)
            local angle=deg(math.atan2(b+4*sag*(1-2*u),a))
            local wid=if i%2==1 then 16 else 9
            local body,edge=set[1],set[2]
            body.Position=at(px,py)
            body.Size=at(len*1.6+4,wid+5)
            body.Rotation=angle
            edge.Position=at(px,py-1)
            edge.Size=at(len*1.6,wid)
            edge.Rotation=angle
            edge.ImageColor3=if flash then ivory elseif i%2==1 then rgb(198,122,58) else rgb(118,74,38)
        end
    end
end

function Scenes.train(self)
    local mail=self:paint("MailCar",8)
    local rail=self:paint("Trestle",7)
    local brake=cue(self,gold)
    local left,right=chain(self,12,4),chain(self,14,4)
    local hanging={}
    for k,r in {{596,434,558,506},{661,424,606,526},{842,467,817,574},{898,505,850,602}} do
        local run=chain(self,8,4)
        hanging[k]=function(d) run(r[1],r[2]+d,r[3],r[4]+d,1,false) end
    end
    local sparks=spark(self,12,18,gold)
    local plume=drift(self,18,ivory,-96,-41,3)
    local lamp=shade(self,1563,563,180,92,gold,.56,10)
    return function(f,t)
        local d=f.drop
        mail.Position=at(517,216+d)
        rail.Position=at(510,469+d)
        local warn=f.brakeOpen and pulse(t,4)>.54
        left(454,325,542,379+d,16+.04*d,warn)
        right(967,499+d,1064,596,23+.04*d,warn)
        for _,fn in hanging do fn(d) end
        brake(f.wheel,t,f.brakeOpen,f.braked)
        lamp.ImageTransparency=.34+.12*pulse(t,2)
        plume(t)
        for i,star in sparks do
            local leftSide=i%2==0
            local u=(t*1.35+i*.229)%1
            star.Visible=f.brakeOpen or (f.phase>=4 and f.phase<5 and not f.braked)
            if star.Visible then
                local x=if leftSide then 454+88*u else 1064-97*u
                local y=if leftSide then 325+54*u else 596-97*u
                star.Position=at(x+9*sin(i*37+t*15),y+d*u+15*sin(pi*u)+8*sin(i))
                star.ImageTransparency=1-sin(pi*u)
            end
        end
    end
end

function Scenes.ice(self)
    local ball=self:hinge("Snowglass",8,463.5,441)
    local center=self:flare("Aura",9,0,0,134,gold,.26)
    local aura=self:flare("Aura",6,0,0,292,frost,.4)
    local light=self:flare("Flash",12,0,0,84,ivory,.49)
    local ice=drift(self,21,frost,17,26,3)
    local powder=spark(self,11,13,frost)
    local edges=self.map.floor[1].points
    local distances={0}
    for i=2,#edges do
        local a,b=edges[i-1],edges[i]
        distances[i]=distances[i-1]+sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
    end
    return function(f,t)
        local b=f.ball
        local dist=0
        for k=1,#edges-1 do
            local a,q=edges[k],edges[k+1]
            if b.px>=a[1] and b.px<=q[1] then
                dist=distances[k]+(distances[k+1]-distances[k])*(b.px-a[1])/(q[1]-a[1])
                break
            end
        end
        ball(b.px,b.py,dist/b.pr)
        local u=pulse(t,1.7)
        center.Position=at(b.px,b.py)
        center.ImageColor3=if f.reverseAllowed then gold else frost
        center.ImageTransparency=.75-.38*u
        light.Position=center.Position
        light.ImageTransparency=.83-.42*u
        aura.Position=center.Position
        aura.ImageTransparency=.68-.19*u
        ice(t)
        for i,star in powder do
            local life=(t*1.9+i*.61)%1
            star.Position=at(b.px-b.dir*(73+112*life),b.py+67-99*life+22*cos(2*i))
            star.ImageTransparency=1-.83*sin(pi*life)
        end
    end
end

function Scenes.hook(self)
    local hook=self:hinge("CatchHook",8,729,662)
    local cord=frame(self,"Braid",6,gold)
    local fiber=frame(self,"Gold thread",7,ivory)
    local lamp=shade(self,0,0,273,273,rose,.63,5)
    local clasp=self:flare("Halo",11,0,0,104,ivory,.34)
    local focus=self:flare("Flash",11,0,0,48,ivory,.82)
    local dust=drift(self,27,ivory,4,-13,3)
    local arc=spark(self,4,17,rose)
    for i,o in arc do
        local a=(i-9)/8*self.map.parts.maxAngle
        o.Position=at(832+689*sin(a),689*cos(a))
        o.Size=at(10,10)
    end
    return function(f,t,state)
        local x,y,a=f.hook.px,f.hook.py,-f.angle
        local fastened=state.hookSlot and state.hookSlot>0
        local endX,endY=x+33*cos(a)+197*sin(a),y+33*sin(a)-197*cos(a)
        setLine(cord,832,-2,endX,endY,5)
        setLine(fiber,833,-2,endX+1,endY,1.5)
        hook(x,y,a)
        local power=abs(sin(2*pi*t/6))^4
        clasp.Position=at(x,y)
        clasp.ImageColor3=if fastened then turquoise else ivory
        clasp.ImageTransparency=if fastened then .02 else .68-.45*power
        clasp.Rotation=53*t
        lamp.Position=at(x,y)
        lamp.ImageTransparency=.62-.22*power
        focus.Position=at(x-10,y+37)
        focus.ImageTransparency=.53-.42*pulse(t,2)
        for i,o in arc do o.ImageTransparency=.8-.18*pulse(t-i*.067,1.3) end
        dust(t)
    end
end

function Scenes.mine(self)
    local dials={self:flare("Drain",12,0,0,116),self:flare("Drain",12,0,0,116)}
    local marks={cue(self,gold),cue(self,gold)}
    local liquid={self:paint("Magma1",7),self:paint("Magma2",7)}
    local deep=frame(self,"Molten rock",6,rgb(150,25,12))
    deep.Size=at(1672,573)
    local heat=shade(self,836,0,1920,218,ember,.49,8)
    local bubbles=spark(self,10,28,ivory)
    local flags={}
    for i=1,21 do
        local bar=frame(self,"High water",5,gold)
        bar.Size=at(51,3)
        flags[i]=bar
    end
    local lamps={}
    for i,p in {{588,775},{925,775},{1379,625},{130,402},{1529,401},{308,87},{1530,170}} do
        lamps[i]=self:flare("Aura",9,p[1],p[2],131,gold,.6)
    end
    return function(f,t)
        for i,mark in f.valves do
            local wheel=dials[i]
            wheel.Position=at(mark.px,mark.py)
            wheel.Rotation=if f.drained then 85 else 0
            marks[i](mark,t,f.drainOpen,f.drained)
        end
        local y=f.lavaPx
        local alarm=f.phase>=4 and f.phase<10
        local cap=if f.drained then 600 else 379
        for i,bar in flags do
            bar.Visible=alarm and y>cap+12
            if bar.Visible then
                bar.Position=at(i*80-43,cap)
                bar.BackgroundTransparency=.62-.35*pulse(t,1.7)
            end
        end
        for i,light in lamps do
            light.ImageTransparency=if alarm then .87-.79*pulse(t-.13*i,1.6) else .83
        end
        deep.Position=at(836,y+292)
        for i,p in liquid do p.Position=at((i-1)*836,y-174) end
        heat.Position=at(836,y)
        heat.ImageTransparency=.66-.11*pulse(t,1.6)
        for i,dot in bubbles do
            local life=(t*.86+i*.613)%1
            dot.Position=at((i*137+28*sin(life*pi+i))%1672,y+12-life*(58+(i*49)%94))
            dot.ImageTransparency=1-.95*sin(pi*life)
        end
    end
end

function Scenes.ink(self)
    -- Clip the wet stroke by the precise active contact, preserving every bristle mark.
    local names={[3]="PoolInk",[4]="CrossInk",[5]="HighInk"}
    local rows={}
    for j=3,5 do
        local region=self:frame("Wet stroke "..j,5)
        region.ClipsDescendants=true
        local art=self:paint(names[j],6,region)
        rows[j]={region=region,art=art,rec=dimensions[names[j]],flecks=spark(self,10,8,red)}
    end
    local shadeRing={cue(self,gold),cue(self,gold)}
    local brush,brushSprite=self:hinge("Calligrapher",12,438,363)
    local tassel,tasselSprite=self:hinge("Tassel",11,438,363)
    local drip=self:flare("Aura",13,0,0,76,red,.49)
    local dust=drift(self,11,red,-18,16,3)
    return function(f,t)
        dust(t)
        for i,r in f.rings do shadeRing[i](r,t,f.inkReady,not f.inkReady and f.inkSide==i) end
        local tip
        for j=3,5 do
            local entry=rows[j]
            local active=f.active[j]
            entry.region.Visible=active
            local pts=f.pixels[j]
            if active then
                local rec=entry.rec
                local begin=pts[1]
                local finish=pts[#pts]
                local lo,hi=rec[3],rec[3]+rec[1]
                if f.ink[j]<1 then
                    if f.inkReverse[j] then
                        lo=math.max(lo,begin[1]-4)
                        tip=begin
                    else
                        hi=math.min(hi,finish[1]+4)
                        tip=finish
                    end
                end
                entry.region.Position=at(lo,rec[4])
                entry.region.Size=at(math.max(1,hi-lo),rec[2])
                entry.art.Position=at(rec[3]-lo,0)
                entry.art.ImageTransparency=f.drying[j]*.53
            end
            for i,o in entry.flecks do
                o.Visible=active and f.drying[j]>0
                if o.Visible then
                    local p=pts[(i-1)%#pts+1]
                    local u=(f.drying[j]+i*.62)%1
                    o.Position=at(p[1]+14*sin(i+u),p[2]+10-u*71)
                    o.ImageTransparency=1-sin(pi*u)
                end
            end
        end
        if f.inkAge>=0 and f.inkAge<.8 then
            local p=f.rings[f.inkSide]
            tip={p.px,p.py}
        end
        local idle=f.inkReady
        local x,y,angle=474+10*cos(t*1.5),215+9*sin(2*t),.32
        if tip then
            x,y=tip[1],tip[2]
            angle=if x<459 then 1.37 else .22+.09*sin(t*6)
        end
        local show=idle or tip~=nil
        brushSprite.Visible=show
        tasselSprite.Visible=show
        drip.Visible=show
        if show then
            brush(x,y,angle)
            tassel(x,y,angle)
            drip.Position=at(x,y)
        end
    end
end

function Scenes.sword(self)
    local handle=self:hinge("SwordHilt",7,838,367)
    local blade=self:hinge("SwordBlade",7,838,367)
    local ribbons=self:hinge("Silk",6,838,367)
    local bearing=self:paint("Bearing",9)
    local gem=self:flare("Aura",10,838,367,129,sky,.5)
    local glint=self:flare("Flash",12,838,367,62,ivory,.58)
    local motes=spark(self,9,16,ivory)
    local petals=drift(self,14,ivory,-19,33,2)
    return function(f,t)
        local a=f.angle
        handle(838,367,a)
        blade(838,367,a)
        ribbons(838,367,a)
        local balance=f.tilt or 0
        bearing.Rotation=balance*1.3
        gem.ImageTransparency=.85-.43*abs(balance)/9
        glint.Position=at(838+balance*3,350+5*sin(4*t))
        glint.ImageTransparency=.73-.32*pulse(t,1.1)
        petals(t)
        local pts=f.pixels[1]
        for i,o in motes do
            local k=i%(#pts-1)+1
            local p,q=pts[k],pts[k+1]
            local u=(i*.637+t*balance*.037)%1
            o.Position=at(p[1]+u*(q[1]-p[1]),p[2]+u*(q[2]-p[2])-4-10*sin(pi*u))
            o.ImageTransparency=1-sin(pi*u)*(.22+.063*abs(balance))
        end
    end
end

function Scenes.wheel(self)
    local wheel=self:hinge("MidwayWheel",4,570,380)
    local cabins={}
    for j=1,4 do
        local p=self:paint("Gondola",8)
        p.AnchorPoint=xy(.5,0)
        cabins[j]=p
    end
    local star=cue(self,gold)
    local peak=self:flare("Flash",10,1287,240,116,gold,.55)
    local heart=self:flare("Aura",7,570,380,189,turquoise,.49)
    local lights=spark(self,6,24,ivory)
    local fireworks={}
    for i,p in {{117,131},{1276,101},{1545,275},{1077,323},{1028,164}} do
        fireworks[i]=self:flare("Aura",3,p[1],p[2],if i==2 then 350 else 170,if i%2==1 then rose else gold,.42)
    end
    return function(f,t)
        wheel(570,380,f.rotation)
        for j,p in cabins do
            local a,b=f.pixels[j][1],f.pixels[j][2]
            p.Size=at(b[1]-a[1]+13,111)
            p.Position=at((a[1]+b[1])*.5,a[2]-20)
        end
        star(f.star,t,f.starReady,f.reverseCue)
        peak.ImageTransparency=.8-.49*pulse(t,1.3)
        heart.ImageTransparency=.69-.2*pulse(t,1)
        for k,o in lights do
            local a=k*pi/12+f.rotation
            local power=pulse(t*1.6+(if f.reverseCue or f.reversing then k else -k)/12,1)
            local size=if f.reverseCue then 32 else 19
            o.Position=at(570+326*cos(a),380+326*sin(a))
            o.Size=at(size*power,size*power)
            o.ImageColor3=if f.reversing or f.reverseCue then turquoise else ivory
            o.ImageTransparency=1-.9*power
        end
        for i,o in fireworks do o.ImageTransparency=.94-.51*pulse(t+i*.38,.57)^7 end
    end
end


function Scenes.city(self)
    local portals={cue(self,gold),cue(self,turquoise)}
    local lights={self:flare("Flash",10,850,396,56,gold,.6),self:flare("Flash",10,943,240,53,turquoise,.6)}
    local rain={}
    for i=1,32 do
        local streak=frame(self,"Rain",3,if i%2==1 then frost else ivory)
        streak.BackgroundTransparency=.71+(i%5)*.047
        streak.Size=at(1,11+(i*41)%24)
        streak.Rotation=4
        rain[i]=streak
    end
    local trail=spark(self,8,16,frost)
    local path=shade(self,895,312,88,380,turquoise,.46,6)
    path.Rotation=27
    local bridge=shade(self,0,0,75,408,frost,.32,7)
    return function(f,t,state)
        local to=state.gateExit
        for i,g in f.gates do
            portals[i](g,t,not to,to==i)
            lights[i].ImageTransparency=.75-.4*pulse(t+i*.5,1.5)
        end
        path.ImageTransparency=if to then .42 else .85
        bridge.Visible=to~=nil
        if to then
            local p=f.landings[to]
            bridge.Position=at(p.px,305)
            bridge.ImageColor3=if to==1 then gold else turquoise
        end
        for i,d in rain do
            local v=(i*17+t*(.46+.021*(i%6)))%1
            local x=(i*523+42-56*v)%1672
            local down=x<893
            d.Position=at(x,if down then 976*v-12 else 950-976*v)
            d.Rotation=if down then 4 else -4
        end
        for i,o in trail do
            local u=(i*.618+t*(if to then 1.7 else .38))%1
            if to==1 or (not to and i%2==1) then u=1-u end
            o.Position=at(850+93*u+sin(t*4+i)*17*sin(pi*u),397-162*u)
            o.ImageTransparency=1-(if to then .85 else .38)*sin(pi*u)
            o.ImageColor3=gold:Lerp(turquoise,u)
        end
    end
end

function Scenes.titan(self)
    -- Seven independently articulated bones. The final bone is pinned to the hip.
    -- Source rectangles overlap at each joint so the flora follows the contact ridge.
    local trace=self.map.floor[1].points
    local segments={}
    for i=1,#trace-1 do
        local a,b=trace[i],trace[i+1]
        local start=if i==1 then 15 else a[1]-9
        local finish=if i==#trace-1 then 543 else b[1]+16
        local tex=self:paint("Tail",4+i)
        tex.AnchorPoint=xy(.5,.5)
        tex.Size=at(finish-start,332)
        local factor=self.factor
        local offset=math.floor((start-15)/factor)
        tex.ImageRectOffset=xy(offset,0)
        tex.ImageRectSize=xy(math.ceil((finish-15)/factor)-offset,math.ceil(332/factor))
        segments[i]={image=tex,dx=(start+finish)/2-b[1],dy=554-b[2],
            rest=math.atan2(b[2]-a[2],b[1]-a[1])}
    end
    local rootFlash=shade(self,461,443,119,81,ivory,.23,12)
    local light=self:flare("Aura",13,32,623,178,turquoise,.4)
    local ripple=spark(self,14,18,turquoise)
    local seed=drift(self,20,ivory,33,-23,3)
    local wind=spark(self,15,17,frost)
    return function(f,t)
        local p=f.pixels[1]
        for i,joint in segments do
            local a,b=p[i],p[i+1]
            local angle=math.atan2(b[2]-a[2],b[1]-a[1])-joint.rest
            local c,s=cos(angle),sin(angle)
            joint.image.Rotation=deg(angle)
            joint.image.Position=at(b[1]+joint.dx*c-joint.dy*s,b[2]+joint.dx*s+joint.dy*c)
        end
        rootFlash.ImageTransparency=.88-.16*pulse(t,.46)
        seed(t)
        light.Position=at(f.tail.px+11,f.tail.py)
        light.ImageTransparency=if f.flick then .15 elseif f.ripple then .76-.44*f.ripple else .75
        for i,o in ripple do
            local u=(i-1)/#ripple*(#p-1)
            local k=math.floor(u)+1
            local q,b=p[k],p[k+1]
            local v=u%1
            o.Position=at(q[1]+(b[1]-q[1])*v,q[2]+(b[2]-q[2])*v-2)
            local strength=if f.ripple then clamp(1-abs((1-i/#ripple)-f.ripple)*5,0,1) else 0
            local width=8+35*strength
            o.Size=at(width,width)
            o.ImageTransparency=1-.8*math.max(strength,f.lift*.55)
        end
        for i,o in wind do
            o.Visible=f.phase>6.23 and f.phase<7.35
            if o.Visible then
                local u=clamp((f.phase-6.23-i*.016)*1.2,0,1)
                o.Position=at(f.tail.px+i*12+u*320,f.tail.py-200*u+31*sin(i))
                o.ImageTransparency=1-sin(pi*u)
            end
        end
    end
end

function Scenes.scarab(self)
    local wings={self:hinge("WestWing",8,167,533),(self:hinge("EastWing",8,1507,533))}
    local lights={cue(self,turquoise),cue(self,turquoise)}
    local disks={}
    for i,b in self.map.parts.bumpers do
        local ring=self:flare("Halo",8,b[1],b[2],b[3]*2,turquoise,.52)
        local glow=self:flare("Aura",6,b[1],b[2],b[3]*2.8,turquoise,.23)
        local glint=self:flare("Flash",10,b[1],b[2]-72,69,ivory,.57)
        disks[i]={ring,glow,glint}
    end
    local bubbles=drift(self,24,turquoise,4,-38,4)
    local discharge={spark(self,13,11,turquoise),spark(self,13,11,turquoise)}
    return function(f,t)
        bubbles(t)
        local hit=false
        for i,flip in f.flips do
            local pivot=f.pivots[i]
            local sign=if i==1 then 1 else -1
            wings[i](pivot.px,pivot.py,flip.angle)
            lights[i](pivot,t,flip.ready or flip.age<.45,flip.fire)
            local pts=f.pixels[2+i]
            local p=pts[if i==1 then #pts else 1]
            for k,star in discharge[i] do
                star.Visible=flip.age<1.12 and flip.age>=0
                if star.Visible then
                    local amount=clamp((flip.age-.42)*1.55,0,1)
                    if amount==0 then
                        local u=(k/11+flip.age*1.4)*2*pi
                        star.Position=at(pivot.px+43*cos(u),pivot.py+43*sin(u))
                        star.ImageTransparency=.7-.6*clamp(flip.age/.45,0,1)
                    else
                        star.Position=at(p[1]-sign*k*14+sign*amount*38,p[2]+15*sin(k)-amount*(45+k*15))
                        star.ImageTransparency=.17+.8*amount
                    end
                end
            end
            hit=hit or flip.fire
        end
        for i,o in disks do
            o[1].Rotation=(if i==2 then -1 else 1)*t*12
            o[1].ImageTransparency=if hit then .21 else .68
            o[2].ImageTransparency=.83-.19*pulse(t+.25*i,.8)
            o[3].ImageTransparency=.96-.8*pulse(t+.4*i,.47)^5
        end
    end
end

return table.freeze(Scenes)

