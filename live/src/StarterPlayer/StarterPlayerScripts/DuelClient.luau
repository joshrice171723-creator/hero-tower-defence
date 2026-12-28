local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local P=game.Players.LocalPlayer
local G=P:WaitForChild("PlayerGui")
local S=game.ReplicatedStorage.Shared
local Map=require(S:WaitForChild("DuelMap"))
local Event=S:WaitForChild("DuelEvent")
local Pieces=require(script.Parent.Pieces)
local Draft=require(script.Parent.DuelDraft)
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local px,rgb=UDim2.fromOffset,Color3.fromRGB
local gold,ice,navy=rgb(255,206,102),rgb(155,228,255),rgb(15,26,46)
local colors={health=rgb(96,255,136),mana=rgb(58,183,255),focus=rgb(230,120,255)}
local roundToken
local function send(action,...)
    if roundToken and action~="leave" then action={round=roundToken,kind=action} end
    Event:FireServer(action,...)
end
local gui=Instance.new("ScreenGui")
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
gui.Name="HeroDuel" gui.DisplayOrder=16 gui.ResetOnSpawn=false gui.Parent=G
local function text(parent,title,x,y,w,h,color,click)
    local o=Instance.new(click and "TextButton" or "TextLabel")
    o.Text=title o.Font=Enum.Font.GothamBold o.TextSize=14 o.TextWrapped=true
    o.BackgroundColor3=navy o.BackgroundTransparency=.13 o.TextColor3=color
    o.BorderSizePixel=0 o.Position=px(x,y) o.Size=px(w,h)
    Instance.new("UICorner",o).CornerRadius=UDim.new(0,7)
    local line=Instance.new("UIStroke",o) line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    line.Color=color line.Transparency=.58
    if click then o.Activated:Connect(click) end
    o.Parent=parent
    return o
end
local join=text(gui,"HERO DUEL",12,0,130,40,gold,function() send("join") end)
join.Position=UDim2.new(0,12,.5,-20) join.Visible=false
local leave=text(gui,"Leave",0,0,88,34,ice,function() send("leave") end)
leave.Position=UDim2.new(1,-98,0,7) leave.ZIndex=90 leave.Visible=false
local state,phase,screen,scene,draft,mouse,icon,fov,reticle
local yaw,pitch,lastMove,fire,attack=0,-.1,0,false,0
local actors,drops,buttons={},{},{}
local firstPerson=false
local reduced=false
local Cadence=require(script.Parent.DuelCadence)
local Quill=require(script.Parent.DuelQuill)
local aim=V(1,0,0)
local function gem(parent,size,c,frame,shape)
    local p=Instance.new("Part") p.Anchored=true p.CastShadow=false
    p.CanTouch=false p.CanQuery=false p.CanCollide=false p.Material=Enum.Material.Neon
    p.Color=c p.Size=size p.CFrame=frame p.Shape=shape or Enum.PartType.Ball p.Parent=parent
    return p
end
-- Local, opt-in Studio counters. Each arena owns its own reusable decoration pool.
local diag=RS:IsStudio() and script:GetAttribute("DuelDiagnostics")==true
local stats={builds=0,retries=0,promoted=0,moves=0,peak=0,skipped=0,frames=0,max=0}
local pool={free={},total=0}
local function recycle()
    for _,p in pool.free do p:Destroy() end
    pool={free={},total=0}
end
local function fleck(size,c,frame,life)
    local owner=pool
    local p=table.remove(owner.free)
    if p then
        p.Size=size p.Color=c p.CFrame=frame p.Transparency=0 p.Parent=scene
    else
        if owner.total>=(UIS.TouchEnabled and 48 or 96) then
            stats.skipped+=1
            return
        end
        p=gem(scene,size,c,frame,Enum.PartType.Block)
        owner.total+=1
        stats.peak=math.max(stats.peak,owner.total)
    end
    task.delay(life,function()
        if pool~=owner or not p.Parent then p:Destroy() return end
        p.Parent=nil
        table.insert(owner.free,p)
    end)
    return p
end
local function shift(at,col)
    local tween=game:GetService("TweenService")
    for i=1,12 do
        local a=i*math.pi/6
        local f=F(at)*R(0,a,0)
        local p=gem(scene,V(.36,2,.36),col,f*F(0,.25,3))
        tween:Create(p,TweenInfo.new(.48,Enum.EasingStyle.Quad),{CFrame=f*R(0,1.5,0)*F(0,6,.7),Transparency=1,Size=V(.06,3,.06)}):Play()
        game.Debris:AddItem(p,.51)
    end
end
local Pilot=require(script.Parent.Pilot)
local FieldArt=require(script.Parent.FieldArt)
local Motion=require(script.Parent.UnitMotion)
local stands={}
local heldAt,zoomBlend,chargeCode=nil,0,nil
local function loadRoster(s)
    local units={}
    for side,t in s.teams do
        for index,h in t.heroes do
            if s.phase=="fight" and index~=t.active then continue end
            local at=Map.offset+(h.pos or V())
            table.insert(units,{uid=side*10+index,t=side,hero=true,code=h.code,mine=index==t.active,
                x=at.X*16,y=-at.Z*16})
        end
    end
    for i,h in s.fighters or {} do
        if i==s.slot or i==s.target or h.out then continue end
        local at=Map.offset+h.pos
        table.insert(units,{uid=100+i,t=h.side,hero=true,code=h.code,x=at.X*16,y=-at.Z*16})
    end
    Pilot.observe({phase="fight",units=units,training=true,self={t=s.side}},Map.offset,stands,{},{})
    Pieces.duelPreviews()
end
-- A non-combatant crest anchors camera and labels while approved geometry streams.
local function arriving(h)
    local model=Instance.new("Model")
    model.Name="Duel arrival"
    local root=Instance.new("Part")
    root.Anchored=true root.Transparency=1 root.CanQuery=false root.CanTouch=false root.CanCollide=false
    root.Size=V(.1,.1,.1) root.Parent=model model.PrimaryPart=root
    local badge=Instance.new("BillboardGui",root)
    badge.Size=px(116,46) badge.StudsOffset=V(0,2.9,0)
    local name=text(badge,"◆  "..h.name,0,6,116,34,h.side==1 and gold or ice)
    name.Font=Enum.Font.Garamond name.TextSize=17
    model:PivotTo(F(Map.offset+h.pos))
    model.Parent=scene
    return {model=model,code=h.code,side=h.side,pos=h.pos,base=0,yaw=h.side==1 and -math.pi/2 or math.pi/2,
        birth=os.clock(),detail=false,arrival=true,retry=os.clock()+.08}
end

local function spawnHero(slot,h)
    local side=h.side
    local old=actors[slot]
    local upgrade=old and old.code==h.code and old.side==side
    stats.builds+=1
    local m,view,rig,size,center,detail=Pieces.preview(screen,h.code,side,false,true,true)
    if upgrade and not m then
        stats.retries+=1
        old.backoff=math.min(2,(old.backoff or .25)*2)
        old.retry=os.clock()+old.backoff
        return
    end
    if not m then
        actors[slot]=arriving(h)
        if old then old.model:Destroy() end
        shift(Map.offset+h.pos,side==1 and gold or ice)
        return
    end
    -- Stage scale, joints and pose off-world before committing the replacement.
    -- Scale the clone and its saved pose pivots together. Keep attack contacts at chest height.
    local factor=math.clamp(5.85/math.max(size.Y,1),.43,1.08)
    m:ScaleTo(m:GetScale()*factor)
    local visited={}
    local function scaleJoint(j)
        if type(j)~="table" or not j.at or not j.group or visited[j] then return end
        visited[j]=true
        j.at=F(j.at.Position*factor)*j.at.Rotation
    end
    for _,j in rig or {} do scaleJoint(j) end
    for _,j in rig and rig.arms or {} do scaleJoint(j) end
    size*=factor center*=factor

    local at=F(Map.offset+h.pos)
    local motion=Motion.stand({code=h.code,t=side,modelX=side*16,modelY=0},rig,at)
    if motion then motion.m=m motion.stand=false motion.strike=h.strike end
    local a={model=m,code=h.code,pos=h.pos,rig=rig,base=size.Y*.5-center.Y,detail=detail,motion=motion,
        birth=os.clock(),yaw=side==1 and -math.pi/2 or math.pi/2}
    a.side=side
    if motion then Cadence.bind(a,side,UIS.TouchEnabled) end
    if upgrade then
        stats.promoted+=1
        a.birth,a.pos,a.yaw=old.birth,old.pos,old.yaw
        a.sample,a.since,a.start,a.alpha=old.sample,old.since,old.start,old.alpha
        a.primed,a.release=old.primed,old.release
        if old.arrival then a.birth=os.clock()-1 end
    end
    m:PivotTo(if upgrade then old.model:GetPivot() else at)
    m.Parent=scene
    view:Destroy()
    actors[slot]=a
    if old then old.model:Destroy() end
    if not upgrade then shift(Map.offset+h.pos,side==1 and gold or ice) end
end
local function syncActors(fighters,now)
    local candidate
    for i,h in fighters do
        local a=actors[i]
        if h.out then
            if a then a.model:Destroy() actors[i]=nil end
        elseif not a or a.code~=h.code or a.side~=h.side then
            spawnHero(i,h)
        elseif not a.detail and now>=(a.retry or 0)
            and Pilot.fieldReady({code=h.code,t=h.side,hero=true})
            and (not candidate or i==state.slot or candidate~=state.slot and i==state.target) then
            candidate=i
        end
    end
    if candidate then spawnHero(candidate,fighters[candidate]) end
end
local function renderHero(side,h,dt,now)
    local a=actors[side]
    if not a then return end
    if a.sample~=h then
        a.start=a.pos a.sample=h a.since=now a.alpha=0
        local span=(h.pos-a.pos).Magnitude
        if span>.03 and span<13 then a.travelUntil=now+.13 end
        if (h.pos-a.pos).Magnitude>13 then a.start=h.pos end
    end
    -- Monotone interpolation even after a long render frame.
    a.alpha=math.max(a.alpha or 0,math.min(1,(now-a.since+dt)/.1))
    a.pos=a.start:Lerp(h.pos,a.alpha)
    local dir=h.facing
    if side==state.slot and not h.wind and not h.guarding and (h.recovery or 0)<=0 and now>(a.travelUntil or 0) then
        dir=R(0,yaw,0).LookVector
    end
    if dir and dir.Magnitude>.01 then
        local turn=math.atan2(-dir.X,-dir.Z)-a.yaw
        a.yaw+=math.atan2(math.sin(turn),math.cos(turn))*(1-math.exp(-24*dt))
    end
    local intro=(reduced or game:GetService("GuiService").ReducedMotionEnabled) and 0 or math.max(0,1-(now-a.birth)/.36)
    local base=F(Map.offset+a.pos+V(0,a.base+intro*1.2,0))*R(0,a.yaw,0)
    local r=a.motion
    if not r then a.model:PivotTo(base) return end
    local whiff=h.missed and h.recovery>0
    local releaseMiss=whiff and not a.whiff and a.primed
    a.whiff=whiff
    if r.strike~=h.strike or releaseMiss then
        r.strike=h.strike
        a.release=now
        Motion.duelStrike(r,now)
        -- The visible anticipation already played. Start the release at contact.
        if a.primed and r.motionContactAt and r.pulse then
            r.pulse-=math.clamp(r.motionContactAt-now,0,.16)
            r.motionContactAt=now
        end
    end
    a.primed=h.wind~=nil and not reduced and not game:GetService("GuiService").ReducedMotionEnabled
    r.from=r.now r.to=base r.runTarget=1 r.motionActive=true
    local body=Motion.advance(r,now) or base
    if h.wind and not reduced and not game:GetService("GuiService").ReducedMotionEnabled then
        r.engage=1 r.wind=math.clamp(1-h.wind*1.6,.25,1) r.drive=0 r.follow=0
    elseif h.charging then r.engage=1 r.wind=.3+.7*h.charging r.drive=0 r.follow=0 end
    local muted=reduced or game:GetService("GuiService").ReducedMotionEnabled
        or side==state.slot and (firstPerson or (a.selfFade or 0)>0)
    local x,y,z=Cadence.frame(a,h,now,muted)
    if a.recoil and not muted then
        local age=(now-a.recoil)/.21
        if age<1 then body=body*R(a.force*math.sin(age*math.pi),0,0) else a.recoil=nil end
    end
    a.model:PivotTo(body)
    Motion.pose(r,body)
    if a.code=="HC08" and a.rig and a.rig.arms then
        Quill.pose(a,h,now,body,side==state.slot and (firstPerson or (a.selfFade or 0)>0),muted)
    else
        Cadence.finish(a,x,y,z,body)
    end
    a.posed=true
end
local function updateDrops()
    local live={}
    for _,d in state.drops or {} do
        live[d.id]=true
        if drops[d.id] then continue end
        local f=F(Map.offset+d.pos)
        local group=Instance.new("Model") group.Parent=scene
        local col=colors[d.kind]
        local flask=gem(group,V(1.55,1.75,1.55),col,f*F(0,1.7,0))
        gem(group,V(.55,.72,.55),gold,f*F(0,2.56,0),Enum.PartType.Block)
        local light=Instance.new("PointLight",flask) light.Color=col light.Range=8 light.Brightness=1.7
        local tag=Instance.new("BillboardGui",flask) tag.Size=px(90,21) tag.StudsOffset=V(0,2.1,0) tag.MaxDistance=52
        text(tag,string.upper(d.kind),0,0,90,21,col)
        drops[d.id]=group
    end
    for i,o in drops do if not live[i] then o:Destroy() drops[i]=nil end end
end
local DuelArt=require(script.Parent.BattleArt)
local lootModels={}
local ramparts={}
local function syncCover(broken)
    for index,model in ramparts do
        if not broken or not broken[index] then continue end
        local cf,size=model:GetBoundingBox()
        local tween=game:GetService("TweenService")
        for i=1,12 do
            local dir=V(math.cos(i*2.4),0,math.sin(i*2.4))
            local at=cf.Position+dir*size*.35+V(0,(i%4-1.5)*size.Y*.2,0)
            local shard=gem(scene,V(1.9,1.4,1.6),if i%3==0 then ice else rgb(117,122,154),F(at),Enum.PartType.Block)
            shard.Material=Enum.Material.Slate
            local finish=V(at.X,Map.offset.Y+.45,at.Z)+dir*4
            tween:Create(shard,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
                {CFrame=F(finish)*R(i,2*i,1),Transparency=1}):Play()
            game.Debris:AddItem(shard,.52)
        end
        model:Destroy()
        ramparts[index]=nil
        -- Rebuild pickups at their new server heights before drawing this frame.
        for _,group in drops do group:Destroy() end
        for _,group in lootModels do group:Destroy() end
        drops,lootModels={},{}
    end
