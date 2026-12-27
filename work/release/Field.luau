local Pulse=require(script.Parent:WaitForChild("CombatPulse"))
local Users=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Training=Run:IsStudio() and require(script.Parent:WaitForChild("TrainingPanel")) or nil
local Players=game:GetService("Players")

local socialChat=false
local chatService=game:GetService("TextChatService")
local function typing()
    local bar=chatService:FindFirstChildOfClass("ChatInputBarConfiguration")
    return Users:GetFocusedTextBox() or (bar and bar.IsFocused)
end
local starter=game:GetService("StarterGui")
task.spawn(function()
    for i=1,12 do
        if pcall(function()
            starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        end) then break end
        task.wait(.4)
    end
end)
-- Keep Roblox's composer and message pipeline. No custom text input or sends.
local function compactChat()
    local window=chatService:WaitForChild("ChatWindowConfiguration",30)
    local bar=chatService:WaitForChild("ChatInputBarConfiguration",30)
    if not window or not bar or not window.Enabled or not bar.Enabled then return end
    window.WidthScale=.5
    window.HeightScale=.5
    window.HorizontalAlignment=Enum.HorizontalAlignment.Left
    window.VerticalAlignment=Enum.VerticalAlignment.Top
    bar.KeyboardKeyCode=Enum.KeyCode.Return

    local overlay=Instance.new("ScreenGui")
    overlay.Name="NativeChatControl"
    overlay.ResetOnSpawn=false
    overlay.DisplayOrder=8
    overlay.ScreenInsets=Enum.ScreenInsets.TopbarSafeInsets
    local toggle=Instance.new("TextButton")
    toggle.Name="Chat"
    toggle.AnchorPoint=Vector2.new(1,.5)
    toggle.Position=UDim2.new(1,-3,.5,0)
    toggle.Size=UDim2.new(1,-6,1,-4)
    local limit=Instance.new("UISizeConstraint",toggle)
    limit.MaxSize=Vector2.new(90,56)
    toggle.TextScaled=true
    local font=Instance.new("UITextSizeConstraint",toggle)
    font.MinTextSize,font.MaxTextSize=9,14
    toggle.BackgroundColor3=Color3.fromRGB(18,40,61)
    toggle.TextColor3=Color3.fromRGB(222,244,255)
    toggle.Font=Enum.Font.GothamBold
    toggle.TextSize=14
    toggle.Parent=overlay
    Instance.new("UICorner",toggle).CornerRadius=UDim.new(0,10)
    local visible=true
    local folded=false
    local function caption(value)
        visible=value
        toggle.Text=value and "Close chat ×" or "Chat"
    end
    local function readCore()
        local ok,value=pcall(starter.GetCore,starter,"ChatActive")
        if ok and type(value)=="boolean" then return value end
        return nil
    end
    local function setOpen(value)
        -- Only restore components that this button folded itself.
        if folded and value then
            window.Enabled,bar.Enabled=true,true
            folded=false
        end
        local ok=pcall(starter.SetCore,starter,"ChatActive",value)
        if not value and (not ok or readCore()~=false) and window.Enabled and bar.Enabled then
            window.Enabled,bar.Enabled=false,false
            folded=true
        end
        caption(value)
    end
    local touched=bar.IsFocused
    local resume=false
    local input=Users.InputBegan:Connect(function(i,processed)
        if i.KeyCode==Enum.KeyCode.Return or i.KeyCode==Enum.KeyCode.Slash then
            touched=true
            resume=false
            if not visible and not Users:GetFocusedTextBox() and not game:GetService("GuiService").MenuIsOpen then setOpen(true) end
        elseif processed and i.Position.Y<=65 and (i.UserInputType==Enum.UserInputType.Touch
            or i.UserInputType==Enum.UserInputType.MouseButton1) then
            touched=true
            resume=false
        elseif resume and not processed and not typing() and
            (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.MouseButton2
            or i.UserInputType==Enum.UserInputType.Touch or i.KeyCode==Enum.KeyCode.W
            or i.KeyCode==Enum.KeyCode.A or i.KeyCode==Enum.KeyCode.S or i.KeyCode==Enum.KeyCode.D) then
            resume=false
            setOpen(false)
        end
    end)
    local focus=bar:GetPropertyChangedSignal("IsFocused"):Connect(function()
        resume=not bar.IsFocused and visible
        if bar.IsFocused then touched=true caption(true) end
    end)
    toggle.Activated:Connect(function()
        touched=true
        resume=false
        setOpen(not visible)
    end)
    script.Destroying:Connect(function()
        input:Disconnect()
        focus:Disconnect()
        if folded then window.Enabled,bar.Enabled=true,true end
        overlay:Destroy()
    end)
    caption(true)
    overlay.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
    -- Give the native icon time to register. Never fold over a deliberate open.
    for attempt=1,10 do
        if touched or readCore()~=nil then break end
        task.wait(.15)
    end
    if not touched and overlay.Parent then setOpen(false) end
    while overlay.Parent do
        task.wait(.35)
        local active=readCore()
        if not folded and active~=nil and visible~=active and not bar.IsFocused then caption(active) end
    end
end
task.spawn(compactChat)
local p=Players.LocalPlayer
local S=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C=require(S:WaitForChild("Catalog"))
local Frame=require(S:WaitForChild("Frame"))
local World=require(script.Parent:WaitForChild("World"))
local abilityCue=require(script.Parent:WaitForChild("AbilityCue"))
local Pieces=require(script.Parent:WaitForChild("Pieces"))
local ShopSigns=require(script.Parent:WaitForChild("ShopBuildings"))
local Hud=require(script.Parent:WaitForChild("Hud"))
local feedback=require(script.Parent:WaitForChild("Feedback"))
local music=require(script.Parent:WaitForChild("FrostMusic"))
script.Destroying:Connect(music.destroy)
local bus=S:WaitForChild("Play")
local V=Vector3.new
local center=V(220,0,85)
local dest=center
local function battleDistance()
    return Users.TouchEnabled and 88 or 78
