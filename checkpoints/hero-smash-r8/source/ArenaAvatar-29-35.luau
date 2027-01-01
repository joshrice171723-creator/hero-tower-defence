-- Hero Wars Arena • one local presentation of the server's lobby roster.
-- Hero, display name, level, and achievements come from the people snapshot.
-- The lobby drives its own avatar. The shop fits a separate clone for inspection.
local S=script.Parent
local Shared=game:GetService("ReplicatedStorage").Shared
local Config=require(Shared.ArenaConfig)
local Tiers=require(Shared.HeroTiers)
local Pilot=require(S.Pilot)
local Figures=require(S.Figures)
local Cast=require(S.Cast)
local Motion=require(S.UnitMotion)
local Vesper=require(S.VesperPreview)
local Gui=game:GetService("GuiService")
local Text=game:GetService("TextService")
local Player=game:GetService("Players").LocalPlayer
local F,V,O,rgb=CFrame.new,Vector3.new,UDim2.fromOffset,Color3.fromRGB
local cyan,gold,cream=rgb(102,246,255),rgb(255,194,59),rgb(255,243,209)
local ink,blue,violet=rgb(13,25,45),rgb(119,174,228),rgb(225,184,255)
local Avatar={}

local function marker(parent,name)
    local p=Instance.new("Part")
    p.Name,p.Size,p.Transparency=name,V(.1,.1,.1),1
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Parent=parent
    return p
end

local function round(parent,r)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,r)
    corner.Parent=parent
end

local function text(parent,name,font,color)
    local label=Instance.new("TextLabel")
    label.Name,label.Font,label.TextSize,label.TextColor3=name,font,14,color
    label.BackgroundTransparency,label.BorderSizePixel=1,0
    label.Text=""
    label.Parent=parent
    return label
end

local function nameplate(a)
    local gui=Instance.new("BillboardGui")
    gui.Name="HeroNameplate"
    gui.Enabled = not a.mine
    gui.MaxDistance = 76
    gui.LightInfluence,gui.AlwaysOnTop,gui.Active=0,false,false
    gui.Parent=a.marker
    local bg=Instance.new("Frame")
    bg.Name="Banner"
    bg.BackgroundColor3,bg.BackgroundTransparency=ink,.08
    bg.Position,bg.Size=O(3,3),UDim2.new(1,-6,1,-6)
    bg.BorderSizePixel=0
    round(bg,8)
    bg.Parent=gui
    local border=Instance.new("UIStroke")
    border.Thickness=if a.mine then 1.65 else 1.1
    border.Parent=bg
    local badge=text(bg,"CombatLevel",Enum.Font.GothamBlack,ink)
    badge.Size,badge.Position,badge.TextSize=O(53,22),O(2,2),12
    badge.BackgroundTransparency=0
    round(badge,6)
    local name=text(bg,"DisplayName",Enum.Font.GothamBold,cream)
    name.Size,name.Position=UDim2.new(1,-69,1,0),O(62,0)
    name.TextScaled=true
    local constraint=Instance.new("UITextSizeConstraint")
    constraint.MaxTextSize=14
    constraint.Parent=name
    local crest=Instance.new("Frame")
    crest.Name="CampaignSeal"
    crest.BorderSizePixel,crest.Size,crest.Rotation=0,O(8,8),45
    crest.Position=UDim2.new(1,-17,.5,-4)
    crest.BackgroundColor3=gold
    crest.Visible=false
    crest.Parent=bg
    a.plate,a.border,a.name,a.badge,a.crest=gui,border,name,badge,crest
end

local function writePlate(a,u)
    local level=math.clamp(math.floor(tonumber(u.level) or 0),0,150)
    local name=u.name or (a.mine and Player.DisplayName) or Config.names[a.code]
    local seal=u.easyCleared==true
    if level==a.level and name==a.display and a.seal==seal then return end
    a.level,a.display,a.seal=level,name,seal
    local tint=if level>=150 then violet elseif level>=147 then gold elseif a.mine then cyan else blue
    a.border.Color,a.badge.BackgroundColor3=tint,tint
    a.name.Text=name
    a.badge.Text="LV "..level
    a.crest.Visible=seal
    local mark=if seal then 16 else 0
    local width=Text:GetTextSize(name,14,Enum.Font.GothamBold,Vector2.new(512,30)).X
    a.name.Size=UDim2.new(1,-69-mark,1,0)
    a.width=math.clamp(math.ceil(width)+80+mark,119,288)
    a.plate.Size=O(a.width,32)
    a.plate:SetAttribute("Rank",if level>=150 then "Celestial" elseif level>=147 then "Gold" else "Standard")
