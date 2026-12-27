-- Client-only scenery. The server owns arrival, hero access and movement.
local Shared=game:GetService("ReplicatedStorage").Shared
local Plaza=require(Shared.HubLayout)
local Tiers=require(Shared.HeroTiers)
local C=require(Shared.Catalog)
local PlazaArt=require(script.Parent.PlazaArt)
local Scene={}
local V=Vector3.new
local frost=Color3.fromRGB(231,242,255)
local root,filter,updateBoard
local hits,plates={},{}
local function build()
    root=Instance.new("Folder")
    root.Name="Crossroads"
    updateBoard=PlazaArt.hall(root,hits)
    local gallery=Instance.new("Folder")
    gallery.Name="Gallery"
    gallery.Parent=root
    for _,s in Plaza.stations do
        if s.code then
            plates[s.code]=PlazaArt.plinth(gallery,s,s.kind,C.units[s.code].name,hits)
        end
    end
    root.Parent=workspace
    filter=RaycastParams.new()
    filter.FilterType=Enum.RaycastFilterType.Include
    filter.FilterDescendantsInstances={root}
end

-- Account appearance only. Keep the existing server-positioned social
-- actor, never create or replace Player.Character in the combat world.
local Players=game:GetService("Players")
local visitors={}
pcall(function()
    require(script.Parent:WaitForChild("PlazaChat"))(game:GetService("TextChatService"),Players,visitors)
end)
local loadingPeers=0
local function visitor(u)
    local marker=Instance.new("Part")
    marker.Name,marker.Size,marker.Color="Arrival",V(1,.22,1),frost
    marker.Anchored,marker.CanCollide,marker.CanTouch,marker.CanQuery=true,false,false,false
    marker.Parent=root
    local name=Instance.new("BillboardGui")
    name.Size=UDim2.fromOffset(138,19)
    name.StudsOffset=V(0,6.35,0)
    name.MaxDistance=40
    name.Parent=marker
    local label=Instance.new("TextLabel")
    label.Size,label.TextScaled,label.Font=UDim2.fromScale(1,1),true,Enum.Font.GothamBold
    label.BackgroundTransparency,label.TextColor3,label.Parent=1,frost,name
    return {marker=marker,label=label,phase=0,
        userId=u.mine and Players.LocalPlayer.UserId or u.userId}
end

-- The server owns position, facing and the jump arc. These local rigs do
-- not get a Player.Character or the default Animate character script.
local RunService=game:GetService("RunService")
local clips={
    R15={idle=507766666,walk=507777826,run=507767714,jump=507765000,fall=507767968},
    R6={idle=180435571,walk=180426354,jump=125750702,fall=180436148},
}
local function locomotion(a,humanoid)
    local animator=humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator",humanoid)
    local tracks={}
    local r6=humanoid.RigType==Enum.HumanoidRigType.R6
    for name,id in clips[humanoid.RigType.Name] do
        local animation=Instance.new("Animation")
        animation.Name="Lobby_"..name
        animation.AnimationId="rbxassetid://"..id
        animation.Parent=animator
        local ok,track=pcall(animator.LoadAnimation,animator,animation)
        if ok then
            track.Looped=name~="jump"
            track.Priority=if name=="idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
            tracks[name]=track
        end
    end
    a.tracks=tracks
    a.r6=r6
    a.speed,a.lastStep,a.phase,a.stride=0,0,0,0
    a.scale=math.clamp((2.9+a.offset)/3,.55,1.7)
    a.left=a.avatar:FindFirstChild(r6 and "Left Leg" or "LeftFoot")
    a.right=a.avatar:FindFirstChild(r6 and "Right Leg" or "RightFoot")
end