end
local zoom=104
local orbit,tilt=0,0
local viewZoom,viewYaw,viewTilt=zoom,orbit,tilt
local follow=true
local state,armed,slot,lastPos
local pendingShop,tripSerial=nil,0
local function checkArrival(s)
    if not pendingShop then return end
    local u=s.self
    if s.phase~="fight" or s.duel or not u or not u.alive or u.selecting
        or u.uid~=pendingShop.owner or u.portalCd~=pendingShop.portalCd then
        pendingShop=nil
    elseif u.shopArrival==pendingShop.trip then
        local uid=pendingShop.uid
        pendingShop=nil
        Hud.openShop(uid)
    end
end
local function transmit(action,...)
    local token=state and state.self and state.self.pickKey
    if token and (action=="move" or action=="walk") then
        bus:FireServer(action=="move" and "pickMove" or "pickWalk",token,...)
        return
    end
    if action=="steer" then pendingShop=nil end
    if state and state.warmup and action~="queue" and action~="team" then
        bus:FireServer("spar",state.warmup.token,action,...)
    else bus:FireServer(action,...) end
end
local held={}
local walking
local function releaseWalk()
    table.clear(held)
    if walking then
        transmit(walking,0,0)
        walking=nil
    end
end
local marker,pulseUid,pulseEnd=nil,nil,0
local function clearOrderFeedback()
    pulseUid,pulseEnd=nil,0
    if marker then marker.Visible=false end
    Pieces.highlightEnemy(nil)
end
local function send(action,...)
    if action=="travelShop" then
        local v=...
        local u=state and state.self
        if not u or not u.alive or state.duel then return end
        tripSerial+=1
        send("move",v.x,v.y,v.uid,tripSerial)
        pendingShop={uid=v.uid,owner=u.uid,trip=tripSerial,portalCd=u.portalCd}
        return
    end
    if action=="hubMove" or action=="move" or action=="attack" or action=="advance" or action=="hold" or action=="stop" or action=="cast" or action=="use" or action=="repick" then
        Hud.returnHero()
        pendingShop=nil
        releaseWalk()
        if action~="attack" then clearOrderFeedback() end
    end
    if action=="sound" then script.Parent:SetAttribute("SoundsOn",(...)) return end
    transmit(action,...)
end
local function pos(x,y) return V(x/16,0,-y/16) end
-- Selection and match use the same terrain, camera and unit renderer.
local Tiers=require(S.HeroTiers)
local D=require(S.Selection)
local HubScene=require(script.Parent:WaitForChild("HubScene"))
local TagDuel=require(script.Parent:WaitForChild("DuelClient"))
local LobbyView=require(script.Parent.LobbyView)
local Layout=require(S.Layout)
local choosing,localSeat=false,nil
local lastWalk,lastDx,lastDy=0,0,0
local hoverUntil,hoverPad=0,nil
local ceremony
local actions=game:GetService("ContextActionService")
local function draft(s)
    local seat
    local claims={}
    for _,q in s.players do
        if q.id==p.UserId then seat=q end
        if q.code then claims[q.code]=true end
    end
    local lobby=s.phase=="lobby" or s.phase=="countdown"
    HubScene.sync(s)
    if socialChat~=(s.hub~=nil) then
        socialChat=s.hub~=nil
        releaseWalk()
        choosing,localSeat=false,nil
    end
    if s.hub then
        if not state or not state.hub then
            center=pos(seat.x,seat.y)
            dest,follow=center,true
            armed,slot,hoverPad,ceremony=nil,nil,nil,nil
            Pieces.pen(nil,{})
            Pieces.trail(nil,nil)
            Pieces.showroom()
        end
        choosing,localSeat=true,seat
        LobbyView.sync(true,seat,true)
        return
    end
    if not lobby then
        claims={}
        for _,q in s.heroes do
            if not s.self or q.uid~=s.self.uid then claims[q.code]=true end
        end
    end
    local selecting=seat and seat.selecting and (lobby or s.self and s.self.selecting) or false
    local private=s.self and s.self.pickKey~=nil
    if private then
        seat={id=p.UserId,pen=s.self.t,choice=s.self.t,selecting=true,x=s.self.x,y=s.self.y,angle=s.self.angle}
        claims[s.self.code]=true
        selecting=true
    end
    LobbyView.sync(lobby or private,seat)
    if private then LobbyView.uid=s.self.uid end
    local justEntered=selecting and (not choosing or localSeat.pen~=seat.pen)
    if choosing and not selecting and localSeat and seat and seat.code and not seat.random then
        local pad=(lobby and D.showcase or D.byCode)[seat.code]
        if pad then
            ceremony={x=pad.x,y=pad.y,untilAt=os.clock()+.42}
            Pieces.effect("level",pad.x,pad.y,pad.x,pad.y,seat.pen)
        end
    end
    if justEntered then
        armed=nil slot=nil hoverPad=nil hoverUntil=0
        lastDx,lastDy=0,0
        follow=true
        lastPos=nil
        ceremony=nil
        zoom,orbit,tilt=97,0,0
        dest=pos(seat.x,seat.y)
        center=dest
    elseif choosing and not selecting then
        follow=true zoom,orbit,tilt=battleDistance(),0,0
    end
    if ceremony and ceremony.untilAt<=os.clock() then
        ceremony=nil
        if seat then Pieces.effect("blink",seat.x,seat.y,seat.x,seat.y,seat.t) end
    end
    if hoverPad and claims[hoverPad.code] then hoverPad=nil hoverUntil=0 end
    localSeat=seat
    if choosing~=selecting or justEntered then releaseWalk() end
    choosing=selecting
    Pieces.pen(choosing and seat.pen or nil,claims,s.queue and s.queue.collection,s.mode=="Enemy",lobby or private)
    if not lobby then return end
    for i,q in s.players do
        if q==seat and LobbyView.pen then LobbyView.uid=10000+i end
        local x,y=q.x,q.y
        if q==seat and ceremony then x,y=ceremony.x,ceremony.y end
        table.insert(s.units,{uid=10000+i,code=q.code or "efon",name=if q.code then C.units[q.code].name else q.name,
            mine=q==seat,hero=true,level=1,hp=1,maxHp=1,t=q.pen,x=x,y=y,angle=q.angle,strike=0})
    end
    if seat and not selecting then
        for i,r in Layout.placed do
            if r[6]=="unit" then
                table.insert(s.units,{uid=i+20000,code=r[1],name=C.units[r[1]].name,level=1,building=true,hp=1,maxHp=1,
                t=r[2],x=r[3],y=r[4],angle=math.rad(r[5]),strike=0})
            end
        end
    end