end
local function allowWake(now)
    local expiry=buttons.wakeExpiry
    if not expiry then expiry={} buttons.wakeExpiry=expiry end
    for i=1,(UIS.TouchEnabled and 2 or 4) do
        if now>=(expiry[i] or 0) then expiry[i]=now+.36 return true end
    end
    stats.skipped+=1
    return false
end
local function bladeArc(start,finish,color)
    local d=finish-start
    local dir=V(d.X,0,d.Z)
    if dir.Magnitude<.05 or not allowWake(os.clock()) then return end
    local pivot=CFrame.lookAt(start,start+dir)*R(0,0,.34)
    local radius=math.clamp(dir.Magnitude,2.6,6)
    local tween=game:GetService("TweenService")
    -- A curved, tapered edge with a wider translucent wake.
    for layer=1,2 do
        local function point(i)
            return (pivot*R(0,1.08-i*.18,0)*F(0,0,-radius+(layer-1)*.26)).Position
        end
        for i=1,12 do
            local a,b=point(i-1),point(i)
            local width=.04+math.sin((i-.5)*math.pi/12)*.15
            local p=gem(scene,V(width*layer,width*layer,(a-b).Magnitude+.045),
                layer==1 and color:Lerp(Color3.new(1,1,1),.64) or color,
                CFrame.lookAt((a+b)/2,b),Enum.PartType.Block)
            p.Name="BladeSweep"
            p.Transparency=1
            local delay=i*.007
            tween:Create(p,TweenInfo.new(.025,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,delay),
                {Transparency=layer==1 and .08 or .48}):Play()
            task.delay(delay+.03,function()
                if p.Parent then tween:Create(p,TweenInfo.new(.19),{Transparency=1,Size=V(.02,.02,p.Size.Z)}):Play() end
            end)
            game.Debris:AddItem(p,.34)
        end
    end
end
-- Riftplume. Confirmed damage only, maximum four concurrent ground accents.
local plumes=0
local function contactDust(target,source)
    if plumes>=4 or reduced or game:GetService("GuiService").ReducedMotionEnabled then return end
    local ground=Map.ground(target,state.broken)
    if math.abs(target.Y-ground.Y)>1.7 then return end
    local fighter=state.fighters[source]
    local attacker=actors[source]
    local delta=target-(attacker and attacker.pos or fighter and fighter.pos or target)
    local dir=V(delta.X,0,delta.Z)
    if dir.Magnitude<.05 then dir=V(0,0,-1) end
    local origin=Map.offset+ground+V(0,.09,0)
    local frame=CFrame.lookAt(origin,origin+dir)
    local dark=fighter and fighter.side==2
    -- Revel KO blade and jewel palette
    local hot=dark and rgb(255,240,252) or rgb(255,250,218)
    local edge=dark and rgb(255,104,154) or rgb(255,198,87)
    local jewel=dark and rgb(207,161,255) or rgb(88,255,241)
    local tween=game:GetService("TweenService")
    plumes+=1
    task.delay(.64,function() plumes-=1 end)
    local function shard(size,color,at,finish,final,life,alpha,shape)
        local p=gem(scene,size,color,at,shape or Enum.PartType.Wedge)
        p.Name="Riftplume"
        p.Transparency=alpha
        tween:Create(p,TweenInfo.new(life,Enum.EasingStyle.Linear),{
            CFrame=finish,Size=final,Transparency=1}):Play()
        game.Debris:AddItem(p,life+.02)
    end
    shard(V(1.6,.46,2.3),hot,frame,frame*F(0,.12,-.65),V(.2,.06,1),.14,.15,Enum.PartType.Ball)
    -- Flat tapered cuts. Rotate the wedge onto its side.
    local function cut(root,angle,length,width,color,life)
        local at=root*R(0,angle,0)*F(0,0,-length/2)*R(0,0,math.pi/2)
        shard(V(.045,width,length),color,at,at,V(.025,.025,length*.84),life,.15)
    end
    if fighter and fighter.melee then
        shard(V(.26,2.9,.31),hot,frame*F(0,1.38,.24)*R(-.23,0,0),frame*F(0,.11,-.42),V(.42,.12,.58),.115,.13,Enum.PartType.Ball)
        local seam=frame*F(0,.012,-1.18)
        shard(V(1.22,.058,5.1),rgb(26,22,36),seam,seam,V(.64,.03,4.45),.61,.08,Enum.PartType.Ball)
        for _,sign in {-1,1} do
            local path=frame*R(0,sign*.53,0)
            shard(V(.85,.52,1.5),rgb(143,126,113),path*F(0,.22,-.55),
                path*F(0,.54,-2.85),V(1.55,.78,2.2),.36,.42,Enum.PartType.Ball)
        end
        cut(frame*F(0,.066,.88),0,4.85,.72,edge,.54)
    else
        cut(frame*F(0,0,.75),0,4.5,.42,edge,.61)
    end
    for sign=-1,1,2 do
        local branch=frame*F(0,.01,-.48)*R(0,sign*.93,0)
        cut(branch,0,2.16,.27,jewel,.49)
        cut(branch*F(0,.01,-1.64),-sign*1.32,1.32,.15,edge,.38)
    end
    for i,angle in {-.69,.09,.88} do
        local axis=frame*R(0,angle,0)
        local pitch=i==2 and .72 or .36
        local tilt=R(pitch,0,angle)
        shard(V(.17,.44,1.72),i==2 and hot or i==1 and edge or jewel,
            axis*F(0,.64,-.86)*tilt,axis*F(0,i==2 and 2.5 or 1.15,-3.4)*tilt,
            V(.03,.06,.52),.17+i*.032,.04)
    end
end
-- Brief lens-edge response. Never rotate the camera or move the crosshair.
local function lensCue(c)
    if reduced or game:GetService("GuiService").ReducedMotionEnabled then return end
    for i=0,1 do
        local edge=Instance.new("Frame")
        edge.BorderSizePixel=0 edge.BackgroundColor3=c edge.BackgroundTransparency=.78
        edge.Size=UDim2.fromScale(.05,1) edge.Position=UDim2.fromScale(.95*i,0)
        local gradient=Instance.new("UIGradient",edge)
        gradient.Rotation=i*180 gradient.Transparency=NumberSequence.new(0,1)
        edge.Parent=screen
        game:GetService("TweenService"):Create(edge,TweenInfo.new(.18),{BackgroundTransparency=1}):Play()
        game.Debris:AddItem(edge,.2)
    end
end
-- A presentation-only launch socket for hidden local rigs.
local function launchSide(a,e)
    if not firstPerson or not a or not a.form or e.source~=state.slot
        or e.sourceCode~=a.code or e.side~=a.side or not a.posed then return end
    if a.form[1]=="staff" then return 1 end
    if a.form[4]=="bow" and (e.kind=="bolt" or e.slot) then return -1 end
end
local function sightPoint(camera,side)
    local size=camera.ViewportSize
    local height=2*math.tan(math.rad(camera.FieldOfView)*.5)
    return camera.CFrame:PointToWorldSpace(V(side*.184*height*size.X/math.max(1,size.Y),-.134*height,-2))
end
local function sightDraw(actor,hero,now)
    local side=actor.form and (actor.form[1]=="staff" and 1 or actor.form[4]=="bow" and -1)
    local pulse=buttons.launch
    local age=pulse and now-pulse.time or 1
    local quiet=reduced or game:GetService("GuiService").ReducedMotionEnabled
    local visible=firstPerson and side and not hero.out and hero.code==actor.code
        and (hero.wind or hero.charging or age<.12 and pulse.code==actor.code)
    if not visible then
        if buttons.sight then buttons.sight.Visible=false end
        return
    end
    if not buttons.sight then
        local root=Instance.new("Frame",screen)
        root.BackgroundTransparency=1 root.Size=px(0,0)
        buttons.sight=root buttons.rays={}
        for i=1,6 do
            local o=Instance.new("Frame",root)
            o.AnchorPoint=Vector2.new(.5,.5) o.BorderSizePixel=0
            o.BackgroundColor3=i%2==0 and gold or ice
            buttons.rays[i]=o
        end
    end
    local root=buttons.sight
    root.Visible=true root.Position=UDim2.fromScale(.5+.184*side,.634)
    local radius=quiet and 14 or age<.12 and 16+age*90 or 11+9*math.clamp(1-(hero.wind or 0)/.4,0,1)
    for i,o in buttons.rays do
        local a=side==1 and i*math.pi/3 or (i-3.5)*.36
        o.Position=px(radius*math.cos(a),radius*math.sin(a))
        o.Rotation=math.deg(a)+90 o.Size=px(side==1 and 10 or 6,3)
    end
end
-- Accepted casts emit an origin seal. Only resolved contacts leave ground residue.
local castFamilies={
    AEer="vine",AUsl="vine",AUdd="vine",
    AEim="ember",ANfb="ember",ANrf="ember",AHfa="ember",AUin="ember",
    AHbz="frost",AHca="frost",AUfn="frost",AUfu="frost",
    AEmb="arc",AHtb="arc",AOcl="arc",ANfd="arc",AUdc="arc",
    AEst="halo",AEtq="halo",AHhb="halo",AHav="halo",AEme="halo",
    AHre="portal",AHwe="portal",ANdp="portal",AOmi="portal",AOsf="portal",AUan="portal",
    AHtc="fault",AOeq="fault",AOs2="fault",AOw2="fault",AOws="fault",
    AEsb="spiral",AOsh="spiral",AOwk="spiral",AOww="spiral",AUcs="spiral",
}
local combatSounds=require(script.Parent.DuelSFX).new(Cadence.forms,castFamilies,Map.offset)
local castColors={
    vine=rgb(149,232,84),ember=rgb(255,116,42),frost=rgb(98,218,255),arc=rgb(196,126,255),
    halo=rgb(255,224,133),portal=rgb(86,241,187),fault=rgb(233,155,73),spiral=rgb(144,163,255),
}
-- Key poses are in weapon space. Each entry is a solid shard with a local long axis.
local function sealPose(f,i,k)
    local sign=i%2==0 and 1 or -1
    local tier=math.ceil(i/2)
    local spread=({.24,.95,1,.72})[k]
    local length=({.38,1,1,.08})[k]
    local x,y,z,roll,pitch,w,h=0,0,0,0,0,.14,1
    if f=="halo" then
        -- Lift paired pinions up and out, then fold into a crown.
        x=sign*tier*.63*spread
        y=spread*(1.9-tier*.46)+k*.31
        roll=-sign*(.22*tier+.14*(4-k))
        h=2.25-tier*.39 w=.24
    elseif f=="portal" then
        -- Two posts split open. Four lintels shear in opposite directions.
        x=sign*(tier==1 and 1.12 or .56)*spread
        y=tier==1 and 0 or (tier==2 and 1.56 or -1.56)*spread
        roll=tier==1 and 0 or 1.57+sign*(tier==2 and .48 or -.48)
        h=tier==1 and 2.68 or 1.3
        z=(k-1)*-.45 w=.18
    elseif f=="arc" then
        x=sign*.22*spread y=(i-3.5)*.32*spread
        roll=sign*.95 h=.83 z=-k*.48
    elseif f=="ember" then
        x=sign*tier*.34*spread y=k*.46-tier*.28
        z=-k*.39 roll=-sign*.13*tier pitch=-.48
        h=2.85-tier*.67 w=.31
    elseif f=="frost" then
        local a=i*math.pi/3
        x=math.sin(a)*spread*1.45 y=math.cos(a)*spread*1.45
        roll=-a h=i%2==0 and 2.25 or 1.2 w=.22
    elseif f=="vine" then
        x=sign*(1.55-.36*tier)*spread y=(tier-2)*spread+.2*k
        roll=sign*(tier==1 and -.51 or .51) z=-tier*.45 h=1.24 w=.19
    elseif f=="spiral" then
        local a=i*1.04+k*.82
        x=math.cos(a)*spread*(.4+i*.25) y=math.sin(a)*spread*(.4+i*.25)
        z=-i*.42 roll=a-.25 pitch=.42 h=1.36
    else
        x=sign*tier*.57*spread z=-tier*1.18*spread
        y=.09 roll=sign*.64 pitch=1.57 h=1.96 w=.26
    end
    return x,y,z,roll,pitch,w*length,h*length
end
local function castSeal(e)
    local actor=actors[e.source]
    local family=castFamilies[e.code]
    if not actor or actor.code~=e.sourceCode or actor.side~=e.side or not family then return end
    local quiet=reduced or game:GetService("GuiService").ReducedMotionEnabled
    local tip=Cadence.origin(actors,e,Map.offset)
    local origin=tip or Map.offset+e.pos+V(0,3,0)
    local hand=launchSide(actor,e)
    if not quiet and not state.fighters[e.source].wind then actor.release=os.clock() actor.beat=1 end
    if hand then origin=sightPoint(workspace.CurrentCamera,hand) end
    local delta=e.target-e.pos
    local dir=delta.Magnitude>.1 and delta.Unit or state.fighters[e.source].facing
    if dir.Magnitude<.01 then dir=V(0,0,-1) end
    local axis=CFrame.lookAt(origin,origin+dir)
    if family=="fault" then
        local floor=Map.offset+e.pos+V(0,.16,0)
        local forward=V(dir.X,0,dir.Z)
        axis=CFrame.lookAt(floor,floor+(forward.Magnitude>.01 and forward.Unit or V(0,0,-1)))
    end
    local scale=hand and family~="fault" and .13 or 1
    local tween=game:GetService("TweenService")
    local owner=pool
    local born=os.clock()
    local function layer(i)
        local function pose(k)
            local x,y,z,r,p,w,h=sealPose(family,i,k)
            return {CFrame=axis*F(x*scale,y*scale,z*scale)*R(0,0,r)*R(p,0,0),
                Size=V(w,h,w)*scale,Transparency=({.55,.03,.22,1})[k]}
        end
        local start=pose(quiet and 2 or 1)
        local color=i==1 and (e.side==1 and gold or ice) or castColors[family]
        local bit=fleck(start.Size,color,start.CFrame,quiet and .28 or .87)
        if not bit then return end
        bit.Transparency=start.Transparency
        local function play(k)
            if pool~=owner or bit.Parent~=scene then return end
            local duration=quiet and .19 or ({0,.105+i*.009,.16,.31})[k]
            local target=quiet and {Transparency=1} or pose(k)
            local t=tween:Create(bit,TweenInfo.new(duration),target)
            if k<4 then
                t.Completed:Once(function()
                    if os.clock()-born<.54 then play(k+1) end
                end)
            end
            t:Play()
        end
        play(quiet and 4 or 2)
    end
    for i=1,(quiet and 2 or 6) do layer(i) end
