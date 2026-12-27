local WellLight=require(script.Parent:WaitForChild("WellLight"))
local Surface=require(script.Parent:WaitForChild("FootSurface"))
-- Original geometry. Local, anchored miniatures have no physics or replicated parts.
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local L=require(S.Layout)
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local P={}
local Towers=require(script.Parent:WaitForChild("Towers"))
local TowerSpellFX=require(script.Parent:WaitForChild("TowerSpellFX"))
local Shops=require(script.Parent:WaitForChild("ShopBuildings"))
local Mesh=require(script.Parent:WaitForChild("ShopMesh"))
local Pilot=require(script.Parent:WaitForChild("Pilot"))
local FieldArt=require(script.Parent:WaitForChild("FieldArt"))
local Relief=require(script.Parent:WaitForChild("Relief"))
local storefronts=Instance.new("Folder")
storefronts.Name="Frostbound storefronts"
storefronts.Parent=workspace
local filter=RaycastParams.new()
filter.FilterType=Enum.RaycastFilterType.Include
filter.FilterDescendantsInstances={storefronts}
function P.shopAt(ray)
    local hit=workspace:Raycast(ray.Origin,ray.Direction*600,filter)
    if hit then return hit.Instance:GetAttribute("Vendor") end
end
local hover=Instance.new("Highlight")
hover.Name="Inspect shop"
hover.DepthMode=Enum.HighlightDepthMode.Occluded
hover.FillColor=Color3.fromRGB(253,216,126)
hover.FillTransparency=.91
hover.OutlineColor=Color3.fromRGB(255,231,157)
hover.OutlineTransparency=.1
hover.Enabled=false
hover.Parent=workspace
function P.highlightShop(ray)
    local hit=ray and workspace:Raycast(ray.Origin,ray.Direction*600,filter)
    local model=hit and hit.Instance:FindFirstAncestorOfClass("Model")
    hover.Adornee=model and Pilot.shopHighlight(model)
    hover.Enabled=model~=nil
end
local Portal=require(script.Parent:WaitForChild("PortalLight"))
local WeaponFX=require(script.Parent:WaitForChild("WeaponFX"))
local Art=require(script.Parent:WaitForChild("BattleArt"))
local Pulse=require(script.Parent:WaitForChild("CombatPulse"))
local Impact=require(script.Parent:WaitForChild("Impact"))
local BastionFall=require(script.Parent:WaitForChild("BastionFall"))
local Feedback=require(script.Parent:WaitForChild("Feedback"))
local feedback=Feedback.play
local rgb,V,cf,rot=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local neon,metal,stone,wood=Enum.Material.Neon,Enum.Material.Metal,Enum.Material.Slate,Enum.Material.Wood
local gold,steel,ink,ice=rgb(234,182,86),rgb(110,141,167),rgb(30,40,64),rgb(225,245,254)
local trim={[0]=rgb(145,249,208),rgb(255,201,87),rgb(217,151,255)}
local silk={[0]=rgb(36,135,125),rgb(18,94,222),rgb(115,40,191)}
local parent=Instance.new("Folder")
parent.Name="Frostbound pieces"
parent.Parent=workspace
local function part(m,size,f,col,mat,shape)
    local b=Instance.new(shape=="w" and "WedgePart" or "Part")
    b.Anchored=true b.CanCollide=false b.CanQuery=false b.CanTouch=false
    if shape=="c" then
        b.Shape=Enum.PartType.Cylinder
        size=V(size.Y,size.X,size.Z)
        f*=rot(0,0,math.pi/2)
    elseif shape=="s" then b.Shape=Enum.PartType.Ball end
    b.Size=size b.CFrame=f b.Color=col b.Material=mat or Enum.Material.SmoothPlastic
    b.TopSurface=Enum.SurfaceType.Smooth b.BottomSurface=Enum.SurfaceType.Smooth
    if mat==neon or size.Magnitude<2 then b.CastShadow=false end
    b.Parent=m
    return b
end
local function badge(m,on,y,title,color,w,h,bar)
    local gui=Instance.new("BillboardGui")
    gui.Adornee=on gui.Size=UDim2.fromOffset(w,h)
    gui.StudsOffsetWorldSpace=V(0,y,0)
    gui.AlwaysOnTop=true gui.LightInfluence=0 gui.MaxDistance=640 gui.Parent=m
    if title then
        local l=Instance.new("TextLabel")
        l.Size=UDim2.new(1,0,1,bar and -6 or 0)
        l.BackgroundTransparency=1 l.Text=title l.TextColor3=color
        l.Font=Enum.Font.FredokaOne l.TextSize=title=="YOU" and 19 or 12 l.TextStrokeTransparency=.18
        l.TextStrokeColor3=rgb(13,20,30) l.Parent=gui
    end
    if bar then
        local d=Instance.new("Frame")
        d.Position=UDim2.new(.5,-math.floor(bar/2),1,-6)
        d.Size=UDim2.fromOffset(bar,6) d.BackgroundColor3=ink d.BorderSizePixel=0 d.Parent=gui
        local f=Instance.new("Frame")
        f.Position=UDim2.fromOffset(1,1) f.Size=UDim2.new(1,-2,1,-2)
        f.BorderSizePixel=0 f.BackgroundColor3=color f.Parent=d
        return f,gui
    end
    return nil,gui
end
local function model(name)
    local m=Instance.new("Model")
    m.Name=name
    local p=part(m,V(.1,.1,.1),cf(),ink)
    p.Transparency=1 m.PrimaryPart=p
    return m
end
local First=require(script.Parent:WaitForChild("FirstView"))
local function base(m,u)
    if Towers.has(u.code) then return Towers.build(m,u,part),false end
    local code=u.code
    local d=C.units[code]
    local heart=code=="hhou" or code=="uzig"
    local well=code=="n001" or code=="n002"
    local height=if heart then 21 elseif well then 8 else math.clamp((d and d.hp or 0)/760+6,6,14)+6
    if not Pilot.landmark(m,u) then
        First.structure(m,u,height,if heart then 15 elseif well then 9 else 6)
    end
    return height,heart
end
local Figures=require(script.Parent:WaitForChild("Figures"))
WeaponFX.anchor=Figures.weaponAnchor
local Power=require(script.Parent:WaitForChild("PowerArt"))
local UnitMotion=require(script.Parent:WaitForChild("UnitMotion"))
local ContactArt=require(script.Parent:WaitForChild("ContactArt"))
local HeroFX=require(script.Parent:WaitForChild("HeroAbilityFX"))
local previews={}
local figure=Figures.figure
local selector=Figures.selector

