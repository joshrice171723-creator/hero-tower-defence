local RosterCraft=require(script.Parent.Parent:WaitForChild("RosterCraft"))
-- Standalone client renderer. The private platform simulation owns all movement,
-- contacts, damage and stock counts. No per-actor events or input bindings.
local RingCast = {}
RingCast.__index = RingCast

local scripts = script.Parent
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("RingCommon")
local Assets = game:GetService("AssetService")
local Codec = game:GetService("EncodingService")
local Input = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Cast = require(scripts:WaitForChild("Cast"))
local Static = require(scripts:WaitForChild("StaticArt"))
local Weld = require(scripts:WaitForChild("VertexCounts"))
local Motion = require(scripts:WaitForChild("UnitMotion"))
-- Ringout retains the Cast bank and simulation clock. The combined client
-- supplies the same visual modules and compressed wardrobe used by Duel.
local common = scripts.Parent
local kits = require(game:GetService("ReplicatedStorage").Shared.FreeRosterKits)
local kitData=require(Shared:WaitForChild("RingKits"))
local airArt=kitData.air
local FreeLegs,PassSkin,PassArms,LegendLegs,SilkLegs
local keys = {Q=1,E=2,R=3,T=4}
local Free, Tailor, Craft, Pass, Armor, Boots
local Grip = require(common.DuelGrip)
local Stride = require(common.DuelStride)
local Cadence = require(common.DuelCadence)
local Forge = require(common.DuelForge)
local Upper = require(common.LegendUpper)
local Silk = require(common.SilkStage)
local Lux = require(common.SilkLux)
local V, F, R = Vector3.new, CFrame.new, CFrame.Angles
local HEIGHT, STEP = 8.3, 1/60
local byCode, slots = {}, {}
for _, info in require(Shared:WaitForChild("RingRoster")) do
    byCode[info.code] = info
end
-- Same request list as the source DuelForge, with its generated legendary arms.
local forged = {UC28=true, HC08=true, Otch=true, OC25=true, Udre=true, U008=true}
local living = 0

-- Pilot uses one compressed data bank per complete rig. Load just that bank
-- and retain its texture and mesh owners until the final mirror match clone exits.
local function unpackRow(row, expected)
    local packed = Codec:Base64Decode(buffer.fromstring(table.concat(row.chunks)))
    local bytes = Codec:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
    assert(buffer.len(bytes)==expected, "unexpected art length")
    return bytes
end

local function atlas(slot, bank, key)
    local saved = slot.paint[key]
    if saved then return saved.content end
    local row = assert(bank[key], "absent paint "..key)
    local size = Vector2.new(row.width,row.width)
    local pixels = unpackRow(row,4*row.width*row.width)
    local img = assert(Assets:CreateEditableImage({Size=size}), "image budget")
    slot.pendingImage = img
    img:WritePixelsBuffer(Vector2.zero,size,pixels)
    local owner = Static.image(img)
    slot.paint[key], slot.pendingImage = owner,nil
    return owner.content
end