end
local function effect(e)
    if e.kind=="report" then
        if e.source==state.slot and state.fighters[e.source].code==e.sourceCode then
            buttons.combo.Text=e.label buttons.combo.TextColor3=gold
            buttons.combo.Visible=true buttons.comboUntil=os.clock()+.68
        end
        return
    end
    if e.dir and (e.kind=="guard" or e.kind=="blocked") then
        local hit=e.kind=="blocked"
        if e.source==state.slot then heldAt=nil chargeCode=nil end
        local at=Map.offset+e.pos+V(0,2.7,0)
        local frame=CFrame.lookAt(at,at+e.dir)
        for i=-4,4 do
            local arc=frame*R(0,i*.23,0)*F(0,0,-3)
            local shard=fleck(V(.63,4-math.abs(i)*.45,.08),hit and gold or ice,arc,.62)
            if not shard then break end
            shard.Transparency=hit and .36 or .74
            game:GetService("TweenService"):Create(shard,TweenInfo.new(hit and .24 or .55),
                {Transparency=1,Size=V(.58,.2,.06)}):Play()

        end
        if hit and e.source~=state.slot then
            buttons.combo.Text="BLOCKED BY RIVAL" buttons.combo.TextColor3=ice
            buttons.combo.Visible=true buttons.comboUntil=os.clock()+.65
        end
        if hit and e.source==state.slot then
            lensCue(ice)
            buttons.combo.Text="BLOCKED  /  STRIKE BACK" buttons.combo.TextColor3=gold
            buttons.combo.Visible=true buttons.comboUntil=os.clock()+.6
        end
        return
    end
    if e.kind=="dash" then
        local start,finish=Map.offset+e.pos,Map.offset+e.target
        local col=e.side==1 and gold or ice
        if (finish-start).Magnitude>.05 and not reduced and not game:GetService("GuiService").ReducedMotionEnabled then
            for i=1,5 do
                local p=gem(scene,V(.08,.08,(finish-start).Magnitude),col,CFrame.lookAt((start+finish)/2,finish)*F((i-3)*.45,1+i*.44,0),Enum.PartType.Block)
                game:GetService("TweenService"):Create(p,TweenInfo.new(.17),{Transparency=1}):Play()
                game.Debris:AddItem(p,.19)
            end
        end
        return
    end
    if e.kind=="contact" then
        local victim=actors[e.victim]
        if victim and victim.code==e.victimCode then
            victim.recoil=os.clock()
            victim.force=(e.critical or e.counter) and .20 or .10
        end
        if e.victim==state.slot then
            buttons.combo.Visible=true
            buttons.combo.Text=string.format("%s   −%d  %s",e.attacker or "Rival",math.ceil(e.amount),e.counter and "COUNTER" or e.critical and "CRIT" or "")
            buttons.combo.TextColor3=rgb(255,124,116)
            buttons.comboUntil=os.clock()+.85
        end
        local c=(e.critical or e.counter) and gold or Color3.fromRGB(255,232,182)
        contactDust(e.target,e.source)
        if e.source==state.slot then lensCue(c) end
        local at=Map.offset+e.target+V(0,2.7,0)
        local p=gem(scene,V(.1,.1,.1),c,F(at))
        p.Transparency=1
        local light=Instance.new("PointLight",p) light.Color=c light.Range=7 light.Brightness=e.critical and 2 or 1.15
        local tween=game:GetService("TweenService")
        tween:Create(light,TweenInfo.new(.17),{Brightness=0}):Play()
        local sparks=Instance.new("ParticleEmitter",p)
        sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
        sparks.Lifetime=NumberRange.new(.11,.35) sparks.Speed=NumberRange.new(7,26)
        sparks.Acceleration=V(0,-42,0) sparks.SpreadAngle=Vector2.new(180,180)
        sparks.Color=ColorSequence.new(Color3.new(1,1,1),c)
        sparks.LightEmission=1 sparks.Size=NumberSequence.new(.58,0) sparks.Rate=0 sparks:Emit(e.critical and 10 or 5)
        -- One expanding rim per confirmed hit. Billboard scale is in studs.
        local rim=Instance.new("BillboardGui",p)
        rim.Size=UDim2.fromScale(.65,.65)
        rim.MaxDistance=100
        local disc=Instance.new("Frame",rim)
        disc.BackgroundTransparency=1 disc.Size=UDim2.fromScale(1,1)
        Instance.new("UICorner",disc).CornerRadius=UDim.new(.5,0)
        local edge=Instance.new("UIStroke",disc)
        edge.Color=c edge.Thickness=e.critical and 2.5 or 1.5 edge.Transparency=.18
        local diameter=e.critical and 5 or 3.35
        tween:Create(rim,TweenInfo.new(.19),{Size=UDim2.fromScale(diameter,diameter)}):Play()
        tween:Create(edge,TweenInfo.new(.19),{Transparency=1}):Play()
        -- Spread tapered streaks around the camera's sight line.
        local basis=F(at)*workspace.CurrentCamera.CFrame.Rotation
        local count=e.critical and 7 or 4
        for i=1,count do
            local ray=basis*R(0,0,math.pi*2*i/count+.38)*R(.25+i%3*.21,0,0)
            local shard=fleck(V(.09,.7,.09),c,ray*F(0,.6,0),.30)
            if not shard then break end
            tween:Create(shard,TweenInfo.new(.18+i%3*.025),{
                CFrame=ray*F(0,diameter*(.57+i%3*.13),0),
                Size=V(.05,.15,.05),Transparency=1
            }):Play()

        end
        game.Debris:AddItem(p,.52)
        if e.source==state.slot then
            if reticle and reticle.Parent then
                local old=reticle:FindFirstChild("Contact")
                if old then old:Destroy() end
                local mark=Instance.new("Frame",reticle)
                mark.Name="Contact" mark.BackgroundTransparency=1
                mark.Size=UDim2.fromScale(1,1)
                for i=1,4 do
                    local angle=45+90*i
                    local dx,dy=math.cos(math.rad(angle)),math.sin(math.rad(angle))
                    local tickMark=Instance.new("Frame",mark)
                    tickMark.AnchorPoint=Vector2.new(.5,.5)
                    local ranged=firstPerson and state.fighters[state.slot] and not state.fighters[state.slot].melee
                    tickMark.Size=px(ranged and 12 or e.critical and 10 or 7,ranged and 3 or 2)
                    if ranged then tickMark.BackgroundColor3=i%2==0 and ice or gold end
                    tickMark.Rotation=angle tickMark.BorderSizePixel=0
                    if not ranged then tickMark.BackgroundColor3=c end tickMark.ZIndex=reticle.ZIndex+1
                    tickMark.Position=UDim2.new(.5,dx*(ranged and 19 or 12),.5,dy*(ranged and 19 or 12))
                    tween:Create(tickMark,TweenInfo.new(.18),{
                        Position=UDim2.new(.5,dx*(ranged and 29 or 20),.5,dy*(ranged and 29 or 20)),BackgroundTransparency=1
                    }):Play()
                end
                game.Debris:AddItem(mark,.2)
            end
            local tag=Instance.new("BillboardGui",p)
            tag.Size=px(110,32) tag.StudsOffset=V(0,2.8,0)
            local number=text(tag,tostring(math.ceil(e.amount)),0,0,110,32,c)
            number.BackgroundTransparency=1 number.TextStrokeTransparency=.2 number.UIStroke.Enabled=false number.TextSize=23
            tween:Create(tag,TweenInfo.new(.46),{StudsOffset=V(0,5,0)}):Play()
            buttons.combo.Visible=true
            local verdict=e.ko and "KO" or e.counter and "COUNTER" or e.razor and "RAZOR "..e.razor.."×" or e.critical and "CRIT" or e.finisher and "FINISHER" or "HIT"
            buttons.combo.Text=string.format("%s   −%d   /   %s",verdict,math.ceil(e.amount),e.name)
            buttons.combo.TextColor3=e.ko and gold or ice
            buttons.comboUntil=os.clock()+(e.ko and 1.65 or .83)
        end
        return
    end



    if e.sourceCode=="HC08" and e.kind=="bolt" and (e.arrow or e.freeAim or e.cover) then
        local a=actors[e.source]
        local tip=Cadence.origin(actors,e,Map.offset)
        local start=tip and a.quill and a.quill.tip.WorldPosition or tip or Map.offset+e.pos+(e.cover and V() or V(0,3,0))
        local finish=Map.offset+e.target
        local hand=launchSide(a,e)
        if hand then
            start=sightPoint(workspace.CurrentCamera,hand)
            buttons.launch={time=os.clock(),code=e.sourceCode}
        elseif tip and not Map.clear(a.pos+V(0,2.4,0),start-Map.offset,state.broken) then
            start=Map.offset+a.pos+V(0,2.4,0)
        end
        Quill.launch(scene,start,finish,e.flight,e.razor,reduced or game:GetService("GuiService").ReducedMotionEnabled)
        if not e.cover then return end
    end
    if e.cover then
        if e.sourceCode~="HC08" then
            DuelArt.duelFlash(scene,e.kind,Map.offset+e.pos,Map.offset+e.target,e.side==1 and gold or ice,.12)
        end
        local wall=ramparts[e.cover]
        local face=wall and wall:FindFirstChild("Cover")
        if face then face.Color=if e.hits==1 then rgb(113,104,132) else rgb(83,66,93) end
        return
    end
    if colors[e.kind] then shift(Map.offset+e.pos,colors[e.kind]) return end
    if not e.pos or not e.target then return end
    local muted=reduced or game:GetService("GuiService").ReducedMotionEnabled
    local tip,profile=Cadence.origin(actors,e,Map.offset)
    if e.kind=="melee" then
        if muted then return end
        -- Preserve distinct horizontal positions even when both heroes are within four studs.
        local function raised(point)
            local height,best=0,4
            for _,actor in actors do
                local distance=(V(actor.pos.X,0,actor.pos.Z)-point).Magnitude
                if distance<best then height,best=actor.pos.Y,distance end
            end
            return Map.offset+point+V(0,height+2.7,0)
        end
        -- A socket trail follows the real edge. Use the legacy arc only for missing rigs.
        if not tip then bladeArc(raised(e.pos),raised(e.target),e.side==1 and gold or ice) end
        return
    end
    local start=Map.offset+e.pos+V(0,3,0)
    local finish=Map.offset+e.target+V(0,3,0)
    for _,a in actors do
        local at=Map.offset+a.pos+V(0,3,0)
        -- Unattributed effects retain their server coordinates.
        if (V(a.pos.X,0,a.pos.Z)-e.target).Magnitude<1.5 then finish=at end
    end
    if tip and (e.target-e.pos).Magnitude>.5 and (e.kind=="bolt" or profile[1]=="staff") then
        start=tip
    end
    local hand=launchSide(actors[e.source],e)
    if hand and (e.target-e.pos).Magnitude>3 then
        start=sightPoint(workspace.CurrentCamera,hand)
        buttons.launch={time=os.clock(),code=e.sourceCode}
        if not muted then
            local p=fleck(V(.13,.13,.32),hand==1 and ice or gold,CFrame.lookAt(start,finish),.15)
            if p then game:GetService("TweenService"):Create(p,TweenInfo.new(.12),{Transparency=1,Size=V(.03,.03,.5)}):Play() end
        end
    end
    local traced=hand~=nil or (tip and (profile[1]=="staff" or profile[4]=="bow"))
    DuelArt.duelFlash(scene,e.kind,start,finish,e.side==1 and gold or ice,e.flight,traced,muted)
end
local bagOpen=false
local function activeFighter()
    if phase~="fight" or not state then return nil end
    local team=state.teams[state.side]
    return team.heroes[team.active]
end

local function startSecondary(input)
    local hero=activeFighter()
    if not hero or bagOpen or state.lesson or heldAt then return end
    local spell=hero.skills[hero.secondarySlot]
    if hero.razorMax or not spell then
        if spell and spell.cd>0 then return end
        heldAt,chargeCode=os.clock(),hero.code
        buttons.powerInput=input
        fire=false
    end
    send("secondary",aim,hero.code)
end

local function finishSecondary(input)
    local button=buttons.powerInput
    if not heldAt or not button then return end
    if button~=input and (button.UserInputType==Enum.UserInputType.Touch
        or button.UserInputType~=input.UserInputType or button.KeyCode~=input.KeyCode) then return end
    local hero=activeFighter()
    local code=chargeCode
    heldAt,chargeCode,buttons.powerInput=nil,nil,nil
    if hero and code==hero.code then
        send(if bagOpen then "cancel" else "release",aim,code)
    end
end
local function fireSlot(i) send("cast",i,aim) end
local touchDir=Vector3.zero

local function fitLine(label,limit)
    label.TextWrapped=false
    label.TextScaled=true
    local cap=Instance.new("UITextSizeConstraint",label)
    cap.MinTextSize=8 cap.MaxTextSize=limit
end

local function duelConsole(bar,teamId)
    local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    local shared,input=S,UIS
    local C=require(shared.Catalog)
    local U=require(script.Parent.FrostUI)
    local Icons=require(script.Parent.Icons)
    local Art=require(script.Parent.ShopIllustration)
    local Crown=require(script.Parent.Crown)
    local rect,label,button=U.rect,U.textAt,U.button
    local min,max,clamp=math.min,math.max,math.clamp
    local theme=Crown.team(teamId)
    local keySlots={"Q","E","R","T","Y","U"}
    local function activate(action,i)
        if action=="cast" then fireSlot(i) else send("use",i) end
    end
local coal,navy,steel,ice,gold=rgb(6,14,25),rgb(25,46,65),rgb(100,138,162),rgb(185,232,247),rgb(240,201,127)
local function well(p,name,x,y,w,h,edge,callback)
	local f=callback and button(p,"",x,y,w,h,callback,navy,U.text,17) or U.round(rect(p,name,x,y,w,h,navy),6)
	f.Name=name
	U.shade(f,callback and rgb(41,69,89) or name=="BattleConsole" and rgb(34,61,83) or navy,coal)
	if callback then
		f.UICorner.CornerRadius=UDim.new(0,6)
		f.UIStroke.Color=edge
		f.Caption.Font=Enum.Font.GothamBold
		if f.Caption:FindFirstChildOfClass("UIStroke") then f.Caption.UIStroke.Enabled=false end
	else U.stroke(f,edge,1) end
	rect(f,"Lip",5,1,w-10,1,ice).BackgroundTransparency=.43
	if w>=40 then rect(f,"Bevel",5,h-3,w-10,1,steel).BackgroundTransparency=.52 end
	return f
end
local function legend(p,text,x,y,w,h,size,col,alignment)
	return label(p,text,x,y,w,h,size,col,Enum.Font.GothamBold,alignment)
