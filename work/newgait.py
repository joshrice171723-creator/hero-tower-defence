"""Sample the lobby run on a local R15 skeleton for each moving hero."""
DRIVER = """-- Battle models contain a single rigid group per limb. Sample the actual
-- R15 run, then project each two-link chain onto its hip-to-ankle or
-- shoulder-to-wrist axis. The driver never participates in targeting.
local function lobbyDriver(a)
    local model=Instance.new("Model")
    model.Name="LobbyRun_"..a.code
    local joints={}
    local function link(name,parent,key)
        local part=Instance.new("Part")
        part.Name=name
        part.Size=Vector3.new(.1,.1,.1)
        part.Transparency=1
        part.CanCollide,part.CanQuery,part.CanTouch=false,false,false
        part.CastShadow=false
        part.Anchored=not parent
        part.CFrame=a.now
        part.Parent=model
        if parent then
            local motor=Instance.new("Motor6D")
            motor.Name=key
            motor.Part0,motor.Part1=parent,part
            motor.Parent=part
            joints[key]=motor
        end
        return part
    end
    local root=link("HumanoidRootPart")
    model.PrimaryPart=root
    local pelvis=link("LowerTorso",root,"Root")
    local ribs=link("UpperTorso",pelvis,"Waist")
    link("Head",ribs,"Neck")
    for _,s in {"Left","Right"} do
        local thigh=link(s.."UpperLeg",pelvis,s.."Hip")
        local calf=link(s.."LowerLeg",thigh,s.."Knee")
        link(s.."Foot",calf,s.."Ankle")
        local arm=link(s.."UpperArm",ribs,s.."Shoulder")
        local fore=link(s.."LowerArm",arm,s.."Elbow")
        link(s.."Hand",fore,s.."Wrist")
    end
    local controller=Instance.new("AnimationController",model)
    local animator=Instance.new("Animator",controller)
    local clip=Instance.new("Animation",controller)
    clip.AnimationId="rbxassetid://507767714"
    model.Parent=workspace
    a.m.Destroying:Once(function() model:Destroy() end)
    local ok,track=pcall(animator.LoadAnimation,animator,clip)
    if not ok then model:Destroy() return false end
    track.Looped=true
    track.Priority=Enum.AnimationPriority.Movement
    return {track=track,j=joints,root=root}
end

local function sampleRun(a,now,distance)
    local dt=math.max(.001,now-(a.runTime or now-.016))
    a.runTime=now
    if a.weight==0 then
        if a.driver then a.driver.track:Stop(0) end
        if a.runPose then a.m:SetAttribute("LobbyRunSource","Idle") end
        a.runPose=nil
        a.runSpeed=0
        return
    end
    if a.driver==nil then a.driver=lobbyDriver(a) end
    local driver=a.driver
    if not driver then return end
    local track,j=driver.track,driver.j
    if distance>0 then
        a.runSpeed=(a.runSpeed or 0)+(math.min(distance/dt,36)-(a.runSpeed or 0))*(1-math.exp(-24*dt))
    end
    local rate=clamp((a.runSpeed or 0)/16,.65,2)
    if not track.IsPlaying then track:Play(0,1,rate) else track:AdjustSpeed(rate) end
    if (driver.root.Position-a.now.Position).Magnitude>12 then driver.root.CFrame=a.now end
    local root=j.Root.Transform
    local left,right=j.LeftHip.Transform,j.RightHip.Transform
    if track.Length<=0 or (left==F() and right==F()) then
        a.runPose=nil
        a.m:SetAttribute("LobbyRunSource","Fallback")
        return
    end
    local runSample=driver
    a.runPose=runSample
    runSample.chest=root.Rotation*j.Waist.Transform.Rotation
    runSample.neck=j.Neck.Transform.Rotation
    local weight=a.weight
    local function limb(side,hip,knee,shoulder,elbow)
        local axis=(root.Rotation*hip.Rotation)
        local line=(axis.UpVector+(axis*knee).UpVector)*.5
        local angle=math.atan2(line.Z,line.Y)
        local arm=shoulder.Rotation*F():Lerp(elbow.Rotation,.5)
        runSample[side]=arm
        local lift=clamp(1-line.Magnitude,0,.34)*weight*a.hip
        return angle*weight,lift
    end
    a.left,runSample.leftLift=limb(-1,left,j.LeftKnee.Transform,j.LeftShoulder.Transform,j.LeftElbow.Transform)
    a.right,runSample.rightLift=limb(1,right,j.RightKnee.Transform,j.RightShoulder.Transform,j.RightElbow.Transform)
    a.m:SetAttribute("LobbyRunSource","507767714")
    a.m:SetAttribute("LobbyRunPhase",track.TimePosition)
    a.m:SetAttribute("LobbyRunKnee",(j.RightKnee.Transform:ToOrientation()))
end

"""
def patch(data):
    i=data.index(b'local WolfBinder=require',data.index(b'>UnitMotion</string>'))
    j=data.index(b'return Motion\n]]>',i)
    src=data[i:j].decode()
    def edit(old,new):
        nonlocal src
        assert src.count(old)==1,old
        src=src.replace(old,new)
    edit('function Motion.advance(a,now)',DRIVER+'function Motion.advance(a,now)')
    edit('        a.runBlend,a.stepLift=0,0','''        if a.wasHero and a.driver then sampleRun(a,now,distance) end
        a.runBlend,a.stepLift=0,0''')
    edit('        local load=if a.guard or a.style==','''        sampleRun(a,now,distance)
        if a.runPose then
            local height=a.runPose.j.Root.Transform.Y*a.hip/2
            return a.now*F(0,clamp(height,-.09,.22)*a.weight,0)
        end
        local load=if a.guard or a.style==''')
    edit('    local moving=(a.wasHero or a.closeMotion) and r.torso','''    local runSample=a.runPose
    local locomotion=if runSample then a.weight*(1-e) else 0
    local moving=(a.wasHero or a.closeMotion) and (r.torso or runSample)''')
    edit('        upper=b*F(shift*hip','''        if runSample then
            local x,y,z=runSample.chest:ToOrientation()
            pitch=pitch*e+x*locomotion
            yaw=yaw*e+y*locomotion
            roll=roll*e+z*locomotion
            shift=shift*e+runSample.j.Root.Transform.X*.5*locomotion
        end
        upper=b*F(shift*hip''')
    edit('    elseif e>0 and a.m then','    elseif (e>0 or runSample) and a.m then')
    edit('    joint(r.head,upper,-.56*pitch','''    if runSample and r.head and e==0 then
        r.head.group:PivotTo(upper*r.head.at*F():Lerp(runSample.neck,locomotion))
    else
    joint(r.head,upper,-.56*pitch''')
    edit('    joint(r.tail,upper,','    end\n    joint(r.tail,upper,')
    edit('    joint(r[-1],if lift>0','''    if runSample then
        joint(r[-1],b*F(0,runSample.leftLift,0),l,0,0)
        joint(r[1],b*F(0,runSample.rightLift,0),p,0,0)
    else
    joint(r[-1],if lift>0''')
    edit('    joint(r[1],if lift<0 then b*F(0,-lift,0) else b,float and .28*p or p,0,0)','''    joint(r[1],if lift<0 then b*F(0,-lift,0) else b,float and .28*p or p,0,0)
    end''')
    edit('    joint(arms[h],upper,main-counter','''    if runSample and locomotion>0 then
        local shared=bow or r.pairedGrip
        local function driveArm(side,x,y,z)
            local arm=arms[side]
            if not arm then return end
            local target=runSample[side]
            if shared then
                local angle=runSample[h]:ToOrientation()
                target=R(.15+.26*angle,0,0)
            end
            arm.group:PivotTo(upper*arm.at*R(x,y,z):Lerp(target,locomotion))
        end
        driveArm(h,main-counter-.23*stagger,h*sweep,h*arc+.075*bank)
        driveArm(-h,off+counter+.38*stagger,h*guardYaw,h*guardRoll+.075*bank)
        return
    end
    joint(arms[h],upper,main-counter''')
    return data[:i]+src.encode()+data[j:]


