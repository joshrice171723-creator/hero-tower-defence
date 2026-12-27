-- Night Tyrant only. Cosmetic state belongs to a live visible actor or a
-- borrowed slot. Clear associations on reset, expiry or loss of the source.
local Night={}
local Surface=require(script.Parent:WaitForChild("FootSurface"))
local V,F,R,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local up=V(0,1,0)
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local ink,violet,orchid,blue=rgb(44,9,97),rgb(119,28,246),rgb(226,99,255),rgb(105,230,255)
local pearl=rgb(241,215,255)
local outer=ColorSequence.new(ink,rgb(178,45,255))
local inner=ColorSequence.new(rgb(105,16,239),rgb(255,173,252))
local spark=ColorSequence.new(blue,pearl)
local blade=ColorSequence.new(orchid,blue)
local function quiet()
    return gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
end
function Night.active(a)
    return a and a.code=="Udre" and a.visualTier=="Legendary" and a.wasHero
        and not a.stand and not a.retired
end

-- Native ribbon follows the rigid mesh's actual blade markers. The fixed
-- shoulder-to-grip transform is already authored into Arm.L.
function Night.detach(j)
    if not j.trail then return end
    j.trail.Enabled=false
    j.trail:Clear()
    j.trail.Attachment0,j.trail.Attachment1=nil,nil
end
local key=NumberSequenceKeypoint.new
local mantle=NumberSequence.new({
    key(0,1),key(.18,.72),key(.45,.44),key(.76,.65),key(1,1),
})
function Night.fit(j,a)
    j.night=Night.active(a)
    if not j.night then return end
    j.sparks.Color=spark
    j.sparks.Acceleration=V(0,13,0)
    j.sparks.Size=NumberSequence.new(.68,.035)
    j.sparks.Speed=NumberRange.new(4,7)
    j.sparks.Brightness=2.48
    for i,line in j.beams do
        line.Color=if i<=2 then inner elseif i<=4 then outer elseif i<=6 then spark else blade
        if i==3 or i==4 then line.Transparency=mantle end
        line.Segments=12
        line.Brightness=if i<=2 then 2.5 elseif i<=4 then 1.61 else 2.98
        line.LightEmission=if i<=4 then .13 else .43
    end
    local arm=a.legs and a.legs.arms and a.legs.arms[-1]
    if not arm or input.TouchEnabled then return end
    local tip=arm.group:FindFirstChild("Tip",true)
    local base=arm.group:FindFirstChild("Blade",true)
    if not (tip and base and tip:IsA("Attachment") and base:IsA("Attachment")) then return end
    if not j.trail then
        local tr=Instance.new("Trail")
        tr.Enabled=false
        tr.Lifetime=.162
        tr.MinLength=.075
        tr.MaxLength=14
        tr.LightInfluence=0
        tr.LightEmission=.46
        tr.FaceCamera=false
        tr.Color=blade
        tr.WidthScale=NumberSequence.new(1,.06)
        tr.Transparency=NumberSequence.new(.07,1)
        tr.Parent=j.p
        j.trail=tr
    end
    j.trail.Attachment0,j.trail.Attachment1=base,tip
    j.previous=nil
end
local function wave(t,birth,duration)
    if not birth then return 0 end
    local u=(t-birth)/duration
    if u<=0 or u>=1 then return 0 end
    return math.sin(math.pi*u^.63)*(1-u*.54)
end

