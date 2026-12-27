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
local function send(...) Event:FireServer(...) end
local gui=Instance.new("ScreenGui")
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
local reduced=false
local aim=V(1,0,0)
local function gem(parent,size,c,frame,shape)
    local p=Instance.new("Part") p.Anchored=true p.CastShadow=false
    p.CanTouch=false p.CanQuery=false p.CanCollide=false p.Material=Enum.Material.Neon
    p.Color=c p.Size=size p.CFrame=frame p.Shape=shape or Enum.PartType.Ball p.Parent=parent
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
local function spawnHero(slot,h)
    local side=h.side
    local old=actors[slot]
    local m,view,rig,size,center,detail=Pieces.preview(screen,h.code,side,false,true)
    if not m then return end
    m.Parent=scene view:Destroy()
    if old then old.model:Destroy() end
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
    actors[slot]=a
    if false and slot~=state.slot then
        local anchor=m:FindFirstChildWhichIsA("BasePart",true)
        if anchor then
            local tag=Instance.new("BillboardGui",anchor)
            tag.Size=px(140,23) tag.StudsOffsetWorldSpace=V(0,5,0) tag.MaxDistance=95
            text(tag,(side==state.side and "ALLY  " or "FOE  ")..h.playerName,0,0,140,23,side==state.side and ice or gold)
        end
    end
    if old and old.code==h.code then a.birth=old.birth a.pos=old.pos
    else shift(Map.offset+h.pos,side==1 and gold or ice) end
