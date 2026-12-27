-- Local player only. A single reusable world label and optional view offset.
local Pulse={}
local options=script.Parent
local gui,label,anchor
local hit=-1
local eclipse,side=-1,0
local expires=0
local gold,xp,level=0,0,nil
-- Owner-only hits. One screen layer, six reusable labels, no world objects.
local layer
local slots,placed={},{}
-- Stage only the owner's confirmed rows while Pieces ingests this snapshot.
-- An admitted trace may shift this presentation clock once. No delayed tasks.
local current={}
local owner,team
function Pulse.collect(s)
    table.clear(current)
    owner=nil
    local u=s.self
    if s.phase~="fight" or not u or not u.alive or u.selecting or not u.hits then return end
    owner=u.uid
    for _,row in u.hits do
        local uid=row[1]
        if current[uid] then current[uid].multiple=true else current[uid]={} end
    end
end
function Pulse.receipt(uid)
    return current[uid]
end
local function schedule(r,at,from)
    if not r or not r.slot or r.multiple or r.scheduled then return end
    if r.slot.receipt~=r then return end
    r.scheduled=true
    r.slot.born=at
    r.from=from
end
function Pulse.flight(shooter,point,arrival,area)
    if not shooter or shooter.motionId~=owner or not next(current) then return end
    local direct
    for _,r in current do
        if r.at and math.round(point.X*16)==r.at.X*16 and math.round(point.Z*16)==r.at.Z*16 then
            if direct then return end
            direct=r
        end
    end
    if not direct or direct.multiple then return end
    schedule(direct,arrival,shooter.now.Position)
    direct.flight=true
    if area then
        -- Same visible receipt batch, confirmed personal Snapfreeze only.
        for _,r in current do
            if r.at and (direct.at-r.at).Magnitude<=area then schedule(r,arrival,direct.at) end
        end
    end
end
function Pulse.cut(point,color)
    if color~=team then return false end
    for _,r in current do
        if r.cut and r.at and r.slot and r.slot.receipt==r
            and math.round(point.X*16)==r.at.X*16 and math.round(point.Z*16)==r.at.Z*16 then
            r.cut=nil
            return true
        end
    end
    return false
end
function Pulse.wave(origin,radius,start)
    for _,r in current do
        if not r.at then continue end
        local d=(r.at-origin).Magnitude
        if d<=radius+.05 then schedule(r,start+.27*math.max(0,(d-1.5)/(radius-1.5)),origin) end
    end
end
local function retire(slot)
    slot.actor,slot.at,slot.uid,slot.receipt=nil,nil,nil,nil
    slot.label.Visible=false
end
local function acquire(critical)
    local oldest
    for _,slot in slots do
        if not slot.uid then return slot end
        if (critical or not slot.crit) and (not oldest or (oldest.crit and not slot.crit)
            or (oldest.crit==slot.crit and slot.born<oldest.born)) then oldest=slot end
    end
    if #slots>=6 then return oldest end
    if not layer then
        local parent=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not parent then return end
        layer=Instance.new("ScreenGui")
        layer.Name="Hero hits"
        layer.ScreenInsets=Enum.ScreenInsets.None
        layer.DisplayOrder=3
        layer.ResetOnSpawn=false
        layer.Parent=parent
    end
    local text=Instance.new("TextLabel")
    text.AnchorPoint=Vector2.new(.5,.5)
    text.BackgroundTransparency=1
    text.TextStrokeColor3=Color3.fromRGB(18,12,29)
    text.Active=false
    text.Visible=false
    text.Parent=layer
    local slot={label=text}
    table.insert(slots,slot)
    return slot