-- The view only supplies yaw. Build the two banks in world-up space.
-- Back lobes wrap from behind the shoulders to the flanks. Front lobes
-- stay outside the face and the middle of the chest.
function Night.body(j,center,view,now,still,count)
    local a,h=j.actor,j.h
    local look=view.LookVector
    local flat=V(look.X,0,look.Z)
    local yaw=flat.Magnitude>.01 and CFrame.lookAt(V(),flat) or F()
    j.p.CFrame=F(center+up*(h*.45))*yaw
    if j.trail then
        local gap=j.previous and (center-j.previous).Magnitude>12
        local swinging=a.pulse and (not a.casting or a.castRole=="gale") and a.motionContactAt
            and now>=a.pulse and now<a.motionContactAt+.112
        j.trail.Enabled=not still and not gap and count==8 and swinging==true
        if gap or still then j.trail:Clear() end
        j.previous=center
    end
    if j.lastFlame and (still or now-j.lastFlame<.032) then return end
    j.lastFlame=now
    -- The two outside flames converge on the actual sword tip while
    -- energy is drawn in. Release the hot and dark layers on different
    -- beats. Reading the local pose never advances the action clock.
    local elapsed=if not still and a.nightCast then now-a.nightCast else math.huge
    local gather=if elapsed>=0 and elapsed<.138 then (1-elapsed/.138)^.55 else 0
    local cast=wave(elapsed,.071,1.16)
    local afterglow=wave(elapsed,.194,1.24)
    local surge=still and 0 or math.max(wave(now,a.nightImpact,.56),cast)
    local compression=if still then 0 else .16*(a.wind or 0)+.19*gather
    local charged
    local tip=j.trail and j.trail.Attachment1
    if gather>0 and tip and tip.Parent and a.casting and a.castRole=="gale" then
        local frame=j.p.CFrame
        local delta=tip.WorldPosition-frame.Position
        if delta.Magnitude<h*1.52 then
            charged=V(delta:Dot(frame.RightVector),delta:Dot(frame.UpVector),-delta:Dot(frame.LookVector))
        end
    end
    local t=still and 0 or now
    -- Tall outer pennants recede behind the wings. Hot cores climb in
    -- front of their roots. One shorter tongue travels up either flank.
    -- S bends reverse at the waist, leaving a clear channel over the face.
    for i=1,count do
        local side=i%2==0 and 1 or -1
        local band=math.ceil(i*.5)
        local phi=t*(5.2+band*.83)+i*1.42+j.phase
        local wavelet=math.sin(phi+.54*math.sin(1.73*phi))
        local billow=math.cos(phi*.73)
        local offset,rise=.085*wavelet,.115*billow
        local x,y,z,tx,ty,tz,bend,width
        if band==2 then
            x,y,z=.164,-.36,-.12
            tx,ty,tz=.415+offset,.773+rise,-.22
            bend,width=.61,.401
        elseif band==1 then
            x,y,z=.205,-.4,.25
            tx,ty,tz=.362+offset,.691+rise,.015
            bend,width=.48,.269
        elseif band==3 then
            local cycle=if still then .43 else (t*1.86+j.phase+i*.5)%1
            local climb=cycle^.74
            local heat=math.sin(math.pi*cycle)
            local curl=math.sin(5.4*climb+side*.62)
            x,y,z=.19+.091*climb,-.34+.61*climb,.29
            tx=.329+.091*curl+.054*wavelet
            ty,tz=.17+.71*climb+.049*billow,.19-.24*climb
            bend,width=.22+.093*heat,.142*heat*(1+.29*surge)
        else
            local drift=still and .42 or (t*1.47+i*.41+j.phase)%1
            local hot=math.sin(math.pi*drift)
            x,y,z=.318+.129*drift,-.36+drift*.74,.255
            tx,ty,tz=.52+.072*wavelet,.16+drift*.65,.187
            bend,width=.211,.134*hot+.109*surge
        end
        local burst=if band==2 then math.max(afterglow,surge*.73) else surge
        local push=1+burst*.34+afterglow*.125-compression
        local low=F(side*x*h,y*h,z*h)
        local high=F(side*tx*h*push,(ty+.21*burst+.14*cast-.61*compression)*h,(tz-.068*cast)*h)
        if band==4 and charged then
            low=F(side*h*.29,-.21*h,h*.26)
            high=F(charged)
            width,bend=.065+.119*gather,.54
        end
        j.nodes[2*i-1].CFrame=low*R(0,-side*.32,1.57-side*(.94+.31*wavelet))
        j.nodes[2*i].CFrame=high*R(0,side*.62,1.57-side*(.94+.42*billow))
        local beam=j.beams[i]
        beam.Width0,beam.Width1=width*h*(1+.145*wavelet+.24*burst),.002*h
        beam.CurveSize0,beam.CurveSize1=bend*h*push,bend*h*(.8+.17*wavelet)
        if band==4 then
            if charged then
                j.nodes[2*i].CFrame=high*R(0,side*.35,1.57+side*.88)
                beam.Color=spark
                beam.Width1=.037*h
            else
                beam.Color=blade
            end
        end
    end
