-- Nightfeather. The bow, nock and shaft share one imported mesh. Move the original
-- string endpoint, overlay a drawn shaft, and follow through with the free hand.
local Quill={}
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local ivory=Color3.fromRGB(255,249,212)
local violet=Color3.fromRGB(193,93,255)
local ink=Color3.fromRGB(32,11,57)
local function ease(n)
    n=math.clamp(n,0,1)
    return n*n*(3-2*n)
end

local function bind(a)
    local left=a.rig.arms[-1]
    local right=a.rig.arms[1]
    if not left or not right or not a.tip then return end
    local p=a.tip.Parent
    local nock=p:FindFirstChild("Nock")
    local tip=p:FindFirstChild("ArrowTip")
    if not nock or not tip then return end
    local beam=Instance.new("Beam")
    beam.Name="RazorShaft"
    beam.Attachment0=nock beam.Attachment1=tip
    beam.Color=ColorSequence.new(violet,ivory)
    beam.FaceCamera=true beam.LightEmission=.82 beam.Segments=1
    beam.Enabled=false beam.Parent=p
    return {nock=nock,rest=nock.Position,tip=tip,shaft=beam,
        scale=math.abs(left.at.Position.X)/1.307}
end

local function reset(q)
    q.nock.Position=q.rest
    q.shaft.Enabled=false
    q.drawing=nil q.elevation=nil
end

function Quill.sample(wind,charge,age)
    if charge then return 1,.44+.56*charge,0 end
    if wind then
        local elapsed=.3-wind
        return ease((elapsed+.07)/.23),ease((elapsed+.07)/.28),0
    end
    if age and age>=0 and age<.48 then
        return 1-ease((age-.13)/.34),1-ease(age/.083),ease(age/.06)*(1-ease((age-.06)/.23))
    end
    return 0,0,0
end

function Quill.pose(a,h,now,base,hidden,quiet)
    if not a.quill then a.quill=bind(a) end
    local q=a.quill
    if not q then return end
    if hidden or h.guarding or h.out then reset(q) return end
    local left=a.deadline and math.max(0,a.deadline-now)
    local age=a.release and now-a.release
    local weight,draw,snap=Quill.sample(left,h.charging,age)
    if weight<=0 then reset(q) return end
    if h.charging then
        q.drawing=q.drawing or now
        weight=ease((now-q.drawing+.04)/.20)
    elseif left and q.drawing then
        -- Keep the acquired tension during the committed windup.
        weight,draw=1,1
    else
        q.drawing=nil
    end
    if quiet then snap=0 end
    local s=q.scale
    if h.wind and h.facing then
        q.elevation=math.asin(math.clamp(h.facing.Y,-.8,.8))
    elseif h.charging then
        q.elevation=0
    end
    local rig=a.rig
    local function at(x,y,z) return base*F(x*s,y*s,z*s) end
    local function blend(j,goal)
        if j then j.group:PivotTo(j.group:GetPivot():Lerp(goal,weight)) end
    end
    local chest=at(0,-.17,-.14)*R(0,-.59+.16*snap,0)
    if rig.torso then blend(rig.torso,chest*rig.torso.at) end
    if rig.head then blend(rig.head,at(0,-.17,-.14)*R(0,-.13,0)*rig.head.at) end
    local bow=at(-1.69,4.64+.13*draw+.19*snap,-1.04-.32*draw+.16*snap)
        *R(0,-1.24,0)*R(.02*draw+.135*snap,0,0)
    local pivot=at(0,4.243,0)
    bow=pivot*R(q.elevation or 0,0,0)*pivot:Inverse()*bow
    blend(rig.arms[-1],bow)
    q.nock.Position=q.rest+V(.65*draw*s,0,0)
    q.shaft.Width0=.035+.075*draw q.shaft.Width1=.06+.10*draw
    q.shaft.Enabled=draw>.03
    local shoulder=chest*rig.arms[1].at
    local goal=q.nock.WorldPosition+base:VectorToWorldSpace(V(.96*snap+.62*(1-draw),-.5*(1-draw),1.11*snap)*s)
    local hand=V(.58,-1.58,-.92).Unit
    local to=base:VectorToObjectSpace(goal-shoulder.Position)
    local axis=hand:Cross(to)
    if axis.Magnitude>.001 then
        local rotation=CFrame.fromAxisAngle(axis.Unit,math.atan2(axis.Magnitude,hand:Dot(to)))
        blend(rig.arms[1],F(shoulder.Position)*base.Rotation*rotation)
    end
