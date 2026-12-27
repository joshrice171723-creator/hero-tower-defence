-- Actor visibility comes from the current Frame, healing only from a positive well receipt.
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local WellLight={}
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local mint,green,aqua=C(149,255,196),C(34,252,116),C(46,239,192)
local radius=500/16 -- Engine.near, simulation units to studs
local wells,heals,stock={},{},{}
local cursor,lastTick,lastSync=0,0,-10
local function paint(root,name,shape,f,size,tint,alpha)
    cursor+=1
    local p=stock[cursor]
    if not p then
        p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.Neon
        stock[cursor]=p
    end
    local ring=p:FindFirstChild("Radius")
    if ring then ring.Enabled=name=="Wellspring" and size.Y==2*radius end
    p.Name,p.Shape,p.CFrame,p.Size,p.Color,p.Transparency=name,shape,f,size,tint,alpha
    p.Parent=root
    return p
end
-- A low pair of exposed roots grows between the existing iris fans.
local bank={}
local function dormancy()
    for _,p in bank do if p.Parent then p.Parent=nil end end
end
local function sprig(i,root,frame,size,color,leaf)
    local p=bank[i]
    if not p then
        p=Instance.new(if leaf then "WedgePart" else "Part")
        p.Name=if leaf then "Sedge blade" else "Willow root"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.SmoothPlastic
        p.Transparency=0
        bank[i]=p
    end
    p.CFrame,p.Size,p.Color=frame,size,color
    if not p.Parent then p.Parent=root end
end
local function willow(root,well,clock)
    local sun=well.side==1
    local bark=if sun then C(108,58,38) else C(61,47,87)
    local leaf=if sun then C(35,134,94) else C(58,107,154)
    local tip=if sun then C(233,207,91) else C(206,159,248)
    for i=0,1 do
        local b=F(well.pos)*R(0,2.25+1.96*i,0)*F(0,.08,-3.52)
        local n=i*6
        sprig(n+1,root,b*F(0,.31,-.38)*R(.45,0,0),V(.47,.45,1.14),bark)
        sprig(n+2,root,b*F(.17,.41,-1.16)*R(-.35,-.43,0),V(.37,.31,1.03),bark:Lerp(tip,.17))
        sprig(n+3,root,b*F(.54,.16,-1.84)*R(-.29,-.58,0),V(.22,.27,.85),bark,true)
        for j=1,3 do
            local height=if j==2 then 1.61 else 1.18
            local sway=.165*math.sin(clock*2.3+i*2.7+j*.56)
            local frond=b*F(.22,.41,-1.26)*R(-.47-.18*i,.47*j,(j-2)*.81+sway)
            sprig(n+3+j,root,frond*F(0,height*.5,0)*R(0,math.pi*.5,0),
                V(.16,height,.72),leaf:Lerp(tip,if j==2 then .96 else .22*(j-1)),true)
        end
    end
end
local function trim()
    for i=cursor+1,#stock do stock[i].Parent=nil end
end
local function plus(root,f,size,tint,alpha)
    local shape=Enum.PartType.Block
    paint(root,"Healing rune",shape,f,V(size,.31*size,.13),tint,alpha)
    paint(root,"Healing rune",shape,f,V(.31*size,size,.13),tint,alpha)
end
local function disc(root,p,d,tint,alpha)
    return paint(root,"Wellspring",Enum.PartType.Cylinder,F(p)*R(0,0,math.pi/2),V(.036,d,d),tint,alpha)
end
local function field(root,p)
    local zone=disc(root,p+V(0,.192,0),2*radius,green,.936)
    -- A depth-tested outline on the existing field disc. Leave every world query untouched.
    if not zone:FindFirstChild("Radius") then
        local surface=Instance.new("SurfaceGui")
        surface.Name="Radius"
        surface.Active=false
        surface.Face=Enum.NormalId.Right
        surface.AlwaysOnTop=false
        surface.LightInfluence=0
        surface.CanvasSize=Vector2.new(512,512)
        local border=Instance.new("Frame")
        border.BackgroundTransparency=1
        border.Size=UDim2.fromOffset(508,508)
        border.Position=UDim2.fromOffset(2,2)
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(.5,0)
        corner.Parent=border
        local stroke=Instance.new("UIStroke")
        stroke.Color=green
        stroke.Thickness=2
        stroke.Transparency=.38
        stroke.Parent=border
        border.Parent=surface
        surface.Parent=zone
    end
end
-- Meltwater and winter iris leaves. The cut stone remains the only landmark.
-- A single nearest visible basin owns this small separate pool.
local iris={}
local used=0
local function shade()
    for j=used+1,#iris do iris[j].Parent=nil end
    used=0
end
local function facet(root,f,size,tint,alpha,leaf)
    used+=1
    local q=iris[used]
    if not q then
        q=Instance.new("WedgePart")
        q.Name=if leaf then "Winter iris" else "Spring spill"
        q.Anchored,q.CanCollide,q.CanTouch,q.CanQuery,q.CastShadow=true,false,false,false,false
        q.Material=if leaf then Enum.Material.SmoothPlastic else Enum.Material.Neon
        iris[used]=q
    end
    q.CFrame,q.Size,q.Color,q.Transparency=f,size,tint,alpha
    q.Parent=root
    return q
