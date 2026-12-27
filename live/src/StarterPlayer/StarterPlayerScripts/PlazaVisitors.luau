-- Client-only winter visitors. No Player, Humanoid, remote, pathfinder,
-- queue, replicated state or account appearance is created here.
local RunService=game:GetService("RunService")
local F,R,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,cos,pi=math.sin,math.cos,math.pi
local navy,cream=C(37,41,63),C(244,226,192)
local skins={C(216,158,105),C(119,73,56),C(251,198,145),C(165,106,70)}
-- Endpoints in local X/Z, then idle yaw in degrees when stationary.
-- The closest routes stay south of PLAY, outside the compass and gardens.
-- Alternating wings keep the remaining visitors spread out as the lobby fills.
local routes={
    {"Rowan",-35,5,-43,10,0,C(113,59,45),C(232,177,65)},
    {"Iris",35,2,35,2,-50,C(77,65,139),C(178,204,245)},
    {"Cedar",-9,6,-9,6,-26,C(38,97,100),cream},
    {"Fern",8,3,10,8,0,C(102,45,77),C(219,162,109)},
    {"Aster",-46,-10,-46,-10,37,C(68,84,143),C(211,130,73)},
    {"Pip",39,12,47,9,0,C(45,101,82),cream},
    {"Ash",-34,-1,-34,-1,42,C(129,81,38),C(150,201,221)},
    {"Olive",49,-12,44,-7,0,C(64,80,110),C(217,125,73)},
    {"Hazel",-33,23,-33,23,19,C(95,52,90),C(204,188,142)},
    {"Aspen",33,22,33,22,-22,C(132,62,49),C(254,185,73)},
}

-- Rigid blocks share six joint frames. The cap, scarf and coat follow
-- their owner in one batch. Only a nearby observer sees the NPC caption.
local function make(index,r)
    local model=Instance.new("Model")
    model.Name="Visitor NPC - "..r[1]
    model:SetAttribute("CosmeticVisitor",true)
    local rig={model=model,parts={},scale=.795+.013*(index%4)}
    local scale=rig.scale
    local function block(name,joint,x,y,z,w,h,d,color)
        local p=Instance.new("Part")
        p.Name=name
        p.Anchored,p.Locked=true,true
        p.CanCollide=false
        p.CanQuery,p.CanTouch=false,false
        p.Size=V(w,h,d)*scale
        p.Color=color
        p.Material=Enum.Material.SmoothPlastic
        p.CastShadow=w*h>1
        p.Parent=model
        table.insert(rig.parts,{p,joint,F(x*scale,y*scale,z*scale)})
        return p
    end
    local coat,scarf,skin=r[7],r[8],skins[1+(index*3)%4]
    block("Coat",1,0,0,0,1.92,1.96,1.03,coat)
    block("Scarf",1,0,.83,0,2.04,.34,1.16,scarf)
    block("Knot",1,.53,.34,-.58,.35,.85,.15,scarf)
    local face=block("Head",2,0,.56,0,1.39,1.12,1.2,skin)
    block("Wool cap",2,0,1.12,.02,1.49,.49,1.35,coat:Lerp(navy,.43))
    block("Turned brim",2,0,.94,-.035,1.56,.20,1.44,if index%2==0 then scarf else navy)
    for j,s in {-1,1} do
        block("Eye",2,s*.28,.49,-.611,.093,.185,.04,navy)
        block("Sleeve",j+2,0,-.62,0,.84,1.5,.90,coat)
        block("Glove",j+2,0,-1.53,0,.78,.38,.84,navy)
        block("Trouser",j+4,0,-.82,0,.89,1.67,.96,navy:Lerp(coat,.16))
        block("Boot",j+4,0,-1.81,-.08,.95,.38,1.13,C(55,41,41))
    end
    local tag=Instance.new("BillboardGui")
    tag.Name="Local visitor label"
    tag.Size=UDim2.fromOffset(104,18)
    tag.StudsOffset=V(0,1.55,0)
    tag.MaxDistance,tag.AlwaysOnTop,tag.Active=23,false,false
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(1,1)
    text.BackgroundTransparency,text.TextStrokeTransparency=1,.28
    text.Font,text.TextSize,text.TextColor3=Enum.Font.GothamBold,12,cream
    text.Text="NPC  ·  "..r[1]
    text.Parent,tag.Parent=tag,face
    return rig
end