end
local function renderHero(side,h,dt,now)
    local a=actors[side]
    if not a then return end
    if a.sample~=h then
        a.start=a.pos a.sample=h a.since=now
        if (h.pos-a.pos).Magnitude>13 then a.start=h.pos end
    end
    a.pos=a.start:Lerp(h.pos,math.min(1,(now-a.since+dt)/.1))
    local dir=side==state.slot and aim or h.facing
    if dir and dir.Magnitude>.01 then
        local turn=math.atan2(-dir.X,-dir.Z)-a.yaw
        a.yaw+=math.atan2(math.sin(turn),math.cos(turn))*(1-math.exp(-24*dt))
    end
    local intro=(reduced or game:GetService("GuiService").ReducedMotionEnabled) and 0 or math.max(0,1-(now-a.birth)/.36)
    local base=F(Map.offset+a.pos+V(0,a.base+intro*1.2,0))*R(0,a.yaw+intro^2*math.pi*2,0)
    local r=a.motion
    if not r then a.model:PivotTo(base) return end
    if r.strike~=h.strike then r.strike=h.strike Motion.duelStrike(r,now) end
    r.from=r.now r.to=base r.runTarget=1 r.motionActive=true
    local body=Motion.advance(r,now) or base
    if h.charging then r.engage=1 r.wind=.3+.7*h.charging r.drive=0 r.follow=0 end
    a.model:PivotTo(body)
    Motion.pose(r,body)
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
local function bladeArc(start,finish,color)
    local d=finish-start
    local dir=V(d.X,0,d.Z)
    if dir.Magnitude<.05 then return end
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
local function contactDust(target,c)
    local ground=Map.ground(target,state.broken)
    if math.abs(target.Y-ground.Y)>1.7 then return end
    local center=F(Map.offset+ground+V(0,.12,0))
    for i=1,9 do
        local axis=center*R(0,i*math.pi*2/9,0)
        local p=gem(scene,V(.16,.09,.9),c,axis*F(0,0,-.85),Enum.PartType.Block)
        p.Transparency=.25
        game:GetService("TweenService"):Create(p,TweenInfo.new(.26),{
            CFrame=axis*F(0,.03,-2.8-i%3*.29),Size=V(.04,.04,.24),Transparency=1}):Play()
        game.Debris:AddItem(p,.3)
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
local function effect(e)
    if e.kind=="guard" or e.kind=="blocked" then
        local hit=e.kind=="blocked"
        if e.source==state.slot then heldAt=nil chargeCode=nil end
        local at=Map.offset+e.pos+V(0,2.7,0)
        local frame=CFrame.lookAt(at,at+e.dir)
        for i=-4,4 do
            local arc=frame*R(0,i*.23,0)*F(0,0,-3)
            local shard=gem(scene,V(.63,4-math.abs(i)*.45,.08),hit and gold or ice,arc,Enum.PartType.Block)
            shard.Transparency=hit and .36 or .74
            game:GetService("TweenService"):Create(shard,TweenInfo.new(hit and .24 or .55),
                {Transparency=1,Size=V(.58,.2,.06)}):Play()
            game.Debris:AddItem(shard,.56)
        end
        if hit and e.source==state.slot then
            lensCue(ice)
            buttons.combo.Text="BLOCKED  /  STRIKE BACK" buttons.combo.TextColor3=gold
            buttons.combo.Visible=true buttons.comboUntil=os.clock()+.6
        end
        return
    end
    if e.kind=="assist" or e.kind=="dash" then
        local start=Map.offset+e.pos
        local finish=Map.offset+e.target
        local col=e.side==1 and gold or ice
        if e.kind=="assist" then
            shift(start,col)
            local model,view,_,bounds=Pieces.preview(screen,e.code,e.side,false,true)
            if model then
                model.Parent=scene view:Destroy() model:ScaleTo(5.85/math.max(1,bounds.Y))
                model:PivotTo(CFrame.lookAt(start,finish))
                game.Debris:AddItem(model,.42)
            end
            DuelArt.duelFlash(scene,"bolt",start+V(0,3,0),finish+V(0,2.4,0),col,.27)
        elseif (finish-start).Magnitude>.05 then
            for i=1,5 do
                local p=gem(scene,V(.08,.08,(finish-start).Magnitude),col,CFrame.lookAt((start+finish)/2,finish)*F((i-3)*.45,1+i*.44,0),Enum.PartType.Block)
                game:GetService("TweenService"):Create(p,TweenInfo.new(.17),{Transparency=1}):Play()
                game.Debris:AddItem(p,.19)
            end
        end
        return
    end
    if e.kind=="contact" then
        local c=(e.critical or e.counter) and gold or Color3.fromRGB(255,232,182)
        contactDust(e.target,c)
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
            local shard=gem(scene,V(.09,.7,.09),c,ray*F(0,.6,0),Enum.PartType.Block)
            tween:Create(shard,TweenInfo.new(.18+i%3*.025),{
                CFrame=ray*F(0,diameter*(.57+i%3*.13),0),
                Size=V(.05,.15,.05),Transparency=1
            }):Play()
            game.Debris:AddItem(shard,.26)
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
                    tickMark.Size=px(e.critical and 10 or 7,2)
                    tickMark.Rotation=angle tickMark.BorderSizePixel=0
                    tickMark.BackgroundColor3=c tickMark.ZIndex=reticle.ZIndex+1
                    tickMark.Position=UDim2.new(.5,dx*12,.5,dy*12)
                    tween:Create(tickMark,TweenInfo.new(.18),{
                        Position=UDim2.new(.5,dx*20,.5,dy*20),BackgroundTransparency=1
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
            buttons.combo.Text=e.ko and ("KNOCKOUT   /   "..e.name) or e.counter and "COUNTER HIT" or e.chain.." HIT"..(e.chain==1 and "" or "S")
            buttons.combo.TextColor3=e.ko and gold or ice
            buttons.comboUntil=os.clock()+(e.ko and 1.65 or .83)
        end
        return
    end



    if e.cover then
        DuelArt.duelFlash(scene,e.kind,Map.offset+e.pos,Map.offset+e.target,e.side==1 and gold or ice,.12)
        local wall=ramparts[e.cover]
        local face=wall and wall:FindFirstChild("Cover")
        if face then face.Color=if e.hits==1 then rgb(113,104,132) else rgb(83,66,93) end
        return
    end
    if colors[e.kind] then shift(Map.offset+e.pos,colors[e.kind]) return end
    if not e.pos or not e.target then return end
    if e.kind=="melee" then
        -- Preserve distinct horizontal positions even when both heroes are within four studs.
        local function raised(point)
            local height,best=0,4
            for _,actor in actors do
                local distance=(V(actor.pos.X,0,actor.pos.Z)-point).Magnitude
                if distance<best then height,best=actor.pos.Y,distance end
            end
            return Map.offset+point+V(0,height+2.7,0)
        end
        bladeArc(raised(e.pos),raised(e.target),e.side==1 and gold or ice)
        return
    end
    local start=Map.offset+e.pos+V(0,3,0)
    local finish=Map.offset+e.target+V(0,3,0)
    for _,a in actors do
        local at=Map.offset+a.pos+V(0,3,0)
        if (V(a.pos.X,0,a.pos.Z)-e.pos).Magnitude<4 then start=at end
        if (V(a.pos.X,0,a.pos.Z)-e.target).Magnitude<4 then finish=at end
    end
    DuelArt.duelFlash(scene,e.kind,start,finish,e.side==1 and gold or ice,e.flight)
end
local function fireSlot(i) send("cast",i,aim) end
local touchDir=Vector3.zero

local function duelConsole(bar,teamId)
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
local function nameOf(code)
	local obj = C.units[code] or C.items[code]
	return obj and obj.name or code or "Unknown"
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
-- The artwork is rasterized from the same ID, sockets and textures as the
-- battlefield. Decode one tile per visible portrait, independent of Pilot.
local faces=require(script.Parent:WaitForChild("PortraitData"))
local function portrait(parent,code,team,x,y,side)
	local key=team==2 and faces[code.."2"] and code.."2" or code
	local tile=faces[key]
	local texture,photo
	if tile then
		local ok=pcall(function()
			local codec=game:GetService("EncodingService")
			local data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(tile[2])),Enum.CompressionAlgorithm.Zstd)
			local size=Vector2.new(tile[1],tile[1])
			texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
			texture:WritePixelsBuffer(Vector2.zero,size,data)
			photo=U.round(rect(parent,"Portrait_"..key,x,y,side,side,nil,"ImageLabel"),side/2)
			photo.Active=false
			photo.ImageContent=Content.fromObject(texture)
		end)
		if ok then
			photo.Destroying:Connect(function() texture:Destroy() end)
			return photo
		end
		if photo then photo:Destroy() end
		if texture then texture:Destroy() end
	end
	-- Never suggest a different unit when the editable-image budget is full.
	local d=C.units[code]
	if d and d.hero then return legend(parent,nameOf(code),x+side*.08,y,side*.84,side,16,U.frost) end
	local mark=legend(parent,string.upper(nameOf(code):sub(1,2)),x,y,side,side,21,U.frost)
	return mark
