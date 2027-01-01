-- Eclipse Ring VFX
-- Render highlights from authoritative contact events. No effect creates a hitbox.
local Stage=require(game.ReplicatedStorage.RingCommon.RingStage)
local Kits=require(game.ReplicatedStorage.RingCommon.RingKits)
local Gui=game:GetService("GuiService")
local options=script.Parent
local function reducedFlashes()
    return Gui.ReducedMotionEnabled or options:GetAttribute("ReducedFlashes")==true
end
local function shakeEnabled()
    return not Gui.ReducedMotionEnabled and options:GetAttribute("ScreenShake")~=false
end
local SFX=require(script.Parent.Parent.ReelSound).SFX
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local C=Color3.fromRGB
local white,gold=C(255,251,230),C(255,193,62)
local palette={C(255,78,77),C(64,211,255)}
local pi=math.pi
local FX={}
FX.__index=FX
local function make(parent,name,color,size,pos,shape)
    local p=Instance.new("Part")
    p.Name=name
    p.Color,p.Material=color,Enum.Material.Neon
    p.Anchored,p.Locked,p.CastShadow=true,true,false
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    p.Shape=shape or Enum.PartType.Block
    p.Transparency=1
    p.Size,p.CFrame=size,pos
    p.Parent=parent
    return p
end
local function beam(base,color)
    local a=Instance.new("Attachment")
    a.Parent=base
    local b=a:Clone()
    b.Parent=base
    local strip=Instance.new("Beam")
    strip.FaceCamera=true
    strip.LightEmission=.69
    strip.LightInfluence=0
    strip.Segments=14
    strip.Attachment0=a
    strip.Attachment1=b
    strip.Color=ColorSequence.new(color,white)
    strip.Enabled=false
    strip.Parent=base
    return {a=a,b=b,beam=strip}
end
local function arc(link,x,y,z,rx,ry,lo,hi,width,alpha)
    if width<=.001 then link.beam.Enabled=false return end
    local function anchor(a,s)
        local c,d=math.cos(s),math.sin(s)
        local axis=V(-rx*d,ry*c,0)
        a.WorldCFrame=CFrame.fromMatrix(V(x+c*rx,y+d*ry,z),axis.Unit,V(-axis.Y,axis.X,0).Unit)
        return axis.Magnitude
    end
    local k=4*math.tan((hi-lo)/4)/3
    local b=link.beam
    b.CurveSize0=k*anchor(link.a,lo)
    b.CurveSize1=k*anchor(link.b,hi)
    b.Width0,b.Width1=width*.15,width
    b.Transparency=NumberSequence.new(math.clamp(alpha or 0,0,1))
    b.Enabled=true
end
-- A fixed budget per fighter. Every outline and trail uses one of these
-- client-only, non-queryable strokes. A single caster can have at most
-- three path heads. Twin spells mirror the two halves of the same crest.
local function rgb24(n)
    return C(math.floor(n/65536),math.floor(n/256)%256,n%256)
end
local function line(f,x,y,u,v,w,color,opacity)
    local dx,dy=u-x,v-y
    local length=math.sqrt(dx*dx+dy*dy)
    if length<.015 or opacity<.025 or f.used>=60 then return end
    f.used+=1
    local b=f.ink[f.used]
    if not b then
        b=make(f.holder.Parent,"Air stroke",color,V(.1,.1,.08),F())
        f.ink[f.used]=b
    end
    b.Size=V(length+w*.27,w,.08)
    b.Color=color
    b.Transparency=1-math.clamp(opacity,0,1)
    b.CFrame=F((x+u)*.5,(y+v)*.5,4.2+.004*f.used)*R(0,0,math.atan2(dy,dx))
end
local function crest(f,a,x,y,size,angle,side,alpha,half)
    local c,d=math.cos(angle)*size/8,math.sin(angle)*size/8
    local function stroke(path,flip,k)
        local px,py
        for j=1,#path,2 do
            local dx,dy=path[j]*flip,path[j+1]
            local u,v=x+c*dx-d*dy,y+d*dx+c*dy
            if px then
                line(f,px,py,u,v,math.max(.105,size*(k==1 and .092 or .06)),
                    if k==1 then f.edge else f.core,alpha)
            end
            px,py=u,v
        end
    end
    for k,path in a.paths do
        stroke(path,side,k)
        if not half then
            local single=a.glyph=="pinch" or a.glyph=="wings" or a.glyph=="wingsun" or a.glyph=="jaws" or a.glyph=="roots" or a.glyph=="hands" or a.glyph=="mirror" or a.glyph=="tide"
            if not single then stroke(path,-side,k) end
        end
    end
end
-- Attack ornaments live in tangent space. The last sample is always the
-- damaging point. Neither a fin, ember nor a trailing strand extends the sweep.
-- Dimensions below are local design coordinates, scaled to the projectile width.
local marks={
    -- Flights. The outer contour stays legible with reduced motion.
    Emoo={{-11,0,-3,4,0,8,2,3,8,0,2,-3,0,-7,-3,-3,-11,0},{-14,3,-3,0,6,0,-3,-1,-11,-4}},
    E00A={{-15,0,7,0,-3,4,-.5,0,-3,-4,7,0},{-15,3,-10,0,-15,-3}},
    Hamg={{-8,0,-3,5,9,0,-3,-5,-8,0},{-3,5,-1,0,-3,-5,.5,-.4,9,0},{-10,2,-6,6}},
    HC30={{-13,0,-2,4,-5,.3,8,1,-5,-5,-2,-1,-13,0},{-6,1,1,2,-2,0,6,.6}},
    H00U={{-10,-1,-7,4,-1,6,4,4,6,1,4,-4,0,-6,-6,-4,-10,-1},{-12,-4,-4,-3,2,0,1,3,-2,3,-3,.5}},
    EC01={{-6,0,-4,5,1,6,6,3,6,-2,2,-6,-4,-5,-6,0},{-3,3,3,-3,2,2,-2,-2},{-4,4,-8,7,-11,6,-9,9}},
    EC02={{-12,-2,-4,1,-8,6,1,3,8,0,2,-2,-2,-6,-3,-2,-12,-2},{-9,-1,4,0,-4,3},{-6,-1,-10,-6}},
    H00S={{-13,6,-8,1,5,0,-8,-1,-13,-6,-3,-3,8,0,-3,3,-13,6},{-6,0,7,0}},
    EC34={{-11,0,8,0,-1,3,-6,7,-5,2,-1,0,-6,-2,-7,-6,-2,-3,8,0},{-13,3,-9,0,-14,-3}},
    HC33={{-12,7,-5,1,6,0,-5,-1,-12,-7,-3,-5,7,0,-3,5,-12,7},{-9,5,-1,2,7,0,-1,-2,-9,-5}},
    EC14={{-11,6,-6,-3,-2,-6,7,0,1,1,-4,6,-5,2,-11,6},{-8,1,-4,-2,3,0},{-4,3,0,2}},
    Ulic={{-12,-2,0,-2,5,0,6,4,2,7,-4,6,-7,2,0,4,2,2,0,0,-12,-2},{-8,-4,-6,0,-4,-4}},
    E00C={{-9,0,-2,5,4,4,8,0,4,-4,-2,-5,-9,0},{-9,0,5,0,-1,3,-1,-3,5,0},{-6,-3,-6,3}},
    UC07={{-6,6,0,6,5,3,6,-1,3,-5,-1,-7,-7,-6,-1,-3,1,1,-2,4,-6,6},{-8,1,-3,1,-6,-1,-5,3}},
    U008={{-9,0,-11,4,-3,2,-6,6,7,0,-6,-6,-3,-2,-11,-4,-9,0},{-7,0,6,0,-1,2,-1,-2,6,0}},
    OC04={{-8,0,-3,6,2,5,6,0,2,-5,-3,-6,-8,0},{-8,0,-1,2,5,0,-1,-2,-8,0},{-2,3,0,-2}},
    HC08={{-13,0,8,0,0,2,-2,0,0,-2,8,0},{-13,4,-9,0,-13,-4},{-9,4,-6,0,-9,-4}},
    UC28={{-12,0,-8,2,10,0,-8,-2,-12,0},{-8,0,6,0},{-13,3,-8,0,-10,-3,-15,-3}},
    O009={{-8,2,0,4,7,0,0,-4,-8,-2,-11,-5,-8,0,-11,5,-8,2},{-10,0,5,0,0,2,-1,-2},{-13,2,-18,0,-13,-2}},
    O00C={{-12,1,8,1,8,-1,-12,-1},{-2,5,3,0,-2,-5},{-7,4,-3,0,-7,-4}},
    OC32={{-8,0,-4,5,0,2,4,5,8,0,3,-4,0,-2,-4,-5,-8,0},{-1,1,-1,7,2,3,0,-6,-2,-3,1,0}},
    -- Sweeps. Keep the grip clear. A short contour accents the leading edge.
    OC27={{-5,4,0,5,4,3,4,-3,0,-5,-5,-4},{-2,4,-2,-4}},
    Hmkg={{-1,6,4,3,5,0,4,-3,-1,-6},{-3,4,1,0,-3,-4}},
    H00P={{-11,1,4,0,0,4,-6,6,-4,3,-10,4},{-8,0,3,0}},
    O00A={{-10,-2,4,0,0,4,-4,5,-3,1},{-7,-1,-1,0,-7,3}},
    HC10={{-10,4,-5,4,-1,1,1,2,5,0,-2,-3,-4,-2,-10,-5},{-7,0,-1,1,4,0}},
    HC23={{-5,4,-2,5,2,3,4,0,2,-3,-2,-5,-5,-4},{-3,2,0,0,-3,-2}},
    Edem={{-10,5,-4,4,2,1,4,-2,3,-4,-1,-4},{-8,2,-3,1,1,-1}},
    H00R={{-10,-2,1,-1,5,3},{-5,-1,-6,3,-8,5},{0,0,-1,5}},
    E00D={{-9,1,-4,4,2,3,6,0,1,-3,-6,-3,-9,1},{-5,0,3,0}},
    EC29={{-8,6,-1,2,4,-3},{-7,-5,-2,-2,3,4}},
    EC11={{-9,5,-6,2,-3,4,4,0,-3,-4,-6,-2,-9,-5},{-5,0,2,0}},
    E00B={{-3,6,0,3,2,4,4,2,4,-2,1,-4,0,-3,-4,-5},{-4,1,2,0}},
    HC06={{-6,0,0,4,5,0,0,-4,-6,0},{-1,6,-1,-6}},
    HC24={{-9,-2,-4,-2,0,2,3,5,4,0,0,-4},{-7,0,1,0}},
    OC25={{-9,-4,-5,-3,-4,1,0,3,5,0,-1,-3,-4,-3},{-5,0,3,0}},
    HC22={{-11,0,-2,3,5,0,-2,-3,-11,0},{-4,0,5,0}},
    UC31={{-12,-1,4,0,1,4,-3,6,-9,5,-4,3,-3,1},{-9,0,3,0}},
    OC26={{-6,4,0,5,4,2,4,-2,0,-5,-6,-4},{-4,2,1,2,1,-2,-4,-2}},
    Otch={{-8,5,-3,5,2,2,5,0,-1,1,-8,5},{-8,-4,-3,-4,3,-1}},
    UC00={{-4,5,1,5,4,2,4,-2,1,-5,-4,-5},{-6,0,2,0}},
    O00D={{-9,0,-2,4,3,3,5,0,3,-3,-2,-4,-9,0},{-5,3,1,-1,-5,-3}},
    Udre={{-6,6,0,6,5,2,5,-2,0,-6,-6,-6,-1,-3,1,0,-1,3,-6,6}},
    UC13={{-11,0,-6,3,-2,0,-6,-3,-11,0},{-5,0,0,4,5,0,0,-4,-5,0}},
    OC35={{-9,2,6,0,-9,-2},{-4,4,-4,-4}},
    U006={{-9,2,-3,5,2,3,4,0,2,-3,-3,-4,-9,-3},{-3,2,0,0,-4,-1}},
    OC03={{-9,4,4,-3,0,-4},{-9,-4,4,3,0,4}},
    UC09={{-9,4,1,4,4,1,4,-2,1,-4,-9,-4},{-5,2,2,0,-5,-2}},
    EC36={{-9,5,0,4,4,2},{-7,1,1,0,4,-2},{-9,-3,1,-5}},
    U005={{-7,5,-1,4,4,0,-1,-4,-7,-5},{-5,2,0,0,-5,-2}},
}
local hammerMark={{-12,0,3,0,3,6,-1,6,-2,3,-2,-3,-1,-6,3,-6,3,0},{-10,1,-3,1,-3,-1,-10,-1},{0,3,0,-3}}
local function nib(b,x,y,a,path,fade,quiet,hammer,u)
    local outline=if hammer then hammerMark else marks[b.code]
    if not outline or b.used>51 then return end
    local melee=(path.frames or 0)>0
    local scale=if melee then .154 else if hammer then .252 else .20+path.width*.07
    if not quiet then
        if hammer then a+=u*pi*2
        elseif b.code=="OC32" or b.code=="EC01" or b.code=="H00U" then a+=u*pi*1.3 end
    end
    local c,d=math.cos(a)*scale,math.sin(a)*scale
    local w=if melee then .235 else .29
    for j,outlinePath in outline do
        if quiet and j>1 then break end
        local alpha=(if j==1 then .96 else .85)*fade
        local color=if j==1 then b.edge else b.core
        local px,py
        for k=1,#outlinePath,2 do
            local off,high=outlinePath[k],outlinePath[k+1]
            local tx,ty=x+c*off-d*high,y+d*off+c*high
            if px then line(b,px,py,tx,ty,if j==1 then w else w*.78,color,alpha) end
            px,py=tx,ty
        end
    end