end

-- One original 4x4 atlas (128x128 RGBA). Each frame is a decaying,
-- torn crescent and a four-point core. No asset lookup or remote content.
local function pixels()
    local data=buffer.create(128*128*4)
    local clamp=math.clamp
    for y=0,127 do
        for x=0,127 do
            local frame=math.floor(y/32)*4+math.floor(x/32)
            local t=frame/15
            local u,v=(x%32-15.5)/16,(y%32-15.5)/16
            local r=math.sqrt(u*u+v*v)
            local a=math.atan2(v,u)
            local flare=math.abs(math.cos(2*a+.47))^15
            local edge=.14+.59*(1-(1-t)^3)+.052*math.sin(7*a+4*t)
            local shell=clamp(1-math.abs(r-edge)/(.16-.09*t),0,1)
            local rip=clamp(.54+.71*math.cos(3*a-3*t)+.23*math.sin(11*a),0,1)
            local core=clamp(1-r/(.235+.63*flare),0,1)*(1-t)^2
            local light=math.max(core,shell*rip*(1-t)^.57)
            local hot=clamp(2.1*core+.44*light,0,1)
            local index=(128*y+x)*4
            buffer.writeu8(data,index,151+94*hot)
            buffer.writeu8(data,index+1,60+176*hot)
            buffer.writeu8(data,index+2,255)
            buffer.writeu8(data,index+3,245*light)
        end
    end
    return data
end
local atlas,attempted
local function flipbook(host)
    if attempted and not atlas then return end
    attempted=true
    local first=not atlas
    local sprite=Instance.new("ParticleEmitter")
    sprite.Enabled=false
    local ok=pcall(function()
        local size=Vector2.new(128,128)
        if not atlas then
            atlas=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
            atlas:WritePixelsBuffer(Vector2.zero,size,pixels())
        end
        sprite.TextureContent=Content.fromObject(atlas)
        sprite.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid4x4
        sprite.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
        sprite.FlipbookBlendFrames=true
        sprite.Rate=0
        sprite.Speed=NumberRange.new(0)
        sprite.Lifetime=NumberRange.new(.34)
        sprite.LightInfluence=0
        sprite.LightEmission=.42
        sprite.Size=NumberSequence.new(5.2,7.8)
        sprite.Parent=host
    end)
    if ok then return sprite end
    sprite:Destroy()
    if first and atlas then atlas:Destroy() atlas=nil end
end
-- One sword fracture and one spell wake. Borrow only unused trace capacity.
-- New impacts refresh their own mark. Active attacks always take priority.
local ash={}
local purple,coal=rgb(156,60,248),rgb(43,18,78)
local bright=rgb(232,143,255)
local function drop(index,release)
    local mark=ash[index]
    if mark and mark.parts then Night.release(mark) release(mark.parts) end
    ash[index]=nil
end
function Night.clearAsh(release)
    drop(1,release)
    drop(2,release)
end
function Night.reserve(budget,release)
    for index=2,1,-1 do
        local mark=ash[index]
        if not mark or not mark.parts then continue end
        if #mark.parts>budget then drop(index,release) else budget-=#mark.parts end
    end
    return budget