-- Preview actors never enter the battlefield, spatial index or input filters.
function P.preview(parent,code,team,bust,champion)
    local portraitRig
    local d=C.units[code]
    if not d or (d.building and not Towers.has(code)) then return end
    local u={code=code,t=team,building=d.building,hero=d.hero}
    local m=model(d.name)
    local viewport=Instance.new("ViewportFrame")
    local function populate(ready)
        if d.building then
            m:SetAttribute("FieldPending",not ready)
            Towers.build(m,u,part)
        else
            local _,_,rig=figure(m,u,false,not ready)
            portraitRig=rig
        end
    end
    local mounted=false
    if Pilot.fieldReady(u) then
        mounted=pcall(function()
            populate(true)
            m.Parent=viewport
            assert(Pilot.validateField(u,m),"unapproved preview")
        end)
        if not mounted then m:Destroy() m=model(d.name) end
    end
    if not mounted then populate(false) end
    local box,size=m:GetBoundingBox()
    viewport.Name="ModelPreview"
    viewport.Size=UDim2.fromScale(1,1)
    viewport.BackgroundTransparency=1
    viewport.LightColor=rgb(236,226,215)
    viewport.LightDirection=V(-.4,-.61,d.building and -.79 or .79)
    viewport.Ambient=rgb(161,171,197)
    local cam=Instance.new("Camera")
    cam.FieldOfView=26
    cam.Parent=viewport
    viewport.CurrentCamera=cam
    m.Parent=viewport
    viewport.Parent=parent
    if champion then return m,viewport,portraitRig,size,box.Position,mounted end
    local yaw=d.building and .43 or math.pi-.35
    local depth=math.max(size.Y,math.sqrt(size.X^2+size.Z^2)*.84)*2.85
    local focus=box.Position
    if bust then
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(.5,0)
        corner.Parent=viewport
        depth=size.Y*1.97
        focus=V(0,size.Y*.645,0)
    end
    local function turn(delta)
        yaw+=delta
        local dir=V(math.sin(yaw),d.building and .42 or .19,math.cos(yaw))
        cam.CFrame=CFrame.lookAt(focus+dir.Unit*depth,focus)
    end
    turn(0)
    local view={unit=u,bust=bust,angle=0,mounted=mounted}
    previews[viewport]=view
    local function rotate(delta)
        if view.turn then view.turn(delta) else view.angle+=delta turn(delta) end
    end
    return rotate,viewport,mounted
end
-- A champion acknowledges the crowd, lifts a guard and settles into a bow.
-- The viewport owns every joint. Never write back into an active field actor.
local function championPose(rig,strings,t,formal)
    local function ease(start,duration)
        local u=math.clamp((t-start)/duration,0,1)
        return u*u*(3-2*u)
    end
    local prep=ease(.03,.255)-ease(.29,.24)
    local salute=ease(.23,.4)-ease(1.7,.51)
    local lift=ease(.32,.32)-ease(1.49,.51)
    local pump=ease(.65,.22)-ease(.87,.25)
    local bow=ease(1.73,.38)-ease(2.13,.42)
    local settle=ease(.68,.44)-ease(1.16,.48)
    local hand=if rig.leftHanded then -1 else 1
    local hip=rig[1].at.Position.Y
    local yaw=hand*(.24*prep-.21*salute+.09*settle)
    local torso=cf(0,hip,0)*rot(-.19*prep+.10*salute-.28*bow,yaw,hand*.066*lift)*cf(0,-hip,0)
    local function pose(j,frame,rx,ry,rz)
        j.group:PivotTo(frame*j.at*rot(rx,ry,rz))
    end
    pose(rig.torso,torso,0,0,0)
    if not formal then pose(rig.head,torso,-.13*prep+.13*salute-.19*bow,-yaw*.69,-.052*hand*lift) end
    local kind=rig.kind
    if formal then
        -- The gilded coat hem shares the shoulder meshes. Keep it with
        -- the waist, acknowledge the crowd with a guard and a deep nod.
        pose(rig.arms[hand],torso,.21*salute-.08*prep-.13*pump,hand*.12*lift,hand*.025*salute)
        pose(rig.arms[-hand],torso,.13*salute+.055*bow,0,hand*.026*lift)
        pose(rig.head,torso,-.14*prep+.20*salute-.30*bow-.18*pump,-yaw*.79,-hand*.055*lift)
    elseif kind=="bow" or rig.pairedGrip or kind=="crossbow" then
        -- Both grip points and each authored string move about the same axis.
        local height=rig.arms[1].at.Position.Y
        local frame=torso*cf(0,height,0)*rot(.49*salute-.14*pump-.073*prep,0,.17*lift*hand)*cf(0,-height,0)
        for _,j in rig.arms do pose(j,frame,0,0,0) end
        for _,j in strings do pose(j,frame,0,0,0) end
    elseif kind=="staff" or kind=="spell" then
        -- Anchor the pole and cast the free hand toward the lights.
        local pole=cf(0,hip*(.04+.12*salute),0)
        pose(rig.arms[hand],pole*torso,.16+.23*bow-.12*salute,0,hand*.06*salute)
        pose(rig.arms[-hand],torso,1.72*salute-.44*pump+.16*bow,-hand*.32*lift,-hand*(.12+1.3*lift))
    elseif kind=="fists" or kind=="piston" then
        for _,s in {-1,1} do
            local punch=if s==hand then pump else .35*settle
            pose(rig.arms[s],torso,.32*salute-.17*prep,s*.16*lift,s*(.09+2.21*lift-.56*punch))
        end
    else
        local heavy=kind=="hammer" or kind=="axe"
        local reach=if heavy then .77 elseif kind=="gun" then 1.16 else .86
        pose(rig.arms[hand],torso,reach*salute-.19*prep-.29*pump,hand*.20*lift,hand*(.09+.58*lift))
        pose(rig.arms[-hand],torso,.42*salute+.19*bow,0,-hand*(.08+.32*lift))
    end
    return hand*(.48-.66*ease(0,1.24)+.28*ease(1.42,1))
end

function P.champion(host,code,team)
    local m,viewport,rig,size,center=P.preview(host,code,team,false,true)
    if not (rig and rig.torso and rig.head and rig[1] and rig.arms[1] and rig.arms[-1]) then return end
    local strings={}
    if rig.kind=="bow" then
        for _,p in m:GetDescendants() do
            if p:IsA("BasePart") and p.Name:find("String.",1,true) then
                table.insert(strings,{group=p,at=p:GetPivot()})
            end
        end
    end
    viewport.Active=false
    viewport.LightDirection=V(-.35,-.63,.83)
    viewport.LightColor=team==1 and rgb(255,233,180) or rgb(236,226,255)
    viewport.Ambient=team==1 and rgb(173,167,181) or rgb(166,181,221)
    local cam=viewport.CurrentCamera
    local focus=V(center.X*.26,size.Y*.52,center.Z*.18)
    local depth=math.max(2.94*size.Y,2.26*size.X,1.89*size.Z)
    -- Keep wide outstretched gloves and the longest axe inside the portrait.
    if rig.kind=="fists" then depth*=1.14
    elseif rig.kind=="axe" then depth*=1.12
    elseif rig.kind=="hammer" or rig.kind=="gun" then depth*=1.05 end
    local formal=code=="HC23" or code=="UC09" or code=="HC10" or code=="O00A"
    return function(t)
        local yaw=championPose(rig,strings,t,formal)
        local dir=V(math.sin(yaw),.08,-math.cos(yaw))
        cam.CFrame=CFrame.lookAt(focus+dir.Unit*depth,focus)
    end
end

local Tiers=require(S.HeroTiers)
-- Share the same retryable view for the private exhibit.
function P.exhibit(host,code,team,legendary,index)
    local rotate=P.preview(host,code,team,false)
    local previous=0
    return function(now)
        local yaw=math.sin(now*.86+index)*.32
        if rotate then rotate(yaw-previous) end
        previous=yaw
    end
end
local D=require(S.Selection)
local stage,highlight
local stands={}
local function halo(m,f,r,col)
    if Relief.halo then
        local inlay=Relief.halo(m,f,r,col)
        if inlay then return {inlay} end
    end
    local pieces={}
    for i=1,28 do
        local a=math.pi*i/14
        local b=part(m,V(r*.234,.112,.24),f*rot(0,a,0)*cf(0,0,r),col,neon)
        table.insert(pieces,b)
    end
    return pieces
end
local StandArt=require(script.Parent:WaitForChild("StandArt"))
local touring=false
local Hall=require(script.Parent:WaitForChild("PlazaArt"))
local Court=require(script.Parent:WaitForChild("DraftCourt"))
local draftHits={}
local draftFilter=RaycastParams.new()
draftFilter.FilterType=Enum.RaycastFilterType.Include
local function newStatue(p)
    return model(C.units[p.code].name)