end
local function meter(p,x,y,w,h,col,resource)
	local m=rect(p,"Meter",x,y,w,h)
	local fill=Crown.meter(m,w,h,col)
	local icon=resource and w>=h+111 and min(21,h*.74) or 0
	if icon>0 then Crown.mark(m,resource,h/2,h/2,icon,U.text) end
	local left=icon>0 and h or 2
	local txt=resource and legend(m,"",left,0,w-left-3,h,max(13,math.ceil(h*.66)),U.text)
	if txt then
        fitLine(txt,16)
        txt.Name=resource.."Value"
        txt.TextStrokeColor3=coal
        txt.TextStrokeTransparency=.28
    end
	return function(value,capacity)
		fill.Size=px((w-4)*clamp(value/max(capacity,1),0,1),h-4)
		if txt then txt.Text=resource.." "..math.ceil(max(value,0)).."/"..math.ceil(capacity) end
	end,m
end
local function crossbar(p,x,y,d,actionName,i)
	local skill=actionName=="cast"
	local held=false
	local b=well(p,actionName..i,x,y,d,d,steel,function()
		if not held then activate(actionName,i) end
	end)
	
    if skill then
        b.InputBegan:Connect(function(inputObject)
            local kind=inputObject.UserInputType
            if held and (kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1) then
                startSecondary(inputObject)
            end
        end)
    end
	local tagSize=skill and clamp(d*.27,14,20) or clamp(d*.24,12,15)
	if not skill then
		-- Dark recessed sockets keep items distinct from the illuminated spells.
		U.round(rect(b,"Socket",2,2,d-4,d-4,coal),4)
		Crown.mark(b,"Bag",d*.5,(d-tagSize)*.5,d-tagSize-4,rgb(40,60,82))
	end
	local art=rect(b,"Art",0,0,d,d)
	local shade=U.round(rect(b,"Cooldown",0,0,d,d,coal),6)
	if not skill then b.MouseButton2Click:Connect(function() buttons.openBag() end) end
	
	local tagWidth=skill and tagSize+3 or d-4
	local tag=U.round(rect(b,"Key",skill and 1 or 2,d-tagSize-1,tagWidth,tagSize,coal),3)
	tag.Visible=not touch
	if skill then U.stroke(tag,theme.edge,1.5) end
	legend(tag,skill and keySlots[i] or input.KeyboardEnabled and "Shift+"..i or tostring(i),1,0,tagWidth-2,tagSize,skill and 16 or 12,U.text)
	local count=legend(b,"",1,1,d-2,skill and min(d*.29,18) or tagSize,15,U.text)
	count.Name="SlotState"
	count.BackgroundColor3=coal
	shade.ZIndex=15
    count.ZIndex=16
    count.Position=px(1,math.floor((d-22)/2))
    count.Size=px(d-2,22)
    count.TextColor3=gold
	U.round(count,3)
	
        local last,icon
        return function(id,seconds,mode,isPower,isSecondary)
            held=isPower==true
            if skill then b.UIStroke.Color=isSecondary and gold or theme.edge end
            if id~=last then
                if icon then icon:Destroy() end
                icon=id and (not skill and Art.item(art,id) or Icons.draw(art,skill and "skill" or "item",id,0,0,d,d))
                last=id
            end
            shade.Visible=seconds>0
            shade.BackgroundTransparency=.38
            count.Visible=seconds>0 or mode~=nil
            count.Text=seconds>0 and string.format("%.1f",math.max(.1,math.ceil(seconds*10-1e-6)/10)) or mode or ""
            b.Visible=not skill or id~=nil or held
        end
    end
    -- One compact strip for duel spells, carried items and live mana.
    local tray=well(bar,"DuelKit",0,0,440,96,steel)
    local hp=meter(tray,2,6,112,34,rgb(30,142,117),"HP")
    local mp=meter(tray,2,54,112,34,rgb(39,104,203),"MP")
    local spells,items={},{}
    for i=1,6 do
        spells[i]=crossbar(tray,115+(i-1)*46,2,44,"cast",i)
        items[i]=crossbar(tray,115+(i-1)*46,50,44,"use",i)
    end
    local details=button(tray,"Team",392,2,46,92,function()
        buttons.board.Visible=not buttons.board.Visible
    end,theme.field,theme.light,13)
    return function(h)
        hp(h.hp,h.maxHp)
        mp(h.mp,h.maxMp)
        for i=1,6 do
            local sk=h.skills[i]
            local secondary=h.secondarySlot==i
            local power=(secondary and h.razorMax~=nil) or (not h.secondarySlot and i==6 and not sk and touch)
            spells[i](sk and sk.code,sk and sk.cd or 0,power and "HOLD" or sk and sk.mode,power,secondary or power)
            items[i](h.itemCodes[i]~="" and h.itemCodes[i] or nil,h.itemCooldowns[i])
        end
    end
end

local viewChoice={}
local currentCode,boom,lastDir=nil,1,Vector3.zero
local shoulder=1
-- Private presentation, isolated to the duel scene. No external textures.
local function rankNotice()
    local status=P:GetAttribute("DuelRankStatus")
    if status=="disabled" then return "Ranked is Studio-only in this build." end
    if status=="unavailable" then return "Rank unavailable. Rejoin to retry." end
    if status=="occupied" or status=="pending" then return "Previous duel pending." end
    local remaining=(P:GetAttribute("DuelRankLockUntil") or 0)-os.time()
    if remaining>0 then return "Ranked cooldown: "..remaining.."s" end
    if not P:GetAttribute("DuelLevel") then return "Level loading. Try again shortly." end
end

local function touchBattle()
    local pad=Instance.new("Frame",screen)
    pad.ZIndex=12 pad.Name="TouchCombat" pad.BackgroundTransparency=1 pad.Size=UDim2.fromScale(1,1)
    buttons.pad=pad
    local function control(label,w,h,fn)
        local o=text(pad,label,0,0,w,h,ice,fn)
        o.ZIndex=13 o.Name=label o.TextSize=13 o.BackgroundTransparency=.16
        o.UICorner.CornerRadius=UDim.new(.4,0)
        return o
    end
    local function stick(input)
        local base=pad.Stick
        local d=(Vector2.new(input.Position.X,input.Position.Y)-base.AbsolutePosition-base.AbsoluteSize/2)/(base.AbsoluteSize.X*.34)
        d=d/math.max(1,d.Magnitude)
        touchDir=d.Magnitude<.13 and V() or V(d.X,0,d.Y)
        base.Thumb.Position=UDim2.fromScale(.5+.34*d.X,.5+.34*d.Y)
    end
    local base=control("Stick",106,106,function()end)
    base.Text="" base.BackgroundTransparency=.48 base.UICorner.CornerRadius=UDim.new(.5,0)
    local thumb=Instance.new("Frame",base)
    thumb.ZIndex=14 thumb.Name="Thumb" thumb.Size=UDim2.fromScale(.39,.39) thumb.BackgroundColor3=ice
    thumb.BackgroundTransparency=.22 thumb.AnchorPoint=Vector2.new(.5,.5)
    thumb.Position=UDim2.fromScale(.5,.5)
    Instance.new("UICorner",thumb).CornerRadius=UDim.new(.5,0)
    base.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch and not buttons.walkFinger then buttons.walkFinger=i stick(i) end
    end)
    buttons.stick=stick
    local attackKey=control("Attack",72,62,function()end)
    buttons.attackKey=attackKey
    attackKey.TextColor3=gold attackKey.UIStroke.Color=gold
    attackKey.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch and not buttons.fireFinger then
            buttons.fireFinger=i send("attack",aim) attack=os.clock()
        end
    end)
    buttons.guard=control("Guard",66,46,function()send("guard",aim)end)
    buttons.step=control("Dash",66,46,function()send("dash",aim)end)
    local jump=control("Jump",62,44,function()send("jump")end)
    local view=control("View",58,42,function()firstPerson=not firstPerson end)
    local motion=control("Motion",88,42,function()reduced=not reduced end)
    fitLine(motion,14)
    fitLine(buttons.guard,16) fitLine(buttons.step,16)
    for i,key in {"enemyLine","heroLine"} do
        local line=Instance.new("TextLabel",buttons.status)
        line.BackgroundTransparency=1 line.Text="" line.Font=buttons.status.Font
        line.TextColor3=i==1 and rgb(255,122,122) or ice
        line.Position=px(4,1+(i-1)*23) line.Size=UDim2.new(1,-8,0,20)
        fitLine(line,19)
        local bar=Instance.new("Frame",buttons.status)
        bar.BackgroundColor3=line.TextColor3 bar.BorderSizePixel=0
        bar.Position=px(0,i*22) bar.Size=UDim2.new(1,0,0,3)
        buttons[key.."Bar"]=bar
        buttons[key]=line
    end
    local details=text(buttons.status,"Details",0,0,1,1,ice,function()
        buttons.board.Visible=not buttons.board.Visible
    end)
    details.Text="" details.BackgroundTransparency=1 details.UIStroke.Enabled=false
    details.Size=UDim2.fromScale(1,1)
    buttons.board.AnchorPoint=Vector2.new(.5,0)
    buttons.board.Position=UDim2.new(.5,0,0,85)
    buttons.board.ZIndex=15 buttons.board.BackgroundTransparency=.06

    local reserves={}
    for j=1,2 do
        local key=control("Tag"..j,46,44,function()
            local index=reserves[j]:GetAttribute("HeroSlot")
            if index then send("swap",index) end
        end)
        reserves[j]=key
        fitLine(key,14)
    end
    local function layout()
        local size=screen.AbsoluteSize
        local scale=math.clamp(math.min(size.X/760,(size.Y-204)/138),.82,1.3)
        local bottom=102
        local function place(o,x,y,w,h,right,lower)
            o.Size=px(math.round(w*scale),math.max(44,math.round(h*scale)))
            o.Position=UDim2.new(right and 1 or 0,math.round(x*scale),lower and 1 or 0,math.round(y*scale)-(lower and bottom or 0))
            o.TextSize=math.max(13,math.round(14*scale))
        end
        place(base,15,-113,108,108,false,true)
        place(attackKey,-95,-80,83,74,true,true)
        place(buttons.guard,-177,-61,75,55,true,true)
        place(buttons.step,-177,-122,75,55,true,true)
        place(jump,-92,-138,77,52,true,true)
        -- Keep both utility columns out of the status and motion zones.
        local rail=math.clamp(math.round(size.X*.16),60,104)
        local w=math.clamp(math.round(68*scale),48,84)
        local left=110
        local right=size.X-rail-w-8
        local width=math.clamp(right-left,1,360)
        local center=math.clamp(size.X/2,left+width/2,math.max(left+width/2,right-width/2))
        view.Size=px(46,44) view.Position=px(6,5)
        motion.Size=px(48,44) motion.Position=px(55,5)
        for j,key in reserves do
            key.Size=px(47,44) key.Position=px(6+(j-1)*50,53)
        end
        buttons.status.Size=px(width,49)
        buttons.status.Position=UDim2.new(0,math.round(center),0,5)
        leave.Size=px(w,44) leave.Position=UDim2.new(1,-rail-w,0,5)
        if buttons.bag then
            buttons.bag.Size=px(w,44) buttons.bag.Position=UDim2.new(1,-rail-w,0,53)
        end
        buttons.board.Visible=false buttons.hints.Visible=false
    end
    buttons.mobileUpdate=function(team)
        motion.Text=(reduced or game:GetService("GuiService").ReducedMotionEnabled) and "Low FX" or "Full FX"
        local j=0
        for i,h in team.heroes do
            if i==team.active then continue end
            j+=1
            local key=reserves[j]
            key.Visible=not state.lesson
            key:SetAttribute("HeroSlot",if h.hp>0 and team.swapCd<=0 then i else nil)
            key.TextWrapped=true
            key.Text=if h.hp<=0 then i.." OUT" elseif team.swapCd>0 then string.format("%.1f",team.swapCd) else "Tag "..i.."\n"..math.ceil(h.hp)
            key.TextColor3=h.hp>0 and gold or ice
        end
    end
    buttons.touchLayout=layout
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
end
local function battle()
    currentCode=nil boom=1 lastDir=Vector3.zero
    scene=Instance.new("Folder") scene.Name="Hero Duel" scene.Parent=workspace
    local court=Map.build(scene,script.Parent)
    if script:GetAttribute("SkipMeridian")~=true then
        local ok,err=pcall(function()
            require(script.Parent.Meridian)(scene,court,Map.offset,UIS.TouchEnabled,function()
                return reduced or game:GetService("GuiService").ReducedMotionEnabled
            end)
        end)
        if not ok then warn("Meridian skipped",err) end
    end
    if script:GetAttribute("SkipCourtGates")~=true then
        local ok,err=pcall(function() require(script.Parent.FrostGates)(scene,Map.offset) end)
        if not ok then warn("Court dressing skipped",err) end
    end
    buttons.rhythm=text(screen,"",0,0,180,22,gold)
    buttons.rhythm.Position=UDim2.new(.5,-90,.5,-46)
    buttons.rhythm.Visible=false
    fitLine(buttons.rhythm,13)
    local trace=Instance.new("Frame",buttons.rhythm)
    trace.BorderSizePixel=0 trace.Position=UDim2.new(.5,0,1,1)
    trace.AnchorPoint=Vector2.new(.5,0) trace.Size=px(0,3)
    buttons.trace=trace
    local meter=Instance.new("Frame",buttons.rhythm)
    meter.BorderSizePixel=0 meter.Position=px(0,23) meter.Size=px(180,5)
    meter.BackgroundColor3=navy meter.Visible=false
    buttons.chargeMeter=meter
    for i=1,3 do
        local mark=Instance.new("Frame",meter)
        mark.BorderSizePixel=0 mark.Size=px(2,7) mark.Position=px(45*i-1,-1)
        mark.BackgroundColor3=gold mark.ZIndex=trace.ZIndex+2
    end
    buttons.combo=text(screen,"",0,0,232,35,gold)
    buttons.combo.Position=UDim2.new(.5,-116,.28,0) buttons.combo.Visible=false
    buttons.hints=text(screen,"",0,0,460,24,ice)
    buttons.hints.Position=UDim2.new(.5,-230,1,-132)
    buttons.board=text(screen,"",0,0,190,80,ice)
    buttons.board.Position=UDim2.new(1,-200,0,98)
    buttons.board.BackgroundTransparency=.5 buttons.board.TextSize=13
    for _,model in court:GetChildren() do
        local index=model:GetAttribute("DuelCover")
        if index then ramparts[index]=model end
    end
    shoulder=1
    local endSide=if state.round==2 then 3-state.side else state.side
    yaw=endSide==1 and -math.pi/2 or math.pi/2 pitch=-.09
    aim=V(endSide==1 and 1 or -1,0,0) attack=0
    mouse,icon,fov=UIS.MouseBehavior,UIS.MouseIconEnabled,workspace.CurrentCamera.FieldOfView
    reticle=text(screen,"+",0,0,30,30,Color3.new(1,1,1))
    reticle.TextSize=28 reticle.BackgroundTransparency=1 reticle.UIStroke.Enabled=false
    reticle.AnchorPoint=Vector2.new(.5,.5)
    local bar=Instance.new("ScrollingFrame",screen)
    bar.BackgroundTransparency=1 bar.BorderSizePixel=0
    bar.Size=UDim2.new(1,0,0,96)
    local limit=Instance.new("UISizeConstraint",bar)
    limit.MaxSize=Vector2.new(440,96)
    bar.CanvasSize=px(440,96) bar.ScrollBarThickness=2
    bar.ScrollingDirection=Enum.ScrollingDirection.X
    bar.AnchorPoint=Vector2.new(.5,1) bar.Position=UDim2.new(.5,0,1,-4)
    buttons.zoom=Instance.new("UIScale",bar)
    buttons.updateHero=duelConsole(bar,state.side)
    buttons.status=text(screen,"",0,7,468,48,ice)
    buttons.status.AnchorPoint=Vector2.new(.5,0) buttons.status.Position=UDim2.new(.5,0,0,7)
    if UIS.PreferredInput==Enum.PreferredInput.Touch then touchBattle() end
    if not buttons.pad then
        local details=text(buttons.status,"",0,0,468,48,ice,function() buttons.board.Visible=not buttons.board.Visible end)
        details.BackgroundTransparency=1 details.UIStroke.Enabled=false details.ZIndex=4
        for i,key in {"enemyLine","heroLine"} do
            local col=i==1 and rgb(255,116,116) or ice
            local line=text(buttons.status,"",0,(i-1)*24,468,20,col)
            line.BackgroundTransparency=1 line.UIStroke.Enabled=false fitLine(line,16)
            local fill=Instance.new("Frame",buttons.status)
            fill.Position=px(0,i*24-4) fill.BorderSizePixel=0 fill.BackgroundColor3=col
            buttons[key],buttons[key.."Bar"]=line,fill
        end
    end
    buttons.board.Visible=false
    for _,key in {"enemyLine","heroLine"} do
        local line=buttons[key]
        line.Position+=px(22,0)
        line.Size-=px(22,0)
        local slot=Instance.new("Frame",line)
        slot.Position=px(-22,0) slot.Size=px(20,20) slot.BackgroundTransparency=1
        buttons[key.."Portrait"]=slot
    end
    buttons.clock=text(screen,"",0,0,178,21,gold)
    buttons.clock.AnchorPoint=Vector2.new(.5,0)
    fitLine(buttons.clock,14)