end
function Night.imprint(actor,point,now,gale,origin)
    if not Night.active(actor) then return end
    local index=gale and 2 or 1
    local mark=ash[index] or {}
    Night.release(mark)
    mark.actor,mark.point,mark.born=actor,point,now
    mark.origin=origin or actor.now.Position
    mark.life=if gale then 4.65 else 3.45
    mark.ready,mark.sample=false,nil
    ash[index]=mark
end

-- Asymmetric fork in the incoming direction. A dark, tapered break in the
-- snow carries a finer incandescent seam. No closed ring or targeting shape.
-- Coordinates use the incoming direction as -Z. The endpoint is the
-- origin of the spell pattern. Its broken spine runs back toward the
-- source on the actual cast line, well inside the confirmed fan.
local bladeCut={
    {0,0,2.84,-2.05,1.34},{2.84,-2.05,5.66,-1.48,.81},
    {0,0,-3.08,1.64,1.08},{-3.08,1.64,-4.76,3.82,.62},
    {2.84,-2.05,3.77,-4.27,.58},
}
local galeCut={
    {0,0,2.28,5.64,2.42},{2.28,5.64,-2.91,18.44,1.96},
    {-2.91,18.44,.79,22.32,1.76},{.79,22.32,-1.76,29.89,1.42},
    {-1.76,29.89,.89,43.33,1.25},{.89,43.33,0,49,1.08},
    {0,0,-4.82,3.78,1.74},{-4.82,3.78,-10.52,2.15,.86},
    {2.28,5.64,7.21,3.22,1.26},{-2.91,18.44,-7.42,14.55,1.04},
    {.79,22.32,6.68,18.77,.78},
}
local function ground(pos)
    local y=Surface.height(pos.X,pos.Z)
    return V(pos.X,math.max(.36,y or 0)+.123,pos.Z)