local function pose(rig,pos,yaw,step,t,parts,frames)
    local scale=rig.scale
    local hip=F(pos)*R(0,yaw,0)*F(0,2*scale,0)
    local torso=hip*F(0,(.98+.09*step*step)*scale,0)
    local joints={torso,torso*F(0,.98*scale,0)*R(.045*sin(t*.91),.34*sin(t*.72),0)}
    for j,s in {-1,1} do
        joints[j+2]=torso*F(s*1.39*scale,.81*scale,0)*R(-s*step*.46+.046*sin(t*1.28),0,s*.04)
        joints[j+4]=hip*F(s*.48*scale,0,0)*R(s*step*.41,0,0)
    end
    for _,item in rig.parts do
        table.insert(parts,item[1])
        table.insert(frames,joints[item[2]]*item[3])
    end
end

return function(root,base,parent)
    local pool,markers={},{}
    local parts,frames={},{}
    local crowd,tickIndex=0,0
    local resume,heartbeat,closed
    local function added(child)
        -- HubScene retains one direct Arrival marker per real visitor,
        -- including after successful avatar dressing hides that marker.
        if child.Name=="Arrival" and child:IsA("BasePart") and not markers[child] then
            markers[child]=true
            crowd+=1
        end
    end
    local function removed(child)
        if not markers[child] then return end
        markers[child]=nil
        crowd-=1
        if crowd<12 and not heartbeat and not closed then resume() end
    end
    local enter=root.ChildAdded:Connect(added)
    local leave=root.ChildRemoved:Connect(removed)
    for _,child in root:GetChildren() do added(child) end
    local elapsed,waitTime=0,0
    local function stop()
        if closed then return end
        closed=true
        enter:Disconnect()
        leave:Disconnect()
        if heartbeat then heartbeat:Disconnect() end
        for _,rig in pool do rig.model:Destroy() end
        table.clear(pool)
        table.clear(markers)
        table.clear(parts)
        table.clear(frames)
    end
    local function visible(p,camera)
        local v=p+V(0,2.3,0)-camera.Position
        local distance=v.Magnitude
        if distance<10 or distance>145 or camera.LookVector:Dot(v)<.39*distance then return false end
        if distance<25 and camera.LookVector:Dot(v)>.982*distance then return false end
        for marker in markers do
            if (marker.Position-p).Magnitude<7 then return false end
        end
        return true
    end
    local function update(dt)
        if closed then return end
        if not parent.Parent or not root.Parent then stop() return end
        elapsed+=dt
        waitTime-=dt
        if waitTime>0 then return end
        local limit=math.clamp(12-crowd,0,#routes)
        waitTime=1/12
        tickIndex+=1
        local cam=workspace.CurrentCamera
        if not cam and limit>0 then return end
        table.clear(parts)
        table.clear(frames)
        for i,r in routes do
            local rig=pool[i]
            if i>limit then
                if rig then
                    if rig.model.Parent then rig.model.Parent=nil end
                    if limit==0 then rig.model:Destroy() pool[i]=nil end
                end
                continue
            end
            local t=elapsed+i*2.39
            local dx,dz=r[4]-r[2],r[5]-r[3]
            local length=math.sqrt(dx*dx+dz*dz)
            local u,yaw,step=0,math.rad(r[6]),0
            if length>0 then
                local angle=t*4.55/length
                u=.5+.5*math.clamp(sin(angle)*1.21,-1,1)
                local turning=math.clamp(.5-cos(angle),0,1)
                yaw=math.atan2(-dx,-dz)+pi*turning
                step=sin(u*length*2.65)*math.max(0,(math.abs(cos(angle))-.57)/.43)
            end
            local p=base*V(r[2]+u*dx,.063,r[3]+u*dz)
            if visible(p,cam.CFrame) then
                if not rig then rig=make(i,r) pool[i]=rig end
                -- Stagger the slower idle gestures over three ticks.
                if not rig.model.Parent or length>0 or (i+tickIndex)%3==0 then
                    if not rig.model.Parent then rig.model.Parent=parent end
                    pose(rig,p,yaw,step,t,parts,frames)
                end
            elseif rig and rig.model.Parent then rig.model.Parent=nil end
        end
        if #parts>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
        if limit==0 then
            heartbeat:Disconnect()
            heartbeat=nil
        end
    end
    resume=function()
        heartbeat=RunService.Heartbeat:Connect(function(dt)
            local ok,err=pcall(update,dt)
            if not ok then stop() warn("Plaza visitors stopped",err) end
        end)
    end
    if crowd<12 then resume() end
    return stop
end