end
local bagPanel,bagKey,nearLoot
local toggle

local function inventory()
    if not state or phase~="fight" then return end
    if not bagOpen then
        if bagPanel then bagPanel:Destroy() bagPanel=nil end
        return
    end
    local t=state.teams[state.side]
    local h=t.heroes[t.active]
    local key=t.active..":"..table.concat(t.bagCodes or {},"|").."/"..table.concat(h.itemCodes,"|")
    if bagPanel and key==bagKey then return end
    bagKey=key
    if bagPanel then bagPanel:Destroy() end
    bagPanel=require(script.Parent.DuelWardrobe).open(screen,t,h,toggle,send)
end
local function resetTouch()
    buttons.walkFinger=nil buttons.fireFinger=nil touchDir=V()
    if buttons.pad then buttons.pad.Stick.Thumb.Position=UDim2.fromScale(.5,.5) end
end
toggle=function()
    if state and state.lesson then return end
    bagOpen=not bagOpen fire=false buttons.trigger=false resetTouch()
    leave.Visible=not bagOpen
    if bagOpen and heldAt then heldAt=nil send("cancel") end
    if buttons.pad then buttons.pad.Visible=not bagOpen end
    inventory()
end
local function pickup() if nearLoot then send("loot",nearLoot.id) end end
local function items(h)
    local keep={}
    local range=6.01 nearLoot=nil
    for _,l in ipairs(state.loot or {}) do
        keep[l.id]=true
        if not lootModels[l.id] then
            local at=Map.offset+l.pos+V(0,.7,0)
            local chest=gem(scene,V(1.8,1.1,1.2),gold,F(at),Enum.PartType.Block)
            chest.Material=Enum.Material.Metal
            gem(chest,V(.42,1.18,1.25),ice,F(at),Enum.PartType.Block)
            lootModels[l.id]=chest
        end
        local dist=(l.pos-h.pos).Magnitude
        if dist<range then nearLoot=l range=dist end
    end
    for id,m in lootModels do if not keep[id] then m:Destroy() lootModels[id]=nil end end
    buttons.loot.Visible=nearLoot~=nil
    if nearLoot then buttons.loot.Text=(buttons.pad and "Take " or "[F]  Take ")..nearLoot.name end
end
local choice
local function closeDesk()
    if choice then choice:Destroy() choice=nil end
end
local lessons={
    {"Move three studs","WASD","Left stick","Left stick"},
    {"Dash aside during WINDUP","A/D + C","Move + Dash","Move + B"},
    {"Face the swing and guard","G","Guard","LB"},
    {"Hit back after blocking","G then click","Guard then Attack","LB then RT"},
    {"Center aim and land a hit","Click","Drag + Attack","Aim + RT"},
    {"Land the third strike","Hold click","Hold Attack","Hold RT"},
}
local function padFocus(button)
    if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
        button.Selectable=true
        game:GetService("GuiService").SelectedObject=button
    end
end
local function duelSheet(host,name)
    local W=require(script.Parent.DuelWardrobe)
    local card=W.box(host,name,rgb(10,15,44),gold)
    card.Size=px(420,300) card.AnchorPoint=Vector2.new(.5,.5)
    card.Position=UDim2.fromScale(.5,.5) card.Active=true
    local border=W.border(card)
    if border then border(420,300,.23) end
    local scale=Instance.new("UIScale",card)
    local function resize()
        scale.Scale=math.min(1.42,host.AbsoluteSize.X/432,host.AbsoluteSize.Y/312)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
    local function title(value,x,y,w,h,size,color)
        local t=W.label(card,value,color or gold,size,Enum.TextXAlignment.Center)
        t.Position=px(x,y) t.Size=px(w,h) t.Font=Enum.Font.Garamond
        t.TextWrapped=true t.TextStrokeTransparency=.5 t.ZIndex=6
        return t
    end
    local function key(value,x,y,w,h,fn,primary)
        local b=W.box(card,value,primary and rgb(87,40,149) or rgb(24,38,84),primary and gold or ice,fn)
        b.Position=px(x,y) b.Size=px(w,h) b.Text=value b.TextWrapped=true
        b.Font=Enum.Font.Garamond b.TextSize=20 b.TextColor3=primary and gold or rgb(235,242,251)
        b.TextStrokeTransparency=.5 b.Selectable=true b.ZIndex=6
        return b
    end
    return card,title,key
end
local function practiceMenu()
    closeDesk()
    choice=Instance.new("Frame",gui)
    choice.BackgroundTransparency=.32 choice.BackgroundColor3=navy choice.Active=true choice.Size=UDim2.fromScale(1,1)
    local _,title,key=duelSheet(choice,"PracticeSelection")
    title("PRACTICE  /  UNRANKED",34,18,306,46,24)
    local back=key("X",350,17,46,46,closeDesk,false)
    local prev=back
    for i,row in {{"Course","Learn six moves  •  Quick start"},{"Calm","More time between attacks"},{"Duelist","Timed guards and dodges"},{"Expert","Quicker reads and pressure"}} do
        local btn=key(row[1].."  /  "..row[2],22,68+(i-1)*52,376,46,function()
            closeDesk() send("join","practice",row[1])
        end,i==1)
        btn.NextSelectionUp=prev prev.NextSelectionDown=btn prev=btn
        if i==1 then padFocus(btn) end
    end
end
local function updateGate(show,s)
    if not show or not s or not s.hub then closeDesk() end
end
-- Authored sprite sheet. One image backs the frame, three actions and close.
local function archerDesk(host,s)
    local art=require(script.Parent.Crown).wingedSheet(host,true)
    if not art then return false end
    local function sprite(parent,name,box,x,y,w,h,action)
        local b=Instance.new(action and "ImageButton" or "ImageLabel")
        b.Name=name b.BackgroundTransparency=1
        b.ImageContent=art
        b.ImageRectOffset=Vector2.new(box[1],box[2])
        b.ImageRectSize=Vector2.new(box[3],box[4])
        b.Size=px(w,h)
        b.AnchorPoint=Vector2.new(.5,.5)
        b.Position=px(x+w/2,y+h/2)
        if action then
            local scale=Instance.new("UIScale",b)
            local function animate(to)
                game:GetService("TweenService"):Create(scale,TweenInfo.new(.11,Enum.EasingStyle.Quad),{Scale=to}):Play()
            end
            b.MouseEnter:Connect(function() animate(1.055) end)
            b.MouseLeave:Connect(function() animate(1) end)
            b.Activated:Connect(action)
        end
        b.Parent=parent
        return b
    end
    local panel=sprite(host,"BattleDesk",{0,0,960,346},0,0,960,346)
    panel.Active=true
    panel.Position=UDim2.fromScale(.5,.51)
    local scale=Instance.new("UIScale",panel)
    local function fit()
        scale.Scale=math.min(1,host.AbsoluteSize.X/976,host.AbsoluteSize.Y/370)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    local function caption(parent,value,x,y,w,h,size,tint)
        local label=Instance.new("TextLabel")
        label.Name="Caption" label.BackgroundTransparency=1
        label.Text=value label.Font=Enum.Font.GothamBlack
        label.TextColor3=tint or Color3.new(1,1,1)
        label.TextSize=size label.Size=px(w,h) label.Position=px(x,y)
        label.TextStrokeColor3=rgb(5,6,27) label.TextStrokeTransparency=.1
        label.Parent=parent
        return label
    end
    sprite(panel,"Close",{721,375,229,234},849,63,58,59,closeDesk)
    local title=caption(panel,"HERO DUEL",526,63,264,50,37)
    local trim=Instance.new("Frame",panel)
    trim.BackgroundColor3=gold trim.BorderSizePixel=0
    trim.Position=px(550,116) trim.Size=px(216,2)
    for _,x in {550,766} do
        local endcap=Instance.new("Frame",panel)
        endcap.Size=px(7,7) endcap.Position=px(x-3,114) endcap.Rotation=45
        endcap.BackgroundColor3=gold endcap.BorderSizePixel=0
    end
    local row=Instance.new("Frame",panel)
    row.Size=UDim2.fromScale(1,1) row.BackgroundTransparency=1
    local Crown=require(script.Parent.Crown)
    local theme=Crown.team(2)
    local function key(label,x,y,w,h,action,raised)
        local b=text(row,"",x,y,w,h,theme.edge,action)
        b.Name=label
        caption(b,label,0,0,w,h,label=="Practice" and 19 or label=="Best of 3" and 20 or raised and 24 or 20,raised and gold or theme.light)
        Crown.key(b,w,h,theme,raised)
        if label=="Practice" then padFocus(b) end
    end
    local main
    local function sizes(ranked)
        row:ClearAllChildren()
        title.Text=ranked and "RANKED" or "CASUAL"
        local desc=caption(row,ranked and ("Level "..(P:GetAttribute("DuelLevel") or 1).."   /   Two players, three heroes each") or "Two players, three heroes each",408,126,500,30,20,ice)
        for i,n in {1} do
            key("1v1 · Three heroes each",408,164,366,66,function()
                local notice=ranked and rankNotice()
                if notice then desc.Text=notice return end
                closeDesk() send("join",n,ranked)
            end,true)
        end
        if not ranked then
            key("Practice",408,242,181,47,practiceMenu,true)
            key("Best of 3",595,242,131,47,function() closeDesk() send("join",1,"set") end,true)
        end
        key("Back",ranked and 582 or 735,242,152,47,main,false)
    end
    main=function()
        row:ClearAllChildren()
        title.Text="HERO DUEL"
        for i,label in {"Casual","Ranked","Loadouts"} do
            local b=sprite(row,label,{11+(i-1)*237,375,229,234},408+(i-1)*172,132,156,160,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end)
            if i==1 then padFocus(b) end
            caption(b,label,0,112,156,29,i==3 and 20 or 22)
        end
    end
    main()
    return true
end

-- Short screens keep the same routes without scaling the buttons with the backdrop.
local function compactDesk(host)
    local W=require(script.Parent.DuelWardrobe)
    local panel=W.box(host,"BattleDesk",navy,gold)
    panel.Size=px(420,284) panel.Active=true
    panel.AnchorPoint=Vector2.new(.5,.5) panel.Position=UDim2.fromScale(.5,.5)
    local border=W.border(panel)
    if border then border(420,284,.23) end
    local function caption(parent,value,x,y,w,h)
        local o=W.label(parent,value,gold,21,Enum.TextXAlignment.Center)
        o.Position=px(x,y) o.Size=px(w,h) o.Font=Enum.Font.Garamond
        return o
    end
    local title=caption(panel,"Hero Duel",64,25,292,44)
    local row=Instance.new("Frame",panel)
    row.BackgroundTransparency=1 row.Size=UDim2.fromScale(1,1)
    local function key(name,x,y,w,fn)
        local b=W.box(row,name,navy,ice,fn)
        b.Size=px(w,46) b.Position=px(x,y)
        caption(b,name,3,1,w-6,44)
        return b
    end
    local main
    local function reset(label)
        row:ClearAllChildren()
        title.Text=label
        key("×",354,22,46,closeDesk)
    end
    local function sizes(ranked)
        reset(ranked and "Ranked" or "Friendly")
        padFocus(key("1v1 · Three heroes each",24,78,372,function()
            local notice=ranked and rankNotice()
            if notice then title.Text=notice return end
            closeDesk() send("join",1,ranked)
        end))
        if not ranked then
            key("Practice",24,136,181,practiceMenu)
            key("Best of 3",215,136,181,function() closeDesk() send("join",1,"set") end)
        end
        key("Back",24,194,372,main)
    end
    main=function()
        reset("Hero Duel")
        padFocus(key("Friendly",24,78,372,function() sizes(false) end))
        key("Ranked",24,136,372,function() sizes(true) end)
        key("Loadouts",24,194,372,function() closeDesk() send("presets") end)
    end
    main()
end