end
local function displayHero(statue,p,locked,intro)
    local _,_,rig=figure(statue,{t=p.t,code=p.code,hero=true,legendaryStand=p.legendary,standScale=p.standScale},false,intro)
    local origin=cf(p.modelX/16,.35+(p.lift or 0),-p.modelY/16)*rot(0,p.angle-math.pi/2,0)
    -- Lock status belongs to the pad and badge. Repainting mesh surfaces here
    -- irreversibly darkened an otherwise valid statue across unlocks.
    statue:PivotTo(origin)
    return UnitMotion.stand(p,rig,origin)
end
local function initialStand(p,locked)
    local statue=newStatue(p)
    if Pilot.fieldReady(p) then
        local ok,idle=pcall(function()
            local pose=displayHero(statue,p,locked,false)
            if p.gallery then StandArt.galleryParts(p,statue,false)
            else Pilot.standParts(p.code,statue) end
            return pose
        end)
        if ok then return statue,idle,true end
        statue:Destroy()
        statue=newStatue(p)
    end
    if p.gallery then
        statue:SetAttribute("GalleryHero",p.code)
        statue:SetAttribute("GalleryTier",p.gallery)
        statue:SetAttribute("GalleryState","Waiting")
    end
    return statue,displayHero(statue,p,locked,true),false
end
local function draftStand(source,locked,previous)
    local tier=Tiers.byCode[source.code] or "Chance"
    local p=Court.display(source,tier)
    local m=model(p.code or "Chance")
    m.Parent=stage
    local label,lip=Court.plinth(m,p,tier,p.code and C.units[p.code].name or "Random",draftHits)
    if not p.code then label.Text="+250 GOLD" end
    local statue,idle,mounted
    if p.code then
        if previous then
            statue,idle=previous.statue,previous.idle
        else
            statue,idle,mounted=initialStand(p,locked)
        end
    end
    return {pad=p,m=m,ring={lip},statue=statue,idle=idle,color=lip.Color,
        detail=previous~=nil or mounted,locked=locked,inscription=label,
        energy=StandArt.energy(m,p,tier)}
end
local function portal(p,locked,previous)
    if touring then return draftStand(p,locked,previous) end
    local m=model(p.code or "Chance")
    local color=p.code and trim[p.t] or rgb(143,255,177)
    if p.legendary then color=p.t==1 and rgb(255,153,40) or rgb(176,122,255) end
    local ring=Relief.pad(m,p,color) or First.sigil(m,cf(0,.32,0),4,color)
    if p.legendary then m:ScaleTo(1.25) end
    m:PivotTo(cf(p.x/16,0,-p.y/16))
    if p.lift then
        local x,z=p.modelX/16,-p.modelY/16
        part(m,V(10,p.lift,10),cf(x,p.lift/2,z),ink,stone,"c")
        part(m,V(10.4,.32,10.4),cf(x,p.lift-.16,z),color,metal,"c")
    end
    m.Parent=stage
    local statue,idle,mounted
    if p.code then
        if previous then
            statue,idle=previous.statue,previous.idle
        else
            statue,idle,mounted=initialStand(p,locked)
        end
    else
        badge(m,m.PrimaryPart,6,"?   +250",color,96,23)
    end
    local tag
    if locked then
        if not p.legendary then color=rgb(116,120,151) end
        local tier=Tiers.byCode[p.code]=="Pass" and "PASS" or "LEGENDARY"
        local ignored
        local preview=p.legendary and game:GetService("RunService"):IsStudio()
        local text=preview and "Legendary\n100 Robux · Preview" or tier
        ignored,tag=badge(m,m.PrimaryPart,p.legendary and 13 or 2,"     "..text,p.legendary and color or ice,
            preview and 134 or tier=="PASS" and 62 or 98,preview and 31 or 19)
        local arch=Instance.new("Frame")
        arch.BackgroundTransparency=1
        arch.Size=UDim2.fromOffset(8,9)
        arch.Position=UDim2.fromOffset(5,3)
        Instance.new("UICorner",arch).CornerRadius=UDim.new(0,4)
        Instance.new("UIStroke",arch).Color=ice
        local latch=Instance.new("Frame")
        latch.BorderSizePixel=0
        latch.BackgroundColor3=ice
        latch.Size=UDim2.fromOffset(12,8)
        latch.Position=UDim2.fromOffset(3,8)
        latch.Parent=tag
        arch.Parent=tag
    elseif p.legendary then
        local ignored
        ignored,tag=badge(m,m.PrimaryPart,13,"LEGENDARY",color,98,19)
    end
    return {pad=p,m=m,ring=ring,statue=statue,idle=idle,color=color,detail=previous~=nil or mounted==true,locked=locked,tag=tag,energy=StandArt.portalEnergy(m,p)}
end
-- Keep one authored, walk-up display per hero. The regular stand loader
-- owns mesh allocation and the six-pose idle budget, including in the hub.
function P.showroom()
    stage=Instance.new("Folder")
    stage.Name="Crossroads"
    stage.Parent=parent
    touring=true
    for _,s in require(S.HubLayout).stations do
        if s.code then
            local pad={x=s.x,y=s.y,modelX=s.modelX,modelY=s.modelY,angle=s.yaw-math.pi/2,
                t=s.side,code=s.code,gallery=s.kind,standScale=s.kind=="Legendary" and 1.12 or .9,lift=s.lift,legendary=s.kind=="Legendary"}
            local statue,idle,mounted=initialStand(pad,false)
            statue.Parent=stage
            table.insert(stands,{pad=pad,statue=statue,idle=idle,locked=false,detail=mounted,
                probeResult=if mounted then "warm-loaded" else "queued",energy=StandArt.galleryEnergy(stage,pad)})
        end
    end
end
function P.pen(t,claims,collection,enemyDraft,walkUp)
    if stage and (stage.Name~=tostring(t) or touring~=walkUp) then
        for _,entry in stands do
            StandArt.cancel(entry)
            if entry.statue then entry.statue:Destroy() end
        end
        stage:Destroy() stage=nil stands={} highlight=nil
        table.clear(draftHits)
        draftFilter.FilterDescendantsInstances={}
    end
    touring=walkUp
    if not t then return end
    if not stage then
        stage=Instance.new("Folder")
        stage.Name=tostring(t)
        stage.Parent=parent
        if touring then
            Court.mount(stage,t,D.court[t])
            draftFilter.FilterDescendantsInstances={stage}
        end
    end
    for i,pad in (touring and D.court or D.pads)[t] do
        local locked=pad.code~=nil and not Tiers.available(pad.code,collection,enemyDraft)
        local entry=stands[i]
        if not entry or entry.locked~=locked then
            -- A walk-up unlock changes only the plate. Keep the mounted statue.
            local previous=entry and entry.detail and entry or nil
            if entry then
                StandArt.cancel(entry)
                if highlight==entry then highlight=nil end
                if touring then
                    for _,child in entry.m:GetDescendants() do draftHits[child]=nil end
                end
                entry.m:Destroy()
                if not previous then entry.statue:Destroy() end
            end
            entry=portal(pad,locked,previous)
            if previous then entry.mountId,entry.probeResult=previous.mountId,previous.probeResult end
            stands[i]=entry
        end
        local taken=claims[entry.pad.code] or false
        if touring and entry.pad.code then
            Court.caption(entry.inscription,Hall.caption(entry.pad.code,locked,taken,collection))
        end
        if entry.taken~=taken then
            if taken then StandArt.cancel(entry) end
            entry.taken=taken
            if entry.tag then entry.tag.Enabled=not taken end
            if entry.statue then entry.statue.Parent=if taken then nil else stage end
            if touring then
                local rim=entry.ring[1]
                rim.Material=taken and stone or neon
                rim.Color=taken and steel or entry.color
                continue
            end
            for _,piece in entry.ring do
                piece.Color=taken and steel or entry.color
                piece.Material=taken and stone or neon
                piece.Transparency=taken and .7 or 0
            end
            for _,b in entry.m:GetChildren() do
                if b:IsA("BasePart") and b~=entry.ring and b.Material==neon then b.Transparency=taken and 1 or 0 end
            end
            Relief.state(entry,taken,entry==highlight)
        end
    end
