-- Facade supplies the real chisel tips, never a material or name search.
local input,gui=game:GetService("UserInputService"),game:GetService("GuiService")
local V,F,R,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local white,sun,moon=C(255,255,255),C(255,192,66),C(206,123,255)
local Glints={}
local sources=setmetatable({},{__mode="k"})
local pool,near={},{}
local nextTick,nextScan,serial=0,0,0

function Glints.bind(part,tip,tint,team,size)
    local slots=sources[part] or {}
    sources[part]=slots
    serial+=1
    local accent=if team==1 then sun elseif team==2 then moon else tint
    table.insert(slots,{offset=part.CFrame:PointToObjectSpace(tip),tint=tint,accent=accent,
        side=team==2 and -1 or 1,scale=math.clamp(size or .6,.62,1.32),
        seed=serial*.618034,portal=team==nil})
end

-- Called once on already-bound architecture, before the first draw.
function Glints.resize(part,scale)
    local slots=sources[part]
    if slots then
        for _,slot in slots do slot.offset*=scale end
    end
end

local function visible(p)
    return p.Parent and p.Transparency<.8 and p.LocalTransparencyModifier<.5 and p:IsDescendantOf(workspace)
end

local function scan(cam,limit)
    table.clear(near)
    for part,slots in sources do
        if not part.Parent then sources[part]=nil continue end
        if not visible(part) then continue end
        -- Only one channel per mesh. Four portal tips must not exhaust the pool.
        local best,slot
        for _,s in slots do
            local tip=part.CFrame*s.offset
            local d=(cam.CFrame.Position-tip).Magnitude
            if d>155 or (best and d>=best) then continue end
            local _,on=cam:WorldToViewportPoint(tip)
            if on then best,slot=d,s end
        end
        if slot then
            local score=best+(slot.portal and 70 or 0)
            local i=#near+1
            while i>1 and near[i-1].score>score do i-=1 end
            if i<=limit then
                table.insert(near,i,{part=part,slot=slot,score=score})
                if #near>limit then table.remove(near) end
            end
        end
    end
end

local function mote(name,ball)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=Enum.Material.Neon
    if ball then p.Shape=Enum.PartType.Ball end
    return p
end
local function channel(i)
    local core=mote("Crystal heart")
    local light
    if i<=2 and not input.TouchEnabled then
        light=Instance.new("PointLight")
        light.Shadows=false
        light.Range=5
        light.Parent=core
    end
    pool[i]={core=core,halo=mote("Crystal veil",true),spark=mote("Crystal spark"),light=light}
    return pool[i]
end
local function hide(e)
    e.core.Parent=nil e.halo.Parent=nil e.spark.Parent=nil
    if e.cut then e.cut.Parent=nil e.echo.Parent=nil end
end
function Glints.clear()
    for _,e in pool do hide(e) end
    table.clear(near)
    nextScan,nextTick=0,0
end
function Glints.draw(now,root,load)
    if now<nextTick then return end
    nextTick=now+.05
    local cam=workspace.CurrentCamera
    if not cam or not root then Glints.clear() return end
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local low=workspace:GetAttribute("LowPortalFX") or load>=6
    local limit=if input.TouchEnabled then 4 else 8
    if now>=nextScan then scan(cam,limit) nextScan=now+.2 end
    for i=1,math.max(#pool,#near) do
        local item=near[i]
        if not item or i>limit or not visible(item.part) then
            if pool[i] then hide(pool[i]) end
            continue
        end
        local s=item.slot
        local tip=item.part.CFrame*s.offset
        local distance=(cam.CFrame.Position-tip).Magnitude
        if distance>155 then if pool[i] then hide(pool[i]) end continue end
        local e=pool[i] or channel(i)
        local k=s.scale*math.clamp(distance/78,.84,1.32)
        local pulse=if still then .5 else .5+.5*math.sin(now*2.74+s.seed*6.28)
        local f=F(tip)*cam.CFrame.Rotation
        local w=(.57+.16*pulse)*k
        e.core.CFrame=f*R(0,0,math.pi/4)
        e.core.Size=V(w,w,.17*k)
        -- Leave colored facets visible during the white prism flash.
        e.core.Color=s.tint:Lerp(white,.13+.32*pulse)
        e.core.Transparency=.21-.16*pulse
        e.core.Parent=root
        local span=k*(1.84+.58*pulse)
        e.halo.Size=V(span,span,span)
        e.halo.Color=s.accent:Lerp(s.tint,.26)
        e.halo.CFrame=f
        e.halo.Transparency=.88-.085*pulse
        e.halo.Parent=if low and i>2 then nil else root
        if e.light then
            e.light.Color=e.halo.Color
            e.light.Enabled=not low and distance<112
            e.light.Brightness=.35+.63*pulse
        end
        -- Two short crossed cuts diffract from the same registered tip.
        -- Seeded spacing leaves dark intervals between flares.
        local phase=(now*.48+s.seed)%1
        if i<=3 and not low and not still and not input.TouchEnabled and distance<112 and phase<.46 then
            if not e.cut then e.cut=mote("Prism cut") e.echo=mote("Prism echo") end
            local shine=math.sin(phase*math.pi/.46)^2
            local axis=f*R(0,0,s.side*(.38+.48*phase))
            e.cut.CFrame,e.echo.CFrame=axis,axis*R(0,0,1.57)
            e.cut.Size,e.echo.Size=V(.14,1+3.2*shine,.13)*k,V(.1,.64+1.69*shine,.11)*k
            e.cut.Color,e.echo.Color=white,s.accent:Lerp(white,.54)
            e.cut.Transparency,e.echo.Transparency=1-.93*shine,1-.81*shine
            e.cut.Parent,e.echo.Parent=root,root
        elseif e.cut then e.cut.Parent=nil e.echo.Parent=nil end
        local t=(now*.69+s.seed)%1
        if low or still or t>.84 or distance>130 then e.spark.Parent=nil continue end
        local a=math.sin(t*math.pi/.84)
        local dx=s.side*(.53+.45*math.sin(t*6.5))
        e.spark.CFrame=F(tip+V(0,2.96*t-.12,0))*cam.CFrame.Rotation*F(dx*k,0,0)*R(0,0,s.side*.68)
        e.spark.Color=s.accent:Lerp(white,.19*a)
        e.spark.Size=V(.36,.71,.14)*k
        e.spark.Transparency=1-.97*a
        e.spark.Parent=root
    end
end
return Glints