end
local function meter(p,x,y,w,h,col,resource)
	local m=rect(p,"Meter",x,y,w,h)
	local fill=Crown.meter(m,w,h,col)
	local icon=resource and w>=h+111 and min(21,h*.74) or 0
	if icon>0 then Crown.mark(m,resource,h/2,h/2,icon,U.text) end
	local left=icon>0 and h or 2
	local txt=resource and legend(m,"",left,0,w-left-3,h,max(13,math.ceil(h*.66)),U.text)
	if txt then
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
	if skill then U.stroke(tag,theme.edge,1.5) end
	legend(tag,skill and keySlots[i] or input.KeyboardEnabled and "Shift+"..i or tostring(i),1,0,tagWidth-2,tagSize,skill and 16 or 12,U.text)
	local count=legend(b,"",1,1,d-2,skill and min(d*.29,18) or tagSize,15,U.text)
	count.Name="SlotState"
	count.BackgroundColor3=coal
	count.ZIndex=2
	U.round(count,3)
	
        local last,icon
        return function(id,seconds)
            if id~=last then
                if icon then icon:Destroy() end
                icon=id and (not skill and Art.item(art,id) or Icons.draw(art,skill and "skill" or "item",id,0,0,d,d))
                last=id
            end
            shade.Visible=seconds>0
            shade.BackgroundTransparency=.38
            count.Visible=seconds>0
            count.Text=seconds>0 and string.format("%.1f",seconds) or ""
            b.Visible=not skill or id~=nil
        end
    end
    Crown.console(bar,910,142,theme,{312,506,742})
    local hero=well(bar,"Focus",12,18,106,106,gold)
    Crown.portrait(hero,106,theme)
    local title=legend(bar,"",123,18,179,32,16,theme.light)
    local hp=meter(bar,123,52,178,30,rgb(28,167,80),"HP")
    local mp=meter(bar,123,86,178,30,rgb(19,125,227),"MP")
    for i=1,3 do
        buttons["tag"..i]=button(bar,"",324,14+39*(i-1),171,36,function()send("swap",i)end,theme.field,theme.light,13).Caption
    end
    local spells,items={},{}
    local bag=rect(bar,"Inventory",751,0,154,142)
    button(bag,"BACKPACK [B]",0,12,150,20,function()buttons.openBag()end,theme.field,theme.light,13)
    for i=1,6 do
        local col,row=(i-1)%3,math.floor((i-1)/3)
        spells[i]=crossbar(bar,529+col*66,12+row*60,57,"cast",i)
        items[i]=crossbar(bag,2+col*50,35+row*49,47,"use",i)
    end
    local last,photo
    return function(h)
        if last~=h.code then
            if photo then photo:Destroy() end
            photo=portrait(hero,h.code,teamId,7,7,92)
            last=h.code
        end
        title.Text=h.name.."  ·  Lv "..h.level
        hp(h.hp,h.maxHp)
        mp(h.mp,h.maxMp)
        for i=1,6 do
            local sk=h.skills[i]
            spells[i](sk and sk.code,sk and sk.cd or 0)
            items[i](h.itemCodes[i]~="" and h.itemCodes[i] or nil,h.itemCooldowns[i])
        end
    end