end

-- A promotion takes its sockets from an admitted gallery model. Never copy
-- its current pose or allocate another EditableMesh or texture atlas.
local function painted(model,code,world,sample)
    local _,badge=Cast.profile(code)
    local _,_,rig=Cast.figure(model,code,6.45/badge,world,sample)
    local parts=Pilot.standParts(code,model)
    local tris=0
    for _,part in parts do tris+=part:GetAttribute("PilotTriangles") or 0 end
    model:SetAttribute("Triangles",tris)
    return rig
end

local function standby(model,code,side)
    -- Vesper has her own articulated, split-armour miniature. Reusing this
    -- design avoids competing with the plaza's animated Eclipse sentinel.
    if code=="Vesp" then return Vesper.build(model) end
    local h,_,rig=Figures.figure(model,{code=code,t=side,hero=true},false,true)
    local scale=6.25/h
    model:ScaleTo(scale)
    for _,joint in {rig.torso,rig.head,rig[-1],rig[1],rig.arms[-1],rig.arms[1]} do
        joint.at=F(joint.at.Position*scale)
    end
    return rig
end

local function make(code,world,onlyDetailed)
    -- Polling an unloaded design must not create an empty Model every tick.
    local sample,owner,failure
    if code~="Vesp" then
        local ok,parts,stand=pcall(Pilot.galleryDonor,code)
        if ok then sample,owner=parts,stand else failure=parts end
    end
    if not sample and onlyDetailed then return end
    local model=Instance.new("Model")
    model.Name=Config.names[code]
    model.WorldPivot=F()
    local side=if code=="Vesp" then 1 else Tiers.team[code]
    local rig
    if sample then
        local ok,pose=pcall(painted,model,code,world,sample)
        if ok then rig=pose
        else
            model:ClearAllChildren()
            failure,owner=pose,nil
        end
    end
    if not rig then
        if onlyDetailed then
            model:Destroy()
            return
        end
        if failure then model:SetAttribute("FallbackReason",tostring(failure):sub(1,140)) end
        rig=standby(model,code,side)
    end
    model.WorldPivot=F()
    local kind=if owner then "Cast" elseif code=="Vesp" then "Vesper" else "Standby"
    model:SetAttribute("HeroCode",code)
    model:SetAttribute("RigSource",kind)
    local box,size=model:GetBoundingBox()
    local rigState={
        model=model,code=code,side=side,rig=rig,owner=owner,box=box,size=size,
        top=math.clamp(box.Y+size.Y*.5,5.65,7.25),
    }
    return rigState
end

local function attach(a,body)
    local model,at=body.model,a.frame
    local stance=Motion.stand({code=body.code,t=body.side,modelX=a.userId%997,modelY=0},body.rig,at)
    stance.m,stance.stand=model,false
    Motion.fieldWalk(stance)
    if not a.mine then stance.driver=false end
    if a.motion then
        stance.cycle,stance.weight=a.motion.cycle,a.motion.weight
        stance.runBlend,stance.lastMove,stance.release=a.motion.runBlend,a.motion.lastMove,a.motion.release
    end
    model:PivotTo(at)
    model.Parent=a.avatar
    if a.body then a.body.model:Destroy() end
    a.body,a.motion=body,stance
    a.lift=body.top+.93
    a.plate.StudsOffsetWorldSpace=V(0,a.lift,0)
    a.avatar:SetAttribute("HeroCode",body.code)
    a.avatar:SetAttribute("RigSource",model:GetAttribute("RigSource"))
    a.poseDue,a.dirty,a.settledAt=0,true,nil
end

