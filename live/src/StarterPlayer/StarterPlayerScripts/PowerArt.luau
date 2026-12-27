-- Only the inner costume scales. The actor root, selection, footprint,
-- motion interpolation and all world-space range cues stay in map units.
local Power={}
local tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local gui=game:GetService("GuiService")
function Power.tier(s,u)
    if not u.hero or u.code=="efon" then return end
    local tier=tiers.byCode[u.code]
    if tier then return tier end
    -- Frame can carry an alternate form. Use the public design of this visible unit.
    for _,h in s.heroes or {} do
        if h.uid==u.uid and h.t==u.t and h.alive then return tiers.byCode[h.code] end
    end
end

local function save(a)
    local skin=a.skin
    local data={normal=skin:GetScale(),size=a.size,refs={},scale=1,goal=1}
    local function saveFrame(owner,key)
        local frame=owner[key]
        if frame then table.insert(data.refs,{owner,key,frame}) end
    end
    -- Model:ScaleTo handles the actual pivots, attachments and bowstring.
    -- UnitMotion reads these additional pivot-local frames outside the model.
    local rig=a.legs
    if rig then
        for _,j in rig do if type(j)=="table" and j.at then saveFrame(j,"at") end end
        for _,j in rig.arms or {} do saveFrame(j,"at") end
        for _,key in {"staffTip","bowRest","edgeL","edgeR"} do saveFrame(rig,key) end
    end
    return data
end
local function apply(a,d,k)
    if k==d.scale then return end
    a.skin:ScaleTo(d.normal*k)
    d.scale=k
    a.powerScale=k
    if d.size then a.size=d.size*k end
    for _,r in d.refs do
        local f=r[3]
        r[1][r[2]]=if k==1 then f else f.Rotation+f.Position*k
    end
    if a.plate then a.plate.StudsOffsetWorldSpace=Vector3.new(0,a.badgeHeight*k,0) end
end
function Power.clear(a)
    if not a.power then return end
    if a.skin and a.skin.Parent then apply(a,a.power,1) end
    a.power,a.powerScale=nil,nil
end
function Power.observe(a,s,u,tier,now)
    if not a.skin then return end
    local me=s.self
    if s.phase~="fight" or not s.time or not me or me.t~=u.t or u.hp<=0
        or (me.uid==u.uid and (not me.alive or me.selecting))
        or (tier~="Pass" and tier~="Legendary") then Power.clear(a) return end
    local token=s.warmup and s.warmup.token
    local d=a.power
    if d and (s.time<d.time or now-d.sync>.75 or d.token~=token) then Power.clear(a) d=nil end
    local mask=s.artFlags and s.artFlags[tostring(u.uid)] or 0
    local goal=if bit32.band(mask,4096)~=0 then 1.5 else 1
    if not d then
        if goal==1 then return end
        d=save(a)
        a.power=d
    end
    if goal~=d.goal then d.from,d.goal,d.start=d.scale,goal,now end
    d.sync,d.time,d.token=now,s.time,token
end
function Power.draw(a,now)
    local d=a.power
    if now-d.sync>.75 or a.retired or not a.m.Parent then Power.clear(a) return end
    if d.goal==d.scale then return end
    local f=math.clamp((now-d.start)/.26,0,1)
    if gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion") then f=1 end
    if f<1 and d.frame and now-d.frame<1/32 then return end
    d.frame=now
    apply(a,d,if f==1 then d.goal else d.from+(d.goal-d.from)*f*f*(3-2*f))
    if f==1 and d.goal==1 then Power.clear(a) end
end
return Power