end
local firstPerson=false
local viewChoice={}
local currentCode,boom,lastDir=nil,1,Vector3.zero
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
    local swaps={}
    for i=1,3 do
        swaps[i]=control("Hero"..i,48,44,function()
            local team=state.teams[state.side]
            if team.swapCd<=0 and team.active~=i and team.heroes[i].hp>0 then send("swap",i) end
        end)
    end
    local function layout()
        local size=screen.AbsoluteSize
        local scale=math.clamp(math.min(size.X/760,size.Y/394),.82,1.3)
        local bottom=math.min(1,size.X/918,size.Y/490)*142+8
        local function place(o,x,y,w,h,right,lower)
            o.Size=px(math.round(w*scale),math.round(h*scale))
            o.Position=UDim2.new(right and 1 or 0,math.round(x*scale),lower and 1 or 0,math.round(y*scale)-(lower and bottom or 0))
            o.TextSize=math.max(11,math.round(13*scale))
        end
        place(base,15,-113,108,108,false,true)
        place(attackKey,-83,-70,74,64,true,true)
        place(buttons.guard,-155,-53,66,47,true,true)
        place(buttons.step,-155,-106,66,47,true,true)
        place(jump,-78,-121,66,45,true,true)
        place(view,9,6,56,42)
        place(motion,70,6,86,42)
        for i,o in swaps do place(o,9+(i-1)*51,51,46,44) end
        buttons.status.Size=px(math.max(120,math.min(360,size.X-326*scale)),43)
        buttons.status.TextSize=size.X<715 and 10 or 13
        buttons.board.Visible=false buttons.hints.Visible=false
    end
    buttons.mobileUpdate=function(team)
        motion.Text=(reduced or game:GetService("GuiService").ReducedMotionEnabled) and "Motion: Low" or "Motion: Full"
        for i,o in swaps do
            local h=team.heroes[i]
            o.Text=h.hp<=0 and "Out" or i==team.active and ("• "..i) or team.swapCd>0 and string.format("%.1f",math.ceil(team.swapCd*10)/10) or ("Tag "..i)
            o.TextColor3=i==team.active and gold or h.hp<=0 and Color3.fromRGB(150,150,150) or ice
        end
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
end
local function battle()
    currentCode=nil boom=1 lastDir=Vector3.zero
    scene=Instance.new("Folder") scene.Name="Hero Duel" scene.Parent=workspace
    local court=Map.build(scene,script.Parent)
    buttons.combo=text(screen,"",0,0,232,35,gold)
    buttons.combo.Position=UDim2.new(.5,-116,.28,0) buttons.combo.Visible=false
    buttons.hints=text(screen,"",0,0,460,24,ice)
    buttons.hints.Position=UDim2.new(.5,-230,1,-171)
    buttons.board=text(screen,"",0,0,190,80,ice)
    buttons.board.Position=UDim2.new(1,-200,0,98)
    buttons.board.BackgroundTransparency=.5 buttons.board.TextSize=13
    for _,model in court:GetChildren() do
        local index=model:GetAttribute("DuelCover")
        if index then ramparts[index]=model end
    end
    yaw=state.side==1 and -math.pi/2 or math.pi/2 pitch=-.09
    mouse,icon,fov=UIS.MouseBehavior,UIS.MouseIconEnabled,workspace.CurrentCamera.FieldOfView
    reticle=text(screen,"+",0,0,30,30,Color3.new(1,1,1))
    reticle.TextSize=28 reticle.BackgroundTransparency=1 reticle.UIStroke.Enabled=false
    buttons.power=text(screen,"",0,0,132,24,gold)
    buttons.power.Position=UDim2.new(.5,-66,.5,20) buttons.power.Visible=false
    reticle.AnchorPoint=Vector2.new(.5,.5)
    local bar=Instance.new("Frame",screen) bar.BackgroundTransparency=1 bar.Size=px(910,142)
    bar.AnchorPoint=Vector2.new(.5,1) bar.Position=UDim2.new(.5,0,1,-2)
    buttons.zoom=Instance.new("UIScale",bar)
    buttons.updateHero=duelConsole(bar,state.side)
    buttons.status=text(screen,"",0,7,360,42,ice)
    buttons.status.AnchorPoint=Vector2.new(.5,0) buttons.status.Position=UDim2.new(.5,0,0,7)
    if UIS.PreferredInput==Enum.PreferredInput.Touch then touchBattle() end