end
function P.closest(point)
    -- Hub displays use the HubScene interaction volumes, not draft rings.
    if stage and stage.Name=="Crossroads" then return end
    local best,score
    local cam=workspace.CurrentCamera
    local hit
    if touring then
        local ray=cam:ViewportPointToRay(point.X,point.Y)
        local result=workspace:Raycast(ray.Origin,ray.Direction*300,draftFilter)
        hit=result and draftHits[result.Instance]
    end
    for _,s in stands do
        if s.taken then continue end
        local pad=s.pad
        if touring then
            if hit==pad then best=s break end
            continue
        end
        for j=1,2 do
            local v=j==1 and V(pad.x/16,.6,-pad.y/16) or V(pad.modelX/16,4+(pad.lift or 0),-pad.modelY/16)
            local pixel,visible=cam:WorldToViewportPoint(v)
            if visible then
                local d=(pixel.X-point.X)^2+(pixel.Y-point.Y)^2
                local limit=math.max(13,cam.ViewportSize.Y/pixel.Z*6)
                if d<limit^2 and (not score or d<score) then best=s score=d end
            end
        end
    end
    if best~=highlight then
        if highlight and not highlight.taken then for _,b in highlight.ring do b.Color=highlight.color end end
        highlight=best
        if best and not best.locked then for _,b in best.ring do b.Color=rgb(35,255,241) end end
    end
    return best and best.pad
end

local arrows={}
function P.trail(seat,pad)
    local at=seat and V(seat.x/16,.85,-seat.y/16)
    local direction=pad and at and (V(pad.x/16,.85,-pad.y/16)-at)
    local total=direction and math.clamp(math.floor((direction.Magnitude-6)/5),0,5) or 0
    for i=1,5 do
        local pair=arrows[i]
        if i<=total then
            if not pair then
                pair={}
                for _,k in {-1,1} do
                    pair[k]=part(parent,V(1.93,.13,.47),cf(),rgb(71,255,167),neon)
                end
                arrows[i]=pair
            end
            local pos=at+direction.Unit*(3.6+i*4.4)
            local f=CFrame.lookAt(pos,pos+direction)
            for _,k in {-1,1} do
                pair[k].CFrame=f*cf(.77*k,0,0)*rot(0,-.56*k,0)
                pair[k].Transparency=.12+.11*math.sin(i*1.1-os.clock()*6)
            end
        elseif pair then
            pair[-1].Transparency=1 pair[1].Transparency=1
        end
    end
end

local actors={}
-- Only resolved local actors from the current visible frame may be outlined.
local outline=Instance.new("Highlight")
outline.Name="Enemy order"
outline.DepthMode=Enum.HighlightDepthMode.Occluded
outline.FillTransparency=1
outline.OutlineColor=rgb(255,103,79)
outline.OutlineTransparency=.08
outline.Enabled=false
outline.Parent=workspace
local marked
function P.highlightEnemy(uid,team)
    local a=uid and actors[uid]
    local model=a and a.artTeam~=team and a.m.Parent and a.m or nil
    marked=model and uid or nil
    if outline.Adornee~=model then outline.Adornee=model end
    outline.Enabled=model~=nil
end
local healthy,warn,critical=rgb(110,249,47),rgb(255,212,45),rgb(255,56,50)
local function vitality(h)
    return if h>.5 then warn:Lerp(healthy,2*h-1) else critical:Lerp(warn,2*h)
end

-- Test each planted foot before consuming a pooled print or a cooldown.
local tracks={}
local trackCenter,trackTime,trackOwner
local touchOnly=game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
local ownerSlots=if touchOnly then 6 else 8
local ownerCursor,otherCursor,nextOther,nextFade=0,0,0,0
local function fadeTracks(now,force)
    if not force and now<nextFade then return end
    nextFade=now+.08
    for _,slot in tracks do
        if not slot.actor then continue end
        local age=now-slot.born
        if not trackCenter or actors[slot.uid]~=slot.actor or age>=slot.life then
            slot.part.Parent=nil
            slot.actor=nil
        else
            slot.part.Transparency=.18+.82*(age/slot.life)^1.6
        end
    end
end
local function stamp(uid,a,f,side,now)
    local own=uid==trackOwner
    if not own and (touchOnly or now<nextOther) then return end
    if (f.Position-trackCenter).Magnitude>40 then return end
    local hip=a.legs[side].at.Position
    local trail=(a.cycle%.5)*a.stride
    local foot=f*cf(hip.X,0,hip.Z+trail)
    local pos=foot.Position
    local y=Surface.height(pos.X,pos.Z)
    if a.strideSide==side and now-(a.printAt or 0)<.34 then return end
    if a.legend and ContactArt.step(a,foot,y,side,now) then
        a.strideSide,a.printAt=side,now
        if not own then nextOther=now+.09 end
        return
    end
    if not y then return end
    local index
    if own then
        ownerCursor=ownerCursor%ownerSlots+1
        index=ownerCursor
    else
        nextOther=now+.09
        otherCursor=otherCursor%4+1
        index=ownerSlots+otherCursor
    end
    local slot=tracks[index]
    if not slot then
        local p=part(nil,if own then V(.62,.018,1.12) else V(.46,.018,.88),cf(),rgb(66,99,140))
        p.Name="Snow print"
        slot={part=p}
        tracks[index]=slot
    end
    a.strideSide,a.printAt=side,now
    local size=math.clamp((a.hip or 1.7)/1.75,.80,1.32)
    slot.part.Size=V(.66*size,.018,1.12*size)
    slot.uid,slot.actor,slot.born=uid,a,now
    slot.life=if own then 1.65 else .8
    slot.part.CFrame=(foot+V(0,y+.013-pos.Y,0))*rot(0,-side*.19,0)
    slot.part.Transparency=.18
    slot.part.Parent=parent
end
function P.gates()
    for _,g in L.gates do
        local r=L.regions[g[2]]
        local x,z=(r[1]+r[3])/32,-(r[2]+r[4])/32
        Surface.block(x,z,7.5,7.5)
        local m=model(g[2])
        local col=trim[g[1]]
        local sun=g[1]==1
        local hue=if sun then rgb(255,208,114) else rgb(188,159,255)
        local lens=if sun then rgb(93,212,235) else rgb(136,194,255)
        local rim=if sun then gold else rgb(168,174,216)
        if not Relief.transit(m,hue) then First.sigil(m,cf(0,.236,0),3.75,hue) end
        local bowl=part(m,V(4.61,.083,4.61),cf(0,.518,0),lens:Lerp(ink,.792),metal,"c")
        bowl.Name="Transit pool"
        bowl.CastShadow=false
        local core=part(m,V(.69,.115,.69),cf(0,.669,0)*rot(0,math.pi/4,0),lens,neon)
        core.Name="Transit heart"
        local anchor=Instance.new("Attachment")
        anchor.Name="TransitOrigin"
        anchor.Position=V(0,.76,0)
        anchor.Parent=m.PrimaryPart
        -- Four squat cardinal pylons leave the center and its existing attachment clear.
        local finish=if sun then rgb(255,238,213) else rgb(199,207,255)
        for k=0,3 do
            local f=rot(0,k*math.pi/2,0)*cf(0,0,3.26)
            if not Relief.pylon(m,f,finish) then First.pylon(m,f,finish) end
            part(m,V(.43,.43,.137),f*cf(0,.793,.611)*rot(0,0,math.pi/4),hue,neon)
        end
        local label=g[3]:find("Copy$") and not g[3]:find("2_Copy") and "Front" or g[3]:find("11$") and "Base" or "Return"
        badge(m,m.PrimaryPart,6,label,col,70,16)
        m:PivotTo(cf(x,0,z)) m.Parent=parent
        Portal.bind(g[2],anchor)
    end
