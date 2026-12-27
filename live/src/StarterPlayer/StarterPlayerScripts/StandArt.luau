-- A stand owns its first view until a complete clone can replace it.
-- The image probe is a loading hint. Roblox exposes no mesh GPU-ready fence.
local Pilot=require(script.Parent:WaitForChild("Pilot"))
local studio=game:GetService("RunService"):IsStudio()
local Art={}
local Baked=require(script.Parent:WaitForChild("PaidAuraArt"))
local tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local pending={}
local active,serial=0,0
local maxPending=3
local function watching(id)
    if not studio then return false end
    local trace=workspace:GetAttribute("FrostboundStandTrace")
    return trace=="Gallery" or trace==id or (trace==true and (id=="OC32" or id=="UC28" or id=="OC26"))
end

local function note(entry,event,job)
    local id=entry.pad.code
    if not watching(id) then return end
    local prior=entry.statue
    local model=job and job.model or prior
    local part=model and model:FindFirstChild(id.."_Body",true)
    local fallback=prior and prior:FindFirstChild("Awaiting mesh",true)
    local camera=workspace.CurrentCamera
    local pad=entry.pad
    local shown=false
    if camera then
        local _,onScreen=camera:WorldToViewportPoint(Vector3.new(pad.modelX/16,4+(pad.lift or 0),-pad.modelY/16))
        shown=onScreen
    end
    local readout=job and job.signal or entry.probeResult or "unknown"
    print(if pad.gallery then "Gallery322" else "Stand319",string.format("%.3f",os.clock()),id,event,
        "inFrame",shown,"mount",entry.mountId,"prior",prior and prior.Parent~=nil,
        "view",if fallback then "standby" elseif entry.detail then "rig" else "basic",
        "build",part and part:GetAttribute("ArtBuild"),"texture",part and part:GetAttribute("ArtAtlas"),
        "binding",part and part.TextureContent.SourceType.Name,
        "mesh",part and part:GetAttribute("ArtStorage"),"fidelity",part and part.RenderFidelity.Name,
        "state",model and model:GetAttribute("GalleryState"),"tier",pad.gallery,
        "parts",model and model:GetAttribute("GalleryParts"),"triangles",model and model:GetAttribute("GalleryTriangles"),
        "material",part and part.Material,"color",part and part.Color,
        "opacity",part and (1-part.Transparency)*(1-part.LocalTransparencyModifier),
        "probe",readout,"frames",job and job.frames,Pilot.standStatus(id))
end

function Art.cancel(entry)
    Baked.detach(entry)
    local job=pending[entry]
    if not job then return end
    note(entry,"cancel",job)
    pending[entry]=nil
    entry.staging=nil
    active-=1
    if job.model then job.model:Destroy() end
end

local function failed(entry,job,reason)
    entry.retryAt=os.clock()+2
    note(entry,"failed "..tostring(reason),job)
    Art.cancel(entry)
    if not entry.warned then
        entry.warned=true
        warn("Stand retained prior view",entry.pad.code,reason)
    end
end

-- Motion.stand calls init before this check. Only the cuirass receives
-- the faction tint. Allow one 8-bit step for a native Color3 round trip.
local white=Color3.new(1,1,1)
local cuirass={Color3.fromRGB(255,246,221),Color3.fromRGB(217,232,255)}
local function checkFinish(p,part)
    local body=part.Name==p.code.."_Body"
    local target=if body then cuirass[p.t] else white
    local color=part.Color
    local tolerance=1/255+1e-6
    if target and part.Material==Enum.Material.SmoothPlastic
        and math.abs(color.R-target.R)<=tolerance
        and math.abs(color.G-target.G)<=tolerance
        and math.abs(color.B-target.B)<=tolerance then return end
    error(string.format("gallery finish %s team=%s material=%s RGB=%d,%d,%d expected=%s",
        part.Name,tostring(p.t),tostring(part.Material),math.round(color.R*255),
        math.round(color.G*255),math.round(color.B*255),tostring(target)),0)
end

