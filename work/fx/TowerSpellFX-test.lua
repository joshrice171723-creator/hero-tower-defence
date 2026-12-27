-- Client-only fictional presentation: receives the game's existing visual endpoints.
-- No hit tests, trajectory physics, target selection, damage, networking or balance.
local AS=game:GetService("AssetService")
local RS=game:GetService("RunService")
local input=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local Budget=require(script.Parent:WaitForChild("VisualBudget"))
local Atlas=require(script.Parent:WaitForChild("TowerSpellAtlas"))
local Profiles=require(script.Parent:WaitForChild("TowerSpellProfiles"))
local FX={}
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local neon=Enum.Material.Neon
local cache,failures,active={},{},{}
local nextLoad,pending=0,false
local maxActive=if input.TouchEnabled then 5 else 9
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local map={}
for i=1,#alphabet do map[string.byte(alphabet,i)]=i-1 end
local function base64(s)
    local data=buffer.create(math.floor(#s*3/4))
    local n,acc,bits=0,0,0
    for i=1,#s do
        local digit=map[string.byte(s,i)]
        if digit~=nil then
            acc=acc*64+digit
            bits+=6
            if bits>=8 then
                bits-=8
                local shift=2^bits
                local byte=math.floor(acc/shift)
                buffer.writeu8(data,n,byte)
                n+=1
                acc-=byte*shift
            end
        end
    end
    return data,n
end
local function decode(spec,images)
    local data,n=base64(spec.data)
    local side=spec.size
    assert(n>=1024 and (n-1024)%2==0,"Tower atlas encoding")
    local pixels=buffer.create(side*side*4)
    local pos=0
    for i=1024,n-1,2 do
        local count,index=buffer.readu8(data,i),buffer.readu8(data,i+1)
        assert(count>0 and pos+count<=side*side,"Tower atlas run")
        local rgba=buffer.readu32(data,index*4)
        for _=1,count do buffer.writeu32(pixels,pos*4,rgba) pos+=1 end
    end
    assert(pos==side*side,"Tower atlas length")
    local size=Vector2.new(side,side)
    local image=assert(AS:CreateEditableImage({Size=size}),"Tower atlas allocation denied")
    table.insert(images,image)
    image:WritePixelsBuffer(Vector2.zero,size,pixels)
    return {content=Content.fromObject(image),cell=side/4}
end
local function destroyCard(card)
    if card.part.Parent then card.part:Destroy() end
end
local function dispose(family)
    local bank=cache[family]
    if not bank then return end
    -- VisualBudget may reclaim optional images for the next hero model.
    -- Destroy references to this bank first; native flight/impact remain active.
    for _,job in active do
        if job.family==family then
            for _,card in job.cards do destroyCard(card) end
            table.clear(job.cards)
        end
    end
    cache[family]=nil
    for _,img in bank.images do img:Destroy() end
    Budget.release(bank.token)
end
local function request(family,now)
    if cache[family] or pending or now<nextLoad or now<(failures[family] or 0) then return end
    local data=Atlas[family]
    if not data then return end
    pending=true
    -- Decode only outside the event path and only on demand. Never load both on boot.
    task.defer(function()
        local token={}
        local bytes=0
        for _,spec in data do bytes+=spec.size*spec.size*4 end
        nextLoad=os.clock()+.5
        if not Budget.tryReserve(token,bytes,function() dispose(family) end) then
            pending=false
            failures[family]=os.clock()+2
            return
        end
        local images={}
        local ok,specs=pcall(function()
            local result={}
            for name,spec in data do result[name]=decode(spec,images) end
            return result
        end)
        if ok then
            cache[family]={token=token,images=images,textures=specs,last=os.clock()}
        else
            for _,img in images do img:Destroy() end
            Budget.release(token)
            failures[family]=os.clock()+20
        end
        pending=false
    end)
end
local function makePart(parent,name,size,at,color,shape)
    local p=Instance.new("Part")
    p.Name=name
    p.Shape=shape or Enum.PartType.Block
    p.Size=size
    p.CFrame=at
    p.Color=color
    p.Material=neon
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Parent=parent
    return p
end
local function addCard(job,kind,at,size,life,ground,now)
    local bank=cache[job.family]
    if not bank or job.still then return false end
    local tex=bank.textures[kind]
    if not tex then return false end
    local p=makePart(job.folder,"Tower spell "..kind,ground and V(size,.035,size) or V(.05,.05,.05),F(at),job.spec.tone)
    p.Transparency=1
    local ok,card=pcall(function()
        local board
        if ground then
            board=Instance.new("SurfaceGui")
            board.Face=Enum.NormalId.Top
            board.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
            board.CanvasSize=Vector2.new(tex.cell,tex.cell)
        else
            board=Instance.new("BillboardGui")
            board.Size=UDim2.fromScale(size,size)
        end
        board.LightInfluence=0
        board.AlwaysOnTop=false
        board.Adornee=p
        board.Parent=p
        local label=Instance.new("ImageLabel")
        label.Name="Baked animated texture"
        label.BackgroundTransparency=1
        label.Size=UDim2.fromScale(1,1)
        label.ImageRectSize=Vector2.new(tex.cell,tex.cell)
        label.ImageRectOffset=Vector2.zero
        label.ImageColor3=job.spec.tone:Lerp(job.spec.accent,.3)
        label.Parent=board
        label.ImageContent=tex.content
        return {part=p,label=label,cell=tex.cell,birth=now,life=life,frame=-1}
    end)
    if not ok then p:Destroy() return false end
    bank.last=now
    table.insert(job.cards,card)
    return true
end
local function retire(i)
    local job=active[i]
    job.folder:Destroy()
    table.remove(active,i)
end
-- Aim both the release and airborne artwork along the derivative of the
-- existing sine arc. Keep a stable basis for vertical and zero-length shots.
local function flightFrame(point,delta,lift,t)
    if delta.Magnitude<=.01 then return F(point) end
    local tangent=delta+V(0,math.pi*math.cos(math.pi*t)*lift,0)
    if tangent.Magnitude<=.001 then tangent=delta end
    local up=if tangent.X*tangent.X+tangent.Z*tangent.Z<.0001 then V(0,0,1) else V(0,1,0)
    return CFrame.lookAt(point,point+tangent,up)
end
local function shape(spec)
    local s=spec.size
    if spec.shape=="fang" then return V(s*.41,s*.64,s*2.12),Enum.PartType.Wedge,F()
    elseif spec.shape=="sunbolt" then return V(s*1.08,s*1.08,s*1.62),Enum.PartType.Ball,F()
    elseif spec.shape=="orb" then return V(s,s,s),Enum.PartType.Ball,F()
    elseif spec.shape=="comet" then return V(s*.8,s*.8,s*1.5),Enum.PartType.Ball,F()
    elseif spec.shape=="diamond" then return V(s*.65,s*.65,s*1.52),Enum.PartType.Block,R(0,0,math.pi/4)
    elseif spec.shape=="shard" then return V(s*.81,s*.91,s*1.8),Enum.PartType.Wedge,R(0,0,math.pi/4)
    elseif spec.shape=="lance" then return V(s*.74,s*.74,s*2.5),Enum.PartType.Ball,R(0,0,math.pi/4)
    else return V(s*.9,s*.9,s*.9),Enum.PartType.Block,R(math.pi/4,0,math.pi/4) end
end
local function visible(camera,point)
    local _,onScreen=camera:WorldToViewportPoint(point)
    return onScreen and (camera.CFrame.Position-point).Magnitude<285
end
-- Three folded blades at release, then three separate deposits on the floor.
-- This is a cosmetic layer on a shot that has already passed normal admission.
local function folds(job,facing)
    if job.still or input.TouchEnabled or workspace:GetAttribute("LowPortalFX") then return end
    local count=0
    for _,other in active do
        if other.fold then count+=1 end
    end
    if count>=3 then return end
    local parts={}
    for i=1,6 do
        local p=Instance.new("WedgePart")
        p.Name=if job.family=="ice" then "Rime cut" else "Cinder fold"
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        p.Material=neon
        p.Transparency=1
        p.CFrame=facing
        p.Parent=job.folder
        parts[i]=p
    end
    job.fold={parts=parts,axis=facing,nextTick=0}
end
local function foldDraw(job,now)
    local q=job.fold
    if not q then return end
    local hit=job.landed
    if now<q.nextTick and not (hit and not q.down) then return end
    q.nextTick=now+1/40
    q.down=hit
    local ice=job.family=="ice"
    local s=job.spec
    -- Keep each tower's original fold lifetime when switching baked artwork.
    local long=s.shape=="sunbolt" or (ice and s.shape~="fang")
    local u=if hit then (now-hit)/(if long then .78 else .61)
        else (now-job.birth)/math.min(.24,job.travel)
    if u>=1 or gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
        or workspace:GetAttribute("LowPortalFX") then
        for _,p in q.parts do p.Transparency=1 end
        if hit or u<1 then
            for _,p in q.parts do p:Destroy() end
            job.fold=nil
        else
            q.nextTick=math.huge
        end
        return
    end
    local pi=math.pi
    for j=0,2 do
        local a,b=q.parts[j*2+1],q.parts[j*2+2]
        local stem,h,w,shine
        local seed=if j==0 then 1 elseif j==1 then .73 else .87
        if hit then
            local t=math.clamp((u-j*.052)*1.14,0,1)
            local rise=1-(1-math.min(1,t*4.8))^3
            local turn=job.to.X*.07+1.94*j+(if ice then .28 else .8*t)
            local dist=s.mark*(.066+(.115+.051*j)*rise)
            stem=F(job.ground)*R(0,turn,0)*F(0,.055,-dist)
            if ice then
                -- A staggered splinter fan. Thin glints linger at the fractured edges.
                h=s.mark*seed*(.032+.43*rise*(1-t^3))
                w=s.mark*(.08+.075*seed)
                stem*=R(-.24-.17*j,.53,0)
                shine=rise*(1-t^2)
            else
                -- Curled tongues break into rising flecks above the warm footprint.
                local flicker=math.sin(t*8.4+j*2.5)
                h=s.mark*seed*(.03+.47*rise*(1-t)*(.91+.19*flicker))
                w=s.mark*(.16-.096*t)
                stem*=F(0,t*t*s.mark*.19,0)*R(-.23,.41*t,.36*flicker)
                shine=rise*(1-t)
            end
        else
            local flare=1-(1-u)^3
            local roll=.34+2*pi*j/3+(if ice then -.26*flare else .99*flare)
            local reach=s.size*(.32+1.49*flare)
            stem=q.axis*R(0,0,roll)*F(0,s.size*(.18+.46*flare),-reach)
                *R(if ice then -.92 else -.62-.46*u,0,.22)
            h=s.size*seed*(.64+1.33*math.sin(pi*u))
            w=s.size*(if ice then .43 else .65)
            shine=(1-u*u)
        end
        -- Separate surfaces, never a coplanar overlay. Both fade before recycling.
        a.CFrame=stem*F(0,h*.5,0)*R(0,pi*.5,0)
        a.Size=V(w*.45,h,w)
        a.Color=s.tone
        a.Transparency=1-.79*shine
        local twist=if ice then .37 else -.41
        b.CFrame=stem*F(w*.18,h*.38,w*.25)*R(0,pi*.5,0)*R(twist,0,0)
        b.Size=V(w*.25,h*.76,w*.47)
        b.Color=s.accent
        b.Transparency=1-.96*shine
    end
end
function FX.play(parent,code,from,resolvedAt,groundY)
    local spec=Profiles[code]
    if not spec or not RS:IsClient() or not parent or not parent.Parent then return false end
    local camera=workspace.CurrentCamera
    if not camera or not (visible(camera,from) or visible(camera,resolvedAt)) then return false end
    if #active>=maxActive then
        -- A fading impact must yield its slot to the next actual shot.
        local old
        for i,j in active do if j.landed then old=i break end end
        if not old then return false end
        retire(old)
    end
    local now=os.clock()
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    if not still then request(spec.family,now) end
    local folder=Instance.new("Folder")
    folder.Name="Tower FX "..code
    folder.Parent=parent
    local delta=resolvedAt-from
    local lift=if still then 0 else spec.lift
    local facing=flightFrame(from,delta,lift,0)
    local dimensions,kind,spin=shape(spec)
    local orb=makePart(folder,"Visible spell",dimensions,facing*spin,spec.tone,kind)
    orb.Transparency=.38
    orb.Material=Enum.Material.SmoothPlastic
    local core=makePart(folder,"Bright spell core",dimensions*V(.72,.72,1.11),facing*spin,spec.accent,kind)
    -- A pair of converging fangs shares one trail and one destination.
    if spec.shape=="fang" then
        core.Size=dimensions
        orb.CFrame=facing*F(-spec.size*.33,0,0)*R(0,-.21,0)
        core.CFrame=facing*F(spec.size*.33,0,0)*R(0,.21,0)
    end
    local a,b=Instance.new("Attachment"),Instance.new("Attachment")
    a.Position,b.Position=V(-spec.size*.27,0,0),V(spec.size*.27,0,0)
    a.Parent,b.Parent=orb,orb
    local trail=Instance.new("Trail")
    trail.Attachment0,trail.Attachment1=a,b
    trail.Color=ColorSequence.new(spec.accent,spec.tone)
    trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.45,.36),NumberSequenceKeypoint.new(1,1)})
    trail.WidthScale=NumberSequence.new(1,0)
    trail.Lifetime=if still then .08 else .17
    trail.FaceCamera=true
    trail.LightInfluence=0
    trail.LightEmission=.72
    trail.Parent=orb
    local job={folder=folder,spec=spec,family=spec.family,orb=orb,core=core,trail=trail,spin=spin,
        from=from,to=resolvedAt,ground=V(resolvedAt.X,groundY+.06,resolvedAt.Z),birth=now,
        travel=if still then .17 else spec.travel,lift=lift,delta=delta,
        cards={},shards={},still=still}
    folds(job,facing)
    foldDraw(job,now)
    table.insert(active,job)
    addCard(job,"muzzle",from,spec.size*3.1,.35,false,now)
    return true