end
-- Reuse the existing contact cylinders. Their long axis stays down-sun
-- even when a miniature turns, leans or lifts above its interpolated root.
local shadeFrame
local function ground(contact,pos)
    if not shadeFrame then
        local sun=game:GetService("Lighting"):GetSunDirection()
        local away=V(-sun.X,0,-sun.Z)
        if away.Magnitude<.01 then away=V(1,0,0) end
        shadeFrame=CFrame.lookAt(V(0,0,0),away)*rot(0,0,math.pi/2)
    end
    contact.CFrame=shadeFrame+V(pos.X,.238,pos.Z)+shadeFrame.LookVector*(contact.Size.Z*.19)
end
local function create(u,mine,origin,tier,transaction)
    local m=model(u.name)
    if transaction then transaction.model=m end
    local pending=(transaction and transaction.fallback) or not Pilot.fieldReady(u)
    if u.building and pending then m:SetAttribute("FieldPending",true) end
    if u.building and Shops.isShop(u.code) then
        Shops.build(m,u,part)
        for _,b in m:GetDescendants() do
            if b:IsA("BasePart") and b.Transparency<1 then
                b.CanQuery=true
                b:SetAttribute("Vendor",u.uid)
            end
        end
        if pending then
            -- Keep the native storefront and the exact same vendor targets.
            -- ShopBuildings.bay already builds one connected segment per vendor.
            local marker=Instance.new("Folder")
            marker.Name="Awaiting mesh"
            marker:SetAttribute("Design",u.code)
            marker.Parent=m
            for _,b in m:GetDescendants() do
                if b:IsA("Light") or b:IsA("ParticleEmitter") or b:IsA("Smoke") then
                    b:Destroy()
                elseif b:IsA("BasePart") then
                    b.CastShadow=false
                end
            end
        elseif not Pilot.shopSurface(m,u,nil,storefronts) then
            First.shop(m,u,Shops.bounds(u.code),Shops.accent(u.code))
        end
        m:PivotTo(origin)
        m.Parent=storefronts
        Mesh.attach(m,u)
        return {m=m,mine=u.mine,code=u.code,level=u.level,now=origin,to=origin,from=origin}
    end
    -- A cosmetic child keeps the actor pivot, halo and shadow outside ScaleTo.
    local skin
    if tier=="Pass" or tier=="Legendary" then
        skin=model(u.name)
        skin.Parent=m
    end
    local h,show,legs,weapon,size
    if u.code=="efon" then h,show,legs,weapon,size=selector(m,u.t,pending) elseif u.building then h,show=base(m,u) else h,show,legs,weapon,size=figure(skin or m,u,mine,pending) end
    local objectiveRadius
    if u.building and (u.code=="hhou" or u.code=="uzig" or u.code=="o007") then
        h=Towers.objective(m,u,h)
        objectiveRadius=m:GetAttribute("ObjectiveRadius")
    end
    local contact
    if not u.building and u.code~="efon" then
        local w=if u.hero then 3.05 else 2.08
        contact=part(m,V(w,.046,w*1.64),cf(),rgb(32,39,78),Enum.Material.SmoothPlastic,"c")
        contact.Name="Ground contact"
        contact.Transparency=.58
        contact.CastShadow=false
    elseif u.building then
        local foot=m:FindFirstChild("Foot shadow")
        if foot then
            foot.Size*=V(1,1.06,1.34)
            foot.Transparency=.49
            foot.Color=rgb(32,39,78)
            contact=foot
        end
    end
    if mine then halo(m,cf(0,.48,0),3.55,rgb(66,255,139)) end
    local title=u.code=="efon" and (mine and "YOU" or u.name) or show and (u.hero and tostring(u.level).."   "..u.name or u.name) or nil
    local bar=u.code~="efon" and not (show and u.building and u.code:sub(1,1)=="n") and (u.hero and 66 or u.building and 47 or 30) or nil
    local color=u.code=="efon" and ice or (mine and rgb(107,255,159) or trim[u.t])
    local fill,plate=badge(m,m.PrimaryPart,h,title,color,156,title and 23 or 7,bar)
    if title=="YOU" then badge(m,m.PrimaryPart,h-2,"▼",ice,40,18) end
    m:PivotTo(origin)
    if contact then ground(contact,origin.Position) end
    m.Parent=parent
    return {m=m,skin=skin,contact=contact,mine=u.mine,code=u.code,bar=fill,badgeHeight=h,objectiveRadius=objectiveRadius,plate=plate,plateWidth=title and 156 or bar,legs=legs,weapon=weapon,size=size,to=origin,from=origin,strike=u.strike,level=u.level,now=origin}
end
-- Cull overlapping actor plates once per snapshot, independently of health sampling.
local function placePlates(rows)
    table.sort(rows,function(a,b)
        if a.priority~=b.priority then return a.priority>b.priority end
        return a.uid<b.uid
    end)
    local used={}
    for _,row in rows do
        local free=true
        for _,p in used do
            if math.abs(p.x-row.x)<p.w+row.w and math.abs(p.y-row.y)<p.h+row.h then
                free=false
                break
            end
        end
        -- Lift an overlapping hero label by one row before resorting to bar only.
        local lift=0
        if not free and row.text and row.priority>=3 then
            local y=row.y-2*row.h
            free=y>row.h
            for _,p in used do
                if math.abs(p.x-row.x)<p.w+row.w and math.abs(p.y-y)<p.h+row.h then free=false break end
            end
            if free then lift=2*row.h row.y=y end
        end
        if row.text then row.gui.SizeOffset=Vector2.new(0,lift/row.gui.Size.Y.Offset) end
        -- Keep the health bar when only the name collides.
        if not free and row.text and row.bar then
            row.text.Visible=false
            row.w,row.y,row.h=row.bar/2+2,row.y+row.h-5,4
            free=true
            for _,p in used do
                if math.abs(p.x-row.x)<p.w+row.w and math.abs(p.y-row.y)<p.h+row.h then free=false break end
            end
        end
        row.gui.Enabled=free
        if free then table.insert(used,row) end
    end
end
-- Only tint names already visible to this camera. Health fills stay independent.
local function heroName(u,me)
    local name=tostring(u.level).."   "..u.name
    if not me or (me.t~=1 and me.t~=2) or (u.t~=1 and u.t~=2) then
        return name,rgb(225,232,239)
    end
    if u.uid==me.uid then return "YOU   "..name,rgb(136,255,174) end
    if u.t==me.t then return name,rgb(90,238,131) end
    return name,rgb(255,83,83)