end
local function split(mark,gale)
    local center=mark.point
    local aim=center-mark.origin
    local axis=F(ground(center))*R(0,math.atan2(-aim.X,-aim.Z),0)
    mark.axis=axis
    local pattern=gale and galeCut or bladeCut
    mark.plates=mark.plates or {}
    local pairs=math.min(mark.forks,#mark.parts-2*mark.forks)
    for i=1,mark.forks do
        local edge=pattern[i]
        local a=ground(axis*V(edge[1],0,edge[2]))
        local b=ground(axis*V(edge[3],0,edge[4]))
        local mid=CFrame.lookAt((a+b)*.5,b)*R(0,0,math.pi*.5)
        local width=edge[5]*1.22
        local outer,inner=mark.parts[2*i-1],mark.parts[2*i]
        outer.Material,inner.Material=Enum.Material.SmoothPlastic,Enum.Material.Neon
        outer.Shape,inner.Shape=Enum.PartType.Wedge,Enum.PartType.Wedge
        outer.Size=V(.073,width,(a-b).Magnitude+.19)
        inner.Size=V(.069,width*.55,(a-b).Magnitude+.068)
        outer.CFrame,inner.CFrame=mid,mid*F(.079,.046,0)
        outer.Color,inner.Color=coal,i%2==0 and bright or purple
        if i<=pairs then
            local plate=mark.plates[i] or {}
            plate.axis=CFrame.lookAt((a+b)*.5,b)
            plate.length=(a-b).Magnitude
            plate.settled=false
            plate.width=width
            plate.start=if gale then (6-i)*.047 else (i-1)*.019
            mark.plates[i]=plate
        end
    end
    if gale then
        mark.p,mark.base=mark.parts[2],axis.Position
        Night.start(mark)
    end
    mark.ready=true
end
-- A pair of stone lips levers up along each section of the cut. The
-- high edges expose a luminous seam. The far edges stay in the floor.
-- Reuse that section's dark undercut and its cinder. No terrain writes.
local stone,slate=rgb(117,122,154),rgb(76,71,112)
local function lift(mark,gale,age)
    local lifetime=if gale then 1.08 else .69
    for i=1,#mark.parts-2*mark.forks do
        local plate=mark.plates[i]
        if plate.settled then continue end
        local left=mark.parts[2*i-1]
        local right=mark.parts[2*mark.forks+i]
        local t=math.clamp((age-plate.start)/lifetime,0,1)
        if t>=1 then
            left.Material,left.Color=Enum.Material.SmoothPlastic,coal
            left.Size=V(.073,plate.width,plate.length+.19)
            left.CFrame=plate.axis*R(0,0,math.pi*.5)
            plate.settled=true
            continue
        end
        local rise=math.sin(math.pi*t^.59)
        for side=-1,1,2 do
            local p=if side<0 then left else right
            local irregular=math.sin(i*2.47+side*1.23)
            local height=rise*(gale and 2.38 or 1.42)*(1+.29*irregular)
            local depth=(gale and 3.21 or 2.27)*(1-.18*irregular)
            local length=math.min(gale and 7.69 or 3.68,plate.length)*(.84+.13*irregular)
            local edge=plate.width*.19+rise*.54
            local hinge=plate.axis*F(0,-.17,side*.11*length)*R(0,side*(1.57+.35*irregular),0)
            p.Shape=Enum.PartType.Wedge
            p.Material=Enum.Material.Slate
            p.Color=if side==1 then slate else stone
            p.Size=V(length,math.max(.05,height),depth)
            -- Break off one corner below the surface. The uneven exposed
            -- ridge reads as torn stone even from the overhead camera.
            local tilt=math.atan2(height*(1.19+.26*irregular),length)
            local roll=if (i+side)%3==0 then -tilt else tilt
            p.CFrame=hinge*F(0,height*.085,-(edge+depth*.5))*R(-.14*rise,0,roll)
            p.Transparency=1-.97*math.min(1,4*rise)
        end
    end
end
local function cool(mark,gale,now)
    local age=now-mark.born
    if mark.sample and age>.46 and now-mark.sample<.045 then return end
    mark.sample=now
    local fade=math.clamp(age/mark.life,0,1)
    if mark.night then Night.light(mark,age,true) end
    lift(mark,gale,age)
    local flash=math.max(0,1-age/.66)^2
    for i,p in mark.parts do
        if i<=2*mark.forks then
            local dark=i%2==1
            local pair=math.ceil(i*.5)
            if dark and pair<=#mark.parts-2*mark.forks and not mark.plates[pair].settled then continue end
            -- The far break cools first. The last line of heat runs back
            -- along the committed trace, without a second attack cue.
            local along=if gale then math.max(galeCut[math.ceil(i*.5)][2],galeCut[math.ceil(i*.5)][4])/49 else 1
            local time=if gale then math.min(1,fade/(.72+.28*along)) else fade
            p.Transparency=if dark then .105+.895*time^3 else .055+.945*time^1.72
            if not dark and age<1.14 then
                local pulse=if gale then math.max(0,1-math.abs(age-.6*along)*3.2) else flash
                local tone=if i%4==0 then bright else purple
                local heat=math.max(flash,pulse)
                p.Color=if heat>.61 then pearl elseif heat>.23 then orchid else tone
            end
            continue
        end
        -- Broken stone lifts under the spell, then settles. The same
        -- fragments become rising sparks and translucent purple wisps.
        local n=i-2*mark.forks
        if not mark.plates[n].settled then continue end
        local side=if n%2==0 then 1 else -1
        local scale=if gale then 1.44 else 1
        local row=math.floor((n-1)/2)
        local along=gale and row*15.72 or 0
        local root=V(side*(gale and 2.23 or 2.01),0,along+.91*side)
        local start=mark.plates[n].start+(gale and 1.08 or .69)
        p.Shape=Enum.PartType.Wedge
        do
            local spark=n<=2 or n==5
            local t=((age-start)*(spark and 1.57 or .86))%1
            local fire=math.sin(math.pi*t)
            local x=side*(.26+t*.84)+math.sin(n+age*3)*.51
            local curl=V(x,t*(spark and 5.14 or 3.93),.64*math.cos(age*3+n))
            p.CFrame=mark.axis*F(root+curl*scale)*R(.21*n,side*.56,side*(.19+.29*t))
            local w=spark and .35 or .96
            p.Size=V(w,spark and 1.29 or 2.87,w*.62)*(scale*math.max(.14,fire))
            p.Material=if spark then Enum.Material.Neon else Enum.Material.SmoothPlastic
            p.Color=if spark then (n==1 and pearl or orchid) else violet
            local opacity=if spark then .96 else .49
            p.Transparency=1-opacity*fire*(1-fade^1.3)
        end
    end
end
function Night.ash(now,focus,budget,take,release)
    local reduced=quiet()
    for i=2,1,-1 do
        local j=ash[i]
        if not j then continue end
        local actor=j.actor
        if not Night.active(actor) or not actor.m.Parent or now<j.born or now-j.born>=j.life
            or (focus-j.point).Magnitude>87 then
            drop(i,release)
            continue
        end
        local gale=i==2
        local low=reduced or input.TouchEnabled
        local forks=if low then (gale and 6 or 3) else (gale and 11 or 5)
        local count=forks*2+(reduced and 0 or low and 2 or gale and 6 or 4)
        if count>budget then drop(i,release) continue end
        budget-=count
        if j.parts and #j.parts~=count then
            Night.release(j)
            release(j.parts)
            j.parts,j.ready,j.sample=nil,false,nil
        end
        if not j.parts then j.parts=take(count,gale and "Gale wake" or "Blade ember",true) end
        j.forks=forks
        if not j.ready then split(j,gale) end
        cool(j,gale,now)
    end
end

local lamps={}
function Night.release(j)
    local slot=j.night
    if not slot then return end
    if slot.closed then j.night=nil return end
    if slot.sprite then slot.sprite:Clear() end
    slot.light.Enabled=false
    slot.host.Parent=nil
    slot.busy=false
    j.night=nil
end
function Night.reset()
    for _,slot in lamps do
        slot.closed=true
        slot.host:Destroy()
    end
    table.clear(lamps)
    if atlas then atlas:Destroy() atlas=nil attempted=false end
end
function Night.start(j)
    if input.TouchEnabled or quiet() then return end
    for i=1,2 do
        local slot=lamps[i]
        if not slot then
            local host=Instance.new("Attachment")
            local light=Instance.new("PointLight")
            light.Enabled=false
            light.Range=9
            light.Color=orchid
            light.Shadows=false
            light.Parent=host
            slot={host=host,light=light,sprite=flipbook(host)}
            lamps[i]=slot
        end
        if slot.busy then continue end
        j.night=slot
        slot.busy,slot.fired=true,false
        slot.host.Parent=j.p
        break
    end
end
function Night.light(j,age,gale)
    local slot=j.night
    if not slot then return end
    if slot.closed or quiet() or age>(gale and .81 or .35) then Night.release(j) return end
    slot.light.Range=gale and 21 or 9
    if gale then
        -- One lamp follows the cooling seam back towards the hero.
        local u=math.clamp((age-.13)/.68,0,1)
        slot.host.WorldCFrame=j.axis*F(0,3.34,44*u)
        slot.light.Enabled=true
        slot.light.Brightness=3.68*math.max(0,1-age/.81)^2
    else
        slot.host.WorldCFrame=F(j.base+up*2.35)
        slot.light.Enabled=age<.135
        slot.light.Brightness=2.15*math.max(0,1-age/.135)^2
    end
    if not slot.fired and slot.sprite and age<.08 then
        slot.fired=true
        slot.sprite.Size=if gale then NumberSequence.new(8.7,14.2) else NumberSequence.new(5.2,7.8)
        slot.sprite:Emit(1)
    end
end
return Night