end
local guiService=game:GetService("GuiService")
local function canWalk()
    if not state or typing() or guiService.MenuIsOpen or Hud.walkBlocked() then return false end
    if choosing then return true end
    local u=state.self
    return state.phase=="fight" and u and u.alive and not u.selecting and not (state.duel and not u.inDuel)
        and (u.rootUntil or 0)<=state.time and u.stunUntil<=state.time and u.frozenUntil<=state.time and (u.channelUntil or 0)<=state.time
end
local function steer(cam,now)
    if not walking and not next(held) then return end
    local action=choosing and "walk" or "steer"
    if not canWalk() or (walking and walking~=action) then releaseWalk() return end
    local h=(held.D or 0)-(held.A or 0)
    local v=(held.W or 0)-(held.S or 0)
    if h==0 and v==0 then
        if walking then transmit(walking,0,0) walking=nil end
        return
    end
    local dx,dy=h,v
    if LobbyView.pen then dx,dy=LobbyView.direction(cam,h,v)
    elseif not choosing then
        -- Ground-plane right and forward. Positive map Y points toward negative world Z.
        local r=cam.CFrame.RightVector
        local len=math.sqrt(r.X*r.X+r.Z*r.Z)
        if len<.001 then releaseWalk() return end
        dx,dy=(h*r.X+v*r.Z)/len,(v*r.X-h*r.Z)/len
    end
    local changed=math.abs(dx-lastDx)>.001 or math.abs(dy-lastDy)>.001
    if not walking or now-lastWalk>=(changed and .11 or .19) then
        transmit(action,dx,dy)
        lastDx,lastDy,lastWalk=dx,dy,now
        walking=action
        -- An intentional pan stays independent of subsequent WASD packets.
    end
end
local function followDraft()
    if state and state.hub then dest=pos(localSeat.x,localSeat.y) return end
    if LobbyView.pen then dest=Pieces.followPosition(LobbyView.uid,os.clock()) or pos(localSeat.x,localSeat.y)
    elseif ceremony then dest=pos(ceremony.x,ceremony.y)
    elseif localSeat and (choosing or not state.self) and follow then
        dest=pos(localSeat.x,localSeat.y)
    end
    if not choosing then Pieces.trail(nil,nil) return end
    if canWalk() then
        local now=os.clock()
        if now>hoverUntil then
            hoverPad=Users.MouseEnabled and Pieces.closest(Users:GetMouseLocation()) or nil
            hoverUntil=now+.065
        end
        if LobbyView.pen then Hud.focusStand(hoverPad and hoverPad.code)
        else Hud.hover(hoverPad and (hoverPad.code or "?")) end
        local locked=hoverPad and hoverPad.code and not Tiers.available(hoverPad.code,state.queue and state.queue.collection,state.mode=="Enemy")
        Pieces.trail(localSeat,not locked and hoverPad or nil)
    end
end


local function focus(x,y,track)
    local u=state and state.self
    follow=track or u and math.abs(x-u.x)<40 and math.abs(y-u.y)<40 or false
    dest=pos(x,y)
    if follow then center=dest end
end
local targeted={}
for _,id in {"I00H","I00L","I00M","I00N","I00O","I00P","I00Q","I00R","I00S","I00T","I00A","I00D","I00E","I00G","I00K","I00W","I00X","wneg"} do targeted[id]=true end
local armedVersion
local Intent=require(script.Parent:WaitForChild("SkillIntent"))
local function allyAim()
    local me=state and state.self
    return armed=="cast" and me and Intent.selfDefault(me.abilityCodes[slot] or me.abilityCodes[tostring(slot)])
end
local function aim(action,i)
    clearOrderFeedback()
    local wasAiming=armed=="use" or armed=="cast"
    local u=state and state.self
    armed,slot,armedVersion=nil,nil,nil
    if action and u and u.alive then
        local s=action=="cast" and C.spells[u.abilityCodes[i]]
        local it=action=="use" and u.items[tostring(i)]
        local itemReadyAt=it and (u.itemCds[i] or u.itemCds[tostring(i)])
        if (s and s.target=="self") or (it and not targeted[it.code]) then
            if it then send(action,i,u.x,u.y,u.uid,u.bagVersion) else send(action,i,u.x,u.y,u.uid) end
        elseif s and (u.cds[i] or u.cds[tostring(i)] or 0)>state.time then
            -- Keep the next field tap free while the hotbar shows a cooldown.
            Hud.message(s.name.." is recharging.")
        elseif itemReadyAt and itemReadyAt>state.time then
            Hud.message("Ready in "..math.ceil(itemReadyAt-state.time).."s.")
        else armed,slot,armedVersion=action,i,it and u.bagVersion end
    end
    local targeting=armed=="use" or armed=="cast"
    if wasAiming~=targeting and u and (u.warCrySlot or u.duelAuto) then
        send("warCryAim",targeting)
    end
    Hud.aiming(armed,slot)
end
local function isUI(point)
    local inset=guiService:GetGuiInset()
    if Training and Training.captures(point,inset) then return true end
    local captured=Hud.captures(point,inset)
    if captured~=nil then return captured end
    for _,g in p.PlayerGui:GetGuiObjectsAtPosition(point.X,point.Y) do
        if g:IsA("GuiButton") or g:IsA("ScrollingFrame") or g.Active then return true end
    end
    return false