end
local function queuePlate(rows,a,u,me,camera)
    local gui=a.plate
    if not gui or not a.plateWidth or u.code=="efon" then return end
    local priority=me and u.uid==me.uid and 5 or (marked==u.uid or me and me.target==u.uid) and 4
        or u.hero and 3 or u.hp<u.maxHp and 2 or u.building and 1 or 0
    if priority==0 then gui.Enabled=false return end
    if a.objectiveRadius then
        -- Select a visible point on this same shaft when the crown is
        -- cropped by a close zoom. Never pin an offscreen actor to the HUD.
        for _,fraction in {1,.72,.46,.25,.10} do
            local offset=V(0,a.badgeHeight*fraction,0)
            local q,seen=camera:WorldToViewportPoint(a.now.Position+offset)
            gui.StudsOffsetWorldSpace=offset
            if seen and q.Y>28 then break end
        end
    end
    local p,onScreen=camera:WorldToViewportPoint(a.now.Position+gui.StudsOffsetWorldSpace)
    if not onScreen then gui.Enabled=false return end
    local text=gui:FindFirstChildOfClass("TextLabel")
    local width=a.plateWidth
    local bar=a.bar and a.bar.Parent.Size.X.Offset
    if text then
        if u.hero then text.Text,text.TextColor3=heroName(u,me) end
        local small=camera.ViewportSize.Y<600
        local important=priority>=4
        text.TextSize=important and (small and 12 or 14) or (small and 10 or 12)
        text.Visible=true
        text.TextTransparency=important and 0 or u.hero and .04 or .22
        text.TextStrokeTransparency=important and .1 or .25
        text.TextTruncate=Enum.TextTruncate.AtEnd
        if a.labelSize~=text.TextSize or a.labelName~=text.Text then
            a.labelSize,a.labelName=text.TextSize,text.Text
            local measured=game:GetService("TextService"):GetTextSize(text.Text,text.TextSize,text.Font,Vector2.new(2048,64))
            a.labelWidth=math.max(bar or 0,math.min(width,math.ceil(measured.X)+10))
        end
        width=a.labelWidth
        gui.Size=UDim2.fromOffset(width,math.max(18,text.TextSize+9))
    end
    table.insert(rows,{uid=u.uid,gui=gui,text=text,bar=bar,x=p.X,y=p.Y,w=width/2+2,h=gui.Size.Y.Offset/2+2,priority=priority})
end
-- A live model is independent of cache residency. Only its first promotion needs a quiet snapshot.
local function same(a,u)
    return a.code==u.code and a.mine==u.mine and a.artTeam==u.t
end
local function stableDetail(a,u,detail,now)
    if not a then return detail end
    if not same(a,u) then return detail end
    if a.detail then return true end
    if not detail or u.building then
        a.pendingGain=nil
        return detail
    end
    local seen=a.pendingGain
    a.pendingGain=true
    if (not seen and not u.hero) or a.strike~=u.strike then return false end
    if a.pulse and a.duration and now-a.pulse<a.duration then return false end
    return true
end

-- Round-robin the pen on the existing snapshot clock. Never reorder pads.
local standIndex=0
local ShowroomIdle=require(script.Parent:WaitForChild("ShowroomIdle"))
local function idleStands(now,center)
    local count=#stands
    local budget=6
    for _=1,count do
        standIndex=standIndex%count+1
        local entry=stands[standIndex]
        local a=entry.idle
        if a and not entry.taken and (not a.idleDue or now>=a.idleDue)
            and vector.magnitude(center-a.now.Position)<62 then
            if entry.pad.gallery and entry.detail then
                ShowroomIdle(a,now,center,entry.pad.gallery,UnitMotion.idle)
            else
                UnitMotion.idle(a,now,center)
            end
            budget-=1
            if budget==0 then break end
        end
    end
end

-- A culled opaque actor can cross the 225-stud edge repeatedly while the
-- camera follows the front. Keep a small number of those SAME instances
-- unparented. No replicas, hidden frames, selection targets or effect hooks.
local edge={}
local function park(a,u)
    a.m.Parent=nil
    edge[u.uid]=a
    actors[u.uid]=nil
end
local function edgeUpdate(s,center)
    if not next(edge) then return end
    local keep={}
    for _,u in s.units do
        local a=edge[u.uid]
        if not a or not same(a,u) or (a.home and not Pilot.home(u)) then continue end
        local pos=V(u.x/16,0,-u.y/16)
        local distance=(pos-center).Magnitude
        if distance<=225 or Pilot.inView(u) then
            local f=cf(pos)*rot(0,u.building and 0 or u.angle-math.pi/2,0)
            a.from,a.now,a.to,a.strike=f,f,f,u.strike
            a.accentStamp,a.sampleTime,a.pulse,a.style=nil,nil,nil,nil
            if a.home then
                -- Keep the original vendor raycast folder and the raised Sun bay pivots.
                a.m.Parent=if Shops.isShop(u.code) then storefronts else parent
            else
                a.m:PivotTo(f)
                a.m.Parent=parent
            end
            actors[u.uid]=a
            Pilot.record(a,u)
            edge[u.uid]=nil
        elseif (if a.home then Pilot.home(u) else a.across or distance<=280) then keep[u.uid]=a end
    end
    for id,a in edge do
        if a.reserve then keep[id]=a elseif not keep[id] then a.m:Destroy() end
    end
    edge=keep
end
function P.duelPreviews()
    for label,view in previews do
        local u=view.unit
        if not label.Parent then previews[label]=nil
        elseif not view.mounted and os.clock()>=(view.retry or 0) and Pilot.fieldReady(u) then
            local ok,turn,candidate,mounted=pcall(P.preview,label.Parent,u.code,u.t,view.bust)
            if ok and mounted then
                view.turn=turn
                view.turn(view.angle)
                previews[label]=nil
                label:Destroy()
            else
                if candidate then previews[candidate]=nil candidate:Destroy() end
                view.retry=os.clock()+2
            end
        end
    end