local function animate(a,dt,step,frame)
    local speed=math.min(step/math.max(dt,.001),36)
    if speed>.35 then
        a.lastStep=.14
        a.speed+=(speed-a.speed)*(1-math.exp(-dt*24))
    else
        a.lastStep=math.max(0,a.lastStep-dt)
        if a.lastStep==0 then a.speed=0 end
    end
    local height=frame.Y-2.9-Plaza.floor(-frame.Z*16,frame.X*16)
    local airborne=height>.08 and (a.height>.01 or (a.previousHeight or 0)>.08)
    local rising=height>(a.previousHeight or 0)
    a.previousHeight=height
    local pace=a.speed/a.scale
    local state,rate="idle",1
    if airborne then
        state=rising and "jump" or "fall"
    elseif a.lastStep>0 then
        state=(not a.r6 and pace>13) and "run" or "walk"
        rate=math.clamp(pace/(state=="run" and 16 or a.r6 and 14.5 or 8),.65,2)
    end
    local track=a.tracks[state]
    if state~=a.state then
        if a.track then a.track:Stop(.12) end
        a.track,a.state=track,state
        if track then track:Play(.12,1,rate) end
    elseif track and math.abs(rate-a.rate)>.025 then
        track:AdjustSpeed(rate)
    end
    a.rate=rate
    a.stride=(a.stride or 0)+step*.54/a.scale
end

-- Keep moving if a clip has not streamed in or cannot be loaded. Transform
-- works on upgraded R15 constraints and legacy joints. Never rotate C0.
local jointNames={RightHip=true,LeftHip=true,RightShoulder=true,LeftShoulder=true,
    RightKnee=true,LeftKnee=true,RightElbow=true,LeftElbow=true}
RunService.PreSimulation:Connect(function()
    for _,a in visitors do
        if not a.tracks or not a.avatar then continue end
        if a.track and a.track.Length>0 and a.track.IsPlaying then continue end
        local move=a.state=="walk" or a.state=="run"
        local jump=a.state=="jump" or a.state=="fall"
        local swing=if jump then .42 elseif move then .72*math.sin(a.stride) else 0
        local bend=if jump then .45 elseif move then .83 else 0
        for name,joint in a.joints do
            local side=if name:sub(1,4)=="Left" then -1 else 1
            local angle=side*swing
            if name:find("Shoulder") then angle=-angle*.8
            elseif name:find("Knee") then angle=-bend*math.max(0,side*math.cos(a.stride))
            elseif name:find("Elbow") then angle=bend*.65 end
            joint.Transform=if a.r6 then CFrame.Angles(0,0,side*angle) else CFrame.Angles(angle,0,0)
        end
    end
end)

-- Measure only the support foot, never the bounding box of a hat or cape.
local function sole(part)
    local cf,size=part.CFrame,part.Size
    return cf.Y-.5*(math.abs(cf.RightVector.Y)*size.X+math.abs(cf.UpVector.Y)*size.Y+
        math.abs(cf.LookVector.Y)*size.Z)
end
local function groundOffset(a,dt)
    if not a.left or not a.right then return 0 end
    local support=math.min(sole(a.left),sole(a.right))
    local correction=math.clamp(a.body.Position.Y-support-(2.9+a.offset),-.42,.35)
    if a.state=="jump" or a.state=="fall" then correction=0 end
    a.contact=(a.contact or 0)+(correction-(a.contact or 0))*(1-math.exp(-dt*26))
    return a.contact
end

-- Local waiting outfit only. The original Arrival marker still carries the
-- visitor's label and proximity position. Never assign this to a.avatar.
local waiting={}
local function winterPart(name,w,h,d,color,material,parent)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
    p.CastShadow=false
    p.Size=V(w,h,d)
    p.Color,p.Material=color,material
    p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end
local function winterOutfit()
    local rgb=Color3.fromRGB
    local wool=Enum.Material.Fabric
    local coat=rgb(48,78,111)
    local navy=rgb(32,43,65)
    local body=winterPart("Waiting coat",1.78,1.87,1.04,coat,wool,nil)
    return {
        body=body,
        hood=winterPart("Hood",1.43,1.25,1.31,navy,wool,body),
        lens=winterPart("Snow goggles",1.19,.38,.18,rgb(114,199,226),Enum.Material.Metal,body),
        scarf=winterPart("Scarf",1.89,.32,1.29,rgb(247,181,75),wool,body),
        left=winterPart("Sleeve",.72,1.75,.9,coat,wool,body),
        right=winterPart("Sleeve",.72,1.75,.9,coat,wool,body),
        bootL=winterPart("Boot",.82,2.02,.99,navy,wool,body),
        bootR=winterPart("Boot",.82,2.02,.99,navy,wool,body),
    }