local function talk(index,s,transmit)
    if phase or not s.hub or s.queue.position>0 then return end
    local g=require(S.HubLayout).duelGates[index]
    if not g then return end
    closeDesk()
    local Crown=require(script.Parent.Crown)
    local theme=Crown.team(index==1 and 2 or 1)
    choice=Instance.new("TextButton")
    choice.Name="SignUp"
    choice.Size=UDim2.fromScale(1,1)
    choice.BackgroundColor3=rgb(4,7,23)
    choice.BackgroundTransparency=.48
    choice.AutoButtonColor=false
    choice.Text=""
    choice.Parent=gui
    choice.Activated:Connect(closeDesk)
    if index==1 and (gui.AbsoluteSize.X<930 or gui.AbsoluteSize.Y<350) then compactDesk(choice) return end
    if index==1 and archerDesk(choice,s) then return end
    local panel=Instance.new("Frame",choice)
    panel.Active=true
    panel.Name="BattleDesk"
    panel.Size=px(658,224)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.54)
    panel.BackgroundTransparency=1
    local vp=workspace.CurrentCamera.ViewportSize
    Instance.new("UIScale",panel).Scale=math.min(1.22,vp.X/688,vp.Y/292)
    Crown.frame(panel,658,224,theme)
    local function label(parent,title,x,y,w,h,size,col)
        local v=text(parent,title,x,y,w,h,col)
        v.BackgroundTransparency=1 v.UIStroke.Enabled=false v.TextSize=size
        return v
    end
    local function key(parent,title,x,y,w,h,fn,primary)
        local b=text(parent,"",x,y,w,h,theme.edge,fn)
        b.Name=title
        local caption=label(b,title,0,0,w,h,18,primary and gold or theme.light)
        caption.Name="Caption"
        Crown.key(b,w,h,theme,primary)
        if title=="Practice" or title=="Casual" then padFocus(b) end
        return b
    end
    local medallion=text(panel,"",29,25,146,146,theme.edge)
    Crown.portrait(medallion,146,theme)
    local texture
    local ok=pcall(function()
        local tile=require(script.Parent.PortraitData)[g.code]
        local codec=game:GetService("EncodingService")
        local raw=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(tile[2])),Enum.CompressionAlgorithm.Zstd)
        local size=Vector2.new(tile[1],tile[1])
        texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
        texture:WritePixelsBuffer(Vector2.zero,size,raw)
        local face=Instance.new("ImageLabel")
        face.Size=px(132,132) face.Position=px(7,7) face.BackgroundTransparency=1
        face.ImageContent=Content.fromObject(texture)
        Instance.new("UICorner",face).CornerRadius=UDim.new(.5,0)
        face.Parent=medallion
    end)
    if texture then panel.Destroying:Once(function() texture:Destroy() end) end
    if not ok then require(script.Parent.Icons).draw(medallion,"hero",g.code,8,8,130,130) end
    if index~=1 then label(panel,g.attendant,10,175,184,30,16,theme.light) end
    local title=label(panel,g.title,198,19,370,44,28,gold)
    title.TextXAlignment=Enum.TextXAlignment.Left
    key(panel,"X",594,16,46,43,closeDesk,false)
    local prompt=label(panel,"",198,66,432,42,16,ice)
    prompt.TextXAlignment=Enum.TextXAlignment.Left
    local row=Instance.new("Frame",panel)
    row.BackgroundTransparency=1 row.Position=px(198,118) row.Size=px(434,80)
    local function sizes(ranked)
        row:ClearAllChildren()
        prompt.Text=ranked and ("Ranked   /   Level "..(P:GetAttribute("DuelLevel") or 1)) or "Casual   /   Three heroes each"
        for i,size in {1} do
            key(row,"1v1 · Three heroes each",0,0,350,62,function()
                local notice=ranked and rankNotice()
                if notice then prompt.Text=notice return end
                closeDesk() send("join",size,ranked)
            end,true)
        end
        if not ranked then
            prompt.Text=""
            key(panel,"Practice",198,66,215,42,practiceMenu,true)
            key(panel,"Best of 3",423,66,180,42,function() closeDesk() send("join",1,"set") end,true)
        end
        key(panel,"Back",474,18,100,40,function() talk(index,s,transmit) end,false)
    end
    if index==1 then
        prompt.Text="Battle mode and loadouts"
        for i,name in {"Casual","Ranked","Loadouts"} do
            key(row,name,(i-1)*147,0,139,68,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end,i==1)
        end
    else
        prompt.Text="Match registration"
        key(row,"Join Tower Defence",0,0,274,68,function()
            closeDesk() transmit("queue","ready",s.queue.epoch,s.hub.round)
        end,true)
        key(row,"Cancel",284,0,148,68,closeDesk,false)
    end
end

local function clear(holdArena)
    combatSounds.reset()
    recycle()
    if buttons.pad then
        leave.Position=UDim2.new(1,-98,0,7) leave.Size=px(88,34)
    end
    updateGate(false)
    if screen then screen:Destroy() end
    if scene then
        Quill.step(nil)
        DuelArt.duelRender(nil)
        table.clear(ramparts)
        if holdArena then
            local camera=workspace.CurrentCamera
            camera.CameraType=Enum.CameraType.Scriptable
            camera.CFrame=CFrame.lookAt(Map.offset+V(-58,37,54),Map.offset+V(0,4,0))
            camera.Focus=F(Map.offset+V(0,4,0))
        else
            scene:Destroy() scene=nil
        end
        UIS.MouseBehavior=mouse UIS.MouseIconEnabled=icon
        workspace.CurrentCamera.FieldOfView=fov
    end
    actors,drops,buttons,lootModels={},{},{},{}
    fire,bagOpen,bagPanel,nearLoot,draft=false,false,nil,nil,nil
    touchDir=V() heldAt=nil zoomBlend=0
end
-- Crownflight-inspired relief, only on the personal practice result.
local function honorsPanel(host,retry,won)
    local service=game:GetService("GuiService")
    local names={"Plain","Tideguard","Emberedge","Dawnwing"}
    local goals={"Available now","Block one attack","Land a chain finisher","Complete the course"}
    local palette={ice,rgb(67,238,202),rgb(255,135,83),gold}
    local function plate(parent,y)
        local o=text(parent,"",0,0,136,34,ice)
        o.AnchorPoint=Vector2.new(.5,.5)
        o.Position=UDim2.new(.5,0,.5,y)
        return o
    end
    local function show(o,id,animate)
        o.Text=names[id]
        o.TextColor3=palette[id]
        local old=o:FindFirstChild("Fan")
        if old then old:Destroy() end
        if id==1 then return end
        local fan=Instance.new("Frame",o)
        fan.ZIndex=o.ZIndex fan.Name="Fan" fan.BackgroundTransparency=1 fan.Size=UDim2.fromScale(1,1)
        local still=reduced or service.ReducedMotionEnabled or not animate
        for _,sign in {-1,1} do
            for i=0,id+1 do
                local angle=({0,18,29,37})[id]-10*i
                local feather=Instance.new("Frame",fan)
                feather.AnchorPoint=Vector2.new(.5,.5)
                feather.ZIndex=fan.ZIndex feather.BorderSizePixel=0
                feather.BackgroundColor3=i%3==0 and palette[id] or i%3==1 and ice or rgb(255,247,205)
                feather.Rotation=-sign*angle
                local function pose(k)
                    feather.Position=UDim2.new(.5,sign*(70+35*k*math.cos(math.rad(angle))),.5,-35*k*math.sin(math.rad(angle)))
                    feather.Size=px((60-6*i)*k,(5-i*.38)*k)
                end
                pose(still and .78 or 0)
                if not still then
                    task.delay(.05*i,function()
                        if not fan.Parent then return end
                        local tween=game:GetService("TweenService")
                        local function glide(k,duration)
                            local x,y=feather.Position,feather.Size
                            pose(k)
                            local goal={Position=feather.Position,Size=feather.Size}
                            feather.Position,feather.Size=x,y
                            tween:Create(feather,TweenInfo.new(duration),goal):Play()
                        end
                        glide(1,.36)
                        task.delay(.65,function() if fan.Parent then glide(.78,.32) end end)
                    end)
                end
            end
        end
    end
    local title=plate(host,-73)
    title.ZIndex=7
    local h,card,index,preview,wear,goal,header
    local function redraw()
        header.Text="Practice  •  "..h.status
        goal.Text=goals[index]
        wear.Text=not h.loaded and "Waiting" or index==h.wear and "Equipped" or h.owned[index] and "Equip" or "Locked"
    end
    local open
    local function browse(delta)
        index=(index-1+delta)%4+1
        show(preview,index,true)
        redraw()
    end
    open=text(host,"",0,0,294,44,ice,function()
        if card or not h then return end
        local compact=host.AbsoluteSize.Y<400 or host.AbsoluteSize.X<620
        local W=require(script.Parent.DuelWardrobe)
        local mask=W.box(host,"HonorsShield",navy,nil,function()end)
        mask.AutoButtonColor=false mask.ZIndex=19 mask.Size=UDim2.fromScale(1,1)
        mask.BackgroundTransparency=.28
        card=W.box(mask,"Crest",navy,gold)
        local border=W.border(card)
        if border then border(340,296,.21) end
        card.Size=px(340,296) card.Position=UDim2.fromScale(.5,.5)
        card.AnchorPoint=Vector2.new(.5,.5) card.BackgroundColor3=navy card.Active=true card.ZIndex=20
        header=text(card,"",25,24,290,32,gold)
        preview=plate(card,-43)
        goal=text(card,"",25,137,290,34,ice)
        local prev=text(card,"<",25,178,54,44,ice,function() browse(-1) end)
        wear=text(card,"",85,178,170,44,gold,function()
            if h.loaded and h.owned[index] and index~=h.wear then send("wearHonor",index) end
        end)
        local nxt=text(card,">",261,178,54,44,ice,function() browse(1) end)
        local close=text(card,"Back to results",25,227,290,44,ice,function()
            mask:Destroy() card=nil
            if UIS.PreferredInput==Enum.PreferredInput.Gamepad then service.SelectedObject=open end
        end)
        prev.NextSelectionRight=wear wear.NextSelectionLeft=prev
        wear.NextSelectionRight=nxt nxt.NextSelectionLeft=wear
        for _,b in {prev,wear,nxt} do b.NextSelectionDown=close b.NextSelectionUp=b end
        close.NextSelectionUp=wear close.NextSelectionDown=close
        prev.NextSelectionLeft=nxt nxt.NextSelectionRight=prev
        for _,child in card:GetChildren() do if child:IsA("GuiObject") then child.ZIndex=21 end end
        for _,button in {prev,wear,nxt,close,header,goal,preview} do
            button.Font=Enum.Font.Garamond
            button.TextSize=19
            button.TextStrokeTransparency=.5
        end
        if compact then
            header.BackgroundTransparency=1 header.UIStroke.Enabled=false
            goal.BackgroundTransparency=1 goal.UIStroke.Enabled=false
            goal.Font=Enum.Font.GothamMedium
            goal.TextSize=15 goal.TextColor3=ice
            preview.TextSize=22
            wear.BackgroundColor3=rgb(85,39,149)
            wear.UIStroke.Color=gold wear.UIStroke.Transparency=.08
            close.TextSize=17
        end
        index=h.wear browse(1)
        if UIS.PreferredInput==Enum.PreferredInput.Gamepad then service.SelectedObject=nxt end
    end)
    open.Position=UDim2.new(.5,-147,.5,96)
    open.ZIndex=7 open.Font=Enum.Font.Garamond open.TextSize=17
    retry.NextSelectionDown=open open.NextSelectionUp=retry
    return function(data)
        if not h or h.wear~=data.wear then show(title,data.wear,won) end
        h=data
        open.Text="Practice  "..h.count.."/3   •   Preview / Equip\n"..h.status
        if card then redraw() end
    end
end

-- Non-combat results release the cursor and provide an explicit exit.
local function resultMenu(host,initial,won)
    UIS.MouseBehavior=Enum.MouseBehavior.Default
    UIS.MouseIconEnabled=true
    leave.Visible=false
    local card,title,key=duelSheet(host,"DuelResult")
    local heading=title("DUEL COMPLETE",26,18,368,40,34)
    local hasHonors=initial.practice and initial.honors~=nil
    local detail=title("",28,hasHonors and 96 or 77,364,hasHonors and 75 or 86,20,ice)
    local y=hasHonors and 176 or 178
    local exit=key("Lobby now",274,y,124,52,function() send("leave") end,true)
    local retry,alt,vote,honors
    if initial.practice then
        retry=key(initial.lesson and "Retry course" or "Rematch",22,y,124,52,function() send("again") end,false)
        if not initial.lesson then
            alt=key("Redraft",148,y,124,52,function() send("retryPractice") end,false)
            retry.NextSelectionRight=alt alt.NextSelectionLeft=retry
            alt.NextSelectionRight=exit exit.NextSelectionLeft=alt
        else
            retry.NextSelectionRight=exit exit.NextSelectionLeft=retry
        end
        if hasHonors then honors=honorsPanel(card,retry,won) end
    elseif initial.series then
        vote=key("Request casual rematch",22,y,246,52,function()
            if state and state.canVote then send("setAgain",state.token) end
        end,false)
        vote.NextSelectionRight=exit exit.NextSelectionLeft=vote
    end
    padFocus(exit)
    return function(s)
        local verdict=s.winner==0 and "Draw" or s.winner==s.side and "Victory" or "Defeat"
        local time="Automatic lobby return in "..s.time.."s"
        if s.practice and s.drill then
            local d=s.drill
            local tip=d.blocks==0 and "Guard as the weapon lifts" or d.misses>0 and "Close the gap before striking" or "Punish immediately after a block"
            if s.lesson then
                verdict=s.lesson==7 and "Course complete" or "Course paused"
                tip=s.lesson==7 and "Try Duelist next" or lessons[s.lesson][1]
            end
            detail.Text=string.format("%s  •  %d blocks  •  %d finishers  •  %d misses\n%s\n%s",s.difficulty or "Practice",d.blocks,d.finishers,d.misses,tip,time)
            if honors and s.honors then honors(s.honors) end
        elseif s.series then
            verdict=if s.winner==0 then "Draw" elseif s.winner==s.side then "Set won" else "Set lost"
            detail.Text=verdict..(s.forfeit and " by forfeit" or "").."  •  You "..s.score.." Rival\n"..(s.ranked and "Ranked / "..s.duelStatus.settlement or "Casual").."\n"..time
            if vote then
                vote.Visible=s.canVote==true
                vote.Text=s.voted and "Waiting for opponent" or s.incoming and "Accept casual rematch" or "Request casual rematch"
            end
        else
            detail.Text="Level "..(P:GetAttribute("DuelLevel") or 1).."\n"..time
        end
        heading.Text=string.upper(verdict)
    end
end