function Avatar.new(root,u)
    local shell=Instance.new("Model")
    shell.Name="LobbyHero_"..u.uid
    shell.Parent=root
    local a={
        userId=u.userId or u.uid,mine=u.mine==true or (u.userId or u.uid)==Player.UserId,
        avatar=shell,head=marker(shell,"Head"),marker=marker(root,"Arrival"),
    }
    nameplate(a)
    return a
end

function Avatar.sync(a,u)
    local code=if Config.levels[u.avatar]~=nil then u.avatar else Config.starters[1]
    if a.code~=code then
        a.code=code
        if a.mine then Pilot.lobbyFocus("avatar",code) end
        a.avatar:SetAttribute("OwnerId",a.userId)
        a.avatar:SetAttribute("ChatOwner",a.userId)
        a.avatar:AddTag("ArenaChatSpeaker")
        attach(a,make(code,true))
    elseif a.body.owner and not a.body.owner.Parent then
        -- The editable-only gallery can reclaim an off-camera remote hero.
        attach(a,make(code,true))
    elseif not a.body.owner and code~="Vesp" and os.clock()>=(a.nextCheck or 0) then
        a.nextCheck=os.clock()+(if a.mine then .18 else .6+(a.userId%8)*.05)
        local body=make(code,true,true)
        if body then attach(a,body) end
    end
    writePlate(a,u)
end

function Avatar.step(a,frame,now,camera)
    local actor=a.motion
    if not actor then return end
    local center=if camera then camera.CFrame.Position else frame.Position
    local distance=(center-frame.Position).Magnitude
    if not a.mine and now<a.poseDue then return end
    if not a.mine then
        a.poseDue=now+(if distance>90 then .14 elseif distance>45 then .055 else .028)
    end
    if a.dirty or frame~=actor.now or actor.motionActive then
        a.marker.CFrame=frame
        a.head.CFrame=frame*F(0,a.lift+.82,0)
        local elapsed=math.max(.001,now-(a.lastStep or now))
        local travel=(frame.Position-actor.now.Position).Magnitude
        -- A turn in place or sub-millistud drift does not start a stride.
        -- Preserve the posed joints as the root turns under a stationary hero.
        if a.mine and not a.dirty and not actor.motionActive and travel<.001 then
            actor.now,actor.to=frame,frame
            actor.m:PivotTo(frame)
        else
            if travel>18 then
                actor.now,actor.weight,actor.lastMove=frame,0,nil
                travel=0
            end
            actor.runTarget=math.clamp((travel/elapsed-7)/8,0,1)
            actor.motionActive,actor.to,actor.time,actor.travelTime=true,frame,now,0
            local pose=Motion.advance(actor,now)
            actor.m:PivotTo(pose)
            Motion.pose(actor,pose)
            a.dirty=false
        end
    end
    a.lastStep=now
    if actor.motionActive or Gui.ReducedMotionEnabled then
        a.settledAt=nil
    elseif a.mine then
        -- Fade from the walk's neutral pose without restarting the breath cycle.
        a.settledAt=a.settledAt or now
        local t=math.clamp((now-a.settledAt)/.18,0,1)
        Motion.idle(actor,now,center,t*t*(3-2*t))
    else
        Motion.idle(actor,now,center)
    end
end

-- Nameplates live in world space. Give nearby players the lowest open
-- lane when two people cross. Never move the player model to separate text.
local nextLayout=0
function Avatar.arrange(visitors,camera,now)
    if not camera or now<nextLayout then return end
    nextLayout=now+.1
    local rows={}
    for _,a in visitors do
        if a.mine then continue end
        local point,visible=camera:WorldToViewportPoint(a.frame.Position+V(0,a.lift,0))
        if not visible or point.Z>a.plate.MaxDistance then continue end
        table.insert(rows,{a=a,x=point.X,y=point.Y,z=point.Z})
    end
    table.sort(rows,function(x,y)
        if x.z==y.z then return x.a.userId<y.a.userId end
        return x.z<y.z
    end)
    for i,row in rows do
        local lift=0
        for _=1,4 do
            local found=false
            for j=1,i-1 do
                local prev=rows[j]
                if math.abs(row.x-prev.x)<(row.a.width+prev.a.width)*.5 and math.abs(row.y-lift-prev.y)<31 then
                    lift=row.y-prev.y+32
                    found=true
                end
            end
            if not found then break end
        end
        lift=math.min(lift,math.max(0,row.y-22),128)
        row.y-=lift
        row.a.plate.SizeOffset=Vector2.new(0,lift/32)
    end