end
local function winterPose(r,frame,swing)
    local f,rot=CFrame.new,CFrame.Angles
    -- Keep the lowest boot corner on the supplied walking or jump plane.
    frame=frame*f(0,2.02*(math.cos(swing)-1)+.495*math.abs(math.sin(swing)),0)
    r.body.CFrame=frame
    r.hood.CFrame=frame*f(0,1.52,0)
    r.lens.CFrame=frame*f(0,1.59,-.638)
    r.scarf.CFrame=frame*f(0,.94,-.022)
    r.left.CFrame=frame*f(-1.22,.82,0)*rot(.78*swing,0,-.04)*f(0,-.875,0)
    r.right.CFrame=frame*f(1.22,.82,0)*rot(-.78*swing,0,.04)*f(0,-.875,0)
    r.bootL.CFrame=frame*f(-.435,-.88,0)*rot(-swing,0,0)*f(0,-1.01,0)
    r.bootR.CFrame=frame*f(.435,-.88,0)*rot(swing,0,0)*f(0,-1.01,0)
end
local function undressWaiting(a)
    local r=a.waiting
    if not r then return end
    r.body.Parent=nil
    r.owner=nil
    a.waiting=nil
    a.marker.Transparency=if a.avatar then 1 else 0
end
local function showWaiting(a)
    if not a or a.waiting or a.avatar then return end
    for slot=1,3 do
        local r=waiting[slot]
        if not r then
            r=winterOutfit()
            waiting[slot]=r
        end
        if not r.owner then
            r.owner,a.waiting=a,r
            winterPose(r,a.frame,0)
            r.body.Parent=root
            a.marker.Transparency=1
            return
        end
    end
end
local function place(a,frame,dt)
    a.marker.CFrame=frame*CFrame.new(0,-2.5,0)
    if a.body then
        local contact=if dt then groundOffset(a,dt) else 0
        a.body.CFrame=frame*CFrame.new(0,a.offset+contact,0)
    end
end
local function dress(a,model)
    local h=assert(model:FindFirstChildOfClass("Humanoid"))
    local body=assert(model:FindFirstChild("HumanoidRootPart"))
    local legs=model:FindFirstChild("Left Leg")
    local joints={}
    for _,v in model:GetDescendants() do
        if v:IsA("BaseScript") then v:Destroy()
        elseif v:IsA("BasePart") then
            v.CanCollide=false
            v.CanTouch,v.CanQuery=false,false
            v.Anchored=v==body
        elseif v:IsA("Motor6D") or v:IsA("AnimationConstraint") then
            local name=v.Name:gsub(" ","")
            if jointNames[name] and not v:FindFirstAncestorOfClass("Accessory") then joints[name]=v end
        end
    end
    h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
    h.AutoRotate=false
    h.EvaluateStateMachine=false
    a.offset=body.Size.Y*.5+h.HipHeight+(legs and legs.Size.Y or 0)-2.9
    a.avatar,a.body,a.joints=model,body,joints
    place(a,a.frame)
    model.Name="LobbyAvatar_"..a.userId
    model.Parent=root
    locomotion(a,h)
    a.failed=nil
    undressWaiting(a)
    a.marker.Transparency=1
end
local function appearance(a,u)
    if a.avatar and a.avatar.Parent~=root then
        a.avatar:Destroy()
        a.avatar,a.body,a.joints,a.tracks,a.track,a.state=nil,nil,nil,nil,nil,nil
        a.marker.Transparency=0
    end
    if a.avatar or a.pending or os.clock()<(a.retry or 0) then return end
    if not a.userId or a.userId<=0 then a.failed=true return end
    if not u.mine and loadingPeers>=2 then return end
    if not u.mine then loadingPeers+=1 end
    a.pending=true
    task.defer(function()
        local model
        local ok=pcall(function()
            -- Use the visitor's equipped body, layered clothing, accessories
            -- and rig. If the direct lookup fails, retry from their description.
            local loaded,rig=pcall(Players.CreateHumanoidModelFromUserIdAsync,Players,a.userId)
            if visitors[u.uid]~=a then
                if loaded and rig then rig:Destroy() end
                return
            end
            if loaded and rig then
                model=rig
            else
                local desc=Players:GetHumanoidDescriptionFromUserIdAsync(a.userId)
                if visitors[u.uid]~=a then desc:Destroy() return end
                model=Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R15)
                desc:Destroy()
            end
            if visitors[u.uid]~=a then model:Destroy() return end
            dress(a,model)
        end)
        if not u.mine then loadingPeers-=1 end
        a.pending=false
        if not ok then
            if model then model:Destroy() end
            a.avatar,a.body,a.joints,a.tracks,a.track,a.state=nil,nil,nil,nil,nil,nil
            a.failed=true
            a.retry=os.clock()+(u.mine and 4 or 15)
        end
    end)