local function searchPanel(host)
    local W=require(script.Parent.DuelWardrobe)
    local card=W.box(host,"OpponentSearch",navy,gold)
    card.AnchorPoint=Vector2.new(.5,0)
    card.Position=UDim2.new(.5,0,0,5)
    card.Size=px(390,78)
    local border=W.border(card)
    if border then border(390,78,.16) end
    local function line(y,height,size,color)
        local o=W.label(card,"",color,size,Enum.TextXAlignment.Center)
        o.Position=px(18,y) o.Size=px(254,height) o.ZIndex=8
        return o
    end
    buttons.search=line(10,31,24,gold)
    buttons.search.Font=Enum.Font.Garamond
    buttons.detail=line(41,23,16,ice)
    local cancel=W.box(card,"CancelSearch",rgb(78,39,139),gold,function()
        send("cancelSearch")
    end)
    cancel.Text="Cancel" cancel.Font=Enum.Font.Garamond cancel.TextColor3=gold
    cancel.TextSize=20 cancel.ZIndex=8 cancel.Selectable=true
    cancel.Position=px(278,17) cancel.Size=px(92,44)
    local function fit()
        local width=math.clamp(host.AbsoluteSize.X-8,280,390)
        card.Size=px(width,78)
        if border then border(width,78,.16) end
        buttons.search.Size=px(width-136,31)
        buttons.detail.Size=px(width-136,23)
        cancel.Position=px(width-112,17)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
end

-- The duel has its own inventory. Preserve whatever the experience enabled before entry.
local backpackWasEnabled
local function duelBackpack(inside)
    local starter=game:GetService("StarterGui")
    local kind=Enum.CoreGuiType.Backpack
    if inside and backpackWasEnabled==nil then
        local ok,on=pcall(starter.GetCoreGuiEnabled,starter,kind)
        if ok and on and pcall(starter.SetCoreGuiEnabled,starter,kind,false) then backpackWasEnabled=true end
    elseif not inside and backpackWasEnabled then
        if pcall(starter.SetCoreGuiEnabled,starter,kind,true) then backpackWasEnabled=nil end
    end
end
script.Destroying:Connect(function() duelBackpack(false) end)