-- A gallery stand may publish only its exact, complete painted Cast set.
-- Validate fresh clones while detached, then repeat the check before commit.
function Art.galleryParts(p,model,staged)
    local parts=Pilot.standParts(p.code,model)
    local count=0
    for _,part in parts do
        checkFinish(p,part)
        assert(part.Transparency==0 and part.LocalTransparencyModifier==(if staged then 1 else 0),"hidden gallery part")
        count+=part:GetAttribute("PilotTriangles")
    end
    assert(count>0,"empty gallery design")
    model:SetAttribute("GalleryHero",p.code)
    model:SetAttribute("GalleryTier",p.gallery)
    model:SetAttribute("GalleryState",if staged then "Staging" else "Detailed")
    model:SetAttribute("GalleryTriangles",count)
    model:SetAttribute("GalleryParts",#parts)
    return parts
end

local function stage(job,entry,create,dress)
    local candidate=create(entry.pad)
    job.model=candidate
    job.idle=dress(candidate,entry.pad,entry.locked)
    local parts=if entry.pad.gallery then Art.galleryParts(entry.pad,candidate,false)
        else Pilot.standParts(entry.pad.code,candidate)
    job.parts=parts
    for _,part in parts do
        -- Submit the actual geometry at its real pivot while the prior view stays up.
        part.LocalTransparencyModifier=1
        job.shadows[part]=part.CastShadow
        part.CastShadow=false
    end
    if entry.pad.gallery then
        candidate:SetAttribute("GalleryState","Staging")
        job.galleryReady=true
    end
    candidate.Parent=job.parent
end

function Art.update(entry,parent,create,dress)
    local id=entry.pad.code
    if not id or entry.taken then return end
    local now=os.clock()
    if studio and now>=(entry.nextNote or 0) then
        entry.nextNote=now+.5
        if watching(id) then note(entry,"sample",pending[entry]) end
    end
    if entry.detail or entry.deferred or entry.staging or active>=maxPending or now<(entry.retryAt or 0) then return end
    if not Pilot.detailed(entry.pad) then return end
    -- Match initialStand for both draft and gallery. A world billboard
    -- can stay off camera while the actual paint is already available.
    if not Pilot.fieldReady(entry.pad) then
        entry.probeResult="screen-pending"
        return
    end
    serial+=1
    entry.mountId=serial
    local job={prior=entry.statue,parent=parent,start=now,frames=0,shadows={}}
    pending[entry]=job
    entry.staging=true
    active+=1
    local ok,reason=pcall(stage,job,entry,create,dress)
    if not ok then failed(entry,job,reason) return end
    note(entry,"staged",job)
end

local function advance(entry,job,now)
    if entry.taken or entry.statue~=job.prior or job.prior.Parent~=job.parent
        or job.model.Parent~=job.parent or not job.parent.Parent then
        Art.cancel(entry)
        return
    end
    job.frames+=1
    job.signal="screen-loaded"
    if now-job.start>=1.2 then
        job.signal="timeout-held"
        failed(entry,job,"unstable texture")
        return
    end
    -- The shared paint probe has already passed. Still submit the hidden
    -- geometry for five frames and at least 120 ms before revalidation.
    if job.frames<5 or now-job.start<.12 then return end
    if job.galleryReady then
        Art.galleryParts(entry.pad,job.model,true)
    else
        Pilot.standParts(entry.pad.code,job.model)
    end
    Pilot.standLoaded(entry.pad.code,job.parts)
    for _,part in job.parts do
        part.CastShadow=job.shadows[part]
        part.LocalTransparencyModifier=0
    end
    if job.galleryReady then
        job.model:SetAttribute("GalleryState","Detailed")
        job.signal="screen-loaded"
    end
    entry.statue,entry.idle,entry.detail=job.model,job.idle,true
    entry.probeResult=job.signal
    pending[entry]=nil
    entry.staging=nil
    active-=1
    job.prior:Destroy()
    note(entry,"swap",job)
end

function Art.render(now)
    for entry,job in pending do
        local ok,reason=pcall(advance,entry,job,now)
        if not ok then failed(entry,job,reason) end
    end
end
-- Match pick and the social gallery have separate effect policies.
local profiles=require(script.Parent:WaitForChild("PremiumProfiles"))
local gui=game:GetService("GuiService")
local touch=game:GetService("UserInputService").TouchEnabled
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local alpha=NumberSequence.new({
    NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.19,.32),
    NumberSequenceKeypoint.new(.57,.15), NumberSequenceKeypoint.new(.88,.39),
    NumberSequenceKeypoint.new(1,1),
})
local function showBaked(entry,parent,now,still)
    local statue=entry.statue
    if entry.taken or not entry.detail or not statue or not statue.Parent then
        Baked.detach(entry)
        return false
    end
    local pad=entry.pad
    local tier=tiers.byCode[pad.code]
    if tier~="Pass" and tier~="Legendary" then return false end
    if entry.auraSubject~=statue then
        local _,extent=statue:GetBoundingBox()
        entry.auraHeight=math.clamp(extent.Y,6.6,12.6)
        entry.auraSubject=statue
    end
    local feet=V((pad.modelX or pad.x)/16,(pad.lift or 0)+.35,-(pad.modelY or pad.y)/16)
    return Baked.show(entry,pad.code,tier,parent,feet,entry.auraHeight,now,still)