end
-- Flight traces are driven by the same five knots as the hit sweep. Projectiles
-- use interpolated simulation time. No animation callback ever selects a target.
local function armInk(f,code)
    local b=f.strokeInk
    if not b then
        b={holder=f.holder,ink={},used=0}
        f.strokeInk=b
    end
    if b.code~=code then
        local glyph=Kits.air[code]
        b.code,b.edge,b.core,b.glyph=code,rgb24(glyph.tone),rgb24(glyph.light),glyph
        b.release,b.contact,b.tech,b.stop=nil,nil,nil,nil
    end
    return b
end
function FX:strokeEvent(e,p,t)
    local f=self.slots[e.slot]
    if not f or not p or not p.cooldownsOnly or not Kits.strokes[p.code] then return false end
    local b=armInk(f,p.code)
    if e.kind=="swing" and e.stroke then
        b.release,b.started,b.endFrame,b.ended=e,t,nil,nil
        return true
    elseif e.kind=="technique" then
        b.tech,b.techAt=e,t
        return true
    elseif e.kind=="hit" or e.kind=="block" then
        if b.release and e.key=="secondary" and b.release.parentId==e.parentId then
            -- End the sweep where the weapon stopped, including a parry.
            b.endFrame,b.ended=e.tick-b.release.tick,t
            b.anchorX,b.anchorY=p.x,p.y+4*(p.gravity or 1)
        end
        if e.kind=="hit" and e.prize then b.contact,b.at=e,t end
    elseif e.stroke and (e.kind=="shot" or e.kind=="stop") then
        if e.kind=="stop" and e.result~="cancelled" then
            b.stop,b.stopAt=e,t
        end
        return true
    end
    if e.key=="extra1" then
        local m=Kits.smashDeck(p.code).extraSkills[1]
        if m and m.technique and (e.kind=="cast" or e.kind=="windup") then return true end
    end
    return false
end
-- Leading contours
local function strokeTrace(b,path,x,y,dx,dy,reach,g,u0,u1,fade,warning,quiet)
    local blade=(path.frames or 0)>0
    local count=if warning then 10 elseif quiet then 7 elseif blade then 16 else 9
    local px,py=Kits.strokeXY(path,u0,x,y,dx,dy,reach,g)
    local angle=math.atan2(dy,dx)
    local lx,ly
    local scale=math.min(.8,.19+path.width*.36)
    local offset=if path.beat=="cross" or path.beat=="hook" then -1 else 1
    for j=1,count do
        local w=j/count
        local u=u0+(u1-u0)*w
        local tx,ty=Kits.strokeXY(path,u,x,y,dx,dy,reach,g)
        local vx,vy=tx-px,ty-py
        local distance=math.sqrt(vx*vx+vy*vy)
        if warning then
            line(b,px,py,px+vx*.63,py+vy*.63,.155,b.core,fade*(.48+.38*w))
        elseif distance>.008 then
            -- A short bright spine runs just inside the curved edge. Let the
            -- ends come to points so a heavy never hides its owner's grip.
            local flow=math.sin(w*2.77)
            local tail=(.1+.9*w)*fade
            local width=scale*(.14+flow*.86)
            line(b,px,py,tx,ty,width,b.edge,.9*tail)
            if not quiet and w>.31 then
                local side=offset*width*(if blade then .78 else .38)/distance
                local a,d=tx-vy*side,ty+vx*side
                if lx then line(b,lx,ly,a,d,.085+width*.20,b.core,fade*(.22+.78*w)) end
                lx,ly=a,d
            end
        end
        if distance>.008 then angle=math.atan2(vy,vx) end
        px,py=tx,ty
    end
    return px,py,angle
end

local function skillOutline(b,id,x,y,tx,ty,r,g,alpha)
    if id=="guard" then
        -- Interrupted gold rim, inner crest, and the two folds of the flag.
        local ox,oy=x-r,y
        for j=1,24 do
            local theta=pi-j*pi/12
            local a,d=x+r*math.cos(theta),y+g*r*math.sin(theta)
            if j%6~=0 then
                line(b,ox,oy,a,d,if j<12 then .28 else .14,b.edge,alpha*(if j<12 then .95 else .55))
            end
            ox,oy=a,d
        end
        local h=y+g*4
        for side=-1,1,2 do
            local ex=x+side*2
            line(b,x,h+g,ex,h,.32,b.edge,alpha)
            line(b,ex,h,ex-side*.37,h-1.94*g,.29,b.edge,alpha)
            line(b,ex-side*.37,h-1.94*g,x,h-3.4*g,.30,b.core,alpha)
            line(b,ex+side*.44,h-.7*g,x+side*4.2,h+.3*g,.23,b.core,alpha)
            line(b,ex+side*.25,h-1.5*g,x+side*3.6,h-1.1*g,.18,b.core,alpha)
        end
        line(b,x,h+.45*g,x,h-2.78*g,.3,b.core,alpha)
    elseif id=="hook" then
        local side=if tx>x then 1 else -1
        local ox,oy=x,y
        for i=1,9 do
            local u=i/9
            local a,d=x+(tx-x)*u,y+(ty-y)*u-.85*g*math.sin(pi*u)
            line(b,ox,oy,a,d,.23+.32*u,b.edge,alpha)
            if i==4 or i==6 or i==8 then
                local j=i/8
                local q,w=a-side*.52,d+g*(1.1+j)
                line(b,a,d,q,w,.26+.1*j,b.edge,alpha)
                line(b,q,w,q-side*1.13,w+g*j,.20,b.core,alpha)
                line(b,q,w,a+side*.48,w+g*.48,.15,b.core,alpha)
            end
            ox,oy=a,d
        end
        line(b,tx,ty,tx+side*.2,ty+g*2,.41,b.core,alpha)
        line(b,tx+side*.2,ty+g*2,tx-side*1.7,ty+g*2.9,.25,b.core,alpha)
    else
        -- Fore and rear hoof strikes fan out in opposite directions.
        local side=if tx>x then 1 else -1
        local ox,oy=x,y
        for j=1,6 do
            local u=j/6
            local a=x+(tx-x)*u
            local d=y+(if j%2==1 then -.38 else .22)*g
            local top=d+(1+math.sin(pi*u)*3.1)*g
            local tip=a+side*(.2+.26*j)
            line(b,ox,oy,a,d,.36,b.edge,alpha)
            line(b,ox,oy,tip,top,.32,b.edge,alpha*.8)
            line(b,tip,top,a,d,.19,b.core,alpha)
            if j%2==0 then line(b,tip,top+g*.5,tip+.3*side,top+g*1.24,.24,b.core,alpha) end
            ox,oy=a,d
        end
    end
end