local function refresh(s,notice)
    if notice then
        local msg=text(gui,notice,0,0,300,48,gold)
        msg.Position=UDim2.new(.5,-150,0,8)
        game:GetService("Debris"):AddItem(msg,4)
    end
    roundToken=s and s.phase=="fight" and s.token or nil
    state=s
    local nextPhase=s and s.phase or nil
    if nextPhase~=phase then
        local celebrate=nextPhase=="ended" and phase=="fight" and s.winner==s.side and s.winner~=0
        clear(nextPhase=="ended" and phase=="fight")
        if celebrate and scene and script:GetAttribute("SkipDuelVictory")~=true then
            local arena=scene
            task.defer(function()
                if not arena.Parent then return end
                local play=require(script.Parent.DuelVictory)
                local cue=play(Map.offset+V(0,13,0),"Sunthread",nil,reduced or game:GetService("GuiService").ReducedMotionEnabled)
                if cue and arena.Parent then cue.Parent=arena end
            end)
        end
        phase=nextPhase
        duelBackpack(phase~=nil and phase~="queue")
        leave.Visible=phase~=nil and phase~="queue"
        local base=G:FindFirstChild("Frostbound")
        if base then base.Enabled=not phase or phase=="queue" end
        join.Visible=false
        if not phase then return end
        screen=Instance.new("Frame",gui) screen.Size=UDim2.fromScale(1,1) screen.BackgroundTransparency=1
        if phase=="queue" then searchPanel(screen)
        elseif phase=="draft" then draft=Draft(screen,send)
        elseif phase=="fight" then
            battle()
            buttons.openBag=toggle
            buttons.bag=text(screen,"[B]  Bag",0,49,88,36,gold,toggle)
            buttons.bag.Position=UDim2.new(1,-98,0,49)
            if buttons.pad then
                buttons.bag.Text="Bag"
                buttons.bag.ZIndex=13
                buttons.touchLayout()
            end
            buttons.loot=text(screen,"",0,0,140,44,gold,pickup)
            buttons.loot.Position=UDim2.new(.5,-90,1,-148)
        elseif phase=="ended" then
            buttons.updateResult=resultMenu(screen,s,celebrate)
        else
            buttons.info=text(screen,"",0,0,350,76,gold)
            buttons.info.Position=UDim2.new(.5,-175,.5,-38)
        end
    end
    if not phase then return end
    if (phase=="draft" and not s.editor) or phase=="fight" then loadRoster(s) end
    if phase=="draft" then
        local framed=draft(s)
        leave.Visible=not s.editor and not framed
        return
    end
    if phase=="queue" then
        local elapsed=s.searchElapsed or 0
        local mode=s.ranked and "Ranked" or s.series and "Friendly • Best of 3" or "Friendly"
        buttons.search.Text=string.format("%s    %d:%02d",mode,math.floor(elapsed/60),elapsed%60)
        buttons.detail.Text=s.confirming and "Confirming match…" or "Looking for another player"
        return
    end
    if phase=="ready" then
        if s.ranked then
            buttons.info.Size=UDim2.new(.94,0,0,84)
            buttons.info.Position=UDim2.new(.03,0,.5,-42)
            buttons.info.Text="Ranked  ·  1v1  ·  Three heroes each  /  "..s.time.."\n150s limit  ·  Timeout draws"
            return
        end
        local last=if not s.previous then "Best of three" elseif s.previous==0 then "Round drawn" elseif s.previous==s.side then "Round won" else "Round lost"
        buttons.info.Size=UDim2.new(.94,0,0,84)
        buttons.info.Position=UDim2.new(.03,0,.5,-42)
        buttons.info.Text=last.."    •    You  "..s.score.."  Rival\nRound "..s.round.."   /   "..(s.round==2 and "Reversed ends" or "Home ends").."   /   "..s.time.."\n150s limit   •   Timeout draws"
        return
    end
    if phase=="ended" then
        if buttons.updateResult then buttons.updateResult(s) end
        return
    end
    local team=s.teams[s.side]
    local active=team.heroes[team.active]
    local enemy=s.teams[3-s.side]
    local rival=enemy.heroes[enemy.active]
    syncActors(s.fighters,os.clock())
    if s.series then
        if not buttons.score then
            buttons.score=text(screen,"",0,0,200,22,gold)
            buttons.score.AnchorPoint=Vector2.new(.5,0)
        end
        local o=buttons.score
        o.Position=buttons.status.Position+px(0,52)
        if buttons.pad then o.TextSize=17 o.Size=px(202,24) end
        buttons.combo.Position=UDim2.new(.5,-116,0,math.max(buttons.status.Position.Y.Offset+74,math.floor(screen.AbsoluteSize.Y*.28)))
        o.Text=buttons.pad and string.format("R%d   %s   %d:%02d",s.round,s.score,math.floor(s.clock/60),s.clock%60) or "R"..s.round.."   •   You "..s.score.." Rival   •   "..s.clock.."s"
    end
    if s.lesson and lessons[s.lesson] then
        if not buttons.lesson then
            local o=text(screen,"",0,0,280,25,gold)
            fitLine(o,14) o.AnchorPoint=Vector2.new(.5,0)
            buttons.lesson=o
            buttons.bag.Visible=false
        end
        local mode=UIS.PreferredInput
        local item=lessons[s.lesson]
        local hint=item[mode==Enum.PreferredInput.Gamepad and 4 or mode==Enum.PreferredInput.Touch and 3 or 2]
        local o=buttons.lesson
        local status=buttons.status
        o.Size=UDim2.new(0,status.Size.X.Offset,0,25)
        o.Position=status.Position+px(0,52)
        -- Keep the course cue in the header and move hit feedback below it.
        buttons.combo.Position=UDim2.new(.5,-116,0,math.max(status.Position.Y.Offset+75,math.floor(screen.AbsoluteSize.Y*.28)))
        o.Text=string.format("%d/6   %s   •   %s",s.lesson,item[1],hint)
    end
    local me=s.fighters[s.slot]
    local alert
    for _,other in s.fighters do
        if not other.out and other.threat==s.slot and other.wind and (not alert or other.wind<alert.wind) then alert=other end
    end
    local cue=buttons.rhythm
    local message
    if not me.out then
        if me.guarding then message="GUARDING"
        elseif active.charging then
            local percent=math.floor(100*active.charging+.0001)
            local tier=active.razorTier
            message=if tier then string.format("%d%%  •  %s",percent,tier>0 and tier.."× Razor Edge" or "Hold to 25%")
                else string.format("POWER  %d%%",percent)
        elseif active.code=="HC08" and me.wind then message="DRAW"
        elseif active.code=="HC08" and me.recovery>0 then message=me.missed and "MISS" or "RELEASE"
        elseif alert and not me.wind and me.recovery<=0 then
            message=alert.melee and (s.guard>0 and "MELEE  /  EVADE" or "GUARD  /  DODGE") or "SHOT  /  SIDESTEP"
        elseif me.wind then
            message=not me.melee and "DRAW" or ({"CUT  I","RETURN  II","FINISH  III"})[me.beat]
        elseif me.recovery>0 then message=me.missed and "MISS  /  RECOVER" or "RECOVER"
        elseif rival and s.fighters[s.target] and s.fighters[s.target].missed and s.fighters[s.target].recovery>0 then message="OPEN  /  STRIKE"
        elseif active.attackCd>0 then message=string.format("READY IN %.1f",active.attackCd)
        end
    end
    cue.Visible=message~=nil
    local charging=active.charging~=nil
    buttons.chargeMeter.Visible=charging and active.razorMax~=nil
    if message then
        cue.Text=message cue.TextColor3=alert and rgb(255,171,115) or ice
        local wind=alert and alert.wind or me.wind
        buttons.trace.Visible=charging or wind~=nil and not reduced and not game:GetService("GuiService").ReducedMotionEnabled
        buttons.trace.AnchorPoint=Vector2.new(charging and 0 or .5,0)
        buttons.trace.Position=UDim2.new(charging and 0 or .5,0,1,charging and 2 or 1)
        buttons.trace.ZIndex=buttons.chargeMeter.ZIndex+1
        buttons.trace.BackgroundColor3=charging and ((active.razorTier or 0)>0 and gold or ice) or cue.TextColor3
        buttons.trace.Size=px(180*(active.charging or math.clamp(1-(wind or 0)/.5,0,1)),3)
    end
    local label=active.name
    local function roster(t)
        local cells={}
        for i,u in t.heroes do
            cells[i]=if u.hp<=0 then "×" elseif i==t.active then "◆" else "◇"
        end
        return table.concat(cells," ")
    end
    buttons.clock.Visible=not s.series and not s.lesson
    buttons.clock.Position=buttons.status.Position+px(0,52)
    buttons.clock.Text=string.format("1v1   ·   %d:%02d",math.floor(s.elapsed/60),s.elapsed%60)
    local function bindLife(key,owner,squad,hero,side)
        local line=buttons[key]
        line.Text=string.format("%s %d/3  %s  %s  %d / %d",owner,s.remaining[side],roster(squad),hero.name,math.max(0,hero.hp),hero.maxHp)
        if buttons.pad and buttons.status.Size.X.Offset<270 then
            line.Text=string.format("%s %d/3  %s  %d/%d",owner,s.remaining[side],hero.name,math.max(0,hero.hp),hero.maxHp)
        end
        if line:GetAttribute("Portrait")~=hero.code then
            line:SetAttribute("Portrait",hero.code)
            local slot=buttons[key.."Portrait"]
            slot:ClearAllChildren()
            require(script.Parent.Icons).draw(slot,"hero",hero.code,0,0,20,20)
        end
    end
    bindLife("enemyLine","Rival",enemy,rival,3-s.side)
    bindLife("heroLine","You",team,active,s.side)
    buttons.enemyLineBar.Size=UDim2.new(math.clamp(rival.hp/math.max(1,rival.maxHp),0,1),0,0,3)
    buttons.heroLineBar.Size=UDim2.new(math.clamp(active.hp/math.max(1,active.maxHp),0,1),0,0,3)
    if buttons.pad then
        buttons.attackKey.Text=active.attackCd>0 and string.format("%.1f",math.ceil(active.attackCd*10)/10) or "Attack"
        buttons.attackKey.BackgroundColor3=active.attackCd>0 and navy or rgb(104,65,18)
    end
    local rows={"SQUADS    •    ◆ ACTIVE   × OUT"}
    for _,squad in {team,enemy} do
        for i,h in squad.heroes do
            table.insert(rows,(h.hp<=0 and "× " or i==squad.active and "◆ " or "◇ ")..h.name)
        end
    end
    for i,score in s.scores or {} do table.insert(rows,string.format("%s %s    %d    %d",score.side==s.side and "+" or "–",s.roster[i]:sub(1,12),score.k,score.points)) end
    if buttons.pad then
        table.insert(rows,1,string.format("%s  •  %d MP",label,active.mp))
        table.insert(rows,2,string.format("%s %d/3  •  You %d/3",rival.name,s.remaining[3-s.side],s.remaining[s.side]))
    end
    buttons.board.Size=px(buttons.pad and 236 or 190,math.min(screen.AbsoluteSize.Y-100,18*#rows+8))
    buttons.board.TextScaled=true
    buttons.board.Text=table.concat(rows,"\n")
    local alt=active.skills[active.secondarySlot]
    local action=active.razorMax and "Hold Razor Edge" or alt and alt.name or "Hold power"
    if alt and alt.cd>0 then action..=string.format(" %.1fs",alt.cd) end
    local pad=UIS.PreferredInput==Enum.PreferredInput.Gamepad
    buttons.hints.Text=pad and ("RT Attack   LT "..action.."   LB Guard   B Dash")
        or string.format("1–3 Tag   RMB %s   G %.1f   C %.1f   V View",action,s.guard,s.dash)
    buttons.hints.Visible=not buttons.pad and not s.lesson
    if os.clock()>(buttons.comboUntil or 0) then buttons.combo.Visible=false end
    if buttons.guard then
        buttons.guard.Text=s.guard>0 and string.format("Guard\n%.1f",math.ceil(s.guard*10)/10) or "Guard"
        buttons.step.Text=s.dash>0 and string.format("Dash\n%.1f",math.ceil(s.dash*10)/10) or "Dash"
        buttons.mobileUpdate(team)
    end
    combatSounds.sync(s)
    buttons.updateHero(active)
    syncCover(s.broken)
    items(active) inventory() updateDrops()
    -- Sample moving sockets after the pose pass. Preserve the original release timestamp.
    for _,cue in s.cues or {} do
        buttons.casts=buttons.casts or {}
        if #buttons.casts<6 then table.insert(buttons.casts,cue) end
    end
    for _,e in s.fx or {} do
        if e.pos and e.target and not e.cover and e.kind~="contact" and e.kind~="assist" and e.kind~="dash" then
            buttons.pendingFX=buttons.pendingFX or {}
            if #buttons.pendingFX<40 then
                table.insert(buttons.pendingFX,{event=e,stamp=os.clock()})
            else effect(e) end
        else effect(e) end
    end
end
local keys=Enum.KeyCode
local skills={[keys.Q]=1,[keys.E]=2,[keys.R]=3,[keys.T]=4,[keys.Y]=5,[keys.U]=6}
local slots={[keys.One]=1,[keys.Two]=2,[keys.Three]=3,[keys.Four]=4,[keys.Five]=5,[keys.Six]=6}
local function held(k) return UIS:IsKeyDown(k) and 1 or 0 end
UIS.InputBegan:Connect(function(i,busy)
    if phase~="fight" or busy or UIS:GetFocusedTextBox() then return end
    local k=i.KeyCode
    if bagOpen then
        if k==keys.B or k==keys.Escape or k==keys.ButtonB then toggle() end
        return
    end
    if k==keys.DPadLeft or k==keys.DPadRight then
        local team=state.teams[state.side]
        for j=1,2 do
            local index=(team.active-1+(k==keys.DPadLeft and -j or j))%3+1
            if team.heroes[index].hp>0 then send("swap",index) break end
        end
        return
    end
    if k==keys.ButtonL1 then send("guard",aim) return end
    if k==keys.ButtonB then send("dash",aim) return end
    if k==keys.ButtonR2 then buttons.trigger=true send("attack",aim) attack=os.clock() return end
    if state.lesson and (k==keys.B or i.UserInputType==Enum.UserInputType.MouseButton2) then return end
    local hero=activeFighter()
    if k==keys.ButtonL2 or (i.UserInputType==Enum.UserInputType.MouseButton2 and held(keys.LeftAlt)==0)
        or (hero and hero.razorMax and skills[k]==hero.secondarySlot) then
        startSecondary(i)
    elseif k==keys.M then reduced=not reduced
    elseif k==keys.V then firstPerson=not firstPerson
    elseif k==keys.G and not bagOpen then send("guard",aim)
    elseif k==keys.C then send("dash",aim)
    elseif k==keys.B then toggle()
    elseif k==keys.F then pickup()
    elseif k==keys.Space then send("jump")
    elseif skills[k] then fireSlot(skills[k])
    elseif slots[k] then
        if held(keys.LeftShift)>0 then send("use",slots[k]) elseif slots[k]<=3 then send("swap",slots[k]) end
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 and not bagOpen and not heldAt and held(keys.LeftAlt)==0 then fire=true send("attack",aim) attack=os.clock() end
end)
UIS.InputEnded:Connect(function(i)
    if i.KeyCode==keys.ButtonR2 then buttons.trigger=false end
    if i.UserInputType==Enum.UserInputType.MouseButton1 then fire=false end
    finishSecondary(i)
end)
UIS.WindowFocusReleased:Connect(function()
    if phase=="fight" then buttons.trigger=false resetTouch() send("move",0,0) lastDir=V() end
    fire=false
    if heldAt then heldAt=nil send("cancel") end
end)
UIS.InputEnded:Connect(function(i)
    if i==buttons.walkFinger then
        buttons.walkFinger=nil touchDir=V()
        buttons.pad.Stick.Thumb.Position=UDim2.fromScale(.5,.5)
    end
    if i==buttons.fireFinger then buttons.fireFinger=nil end
end)
UIS.InputChanged:Connect(function(i,busy)
    if i==buttons.walkFinger then buttons.stick(i) return end
    if i==buttons.fireFinger then return end
    if phase=="fight" and not busy and not bagOpen and i.UserInputType==Enum.UserInputType.Touch then
        yaw-=i.Delta.X*.005 pitch=math.clamp(pitch-i.Delta.Y*.005,-1.1,.84)
    end
end)
local function transmitMove(dir,now)
    local age=now-lastMove
    local moving=dir.Magnitude>.001
    if moving~=(lastDir.Magnitude>.001) or moving and
        (age>=.085 or age>=.032 and (dir-lastDir).Magnitude>.08) then
        send("move",dir.X,dir.Z)
        stats.moves+=1
        lastDir=dir lastMove=now
    end
end
RS:BindToRenderStep("TagCamera",Enum.RenderPriority.Camera.Value+4,function(dt)
    local started=diag and os.clock()
    if phase=="draft" or phase=="fight" then FieldArt.render(os.clock()) end
    if phase~="fight" then return end
    local s=state
    local camera=workspace.CurrentCamera
    local padMove=V(0,0,0)
    if UIS.PreferredInput==Enum.PreferredInput.Gamepad and not bagOpen and not UIS:GetFocusedTextBox() and not game:GetService("GuiService").MenuIsOpen then
        for _,axis in UIS:GetGamepadState(Enum.UserInputType.Gamepad1) do
            local p=axis.Position
            if p.Magnitude<.17 then continue end
            if axis.KeyCode==keys.Thumbstick1 then padMove=V(p.X,0,-p.Y)
            elseif axis.KeyCode==keys.Thumbstick2 then
                yaw-=p.X*dt*2.75 pitch=math.clamp(pitch+p.Y*dt*1.9,-1.1,.84)
            end
        end
    else buttons.trigger=false end
    local free=bagOpen or buttons.pad~=nil or (UIS.TouchEnabled and not UIS.MouseEnabled) or UIS:GetFocusedTextBox()~=nil or held(keys.LeftAlt)>0 or game:GetService("GuiService").MenuIsOpen
    UIS.MouseBehavior=free and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
    UIS.MouseIconEnabled=free
    if not free then
        local delta=UIS:GetMouseDelta()*(1-.52*zoomBlend)
        yaw-=delta.X*.0036 pitch=math.clamp(pitch-delta.Y*.0036,-1.1,.84)
    end
    local now=os.clock()
    Quill.step(now)
    DuelArt.duelRender(now)
    for i,h in s.fighters do renderHero(i,h,dt,now) end
    if buttons.casts then
        for _,cue in buttons.casts do castSeal(cue) end
        buttons.casts=nil
    end
    if buttons.pendingFX then
        for _,job in buttons.pendingFX do
            local e=job.event
            if e.flight then e.flight=math.max(.025,e.flight-math.max(0,now-job.stamp)) end
            effect(e)
        end
        buttons.pendingFX=nil
    end
    local mine=actors[s.slot]
    if not mine then
        for i,h in s.fighters do
            if h.side==s.side and actors[i] then mine=actors[i] break end
        end
    end
    if not mine then return end
    local team=s.teams[s.side]
    local hero=team.heroes[team.active]
    if heldAt and (hero.code~=chargeCode or now-heldAt>5.95 or bagOpen or UIS:GetFocusedTextBox()
        or game:GetService("GuiService").MenuIsOpen or (not hero.charging and now-heldAt>.65)) then
        heldAt,buttons.powerInput=nil,nil
        send("cancel")
    end
    local charge=hero.charging or 0
    zoomBlend+=((heldAt and not hero.melee and 1 or 0)-zoomBlend)*(1-math.exp(-14*dt))
    local basis=R(0,yaw,0)
    local look=basis*R(pitch,0,0)
    if currentCode~=hero.code then
        shoulder=hero.code=="HC08" and -1 or 1
        currentCode=hero.code
        firstPerson=viewChoice[currentCode]==true
        boom=1
    end
    viewChoice[currentCode]=firstPerson
    local eye=mine.pos+V(0,if firstPerson then 4.7 else 3.85,0)
    local arm=look:VectorToWorldSpace(V(3.4*shoulder,2.5,13))
    local zoom=Map.cameraFraction(eye,arm,s.broken)
    if not firstPerson and zoom<.46 then
        local other=look:VectorToWorldSpace(V(-3.4*shoulder,2.5,13))
        local clearance=Map.cameraFraction(eye,other,s.broken)
        if clearance>zoom+.24 then
            shoulder=-shoulder
            arm,zoom=other,clearance
            boom=math.min(boom,clearance)
        end
    end
    if firstPerson then zoom=0 end
    boom=math.min(zoom,boom+(zoom-boom)*(1-math.exp(-11*dt)))
    local from=eye+arm*boom
    local fade=firstPerson and 1 or 0
    if not firstPerson and boom<.62 then
        -- Sweep the entire raised arm. A clear centre ray alone can clip the near plane.
        local blend=math.clamp((.62-boom)/.46,0,1)
        local raised=arm*boom+V(0,6.8*blend,0)
        local candidate=raised*Map.cameraFraction(eye,raised,s.broken)
        if candidate.Magnitude<5 then
            local overhead=V(0,7,0)
            -- A disk can touch a rounded corner while inside its padded AABB.
            if Map.clear(eye,eye+overhead,s.broken) then candidate=overhead end
        end
        from=eye+candidate
        local correction=math.clamp(math.atan2(candidate.Y-arm.Y*boom,10),0,.51)
        look=basis*R(math.max(-1.15,pitch-correction),0,0)
    end
    if mine.selfFade~=fade then
        mine.selfFade=fade
        if mine.arrival then mine.model.PrimaryPart:FindFirstChildOfClass("BillboardGui").Enabled=fade==0 end
        if fade>0 then Cadence.hide(mine) end
        if not mine.fadeParts then
            mine.fadeParts={}
            for _,part in mine.model:GetDescendants() do
                if part:IsA("BasePart") then table.insert(mine.fadeParts,part) end
            end
        end
        for _,part in mine.fadeParts do part.LocalTransparencyModifier=fade end
    end
    camera.CameraType=Enum.CameraType.Scriptable camera.FieldOfView=(if firstPerson then 78 elseif hero.melee then 76 else 72)-(hero.code=="HC08" and 16 or 33)*zoomBlend
    camera.CFrame=F(from+Map.offset)*look camera.Focus=F(eye+Map.offset)
    if actors[s.slot] then sightDraw(actors[s.slot],s.fighters[s.slot],now) end
    local viewport=camera.ViewportSize
    local inset2=game:GetService("GuiService"):GetGuiInset()
    for i,other in s.fighters do
        local actor=actors[i]
        if i==s.slot or not actor then continue end
        if not actor.nameplate then
            actor.nameplate=text(screen,"",0,0,144,23,other.side==s.side and ice or rgb(255,110,115))
            actor.nameplate.AnchorPoint=Vector2.new(.5,1)
            actor.nameplate.BackgroundTransparency=.29
            actor.nameplate.TextSize=12
            if buttons.pad then fitLine(actor.nameplate,12) end
            actor.model.Destroying:Once(function() actor.nameplate:Destroy() end)
        end
        local point=actor.pos+V(0,6.3,0)
        local pos,on=camera:WorldToViewportPoint(Map.offset+point)
        actor.nameplate.Visible=actor.code==other.code and on and pos.Z<104 and pos.Y>110 and Map.clear(mine.pos+V(0,2.4,0),actor.pos+V(0,2.4,0),s.broken) and Map.clear(from,actor.pos+V(0,3.8,0),s.broken)
        if buttons.pad and actor.nameplate.Visible then
            local x,y=pos.X-inset2.X,pos.Y-inset2.Y
            local top=buttons.status.Position.Y.Offset
            local statusX=buttons.status.Position.X.Offset
            local overStatus=y>top and y<top+67 and math.abs(x-statusX)<buttons.status.Size.X.Offset/2+72
            local overActions=y<33+2*leave.Size.Y.Offset and x+72>screen.AbsoluteSize.X+leave.Position.X.Offset and x-72<screen.AbsoluteSize.X+leave.Position.X.Offset+leave.Size.X.Offset
            actor.nameplate.Visible=not (overStatus or overActions)
        end
        if actor.nameplate.Visible then
            actor.nameplate.Position=px(pos.X-inset2.X,pos.Y-inset2.Y)
            if actor.labelSample~=other then
                actor.labelSample=other
                actor.nameplate.Text=other.wind and (other.melee and (other.beat==3 and "FINISHER" or "WINDUP") or "DRAW") or other.guarding and "GUARD" or string.format("%s  %s   %d%%",other.side==s.side and "+" or "◆",other.name,math.clamp(math.floor(100*other.hp/math.max(1,other.maxHp)),0,100))
            end
        end
    end

    local target=s.teams[3-s.side]
    local opponent=(actors[s.target] and actors[s.target].pos or target.heroes[target.active].pos)+V(0,2.4,0)
    local origin=mine.pos+V(0,2.4,0)
    local alignment=-1
    for i,h in s.fighters do
        if h.side==s.side or h.out or not actors[i] then continue end
        local point=actors[i].pos+V(0,2.4,0)
        local dot=(point-from).Unit:Dot(look.LookVector)
        if dot>alignment and Map.clear(origin,point,s.broken) then
            alignment=dot opponent=point
        end
    end
    local depth=math.max((origin-from):Dot(look.LookVector)+3,(opponent-from):Dot(look.LookVector))
    aim=(from+look.LookVector*depth-origin).Unit
    local inset=inset2
    reticle.Position=px(camera.ViewportSize.X*.5-inset.X,camera.ViewportSize.Y*.5-inset.Y)
    local delta=opponent-origin
    local onTarget=delta.Magnitude<.1 or aim:Dot(delta.Unit)>=math.cos(math.rad(if hero.melee then 28 else 1.6)+math.atan2(2.35,delta.Magnitude))
    local clear=Map.clear(origin,opponent,s.broken)
    reticle.TextColor3=if charge>=1 then gold elseif onTarget and clear and delta.Magnitude<=hero.range then Color3.fromRGB(255,90,65) else Color3.new(1,1,1)
    reticle.TextSize=if heldAt then 21 else 28
    buttons.zoom.Scale=1
    buttons.rhythm.Position=buttons.status.Position+px(-90,76)
    buttons.combo.Position=buttons.status.Position+px(-116,buttons.pad and 76 or 101)
    buttons.combo.Size=px(232,buttons.pad and 24 or 30)
    if buttons.pad and buttons.combo.Visible then
        if hero.charging then buttons.combo.Visible=false else buttons.rhythm.Visible=false end
    end
    do
        local d=V(held(keys.D)-held(keys.A),0,held(keys.S)-held(keys.W))+touchDir+padMove
        if UIS:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then d=V() fire=false end
        local dir=basis:VectorToWorldSpace(d/math.max(1,d.Magnitude))
        transmitMove(dir,now)
    end
    if buttons.pad and game:GetService("GuiService").MenuIsOpen then resetTouch() end
    if not heldAt and (buttons.trigger or (fire and not free) or (buttons.fireFinger and not bagOpen)) and now-attack>.12 then send("attack",aim) attack=now end
    if started then
        stats.frames+=1
        stats.max=math.max(stats.max,(os.clock()-started)*1000)
        if stats.frames%300==0 then
            print("Duel client | last 300 frames max ms",stats.max,"cumulative builds / failed upgrades / promoted / moves / pool peak / skipped",
                stats.builds,stats.retries,stats.promoted,stats.moves,stats.peak,stats.skipped)
            stats.max=0
        end
    end
end)
Event.OnClientEvent:Connect(refresh)
return {
    active=function() return phase~=nil and phase~="queue" end,
    talk=talk,lobby=function(show,s,transmit) updateGate(show and not phase,s,transmit) end
}