end
local function land(job,now)
    job.landed=now
    job.orb.Transparency,job.core.Transparency=1,1
    job.trail.Enabled=false
    local s=job.spec
    addCard(job,"impact",job.to,s.mark*1.12,.67,false,now)
    addCard(job,"ground",job.ground,s.mark*1.25,1.35,true,now)
    -- Always retain a few readable native shards, even if image rights or
    -- budget forbid an optional texture. These are brief marks, not area rings.
    local fang,sun=s.shape=="fang",s.shape=="sunbolt"
    local heading=math.atan2(job.delta.X,job.delta.Z)
    local count=if job.still then 2 else 4
    for i=1,count do
        local a=i*math.pi*2/count+job.to.X*.07
        if fang then
            a=heading+(if i%2==0 then .48 else -.48)+(if i>2 then math.pi else 0)
        elseif sun then
            a=.785398+i*math.pi/2
        end
        local dir=V(math.sin(a),0,math.cos(a))
        local bright=i%2==0
        local part=makePart(job.folder,"Impact splinter",V(.20,.30,s.size*.75),F(job.to)*R(0,a,.35),bright and s.accent or s.tone)
        part.Shape=Enum.PartType.Wedge
        if not bright then part.Material=Enum.Material.Metal end
        if fang then
            part.Size=V(.45,.69,2.35)
        elseif sun then
            part.Size=V(.49,.42,1.87)
        end
        table.insert(job.shards,{p=part,dir=dir,angle=a,ground=false,bright=bright})
    end
    for i=1,2 do
        local a=job.to.Z*.09+i*2.1
        if fang then a=heading+(if i==1 then -.49 else .49)
        elseif sun then a=.785398+i*math.pi/2 end
        local dir=V(math.sin(a),0,math.cos(a))
        local at=job.ground+dir*(s.mark*.18)
        local part=makePart(job.folder,"Fading ground crease",V(.26,.055,s.mark*.36),F(at)*R(0,a,0),s.tone)
        if fang then
            -- Split puncture marks, with their tips touching behind the hit.
            part.Size=V(.45,.055,s.mark*.54)
            part.CFrame=F(job.ground+dir*(s.mark*.25))*R(0,a,0)
        elseif sun then
            -- A hot crossed brand, with slight separation to avoid z-fighting.
            part.Size=V(.46,.055,s.mark*.98)
            part.CFrame=F(job.ground+V(0,.009*i,0))*R(0,a,0)
            if i==2 then part.Color=s.accent end
        end
        table.insert(job.shards,{p=part,ground=true})
    end