end
-- Capsule in viewport pixels from the rendered feet to the upper body.
-- Candidate membership always comes from the current visible frame.
local function pickUnit(cam,point,order,touch)
    local best,rating
    local focal=.5*cam.ViewportSize.Y/math.tan(math.rad(cam.FieldOfView)*.5)
    for _,u in state.units do
        if armed=="attack" and (u.t==state.self.t or u.t==0) then continue end
        local root,height,size,objective=Pieces.selectionBounds(u.uid)
        if not root or (u.hp and u.hp<=0) then continue end
        local foot=cam:WorldToViewportPoint(root)
        if foot.Z<=0 then continue end
        local scale=math.clamp(size or 1,.75,2.16)
        local width=objective or (u.building and 5 or u.hero and 3.35 or 2.05*scale)
        local radius=math.max(touch and 23 or 11,focal*width/foot.Z)
        -- Keep tall objectives from covering the lane behind them.
        local h=math.clamp((height or 7)*.78,2,u.building and 14 or 10)
        if math.abs(point.X-foot.X)>radius+focal*h/foot.Z then continue end
        local top=cam:WorldToViewportPoint(root+V(0,h,0))
        if top.Z<=0 then continue end
        local dx,dy=point.X-foot.X,point.Y-foot.Y
        local ax,ay=top.X-foot.X,top.Y-foot.Y
        local t=math.clamp((dx*ax+dy*ay)/math.max(.001,ax*ax+ay*ay),0,1)
        local d=(dx-t*ax)^2+(dy-t*ay)^2
        if d<=radius^2 then
            -- Raw pixel distance keeps a large tower from swallowing a nearby worker.
            d+=.08*((dx-.45*ax)^2+(dy-.45*ay)^2)
            if u.hero then d*=.72 end
            if order and u.t==state.self.t then d*=1.8 end
            if not rating or d<rating or (d==rating and u.uid<best.uid) then rating=d best=u end
        end
    end
    return best
end
-- Order intent only. No target or success is inferred from the scoreboard.
local function attackRoute(u)
    return u and u.t~=state.self.t and u.t>0