end
function Art.portalEnergy(parent,p)
    local tier=tiers.byCode[p.code]
    if tier~="Pass" and tier~="Legendary" then return end
    return function(entry,now)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        showBaked(entry,parent,now,still)
    end
end
local function blade(anchor,lo,hi,width,color,power)
    local a,b=Instance.new("Attachment"),Instance.new("Attachment")
    a.CFrame,b.CFrame=lo,hi
    a.Parent,b.Parent=anchor,anchor
    local flame=Instance.new("Beam")
    flame.Attachment0,flame.Attachment1=a,b
    flame.Transparency,flame.Color=alpha,color
    flame.Width0,flame.Width1=width,.06
    flame.FaceCamera,flame.Segments=true,10
    flame.LightInfluence,flame.LightEmission,flame.Brightness=0,.65,1.55*power
    flame.CurveSize0,flame.CurveSize1=3.8,2.35
    flame.Parent=anchor
    return flame
end

-- Lobby only. Two low ribbons tucked behind the plinth's front edge.
-- A separate world anchor never tints, outlines, rescales or clones the hero.
local soft=NumberSequence.new({
    NumberSequenceKeypoint.new(0,1),
    NumberSequenceKeypoint.new(.28,.76),
    NumberSequenceKeypoint.new(.72,.89),
    NumberSequenceKeypoint.new(1,1),
})
function Art.galleryEnergy(parent,p)
    local tier=p.gallery
    if tier~="Pass" and tier~="Legendary" then return end
    local design=profiles.get({code=p.code,visualTier=tier})
    if not design then return end
    local power=if tier=="Legendary" then 2 else 1
    local core=Instance.new("Part")
    core.Name="GalleryEmber_"..p.code
    core.Transparency,core.Anchored,core.CastShadow=1,true,false
    core.CanTouch,core.CanQuery,core.CanCollide=false,false,false
    core.Size=V(.1,.1,.1)
    -- The pad faces its local +Z. Hold the accent behind the feet on -Z.
    local origin=V(p.modelX/16,p.lift+.35,-p.modelY/16)
    core.CFrame=F(origin)*R(0,p.angle+math.pi*.5,0)
    local span=math.min(4.1,2.85*design.span+.34*power)
    local wisps={}
    for _,side in {-1,1} do
        local low=F(side*span*.76,.08,-.87)*R(0,0,1.57-side*.48)
        local high=F(side*span,1.58+.62*power,-1.1)*R(0,0,1.57+side*.42)
        local beam=blade(core,low,high,.19+.064*power,design.thread,1)
        beam.Enabled=false
        beam.Segments=5
        beam.Transparency=soft
        beam.Width1=.022
        beam.LightEmission=.18
        beam.CurveSize0,beam.CurveSize1=.67,.46
        beam.Brightness=0
        table.insert(wisps,beam)
    end
    core.Parent=parent
    local point=origin+V(0,3.6,0)
    local due,strength,previous=0,0,nil
    return function(entry,now)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        if showBaked(entry,parent,now,still) then
            strength=0
            for _,beam in wisps do beam.Enabled=false end
            return
        end
        if now<due then return end
        local cam=workspace.CurrentCamera
        local target=0
        if cam and entry.detail and not entry.taken and entry.statue.Parent then
            local pixel,shown=cam:WorldToViewportPoint(point)
            if shown and pixel.Z>0 then
                -- Cull only decorative energy. No camera-dependent rig switch.
                local pixels=cam.ViewportSize.Y*4/(pixel.Z*math.tan(math.rad(cam.FieldOfView*.5)))
                target=math.clamp((pixels-19)/61,0,1)
            end
        end
        if target==0 then
            strength=0
        else
            strength=math.min(target,strength+math.min(.35,(now-(previous or now-.05))*5))
        end
        previous=now
        due=now+(strength>0 and .08 or .17)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        local wave=if still then 0 else math.sin(now*1.8+p.modelX*.004)*.035
        for _,beam in wisps do
            beam.Brightness=strength*power*(.39+wave)
            beam.Enabled=strength>0
        end
    end
end