end
local function draw(job,now)
    local t=math.clamp((now-job.birth)/job.travel,0,1)
    if not job.landed then
        local point=job.from:Lerp(job.to,t)+V(0,math.sin(math.pi*t)*job.lift,0)
        local pose=flightFrame(point,job.delta,job.lift,t)*job.spin
        if job.spec.shape=="fang" then
            local gap=job.spec.size*.33*(1-t^4)
            job.orb.CFrame=pose*F(-gap,0,0)*R(0,-.21,0)
            job.core.CFrame=pose*F(gap,0,0)*R(0,.21,0)
        else
            job.orb.CFrame=pose
            local phase=if job.still then 0 else t*4.3
            job.core.CFrame=pose*R(0,0,phase)
            job.orb.Transparency=.38+.13*math.sin(phase*2)
        end
        if t>=1 then land(job,now) end
    end
    if job.landed then
        local age=now-job.landed
        -- Retire each splinter on its own fade, independently of the longer atlas.
        for i=#job.shards,1,-1 do
            local shard=job.shards[i]
            local dur=if shard.ground then 1.04 else .32
            if age>=dur then
                shard.p:Destroy()
                table.remove(job.shards,i)
            else
                local u=age/dur
                if not shard.ground then
                    local at=job.to+shard.dir*(.4+u*job.spec.mark*.43)+V(0,math.sin(math.pi*u)*job.spec.size*.75,0)
                    if job.spec.shape=="fang" then
                        shard.p.CFrame=F(at)*R(0,shard.angle,0)*R(-.75+.48*u,0,0)
                    elseif job.spec.shape=="sunbolt" then
                        shard.p.CFrame=F(at)*R(0,shard.angle,.78)
                    else
                        shard.p.CFrame=F(at)*R(0,shard.angle,.5-u*.8)
                    end
                end
                shard.p.Transparency=.12+.88*u
            end
        end
    end
    foldDraw(job,now)
    for i=#job.cards,1,-1 do
        local card=job.cards[i]
        local frame=math.floor((now-card.birth)/card.life*16)
        if frame>=16 or not card.part.Parent then
            destroyCard(card)
            table.remove(job.cards,i)
        elseif frame~=card.frame then
            card.label.ImageRectOffset=Vector2.new(frame%4*card.cell,math.floor(frame/4)*card.cell)
            card.frame=frame
        end
    end
end
local sweep=0
RS.RenderStepped:Connect(function()
    local now=os.clock()
    for i=#active,1,-1 do
        local job=active[i]
        if not job.folder:IsDescendantOf(workspace) or (job.landed and now-job.landed>(if job.still then .55 else 1.4)) then
            retire(i)
        else
            draw(job,now)
        end
    end
    if now<sweep then return end
    sweep=now+.5
    for family,bank in cache do
        if now-bank.last>8 then dispose(family) end
    end
end)
return FX