end
local function syncVisitors(people)
    local seen={}
    local camera=workspace.CurrentCamera
    local mine,first,second
    local near,nextNear=math.huge,math.huge
    for _,u in people do
        local a=visitors[u.uid] or visitor(u)
        seen[u.uid]=true
        visitors[u.uid]=a

        a.height=u.height or 0
        a.from=a.frame
        a.elapsed=0
        a.goal=CFrame.new(u.x/16,2.9+Plaza.floor(u.y,u.x)+a.height,-u.y/16)*CFrame.Angles(0,u.angle-math.pi/2,0)
        if not a.frame then a.frame=a.goal place(a,a.frame) end
        appearance(a,u)
        if not a.avatar then
            if u.mine then
                mine=a
            elseif camera then
                local point=a.frame.Position
                local distance=(camera.CFrame.Position-point).Magnitude
                if distance<=40 then
                    local _,visible=camera:WorldToViewportPoint(point)
                    if visible then
                        -- A small distance margin prevents swapping at a tie.
                        local rank=distance-(a.waiting and 1.5 or 0)
                        if rank<near then
                            second,nextNear=first,near
                            first,near=a,rank
                        elseif rank<nextNear then
                            second,nextNear=a,rank
                        end
                    end
                end
            end
        end
        a.label.Text=if not u.mine then u.name elseif a.avatar then "" elseif a.failed then "Avatar unavailable" else "Loading avatar…"
    end
    for uid,a in visitors do
        if a.waiting and a~=mine and a~=first and a~=second then undressWaiting(a) end
        if not seen[uid] then
            if a.avatar then a.avatar:Destroy() end
            a.marker:Destroy()
            visitors[uid]=nil
        end
    end
    showWaiting(mine)
    showWaiting(first)
    showWaiting(second)
end
function Scene.render(dt,uid)
    local me
    for id,a in visitors do
        local frame=a.frame
        if a.from and a.elapsed<.1 then
            a.elapsed=math.min(.1,a.elapsed+dt)
            frame=a.from:Lerp(a.goal,a.elapsed*10)
        end
        local delta=frame.Position-a.frame.Position
        local step=math.sqrt(delta.X^2+delta.Z^2)
        if a.tracks then animate(a,dt,step,frame) end
        if a.waiting then
            a.phase+=step*.63
            local swing=a.height>0 and .48 or step>.0001 and math.sin(a.phase)*.62 or 0
            winterPose(a.waiting,frame,swing)
        end
        place(a,frame,dt)
        a.frame=frame
        if id==uid then
            local at=a.frame.Position
            me=V(at.X,Plaza.floor(-at.Z*16,at.X*16),at.Z)
        end
    end
    return me
end

function Scene.sync(s)
    if not s.hub then
        if not root then return end
        for _,r in waiting do r.body:Destroy() end
        table.clear(waiting)
        table.clear(visitors)
        root:Destroy()
        hits,plates={},{}
        root,filter,updateBoard=nil,nil,nil
        return
    end
    if not root then build() end
    syncVisitors(s.hub.people)
    updateBoard(s)
    for code,label in plates do
        local locked=not Tiers.available(code,s.queue.collection,false)
        label.Text=PlazaArt.caption(code,locked,false,s.queue.collection)
    end
end

-- Intersect the stepped floor, including the upper landings, for tap-to-walk.
function Scene.ground(ray)
    if ray.Direction.Y>=-.001 then return end
    local first,last=0,400
    for _=1,14 do
        local t=(first+last)*.5
        local p=ray.Origin+ray.Direction*t
        if p.Y>Plaza.floor(-p.Z*16,p.X*16) then first=t else last=t end
    end
    return ray.Origin+ray.Direction*last
end
function Scene.hit(ray)
    if not root then return end
    local result=workspace:Raycast(ray.Origin,ray.Direction*400,filter)
    return result and hits[result.Instance]
end
return Scene