-- Existing match-pick treatment. The social gallery does not enter this path.
function Art.energy(parent,p,tier)
    if tier~="Pass" and tier~="Legendary" then return end
    local power=tier=="Legendary" and 2 or 1
    local design=profiles.get({code=p.code,visualTier=tier})
    local tint=design.high
    local hot=tint:Lerp(Color3.fromRGB(255,252,231),.45)
    local shade=ColorSequence.new(design.low:Lerp(tint,.54),hot)
    local core=Instance.new("Part")
    core.Name="Radiance_"..p.code
    core.Transparency,core.Anchored,core.CastShadow=1,true,false
    core.CanTouch,core.CanQuery,core.CanCollide=false,false,false
    local origin=V(p.modelX/16,p.lift+.35,-p.modelY/16)
    core.CFrame=F(origin)
    local rim=Instance.new("Highlight")
    rim.Name="Rim"
    rim.DepthMode=Enum.HighlightDepthMode.Occluded
    rim.OutlineColor,rim.FillColor=hot,tint
    rim.OutlineTransparency,rim.FillTransparency=power==2 and .035 or .18,power==2 and .8 or .9
    rim.Enabled=false
    rim.Parent=core
    local dust=Instance.new("ParticleEmitter")
    dust.Enabled=false
    dust.Texture="rbxasset://textures/particles/sparkles_main.dds"
    dust.Color,dust.Transparency=shade,alpha
    dust.Rate,dust.Brightness=9*power,1.55*power
    dust.LightEmission,dust.LightInfluence=.78,0
    dust.EmissionDirection=Enum.NormalId.Top
    dust.SpreadAngle=Vector2.new(11,12)
    dust.Speed,dust.Acceleration=NumberRange.new(3,6),V(0,power*3,0)
    dust.Size=NumberSequence.new(.52+.18*power,.08)
    dust.Lifetime=NumberRange.new(.72,1.04)
    dust.Parent=core
    core.Parent=parent

    local subject,base,halfHeight,enabled
    local flames={}
    local function fit(statue)
        subject=statue
        local _,extent=statue:GetBoundingBox()
        local h=extent.Y<2 and (power==2 and 10.8 or 8.8) or math.clamp(extent.Y,6.6,12.6)
        local w=math.clamp(math.max(extent.X*.44,h*.4)*design.span,3.2,5.15)
        halfHeight=h*.5
        base=origin+V(0,halfHeight,0)
        core.Size=V(w*2,h*.78,w*1.22)
        rim.Adornee=statue
        for _,child in core:GetChildren() do
            if child:IsA("Attachment") or child:IsA("Beam") then child:Destroy() end
        end
        table.clear(flames)
        for _,s in {-1,1} do
            local function tongue(x0,y0,x1,y1,z,width,thread)
                local a=F(s*x0*w,h*y0,z)*R(0,0,1.57-s*.99)
                local b=F(s*x1*w,h*y1,z)*R(0,0,1.57-s*.45)
                table.insert(flames,blade(core,a,b,width,thread,power))
            end
            -- Broad, tapering edges straddle the armor in the camera plane.
            -- Thin hot tips crest above the head, well outside the weapon.
            tongue(.65,-.48,1.14,.45+.11*power,.35,1.22+.47*power,shade)
            tongue(.82,-.35,.68,.61+.09*s,-.65,1.06,ColorSequence.new(tint,hot))
            if power==2 then
                tongue(.91,-.45,1.22,.26,1.03,1.18,shade)
                tongue(.35,-.23,.29,.78+.11*s,-.74,1.85,shade)
            end
        end
    end
    local phase=p.modelX*.006
    local nextUpdate=0
    return function(entry,now)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        if showBaked(entry,parent,now,still) then
            rim.Enabled=false
            if dust.Enabled then dust.Enabled=false dust:Clear() end
            for _,beam in flames do beam.Enabled=false end
            enabled=nil
            return
        end
        local cam=workspace.CurrentCamera
        if not cam then return end
        local visible=not entry.taken and entry.statue.Parent~=nil
        if enabled~=visible then
            enabled=visible
            rim.Enabled=visible
            for _,beam in flames do beam.Enabled=visible end
            if not visible then
                dust.Enabled=false
                dust:Clear()
            end
        end
        if not visible then return end
        if subject~=entry.statue then
            fit(entry.statue)
            nextUpdate=0
        end
        if now<nextUpdate then return end
        local eye=cam.CFrame.Position-base
        local point,shown=cam:WorldToViewportPoint(base)
        local near=shown and point.Z<=(touch and 84 or 124)
        nextUpdate=now+(near and .05 or .18)
        local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
        local wave=still and 0 or math.sin(now*4+phase)
        core.CFrame=F(base+V(0,wave*.14,0))*R(0,math.atan2(eye.X,eye.Z),0)
        rim.Enabled=shown
        dust.Enabled=near and not still
        if still then dust:Clear() end
        for i,beam in flames do
            local flicker=near and not still and math.sin(now*5.7+phase+i*2.2) or 0
            beam.CurveSize0=halfHeight*(.77+.13*flicker)
            beam.Brightness=power*(1.55+.19*flicker)
        end
    end
end


return Art