end
function P.update(s,center)
    Feedback.sync(s.phase)
    BastionFall.begin(s.phase)
    local release=Pilot.galleryRelease(stands)
    if release then
        -- Only under hard pressure and well outside the frustum. Construct
        -- the existing loading marker before releasing its editable owner.
        local p=release.pad
        local waiting=newStatue(p)
        local idle=displayHero(waiting,p,false,true)
        waiting:SetAttribute("GalleryHero",p.code)
        waiting:SetAttribute("GalleryTier",p.gallery)
        waiting:SetAttribute("GalleryState","Waiting")
        waiting.Parent=stage
        release.statue:Destroy()
        release.statue,release.idle,release.detail=waiting,idle,false
        release.deferred,release.outSince,release.probeResult=true,nil,"editable-pressure"
    end
    Pilot.observe(s,center,stands,actors,previews,edge)
    edgeUpdate(s,center)
    for label,view in previews do
        local u=view.unit
        if not label.Parent then previews[label]=nil
        elseif not view.mounted and os.clock()>=(view.retry or 0) and Pilot.fieldReady(u) then
            local ok,turn,candidate,mounted=pcall(P.preview,label.Parent,u.code,u.t,view.bust)
            if ok and mounted then
                view.turn=turn
                view.turn(view.angle)
                previews[label]=nil
                label:Destroy()
            else
                if candidate then previews[candidate]=nil candidate:Destroy() end
                view.retry=os.clock()+2
            end
        end
    end
    for _,entry in stands do
        StandArt.update(entry,stage,newStatue,displayHero)
    end
    WeaponFX.begin()
    local visible,halls={},{}
    local waitingBays={}
    local saved=0
    local across={}
    local warmBudget=2
    for _,a in edge do
        saved+=1
        if a.across then across[a.across]=true end
    end
    local plates={}
    local camera=workspace.CurrentCamera
    local now=os.clock()
    Pulse.collect(s)
    ContactArt.sync(s,center,parent,part,now)
    if #stands>0 then idleStands(now,center) end
    for _,u in s.units do
        local pos=V(u.x/16,0,-u.y/16)
        local distance=(pos-center).Magnitude
        if distance>225 and not u.hero and not Pilot.inView(u) then
            local prior=actors[u.uid]
            -- A portal can cross the entire loading radius in one snapshot.
            -- Park the actual display, never a duplicate or a queryable proxy.
            if saved<24 and not edge[u.uid] then
                if not prior and warmBudget>0 and Pilot.warm(u) then
                    warmBudget-=1
                    local tx={}
                    local ok,value=pcall(function()
                        local candidate=create(u,false,cf(pos),nil,tx)
                        assert(Pilot.validateField(u,candidate.m))
                        return candidate
                    end)
                    if ok then
                        prior=value
                        prior.detail,prior.artTeam,prior.opaque=true,u.t,true
                    elseif tx.model then
                        tx.model:Destroy()
                    end
                end
                if prior and prior.opaque and same(prior,u) then
                    prior.home=Pilot.home(u)
                    -- Reserve room for the ten home actors. One detached donor
                    -- per design/team can cross a portal while still replicated.
                    local key=prior.code..":"..u.t
                    prior.across=if saved<14 and prior.reference and not across[key] then key else nil
                    if prior.across then across[key]=true end
                    if prior.home or prior.across or distance<=280 then
                        park(prior,u)
                        saved+=1
                    end
                end
            end
            continue
        end
        visible[u.uid]=true
        local a=actors[u.uid]
        local tier=Power.tier(s,u)
        local priorActor=a
        local detail=stableDetail(a,u,Pilot.fieldReady(u),now)
        local target=cf(pos)*rot(0,u.building and 0 or u.angle-math.pi/2,0)
        if a and not same(a,u) then a.m:Destroy() a=nil end
        if detail and (not a or not a.detail) then
            local own=u.mine or (s.self and s.self.uid==u.uid)
            a=FieldArt.upgrade(a,create,Pilot.validateField,u,own,target,tier,now)
            if a~=priorActor then
                -- Preserve Impact.health continuity across a validated upgrade.
                if a.detail and priorActor and not u.building and same(priorActor,u) then
                    a.sampleHp,a.sampleTime=priorActor.sampleHp,priorActor.sampleTime
                    a.sampleTeam,a.sampleMax=priorActor.sampleTeam,priorActor.sampleMax
                    a.nextSign=priorActor.nextSign
                end
                actors[u.uid]=a
                if a.detail then Pilot.record(a,u) end
            end
        end
        if a and a.level~=u.level then
            a.level=u.level
            local title=u.hero and a.plate and a.plate:FindFirstChildOfClass("TextLabel")
            if title then title.Text=tostring(u.level).."   "..u.name end
        end
        if not a then
            a=create(u,u.mine or (s.self and s.self.uid==u.uid),target,tier,{fallback=true})
            a.detail=detail
            if detail then Pilot.record(a,u) end
            actors[u.uid]=a
        end
        if s.phase=="fight" and camera then queuePlate(plates,a,u,s.self,camera)
        elseif a.plate then a.plate.Enabled=true end
        a.artTeam=u.t
        if u.building then a.siteX,a.siteY=u.x,u.y end
        if u.building and Towers.has(u.code) then Towers.bind(a.m,u) end
        if s.phase=="fight" and s.time and a.bar and not u.building then
            Impact.health(part,parent,a,u,pos,s.time,Pulse.receipt(u.uid))
        else
            a.sampleTime=nil
            a.nextSign=nil
        end
        if u.code=="nC05" and Pilot.isHallBay(u) then
            if a.detail then
                halls[u.t]=true
            else
                table.insert(waitingBays,a)
            end
        end
        if a.bar then
            local h=math.clamp(u.hp/u.maxHp,0,1)
            if a.barTeam~=u.t then
                a.barTeam=u.t
                a.bar.Parent.BorderColor3=trim[u.t] or ink
                a.bar.Parent.BorderSizePixel=1
            end
            a.bar.BackgroundColor3=vitality(h)
            a.bar.Size=UDim2.new(h,-1,1,-2)
        end
        if u.building and Towers.has(u.code) and a.strike~=u.strike then
            a.strike=u.strike
            Towers.fire(a.m,u)
        end
        if not u.building then
            a.wasHero=u.hero
            UnitMotion.observe(a,target,now,s.time,u.strike,u.uid,s.self,priorActor)
            a.visualTier=tier
            if a.skin then Power.observe(a,s,u,tier,now) end
            ContactArt.observe(a,u,s,now,UnitMotion)
            if a.wasHero and not a.motionActive then UnitMotion.idle(a,now,center) end
            if a.strike~=u.strike then
                a.swung=now a.strike=u.strike
                if u.code=="n007" then
                    -- No melee target in Frame. Place the cue ahead at peak swing.
                    Impact.contact(part,parent,target:PointToWorldSpace(V(0,2.85,-3.5)),trim[u.t],math.max(0,(a.motionContactAt or now+.125)-now),a.m)
                end
                if (pos-center).Magnitude<50 and (C.units[u.code] and C.units[u.code].range<=200) then
                    local cue=if a.style=="axe" then "axe" elseif a.style=="sword" or a.style=="sunblade" then "sword" else nil
                    if not Feedback.cue(cue,pos) then feedback("steel",u.hero and .9 or .45,pos) end
                    if u.hero and u.code~="n007" and s.phase=="fight" then
                        -- Use the generic arc only without a tracked weapon.
                        local tip,kind,hub=ContactArt.tip(a,Figures)
                        if tip and kind=="blade" and not a.casting and (a.style=="sword" or a.style=="sunblade") then
                            a.edgeStart,a.edgeHub,a.cutTime=tip,hub,now
                        elseif not tip then
                            a.edgeStart,a.edgeHub,a.cutTime=nil,nil,now
                        end
                    end
                end
            end
        end
        WeaponFX.observe(a,u,now)
    end
    if marked and (not visible[marked] or not s.self or s.phase~="fight"
        or actors[marked].artTeam==s.self.t or actors[marked].m~=outline.Adornee) then
        P.highlightEnemy(nil)
    end
    s.artCasts=s.artCasts or (s.self and s.self.artCasts)
    if s.artCasts then
        for _,cast in s.artCasts do
            local id=cast[1]
            if visible[id] and (not s.self or id~=s.self.uid) and cast[4]~=false
                and cast[2]~="AHca" and cast[2]~="AHfa" and actors[id].pulse~=now then
                UnitMotion.cast(actors[id],now)
            end
        end
    end
    placePlates(plates)
    local parked={}
    for _,a in edge do
        if a.code=="nC05" then parked[a.artTeam]=true end
    end
    Pilot.trimHalls(halls,parked,storefronts)
    -- A validated facade covers every fixed bay on its own team. A bay
    -- can still be on retry, or enter view after the template was evicted.
    for _,bay in waitingBays do
        local covered=halls[bay.artTeam]==true
        if covered~=(bay.covered==true) then
            bay.covered=covered
            for _,piece in bay.m:GetDescendants() do
                if piece:IsA("BasePart") and piece.Transparency<1 then
                    piece.LocalTransparencyModifier=if covered then 1 else 0
                elseif piece:IsA("BillboardGui") and piece.Name=="ShopName" then
                    bay.signOffset=bay.signOffset or piece.StudsOffsetWorldSpace
                    piece.StudsOffsetWorldSpace=if covered then V(8,25.36,-2.3) else bay.signOffset
                end
            end
        end
    end
    Pilot.trace(s,actors,center,now)
    FieldArt.trace(s,actors,now,Pilot.describeField)
    UnitMotion.clean(visible,s.phase)
    for k,a in actors do
        if not visible[k] then
            if a.siteX then BastionFall.removed(a,s.phase) end
            if a.power then Power.clear(a) end
            if a.contact then a.contact.Transparency=1 end
            if not UnitMotion.retire(a,k,s,center,now) then a.m:Destroy() end
            actors[k]=nil
        end
    end
    trackOwner=s.self and s.self.uid
    trackCenter=s.phase=="fight" and s.time and (not trackTime or s.time>=trackTime)
        and workspace:GetAttribute("DisableSnowTracks")~=true and center or nil
    trackTime=s.time
    fadeTracks(now,true)
    local viewing=s.phase=="fight" and camera and camera.CFrame.Position
    Towers.sight(actors,viewing,s.self and actors[s.self.uid],actors[marked or (s.self and s.self.target)])
    WellLight.sync(s,actors,now)
    Portal.sync(s,actors,now)
    ContactArt.confirmed(s,actors,now)
    Art.sync(s,actors,center,parent,trim)
    HeroFX.sync(s,actors,now,parent)
    if s.preparation then return Pilot.prepared(s,edge) end