end

function Avatar.remove(a)
    if a.mine then Pilot.lobbyFocus("avatar",nil) end
    a.avatar:Destroy()
    a.marker:Destroy()
end

-- One fitting at a time. The shop borrows immutable gallery geometry;
-- the new outfit, the skin deformation meshes and all poses belong to this clone.
local activePreview,building
-- ViewportFrames don't draw the rig's live Beam strings. Freeze the actual
-- bow and nock attachments in their final pose, using their own widths/tints.
local function bowstrings(a)
    if not a.mount or a.mount.kind~="bow" then return end
    for _,beam in a.mount.strings do
        if not beam.Enabled or not beam.Attachment0 or not beam.Attachment1 then continue end
        local p,q=beam.Attachment0.WorldPosition,beam.Attachment1.WorldPosition
        local length=(q-p).Magnitude
        if length<.01 then continue end
        local width=(beam.Width0+beam.Width1)*.5
        local color,alpha=beam.Color.Keypoints,beam.Transparency.Keypoints
        local strand=Instance.new("Part")
        strand.Name=beam.Name
        strand.Anchored=true
        strand.CanCollide,strand.CanTouch,strand.CanQuery,strand.CastShadow=false,false,false,false
        strand.Shape=Enum.PartType.Cylinder
        strand.Size=V(length,width,width)
        strand.Color=color[1].Value:Lerp(color[#color].Value,.5)
        strand.Transparency=(alpha[1].Value+alpha[#alpha].Value)*.5
        strand.CFrame=CFrame.lookAt((p+q)*.5,q)*CFrame.Angles(0,math.pi*.5,0)
        strand.Parent=a.model
    end
end

local function combatPose(a,h,base,now)
    -- Use the same neutral stance, hand sockets and order of wardrobe passes as Duel.
    -- Sample it offscreen. The turntable only moves its camera after this pose settles.
    local Cadence,Grip=require(S.DuelCadence),require(S.DuelGrip)
    local Silk,Forge=require(S.SilkStage),require(S.DuelForge)
    local dt,quiet=1/60,Gui.ReducedMotionEnabled
    local r=a.motion
    r.from,r.to,r.runTarget,r.motionActive=r.now,base,1,true
    local body=Motion.advance(r,now) or base
    local x,y,z=Cadence.frame(a,h,now,quiet)
    local solver=if a.code=="UC28" then Silk.stride else require(S.DuelStride)
    local legend=Silk.legend(a.code)
    local stride=(a.forge or a.freeKit or legend) and solver.sample(a,h,base,now,dt,quiet)
    if stride then body=base else body=Cadence.travel(a,h,body,now,dt,quiet) end
    if a.steel then Forge.restoreWeapon(a) end
    a.model:PivotTo(body)
    if a.freeRig and stride and a.weaponHand and a.tip and a.form then
        if a.form[4]=="bow" then Grip.pose(a,h,now,body,false,quiet) end
        require(S.FreeRosterPose).pose(a,h,body,stride,now,dt,quiet)
    else
        if stride then solver.pose(Motion,a,h,body,stride)
        else
            Motion.pose(r,body)
            Cadence.legs(a,h,body,now,quiet)
        end
        Cadence.finish(stride and stride.finish or a,x,y,z,body)
        Grip.pose(a,h,now,body,false,quiet)
    end
    if legend then
        if a.forge and a.code~="UC28" then Forge.pose(a,h,now,dt,stride,quiet) end
        Silk.pose(a,h,body,stride,now,dt,quiet)
        if a.forge and a.code~="UC28" then Forge.follow(a,h,now,dt,stride,quiet) end
        if a.forge then
            Forge.finish(a,stride,now,dt,quiet)
            if a.code=="UC28" then require(S.LegendTailorSilk).pose(a) end
        end
    elseif a.forge then
        Forge.pose(a,h,now,dt,stride,quiet)
    end
    if a.steel then Forge.poseWeapon(a,h,body,stride,now,dt,quiet) end
    if a.freeRig then
        require(S.FreeTailor).step(a,h,body,now,dt,quiet,false)
        require(S.FreeWeaponCraft).step(a,h,body,now,dt,quiet,false)
    elseif a.passSkin then
        require(S.PassRosterMotion).pose(a,h,base,now,dt,quiet)
        require(S.PassRosterArmor).pose(a,h)
    end
    require(S.RosterCraft).pose(a,h,body,stride,now,dt,quiet,false)
end

local function fitCombat(a,current)
    local model,code,side=a.model,a.code,a.side
    local factor=math.clamp(5.85/math.max(a.size.Y,1),.43,1.08)
    model:ScaleTo(model:GetScale()*factor)
    local scaled={}
    local function scale(joint)
        if type(joint)~="table" or not joint.group or not joint.at or scaled[joint] then return end
        scaled[joint]=true
        joint.at=F(joint.at.Position*factor)*joint.at.Rotation
    end
    for _,joint in a.rig do scale(joint) end
    for _,joint in a.rig.arms do scale(joint) end
    a.base=(a.size.Y*.5-a.box.Position.Y)*factor
    a.auraHeight=a.size.Y*factor
    a.pos,a.yaw,a.travel=V(),0,V()
    a.detail,a.mounts=true,{}
    a.freeKit=require(Shared.FreeRosterKits)[code]
    a.motor={ground=true,vy=0,launch=0,land=0,speed=19}
    local h={code=code,side=side,pos=a.pos,hp=1,facing=V(0,0,-1),motor=a.motor,strike=0,recovery=0}
    local base=F(0,a.base,0)
    local motion=assert(Motion.stand({code=code,t=side,modelX=side*16,modelY=0},a.rig,base),"missing stance")
    a.motion=motion
    motion.m,motion.stand,motion.strike=model,false,0
    local Forge=require(S.DuelForge)
    local pass=require(S.PassRosterStage).has(code)
    if not current() then return end
    if not pass or code=="OC25" then
        -- gallery() owns a temporary outfit tied to this Model.Destroying.
        -- It neither borrows nor evicts a fighter's live armor cache.
        Forge.gallery(a,current)
        if not current() then return end
        assert(a.forge,"missing hero fitting")
        if Tiers.isLegendary(code) and require(S.DuelRegalia)[code] then
            assert(a.forge.regalia,"missing legendary wardrobe")
        end
    end
    require(S.DuelCadence).bind(a,side,false)
    require(S.DuelGrip).bind(a)
    if a.steel or code=="HC33" then Forge.bindWeapon(a) end
    if pass then
        assert(require(S.PassRosterSkin).preload(a) and require(S.PassRosterArmor).preload(a),"missing pass fitting")
    end
    -- A first sample schedules the fitted legs. Use pose time, not wall time,
    -- so waiting on the asset queue cannot advance a cloak into a different pose.
    a.birth=os.clock()
    combatPose(a,h,base,a.birth)
    local limit=os.clock()+24
    for _,set in {a.passSkin,a.passArmor,a.legendLegs} do
        while not set.ready do
            if not current() then return end
            assert(not (set.failed or set.reason or set.dead) and os.clock()<limit,set.reason or "fitting not ready")
            task.wait()
        end
    end
    if not current() then return end
    combatPose(a,h,base,a.birth+1/60)
    if a.legendLegs then assert(a.legendLegs.installed,"legs not seated") end
    if pass then
        assert(a.passSkin.installed and a.passArmor.visible,"incomplete pass pose")
        if require(S.PassRosterArmsData)[code] then
            assert(a.passArms and a.passArms.ready,"missing pass weapon")
        end
    end
    if a.freeKit then assert(a.freeRig,"missing free rig") end
    bowstrings(a)
    model:SetAttribute("RigSource","Combat")
end

-- Ignore invisible bind meshes, effect anchors and replaced equipment. Project
-- each visible oriented box for a complete turn without pumping the zoom.
local function bounds(model)
    local corners={}
    local low=V(math.huge,math.huge,math.huge)
    local high=-low
    for _,part in model:GetDescendants() do
        if not part:IsA("BasePart") or part.Transparency>=1 or part.LocalTransparencyModifier>=1 then continue end
        local cf,half=part.CFrame,part.Size*.5
        for i=0,7 do
            local point=cf*V(if bit32.btest(i,1) then -half.X else half.X,
                if bit32.btest(i,2) then -half.Y else half.Y,
                if bit32.btest(i,4) then -half.Z else half.Z)
            low,high=low:Min(point),high:Max(point)
            table.insert(corners,point)
        end
    end
    assert(#corners>0,"empty fitting")
    return (low+high)*.5,corners
end

function Avatar.preview(viewport,code)
    if activePreview then activePreview.destroy() end
    local viewer={}
    activePreview=viewer
    local camera=Instance.new("Camera")
    camera.FieldOfView=29
    camera.Parent=viewport
    viewport.CurrentCamera=camera
    viewport:SetAttribute("HeroCode",code)
    viewport:SetAttribute("Ready",false)
    if code~="Vesp" then Pilot.lobbyFocus("preview",code) end
    local body,target,corners,distance
    local yaw,pitch=math.pi-.33,.1
    local function current()
        return activePreview==viewer and viewport.Parent~=nil
    end
    local function orbit()
        if not distance or not current() then return end
        local dir=V(math.sin(yaw)*math.cos(pitch),math.sin(pitch),math.cos(yaw)*math.cos(pitch))
        camera.CFrame=CFrame.lookAt(target+dir*distance,target)
    end
    local function fit()
        local px=viewport.AbsoluteSize
        if not corners or not current() or px.X<=0 or px.Y<=0 then return end
        local c,s=math.cos(pitch),math.sin(pitch)
        local lens=1/math.tan(math.rad(camera.FieldOfView*.5))
        local v,h=lens/.83,lens*px.Y/(px.X*.92)
        local d=0
        for _,pt in corners do
            local q=pt-target
            local radius=math.sqrt(q.X*q.X+q.Z*q.Z)
            d=math.max(d,
                radius*math.sqrt(c*c+h*h)+q.Y*s,
                radius*math.abs(c-s*v)+q.Y*(s+c*v),
                radius*math.abs(c+s*v)+q.Y*(s-c*v))
        end
        distance=d
        orbit()
    end
    local resize=viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    function viewer.turn(angle)
        yaw+=angle
        orbit()
    end
    function viewer.destroy()
        if activePreview~=viewer then return end
        activePreview=nil
        resize:Disconnect()
        Pilot.lobbyFocus("preview",nil)
        if body then body.model:Destroy() body=nil end
        viewport.CurrentCamera=nil
        camera:Destroy()
        corners=nil
    end
    viewport.Destroying:Once(viewer.destroy)
    local function stage(holder)
        local a
        if code=="Vesp" then
            local api=require(Shared.Parent.Eclipse.DuelActor)
            if not current() then return end
            local model,owner=api.shopSnapshot(holder)
            if not owner then return end
            model.Name=Config.names[code]
            model:SetAttribute("HeroCode",code)
            model:SetAttribute("RigSource","Eclipse")
            a={model=model,owner=owner}
        else
            -- No obsolete lobby stand-in is ever mounted in the viewer.
            a=make(code,false,true)
            if not a then return end
            a.model.Parent=holder
            local function valid() return current() and a.owner.Parent~=nil end
            fitCombat(a,valid)
            if not valid() then return end
        end
        if not current() then return end
        target,corners=bounds(a.model)
        fit()
        body={model=a.model,owner=a.owner}
        a.model.Parent=viewport
        viewport:SetAttribute("Ready",true)
    end
    local failures=0
    local function refresh()
        if not current() then return end
        if body and not body.owner.Parent then
            viewport:SetAttribute("Ready",false)
            body.model:Destroy()
            body,corners,distance=nil,nil,nil
        end
        if body then task.delay(.5,refresh) return end
        if building then task.delay(.08,refresh) return end
        building=true
        local holder=Instance.new("Folder")
        local ok,err=pcall(stage,holder)
        holder:Destroy()
        building=false
        if not current() then return end
        if not ok then
            failures+=1
            if failures==1 then warn("Shop fitting",code,tostring(err)) end
        end
        if body then failures=0 end
        task.delay(if failures>0 then math.min(6,failures*1.5) else .24,refresh)
    end
    task.delay(.08,refresh)
    return viewer
end

return Avatar