end

-- Short, depth-tested, directional flight. The forked vanes stay visible end-on.
-- No touch handlers, target lookup, damage, particles or persistent frame connections.
local shots={}
local function part(parent,name,color)
    local p=Instance.new("Part")
    p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.CastShadow=false p.Material=color==ink and Enum.Material.SmoothPlastic or Enum.Material.Neon
    p.Color=color p.Parent=parent
    return p
end
local function segment(p,a,b,width,height)
    p.Size=V(width,height,math.max(.01,(b-a).Magnitude))
    p.CFrame=CFrame.lookAt((a+b)*.5,b)
end

local function draw(j,t)
    local f=j.frame*F(0,0,-j.length*t)
    local head=f.Position
    local k=j.scale
    local len=math.min(j.length*t+1.2,k*3.3)
    local tail=(f*F(0,0,len)).Position
    segment(j.rim,tail,head,.19*k,.19*k)
    segment(j.core,tail,(f*F(0,0,-.19*k)).Position,.105*k,.245*k)
    for i,wing in j.wings do
        local side=i==1 and -1 or 1
        local flare=(.49+.24*(1-t))*k
        local outer=(f*F(side*flare,.20*k,1.03*k)).Position
        segment(wing,head,outer,.14*k,.10*k)
        if j.quills then
            local feather=j.quills[i]
            local wind=(1-t)^3
            local p=(j.frame*F(side*(1-wind)*1.7*k,side*.69*(1-wind),-.92*(1-wind))).Position
            segment(feather,p,p+j.frame.LookVector*(.02+1.28*wind),.09*k,.18*k)
            feather.Transparency=1-wind
        end
    end
end

function Quill.launch(scene,start,finish,seconds,tier,quiet)
    local length=(finish-start).Magnitude
    if length<.2 or #shots>=6 then return end
    local folder=Instance.new("Folder")
    folder.Name="Nightfeather"
    local j={folder=folder,frame=CFrame.lookAt(start,finish),length=length,
        scale=(quiet and .72 or 1)+.12*((tier or 1)-1),time=os.clock(),
        duration=math.clamp(seconds or .2,.12,.8),
        rim=part(folder,"Spine",ink),core=part(folder,"Shaft",ivory),
        wings={part(folder,"Left vane",violet),part(folder,"Right vane",violet)}}
    if not quiet then
        j.quills={part(folder,"Release",ivory),part(folder,"Release",violet)}
        local trail=Instance.new("Trail")
        for i,side in {-1,1} do
            local a=Instance.new("Attachment",j.rim)
            a.Position=V(.26*side*j.scale,0,0)
            if i==1 then trail.Attachment0=a else trail.Attachment1=a end
        end
        trail.Color=ColorSequence.new(ivory,violet)
        trail.Lifetime=.11 trail.WidthScale=NumberSequence.new(1,0)
        trail.Transparency=NumberSequence.new(.12,1)
        trail.FaceCamera=true trail.LightEmission=.65 trail.Parent=j.rim
        j.trail=trail
    end
    draw(j,0)
    folder.Parent=scene
    table.insert(shots,j)
end

function Quill.step(now)
    for i=#shots,1,-1 do
        local j=shots[i]
        local t=now and (now-j.time)/j.duration
        if not t or not j.folder.Parent or t>=1 and (not j.trail or now>=j.time+j.duration+.11) then
            j.folder:Destroy()
            table.remove(shots,i)
        elseif t<1 then
            draw(j,math.max(0,t))
        elseif j.trail.Enabled then
            draw(j,1)
            j.trail.Enabled=false
            for _,p in j.folder:GetChildren() do p.Transparency=1 end
        end
    end
end
return Quill