end
local function progress(a,now)
    return if a.travelTime>0 then math.clamp((now-a.time)/a.travelTime,0,1) else 1
end
-- Sample the visible root before bob and attack offsets. Never extrapolate.
function P.followPosition(uid,now)
    local a=actors[uid]
    if a and a.time then
        return a.from.Position:Lerp(a.to.Position,progress(a,now))
    end
end
-- Read only the displayed actor. Never include parked models, VFX or nameplates.
function P.selectionBounds(uid)
    local a=actors[uid]
    if a and a.now then
        return a.now.Position,a.badgeHeight,a.size,a.objectiveRadius
    end
end
function P.render(now)
    FieldArt.render(now)
    if stage then
        StandArt.render(now)
        for _,entry in stands do
            if entry.energy then entry.energy(entry,now) end
        end
    end
    UnitMotion.falls(now)
    BastionFall.render(now)
    fadeTracks(now,false)
    for id,a in actors do
        if a.power then Power.draw(a,now) end
        if not a.motionActive then continue end
        local prior=a.cycle
        local body=UnitMotion.advance(a,now)
        if body then
            a.m:PivotTo(body)
            if a.contact then ground(a.contact,a.now.Position) end
            UnitMotion.pose(a,body)
            ContactArt.pose(a,now,Figures)
            if trackCenter and (prior<.5)~=(a.cycle<.5) and a.legs and a.legs[-1] and a.legs[1]
                and a.style~="beast" and a.style~="spider" and a.style~="tide" and a.style~="cart"
                and a.style~="wing" and a.style~="glider" and a.style~="trident" and a.code~="uaco"
                and (a.cycle-prior)%1<.5 then
                stamp(id,a,a.now,if a.cycle<.5 then 1 else -1,now)
            end
        end
    end
    WellLight.render(now,parent)
    Portal.render(now,parent)
    Art.render(now)
    ContactArt.render(now)
    HeroFX.render(now)
end
local colors={heal=rgb(86,255,161),level=gold,fire=rgb(255,99,31),frost=rgb(123,233,255),poison=rgb(151,221,40),blink=rgb(175,107,255),fall=rgb(252,125,45)}
function P.effect(key,x,y,x2,y2,t,flight)
    local col=colors[key] or trim[t] or ice
    local start=V(x/16,2.85,-y/16)
    local finish=V((x2 or x)/16,2.85,-(y2 or y)/16)
    local camera=workspace.CurrentCamera
    local portal=key=="blink" and x==x2 and y==y2 and Portal.blink(x,y,t,os.clock())
    if not camera or (start-camera.CFrame.Position).Magnitude>330 then return end
    local towerCode
    if key=="bolt" then start,col,towerCode=Towers.origin(start,col,finish) end
    local rig,shooter
    if not towerCode then
        local origin,kind,actor=WeaponFX.launch(key,x,y,x2,y2,t)
        if actor then
            start,rig,shooter=origin or start,kind,actor
        end
    end
    local cue
    if portal then cue="portal"
    elseif key=="frost" then cue="ice_spell"
    elseif key=="bolt" then
        if towerCode then cue="tower"
        elseif rig=="cart" or (shooter and shooter.style=="cart") then cue="cannon"
        elseif rig=="bow" or rig=="staff" then cue=rig end
    end
    if key~="fire" and not Feedback.cue(cue,if key=="frost" then finish else start) then
        feedback(key,.8,finish)
    end
    -- Cosmetic tower overlay: the original contact/flash route remains the
    -- fallback if the native visual pool is busy or the code is unsupported.
    if key=="bolt" and towerCode then
        local floor=Surface.height(finish.X,finish.Z) or .36
        if TowerSpellFX.play(parent,towerCode,start,finish,floor,flight) then return end
    end
    if portal or Art.covered(key,start,finish,trim[t]) then return end
    if not towerCode and shooter then HeroFX.launch(key,start,finish,shooter,rig,os.clock(),flight) end
    ContactArt.ground(key,start,finish,os.clock())
    if key=="fall" then
        Impact.fall(part,parent,finish,trim[t] or trim[0])
        BastionFall.play(parent,x2 or x,y2 or y,t,Surface.height(finish.X,finish.Z) or .36,os.clock())
        return
    end
    if Art.flash(key,start,finish,key=="bolt" and col or trim[t] or ice,nil,towerCode and "tower" or rig,towerCode and WeaponFX.crystal(x,y,t),shooter,flight) then
        if towerCode=="owtw" then Impact.contact(part,parent,finish,trim[t],.17) end
        return
    end
    if key=="bolt" or (start-finish).Magnitude>.4 then
        local aim=if (finish-start).Magnitude>.01 then CFrame.lookAt(start,finish) else cf(start)
        local p=part(parent,V(1.21,1.21,2.04),aim,col,neon,"s")
        local a,b=Instance.new("Attachment"),Instance.new("Attachment")
        a.Position,b.Position=V(-.53,0,0),V(.53,0,0)
        a.Parent,b.Parent=p,p
        local trail=Instance.new("Trail")
        trail.Attachment0,trail.Attachment1=a,b
        trail.FaceCamera=true
        trail.Color=ColorSequence.new(col,col:Lerp(rgb(53,42,93),.68))
        trail.Lifetime=.065
        trail.WidthScale=NumberSequence.new(1,0)
        trail.Transparency=NumberSequence.new(.24,1)
        trail.Parent=p
        local travel=flight or .17
        Tween:Create(p,TweenInfo.new(travel,Enum.EasingStyle.Linear),{Position=finish}):Play()
        Debris:AddItem(p,travel+.01)
        if key=="bolt" then
            if towerCode=="owtw" then Impact.contact(part,parent,finish,trim[t],travel) end
            return
        end
    end
    local p=part(parent,V(.7,.2,.7),cf(finish.X,.64,finish.Z),col,neon,"c")
    p.Transparency=.24
    Tween:Create(p,TweenInfo.new(.45),{Size=V(.12,11,11),Transparency=1}):Play()
    Debris:AddItem(p,.46)
    if key=="order" then return end
    for i=1,7 do
        local b=part(parent,V(.46,1.32,.79),cf(finish)*rot(.56,i*2.4,.68),col,neon,"w")
        Tween:Create(b,TweenInfo.new(.54),{Position=finish+V(3*math.sin(i*6.28/7),math.random(2,9),3*math.cos(i*6.28/7)),Transparency=1}):Play()
        Debris:AddItem(b,.55)
    end
end
return P