local function strokeDraw(f,p,state,t,slot,active)
    local b=f.strokeInk
    if not b and (not p.cooldownsOnly or not Kits.strokes[p.code]) then return end
    local count=b and b.used or 0
    if active and p.cooldownsOnly and Kits.strokes[p.code] and not state.winner then
        b=armInk(f,p.code)
        b.used=0
        local quiet=reducedFlashes()
        local g,face=p.gravity or 1,p.face
        local x,y=p.x,p.y+4*g
        local k=Kits.smashDeck(p.code)
        local path=Kits.strokes[p.code]
        local dark=if quiet then .7 else 1
        if p.moveKey and p.wind and p.wind>0 and p.frame<p.wind and not p.hidden then
            local m=if p.moveKey=="extra1" then k.extraSkills[1] else k.skills[p.moveKey]
            local pulse=math.clamp(p.frame/p.wind,0,1)
            local fade=.46+.4*pulse
            if p.strokeReach or m and m.flight then
                local flight=m and m.flight
                local aim=flight or path
                local dx,dy=p.aimX or face,p.aimY or 0
                local offset=if flight or path.frames>0 then 0 else 1.3
                local reach=if flight then math.min(36,m.reach) else p.strokeReach
                local a,d=strokeTrace(b,aim,x+dx*offset,y+dy*offset,dx,dy,reach-offset,g,0,1,fade,true,quiet)
                line(b,a-.5,d-.5,a+.5,d+.5,.24,b.core,fade)
                line(b,a-.5,d+.5,a+.5,d-.5,.24,b.core,fade)
            elseif m and m.technique=="HSBG" then
                skillOutline(b,"guard",x,y+4*g,x,y+4*g,m.radius,g,fade*.74)
            elseif m and m.technique=="HSAG" then
                skillOutline(b,"hook",x+face,y-2*g,x+face*m.reach,y+3.7*g,m.radius,g,fade*.74)
            elseif m and m.technique=="HSHB" then
                skillOutline(b,"front",x+face*3,y-3*g,x+face*12,y-3*g,m.radius,g,fade*.74)
            end
        end
        local swing=b.release
        if swing then
            local frames=b.endFrame or (t-b.started)*60
            local tail=if b.ended then (t-b.ended)*60 else frames-swing.duration
            if tail>6 or p.action=="hit" then b.release=nil
            else
                local u=math.clamp((frames+1)/swing.duration,0,1)
                local opacity=math.clamp(1-tail/6,0,1)*dark
                local sx,sy=b.ended and b.anchorX or x,b.ended and b.anchorY or y
                local px,py,angle=strokeTrace(b,path,sx,sy,swing.face,0,swing.reach,swing.gravity,math.max(0,u-.67),u,opacity,false,quiet)
                if not quiet then nib(b,px,py,angle,path,opacity,false,false,u) end
            end
        end
        for _,o in state.shots or {} do
            if o.slot==slot and o.stroke and o.travelTicks and b.used<47 then
                local spell=if o.key=="extra1" then k.extraSkills[1] else k.skills[o.key]
                local trace=if o.stroke=="spell" then spell.flight else path
                local u=math.clamp((state.time*60-o.born)/o.travelTicks,0,1)
                local dx,dy=o.targetX-o.sx,o.targetY-o.sy
                local length=math.max(.001,math.sqrt(dx*dx+dy*dy))
                local px,py,angle=strokeTrace(b,trace,o.sx,o.sy,dx/length,dy/length,length,o.gravity or 1,
                    math.max(0,u-4/o.travelTicks),u,dark,false,quiet)
                nib(b,px,py,angle,trace,dark,quiet,o.stroke=="spell" and o.key~="extra1",u)
            end
        end
        local tech=b.tech
        if tech then
            local u=(t-b.techAt)/.24
            if u>=1 then b.tech=nil
            else
                skillOutline(b,tech.phase,tech.x,tech.y,tech.targetX,tech.targetY,tech.radius,tech.gravity,(1-u*u)*dark)
            end
        end
        local e=b.contact
        if e then
            local u=(t-b.at)/.21
            if u>=1 then b.contact=nil
            else
                local r=math.atan2(e.vy,e.vx)
                local dx,dy=math.cos(r),math.sin(r)
                local a,d=e.x+dx*(2+2*u),e.y+dy*(2+2*u)
                for j=-1,1,2 do
                    line(b,a-dx*2-j*dy*1.8,d-dy*2+j*dx*1.8,a,d,.38,b.core,(1-u)*dark)
                end
            end
        end
        local stop=b.stop
        if stop then
            local u=(t-b.stopAt)/.13
            if u>=1 then b.stop=nil
            elseif not quiet and stop.result=="miss" then
                for j=1,3 do
                    local dx,dy=math.cos(j*2*pi/3),math.sin(j*2*pi/3)
                    line(b,stop.x+dx*u,stop.y+dy*u,stop.x+dx*(u+.9),stop.y+dy*(u+.9),.23,b.edge,1-u)
                end
            end
        end
    elseif b then
        b.used=0
        b.release,b.contact,b.tech,b.stop=nil,nil,nil,nil
    end
    if b then
        for j=b.used+1,count do b.ink[j].Transparency=1 end
    end