-- Pilot.build's precise geometry path. UVs live on triangle corners so position
-- welding cannot remove a color seam. No approximate or stand-in meshes are used.
local function buildPart(slot, bank, name)
    local row = assert(bank[name],"absent hero part "..name)
    local paint = atlas(slot,bank,row.texture)
    local src = unpackRow(row,12*row.vertices+18*row.triangles)
    local owner = {}
    local m = Static.allocate(owner)
    table.insert(slot.owners,owner)
    local ids = table.create(row.vertices)
    local weld = Weld[name] and {} or nil
    local offset = 0
    for i=1,row.vertices do
        local q = V(buffer.readf32(src,offset), buffer.readf32(src,offset+4), buffer.readf32(src,offset+8))
        local id = weld and weld[q]
        if not id then
            id = m:AddVertex(q)
            if weld then weld[q]=id end
        end
        ids[i]=id
        offset+=12
    end
    if weld then
        assert(#m:GetVertices()==Weld[name],"changed vertex count "..name)
    end
    local corners,uv,seen = {},{},{}
    for i=1,row.triangles do
        for j=1,3 do
            corners[j] = assert(ids[buffer.readu16(src,offset)],"invalid triangle corner")
            local u,v = buffer.readu16(src,offset+2),buffer.readu16(src,offset+4)
            local key = u+v*65536
            if not seen[key] then seen[key]=m:AddUV(Vector2.new(u/65535,v/65535)) end
            uv[j]=seen[key]
            offset+=6
        end
        local face = m:AddTriangle(corners[1],corners[2],corners[3])
        m:SetFaceUVs(face,uv)
        if i%640==0 then task.wait() end
    end
    m:RemoveUnused()
    local p = Static.part(owner,true)
    p.Name=name
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
    pcall(function() p.DoubleSided=true end)
    p.Size=V(unpack(row.size))
    p.Color=Color3.new(1,1,1)
    p.Material=Enum.Material.SmoothPlastic
    p.TextureContent=paint
    assert(p.MeshContent.SourceType~=Enum.ContentSourceType.None and
        p.TextureContent.SourceType~=Enum.ContentSourceType.None,"empty art "..name)
    p:SetAttribute("ArtAtlas",row.texture)
    p:SetAttribute("PilotTriangles",row.triangles)
    return {part=p,mesh=owner.mesh,offset=V(unpack(row.origin)),pivot=V(unpack(row.pivot))}
end
local function part(...) return Static.build(buildPart,...) end

local function prepare(slot, info)
    local code=info.code
    local bank = require(scripts:WaitForChild(info.bank,12))
    if kits[code] then
        FreeLegs=FreeLegs or require(common.FreeRosterRig)
        Free=Free or require(common.FreeRosterPose)
        Tailor=Tailor or require(common.FreeTailor)
        Craft=Craft or require(common.FreeWeaponCraft)
    elseif info.tier=="Pass" then
        PassSkin=PassSkin or require(common.PassRosterSkin)
        PassArms=PassArms or require(common.PassRosterArms)
        Pass=Pass or require(common.PassRosterMotion)
        Armor=Armor or require(common.PassRosterArmor)
    elseif code=="UC28" then
        SilkLegs=SilkLegs or require(common.SilkLegs)
        Boots=Boots or require(common.LegendTailorSilk)
    elseif Silk.legend(code) then
        LegendLegs=LegendLegs or require(common.LegendLegs)
    end
    slot.upgrade = kits[code]~=nil or forged[code] or Upper[code]~=nil
    if slot.upgrade then Forge.request(code) end
    if Silk.legend(code) then Lux.prepare() end
    local failure
    Cast.prepare(function(name)
        return part(slot,bank,name)
    end,function(_,_,cause)
        failure=cause
    end,code)
    assert(Cast.loaded(code),failure or "rig not present")
    assert(Cast.ready({code=code,hero=true,t=info.team}),"unapproved cast")
    if slot.upgrade then
        local deadline=os.clock()+18
        while not Forge.ready(code) and not Forge.refused(code) and os.clock()<deadline do
            Forge.request(code) -- A resource retry must be polled after the cooldown.
            task.wait()
        end
        slot.upgrade=Forge.ready(code)
    end
end

local function reserve(self,info)
    local code=info.code
    living+=1
    local slot=slots[code]
    if not slot then
        slot={owners={},paint={},refs=1}
        slots[code],self.slot=slot,slot
        local ok,why=pcall(prepare,slot,info)
        if not ok then slot.reason=tostring(why) end
        slot.ready=true
    else
        slot.refs+=1
        self.slot=slot
        while not slot.ready do task.wait() end
    end
    if slot.reason then error(slot.reason,0) end
end

local function release(self)
    local slot=self.slot
    if not slot then return end
    self.slot=nil
    living-=1
    slot.refs-=1
    if slot.refs==0 then
        slots[self.code]=nil
        Cast.release(self.code)
        for _,owner in slot.owners do Static.clear(owner) end
        for _,owner in slot.paint do owner:Destroy() end
        if slot.pendingImage then slot.pendingImage:Destroy() end
    end
    -- A late Ringout reservation may complete after the main duel resumes.
    if living==0 and not workspace:FindFirstChild("Hero Duel") then
        if Tailor then Tailor.clear() end
        if Craft then Craft.clear() end
        Forge.clear()
        Lux.release()
    end
end

local function bodyPart(model,code,key)
    local p=model:FindFirstChild(code.."_"..key,true)
    assert(p and p:IsA("MeshPart"),"missing "..key)
    return p
end

local function assemble(self,info)
    local code,side,model=self.code,self.side,self.model
    local root=Instance.new("Part")
    root.Name="Foot pivot"
    root.Size=V(.1,.1,.1)
    root.CFrame=F()
    root.Anchored,root.CanCollide,root.CanQuery,root.CanTouch=true,false,false,false
    root.Transparency=1
    root.CastShadow=false
    root.Parent=model
    model.PrimaryPart=root

    -- Same non-UID high-detail branch as Pieces.preview -> Figures.figure.
    -- Measure actual boots before scaling. A low staff tip is not a foot.
    local _,_,rig=Cast.figure(model,code,1,false)
    assert(rig and rig.torso and rig.head and rig.arms[-1] and rig.arms[1]
        and rig[-1] and rig[1],"incomplete joints")
    local left,right=bodyPart(model,code,"Leg.L"),bodyPart(model,code,"Leg.R")
    local low=math.min(left.Position.Y-left.Size.Y/2,right.Position.Y-right.Size.Y/2)
    local box,size=model:GetBoundingBox()
    local length=box.Position.Y+size.Y/2-low
    assert(length>0 and length<100,"invalid model height")
    local factor=HEIGHT/length
    model:ScaleTo(model:GetScale()*factor)
    local visited={}
    local function rescale(j)
        if type(j)=="table" and j.group and j.at and not visited[j] then
            visited[j]=true
            j.at=F(j.at.Position*factor)*j.at.Rotation
        end
    end
    for _,j in rig do rescale(j) end
    for _,j in rig.arms do rescale(j) end
    for _,key in {"edgeL","edgeR","staffTip","bowRest"} do
        local point=rig[key]
        if point then rig[key]=F(point.Position*factor)*point.Rotation end
    end

    self.base=-low*factor
    self.auraHeight,self.rig,self.detail=HEIGHT,rig,true
    self.motion=assert(Motion.stand({code=code,t=side,modelX=side*16,modelY=0},rig,F()),"missing motion")
    local r=self.motion
    r.m,r.stand,r.strike=model,false,0
    -- Keep the original distance-based step solver. A hidden R15 driver in
    -- Workspace would run independently of the fighter's hitstop clock.
    r.driver=false
    self.freeKit,self.freeLife=kits[code],1
    self.pass=info.tier=="Pass"
    if self.slot.upgrade and not self.basic then
        assert(Forge.install(self) and self.forge,"failed costume fit")
    end
    Cadence.bind(self,side,Input.TouchEnabled)
    Grip.bind(self)
    if not self.basic and (self.steel or code=="HC33") then Forge.bindWeapon(self) end
    model.Name=info.name
    model:SetAttribute("RingHero",code)
    model:SetAttribute("RingSide",side)
    model:SetAttribute("RingHeight",HEIGHT)
    self.boots={left,right}
    self.head=bodyPart(model,code,"Head")
    self.portraitRig=model:Clone()
    self.portraitRig.Name="Portrait · "..info.name
end


-- Use one frozen neutral clone for the HUD. A camera fitted to the named head
-- leaves weapons, long horns and wings out of the framing calculation.
function RingCast:portrait(viewportFrame)
    assert(not self.disposed and viewportFrame:IsA("ViewportFrame"),"expected a live ViewportFrame")
    local portrait=self.portraitRig
    if not self.camera then
        local camera=Instance.new("Camera")
        camera.Name="Portrait camera"
        camera.FieldOfView=25
        self.camera=camera
        portrait:PivotTo(F())
    end
    local camera=self.camera
    if self.viewport and self.viewport~=viewportFrame and self.viewport.CurrentCamera==camera then
        self.viewport.CurrentCamera=nil
    end
    self.viewport=viewportFrame
    local head=if self.simple then portrait:FindFirstChild(self.code.."_Head",self.eclipse==true) else bodyPart(portrait,self.code,"Head")
    local bounds=viewportFrame.AbsoluteSize
    local aspect=if bounds.Y>0 and bounds.X>0 then math.clamp(bounds.X/bounds.Y,.48,2) else 1
    local height=math.max(head.Size.Y*1.72, head.Size.X*1.26/aspect, HEIGHT*.51)
    local target=head.Position-V(0,head.Size.Y*.19,0)
    local yaw=if self.side==1 then -.25 else .25
    local distance=.5*height/math.tan(math.rad(camera.FieldOfView*.5))+.32*head.Size.Z
    camera.CFrame=CFrame.lookAt(target+V(yaw,.045,-1).Unit*distance,target)
    viewportFrame.LightColor=Color3.fromRGB(246,233,220)
    viewportFrame.LightDirection=V(-.4,-.61,.79)
    viewportFrame.Ambient=Color3.fromRGB(161,171,197)
    camera.Parent=viewportFrame
    portrait.Parent=viewportFrame
    viewportFrame.CurrentCamera=camera
    return portrait
end

local attacks={
    attack={start=4,finish=7,last=18,style="quick",beat=2,draw=.112},
    heavy={start=7,finish=11,last=31,style="power",beat=3,draw=.155},
    special={start=2,finish=12,last=30,style="sweep",beat=1,draw=.101},
}

-- Retiming is visual only. The simulation decides the exact contact ticks.
-- Spells can resolve between two 30 Hz snapshots. Keep the cast cue even on a short release.
function RingCast:cast(e)
    self.silkAt,self.silkCast,self.legendArt=self.poseClock,e.moveId,e.art
end

local function gesture(a,p,h,now,action,frame,changed)
    local r,sequence=a.motion,attacks[action]
    local charging=action=="heavyCharge" or action=="attackCharge" or action=="skillCharge"
    if p.moveKey and (action=="attack" or action=="heavy" or action=="skill") then
        local start=math.max(1,p.wind or 1)
        local style=p.moveStyle or (sequence and sequence.style) or "power"
        if action=="skill" then
            h.castCode=p.moveId
            h.casting=if frame<start then p.moveId else nil
            h.castLeft=math.max(0,(start-frame)*STEP)
            h.castProgress=math.clamp(frame/start,0,1)
            style=p.moveId or style
        end
        sequence={start=start,last=p.total or start+1,style=style,beat=(sequence and sequence.beat) or 3,draw=start*STEP}
    end
    -- Use the replicated live aim during a held wind-up as well as release.
    if (charging or sequence) and p.aimX and p.aimY then
        local ray=V(p.aimX,p.aimY,0)
        if ray.Magnitude>.05 then h.facing=ray.Unit end
    end
    if changed then
        a.fired=false
        a.deadline,a.windSample,a.pressTime=nil,nil,nil
        if action=="hit" then
            a.release=nil
            Cadence.hide(a)
            Motion.hit(r,now,.16,false)
        elseif sequence or charging then
            a.release=nil
        end
    end
    if charging then
        local kind=if action=="skillCharge" then p.moveId
            elseif action=="heavyCharge" and p.alt then "spell"
            elseif action=="heavyCharge" then "burst" else "power"
        h.holdKind,h.style=kind,kind
        h.charging=math.clamp(p.charge or 0,0,1)
    elseif sequence then
        h.style,h.beat=sequence.style,sequence.beat
        if frame<sequence.start then
            h.wind=(sequence.start-frame)/math.max(1,sequence.start-1)*sequence.draw
        else
            if not a.fired then
                a.fired=true
                local at=now-(frame-sequence.start)*STEP
                a.release,a.beat=at,sequence.beat
                r.strike+=1
                Motion.duelStrike(r,at)
                if r.motionContactAt and r.pulse then
                    r.pulse-=math.clamp(r.motionContactAt-at,0,.16)
                    r.motionContactAt=at
                end
                if a.forge and a.mount and a.mount.nock then a.forge.shotAt=now end
            end
            h.recovery=math.max(0,sequence.last-frame+1)*STEP
        end
    end
    a.primed=h.wind~=nil or h.charging~=nil
end

local function movement(a,p,action,changed,face)
    local vx,vy=p.vx or 0,p.vy or 0
    local grounded=p.ground
    if grounded==nil then grounded=p.grounded end
    if grounded==nil then grounded=math.abs(vy)<.01 end
    if action=="jump" or action=="fall" or action=="ledge" then grounded=false end
    grounded=grounded~=false and grounded~=0
    local air=not grounded
    if a.air~=nil and a.air~=air then
        if air then a.launch+=1 else a.land+=1 end
    elseif air and changed and action=="jump" then a.launch+=1 end
    a.air=air
    local vxArt=math.clamp(vx,-55,55)
    local dodge=action=="dodge"
    local direction=if math.abs(vx)>.05 then math.sign(vx) else face
    local push=action=="hit" and math.abs(vx)>.4
    a.travel=V(vxArt,0,0)
    a.motor={
        ground=grounded,vy=vy,speed=math.max(19,math.abs(vxArt)),velocity=a.travel,
        launch=a.launch,land=a.land,kick=air and action=="jump" and p.airJump==false,
        falling=vy< -34,dashSteps=dodge and 1 or 0,dash=V(direction,0,0),
        knocked=push,push=push and a.travel or nil,pushTime=push and (p.stun or 0)*STEP or 0,
    }
end

local function sole(part)
    local f,size=part.CFrame,part.Size
    return f.Y-.5*(math.abs(f.RightVector.Y)*size.X+math.abs(f.UpVector.Y)*size.Y+
        math.abs(f.LookVector.Y)*size.Z)
end

local function airPose(p,frame,quiet)
    if not p.airStrike or p.ground or (p.action~="attack" and p.action~="heavy") then return 0,0 end
    local age=frame-(p.wind or 1)
    local phase=if age<0 then math.clamp(1+age/4,0,1) else math.clamp(1-age/8,0,1)
    local weight=phase*phase*(3-2*phase)
    if quiet then weight*=.52 end
    local art=airArt[p.code]
    if art and p.moveKey=="basic" then
        local rate=art.tempo
        local pull=math.clamp(-age*.25,0,1)
        local follow=math.clamp(age*.125,0,1)
        local torque=(1.5-.5*rate)*weight
        if p.airStrike=="Backstrike" then return -.29*torque,(-.76+pull*.92)*weight end
        if p.airStrike=="Reach" then return (.19-.35*pull)*torque,(.37-pull*.65)*weight end
        if p.airStrike=="Sweep" then return (.12-.26*follow)*torque,(.54-.95*follow+.21*pull)*rate*weight end
        if p.airStrike=="Spike" then return -.34*torque,(-.91+.62*pull)*weight end
        if p.airStrike=="Launcher" then
            local lift=if art.glyph=="hands" or art.glyph=="pinch" then .95 elseif art.glyph=="fork" then .55 else .77
            return (.3-.45*pull)*torque,(lift-.54*pull)*weight
        end
    end
    local tilt=if p.airStrike=="Launcher" then 1 elseif p.airStrike=="Spike" then -1 else 0
    if tilt==0 then
        local slash=math.clamp(.14-age*.16,-.48,.54)
        return -.08*weight,slash*weight
    end
    return tilt*.30*weight,tilt*.77*weight
end

local function angleArm(a,angle)
    if angle==0 or not a.rig or a.rig.pairedGrip or not a.rig.arms then return end
    local arm=a.rig.arms[a.weaponHand or a.motion.hand]
    if not arm or not arm.group or not arm.group.Parent then return end
    local at=arm.group:GetPivot()
    arm.group:PivotTo(F(at.Position)*R(0,0,angle)*at.Rotation)
end

-- Ringout only. These are local offsets on the finished costume. Attack
-- directions and time come from the simulated cast, never from local input.
local sides={-1,1}
local function smooth(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end

-- Signed world-space offsets on top of the existing costume pose. The
-- server owns the lip, the handoff to get-up, and the grounded warning.
local function edgeBeat(p,quiet)
    if p.grabbed or p.grabbing or p.concealed or (p.respawn or 0)>0 or (p.stun or 0)>0 then return end
    local face=if (p.face or 1)<0 then -1 else 1
    local age=math.max(0,(p.frame or 1)-1)
    if p.action=="ledge" or p.mantle then
        local rise=p.mantle or 0
        local grip=1-smooth((rise-.08)/.57)
        local pull=math.sin(math.pi*rise)
        local sway=0
        if not quiet and not p.mantle then
            -- Catch, damped swing, breathing, then strain near the two-second release.
            sway=.16*math.sin((age+1)*.29)*math.exp(-age/17)
                +.032*math.sin(age*.13)+.041*smooth((age-84)/32)*math.sin(age*.56)
        end
        local lean=if quiet then .045 else .10
        return {face=face,grip=grip,arm=0,
            lipX=p.ledgeX or p.x+2*face,lipY=p.ledgeY or p.y+6.6,
            pitch=face*(lean*(grip-1.8*pull)+sway),shift=face*.20*pull,drop=.14*pull}
    end
    local edge=p.edgeLean
    if not edge or math.abs(edge)<.001 or not p.ground or p.crouching or p.dashPhase
        or (p.action~="idle" and p.action~="run") then return end
    local wobble=if quiet then 0 else .52*math.sin(age*.38)*math.exp(-age/32)+.16*math.sin(age*.166)
    local tilt=edge*(if quiet then .58 else 1+wobble)
    -- Hips pull inland as the chest pitches over the toe. The free arm
    -- counterbalances without separating a paired weapon from either hand.
    return {face=face,shift=-.25*tilt,drop=.30*math.abs(tilt),pitch=-.32*tilt,arm=-.91*tilt}
end

local function edgeDelta(pos,beat,hip)
    local center=pos+V(0,hip,0)
    return F(center+V(beat.shift,-beat.drop,0))*R(0,0,beat.pitch)*F(-center)
end

-- Rotation in the plane of play takes the short path across the angle seam.
local function palmTurn(shoulder,palm,beat)
    local x,y=palm.X-shoulder.X,palm.Y-shoulder.Y
    local dx,dy=beat.lipX-shoulder.X,beat.lipY-shoulder.Y
    local angle=math.atan2(x*dy-y*dx,x*dx+y*dy)*beat.grip
    local turn=F(shoulder)*R(0,0,angle)*F(-shoulder)
    local solved=turn*palm
    local fix=V(math.clamp(beat.lipX-solved.X,-1.32,1.32),
        math.clamp(beat.lipY-solved.Y,-1.62,1.62),0)*beat.grip
    return turn,fix
end

-- Forward load, hip drop, chest pitch, shoulder angle, torso yaw. Pitch is
-- positive up. Keep the camera-facing uppercut distinct from a horizontal jab.
local shapes={
    Jab={.24,.12,-.075,.15,.09}, Jab2={.32,.17,-.11,-.18,-.18},
    Jab3={.52,.33,-.19,.32,.27}, Rapid={.28,.15,-.09,.20,-.12},
    SideTilt={.40,.19,-.14,-.28,.20}, UpTilt={.12,.09,.18,.69,-.11},
    DownTilt={.28,.72,-.25,-.42,.13}, SideFinish={.64,.44,-.22,-.43,.36},
    UpFinish={.18,.18,.26,.89,-.24}, DownFinish={.23,.96,-.32,-.55,.42},
    Rush={.48,.45,-.26,.28,.18}, Ledge={.36,.41,.12,.56,-.19},
    Floor={.28,.71,-.19,-.39,.40},
}
local function strikeShape(p,frame,quiet)
    local name=p.standStrike or (p.rushStrike and "Rush") or p.floorMove
    local shape=shapes[name]
    if not shape then return end
    local age=frame-math.max(p.wind or 1,1)
    local endAt=math.clamp((p.total or 0)-(p.wind or 1),4,12)
    local weight=if age<0 then smooth((age+7)/5) else 1-smooth(age/endAt)
    local snap=smooth((age+3)/3)
    local beat=1
    if name=="Rapid" and age>=0 and not quiet then
        -- One attack signal. Three close visual beats in the same release.
        local cycle=math.clamp(age/math.min(9,endAt),0,1)
        beat=math.cos(cycle*5*math.pi)
        weight=1-smooth((cycle-.79)/.21)
    end
    local shove=weight*(snap*(.36+.64*beat)-.52*(1-snap))
    local follow=weight*(snap*(beat-.54*smooth(age/6))-.64*(1-snap))
    local strong=name=="UpFinish" or name=="DownFinish" or name=="SideFinish"
    local sink=shape[2]*weight*(if name=="UpFinish" then 3.5-2.5*snap else 1)
    if strong then sink+=.14*weight*(1-snap) end
    return shape[1]*shove,sink,shape[3]*shove,shape[4]*follow,shape[5]*follow
end

local function stance(p,frame,quiet)
    local q=p.action
    if p.grabbed or p.grabbing or p.concealed then return end
    -- The landing window still owns a committed aerial until recovery ends.
    if p.ground and (q=="attack" or q=="heavy") and
        (p.quickLanding==true or type(p.quickLanding)=="number" and p.quickLanding>0) then
        return .11,.63,-.19,.16,.08
    end
    if p.airStrike then return end
    if q=="downed" then return 0,0,1.48,0,0,"flat" end
    if not p.ground then return end
    if q=="attack" or q=="heavy" then return strikeShape(p,frame,quiet) end
    if q=="dodge" and p.floorOption then
        local u=smooth((frame-1)/12)
        local roll=p.floorOption=="TechRoll" or p.floorOption=="Roll"
        if roll and not quiet then
            local direction=if (p.vx or 0)*(p.face or 1)<0 then -1 else 1
            return 0,0,-direction*2*math.pi*u,0,0,"roll"
        end
        if p.floorOption=="Rise" and not quiet then return 0,0,1.48*(1-u),0,0,"flat" end
        return 0,.85*(1-u),-.25*(1-u),0,0
    end
    if q=="hit" or q=="shield" or q=="dodge" or q=="skill" then return end
    if p.crouching then return -.20,1.08,-.39,.24,.04 end
    if p.dashPhase=="brake" then return -.31,.67,.24,.31,-.12 end
    if p.dashPhase=="dash" then return .26,.36,-.26,-.24,.08 end
    if p.dashPhase=="run" then return .08,.09,-.10,0,0 end
end

local function wrist(a,side)
    if a.freeRig then return a.freeRig[side].wrist end
    if a.legendLinks then return a.legendLinks[side].wrist end
    if a.silkSleeves then return a.silkSleeves[side].offset end
    local skin=a.passSkin
    if skin and skin.installed then return skin.arms[side].wrist*skin.scale end
    return V(0,-1.94,-.36)
end

-- Rotate the existing hand and all fitted sleeve links around one world
-- shoulder. This leaves the weapon sockets, gloves and their geometry intact.
local function turnLimb(a,side,turn)
    local joint=a.rig.arms[side]
    joint.group:PivotTo(turn*joint.group:GetPivot())
    local function carry(part)
        if part and part.Parent then part.CFrame=turn*part.CFrame end
    end
    local pair=if a.freeRig then a.freeRig[side].sleeve elseif a.legendLinks then a.legendLinks[side] else nil
    if pair then
        carry(pair.top.part)
        carry(pair.low.part)
    elseif a.silkSleeves then
        for _,part in a.silkSleeves[side] do
            if typeof(part)=="Instance" and part:IsA("BasePart") then carry(part) end
        end
    elseif a.passSkin and a.passSkin.installed then
        carry(a.passSkin.arms[side].part)
        local set=a.passArms
        if set and set.visible then
            for _,link in set.links do
                if link.joint==joint then carry(link.part) end
            end
        end
    end
    if a.steel and a.weaponHand==side then carry(a.steel.part) end
end

local function edgePose(a,beat)
    local side=if (a.weaponHand or a.motion.hand)==-1 then 1 else -1
    local rig=a.rig
    local root=rig.torso.group:GetPivot()*rig.torso.at:Inverse()
    local shoulder=(root*rig.arms[side].at).Position
    if not beat.grip then
        if not rig.pairedGrip then
            turnLimb(a,side,F(shoulder)*R(0,0,beat.arm)*F(-shoulder))
        end
        return
    end
    local palm=rig.arms[side].group:GetPivot()*wrist(a,side)
    local turn,fix=palmTurn(shoulder,palm,beat)
    if rig.pairedGrip then turnLimb(a,-side,turn) end
    turnLimb(a,side,turn)
    a.model:PivotTo(a.model:GetPivot()+fix)
end

-- Keep the solved ankles in their original floor frames. The three costume
-- families have different knee rigs. Reuse their own solvers and fit points.
local function plant(a,h,base,stride,delta,now,quiet)
    if a.freeRig and a.freePose and a.freeSolvedAt==now then
        local s=a.freePose
        local drop=V(0,s.drop or 0,0)
        for _,side in sides do
            local leg=s[side]
            local hip=delta*(leg.hip-drop)
            local toe=base:VectorToWorldSpace(V(.27*side,-.04,-1))
            leg.knee=FreeLegs.leg(a,side,hip,leg.last,toe)
        end
    elseif a.passStride and a.passSkin and a.passSkin.installed and a.passStride.pelvis then
        local s=a.passStride
        local pelvis=s.pelvis
        s.pelvis=s.base:ToObjectSpace(delta*s.base*pelvis)
        -- The solved mantle already moved with the actor. Do not evaluate
        -- its angular velocity again with a zero-length time step.
        local skin=a.passSkin
        local garment=skin.garment
        skin.garment=nil
        PassSkin.pose(a,h,base,s,now,0,quiet)
        skin.garment=garment
        s.pelvis=pelvis
        if a.passArms then PassArms.pose(a,h,base,now,0) end
    elseif a.legendLegs and a.legendLegs.installed then
        LegendLegs.pose(a,h,base,stride,now,0,quiet)
    elseif a.silkLegs then
        -- SilkLegs includes its own whole-body landing offset. Undo only
        -- that second translation without moving the solved boots.
        local old=a.silkPose
        local land=stride and stride.land
        a.silkPose=nil
        if stride then stride.land=0 end
        SilkLegs.pose(a,h,base,stride,now,0,quiet)
        if stride then stride.land=land end
        a.silkPose=old
    else
        -- A budget fallback has single rigid legs. Splay their original
        -- hip pivots, then use RingCast's normal visible-boot sole check.
        local bend=math.clamp(a.pos.Y-delta:PointToWorldSpace(a.pos).Y,0,1)
        if bend>.01 then
            for _,side in sides do
                local leg=a.rig[side].group
                local at=leg:GetPivot()
                leg:PivotTo(F(at.Position)*R(0,0,side*.79*math.sqrt(bend))*at.Rotation)
            end
        end
    end
end

local function floorPose(a,p,h,base,stride,frame,now,quiet)
    local beat=edgeBeat(p,quiet)
    if beat then
        local hip=math.clamp(a.motion.hip or 3.1,2.1,4.5)
        local delta=edgeDelta(a.pos,beat,hip)
        a.model:PivotTo(delta*a.model:GetPivot())
        if not beat.grip then plant(a,h,base,stride,delta,now,quiet) end
        edgePose(a,beat)
        return beat.grip~=nil
    end
    local reach,drop,pitch,arm,yaw,kind=stance(p,frame,quiet)
    if not reach then return false end
    local face=a.face
    local model=a.model
    local pos=a.pos
    if kind=="flat" or kind=="roll" then
        -- Rotate about the body center. The projected half-height follows
        -- the floor as the shoulders come down, with no sideways travel.
        local half=math.clamp((a.head.Position.Y-pos.Y)*.53,2.5,4.1)
        local lift=half*math.abs(math.cos(pitch))+1.08*math.abs(math.sin(pitch))
        local pivot=F(pos+V(0,lift,0))*R(0,0,face*pitch)*F(-pos-V(0,half,0))
        model:PivotTo(pivot*model:GetPivot())
        return true
    end
    local kit=kitData.get(a.code)
    local shooting=p.form=="ranged" or (kit and kit.ranged and p.form~="E002")
    local swing=p.action=="attack" or p.action=="heavy"
    if swing and shooting then
        -- Retain the shot's exact draw-plane angle. Convey the accent through
        -- recoil and height instead, including up and down aimed weapons.
        reach=reach-.44*arm
        pitch,arm,yaw=0,0,0
    elseif a.rig.pairedGrip or shooting then arm=0 end
    if quiet then
        reach,pitch,arm,yaw=reach*.48,pitch*.67,arm*.58,0
        if swing then drop*=.65 end
    end
    if math.abs(reach)+math.abs(pitch)+math.abs(drop)+math.abs(arm)+math.abs(yaw)<.001 then return false end
    local hip=math.clamp(a.motion.hip or 3.1,2.1,4.5)
    local center=pos+V(0,hip,0)
    drop=math.min(drop,hip*.34)
    local d=F(center+V(face*reach,-drop,0))*R(0,face*yaw,face*pitch)*F(-center)
    model:PivotTo(d*model:GetPivot())
    plant(a,h,base,stride,d,now,quiet)
    if math.abs(arm)>.001 then
        local hand=(a.passPose and a.passPose.hand) or a.weaponHand or a.motion.hand or 1
        if hand~=-1 and hand~=1 then hand=1 end
        local rig=a.rig
        local root=rig.torso.group:GetPivot()*rig.torso.at:Inverse()
        local pivot=(root*rig.arms[hand].at).Position
        turnLimb(a,hand,F(pivot)*R(0,0,face*arm)*F(-pivot))
    end
    return false
end

function RingCast:draw(p,dt,clock)
    if self.disposed then return end
    local action=p.action or "idle"
    local frame=math.max(p.frame or 1,1)
    local changed=action~=self.lastAction or frame<(self.lastFrame or 0)
    if p.floorMove and p.castId and p.castId~=self.floorCast then changed=true end
    self.floorCast=p.castId
    if action=="out" or p.concealed then
        if self.model.Parent then self.model.Parent=nil end
        self.lastAction,self.lastFrame=action,frame
        self.wall=clock
        return
    end
    -- A cloaked owner still sees a translucent silhouette. The other seat
    -- receives an out-of-view pose and only the last public position.
    local cloak=p.hidden==true
    if cloak~=(self.cloaked==true) then
        self.cloaked=cloak
        for _,part in self.model:GetDescendants() do
            if part:IsA("BasePart") then part.LocalTransparencyModifier=if cloak then (if p.code=="OC32" then .625 else .48) else 0 end
        end
    end
    dt=math.clamp(dt or STEP,0,.1)
    local elapsed=if clock and self.wall then math.clamp(clock-self.wall,0,.1) else dt
    self.wall=clock
    local pos=V(p.x or 0,p.y or 0,0)
    if self.posed and not changed and ((p.hitstop or 0)>0 or (p.visualHitstop and p.face==self.face and (pos-self.pos).Magnitude<8)) then
        if pos~=self.pos then
            self.model:PivotTo(self.model:GetPivot()+(pos-self.pos))
            self.pos=pos
        end
        return
    end
    self.poseClock+=elapsed
    local now=self.poseClock
    local face=if (p.face or self.face)<0 then -1 else 1
    self.face=face
    if self.simple then
        -- Allocation fallback has no fitted rig. Rebuild its arm from the
        -- original local frame every draw so releasing never accumulates tilt.
        local base=F(pos)*R(0,-face*math.rad(102),0)
        local beat=edgeBeat(p,Gui.ReducedMotionEnabled)
        if beat then base=edgeDelta(pos,beat,if beat.grip then 3 else 0)*base end
        self.model:PivotTo(base)
        local arm=self.edgeArm
        arm.CFrame=base*F(-1.96,4.81,0)
        if beat then
            local shoulder=base*V(-1.96,6.26,0)
            if beat.grip then
                local turn,fix=palmTurn(shoulder,base*V(-1.96,3.36,0),beat)
                arm.CFrame=turn*arm.CFrame
                self.model:PivotTo(base+fix)
            else
                arm.CFrame=F(shoulder)*R(0,0,beat.arm)*F(-shoulder)*arm.CFrame
            end
        end
        self.pos,self.posed,self.lastAction,self.lastFrame=pos,true,action,frame
        self.model.Parent=self.parent
        return
    end
    local first=not self.posed or self.lastAction=="out" or (pos-self.pos).Magnitude>8
    if first then self.duelStride,self.air=nil,nil end
    self.pos=pos
    movement(self,p,action,changed,face)
    local h={
        code=self.code,side=self.side,hp=1,out=false,pos=pos,motor=self.motor,
        guarding=action=="shield",facing=V(face,0,0),recovery=0,
    }
    gesture(self,p,h,now,action,frame,changed)
    local key=keys[p.moveKey]
    h.strike=self.motion.strike
    if self.pass then h.passSlot=key end
    if self.freeKit then
        h.freeLife,h.freeSlot=1,key
        if action=="skillCharge" then h.freeHold=key end
    end
    if self.legendArt and self.silkAt and action=="skill" and p.moveId==self.silkCast then
        h.legendAct,h.legendAge=self.legendArt,math.max(0,now-self.silkAt)
    end
    h.formCode=p.form
    h.moonShift=p.form=="E002" or p.form=="ranged"
    h.ironColossus=p.form=="colossus"
    h.winterBarbs=p.toggle and p.toggle.E
    h.castSustain=if p.status and p.status.vortex then "AOww" elseif p.channel then p.moveId else nil
    h.castRemain=if p.status and p.status.vortex then p.status.vortex/60 else nil
    self.lastAction,self.lastFrame=action,frame
    -- Turn the chest slightly towards the fixed camera. Aim stays on the X axis.
    self.yaw=-face*math.rad(102)
    local tilt,stroke=airPose(p,frame,Gui.ReducedMotionEnabled)
    local base=F(pos+V(0,self.base,0))*R(0,self.yaw,0)
    if tilt~=0 then base=F(base.Position)*R(0,0,face*tilt)*base.Rotation end
    local r=self.motion
    -- Vertical travel and cross-stage respawns must not advance a planted stride.
    if first or self.air then
        r.now=base
    else
        r.now=r.now.Rotation+V(r.now.X,base.Y,0)
    end
    r.from,r.to,r.runTarget,r.motionActive=r.now,base,1,true
    local body=Motion.advance(r,now) or base
    if h.wind then
        r.engage,r.wind,r.drive,r.follow=1,math.clamp(1-h.wind*1.6,.25,1),0,0
    elseif h.charging then
        r.engage,r.wind,r.drive,r.follow=1,.3+.7*h.charging,0,0
    end
    local quiet=Gui.ReducedMotionEnabled
    local x,y,z=Cadence.frame(self,h,now,quiet)
    local legend=not self.basic and Silk.legend(self.code)
    local solver=if legend and self.code=="UC28" then Silk.stride else Stride
    local stride=(self.forge or legend)
        and solver.sample(self,h,base,now,dt,quiet,nil,nil)
    if stride then body=base else body=Cadence.travel(self,h,body,now,dt,quiet) end
    if self.steel then Forge.restoreWeapon(self) end
    self.model:PivotTo(body)
    if self.freeRig and stride and self.weaponHand and self.tip and self.form then
        if self.form[4]=="bow" then Grip.pose(self,h,now,body,false,quiet,h.facing) end
        Free.pose(self,h,body,stride,now,dt,quiet,h.facing)
    elseif stride then
        solver.pose(Motion,self,h,body,stride)
    else
        Motion.pose(r,body)
        Cadence.legs(self,h,body,now,quiet)
    end
    if not (self.freeRig and stride and self.weaponHand and self.tip and self.form) then
        Cadence.finish(stride and stride.finish or self,x,y,z,body)
        Grip.pose(self,h,now,body,false,quiet,h.facing)
    end
    angleArm(self,face*stroke)
    local offSole=false
    if legend then
        if self.forge and self.code~="UC28" then Forge.pose(self,h,now,dt,stride,quiet) end
        Silk.pose(self,h,body,stride,now,dt,quiet,h.facing)
        if self.forge and self.code~="UC28" then Forge.follow(self,h,now,dt,stride,quiet) end
        offSole=floorPose(self,p,h,base,stride,frame,now,quiet)
        if self.forge then
            Forge.finish(self,stride,now,dt,quiet)
            if self.code=="UC28" then Boots.pose(self) end
        end
    elseif self.forge then
        Forge.pose(self,h,now,dt,stride,quiet)
    end
    if self.steel then Forge.poseWeapon(self,h,body,stride,now,dt,quiet) end
    if self.freeRig and self.forge then
        if not legend then offSole=floorPose(self,p,h,base,stride,frame,now,quiet) end
        Tailor.step(self,h,body,now,dt,quiet,false)
        Craft.step(self,h,body,now,dt,quiet,false)
    elseif self.pass and not self.basic then
        Pass.pose(self,h,base,now,dt,quiet,h.facing,nil,nil)
        offSole=floorPose(self,p,h,base,stride,frame,now,quiet)
        Armor.pose(self,h)
    elseif not legend then
        offSole=floorPose(self,p,h,base,stride,frame,now,quiet)
    end
    -- Legendary articulation replaces the source boot meshes. Its solver already
    -- owns sole contact, including Silk Matron lifting onto her six legs.
    if not offSole and not self.air and self.boots[1].Transparency<1 and self.boots[2].Transparency<1 then
        local correction=pos.Y-math.min(sole(self.boots[1]),sole(self.boots[2]))
        if math.abs(correction)>.008 then self.model:PivotTo(self.model:GetPivot()+V(0,correction,0)) end
    end
    RosterCraft.pose(self,h,body,stride,now,dt,quiet,false)
    if self.model.Parent~=self.parent then self.model.Parent=self.parent end
    self.posed=true
end

function RingCast:destroy()
    if self.disposed then return end
    self.disposed=true
    if self.viewport and self.viewport.CurrentCamera==self.camera then self.viewport.CurrentCamera=nil end
    if self.camera then self.camera:Destroy() end
    if self.portraitRig then self.portraitRig:Destroy() end
    if self.spider and self.spider.model then self.spider.model:Destroy() end
    if self.model then self.model:Destroy() end
    if self.staged then self.staged:Destroy() end
    release(self)
end

local function create(parent,code,side,basic)
    local info=assert(byCode[code],"unknown RingRoster code "..tostring(code))
    assert(parent and (side==1 or side==2),"RingCast requires parent and side 1 or 2")
    local self=setmetatable({
        basic=basic,parent=parent,code=code,side=side,face=if side==1 then 1 else -1,
        poseClock=1,birth=1,pos=V(),launch=0,land=0,
    },RingCast)
    local ok,reason=pcall(function()
        reserve(self,info)
        if not self.slot.upgrade and (kits[code] or Silk.legend(code)) then self.basic=true end
        self.model=Instance.new("Model")
        assemble(self,info)
        local staged=Instance.new("Folder")
        self.staged=staged
        self.parent=staged
        self.model.Parent=staged
        local neutral={x=0,y=0,face=self.face,action="idle",frame=1,ground=true}
        self:draw(neutral,STEP,nil)
        if self.legendLegs then
            local deadline=os.clock()+12
            while not self.legendLegs.ready and not self.legendLegs.reason and os.clock()<deadline do task.wait() end
            assert(self.legendLegs.ready,"articulated legs unavailable")
            self:draw(neutral,STEP,nil)
        end
        self.parent=parent
        self.model.Parent=parent
        staged:Destroy()
        self.staged=nil
    end)
    if not ok then
        if not basic and self.slot and not self.slot.reason then
            -- Retain the source bank across an off-world costume retry.
            local recovered=create(parent,code,side,true)
            self:destroy()
            return recovered
        end
        self:destroy()
        warn("RingCast mesh unavailable",code,tostring(reason))
        return nil
    end
    return self
end

-- Last resort when the base editable mesh allocation itself is denied.
-- Keep a team silhouette at the same foot pivot until a fresh reservation.
local function simple(parent,code,side)
    local model=Instance.new("Model")
    model.Name=byCode[code].name
    local function block(name,size,position,color)
        local part=Instance.new("Part")
        part.Name=name
        part.Size=size
        part.CFrame=F(position)
        part.Color=color
        part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch=true,false,false,false
        part.Parent=model
        return part
    end
    local edge=Color3.fromRGB(248,217,164)
    local coat=if side==1 then Color3.fromRGB(50,112,183) else Color3.fromRGB(203,65,68)
    local boot=Color3.fromRGB(37,32,57)
    local pivot=block("Foot pivot",V(.1,.1,.1),V(),boot)
    pivot.Transparency=1
    model.PrimaryPart=pivot
    local head=block(code.."_Head",V(2,2,2),V(0,HEIGHT-1,0),edge)
    block("Tunic",V(3,3,1.7),V(0,4.8,0),coat)
    block("Visor",V(1.9,.47,.2),V(0,HEIGHT-1,-1),boot)
    local edgeArm
    for _,i in {-1,1} do
        local arm=block("Arm",V(.92,2.9,1),V(1.96*i,4.81,0),coat)
        if i==-1 then edgeArm=arm end
        block("Boot",V(1.27,3.3,1.4),V(.78*i,1.65,0),boot)
    end
    local self=setmetatable({parent=parent,code=code,side=side,face=if side==1 then 1 else -1,
        poseClock=1,pos=V(),model=model,head=head,portraitRig=model:Clone(),simple=true,edgeArm=edgeArm},RingCast)
    model.Parent=parent
    return self
end


-- Authored clips run at 60 Hz. The second column is the precise handoff
-- from held weapon to the projectile owned by RingFX in simulation space.
local EclipseCast={}
EclipseCast.__index=EclipseCast
do
    local clips={
        L={201,210},["R tap"]={225,236},["Hold L"]={1,49},["Hold R"]={393,459},
        Q={257,276},E={321,336},R={808,874},T={572,600},
    }
    local jumpIndex={jump=1,doubleJump=2,thirdJump=3}
    local weapon={quick="L",sweep="R tap",power="Hold L",burst="Hold R"}
    local renderScale=HEIGHT/5.85
    -- Compact halo is 5.25 studs high. Both versions share a sole pivot.
    local compactScale=HEIGHT/5.25
    local function position(p) return V(p.x or 0,p.y or 0,0) end
    local function facing(x,target,default)
        return if target and math.abs(target-x)>.02 then math.sign(target-x) else default
    end
    local function floorOf(a,pos)
        if a.view then return a.view:surfaceAt(pos.X,pos.Y,a.groundId) end
        return nil
    end
    local function visibility(parts,fade)
        for _,p in parts do p.LocalTransparencyModifier=fade end
    end
    -- Align the compact rig's fists to a common shot axis. Preserve both arm
    -- lengths. In the fully drawn pose the right fist holds the shaft's butt.
    local lightGrip,darkGrip=V(-1.242,1.916,-.38),V(1.439,2.429,-.792)
    local function handTarget(j,grip,sign)
        local at=j.at.Position
        local v=grip-at
        local height=2.78
        local z=sign*math.sqrt(v.Magnitude^2-at.X^2-(height-at.Y)^2)
        local target=V(0,height,z)
        local orient=CFrame.lookAt(Vector3.zero,target-at)*CFrame.lookAt(Vector3.zero,v):Inverse()
        return target,orient
    end
    local function compactBow(a)
        local bow={}
        -- Build only once. These pieces are in the left hand's local frame.
        local function edge(u,v,w,hot)
            local p=Instance.new("Part")
            p.Name=if hot then "Starbow edge" else "Starbow string"
            p.Size=V(w,w,(v-u).Magnitude)
            p.CFrame=CFrame.lookAt((u+v)*.5,v,Vector3.xAxis)
            p.Anchored,p.CastShadow,p.CanTouch,p.CanCollide,p.CanQuery=true,false,false,false,false
            p.Material=Enum.Material.Neon
            p.Color=if hot then Color3.fromRGB(60,223,255) else Color3.fromRGB(202,247,255)
            p.LocalTransparencyModifier=1
            p.Parent=a.lattice
            table.insert(bow,p)
        end
        local grip=lightGrip
        for _,side in {-1,1} do
            local u=grip
            for _,node in {{.4,-.3},{.93,-.04},{1.26,.49},{1.14,1.02},{1.39,1.28}} do
                local v=grip+V(0,node[2],side*node[1]*1.85)
                edge(u,v,.076,true)
                if math.abs(v.Z-grip.Z)>2.55 then edge(grip+V(0,a.nock.Z-a.iris.Z,0),v,.031,false) end
                u=v
            end
        end
        return bow
    end
    local function compact(a,h,base,now)
        local flight=a.key=="Hold L" and now-(a.release or 0)<.435
        local shot=if a.release then math.clamp((now-a.release)/.36,0,1) else 1
        local held=h.charging or 0
        local drawing=h.holdKind=="power" and held>.02
        local bow=drawing or flight
        if bow~=a.bowOn or flight~=a.away or a.alpha~=a.selfFade then
            a.alpha,a.bowOn,a.away=a.selfFade,bow,flight
            visibility(a.shell,a.alpha)
            visibility(a.fork,if flight then 1 else a.alpha)
            visibility(a.bow,if bow then a.alpha else 1)
        end
        local speed=math.min(1,a.travel.Magnitude/22)
        local stride=if a.motor.ground then math.sin(now*13)*speed else .46
        local lift=if h.windupKey then h.progress else math.max(held,(1-shot)^2)
        local reach=if bow then 1.51 elseif h.holdKind=="burst" then lift*2.25 else .9*lift
        local trident=-.12-lift*.68
        local lean=if a.lastAction=="hit" then .22 else -.14*lift
        local rig=a.rig
        local function pivot(j,angle,orient)
            local offset=orient or R(angle,0,0)
            local at=base*F(j.at.Position*compactScale)*offset
            j.group:PivotTo(at)
            return at
        end
        pivot(rig.torso,lean)
        pivot(rig.head,lean*.52)
        pivot(rig.arms[1],reach-stride*.12,bow and a.lightPose)
        local hand=pivot(rig.arms[-1],trident+stride*.12,bow and a.darkPose)
        if bow then
            a.lattice:PivotTo(base*F(a.iris*compactScale)*R(math.pi*.5,0,0))
            local butt=2.429-(2.579-4.09*.5)
            a.staff:PivotTo(base*F((a.nock-V(0,0,butt))*compactScale)*R(-math.pi*.5,0,0))
        else
            a.staff:PivotTo(hand*F((darkGrip-rig.arms[-1].at.Position)*compactScale))
        end
        pivot(rig[1],stride*.54)
        pivot(rig[-1],-stride*.54)
    end
    function EclipseCast.new(parent,side,priority,smashEdition)
        -- Delay imports and mesh requests until a Vesp slot is actually selected.
        local api=require(game:GetService("ReplicatedStorage"):WaitForChild("Eclipse"):WaitForChild("DuelActor"))
        local preview=require(common:WaitForChild("VesperPreview"))
        api.warm(smashEdition==true)
        local model=Instance.new("Model")
        model.Name="Vesper • Ring "..side
        local a=setmetatable({api=api,model=model,parent=parent,code="Vesp",eclipse=true,
            side=side,pos=V(),face=if side==1 then 1 else -1,travel=V(),motor={},jumps=0,
            poseClock=1,world={offset=Vector3.zero,scale=renderScale,priority=priority==true,actorOnly=true,smashNativeTotality=true,smashEdition=smashEdition==true,smashNativeKit=true}},EclipseCast)
        a.world.floor=function(pos) return floorOf(a,pos) or pos.Y-12 end
        a.world.outside=function(pos) return floorOf(a,pos)==nil end
        a.rig=preview.build(model)
        a.head=assert(model:FindFirstChild("Face",true),"VesperPreview face")
        a.head.Name="Vesp_Head"
        a.tip=model:FindFirstChild("StaffTip",true)
        a.simple=true
        a.shell,a.fork={},{}
        local shaft={Ruinspike=true,["Forged spine"]=true,Ferrule=true,["Tine branch"]=true,
            Tine=true,["Central tine"]=true,Prong=true,["Hot edge"]=true,["Garnet rim"]=true,Garnet=true}
        for _,item in a.rig.arms[-1].group:GetChildren() do
            if shaft[item.Name] and item:IsA("BasePart") then table.insert(a.fork,item) end
        end
        for _,p in model:GetDescendants() do
            if p:IsA("BasePart") then table.insert(a.shell,p) end
        end
        model.WorldPivot=F()
        -- The neutral portrait must never clone a cloaked or posed live rig.
        a.portraitRig=model:Clone()
        a.portraitRig:ScaleTo(compactScale)
        a.iris,a.lightPose=handTarget(a.rig.arms[1],lightGrip,-1)
        a.nock,a.darkPose=handTarget(a.rig.arms[-1],darkGrip,1)
        a.staff,a.lattice=Instance.new("Model"),Instance.new("Model")
        a.staff.Name,a.lattice.Name="Ruinspike","Starbow"
        a.staff.Parent,a.lattice.Parent=model,model
        for _,part in a.fork do part.Parent=a.staff end
        a.bow=compactBow(a)
        a.staff.WorldPivot=F(darkGrip)
        a.lattice.WorldPivot=F(lightGrip)
        model:ScaleTo(compactScale)
        return a
    end
    EclipseCast.portrait=RingCast.portrait
    function EclipseCast:reset()
        self.api.detach(self)
        self.model.Parent=nil
        self.events,self.posed,self.view,self.groundId=nil,nil,nil,nil
        self.key,self.serial,self.release,self.lastAction=nil,nil,nil,nil
        self.totalityPhase,self.nativeTotalityVisible,self.nativeTotalitySerial=nil,nil,nil
        self.nativeKitCue,self.nativeKitVisible,self.nativeKitSerial,self.nativeKitKey=nil,nil,nil,nil
        self.jumps,self.lastFrame,self.alpha=0,nil,nil
    end
    function EclipseCast:setSmashEdition(enabled)
        enabled=enabled==true
        if self.world.smashEdition==enabled then return end
        self:reset()
        self.world.smashEdition=enabled
        self.api.warm(enabled)
    end
    function EclipseCast:destroy()
        if self.disposed then return end
        self.disposed=true
        self:reset()
        if self.viewport and self.viewport.CurrentCamera==self.camera then self.viewport.CurrentCamera=nil end
        if self.camera then self.camera:Destroy() end
        self.portraitRig:Destroy()
        self.model:Destroy()
    end
    function EclipseCast:cast(e,p,tick)
        if self.disposed or not p or p.concealed or p.action=="out" then return end
        local jump=jumpIndex[e.kind]
        if jump then
            self.jumps=jump
            self.api.event(self,{kind="jump",jump=jump})
            return
        end
        -- Weapon terminals are already authoritative: do not predict a hit
        -- from charge or from the projectile's visible endpoint.
        if e.kind=="stop" and (e.key=="basic" or e.key=="secondary") then
            if e.result=="hit" or e.result=="ground" then
                local key=if e.key=="basic" then (if e.style=="power" and (e.charge or 0)>=.999 then "Hold L" else "L") else "R tap"
                self.nativeKitCue={key=key,id=e.parentId or e.id,phase="impact",time=os.clock(),
                    center=V(e.x,e.y,0),face=p.face or self.face}
            end
            return
        end
        local clip=clips[e.key]
        if e.kind~="vesper" or not clip then return end
        local id=e.parentId or e.tick
        if e.key~="Hold R" and (e.phase=="fire" or e.phase=="impact") then
            local field=e.key=="Q" or e.key=="E" or e.key=="R" or e.key=="T"
            if field then
                local q=self.nativeKitCue
                local late=math.clamp(((tick or 0)-(e.tick or tick or 0))/60,0,.125)
                if not q or q.id~=id or q.key~=e.key or (q.phase=="fire" and e.phase=="impact") then
                    self.nativeKitCue={key=e.key,id=id,phase=e.phase,time=os.clock()-late,
                        center=V(e.targetX or e.x,e.targetY or e.y,0),face=e.face or p.face or self.face}
                end
            end
        end
        if e.key=="Hold R" and (e.phase=="fire" or e.phase=="pull" or e.phase=="blast") then
            local prior=self.totalityPhase
            -- Ignore a repeated or older phase for the same receipt.
            local order={fire=1,pull=2,blast=3}
            if not prior or prior.id~=id or order[e.phase]>order[prior.name] then
                local late=math.clamp(((tick or 0)-(e.tick or tick or 0))/60,0,.125)
                self.totalityPhase={id=id,name=e.phase,time=os.clock()-late,
                    origin=V(e.originX or p.x,e.originY or p.y,0),
                    target=V(e.targetX or e.x or p.x,e.targetY or e.y or p.y,0),
                    center=V(e.x or p.x,e.y or p.y,0),gravity=p.gravity or 1}
            end
        end
        if e.phase=="fire" then
            if id and id==self.serial and self.key==e.key then return end
            local origin=V(e.originX or p.x,e.originY or p.y,0)
            local aim=V(e.targetX or e.x or p.x,e.targetY or e.y or p.y,0)
            local face=facing(origin.X,aim.X,e.face or p.face or self.face)
            local late=math.clamp(((tick or 0)-(e.tick or tick or 0))/60,0,.125)
            self.key,self.serial,self.release=e.key,id,os.clock()-late
            self.api.event(self,{kind="vesper",key=e.key,phase="cast",serial=id,
                pos=origin,aim=aim,dir=V(face,0,0),elapsed=late,startFrame=clip[2]})
        elseif e.phase=="impact" and id==self.serial then
            self.api.event(self,{kind="vesper",key=e.key,phase="impact",serial=id,
                index=e.index or 1,pos=position(p),target=V(e.x or p.x,e.y or p.y,0)})
        end
    end
    -- Vesper has an independent articulated scene, including a standby rig.
    -- Retarget only the free arm. Keep Ruinspike on its original hand.
    local function aimLink(mat,offset,target,weight)
        local before=mat:VectorToWorldSpace(offset)
        local after=target-mat.Position
        if before.Magnitude<.001 or after.Magnitude<.001 then return mat end
        local axis=before:Cross(after)
        if axis.Magnitude<.00001 then
            if before:Dot(after)>=0 then return mat end
            axis=before:Cross(if math.abs(before.Unit.Z)<.9 then Vector3.zAxis else Vector3.yAxis)
        end
        local angle=math.acos(math.clamp(before.Unit:Dot(after.Unit),-1,1))
        return F(mat.Position)*CFrame.fromAxisAngle(axis.Unit,angle*weight)*mat.Rotation
    end
    local function eclipseJoint(beat,it,named,shoulderNow)
        local mat=it.mat
        if it.name=="◆ Root" then
            local delta=beat.delta
            if shoulderNow and beat.grip and beat.grip>0 then
                -- A mirrored wing animation can place the shoulder beyond
                -- full extension. Move the whole rig only by the shortfall.
                local fore,hand=named["◆ Forearm.L"],named["◆ Hand.L"]
                if fore and hand then
                    local shoulder=delta*shoulderNow
                    local span=(fore.v*it.worldScale).Magnitude+(hand.v*it.worldScale).Magnitude
                    local reach=V(beat.lipX-shoulder.X,beat.lipY-shoulder.Y,0)
                    if reach.Magnitude>.001 and reach.Magnitude>span-.03 then
                        delta+=reach.Unit*(math.min(1.3,reach.Magnitude-span+.03)*beat.grip)
                    end
                end
            end
            return delta*mat
        end
        if it.name=="◆ UpperArm.L" then
            if not beat.grip then return F(mat.Position)*R(0,0,beat.arm)*mat.Rotation end
            local lower,hand=named["◆ Forearm.L"],named["◆ Hand.L"]
            if not lower or not hand then return mat end
            local a,b=(lower.v*it.worldScale).Magnitude,(hand.v*it.worldScale).Magnitude
            local shoulder=mat.Position
            local target=V(beat.lipX,beat.lipY,shoulder.Z)
            local reach=target-shoulder
            if reach.Magnitude<.001 then return mat end
            local span=math.clamp(reach.Magnitude,math.abs(a-b)+.001,a+b-.001)
            local along=(span*span+a*a-b*b)/(2*span)
            local hinge=V(-reach.Unit.Y,reach.Unit.X,0)*beat.face
            local elbow=shoulder+reach.Unit*along+hinge*math.sqrt(math.max(0,a*a-along*along))
            beat.palm=target
            return aimLink(mat,lower.v,elbow,beat.grip)
        end
        if it.name=="◆ Forearm.L" and beat.palm then
            return aimLink(mat,named["◆ Hand.L"].v,beat.palm,beat.grip)
        end
        return mat
    end
    local function miniatureEdge(a,beat)
        a.model:PivotTo(beat.delta*a.model:GetPivot())
        local left=a.rig.arms[1]
        local at=left.group:GetPivot()
        if beat.grip then
            local turn,fix=palmTurn(at.Position,at*((lightGrip-left.at.Position)*compactScale),beat)
            left.group:PivotTo(turn*at)
            a.model:PivotTo(a.model:GetPivot()+fix)
        else
            left.group:PivotTo(F(at.Position)*R(0,0,beat.arm)*at.Rotation)
        end
    end
    function EclipseCast:draw(p,dt,clock,view)
        if self.disposed then return end
        local action=p.action or "idle"
        if action=="out" or p.concealed or (p.respawn or 0)>0 then
            if self.model.Parent or self.events then self:reset() end
            return
        end
        local now=clock or os.clock()
        dt=math.clamp(dt or STEP,0,.1)
        self.poseClock+=dt
        self.view,self.groundId=view,p.ground
        self.pos,self.travel=position(p),V(p.vx or 0,0,0)
        self.smashGravity=p.gravity or 1
        self.face=if (p.face or self.face)<0 then -1 else 1
        self.selfFade=if p.hidden then .48 else 0
        local motor=self.motor
        local ground=p.ground
        if ground==nil then ground=p.grounded end
        if ground==nil then ground=math.abs(p.vy or 0)<.01 end
        motor.ground=ground~=false and ground~=0 and action~="jump" and action~="fall" and action~="ledge"
        if motor.ground then self.jumps=0 end
        motor.vy,motor.jump=p.vy or 0,if motor.ground then 0 else math.max(1,self.jumps)
        motor.dashSteps=if action=="dodge" or p.dashPhase=="rush" then 3 else 0
        motor.dash=V(p.rushDir or self.face,0,0)
        local h={hp=1,motor=motor,jump=motor.jump}
        if action=="hit" and self.lastAction~="hit" then
            if self.key then
                self.api.event(self,{kind="vesper",phase="cancel",serial=self.serial,key=self.key,pos=self.pos})
                self.key,self.release=nil,nil
            end
            self.api.event(self,{kind="hit"})
        end
        if (action=="attackCharge" or action=="heavyCharge") and (p.charge or 0)>0 then
            h.holdKind=if action=="heavyCharge" then "burst" else "power"
            h.charging=math.clamp(p.charge,0,1)
        elseif action=="attack" or action=="heavy" or action=="skill" then
            local key=weapon[p.moveStyle] or p.moveKey
            local frames=clips[key]
            local frame,wind=p.frame or 1,p.wind or 0
            if frames and wind>1 and frame<wind and (not p.castId or p.castId~=self.serial) then
                if frame~=self.lastFrame or action~=self.lastAction then self.sampleStart=now end
                local sub=if (p.hitstop or 0)>0 then 0 else math.clamp((now-(self.sampleStart or now))*60,0,1.99)
                h.progress=math.clamp((frame-1+sub)/(wind-1),0,.999)
                h.windupFrame=frames[1]+(frames[2]-frames[1])*h.progress
                h.windupKey=key
                h.windupAim=V(p.targetX or self.pos.X+self.face*15,p.targetY or self.pos.Y,0)
                h.windupDir=V(facing(self.pos.X,p.targetX,self.face),0,0)
            end
        end
        self.lastFrame,self.lastAction=p.frame,action
        if self.model.Parent~=self.parent then self.model.Parent=self.parent end
        local angle=if h.charging then 90 else 110
        local base=F(self.pos)*R(0,-self.face*math.rad(angle),0)
        local quiet=Gui.ReducedMotionEnabled
        local beat=edgeBeat(p,quiet)
        if beat then
            beat.delta=edgeDelta(self.pos,beat,if beat.grip then 3.15 else 0)
            if beat.grip then
                beat.delta+=V(.65*beat.face,.22,0)*beat.grip
            end
            beat.apply=eclipseJoint
            h.smashEdge=beat
        end
        self.api.step(self,h,base,self.parent,dt,now,nil,quiet)
        if not self.posed then
            compact(self,h,base,now)
            if beat then miniatureEdge(self,beat) end
        end
    end
end

-- Decode neither geometry nor editable images in advance. Warm just the
-- compressed source bank for the current/next requested heroes, once.
local warmedBanks={}
function RingCast.warmData(codes,cancelled)
    for _,code in codes do
        if cancelled and cancelled() then return end
        local info=byCode[code]
        local bank=info and info.bank
        if bank and not warmedBanks[bank] then
            local source=scripts:FindFirstChild(bank)
            if source then
                local ok=pcall(require,source)
                if ok then warmedBanks[bank]=true end
            end
            task.wait()
        end
    end
end
function RingCast.new(parent,code,side,priority,smashEdition)
    if code=="Vesp" then return EclipseCast.new(parent,side,priority,smashEdition) end
    return create(parent,code,side,false) or simple(parent,code,side)
end

return RingCast