end
local function attackHint(u)
    if not attackRoute(u) or (u.hp and u.hp<=0) then return end
    local me=state.self
    local d=C.units[me.code]
    local code=u.code
    if code=="efon" or code=="h00H" or code=="n001" or code=="n002"
        or (code:sub(1,1)=="n" and C.units[code] and #C.units[code].shop>0) then return "Protected" end
    if state.phase~="fight" or not me.alive or me.stunUntil>state.time or me.frozenUntil>state.time
        or me.noAttack or (state.duel and not me.inDuel) then return "Blocked" end
    if ((d.heroOnly or me.heroesOnly) and not u.hero)
        or ((d.structureOnly or me.buildingsOnly) and not u.building) then return "Invalid target" end
    if state.duel then return "Duel order" end
    return "Attack"
end

-- A single non-interactive screen-space marker follows only a visible frame UID.
local corners,edges,cross={},{},{}
local function drawOrder(cam,u,pulse)
    local hint=u and attackHint(u)
    if not hint then clearOrderFeedback() return end
    local root=Pieces.selectionBounds(u.uid)
    if not root then clearOrderFeedback() return end
    local q,visible=cam:WorldToViewportPoint(root+V(0,u.building and 4 or 2,0))
    if not visible then clearOrderFeedback() return end
    local valid=hint=="Attack" or hint=="Duel order"
    Pieces.highlightEnemy(valid and u.uid or nil,state.self.t)
    local color=valid and Color3.fromRGB(255,73,66) or Color3.fromRGB(255,204,109)
    if not marker then
        local U=require(script.Parent.FrostUI)
        local gui=Instance.new("ScreenGui")
        gui.Name="OrderHint"
        gui.ResetOnSpawn=false
        gui.ScreenInsets=Enum.ScreenInsets.None
        gui.DisplayOrder=4
        gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
        gui.Parent=p.PlayerGui
        marker=U.rect(gui,"Reticle",0,0,0,0)
        for _,angle in {0,90,180,270} do
            local corner=U.rect(marker,"Corner",0,0,40,40)
            corner.Rotation=angle
            table.insert(corners,corner)
            for _,v in {{11,3},{3,11}} do
                local bar=U.rect(corner,"Edge",0,0,v[1],v[2],color)
                U.stroke(bar,U.ink,1)
                table.insert(edges,bar)
            end
        end
        -- One reusable X at the same projected frame position as the brackets.
        for _,angle in {-45,45} do
            local arm=U.rect(marker,"OrderX",8,22,32,4,Color3.fromRGB(255,57,48))
            arm.Rotation=angle
            U.stroke(arm,Color3.fromRGB(77,14,16),1)
            table.insert(cross,arm)
        end
    end
    local size=pulse and 48 or 40
    marker.Visible=true
    marker.Position=UDim2.fromOffset(q.X-size/2,q.Y-size/2)
    for _,corner in corners do corner.Size=UDim2.fromOffset(size,size) end
    for _,bar in edges do bar.BackgroundColor3=color end
    for _,arm in cross do
        arm.Visible=pulse and valid
        if arm.Visible then
            local fade=math.clamp(1-(pulseEnd-os.clock())/.32,0,1)
            arm.BackgroundTransparency=fade
            arm.UIStroke.Transparency=fade
        end
    end
end
local function updateOrder(cam,point,active)
    if os.clock()<pulseEnd and state and state.phase=="fight" and state.self and not choosing and not armed and not Hud.blocked() then
        for _,u in state.units do
            if u.uid==pulseUid then drawOrder(cam,u,true) return end
        end
    end
    pulseEnd=0
    if active and state.phase=="fight" and not typing()
        and Users:GetLastInputType()~=Enum.UserInputType.Touch and cam:ViewportPointToRay(point.X,point.Y).Direction.Y<-.001 then
        drawOrder(cam,pickUnit(cam,point,true,false),false)
    else
        drawOrder(cam,nil,false)
    end
end
local function attackIntent(cam,best)
    local hint=attackHint(best)
    if hint~="Attack" and hint~="Duel order" then
        clearOrderFeedback()
        Hud.message(hint or "Select an enemy to attack.")
        return
    end
    local now=os.clock()
    if pulseUid==best.uid and pulseEnd-now>.28 then return end
    if armed then aim(nil) end
    send("attack",best.uid)
    pulseUid,pulseEnd=best.uid,now+.4
    drawOrder(cam,best,true)
end
-- Use the same cull radius as Pieces.update, plus the actual camera viewport.
local function inView(cam,a)
    local root=pos(a.x,a.y)
    if not a.hero and (root-center).Magnitude>225 then return false end
    local _,visible=cam:WorldToViewportPoint(root+V(0,a.building and 4 or 2,0))
    return visible
end
local function inspect(cam,a)
    Hud.inspect(a and inView(cam,a) and a or nil)
end
local function checkInspection(cam)
    local a=Hud.inspected()
    if a and not inView(cam,a) then Hud.inspect(nil) end
end
local function click(point,order,touch)
    if not state or (not choosing and not state.self) or Hud.blocked() or isUI(point) then return end
    local cam=workspace.CurrentCamera
    local ray=cam:ViewportPointToRay(point.X,point.Y)
    if state.hub then
        local target=HubScene.hit(ray)
        if target and target.kind=="play" then
            local party=state.hub.party
            if state.queue.position==0 and not (party and party.ready) then
                send("queue","ready",state.queue.epoch,state.hub.round)
            end
        elseif target then
            send("hubMove",target.x,target.y,state.queue.epoch)
        else
            local world=HubScene.ground(ray)
            if world then send("hubMove",world.X*16,-world.Z*16,state.queue.epoch) end
        end
        return
    end
    local stand=LobbyView.pen and Pieces.closest(point)
    if not stand and ray.Direction.Y>=-.001 then return end
    local at=stand and pos(stand.x,stand.y) or ray.Origin-ray.Direction*(ray.Origin.Y/ray.Direction.Y)
    local x,y=16*at.X,-16*at.Z
    if choosing then
        local pad=stand or Pieces.closest(point)
        if pad and pad.code and not Tiers.available(pad.code,state.queue and state.queue.collection,state.mode=="Enemy") then
            if LobbyView.pen and not state.self then Hud.inspectStand(pad.code) return end
            Hud.hover(pad.code)
            Hud.message(state.mode=="Enemy" and "Enemy draft uses free heroes." or C.units[pad.code].name.." is locked.")
            return
        end
        if pad then x,y=pad.x,pad.y end
        hoverPad=pad
        hoverUntil=os.clock()+.75
        follow=true
        pulseEnd=0
        send("move",x,y)
        Pieces.effect("order",x,y,nil,nil,localSeat.pen)
        return
    end
    if order and not touch and (armed=="cast" or armed=="use") then aim(nil) return end
    if not armed and not order and not touch and (Users:IsKeyDown(Enum.KeyCode.LeftShift) or Users:IsKeyDown(Enum.KeyCode.RightShift)) then
        inspect(cam,pickUnit(cam,point,false,false))
        return
    end
    -- Resolve an owned actor before the roof hit test. A selected hire consumes
    -- only its own gestures. Armed hero casts and shift-inspect keep priority.
    if not armed and state.self.hires then
        local handled,command=Hud.unitClick(pickUnit(cam,point,false,touch),x,y,order,touch)
        if handled then
            pendingShop=nil
            clearOrderFeedback()
            releaseWalk()
            -- Same destination pulse as a hero click. It marks input, not arrival.
            if command=="Move" then Pieces.effect("order",x,y,nil,nil,state.self.t) end
            return
        end
    end
    -- Roofs, signs and counters use their real geometry, even at a shallow zoom.
    if not armed and (not order or touch) then
        local vendor=Pieces.shopAt(ray)
        if vendor and Hud.openShop(vendor) then clearOrderFeedback() return end
    end
    if armed=="move" or armed=="advance" then
        local advance=armed=="advance"
        aim(nil)
        pulseEnd=0
        if advance then send("advance",x,y,state.self.uid,state.time) else send("move",x,y) end
        Pieces.effect("order",x,y,nil,nil,state.self.t)
        return
    end
    local best=pickUnit(cam,point,not armed or order or armed=="attack",touch)
    if armed=="attack" then
        attackIntent(cam,best)
        return
    elseif armed then
        if best then x,y=best.x,best.y end
        if armed=="use" then send(armed,slot,x,y,best and best.uid,armedVersion)
        else send(armed,slot,x,y,best and best.uid) end
        aim(nil)
        return
    end
    if attackRoute(best) then
        attackIntent(cam,best)
        inspect(cam,best)
        return
    end
    clearOrderFeedback()
    if best and (not order or touch and (best.t==0 or best.t==state.self.t)) then
        if Hud.openShop(best.uid) then return end
        inspect(cam,best)
        if not touch or best.uid~=state.self.uid then return end
    end
    if order or not best then
        Hud.inspect(nil)
        pulseEnd=0
        send("move",x,y)
        Pieces.effect("order",x,y,nil,nil,state.self.t)
    end
end
local dragging,rotating,pinchStart,drag
local twist,tapAfter=nil,0
local function cameraGesture()
    tapAfter=os.clock()+.18
end
-- Only a short, stationary world release may issue a right-click order.
local right,uiPress
local function moved(a,b)
    return (a.X-b.X)^2+(a.Y-b.Y)^2>=36
end
local function releaseRight()
    if right and right.restore and Users.MouseBehavior==Enum.MouseBehavior.LockCurrentPosition then
        Users.MouseBehavior=right.restore
    end
    right,uiPress=nil,nil
end
local function hudTap()
    return uiPress and not moved(uiPress,Users:GetMouseLocation())
end
local function blockedRight()
    return typing() or guiService.MenuIsOpen or Hud.walkBlocked()
        or not state or state.phase~=right.phase or choosing~=right.choosing
        or (state.self and state.self.uid)~=right.uid
end
local function releaseCamera()
    releaseRight()
    dragging,rotating,pinchStart,drag,twist=nil,nil,nil,nil,nil
end
local function setZoom(distance)
    if LobbyView.pen then LobbyView.zoom(distance) return end
    zoom=if choosing then math.clamp(distance,55,200) else math.clamp(distance,44,220)
end
local function turn(dx,dy)
    if LobbyView.pen then LobbyView.turn(dx,dy) return end
    if choosing then return end
    orbit=(orbit+dx+180)%360-180
    tilt=math.clamp(tilt+dy,-14,32)
end
local function easeCamera(dt,reduced)
    local alpha=reduced and 1 or 1-math.exp(-dt*16)
    viewYaw=(viewYaw+((orbit-viewYaw+180)%360-180)*alpha+180)%360-180
    viewTilt+=(tilt-viewTilt)*alpha
    viewZoom+=(zoom-viewZoom)*alpha
end
local function recenter()
    Hud.returnHero()
    releaseCamera()
    follow=true
    if state and state.self and not choosing then
        local me=state.self
        dest=Pieces.followPosition(me.uid,os.clock()) or pos(me.x,me.y)
        center=dest
    end
end
local function cameraAction(action)
    if LobbyView.pen and (action=="reset" or action=="follow") then
        LobbyView.reset(localSeat)
        recenter()
        return
    end
    if action=="reset" then
        zoom,orbit,tilt=if choosing then 97 else battleDistance(),0,0
        recenter()
    elseif action=="follow" then recenter()
    elseif action=="near" then setZoom(zoom-15)
    elseif action=="far" then setZoom(zoom+15)
    elseif action=="left" then turn(-15,0)
    elseif action=="right" then turn(15,0)
    elseif action=="higher" then turn(0,6)
    elseif action=="lower" then turn(0,-6)
    end
end
local function pan(dx,dy)
    if LobbyView.pen then turn(-dx,dy) return end
    local yaw=math.rad(viewYaw)
    local c,s=math.cos(yaw),math.sin(yaw)
    follow=false
    dest+=V(c*dx+s*dy,0,c*dy-s*dx)
end
-- CharacterAutoLoads is off. Own these keys only while in the social court.
-- Higher priority avoids a processed WASD event disappearing in PlayerModule.
local function hubKeys(_,phase,key)
    if TagDuel.active() then return Enum.ContextActionResult.Pass end
    if not (state and state.hub) then return Enum.ContextActionResult.Pass end
    local name=key.KeyCode.Name
    if phase==Enum.UserInputState.End or phase==Enum.UserInputState.Cancel then
        held[name]=nil
        if walking and not next(held) then releaseWalk() end
    elseif not canWalk() then
        return Enum.ContextActionResult.Pass
    elseif phase==Enum.UserInputState.Begin then
        if name=="Space" then transmit("jump",state.queue.epoch)
        else held[name]=1 end
    end
    return Enum.ContextActionResult.Sink
end
local function hubControls(active)
    actions:UnbindAction("CrossroadsWalk")
    if active then
        actions:BindActionAtPriority("CrossroadsWalk",hubKeys,false,Enum.ContextActionPriority.High.Value+1,
            Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,Enum.KeyCode.Space)
    end
end
script.Destroying:Connect(function() hubControls(false) end)
local function touchBlocked()
    return guiService.MenuIsOpen or typing()
end
local function releaseInput()
    cameraGesture()
    if allyAim() then aim(nil) end
    releaseCamera()
    releaseWalk()
end
script.Destroying:Connect(releaseRight)
Users.WindowFocusReleased:Connect(releaseInput)
Users.TextBoxFocused:Connect(releaseInput)
-- Core chat may focus its composer without a PlayerGui TextBox event.
local composer=chatService:FindFirstChildOfClass("ChatInputBarConfiguration")
if composer then
    local watching=composer:GetPropertyChangedSignal("IsFocused"):Connect(function()
        if composer.IsFocused then releaseInput() end
    end)
    script.Destroying:Connect(function() watching:Disconnect() end)
end
guiService.MenuOpened:Connect(releaseInput)
Users.InputBegan:Connect(function(i,busy)
    if TagDuel.active() then return end
    local kind=i.UserInputType
    if kind==Enum.UserInputType.MouseButton2 then
        releaseRight()
        if not state or dragging or typing() or guiService.MenuIsOpen or Hud.walkBlocked() then return end
        local point=Users:GetMouseLocation()
        if isUI(point) then uiPress=point return end
        if busy or os.clock()<tapAfter then return end
        right={point=point,at=os.clock(),phase=state.phase,choosing=choosing,
            uid=state.self and state.self.uid,action=armed,slot=slot}
        return
    end
    if busy or typing() or guiService.MenuIsOpen or i.KeyCode==Enum.KeyCode.Return then return end
    if kind==Enum.UserInputType.Keyboard then
        local name=i.KeyCode.Name
        if state and state.hub and (name=="W" or name=="A" or name=="S" or name=="D" or name=="Space") then return end
        if name=="Escape" or name=="X" then pendingShop=nil end
        if name=="W" or name=="A" or name=="S" or name=="D" then
            if canWalk() then
                Hud.returnHero()
                if allyAim() or armed=="advance" or armed=="move" or armed=="attack" then aim(nil) end
                held[name]=1
            end
            return
        end
        if Hud.key(name) or Hud.blocked() then return end
        if i.KeyCode==Enum.KeyCode.Space then cameraAction("follow")
        elseif i.KeyCode==Enum.KeyCode.Home then cameraAction("reset")
        elseif i.KeyCode==Enum.KeyCode.Q and not choosing then send("stop") aim(nil) end
    elseif kind==Enum.UserInputType.MouseButton3 and not right and not Hud.blocked() and not isUI(Users:GetMouseLocation()) then
        dragging=Users:GetMouseLocation()
        rotating=not choosing and (Users:IsKeyDown(Enum.KeyCode.LeftShift) or Users:IsKeyDown(Enum.KeyCode.RightShift))
    elseif kind==Enum.UserInputType.MouseButton1 and not right then
        if not dragging and os.clock()>=tapAfter then click(Users:GetMouseLocation(),false,false) end
    end
end)
Users.InputEnded:Connect(function(i,busy)
    if TagDuel.active() then return end
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        if i.UserInputState==Enum.UserInputState.Cancel then releaseRight() return end
        if not right then return end -- native HUD click handles its own release
        local point=Users:GetMouseLocation()
        local tap=not busy and not right.restore and not blockedRight() and not moved(right.point,point)
            and os.clock()-right.at<=.45 and armed==right.action and slot==right.slot
        releaseRight()
        if tap then click(point,true,false) end
        return
    end
    if i.UserInputType==Enum.UserInputType.Keyboard then
        held[i.KeyCode.Name]=nil
        if walking and not next(held) then releaseWalk() end
    end
    if i.UserInputType==Enum.UserInputType.MouseButton3 then dragging,rotating=nil,nil end
end)
Users.InputChanged:Connect(function(i,busy)
    if TagDuel.active() then return end
    if i.UserInputType==Enum.UserInputType.MouseMovement and (right or (uiPress and Users:IsMouseButtonPressed(Enum.UserInputType.MouseButton2))) then
        local point=Users:GetMouseLocation()
        if uiPress then
            if moved(uiPress,point) then uiPress=nil end
            return
        end
        if busy or blockedRight() or isUI(point) then releaseRight() return end
        local dx,dy=i.Delta.X,i.Delta.Y
        if not right.restore then
            if not moved(right.point,point) then return end
            if choosing and not LobbyView.pen then releaseRight() return end
            dx,dy=point.X-right.point.X,point.Y-right.point.Y
            right.restore=Users.MouseBehavior
            Users.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition
        end
        turn(-dx*.24,dy*.18)
        return
    end
    if Hud.blocked() or busy or guiService.MenuIsOpen or typing() then dragging=nil return end
    if i.UserInputType==Enum.UserInputType.MouseWheel then
        if isUI(Users:GetMouseLocation()) then return end
        setZoom(LobbyView.pen and LobbyView.distance-i.Position.Z*2 or zoom-i.Position.Z*10)
    elseif dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
        local point=Users:GetMouseLocation()
        local delta=point-dragging
        dragging=point
        if rotating then turn(-delta.X*.24,delta.Y*.18)
        else pan(-delta.X*zoom/700,-delta.Y*zoom/580) end
    end
end)
-- Inspect the same free circle as mouse hover without issuing a walk order.
Users.TouchLongPress:Connect(function(positions,phase,busy)
    if phase~=Enum.UserInputState.Begin or busy or touchBlocked() or #positions~=1 or pinchStart or twist or drag or os.clock()<tapAfter then return end
    if Hud.blocked() or isUI(positions[1]) then return end
    if not choosing then
        if state and state.self and not armed then
            local cam=workspace.CurrentCamera
            cameraGesture()
            inspect(cam,pickUnit(cam,positions[1],false,true))
        end
        return
    end
    local pad=Pieces.closest(positions[1])
    if pad then
        hoverPad=pad
        hoverUntil=os.clock()+6
        if LobbyView.pen and pad.code then cameraGesture() Hud.inspectStand(pad.code)
        else Hud.hover(pad.code or "?") end
    end
end)
Users.TouchTap:Connect(function(positions,busy)
    if not busy and not touchBlocked() and #positions==1 and not drag and not twist and not pinchStart and os.clock()>=tapAfter then
        click(positions[1],true,true)
    end
end)
-- A third contact or a lifted finger invalidates both battlefield gestures.
-- Their deltas are relative to Begin. Never resume from a stale baseline.
local function lostCameraPair(points)
    if choosing or (state and state.hub) or #points==2 or not (twist or pinchStart) then return false end
    twist,pinchStart=nil,nil
    cameraGesture()
    return true
end
Users.TouchRotate:Connect(function(points,angle,_,status,busy)
    if lostCameraPair(points) then return end
    if twist then cameraGesture() end
    if (choosing and not LobbyView.pen) or busy or touchBlocked() or Hud.blocked() or status==Enum.UserInputState.Cancel or status==Enum.UserInputState.End then
        twist=nil return
    end
    if status==Enum.UserInputState.Begin then
        drag,twist=nil,nil
        if #points~=2 or isUI(points[1]) or isUI(points[2]) then return end
        twist=angle
        cameraGesture()
    elseif twist then
        turn(-math.deg(angle-twist),0)
        twist=angle
    end
end)
Users.TouchPinch:Connect(function(points,scale,_,status,busy)
    if lostCameraPair(points) then return end
    if pinchStart then cameraGesture() end
    if busy or touchBlocked() or Hud.blocked() or status==Enum.UserInputState.Cancel or status==Enum.UserInputState.End then
        pinchStart=nil return
    end
    if status==Enum.UserInputState.Begin then
        drag,pinchStart=nil,nil
        if #points~=2 or isUI(points[1]) or isUI(points[2]) then return end
        pinchStart=LobbyView.pen and LobbyView.distance or zoom
        cameraGesture()
    end
    if pinchStart and scale>0 then setZoom(pinchStart/scale) end
end)
Users.TouchPan:Connect(function(points,delta,_,status,busy)
    if lostCameraPair(points) then return end
    if drag then cameraGesture() end
    if busy or touchBlocked() or pinchStart or twist or #points~=1 or Hud.blocked() or status==Enum.UserInputState.Cancel then drag=nil return end
    if status==Enum.UserInputState.Begin then
        drag=if isUI(points[1]) then nil else delta
        if drag then cameraGesture() end
    elseif drag then
        if LobbyView.pen then turn((drag.X-delta.X)*.28,(delta.Y-drag.Y)*.2)
        else pan((drag.X-delta.X)*zoom/660,(drag.Y-delta.Y)*zoom/530) end
        drag=delta
    end
    if status==Enum.UserInputState.End then drag=nil end
end)
local function key(k) return Users:IsKeyDown(k) and 1 or 0 end
local hoverClock=0
local probe
if Run:IsStudio() then
    workspace:GetAttributeChangedSignal("FrostboundD01"):Connect(function()
        if workspace:GetAttribute("FrostboundD01")~=true then probe=nil return end
        if probe then return end
        local factory=require(script.Parent:WaitForChild("FrameProbe"))
        local pilot=require(script.Parent:WaitForChild("Pilot"))
        probe=factory.start(os.clock(),pilot.pendingDetail)
    end)
end
Run:BindToRenderStep("FrostboundCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    if TagDuel.active() then return end
    local cam=workspace.CurrentCamera
    if not cam then return end
    if right and (blockedRight() or (right.restore and (Users.MouseBehavior~=Enum.MouseBehavior.LockCurrentPosition
        or not Users:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)))) then releaseRight() end
    easeCamera(dt,choosing or guiService.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true)
    if not Hud.walkBlocked() and not guiService.MenuIsOpen and not typing() then
        local a,b=key(Enum.KeyCode.Right)-key(Enum.KeyCode.Left),key(Enum.KeyCode.Down)-key(Enum.KeyCode.Up)
        if a~=0 or b~=0 then pan(a*dt*zoom,b*dt*zoom) end
    end
    local renderTime=os.clock()
    if follow and state and state.self then
        local actor=Hud.controlled() or state.self
        dest=Pieces.followPosition(actor.uid,renderTime) or pos(actor.x,actor.y)
    end
    steer(cam,renderTime)
    followDraft()
    if state and state.hub then dest=HubScene.render(dt,state.hub.uid) or dest
    else
        dest=V(math.clamp(dest.X,-339,344),0,math.clamp(dest.Z,-320,336))
    end
    center=center:Lerp(dest,1-math.exp(-dt*14))
    cam.CameraType=Enum.CameraType.Scriptable
    if LobbyView.pen then
        LobbyView.render(cam,center,dt,guiService.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true)
    else
    cam.FieldOfView=43
    -- Keep the ground in view even with a low tilt at far zoom.
    local zoom=viewZoom
    local pitch=math.rad(choosing and 32 or 42+viewTilt)
    local yaw=math.rad(viewYaw)
    local back=V(math.sin(yaw),0,math.cos(yaw))
    local focusPoint=center+(choosing and V(0,2,-12) or V(0,1,0)+back*3)
    -- Leave room above and below the home market for the scoreboard and ability bar.
    -- The normal lane camera and zoom limits stay unchanged outside the court.
    local market=0
    if not choosing and state and state.self then
        local home=pos(Layout.start(state.self.t))
        market=math.clamp((58-(center-home).Magnitude)/36,0,1)
    end
    local extra=math.min(40,math.max(0,(zoom-55)*1.22),math.max(0,(200-zoom)*.5))*market
    local far=(zoom+extra)*(cam.ViewportSize.X<cam.ViewportSize.Y and 1.3 or 1)
    cam.CFrame=CFrame.lookAt(focusPoint+(V(0,math.sin(pitch),0)+back*math.cos(pitch))*far,focusPoint)
    if follow and not choosing and not armed then
        local nudge=Pulse.offset(renderTime)
        if nudge~=0 then cam.CFrame*=CFrame.new(nudge,0,0) end
    end
    cam.Focus=CFrame.new(center)
    end
    checkInspection(cam)
    ShopSigns.layout(cam,renderTime)
    if (Users.MouseEnabled or (marker and marker.Visible)) and os.clock()>hoverClock then
        hoverClock=os.clock()+.09
        local point=Users.MouseEnabled and Users:GetMouseLocation()
        local active=Users.MouseEnabled and not Hud.controlled() and not choosing and (not armed or armed=="attack") and state and state.self and not Hud.blocked() and not isUI(point)
        updateOrder(cam,point,active)
        Pieces.highlightShop(active and not armed and cam:ViewportPointToRay(point.X,point.Y) or nil)
    end
    Pieces.render(renderTime)
    if probe then
        local uid=state and state.self and state.self.uid
        local root=uid and Pieces.followPosition(uid,renderTime)
        local summary=probe:frame(renderTime,dt,cam.CFrame.Position,uid,root,os.clock()-renderTime)
        if summary then probe=nil print(summary) end
    end
end)
Hud.start(send,focus,aim,cameraAction,hudTap)
World.build()
Pieces.gates()
-- Play is ordered. Remember the most recent transition even after cancel,
-- so a repeated snapshot cannot acknowledge a closed window.
local artToken,artDeadline,artSent
local function preparation(s,ready,total)
    local p=s.preparation
    if s.phase~="countdown" or type(p)~="table" or s.training or s.warmup then
        artDeadline=nil
        return
    end
    local token,seconds=p.token,p.secondsLeft
    if type(token)~="string" or token==""
        or type(seconds)~="number" or not (seconds>0 and seconds<=4) then return end
    local now=os.clock()
    if token~=artToken then
        artToken,artDeadline,artSent=token,now+seconds,false
    end
    if not artDeadline or now>=artDeadline then return end
    Hud.preparing(ready,total,math.min(seconds,artDeadline-now))
    if artSent or total~=10 or ready~=total then return end
    for _,id in p.designs do if not Tiers.byCode[id] then return end end
    artSent=true
    -- This receipt belongs to the match transition, never to sparring.
    bus:FireServer("ArtReady",token)