end
local function signature(self,e)
    local f=self.slots[e.slot]
    local a=Kits.air[e.code]
    if not f or not a then return end
    f.edge,f.core=rgb24(a.tone),rgb24(a.light)
    if e.kind=="signature" then
        f.cast={data=e,t=0}
    elseif e.signature and (e.kind=="hit" or e.kind=="block") then
        local hue=if e.kind=="block" then white else f.core
        -- One burst even when a signature falls through the roster renderer.
        local vx,vy=e.vx or 0,e.vy or 0
        local launch=e.kind=="hit" and (e.damage or 0)>0 and vx*vx+vy*vy>0
            and (e.launched or #self.slots<=2)
        local angle=if launch then math.atan2(vy,vx) else e.tick*.1
        local emphatic=e.sweet or e.critical or e.signature=="Totality"
        if not reducedFlashes() then
            self:flash(e.x,e.y,hue,if emphatic then 8 else 5,5*a.tempo,V(0,.6,0),angle,if launch then 2.1 else nil)
        end
        local victim=self.slots[e.target]
        local cue=victim and victim.impact
        if cue and cue.tick==e.tick and cue.dx and cue.slot==e.slot then
            f.contact=nil
        else
            f.contact={x=e.x,y=e.y,t=0,code=e.code,angle=angle}
        end
        -- Only accent an audible, confirmed hit. Never alter the shared
        -- mixer, sound instances, or playback speed of the other modes.
        if e.kind=="hit" and (e.damage or 0)>0 then
            f.pending={at=os.clock(),code=e.code,dir=e.signature,tick=e.tick,slot=e.slot,target=e.target,emphatic=emphatic}
        end
    end
end
local function accent(self,f,p,active)
    if not f.pending and not (f.voice and f.voice.IsPlaying) then return end
    -- A retained fallback voice belongs to this fighter, never its reserve.
    if not active or (SFX and SFX.isMuted()) then
        f.pending=nil
        if f.voice and f.voice.IsPlaying then f.voice:Stop() end
        return
    end
    if f.voice and f.voice.IsPlaying and f.voiceCode~=p.code then f.voice:Stop() end
    local cue=f.pending
    if cue and cue.code~=p.code then f.pending=nil return end
    if not cue then return end
    local now=os.clock()
    if now-cue.at>.07 then f.pending=nil return end
    -- ComicBridge owns replacement playback. Both remote listeners may run
    -- in either order; defer this legacy accent to the existing draw pass,
    -- then skip it for the exact replaced/intentional-silence contact.
    if SFX and SFX.recentCombatHit(cue.tick,cue.slot,cue.target) then f.pending=nil return end
    local shared=game:GetService("SoundService"):FindFirstChild("PanelStrike")
    if not shared or not shared.IsPlaying or shared.TimePosition>.13 or shared.Volume<=0 then return end
    f.pending=nil
    -- Never stack long fallback samples across seats after the onset gap.
    if now-(self.lastAccent or -1)<.16 or (self.accentVoice and self.accentVoice.IsPlaying) then return end
    self.lastAccent=now
    local a=Kits.air[cue.code]
    local k=Kits.get(cue.code)
    local bell=Kits.lanes[a.glyph]~=nil
    local file=if bell then "action_get_up.mp3" elseif k.ranged then "action_jump.mp3" else "action_jump_land.mp3"
    local sound=f.voice
    if not sound then
        sound=Instance.new("Sound")
        sound.Name="Ringout accent"
        sound.Parent=self.model
        f.voice=sound
    end
    if sound.IsPlaying then sound:Stop() end
    sound.SoundId="rbxasset://sounds/"..file
    self.accentVoice=sound
    sound.Volume=if cue.emphatic then math.min(.125,shared.Volume*.52) else math.min(.08,shared.Volume*.34)
    local pitch=({Sweep=1,Launcher=1.23,Spike=.74,Reach=1.09,Backstrike=.85})[cue.dir] or 1
    sound.PlaybackSpeed=math.clamp(a.tempo*pitch*(if bell then 1.55 else 1),.62,2.55)
    f.voiceCode=cue.code
    sound:Play()
end
-- A ground rush uses the remaining ink after the signature pass. Never
-- evict an aerial crest, emit a hit signal, or use input to guess a release.
local function rushDraw(f,p,dt,active,angle,quiet)
    local phase=p.dashPhase
    local strike=p.rushStrike and (p.action=="attack" or p.action=="heavy")
    local moving=phase=="dash" or phase=="run" or phase=="brake"
    if not active or not p.ground or p.airStrike or p.grabbed or p.grabbing
        or not (moving or strike) or not p.x or not p.y then
        f.rushAge,f.rushGait=nil,nil
        return
    end
    local dir=p.rushDir or p.face
    if dir~=1 and dir~=-1 then f.rushAge,f.rushGait=nil,nil return end
    local x,y=p.x,p.y
    local art=Kits.air[p.code]
    if f.rushArt~=art then
        f.rushArt=art
        f.rushColor=if art then rgb24(art.tone) else nil
    end
    local tint=f.rushColor or f.color
    local v=math.abs(p.vx or 0)
    if not quiet and v>2 then
        -- Offset the two heel marks by half a stride. Use travelled distance
        -- so they spread and rise faster as the fighter accelerates.
        local brake=phase=="brake"
        local slope=math.tan(angle)
        local power=math.min(1,v/62)
        local gait=((f.rushGait or 0)+math.min(dt,.06)*v/10)%1
        f.rushGait=gait
        for j=0,1 do
            local u=(gait+j*.5)%1
            local fade=(1-u)*math.min(1,u*9)
            local dx=dir*((if brake then 1.75 else -1.26)-u*(2.7+5.9*power))
            local w=dir*(.58+1.35*u)*(.54+.65*power)
            local h=y+dx*slope+.22+u*(if brake then 1.30 else .85)
            line(f,x+dx,h,x+dx-w,h+.25*u-w*slope,.21+.37*u,white,fade*(.32+.39*power))
            line(f,x+dx-w*.7,h+.25,x+dx-w*1.42,h+.4+.37*u-w*slope,.15,tint,.50*fade)
        end
        if not brake and v>10 then
            -- Two staggered speed lines behind the body. The bright leading
            -- edge is short so the silhouette remains readable at run speed.
            local boost=if phase=="run" and not strike then .60 else 1
            for j=0,1 do
                local u=(gait+j*.5)%1
                local pulse=math.sin(pi*u)
                local dx=-dir*(1.95+u*1.24+j*.56)
                local tail=dir*(1.2+4.8*power)*boost*(.7+.3*pulse)
                local h=y+2.57+j*1.82+dx*slope
                local fall=tail*slope+.16
                local a=pulse*boost*power
                line(f,x+dx,h,x+dx-tail,h-fall,.12,tint,.75*a)
                line(f,x+dx,h,x+dx-tail*.38,h-fall*.38,.17,white,.68*a)
            end
        end
    end

    -- A single forward bow at the shoulder, never at the target. Local
    -- elapsed time keeps a repeated network frame from replaying the cue.
    if not strike or not p.castId or not p.wind or p.wind<=0 or not p.frame then
        f.rushAge=nil
        return
    end
    local age=p.frame-p.wind
    if age<0 then return end
    if f.rushCast~=p.castId then
        f.rushCast=p.castId
        f.rushAge=if age<=5 then 0 else nil
    end
    if not f.rushAge then return end
    local u=f.rushAge/.15
    local reach=if quiet then .45 else 1-(1-u)^3
    local tip=x+dir*(2.48+2.5*reach)
    local mid=y+3.82
    local a=(1-u*u)*(if quiet then .46 else .9)
    local span=if quiet then 1.12 else 1.12+1.06*reach
    for side=-1,1,2 do
        local elbow=tip-dir*.55*span
        local h=mid+side*.74*span
        line(f,tip,mid,elbow,h,.36,tint,a)
        if not quiet then
            line(f,elbow,h,tip-dir*1.40*span,mid+side*1.16*span,.14,tint,.78*a)
            line(f,tip+dir*.09,mid,elbow+dir*.09,h,.13,white,a)
        end
    end
    f.rushAge+=dt
    if f.rushAge>=.15 then f.rushAge=nil end
end

local function airDraw(self,f,p,state,dt,active,angle)
    local old=f.used or 0
    f.used=0
    if not active then f.cast,f.contact,f.pending=nil,nil,nil end
    accent(self,f,p,active and state.winner==nil)
    local quiet=Gui.ReducedMotionEnabled
    local c=f.cast
    if c then
        local e=c.data
        local a=Kits.air[e.code]
        local lanes=Kits.lanes[a.glyph]
        local m=e.strike
        local face=e.face
        local rot=if m=="Launcher" then 0 elseif m=="Spike" then pi else (if m=="Backstrike" then 1 else -1)*face*pi*.5
        local span=if m=="Launcher" and lanes and e.ranged then lanes[1]/60+.10 elseif e.ranged and m=="Reach" then .68 else .30
        local u=math.clamp(c.t/span,0,1)
        local alpha=math.min(1,(1-u)*3.8)*(quiet and .7 or 1)
        local r=1-(1-math.min(1,u*1.65))^3
        local scale=(1+.16*(e.charge or 0))
        if m=="Launcher" and lanes and e.ranged then
            local v=math.min(1,c.t*60/lanes[1])
            for j=1,lanes[4] do
                local dx,dy,theta=Kits.sky(e.code,v,j)
                local g=e.gravity or 1
                local x,y=e.x+face*dx,e.y+dy*g
                if g<0 then theta=pi-theta end
                local lastX,lastY=x,y
                local length=if a.glyph=="pillar" or a.glyph=="fork" or a.glyph=="roots" or a.glyph=="pinch" then v else math.min(v,.45)
                for n=1,5 do
                    local ox,oy=Kits.sky(e.code,v-length*n/5,j)
                    local tx,ty=e.x+ox*face,e.y+oy*g
                    line(f,lastX,lastY,tx,ty,(6-n)*.082,if n<3 then f.core else f.edge,alpha*(1-n*.12))
                    lastX,lastY=tx,ty
                end
                if a.glyph=="pillar" then
                    for side=-1,1,2 do
                        line(f,e.x+side*2.25,e.y,x+side*1.6,y,.44,f.edge,.83*alpha)
                        line(f,e.x+side*1.15,e.y,x+side*.6,y,.19,f.core,.8*alpha)
                    end
                end
                if lanes[4]==1 then
                    crest(f,a,x,y,3.45*scale,theta,face,alpha,false)
                elseif lanes[4]==2 then
                    local side=j==1 and face or -face
                    crest(f,a,x,y,3.65*scale,theta*face,side,alpha,true)
                else
                    -- Draw full central crest and compact outer points.
                    if j<3 then
                        line(f,x-1,y-g,x,y+1.4*g,.24,f.core,alpha)
                        line(f,x+1,y-g,x,y+1.4*g,.24,f.edge,alpha)
                    else
                        crest(f,a,x,y,2.8*scale,theta,face,alpha,false)
                    end
                end
            end
        elseif not e.ranged then
            local rad=e.reach
            local angle=if m=="Sweep" then face*(u*2*pi-.8) else rot+pi*.5+face*(.73-1.26*r)
            if quiet then angle=rot+pi*.5 end
            if (p.gravity or 1)<0 then angle=-angle end
            local x,y=p.x,p.y+4*(p.bossScale or 1)*(p.gravity or 1)
            local reach=rad*(.47+.45*r)
            local tx,ty=x+reach*math.cos(angle),y+reach*math.sin(angle)
            line(f,x,y,tx,ty,.18,f.core,.55*alpha)
            crest(f,a,tx,ty,(1.6+scale)*(.64+.36*r),angle-pi*.5,face,alpha,false)
        elseif lanes and (m=="Sweep" or m=="Backstrike") then
            local x=e.x-(if m=="Backstrike" then face*a.tune[5] else 0)
            crest(f,a,x,e.y,(if m=="Backstrike" then 5 else a.tune[1]*.78)*(.34+.66*r),if quiet then 0 else .28*(1-r)*face,face,alpha,false)
        else
            -- Follow the center projectile, including arcing and recoil shots.
            local chosen
            for _,o in state.shots or {} do
                if o.slot==e.slot and o.parentId==e.parentId and o.key=="basic" then
                    if not chosen or math.abs(o.vx*math.cos(rot)+o.vy*math.sin(rot))<math.abs(chosen.vx*math.cos(rot)+chosen.vy*math.sin(rot)) then chosen=o end
                end
            end
            if chosen then
                local x,y=chosen.x,chosen.y
                if m=="Reach" then alpha=quiet and .7 or 1 end
                local dx,dy=math.cos(rot+pi*.5),math.sin(rot+pi*.5)
                if m=="Reach" then line(f,x,y,x-dx*2.6,y,.54,f.core,.95*alpha) end
                line(f,x,y,x-dx*4,y-dy*4,.23,f.edge,alpha)
                crest(f,a,x,y,1.8*scale,rot,face,alpha,false)
            elseif c.t<.055 then
                crest(f,a,e.x,e.y,1.5,rot,face,alpha,true)
            end
        end
        c.t+=dt
        if c.t>=span then f.cast=nil end
    end
    local h=f.contact
    if h then
        local u=h.t/.18
        local a=Kits.air[h.code]
        local calm=reducedFlashes()
        local r=(if calm then 1.2 else 1.2+u*2)*a.tempo
        for j=0,3 do
            local angle=h.angle+j*pi*.5
            local x,y=math.cos(angle),math.sin(angle)
            line(f,h.x+x*r,h.y+y*r,h.x+x*(r+1.7),h.y+y*(r+1.7),.19,if j%2==0 then f.edge else f.core,(1-u)*(if calm then .34 else 1))
        end
        h.t+=dt
        if h.t>=.18 then f.contact=nil end
    end
    rushDraw(f,p,dt,active,angle,quiet)
    for j=f.used+1,old do f.ink[j].Transparency=1 end
end

-- Keep contact emphasis and travel feedback independent of the spell effect pool.
-- These are presentation-only. Never predict a path, extend a hitbox, or pause input.
local function visiblePlayer(p)
    return p and not p.concealed and not p.hidden and p.stocks>0
        and (p.respawn or 0)==0 and p.action~="out"
end

local function hideParts(parts)
    for _,part in parts do part.Transparency=1 end
end

local function strokePart(parent,parts,index,name,x,y,u,v,width,color,alpha)
    local dx,dy=u-x,v-y
    local length=math.sqrt(dx*dx+dy*dy)
    if length<.015 then
        if parts[index] then parts[index].Transparency=1 end
        return
    end
    local part=parts[index]
    if not part then
        part=make(parent,name,color,V(.05,.05,.05),F())
        parts[index]=part
    end
    part.Size=V(length,width,.07)
    part.CFrame=F((x+u)*.5,(y+v)*.5,3.15)*R(0,0,math.atan2(dy,dx))
    part.Color=color
    part.Transparency=1-math.clamp(alpha,0,1)
end

function FX:feedback(e,state,t)
    if e.kind=="ko" and e.slot then
        local f=self.slots[e.slot]
        if f then f.koBurst={x=math.clamp(e.x,-78,78),y=math.clamp(e.y,-43,43),at=t} end
        return
    end
    if e.kind=="block" and e.parry or e.kind=="shieldBreak" then
        local f=self.slots[e.target or e.slot]
        if f then f.impact={x=e.x,y=e.y,at=t,critical=true} end
        return
    end
    if e.kind~="hit" or not e.target or (e.damage or 0)<=0 or e.pet then return end
    local target=state.players[e.target]
    if not visiblePlayer(target) or not visiblePlayer(state.players[e.slot]) then return end
    local speed=math.sqrt((e.vx or 0)^2+(e.vy or 0)^2)
    local heavy=e.move=="heavy" or e.key=="secondary" or e.signature=="Totality"
    local strong=heavy or e.critical==true or e.sweet==true
        or (speed>=78 and (e.damage or 0)>=8)
    local f=self.slots[e.target]
    if not f then return end
    if speed>=42 and not Gui.ReducedMotionEnabled then
        -- Anchor at the actual target body, then retain only observed positions.
        f.flight={points={},
            untilTime=t+.42,stock=target.stocks,gravity=target.gravity or 1,strong=speed>=67}
    end
    local ordinary=(e.damage or 0)>=3.5 and target.action=="hit" and (target.hitstop or 0)>0
    if not strong and not ordinary then return end
    -- The last accepted launch in a server tick wins a team trade. Retarget
    -- the same accent without replaying the pose hold or camera impulse.
    local busy=t<(f.nextEmphasis or 0)
    if busy and not (e.launched and e.tick and e.tick==f.emphasisTick) then return end
    f.emphasisTick=e.tick
    f.nextEmphasis=t+.14
    if strong or (busy and f.impact) then
        local hit={x=e.x,y=e.y,at=t,critical=e.critical==true,stock=target.stocks,tick=e.tick,slot=e.slot}
        if speed>0 and (e.launched or #state.players<=2) then
            local art=Kits.air[e.code or state.players[e.slot].code]
            hit.dx,hit.dy=(e.vx or 0)/speed,(e.vy or 0)/speed
            hit.edge=if art then rgb24(art.tone) else self.slots[e.slot].color
            hit.core=if hit.critical then gold elseif art then rgb24(art.light) else white
            hit.spread=if art and Kits.lanes[art.glyph] then 1.22 else 1.72
            hit.reach=math.clamp(speed*.023,.85,2.35)
            hit.gravity=target.gravity or 1
        end
        f.impact=hit
    end
    if busy or Gui.ReducedMotionEnabled then return end
    -- Exactly two, three, or four visual 60 Hz frames. Never pause physics.
    local untilTime=t+(if e.critical then 4 elseif strong then 3 else 2)/60
    if strong and shakeEnabled() and t>=(self.nextShake or 0) then
        self.nextShake=t+.13
        self.cameraHit={at=t,amount=math.clamp(1.2+(e.damage or 0)*.11+speed*.015,1.3,4.6)}
    end
    if target.action=="hit" or (target.hitstop or 0)>0 then
        f.poseHoldUntil=untilTime
        f.poseAction=target.action
    end
    -- A projectile contact must not freeze a remote caster who is running.
    local owner=state.players[e.slot]
    if (owner.hitstop or 0)>0 and (owner.action=="heavy" or owner.action=="attack" or owner.action=="skill") then
        local source=self.slots[e.slot]
        source.poseHoldUntil=untilTime
        source.poseAction=owner.action
    end
end

function FX:cameraShake(t,cam)
    local hit=self.cameraHit
    if not shakeEnabled() then self.cameraHit=nil return end
    if not hit or not cam then return end
    local u=(t-hit.at)/.19
    if u>=1 then self.cameraHit=nil return end
    if u<0 then return end
    local pixels=hit.amount*(1-u)^2
    local world=1200*math.tan(math.rad(cam.FieldOfView*.5))/math.max(1,cam.ViewportSize.Y)
    local shift=V(math.sin(u*math.pi*5)*pixels*world,math.sin(u*math.pi*4.3+.4)*pixels*world*.58,0)
    cam.CFrame=cam.CFrame+shift
    cam.Focus=cam.Focus+shift
end
function FX:poseHold(i,p,t)
    local f=self.slots[i]
    return not Gui.ReducedMotionEnabled and visiblePlayer(p)
        and p.action==f.poseAction and t<(f.poseHoldUntil or 0)
        and not p.gateAt and not p.hookAt
end

-- Rotate pooled strokes into the server impulse, already in world space.
local function hitLine(self,f,h,i,x,y,u,v,width,color,alpha,drop)
    local a,b=h.dx,h.dy
    local top=h.y-(drop or 0)
    strokePart(self.model,f.impactStrokes,i,"Contact accent",
        h.x+x*a-y*b,top+x*b+y*a,h.x+u*a-v*b,top+u*b+v*a,width,color,alpha)
end

local function drawImpact(self,f,p,t)
    local hit=f.impact
    if not hit or not visiblePlayer(p) or t-hit.at>.15 or (hit.stock and hit.stock~=p.stocks) then
        f.impact=nil
        hideParts(f.impactStrokes)
        return
    end
    local age=t-hit.at
    local quiet=reducedFlashes()
    local alpha=(if quiet then .34 else .86)*(1-math.clamp((age-.055)/.095,0,1))
    local count=if quiet then 2 else 6
    local radius=(if hit.critical then 3.05 else 2.35)
    if hit.dx and not quiet then
        local u=math.clamp(age/.15,0,1)
        local travel=1-(1-u)^3
        local r=radius+travel*hit.reach
        local tip=r+1.35+hit.reach*(1-u)
        hitLine(self,f,hit,1,r,0,tip,0,.32,hit.core,alpha)
        hitLine(self,f,hit,2,-radius,0,-radius-1.1,0,.18,hit.core,alpha*.8)
        for i=1,2 do
            local side=if i==1 then -1 else 1
            hitLine(self,f,hit,i+2,r-.48,hit.spread*side,tip-.5,.48*side,.23,hit.edge,alpha)
            -- Two chips leave the wake and fall toward the local floor.
            local y=(radius+1.55*travel)*side
            local x=.75+travel*hit.reach
            hitLine(self,f,hit,i+4,x,y,x+.72,y+.35*side,.17,hit.edge,alpha*.9,hit.gravity*u*u)
        end
        return
    end
    for i=1,count do
        local a=(i-1)*2*pi/count+pi/4
        local x,y=math.cos(a),math.sin(a)
        strokePart(self.model,f.impactStrokes,i,"Contact accent",
            hit.x+x*radius,hit.y+y*radius,hit.x+x*(radius+1.15),hit.y+y*(radius+1.15),
            if quiet then .12 else .26,if hit.critical then gold else white,alpha)
    end
    for i=count+1,#f.impactStrokes do f.impactStrokes[i].Transparency=1 end
end

local function drawFlight(self,f,p,t)
    local flight=f.flight
    if not flight and not Gui.ReducedMotionEnabled and visiblePlayer(p)
        and p.action=="hit" and (p.stun or 0)>6 and not p.ground
        and not p.gateAt and not p.hookAt and (p.vx or 0)^2+(p.vy or 0)^2>53^2 then
        flight={points={},untilTime=t+.42,stock=p.stocks,gravity=p.gravity or 1,strong=(p.vx or 0)^2+(p.vy or 0)^2>=67^2}
        f.flight=flight
    end
    if not flight or Gui.ReducedMotionEnabled or not visiblePlayer(p)
        or flight.stock~=p.stocks or flight.gravity~=(p.gravity or 1)
        or p.gateAt or p.hookAt or p.action~="hit" or p.ground or t>=flight.untilTime then
        f.flight=nil
        hideParts(f.flightStrokes)
        hideParts(f.flightCore)
        return
    end
    local points=flight.points
    local x,y=p.x,p.y+4*(p.gravity or 1)
    local last=points[#points]
    if not last then
        points[1]={x=x,y=y,t=t}
        hideParts(f.flightStrokes)
        hideParts(f.flightCore)
        return
    end
    local distance=(x-last.x)^2+(y-last.y)^2
    if distance>16^2 then
        f.flight=nil
        hideParts(f.flightStrokes)
        hideParts(f.flightCore)
        return
    end
    if distance>=.65^2 and t-last.t>=.018 then
        table.insert(points,{x=x,y=y,t=t})
        if #points>9 then table.remove(points,1) end
    end
    while #points>1 and t-points[1].t>.22 do table.remove(points,1) end
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local fade=math.clamp(1-(t-a.t)/.22,0,1)
        strokePart(self.model,f.flightStrokes,i-1,"Observed knockback",
            a.x,a.y,b.x,b.y,.13+.38*fade,f.color,.76*fade)
        if flight.strong then
            strokePart(self.model,f.flightCore,i-1,"Knockback hot core",
                a.x,a.y,b.x,b.y,.065+.10*fade,white,.85*fade)
        end
    end
    for i=#points,#f.flightStrokes do f.flightStrokes[i].Transparency=1 end
    for i=if flight.strong then #points else 1,#f.flightCore do f.flightCore[i].Transparency=1 end
end

local function drawKO(self,f,t)
    local cue=f.koBurst
    if not cue or t-cue.at>.31 then
        f.koBurst=nil
        hideParts(f.koStrokes)
        return
    end
    local u=math.clamp((t-cue.at)/.31,0,1)
    local quiet=reducedFlashes()
    local count=if quiet then 5 else 12
    local radius=2+9*u
    local alpha=(if quiet then .36 else .9)*(1-u)^2
    for i=1,count do
        local a=(i-1)*2*pi/count+pi/12
        local dx,dy=math.cos(a),math.sin(a)
        strokePart(self.model,f.koStrokes,i,"Boundary rupture",
            cue.x+dx*radius*.37,cue.y+dy*radius*.37,
            cue.x+dx*radius,cue.y+dy*radius,.16+.6*(1-u),if i%3==0 then white else f.color,alpha)
    end
    for i=count+1,#f.koStrokes do f.koStrokes[i].Transparency=1 end
end
local function recoveryCue(self,p,floors)
    local label=self.recoveryLabel
    local show=visiblePlayer(p) and not p.ground and not p.gateAt and not p.hookAt
        and not p.ledgeX and not p.ledgeY and (p.carryTicks or 0)<=0
    if show then
        local gravity=p.gravity or 1
        for _,s in floors do
            if (s.gravity or 1)==gravity and s.b-s.a>.015 and p.x>=s.a and p.x<=s.b then
                local surface=s.c+(s.d-s.c)*(p.x-s.a)/(s.b-s.a)
                if (p.y-surface)*gravity>=-.25 then show=false break end
            end
        end
    end
    label.Enabled=show
    if not show then return end
    self.recoveryPeg.CFrame=F(p.x,p.y+8.3*(p.gravity or 1),0)
    local text,color
    local status=p.status or {}
    if status.root or status.freeze or status.sleep or status.stun or status.vortex then
        text,color="RECOVERY BLOCKED",gold
    elseif (p.stun or 0)>0 or (p.hitstop or 0)>0 then
        text,color="RECOVERING",gold
    elseif p.recovery then
        text,color="RECOVERY READY",white
    elseif p.airJump then
        text,color="AIR JUMP READY",white
    else
        text,color="NO AIR RECOVERY",gold
    end
    self.recoveryText.Text=text
    self.recoveryText.TextColor3=color
end

local function field(self,i,seat,cpu)
    local col=palette[self.sides and self.sides[i] or i]
    local group=Instance.new("Model")
    group.Name="Fighter "..i
    group.Parent=self.model
    local root=make(group,"Ribbon peg",col,V(.05,.05,.05),F())
    local bubble=make(group,"Guard",col,V(9,9,9),F(),Enum.PartType.Ball)
    local shade=make(group,"Footing",C(11,10,26),V(6,.56,.22),F(),Enum.PartType.Ball)
    shade.Material=Enum.Material.SmoothPlastic
    self.slots[i]={ink={},shield=bubble,shadow=shade,holder=root,
        color=col,impactStrokes={},flightStrokes={},flightCore={},koStrokes={},blades={beam(root,col),beam(root,white),beam(root,col),beam(root,col)}}
end
function FX.new(parent,id,seat,cpu,sides)
    local self=setmetatable({model=Instance.new("Folder"),id=id,slots={},pool={},live={},index=0},FX)
    self.model.Name="Ring effects"
    self.model.Parent=parent
    self.sides=sides
    for i=1,(if sides then #sides else 2) do field(self,i,seat,cpu) end
    self.seat=seat
    self.recoveryPeg=make(self.model,"Recovery cue anchor",white,V(.05,.05,.05),F())
    local label=Instance.new("BillboardGui")
    label.Name="Recovery cue"
    label.Adornee=self.recoveryPeg
    label.Size=UDim2.fromOffset(142,24)
    label.AlwaysOnTop=true
    label.MaxDistance=2500
    label.Enabled=false
    label.Parent=self.recoveryPeg
    local text=Instance.new("TextLabel")
    text.BackgroundColor3=C(12,10,25)
    text.BackgroundTransparency=.24
    text.Size=UDim2.fromScale(1,1)
    text.TextSize=12
    text.Font=Enum.Font.GothamBold
    text.TextColor3=white
    text.TextStrokeTransparency=.85
    text.Parent=label
    local round=Instance.new("UICorner")
    round.CornerRadius=UDim.new(0,5)
    round.Parent=text
    self.recoveryLabel,self.recoveryText=label,text
    return self
end
function FX:flash(x,y,color,amount,reach,velocity,a,fan)
    local calm=reducedFlashes()
    local n=calm and math.min(4,amount) or amount
    for i=1,n do
        self.index=self.index%72+1
        local k=self.index
        local part=self.pool[k]
        if not part then
            part=make(self.model,"Spark",color,V(.12,.6,.08),F())
            self.pool[k]=part
        end
        local phase=(i*.61803399)%1
        local r=a+(if fan then (phase-.5)*fan else phase*2*pi)
        local speed=reach*(1+.45*math.sin(i^2))
        local length=(1+(i%4)*.4)*math.min(2.8,reach*.19)
        local axis=V(math.cos(r),math.sin(r),0)
        part.Color=if i%4==0 then white elseif i%3==0 then gold else color
        part.Size=V(length,.11+.09*(i%3),.09)
        self.live[k]={part=part,start=V(x,y,3+.04*i)+axis*.5,dir=axis*speed+velocity,
            t=0,life=.19+.04*(i%5),rotation=r,length=length,calm=calm}
    end
end
-- Six reusable tapered strokes at the launch point. Keep the weapon trails
-- separate so a simultaneous attack cannot replace the jump cue.
local function highJump(self,e)
    local f=self.slots[e.slot]
    if not f then return end
    local feather=e.jumpStyle=="feather"
    local quiet=reducedFlashes()
    local burst=f.jump
    if not burst then
        burst={links={}}
        f.jump=burst
    end
    for _,link in burst.links do link.beam.Enabled=false end
    local rim=if feather then C(255,163,69) else C(96,219,255)
    local heart=if feather then C(255,244,184) else C(184,142,255)
    local count=if quiet then 2 else 6
    for i=1,count do
        local color=if i<=2 then rim elseif i<=4 then heart else white
        local link=burst.links[i]
        if not link then
            link=beam(f.holder,color)
            link.beam.Segments=if i<=2 then 10 else 7
            burst.links[i]=link
        end
        link.beam.Color=ColorSequence.new(white,color)
    end
    burst.x,burst.y,burst.t,burst.feather,burst.quiet=e.x,e.y,0,feather,quiet
    if not quiet then self:flash(e.x,e.y,rim,6,5.6,V(0,-2.7,0),.42) end
end

local function highDraw(f,active,dt)
    local b=f.jump
    if not b or not b.t then return end
    local quiet=b.quiet or Gui.ReducedMotionEnabled
    local u=b.t/(if quiet then .19 else .34)
    if not active or u>=1 then
        for _,link in b.links do link.beam.Enabled=false end
        b.t=nil
        return
    end
    local q=if quiet then .68 else .40+.60*(1-(1-u)^3)
    local w=if quiet then .46 else .64*(1-u*u)
    local a=if quiet then .34+.56*u else .04+.96*u*u
    local x,y,z=b.x,b.y+.14,2.55
    for i,link in b.links do
        if quiet and i>2 then link.beam.Enabled=false continue end
        local side=if i%2==1 then 1 else -1
        local k=math.floor((i-1)*.5)
        if b.feather then
            -- Mirror the curl. A long amber pinion opens over two ivory barbs.
            local rx,ry=(6.45-.59*k)*q,(5.03-1.89*k)*q
            local h=if quiet then .18 else .08+.36*u
            local gate=if side>0 then 0 else pi
            arc(link,x,y+ry-.34*k,z+.06*k,rx,ry,gate-side*h,gate-side*1.5,w*(1-.18*k),a)
        elseif k<2 then
            local turn=if quiet then 0 else (1-2*k)*u*1.45
            local at=turn+(if side>0 then 0 else pi)
            arc(link,x,y,z+.06*k,(5.6-1.63*k)*q,(1.76-.54*k)*q,
                at+.08,at+pi-.08,w*(1-.5*k),a)
        else
            -- Two angled highlights cross the outer lip of the seal.
            local at=if side>0 then 0 else pi
            arc(link,x+side*4.39*q,y,z+.13,1.1*q,1.52*q,
                at-side*1.09,at+side*.90,w*.57,a)
        end
    end
    b.t+=dt
end

function FX:signature(e) signature(self,e) end

-- Persistent private pool per fighter. No client raycasts, damage or predicted hits.
local Eclipse = {}
local ember,red,sun,brass,night,slate = C(255,76,28),C(234,29,61),C(255,225,113),
    C(255,150,36),C(20,12,34),C(77,49,88)
local function eclipse(f)
    if not f.eclipse then
        f.eclipse={root=f.holder,parts={},links={},events={},n=0,m=0}
    end
    return f.eclipse
end
local function stamp(a,x,y,z,w,h,angle,col,alpha,round)
    if w<.02 or h<.02 or alpha<.025 or a.n>=72 then return end
    a.n+=1
    local p=a.parts[a.n]
    local shape=if round then Enum.PartType.Ball else Enum.PartType.Block
    if not p then
        p=make(a.root.Parent,"Eclipse inlay",col,V(.1,.1,.1),F(),shape)
        a.parts[a.n]=p
    elseif p.Shape~=shape then p.Shape=shape end
    p.Material=if col==night or col==slate then Enum.Material.SmoothPlastic else Enum.Material.Neon
    p.Color=col
    p.Size=V(w,h,if round then math.min(1.8,h*.44) else .16)
    p.CFrame=F(x,y,z+.007*a.n)*R(0,0,angle)
    p.Transparency=1-math.clamp(alpha,0,1)
end
local function slash(a,x,y,u,v,z,w,col,alpha)
    local dx,dy=u-x,v-y
    stamp(a,(x+u)*.5,(y+v)*.5,z,math.sqrt(dx*dx+dy*dy)+w*.18,w,math.atan2(dy,dx),col,alpha)
end
local function curl(a,x,y,z,rx,ry,beg,span,w,col,alpha)
    if w<.02 or alpha<.025 or a.m>=16 or rx<.02 or ry<.02 then return end
    a.m+=1
    local l=a.links[a.m]
    if not l then
        l=beam(a.root,col)
        a.links[a.m]=l
        l.tint=col
    elseif l.tint~=col then
        l.beam.Color=ColorSequence.new(col,white)
        l.tint=col
    end
    arc(l,x,y,z,rx,ry,beg,beg+span,w,1-alpha)
end
local function rim(a,x,y,z,r,angle,w,col,alpha,aspect)
    for j=0,1 do
        curl(a,x,y,z,r,r*(aspect or 1),angle+j*pi,pi+.025,w,col,alpha)
    end
end
local function star(a,x,y,width,col,alpha)
    stamp(a,x,y,3.22,width,.22,.22,col,alpha)
    stamp(a,x,y,3.23,width*.78,.23,.22+pi*.5,white,alpha)
    stamp(a,x,y,3.24,width*.24,width*.24,pi*.25,sun,alpha)
end

local function missile(a,o,t,quiet)
    local x,y=o.x,o.y
    local power=o.style=="power" and (o.charge or o.power or 1)>=.999
    local halo=o.key=="secondary" or o.style=="sweep" or o.style=="burst"
    local angle=math.atan2(o.vy or 0,o.vx or 1)
    local dx,dy=math.cos(angle),math.sin(angle)
    local k=if quiet then .56 else 1
    if power then
        -- Trident fired prongs first. Its central point is the live shot position.
        slash(a,x,y,x-dx*10,y-dy*10,2.7,.72,red,.39*k)
        slash(a,x,y,x-dx*8,y-dy*8,2.8,.37,brass,.96)
        slash(a,x,y,x-dx*7.75,y-dy*7.75,2.9,.14,white,1)
        for s=-1,1,2 do
            local u,v=x-dx*2.2-dy*1.2*s,y-dy*2.2+dx*1.2*s
            slash(a,x-dx*3,y-dy*3,u,v,2.9,.32,brass,1)
            slash(a,u,v,u+dx*1.4,v+dy*1.4,2.92,.34,sun,1)
            slash(a,u-dx*2,v-dy*2,u-dx*7*k,v-dy*7*k,2.7,.15,ember,.65*k)
        end
        star(a,x,y,1.65,white,.88)
    elseif halo then
        -- A travelling thin ellipse, distinct from Crownfall's broad toothed ring.
        local spin=if quiet then 0 else t*11
        rim(a,x,y,2.8,2.12,spin,.78,brass,1,.48)
        rim(a,x,y,2.9,1.91,spin+.9,.33,white,1,.48)
        for s=-1,1,2 do
            slash(a,x-dy*s,y+dx*s,x-4.1*k*dx-dy*s,y-4.1*k*dy+dx*s,2.6,.23,sun,.68)
        end
        star(a,x+1.98*math.cos(spin),y+.98*math.sin(spin),1.4,sun,.94)
    else
        for s=-1,1,2 do
            local u,v=x-2.6*dx-1.08*dy*s,y-2.6*dy+1.08*dx*s
            slash(a,x,y,u,v,2.8,.38,red,.85)
            slash(a,u,v,x-5.8*k*dx,y-5.8*k*dy,2.8,.22,ember,.73)
        end
        stamp(a,x-dx*.61,y-dy*.61,2.9,2.8,1.45,angle,ember,1,true)
        stamp(a,x,y,3.33,1.62,.92,angle,white,1,true)
    end
end

local function totality(a,e,u,quiet)
    local x,y=e.x,e.y
    if e.phase=="fire" then
        local dx,dy=e.targetX-x,e.targetY-y
        local k=math.max(0,u-.26)
        local px,py=x+dx*u,y+dy*u+8*u*(1-u)
        slash(a,x+dx*k,y+dy*k+8*k*(1-k),px,py,2.31,.49,ember,.85)
        stamp(a,px,py,2.5,3.3,3.3,0,night,.99,true)
        rim(a,px,py,3.45,1.71,4*u,.54,sun,1)
    elseif e.phase=="pull" then
        local r=12-(12-1.35)*u
        local k=if quiet then 0 else u*5
        rim(a,x,y,-1.1,r,k,.36,sun,.91)
        rim(a,x,y,-1.3,r+.18,-k,.46,red,.76)
        stamp(a,x,y,-1.3,4.8-2*u,4.8-2*u,0,night,.99,true)
        rim(a,x,y,2.42,2.4-u,-k,.55,brass,1)
        for i=1,if quiet then 3 else 6 do
            local ang=k+i*pi/3
            local d=1.35+(r-1.35)*(.6+.4*math.cos(i*2+k))
            local col=if i%2==1 then red else sun
            curl(a,x,y,-.9,d,d,ang-1.25,1.22,.42,col,.86)
            stamp(a,x+d*math.cos(ang),y+d*math.sin(ang),2.71,.91,.33,ang+1.75,col,.94)
        end
    else
        local r=1.35+15*u
        local alpha=1-u*u
        -- Nine studs is the one damage pulse. The larger wisps track knockback only.
        rim(a,x,y,-.8,e.radius,0,.97,red,math.max(0,1-u*3))
        rim(a,x,y,2.55,r,2*u,.92,sun,alpha)
        rim(a,x,y,2.44,r*.91,-u*1.9,.79,ember,alpha)
        if u<.36 then star(a,x,y,11*(1-u/.36),sun,1-u/.36) end
        for i=1,if quiet then 4 else 10 do
            local angle=i*2.399963
            local dx,dy=math.cos(angle),math.sin(angle)
            local reach=r*(.75+.23*math.sin(i*7))
            local px,py=x+dx*reach,y+dy*reach
            local hx,hy=px-dy*.79+dx*3,py+dx*.79+dy*3
            slash(a,x+dx*r*.24,y+dy*r*.24,px,py,-1.3,.77,red,alpha*.68)
            slash(a,px,py,hx,hy,2.52,.42,brass,alpha)
            stamp(a,hx,hy,2.63,.49,1.07,angle+pi*.5,if i%2==0 then white else sun,alpha)
        end
    end
end

local function contact(a,e,u,quiet)
    local x,y,i=e.x,e.y,e.index
    local alpha=1-u*u
    local swell=if quiet then 1 else math.min(1,u*5+.3)
    if e.key=="Hold R" then
        totality(a,e,u,quiet)
    elseif e.key=="Hold L" then
        rim(a,x,y,2.45,e.radius,.55,.69,ember,alpha)
        rim(a,x,y,2.58,e.radius*swell,-.4,.39,sun,alpha)
        for i=0,4 do
            local dx,dy=math.cos(i*2*pi/5),math.sin(i*2*pi/5)
            slash(a,x+dx,y+dy,x+dx*4.3*swell,y+dy*4.3*swell,2.77,.24,sun,alpha)
        end
        star(a,x,y,4.4,white,alpha)
    elseif e.key=="Q" then
        -- The two verdicts have different eyes and head ornaments.
        local s=if i==1 then -1 else 1
        local col=if i==1 then red else sun
        local d=x+s*1.45
        local v=y+3.1+swell*.95+u*.75
        rim(a,x,y,2.3,e.radius*swell,pi*.3+s*u,.55,col,alpha)
        stamp(a,d,v,-.88,3.76,3.46,0,col,alpha,true)
        stamp(a,d,v,-.35,3.28,3.03,0,night,alpha,true)
        for b=-1,1,2 do
            stamp(a,d+.67*b,v+.17,1.04,.84,.31,b*.39,col,alpha)
            if i==1 then
                slash(a,d+b,v+1,d+b*1.68,v+2.37,.56,.5,ember,alpha)
            else
                slash(a,d+b*1.3,v,d+b*3,v+1.39,.56,.52,white,alpha)
            end
        end
        if i==2 then rim(a,d,v+2.36,1.34,1.6,.1,.38,sun,alpha,.27) end
        slash(a,d,v-1.17,x,y,.5,.43,col,alpha)
        star(a,x,y,3,col,alpha)
    elseif e.key=="E" then
        if i==1 then
            slash(a,e.originX,e.originY,x,y,-1,.8,red,alpha)
            slash(a,e.originX,e.originY,x,y,-.86,.24,sun,alpha)
            rim(a,x,y,.5,e.radius,0,.5,ember,alpha,.44)
        else
            local h=(4.6+(i%3)*1.33)*swell*(1-.38*u)
            local side=if i%2==0 then -1 else 1
            local tx=x+side*h*.16
            slash(a,x,y,tx,y+h,-1.05,1.59,night,alpha)
            slash(a,x+.43*side,y,tx+.46*side,y+h,-.84,.68,slate,alpha)
            slash(a,x-.61*side,y,tx-.42*side,y+h,-.63,.29,ember,alpha)
            slash(a,tx-.42*side,y+h,tx+.2*side,y+h+1.14,-.47,.26,sun,alpha)
            slash(a,x,y+.26,x+side*.68,y+h*.49,.22,.18,red,alpha)
            local tip=y+math.max(.18,7-u*31)
            slash(a,x,tip,x-side*1.29,tip+4.6,2.38,.4,brass,alpha)
            slash(a,x,tip,x-side*.88,tip+3.3,2.52,.17,white,alpha)
            star(a,x,y+.4,2.65,sun,alpha)
        end
    elseif e.key=="R" then
        if i==1 then
            slash(a,e.originX,e.originY,x,y,-1.3,1.42,brass,.56*alpha)
            slash(a,e.originX,e.originY,x,y,-1,.34,white,alpha)
            star(a,x,y,4.3,sun,alpha)
        else
            local radius=e.radius*swell
            local k=if quiet then .18 else .18+.53*u
            rim(a,x,y,2.5,radius,k,1.32,ember,alpha)
            rim(a,x,y,2.55,radius*.92,-k,.79,sun,alpha)
            rim(a,x,y,2.58,radius*.74,-k,.45,white,alpha)
            for j=1,8 do
                local ang=k+j*pi*.25
                local dx,dy=math.cos(ang),math.sin(ang)
                local w=radius*(if j%2==0 then 1.41 else 1.2)
                stamp(a,x+dx*radius*.84,y+dy*radius*.84,2.74,radius*.19,radius*.59,ang,night,alpha)
                for s=-1,1,2 do
                    slash(a,x+radius*(dx*.91-dy*.18*s),y+radius*(dy*.91+dx*.18*s),x+dx*w,y+dy*w,2.95,.34,
                        if s==1 then sun else brass,alpha)
                end
                stamp(a,x+dx*w,y+dy*w,3.13,.55,.55,ang+pi*.25,white,alpha)
            end
        end
    elseif e.key=="T" then
        local d=8/math.sqrt(2)
        for s=-1,1,2 do
            local col=if s<0 then red else gold
            slash(a,x-d,y-d*s,x+d,y+d*s,-1,2.5,col,.28*alpha)
            slash(a,x-d,y-d*s,x+d,y+d*s,2.36,1.12,col,alpha)
            slash(a,x-d,y-d*s,x+d,y+d*s,2.55,.33,white,alpha)
            for j=-1,1,2 do
                star(a,x+d*j,y+d*j*s,2.9,col,alpha)
                local r=d*(1+.22*u)
                slash(a,x+r*j,y+r*j*s,x+r*j+j,y+r*j*s-j*s,2.72,.39,sun,alpha)
            end
        end
        star(a,x,y,5.7,sun,alpha)
    end
end

function Eclipse.event(self,e)
    local f=self.slots[e.slot]
    if not f or not e.x or not e.y then return end
    local a=eclipse(f)
    local pulse=e.phase=="blast"
    local tint=if e.key=="L" or e.key=="Hold L" or e.key=="E" then ember else sun
    if e.phase=="fire" then
        self:flash(e.x,e.y,tint,4,3.3,V(0,.17,0),.42)
        if e.key~="Hold R" then return end
    elseif e.phase~="pull" then
        self:flash(e.x,e.y,tint,if pulse then 25 elseif e.key=="E" then 4 else 10,
            if pulse then 13 else 4.4,V(0,.54,0),.29)
    end
    local list=a.events
    if e.key=="Hold R" then
        for j=#list,1,-1 do
            if list[j].e.key=="Hold R" and list[j].e.parentId==e.parentId then table.remove(list,j) end
        end
    end
    local life=if e.phase=="fire" then 14/60 elseif e.phase=="pull" then .5 elseif pulse then .6
        elseif e.key=="Q" then .43 elseif e.key=="E" then .30 elseif e.key=="R" then (if e.index==1 then .21 else .46) else .37
    if #list>=10 then table.remove(list,1) end
    table.insert(list,{e=e,age=0,life=life})
end

-- One world-space eclipse per charging Vesper. The live actor owns the center and release.
local function chargeArt(anchor)
    local board=Instance.new("BillboardGui")
    board.Name="Totality halo"
    board.Adornee=anchor
    board.MaxDistance=680
    board.AlwaysOnTop=false
    board.LightInfluence=0
    board.Enabled=false
    local function disc(name,size,tint,alpha,z)
        local f=Instance.new("Frame")
        f.Name=name
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale(.5,.5)
        f.Size=UDim2.fromScale(size,size)
        f.BackgroundColor3=tint
        f.BackgroundTransparency=alpha
        f.BorderSizePixel=0
        f.ZIndex=z
        Instance.new("UICorner",f).CornerRadius=UDim.new(.5,0)
        f.Parent=board
        return f
    end
    local corona=disc("Corona",1,red,.84,1)
    local penumbra=disc("Penumbra",.88,ember,.6,2)
    local ring=disc("Solar rim",.79,Color3.new(1,1,1),0,3)
    local light=Instance.new("UIGradient")
    light.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,white),ColorSequenceKeypoint.new(.38,sun),
        ColorSequenceKeypoint.new(.76,red),ColorSequenceKeypoint.new(1,brass)})
    light.Rotation=-38
    light.Parent=ring
    local core=disc("Black sun",.685,C(8,4,15),0,4)
    local shade=Instance.new("UIGradient")
    shade.Color=ColorSequence.new(Color3.new(.08,.08,.18),Color3.new(1,1,1))
    shade.Rotation=108
    shade.Parent=core
    local glint=disc("Solar bead",.089,white,0,5)
    local flare=disc("Gold trail",.055,sun,0,5)
    board.Parent=anchor
    return {board=board,glint=glint,flare=flare,corona=corona,penumbra=penumbra,ring=ring,core=core}
end

local function drawCharge(a,p,t,actor)
    local art=a.charge or chargeArt(a.root)
    a.charge=art
    local fill=math.clamp(p.charge or 0,0,1)
    local center=actor and actor.nativeTotalityVisible and actor.ringChargeCenter
    local unit=actor and actor.world and actor.world.scale or 8.3/5.85
    -- Leave the authored Totality mesh visible. Use the opaque eclipse only on fallback rigs.
    local native=center~=nil and center~=false
    if art.native~=native then
        art.native=native
        art.core.Visible=not native
        art.ring.Visible=not native
        art.corona.BackgroundTransparency=if native then .94 else .84
        art.penumbra.BackgroundTransparency=if native then .9 else .6
    end
    if not center then
        center=V(p.x,p.y+8.6*unit*(p.gravity or 1),0)
    end
    local cam=workspace.CurrentCamera
    -- Move the disc in front of the mesh along its own view ray to preserve projection.
    art.board.StudsOffsetWorldSpace=if cam then center+(cam.CFrame.Position-center)*.006 else center
    local diameter=(4.8+3.6*fill)*(unit/(8.3/5.85))
    art.board.Size=UDim2.fromScale(diameter,diameter)
    local angle=if reducedFlashes() then -1.1 else t*1.8
    art.glint.Position=UDim2.fromScale(.5+.369*math.cos(angle),.5+.369*math.sin(angle))
    art.flare.Position=UDim2.fromScale(.5+.369*math.cos(angle-.23),.5+.369*math.sin(angle-.23))
    art.board.Enabled=true
end

function Eclipse.draw(f,p,state,t,dt,slot,active,actor)
    if p.code~="Vesp" and not f.eclipse then return end
    local a=eclipse(f)
    local old,oldm=a.n,a.m
    a.n,a.m=0,0
    local quiet=reducedFlashes()
    if p.code=="Vesp" and active and not p.hidden and p.action=="heavyCharge" and state.winner==nil then
        drawCharge(a,p,t,actor)
    elseif a.charge then
        a.charge.board.Enabled=false
    end
    if p.code=="Vesp" and active and not p.hidden then
        local seen={}
        for _,o in state.shots or {} do
            if o.slot==slot and (not o.code or o.code=="Vesp") then
                local native=actor and actor.api and actor.api.nativeMissile and actor.api.nativeMissile(actor,o,t,quiet)
                if native then seen[o.id]=true else missile(a,o,t,quiet) end
            end
        end
        if actor and actor.api and actor.api.trimNativeMissiles then actor.api.trimNativeMissiles(actor,seen) end
        for j=#a.events,1,-1 do
            local q=a.events[j]
            local u=math.clamp(q.age/q.life,0,1)
            local native=actor and actor.nativeTotalityVisible and q.e.key=="Hold R"
                and actor.nativeTotalitySerial~=nil and actor.nativeTotalitySerial==(q.e.parentId or q.e.tick)
            native=native or (actor and actor.nativeKitVisible and actor.nativeKitKey==q.e.key
                and actor.nativeKitSerial~=nil and actor.nativeKitSerial==(q.e.parentId or q.e.tick))
            if not native then contact(a,q.e,u,quiet) end
            q.age+=dt
            if q.age>=q.life then table.remove(a.events,j) end
        end
        if p.action=="attackCharge" then
            local fill=math.clamp(p.charge or 0,0,1)
            local x,y=p.x+p.face*2.6,p.y+4.5*(p.gravity or 1)
            local r=1.13+fill*1.31
            local spin=if quiet then 0 else t*4.7
            rim(a,x,y,2.24,r,spin,.29+.31*fill,ember,.85)
            if fill>=.999 then star(a,x,y,4,sun,1) end
        end
    else
        table.clear(a.events)
        if actor and actor.api and actor.api.trimNativeMissiles then actor.api.trimNativeMissiles(actor,{}) end
    end
    for j=a.n+1,old do a.parts[j].Transparency=1 end
    for j=a.m+1,oldm do a.links[j].beam.Enabled=false end
end

function FX:event(e)
    if e.kind=="vesper" then Eclipse.event(self,e) return end
    if e.kind=="win" then return end
    local color=palette[self.sides and self.sides[e.slot] or e.slot] or gold
    if e.kind=="ko" then
        local x,y=math.clamp(e.x,-78,78),math.clamp(e.y,-43,43)
        self:flash(x,y,color,29,17,V(-x/12,-y/10,0),.2)
    elseif e.kind=="hit" or e.kind=="block" then
        if e.signature and self.slots[e.slot] and Kits.air[e.code] then return end
        local r=math.atan2(e.vy or 0,e.vx or 0)
        self:flash(e.x,e.y,if e.kind=="block" then palette[self.sides and self.sides[e.target] or e.target] or color else color,
            if e.kind=="block" then 7 else 14,math.clamp(6+(e.damage or 0)*.32,6,16),V((e.vx or 0)*.036,(e.vy or 0)*.03,0),r)
    elseif e.kind=="thirdJump" then
        highJump(self,e)
    elseif e.kind=="doubleJump" or e.kind=="jump" or e.kind=="special" then
        self:flash(e.x,e.y,color,if e.kind=="jump" then 4 else 8,3,V(0,-2,0),-.7)
    elseif e.kind=="respawn" then
        self:flash(e.x,e.y+4,color,10,5,V(0,4,0),.6)
    end
end
-- Same committed floor lane and air action as the cast pose and blade test.
-- Sample the fighter frame, so hitstop holds the streak with the weapon.
local function weaponTrail(f,p,k,ranged,x,y,z)
    local age=p.frame-(p.wind or 1)
    if age< -2 or age>=6 then return end
    local floor=Kits.ground[p.code]
    local tune=floor and floor[p.floorMove]
    local axis=tune and tune.axis
    local air=p.airStrike
    local face=if air=="Backstrike" then -p.face else p.face
    local g=p.gravity or 1
    local calm=reducedFlashes()
    local strong=p.action=="heavy"
    local u=if calm then .88 else 1-(1-math.clamp((age+3)/4,0,1))^2
    local tail=if calm then .42 else math.max(0,u-.72+math.max(age-1,0)*.13)
    local fade=math.min(1,(age+3)/3,(6-age)/5)
    local width=(if strong then .9 else .59)*fade*(if calm then .56 else 1)
    local reach=p.airReach or p.floorReach or (p.formRange and p.formRange+2 or k.duelRange)*(if tune then tune.reach else 1)
    -- A shot leaves a short release mark, never a second projectile.
    if ranged then reach=math.min(reach,if axis=="J" then 3.6 else 5.2) end
    local rx,ry,offset,span=reach,2.35,.82,-1.23
    local sweep=air=="Sweep" and not strong
    if axis=="U" or air=="Launcher" or air=="Spike" then
        local sign=if air=="Spike" then -1 else 1
        rx,ry,offset,span=reach*(if air then .41 else .52),reach*sign,.12,1.32
    elseif axis=="D" then
        -- Blade sweeps finish inside the -1.1 to -4.2 shin band. A low
        -- arrow descends to the shallower, authored projectile direction.
        local drop=if ranged then math.abs(p.aimY or 0)*reach else 3.65
        y-=g*drop
        ry,offset,span=if ranged then -2 else -2.45,-pi*.5,pi*.5
    elseif sweep then
        ry,offset,span=reach,-1.64,3.1
    elseif axis=="J" then
        ry,offset,span=.29,-1.3,1.3
        y+=(p.aimY or 0)*reach*.77
        width*=.74
    end
    local list=f.blades
    local art=Kits.air[p.code]
    if art and f.trailArt~=art then
        f.trailArt=art
        f.trailTint=ColorSequence.new(rgb24(art.tone),rgb24(art.light))
    end
    for pair=0,(if sweep and not calm then 1 else 0) do
        local i=pair*2+1
        local a=offset+pair*pi
        local lo,hi=a+span*tail,a+span*u
        local ribbon=list[i]
        if art then
            ribbon.original=ribbon.original or ribbon.beam.Color
            ribbon.beam.Color=f.trailTint
        end
        arc(ribbon,x,y,z,face*rx,g*ry,lo,hi,width,if calm then .48 else .12)
        if not calm then arc(list[i+1],x,y,z+.1,face*rx*.96,g*ry*.96,lo,hi,width*.26,.12) end
    end
end

-- Match the server's body center without moving attack trails.
local function defenseGeometry(p)
    local scale=p.bossScale or 1
    return p.y+4*scale*(p.gravity or 1),scale
end

local function trails(f,p,t)
    local list=f.blades
    for _,v in list do
        v.beam.Enabled=false
        if v.original then v.beam.Color=v.original v.original=nil end
    end
    if p.strokeReach or not visiblePlayer(p) then return end
    local x,y,q=p.x,p.y+4*(p.gravity or 1),p.action
    local flip=if p.face>0 then 0 else pi
    local z=3.8
    -- Match the SAFE readout through the last protected tick. Ordinary
    -- invulnerability can end sooner or come from a different action.
    if p.spawnGuard and p.spawnGuard>0 then
        if not visiblePlayer(p) then return end
        local calm=reducedFlashes()
        local half=if calm then 1.06 else .62+.8*math.clamp(p.spawnGuard/180,0,1)
        local center,scale=defenseGeometry(p)
        local r=(if q=="shield" then 6 else 4.65)*scale
        -- Side brackets leave the face and feet visible. Reuse the last
        -- pair of beams so a shield or recovery can keep the first two.
        for k=1,2 do
            local middle=(k-1)*pi
            arc(list[k+2],x,center,3,r,r,middle-half,middle+half,.38,if calm then .32 else .16)
        end
        if q~="shield" and q~="special" then return end
    end
    local k=Kits.get(p.code)
    local ranged=p.form=="ranged" or (k and k.ranged and p.form~="E002")
    if p.grabbed or p.grabbing then
        local r=if p.grabbed then 3.8 else 2.2
        local center=x+(if p.grabbing then p.face*2.8 else 0)
        for i=1,2 do
            local a=i*pi+(if Gui.ReducedMotionEnabled then 0 else t*5)
            arc(list[i],center,y,z,r,r*.7,a,a+2.8,.52,.12)
        end
        return
    end
    local casting=q=="heavy" or q=="attack"
    local pulse=ranged and k and (k.form=="staff" or p.code=="HC33")
        and (p.airStrike=="Sweep" or p.airStrike=="Backstrike")
    if casting and k and (p.floorMove or p.airStrike) and not pulse then
        weaponTrail(f,p,k,ranged,x,defenseGeometry(p),z)
        return
    end
    if ranged and (casting or q=="heavyCharge") then
        if pulse then
            local back=p.airStrike=="Backstrike"
            local u=math.clamp((p.frame-(p.wind or 1)+2)/10,0,1)
            local r=(back and 6 or Kits.air[p.code].tune[1])*(.6+.4*u)
            for i=1,2 do arc(list[i],x+(back and -Kits.air[p.code].tune[5]*p.face or 0),y,z,r,r,i*pi,i*pi+3,.7*math.sin(u*pi),.15) end
        end
        return
    end
    if casting then
        local strong=q=="heavy"
        local r=strong and 10.7 or 8.9
        local d=math.clamp((p.frame-(strong and 4 or 2))/(strong and 10 or 8),0,1)
        if d>0 and d<1 then
            local head=flip+p.face*(1.16-2.22*d)
            local tail=head+p.face*math.min(1.34,d*3.5)
            local width=math.sin(d*pi)*(strong and .95 or .52)
            arc(list[1],x,y,z,r,6,tail,head,width,.1)
            arc(list[2],x,y,z+.1,r-.6,5.7,tail,head,width*.24,.06)
        end
    elseif q=="special" and p.frame<18 then
        for k=1,2 do
            local a=p.frame*.32+k*pi
            arc(list[k],x,y-2,z-k*2,5.9,6,a,a+2.2,(1-p.frame/18)*.88,.19)
        end
    elseif q=="heavyCharge" then
        local amp=p.charge
        for k=1,2 do
            local a=t*5+k*pi
            arc(list[k],x,y-3.5,2,4+amp,1.4,a,a+2,.23+.25*amp,.15)
        end
    elseif q=="shield" or p.invuln>14 then
        local center,scale=defenseGeometry(p)
        local r=(if q=="shield" then 4.2+p.shield*.011 else 4.3)*scale
        for k=1,2 do
            local a=t*2+k*pi
            arc(list[k],x,center,3,r,r,a,a+2.98,.28,.14)
        end
    end
end
function FX:draw(state,t,dt,surfaces,actors)
    local floors=surfaces or Stage.sample(self.id,state.time,state.ringMap)
    for i,p in state.players do
        local f=self.slots[i]
        local active=not p.concealed and p.stocks>0 and p.respawn==0
        f.shield.Transparency=if active and p.action=="shield" then .81 else 1
        if f.shield.Transparency<1 then
            local center,scale=defenseGeometry(p)
            f.shield.CFrame=F(p.x,center,0)
            f.shield.Size=Vector3.one*((8.4+p.shield*.022)*scale)
        end
        local angle=0
        if self.id>=8 then
            -- Resolve the named support first. At an intersection, do not
            -- draw the contact blob through the nearer passing platform.
            local g=p.gravity or 1
            local chosen,nearest=nil,17
            if active and not p.gateAt and not p.hookAt then
                for _,r in floors do
                    if (r.gravity or 1)~=g or r.b-r.a<.015 or p.x<r.a or p.x>r.b then continue end
                    local y=r.c+(p.x-r.a)*(r.d-r.c)/(r.b-r.a)
                    local distance=(p.y-y)*g
                    if r.id==p.ground and math.abs(distance)<2.5 then
                        chosen,nearest=r,math.max(0,distance)
                        break
                    end
                    if distance>=-.24 and distance<nearest then
                        chosen,nearest=r,math.max(0,distance)
                    end
                end
            end
            if chosen then
                local slope=(chosen.d-chosen.c)/(chosen.b-chosen.a)
                local half=2.86/math.sqrt(1+slope*slope)
                local left,right=math.max(chosen.a,p.x-half),math.min(chosen.b,p.x+half)
                local x=(left+right)*.5
                local y=chosen.c+(x-chosen.a)*slope
                angle=math.atan(slope)
                local width=(right-left)*math.sqrt(1+slope*slope)
                f.shadow.Size=V(math.max(.05,width),.46,.15)
                f.shadow.CFrame=F(x,y+.04*g,-.38)*R(0,0,angle)
                f.shadow.Transparency=math.clamp(.32+nearest*.04,.32,.99)
            else
                f.shadow.Transparency=1
            end
        else
            local ground
            for _,s in floors do
                if p.x>=s.a and p.x<=s.b then
                    local slope=(s.d-s.c)/(s.b-s.a)
                    local y=s.c+(p.x-s.a)*slope
                    if y<=p.y+.38 and (not ground or ground<y) then ground,angle=y,math.atan(slope) end
                end
            end
            if active and ground and p.y-ground<17 then
                f.shadow.CFrame=F(p.x,ground+.07,-2.2)*R(0,0,angle)
                f.shadow.Transparency=math.clamp(.36+(p.y-ground)*.037,.25,.99)
            else f.shadow.Transparency=1 end
        end
        trails(f,p,t)
        strokeDraw(f,p,state,t,i,active)
        if state.winner~=nil then f.impact,f.flight=nil,nil end
        drawImpact(self,f,p,t)
        if state.winner==nil then drawFlight(self,f,p,t) else hideParts(f.flightStrokes) hideParts(f.flightCore) end
        drawKO(self,f,t)
        highDraw(f,active,dt)
        Eclipse.draw(f,p,state,t,dt,i,active,actors and actors[i])
        airDraw(self,f,p,state,dt,active,angle)
    end
    if state.winner~=nil then self.recoveryLabel.Enabled=false
    elseif self.seat and state.players[self.seat] then recoveryCue(self,state.players[self.seat],floors) end
    for k,o in self.live do
        o.t+=dt
        local a=math.clamp(o.t/o.life,0,1)
        if a>=1 then
            o.part.Transparency=1
            self.live[k]=nil
        else
            o.part.Transparency=if o.calm or options:GetAttribute("ReducedFlashes")==true then .4+.6*a*a else a*a
            o.part.Size=V(math.max(.04,o.length*(1-a)),o.part.Size.Y,.09)
            o.part.CFrame=F(o.start+o.dir*(1-(1-a)^3)-V(0,2.4*a*a,0))*R(0,0,o.rotation)
        end
    end
end
function FX:close()
    self.model:Destroy()
    table.clear(self.live)
end
return FX