end
local bagOpen,bagPanel,bagKey,nearLoot=false,nil,nil,nil

local function inventory()
    if not state or phase~="fight" then return end
    if not bagOpen then
        if bagPanel then bagPanel:Destroy() bagPanel=nil end
        return
    end
    local t=state.teams[state.side]
    local h=t.heroes[t.active]
    local key=t.active..":"..table.concat(t.bag or {},"|").."/"..table.concat(h.items,"|")
    if bagPanel and key==bagKey then return end
    bagKey=key
    if bagPanel then bagPanel:Destroy() end
    local panel=Instance.new("ScrollingFrame",screen)
    bagPanel=panel
    panel.Position=UDim2.new(1,-12,.5,0) panel.AnchorPoint=Vector2.new(1,.5)
    panel.Size=UDim2.new(0,330,.67,0) panel.BackgroundColor3=navy panel.BackgroundTransparency=.08
    panel.BorderSizePixel=0 panel.ScrollBarThickness=5
    text(panel,"BACKPACK   /   Combat stays live",6,6,272,32,gold)
    text(panel,"×",282,6,37,32,ice,function() bagOpen=false inventory() end)
    text(panel,h.name.."    •    Tap gear to stow",6,44,313,28,ice)
    for i=1,6 do
        local n=h.items[i]
        text(panel,n~="" and n or "Empty",6+(i-1)%2*158,77+math.floor((i-1)/2)*37,154,33,ice,function()
            if n and n~="" then send("stash",t.active,i) end
        end)
    end
    text(panel,"Shared gear    •    Tap to equip",6,191,313,28,gold)
    for i,n in ipairs(t.bag or {}) do
        text(panel,n,6,224+(i-1)*36,313,32,gold,function() send("equip",t.active,i) end)
    end
    panel.CanvasSize=px(0,228+#(t.bag or {})*36)
end
local function resetTouch()
    buttons.walkFinger=nil buttons.fireFinger=nil touchDir=V()
    if buttons.pad then buttons.pad.Stick.Thumb.Position=UDim2.fromScale(.5,.5) end
end
local function toggle()
    bagOpen=not bagOpen fire=false resetTouch()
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
    if nearLoot then buttons.loot.Text="[F]  Take "..nearLoot.name end
end
local choice
local function closeDesk()
    if choice then choice:Destroy() choice=nil end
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
        caption(b,label,0,0,w,h,raised and 24 or 20,raised and gold or theme.light)
        Crown.key(b,w,h,theme,raised)
    end
    local main
    local function sizes(ranked)
        row:ClearAllChildren()
        title.Text=ranked and "RANKED" or "CASUAL"
        local desc=caption(row,ranked and ("Level "..(P:GetAttribute("DuelLevel") or 1).."   /   Team size") or "Team size",408,126,500,30,20,ice)
        for i,n in {1,2,3,5} do
            key(n.."v"..n,408+(i-1)*128,164,116,66,function()
                if ranked and not P:GetAttribute("DuelLevel") then desc.Text="Level loading. Try again shortly." return end
                closeDesk() send("join",n,ranked)
            end,true)
        end
        key("Back",582,242,152,47,main,false)
    end
    main=function()
        row:ClearAllChildren()
        title.Text="HERO DUEL"
        for i,label in {"Casual","Ranked","Loadouts"} do
            local b=sprite(row,label,{11+(i-1)*237,375,229,234},408+(i-1)*172,132,156,160,function()
                if i==3 then closeDesk() send("presets") else sizes(i==2) end
            end)
            caption(b,label,0,112,156,29,i==3 and 20 or 22)
        end
    end
    main()
    return true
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
        prompt.Text=ranked and ("Ranked   /   Level "..(P:GetAttribute("DuelLevel") or 1)) or "Casual   /   Choose team size"
        for i,size in {1,2,3,5} do
            key(row,size.."v"..size,(i-1)*110,0,102,62,function()
                if ranked and not P:GetAttribute("DuelLevel") then prompt.Text="Level loading. Try again shortly." return end
                closeDesk() send("join",size,ranked)
            end,true)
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
    updateGate(false)
    if screen then screen:Destroy() end
    if scene then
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
local function refresh(s)
    state=s
    local nextPhase=s and s.phase or nil
    if nextPhase~=phase then
        clear(nextPhase=="ended" and phase=="fight")
        phase=nextPhase
        leave.Visible=phase~=nil
        local base=G:FindFirstChild("Frostbound")
        if base then base.Enabled=not phase end
        join.Visible=false
        if not phase then return end
        screen=Instance.new("Frame",gui) screen.Size=UDim2.fromScale(1,1) screen.BackgroundTransparency=1
        if phase=="draft" then draft=Draft(screen,send)
        elseif phase=="fight" then
            battle()
            buttons.openBag=toggle
            buttons.bag=text(screen,"[B]  Bag",0,49,88,36,gold,toggle)
            buttons.bag.Position=UDim2.new(1,-98,0,49)
            if buttons.pad then
                buttons.bag.Text="Bag"
                buttons.bag.ZIndex=13
                buttons.bag.Position=UDim2.new(1,-98,0,44)
            end
            buttons.loot=text(screen,"",0,0,225,38,gold,pickup)
            buttons.loot.Position=UDim2.new(.5,-112,.65,0)
        else
            buttons.info=text(screen,"",0,0,350,76,gold)
            buttons.info.Position=UDim2.new(.5,-175,.5,-38)
        end
    end
    if not phase then return end
    if (phase=="draft" and not s.editor) or phase=="fight" then loadRoster(s) end
    if phase=="draft" then
        leave.Visible=not s.editor
        draft(s)
        return
    end
    if phase=="queue" then
        buttons.info.Size=UDim2.new(.94,0,0,164)
        buttons.info.Position=UDim2.new(.03,0,.5,-82)
        buttons.info.Text=string.format("%s   %dv%d     •     %d / %d players\n\n%s\n\n%s",
            s.ranked and "RANKED" or "CASUAL",s.size,s.size,#s.roster,2*s.size,table.concat(s.roster,"   •   "),
            s.ranked and "Waiting for players" or "Bots will fill open slots")
        return
    end
    if phase=="ended" then
        buttons.info.Text=(s.winner==0 and "Draw" or s.winner==s.side and "Victory" or "Defeat").."   •   Level "..(P:GetAttribute("DuelLevel") or 1).."   •   Lobby in "..s.time.."s"
        return
    end
    local team=s.teams[s.side]
    local active=team.heroes[team.active]
    local enemy=s.teams[3-s.side]
    local rival=enemy.heroes[enemy.active]
    for i,h in s.fighters do
        if h.out then
            if actors[i] then actors[i].model:Destroy() actors[i]=nil end
        elseif not actors[i] or actors[i].code~=h.code or (not actors[i].detail and Pilot.fieldReady({code=h.code,t=h.side,hero=true})) then
            spawnHero(i,h)
        end
    end
    local label=s.fighters[s.slot].out and "Spectating" or active.name
    buttons.status.Text=string.format("%s   %d / %d HP     •     %d vs %d\n%s   %d / %d HP    %d MP",rival.name,rival.hp,rival.maxHp,s.remaining[s.side],s.remaining[3-s.side],label,active.hp,active.maxHp,active.mp)
    for i,h in team.heroes do
        local b=buttons["tag"..i]
        b.Text=string.format("%d   %s   %d HP",i,h.name,math.max(0,h.hp))
        if team.swapCd>0 and i~=team.active and h.hp>0 then b.Text=string.format("Swap in %.1fs",math.ceil(team.swapCd*10)/10) end
        b.TextColor3=h.hp<=0 and Color3.fromRGB(150,150,150) or i==team.active and gold or ice
    end
    local rows={"HERO DUEL    •    KOs    PTS"}
    for i,score in s.scores or {} do table.insert(rows,string.format("%s %s    %d    %d",score.side==s.side and "+" or "–",s.roster[i]:sub(1,12),score.k,score.points)) end
    buttons.board.Size=px(190,20*#rows+8)
    buttons.board.Text=table.concat(rows,"\n")
    buttons.hints.Text=string.format("G Guard %s   C Dash %s   Z/X Assist %s   V View   RMB Charge",s.guard>0 and math.ceil(s.guard).."s" or "",s.dash>0 and math.ceil(s.dash).."s" or "",s.assist>0 and math.ceil(s.assist).."s" or "")
    if os.clock()>(buttons.comboUntil or 0) then buttons.combo.Visible=false end
    if buttons.guard then
        buttons.guard.Text=s.guard>0 and ("Guard "..math.ceil(s.guard)) or "Guard"
        buttons.step.Text=s.dash>0 and ("Dash "..math.ceil(s.dash)) or "Dash"
        buttons.mobileUpdate(team)
    end
    buttons.updateHero(active)
    syncCover(s.broken)
    items(active) inventory() updateDrops()
    for _,e in s.fx or {} do effect(e) end
end
local keys=Enum.KeyCode
local skills={[keys.Q]=1,[keys.E]=2,[keys.R]=3,[keys.T]=4,[keys.Y]=5,[keys.U]=6}
local slots={[keys.One]=1,[keys.Two]=2,[keys.Three]=3,[keys.Four]=4,[keys.Five]=5,[keys.Six]=6}
local function held(k) return UIS:IsKeyDown(k) and 1 or 0 end
UIS.InputBegan:Connect(function(i,busy)
    if phase~="fight" or busy or UIS:GetFocusedTextBox() then return end
    local k=i.KeyCode
    if i.UserInputType==Enum.UserInputType.MouseButton2 and not bagOpen and held(keys.LeftAlt)==0 then
        local t=state.teams[state.side]
        heldAt=os.clock() chargeCode=t.heroes[t.active].code fire=false send("charge")
    elseif k==keys.M then reduced=not reduced
    elseif k==keys.V then firstPerson=not firstPerson
    elseif k==keys.G and not bagOpen then send("guard",aim)
    elseif k==keys.C then send("dash",aim)
    elseif k==keys.Z or k==keys.X then send("assist",k==keys.Z and 1 or 2,aim)
    elseif k==keys.B then toggle()
    elseif k==keys.F then pickup()
    elseif k==keys.Space then send("jump")
    elseif skills[k] then fireSlot(skills[k])
    elseif slots[k] then
        if held(keys.LeftShift)>0 then send("use",slots[k]) else send("swap",slots[k]) end
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 and not bagOpen and not heldAt and held(keys.LeftAlt)==0 then fire=true send("attack",aim) attack=os.clock() end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 then fire=false end
    if i.UserInputType==Enum.UserInputType.MouseButton2 and heldAt then
        heldAt=nil
        if phase=="fight" then send(if bagOpen then "cancel" else "release",aim) end
    end
end)
UIS.WindowFocusReleased:Connect(function()
    if phase=="fight" then resetTouch() send("move",0,0) lastDir=V() end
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
RS:BindToRenderStep("TagCamera",Enum.RenderPriority.Camera.Value+4,function(dt)
    if phase=="draft" or phase=="fight" then FieldArt.render(os.clock()) end
    if phase~="fight" then return end
    local s=state
    local camera=workspace.CurrentCamera
    local free=bagOpen or buttons.pad~=nil or (UIS.TouchEnabled and not UIS.MouseEnabled) or UIS:GetFocusedTextBox()~=nil or held(keys.LeftAlt)>0 or game:GetService("GuiService").MenuIsOpen
    UIS.MouseBehavior=free and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
    UIS.MouseIconEnabled=free
    if not free then
        local delta=UIS:GetMouseDelta()*(1-.52*zoomBlend)
        yaw-=delta.X*.0036 pitch=math.clamp(pitch-delta.Y*.0036,-1.1,.84)
    end
    local now=os.clock()
    DuelArt.duelRender(now)
    for i,h in s.fighters do renderHero(i,h,dt,now) end
    local mine=actors[s.slot]
    if not mine then
        for i,h in s.fighters do
            if h.side==s.side and actors[i] then mine=actors[i] break end
        end
    end
    if not mine then return end
    local team=s.teams[s.side]
    local hero=team.heroes[team.active]
    if heldAt and (free or hero.code~=chargeCode or now-heldAt>5.95) then heldAt=nil send("cancel") end
    local charge=heldAt and math.min(1,(now-heldAt)/hero.chargeTime) or 0
    zoomBlend+=((heldAt and not hero.melee and 1 or 0)-zoomBlend)*(1-math.exp(-14*dt))
    local basis=R(0,yaw,0)
    local look=basis*R(pitch,0,0)
    if currentCode~=hero.code then
        currentCode=hero.code
        firstPerson=viewChoice[currentCode]==true
        boom=1
    end
    viewChoice[currentCode]=firstPerson
    local eye=mine.pos+V(0,if firstPerson then 4.7 else 3.85,0)
    local arm=if firstPerson then look.LookVector*.12 else look:VectorToWorldSpace(if hero.melee then V(4.25,3.2,15.4) else V(3.5,2.1,11.6))
    local conceal=firstPerson or not Map.clear(eye,eye+arm*.55,s.broken)
    local zoom=1
    while zoom>.08 and not Map.clear(eye,eye+arm*zoom,s.broken) do zoom-=.08 end
    -- Snap inward for cover. Ease back out to avoid a hard cut.
    boom=math.min(zoom,boom+(zoom-boom)*(1-math.exp(-13*dt)))
    local from=eye+arm*boom
    -- Fade only our silhouette when it crosses a clear sightline to a nearby rival.
    local fade=conceal and 1 or 0
    if not conceal then
        local chest=mine.pos+V(0,2.8,0)
        local radius=mine.selfFade==.78 and 2.35 or 2.05
        for i,h in s.fighters do
            if h.side==s.side or h.out or not actors[i] then continue end
            local point=actors[i].pos+V(0,2.8,0)
            local ray=point-from
            if (point-chest).Magnitude>14 or ray:Dot(look.LookVector)<=0 then continue end
            local t=(chest-from):Dot(ray)/ray:Dot(ray)
            if t<=0 or t>=1 or (from+ray*t-chest).Magnitude>radius then continue end
            if Map.clear(from,point,s.broken) and Map.clear(chest,point,s.broken) then
                fade=.78
                break
            end
        end
    end
    if mine.selfFade~=fade then
        mine.selfFade=fade
        for _,part in mine.model:GetDescendants() do
            if part:IsA("BasePart") then part.LocalTransparencyModifier=fade end
        end
    end
    camera.CameraType=Enum.CameraType.Scriptable camera.FieldOfView=(if firstPerson then 78 elseif hero.melee then 76 else 72)-33*zoomBlend
    camera.CFrame=F(from+Map.offset)*look camera.Focus=F(eye+Map.offset)
    local viewport=camera.ViewportSize
    local inset2=game:GetService("GuiService"):GetGuiInset()
    for i,other in s.fighters do
        local actor=actors[i]
        if i==s.slot or not actor then continue end
        if not actor.nameplate then
            actor.nameplate=text(screen,"",0,0,144,23,other.side==s.side and ice or gold)
            actor.nameplate.AnchorPoint=Vector2.new(.5,1)
            actor.nameplate.BackgroundTransparency=.29
            actor.nameplate.TextSize=12
            actor.model.Destroying:Once(function() actor.nameplate:Destroy() end)
        end
        local point=actor.pos+V(0,6.3,0)
        local pos,on=camera:WorldToViewportPoint(Map.offset+point)
        actor.nameplate.Visible=on and pos.Z<104 and Map.clear(from,actor.pos+V(0,3.8,0),s.broken)
        if actor.nameplate.Visible then
            actor.nameplate.Position=px(pos.X-inset2.X,pos.Y-inset2.Y)
            actor.nameplate.Text=string.format("%s  %s   %d%%",other.side==s.side and "+" or "◆",other.name,math.ceil(100*other.hp/other.maxHp))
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
    local depth=math.max(1,(opponent-from):Dot(look.LookVector))
    aim=(from+look.LookVector*depth-origin).Unit
    local inset=game:GetService("GuiService"):GetGuiInset()
    reticle.Position=px(camera.ViewportSize.X*.5-inset.X,camera.ViewportSize.Y*.5-inset.Y)
    local delta=opponent-origin
    local onTarget=delta.Magnitude<.1 or aim:Dot(delta.Unit)>=math.cos(math.rad(if hero.melee then 28 else 1.6)+math.atan2(2.35,delta.Magnitude))
    local clear=Map.clear(origin,opponent,s.broken)
    reticle.TextColor3=if charge>=1 then gold elseif onTarget and clear and delta.Magnitude<=hero.range then Color3.fromRGB(255,90,65) else Color3.new(1,1,1)
    reticle.TextSize=if heldAt then 21 else 28
    buttons.power.Visible=heldAt~=nil
    if heldAt then buttons.power.Text=(hero.melee and "SWING  " or "SCOPE  ")..math.floor(charge*100).."%" end
    buttons.zoom.Scale=math.min(1,screen.AbsoluteSize.X/918,screen.AbsoluteSize.Y/490)
    do
        local d=V(held(keys.D)-held(keys.A),0,held(keys.S)-held(keys.W))+touchDir
        if UIS:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then d=V() fire=false end
        local dir=basis:VectorToWorldSpace(d/math.max(1,d.Magnitude))
        if (dir-lastDir).Magnitude>.08 or now-lastMove>.085 then
            send("move",dir.X,dir.Z)
            lastDir=dir lastMove=now
        end
    end
    if buttons.pad and game:GetService("GuiService").MenuIsOpen then resetTouch() end
    if ((fire and not free) or (buttons.fireFinger and not bagOpen)) and now-attack>.12 then send("attack",aim) attack=now end
end)
Event.OnClientEvent:Connect(refresh)
return {
    active=function() return phase~=nil end,
    talk=talk,lobby=function(show,s,transmit) updateGate(show and not phase,s,transmit) end
}