end
bus.OnClientEvent:Connect(function(kind,s,blob,flashes)
    if TagDuel.active() then return end
    if kind=="ping" then Hud.teamPing(s,blob); return end
    if kind=="receipt" then Hud.receipt(s,blob); return end
    if kind=="note" then Hud.message(s) return end
    local sample=probe
    local started=sample and os.clock()
    if sample then sample:arrival(started) end
    if (state and state.hub or s.hub) and (not state or (state.hub~=nil)~=(s.hub~=nil)) then
        hubControls(s.hub~=nil)
    end
    draft(s)
    if blob then
        s.units=Frame.decode(blob,C,s.heroes)
        if s.self and s.self.pickKey then
            for _,actor in s.units do
                if actor.uid==s.self.uid then
                    actor.x,actor.y,actor.angle=s.self.x,s.self.y,s.self.angle
                    break
                end
            end
        end
        if s.self then
            if s.duel and state and not state.duel and not s.self.inDuel then
                follow=false dest=pos(Layout.center(Layout.regions.DuelArea))
            elseif not s.duel and state and state.duel then
                follow=true
            end
            local current=pos(s.self.x,s.self.y)
            if not lastPos or (follow and (current-lastPos).Magnitude>58) then follow=true center=current end
            lastPos=current
        end
    else
        lastPos=nil
        if state and state.self then armed=nil slot=nil end
    end
    if state and state.warmup and not s.warmup then
        armed,slot,walking=nil,nil,nil
        table.clear(held)
        clearOrderFeedback()
        follow=true
    end
    if allyAim() and (not s.self or not s.self.alive or s.self.uid~=state.self.uid or s.self.code~=state.self.code
        or s.phase~="fight" or s.duel~=state.duel) then aim(nil) end
    feedback.transition(state,s)
    abilityCue(state,s)
    state=s
    TagDuel.lobby(s.hub~=nil and not s.hub.gallery and not Hud.walkBlocked() and not (s.queue and (s.queue.position or 0)>0))
    music.sync(s)
    if marker and (state.phase~="fight" or not state.self or choosing) then
        clearOrderFeedback()
    end
    if s.verdant~=nil then World.setBiome(s.verdant) end
    World.setDuel(s.duel)
    Hud.update(s)
    checkArrival(s)
    if Training then Training.update(s,send,aim,focus,Hud.trainingDock()) end
    preparation(s,Pieces.update(s,center))
    if flashes then for _,f in flashes do Pieces.effect(table.unpack(f)) end end
    if sample and probe==sample then sample:updated(os.clock()-started) end
end)
print("Frostbound field ready")