end
local function pushHits(hits,actors,previous,now,me)
    for _,slot in slots do
        if slot.actor and actors[slot.uid]~=slot.actor then retire(slot) end
    end
    for _,row in hits or {} do
        local uid,amount,crit,lethal=table.unpack(row)
        local actor=actors[uid]
        local at
        if not actor and lethal then
            -- A killing blow can remove its target before this snapshot. Use
            -- only its last public position, never an undisclosed death point.
            for _,v in previous or {} do
                if v.uid==uid then at=Vector3.new(v.x/16,v.building and 9 or 7,-v.y/16) break end
            end
        end
        if not actor and not at then continue end
        local slot=acquire(crit)
        if not slot then continue end
        slot.uid,slot.born,slot.actor,slot.at,slot.crit=uid,now,actor,at,crit
        slot.label.Visible=false
        local r=current[uid]
        slot.receipt=r
        if r then
            local pos=at or (actor.to or actor.now).Position
            r.at=Vector3.new(pos.X,0,pos.Z)
            r.slot=slot
            if me.pulse and not me.casting and me.motionContactAt and me.motionContactAt>=now
                and now-me.pulse<.04 and (me.style=="sword" or me.style=="sunblade"
                    or (me.code=="HC24" and me.visualTier=="Legendary" and me.style=="axe")) then
                schedule(r,me.motionContactAt,me.now.Position)
                r.cut=crit and r.scheduled and actor~=nil
            end
        end
        local text=slot.label
        local value=amount<.1 and "<0.1" or tostring(math.round(amount*10)/10)
        text.Text=crit and "CRIT  "..value or value
        text.Font=crit and Enum.Font.GothamBlack or Enum.Font.GothamBold
        text.TextSize=crit and 22 or 16
        text.TextColor3=crit and Color3.fromRGB(255,181,64) or Color3.fromRGB(235,250,255)
        slot.width=math.max(36,#text.Text*(crit and 15 or 11))
        text.Size=UDim2.fromOffset(slot.width,28)
    end
end
local function drawHits(now)
    if #slots==0 then return end
    local camera=workspace.CurrentCamera
    local reduced=options:GetAttribute("ReducedMotion")==true or game:GetService("GuiService").ReducedMotionEnabled
    table.clear(placed)
    -- Prioritize criticals, then try two extra rows before hiding a collision.
    for pass=1,2 do
        for _,slot in slots do
            if not slot.uid or slot.crit~=(pass==1) then continue end
            local t=(now-slot.born)/(slot.crit and .92 or .7)
            local actor=slot.actor
            if not camera or t>=1 or (actor and not actor.m.Parent) then retire(slot) continue end
            if slot.receipt and actor and (actor.retired or (actor.now.Position-slot.receipt.at).Magnitude>18) then
                retire(slot)
                continue
            end
            if t<0 then continue end
            local r=slot.receipt
            if r then
                slot.receipt=nil
                if r.react and actor and now-slot.born<.16 then
                    r.react(now,r.from,r.flight)
                    r.react=nil
                end
            end
            local at=slot.at or actor.now.Position+Vector3.new(0,actor.badgeHeight or 7,0)
            local p,visible=camera:WorldToViewportPoint(at)
            if not visible then retire(slot) continue end
            local text=slot.label
            text.Visible=false
            local size=camera.ViewportSize
            local half=slot.width/2
            if size.X<=slot.width then continue end
            local x=math.clamp(p.X,half,size.X-half)
            local rise=reduced and 0 or t*22
            for i=0,2 do
                local y=p.Y-27-rise-i*26
                if y<14 then break end
                local free=true
                for _,other in placed do
                    if math.abs(other.x-x)<half+other.width/2 and math.abs(other.y-y)<25 then free=false break end
                end
                if free then
                    slot.x,slot.y=x,y
                    table.insert(placed,slot)
                    text.Position=UDim2.fromOffset(x,y)
                    text.TextTransparency=math.clamp((t-.65)/.35,0,1)
                    text.TextStrokeTransparency=.08+.92*text.TextTransparency
                    text.Visible=true
                    break
                end
            end
        end
    end
end
local function clear()
    if gui then gui.Enabled=false gui.Adornee=nil end
    anchor=nil
    gold,xp,level=0,0,nil
    expires=0
end
function Pulse.reset()
    table.clear(current)
    owner=nil
    for _,slot in slots do retire(slot) end
    clear()
    hit,eclipse,side=-1,-1,0
end
local function show(actor,now)
    if not gui then
        gui=Instance.new("BillboardGui")
        gui.Name="Personal progress"
        gui.ResetOnSpawn=false
        gui.Size=UDim2.fromOffset(204,24)
        gui.AlwaysOnTop=true
        gui.MaxDistance=640
        gui.SizeOffset=Vector2.new(0,1.1)
        label=Instance.new("TextLabel")
        label.Size=UDim2.fromScale(1,1)
        label.BackgroundTransparency=1
        label.TextColor3=Color3.fromRGB(255,221,96)
        label.TextStrokeColor3=Color3.fromRGB(25,22,48)
        label.TextStrokeTransparency=.05
        label.TextSize=15
        label.Font=Enum.Font.FredokaOne
        label.Parent=gui
        gui.Parent=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end
    anchor=actor
    gui.Adornee=actor.m.PrimaryPart
    gui.Enabled=true
    label.Text=(level and "Lv "..level.."  " or "")..(gold>0 and "+"..gold.." gold  " or "")..(xp>0 and "+"..xp.." XP" or "")
    expires=now+.85
    -- Draw with the next flight frame, after this packet’s public effects.
end
function Pulse.sync(old,u,actor,now,actors,previous,trim)
    team=trim
    if not actor or not old or not u or u.selecting or old.selecting or not u.alive or not old.alive or old.uid~=u.uid or old.code~=u.code then
        Pulse.reset()
        return
    end
    if actors then pushHits(u.hits,actors,previous,now,actor) end
    if anchor and (anchor~=actor or now>=expires) then clear() end
    if old.maxHp==u.maxHp and old.hp-u.hp>=u.maxHp*.08 and now-hit>.4 then hit=now end
    local g=math.floor(u.gold)-math.floor(old.gold)
    local x=u.xp-old.xp
    local up=u.level>old.level
    -- Only report rollover XP when the previous threshold is known exactly.
    if up then x=if u.level==old.level+1 and old.nextXp then x+old.nextXp else 0 end
    if g<=3 and x<=0 and not up then return end
    if up then level=u.level end
    if g>3 then gold+=g end -- suppress routine +3 income
    xp+=math.max(0,math.floor(x))
    show(actor,now)
end
function Pulse.render(now)
    drawHits(now)
    if not anchor then return end
    if now>=expires or not anchor.m.Parent then clear() return end
    local t=1-(expires-now)/.85
    gui.StudsOffsetWorldSpace=Vector3.new(0,(anchor.badgeHeight or 9)+2.6+t,0)
    label.TextTransparency=math.clamp((t-.7)/.3,0,1)
    label.TextStrokeTransparency=.05+.95*label.TextTransparency
end
-- Already gated to the local receipt by ContactArt. Field only samples
-- this offset while following and outside targeting or choosing.
function Pulse.eclipse(now,delta)
    local cam=workspace.CurrentCamera
    if not cam or now-eclipse<.28 or delta.Magnitude<.1 then return end
    side=math.clamp(delta.Unit:Dot(cam.CFrame.RightVector),-1,1)
    if math.abs(side)<.12 then side=.32 end
    eclipse=now
end
function Pulse.offset(now)
    local u=(now-eclipse)/.125
    if u>=0 and u<1 and options:GetAttribute("CameraShake")==true
        and options:GetAttribute("ReducedMotion")~=true and not game:GetService("GuiService").ReducedMotionEnabled then
        return -.15*side*math.sin(u*math.pi*2)*(1-u)^2
    end
    local t=(now-hit)/.14
    if t<0 or t>=1 or options:GetAttribute("CameraShake")~=true
        or options:GetAttribute("ReducedMotion")==true or game:GetService("GuiService").ReducedMotionEnabled then return 0 end
    return math.sin(t*math.pi*4)*.12*(1-t)^2
end
return Pulse