end
local function cascade(root,p,clock)
    local blue=C(54,182,253)
    local fern=C(19,102,103)
    for i=0,3 do
        local flow=(clock*1.17+i*.39)%1
        local frame=F(p)*R(0,.64+i*math.pi*.5,0)
        local sheet=facet(root,frame*F(0,3.59,-2.59)*R(.37,0,0),
            V(1.06,1.52,.45),blue:Lerp(aqua,.64),.34)
        if i==0 then
            local light=sheet:FindFirstChild("Spring bounce")
            if not light then
                light=Instance.new("PointLight")
                light.Name="Spring bounce"
                light.Shadows=false
                light.Range=8
                light.Color=aqua
                light.Parent=sheet
            end
            light.Brightness=.86+.21*math.sin(clock*2.45)
        end
        facet(root,frame*F(.09,4.26-1.28*flow,-2.56-.5*flow)*R(.37,0,.21),
            V(.44,.61,.24),mint,.96-.84*math.sin(flow*math.pi))
    end
    for i=0,2 do
        local fan=F(p)*R(0,1.14+i*2.094395,0)*F(0,.17,-4.53)
        for j=-1,1 do
            local h=if j==0 then 2.31 else 1.85
            local tilt=.56*j+.065*math.sin(clock*1.76+i+j)
            facet(root,fan*R(-.42,.29*j,tilt)*F(0,h*.5,0)*R(0,math.pi*.5,0),
                V(.24,h,.78),fern:Lerp(mint,.47+.27*j),0,true)
        end
    end
end
function WellLight.sync(s,actors,now)
    table.clear(wells)
    for _,entry in heals do entry.active=false end
    local fight=s.phase=="fight" and s.time and not s.warmup
    if not fight then dormancy() end
    if fight then
        for _,u in s.units do
            if (u.code=="n001" or u.code=="n002") and actors[u.uid] and #wells<4 then
                table.insert(wells,{pos=V(u.x/16,0,-u.y/16),side=s.self and s.self.t,ally=s.self and Layout.zone(u.x,u.y)==s.self.t})
            end
        end
        for _,h in s.heroes do
            local a=actors[h.uid]
            if h.wellUntil and h.wellUntil>s.time and h.alive and h.hp and h.hp<h.maxHp and a then
                heals[h.uid]={actor=a,active=true,untilTime=now+(h.wellUntil-s.time)}
            end
        end
    end
    for id,entry in heals do
        if not fight or actors[id]~=entry.actor then
            heals[id]=nil
        elseif not entry.active then
            entry.untilTime=math.min(now,entry.untilTime)
        end
    end
    lastSync=now
    lastTick=0
    if not fight then cursor=0 trim() shade() end
end
function WellLight.render(now,root)
    if now<lastTick then return end
    lastTick=now+.05
    cursor=0
    local cam=workspace.CurrentCamera
    if not cam or now-lastSync>1 then dormancy() end
    if not cam or now-lastSync>1 then trim() shade() table.clear(heals) return end
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local clock=if still then .42 else now
    local view=cam.CFrame.Rotation
    local sprout
    local nearest,dist=nil,105
    local detailed=not input.TouchEnabled and not workspace:GetAttribute("LowPortalFX")
    local shown=0
    for _,well in wells do
        local p=well.pos
        if (p-cam.CFrame.Position).Magnitude>165 or shown>=2 or not well.ally then continue end
        shown+=1
        field(root,p)
        if detailed then
            local d=(p-cam.CFrame.Position).Magnitude
            if d<dist then
                local _,on=cam:WorldToViewportPoint(p)
                if on then nearest,dist=p,d end
            end
        end
        -- Pass 1 resolves the visible allied cascade at 105 studs.
        if not still and nearest==p then sprout=well end
        local pulse=.5+.5*math.sin(clock*2.45)
        -- Authored basin lips at 2.88 and 4.21 studs.
        disc(root,p+V(0,2.915,0),6.04,aqua,.50-.18*pulse)
        disc(root,p+V(0,4.245,0),4.18,mint,.34-.18*pulse)
        for j=1,(input.TouchEnabled and 1 or 2) do
            local t=(clock*.41+j*.5)%1
            local x=if j==1 then -3.4 else 3.4
            plus(root,F(p+V(0,4.65+3.5*t,0))*view*F(x,0,0),1.22,mint,.31+.54*(2*t-1)^2)
        end
    end
    if nearest then cascade(root,nearest,clock) end
    shade()
    local count=0
    if sprout then willow(root,sprout,clock) else dormancy() end
    for id,entry in heals do
        local t=now-entry.untilTime
        if t>=.16 then heals[id]=nil continue end
        local a=entry.actor
        if count>=10 or not a.now or not a.m.Parent then continue end
        local p=a.now.Position
        if (p-cam.CFrame.Position).Magnitude>155 then continue end
        count+=1
        -- A received heal stays above the same shoulder in camera space.
        -- Preserve the receipt window, two bars and existing release fade.
        local lift=if still then 0 else .18*math.sin(clock*3.1+id)
        local mark=F(p+V(0,4.3,0))*view*F(2.46,.56+lift,.32)
        plus(root,mark,1.65,green,.04+.96*math.clamp(t/.16,0,1))
    end
    trim()
end
return WellLight
