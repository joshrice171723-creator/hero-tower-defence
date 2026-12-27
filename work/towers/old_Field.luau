local Users=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")

local starter=game:GetService("StarterGui")
task.spawn(function()
    for i=1,12 do
        if pcall(function()
            starter:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false)
            starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
        end) then break end
        task.wait(.4)
    end
end)
local p=Players.LocalPlayer
local S=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C=require(S:WaitForChild("Catalog"))
local Frame=require(S:WaitForChild("Frame"))
local World=require(script.Parent:WaitForChild("World"))
local Pieces=require(script.Parent:WaitForChild("Pieces"))
local Hud=require(script.Parent:WaitForChild("Hud"))
local bus=S:WaitForChild("Play")
local V=Vector3.new
local center=V(220,0,85)
local dest=center
local zoom=104
local follow=true
local state,armed,slot,lastPos
local function send(action,...)
    if action=="sound" then script.Parent:SetAttribute("SoundsOn",(...)) return end
    bus:FireServer(action,...)
end
local function pos(x,y) return V(x/16,0,-y/16) end
-- Selection and match use the same terrain, camera and unit renderer.
local D=require(S.Selection)
local Layout=require(S.Layout)
local choosing,localSeat=false,nil
local lastWalk,lastDx,lastDy=0,0,0
local hoverUntil,hoverPad=0,nil
local ceremony
local function draft(s)
    local seat
    local claims={}
    for _,q in s.players do
        if q.id==p.UserId then seat=q end
        if q.code then claims[q.code]=true end
    end
    local lobby=s.phase=="lobby" or s.phase=="countdown"
    if not lobby then
        claims={}
        for _,q in s.heroes do
            if not s.self or q.uid~=s.self.uid then claims[q.code]=true end
        end
    end
    local selecting=seat and seat.selecting and (lobby or s.self and s.self.selecting) or false
    local justEntered=selecting and (not choosing or localSeat.pen~=seat.pen)
    if choosing and not selecting and localSeat and seat and seat.code and not seat.random then
        local pad=D.byCode[seat.code]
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
        zoom=97
        dest=pos(seat.x,seat.y)
        center=dest
    elseif choosing and not selecting then
        follow=true zoom=88
    end
    if ceremony and ceremony.untilAt<=os.clock() then
        ceremony=nil
        if seat then Pieces.effect("blink",seat.x,seat.y,seat.x,seat.y,seat.t) end
    end
    localSeat=seat
    choosing=selecting
    Pieces.pen(choosing and seat.pen or nil,claims)
    if not lobby then return end
    for i,q in s.players do
        local x,y=q.x,q.y
        if q==seat and ceremony then x,y=ceremony.x,ceremony.y end
        table.insert(s.units,{uid=10000+i,code=q.code or "efon",name=if q.code then C.units[q.code].name else q.name,
            mine=q==seat,hero=true,level=1,hp=1,maxHp=1,t=q.pen,x=x,y=y,angle=q.angle,strike=0})
    end
    if seat and not selecting then
        for i,r in Layout.placed do
            if r[6]=="unit" and r[1]~="nenf" then
                table.insert(s.units,{uid=i+20000,code=r[1],name=C.units[r[1]].name,level=1,building=true,hp=1,maxHp=1,
                t=r[2],x=r[3],y=r[4],angle=math.rad(r[5]),strike=0})
            end
        end
    end
end
local function followDraft()
    if ceremony then dest=pos(ceremony.x,ceremony.y)
    elseif localSeat and (choosing or not state.self) and follow then
        dest=pos(localSeat.x,localSeat.y)
    end
    if not choosing then Pieces.trail(nil,nil) return end
    local function held(k) return Users:IsKeyDown(k) and 1 or 0 end
    if not Users:GetFocusedTextBox() and not Hud.blocked() then
        local dx=held(Enum.KeyCode.D)-held(Enum.KeyCode.A)
        local dy=held(Enum.KeyCode.W)-held(Enum.KeyCode.S)
        local now=os.clock()
        if dx~=lastDx or dy~=lastDy or (dx~=0 or dy~=0) and now-lastWalk>=.19 then
            send("walk",dx,dy)
            lastDx,lastDy,lastWalk=dx,dy,now
            follow=true
        end
        if now>hoverUntil then
            hoverPad=not Users.TouchEnabled and Pieces.closest(Users:GetMouseLocation()) or nil
            hoverUntil=now+.065
        end
        Hud.hover(hoverPad and hoverPad.code)
        Pieces.trail(localSeat,hoverPad)
    end
end


local function focus(x,y)
    local u=state and state.self
    follow=u and math.abs(x-u.x)<40 and math.abs(y-u.y)<40 or false
    dest=pos(x,y)
end
local targeted={}
for _,id in {"I00H","I00L","I00M","I00N","I00O","I00P","I00Q","I00R","I00S","I00T","I00A","I00D","I00E","I00G","I00K","I00W","I00X","wneg"} do targeted[id]=true end
local function aim(action,i)
    local u=state and state.self
    armed,slot=nil,nil
    if action and u and u.alive then
        local s=action=="cast" and C.spells[u.abilityCodes[i]]
        local it=action=="use" and u.items[tostring(i)]
        if (s and s.target=="self") or (it and not targeted[it.code]) then
            send(action,i,u.x,u.y,u.uid)
        else armed,slot=action,i end
    end
    Hud.aiming(armed,slot)
end
local function isUI(point)
    for _,g in p.PlayerGui:GetGuiObjectsAtPosition(point.X,point.Y) do
        if g:IsA("GuiButton") or g:IsA("ScrollingFrame") or g.Active then return true end
    end
    return false
end
local function click(point,order,touch)
    if not state or (not choosing and not state.self) or Hud.blocked() or isUI(point) then return end
    local cam=workspace.CurrentCamera
    local ray=cam:ViewportPointToRay(point.X,point.Y)
    if ray.Direction.Y>=-.001 then return end
    local at=ray.Origin-ray.Direction*(ray.Origin.Y/ray.Direction.Y)
    local x,y=16*at.X,-16*at.Z
    if choosing then
        local pad=Pieces.closest(point)
        if pad then x,y=pad.x,pad.y end
        hoverPad=pad
        hoverUntil=os.clock()+.75
        follow=true
        send("move",x,y)
        Pieces.effect("order",x,y,nil,nil,localSeat.pen)
        return
    end
    -- Roofs, signs and counters use their real geometry, even at a shallow zoom.
    if not armed and (not order or touch) then
        local vendor=Pieces.shopAt(ray)
        if vendor and Hud.openShop(vendor) then return end
    end
    local best,rating
    for _,u in state.units do
        local projection,visible=cam:WorldToViewportPoint(pos(u.x,u.y)+V(0,u.building and 4 or 2,0))
        if not visible then continue end
        local d=(projection.X-point.X)^2+(projection.Y-point.Y)^2
        local factor=cam.ViewportSize.Y/math.max(1,projection.Z)
        local r=math.max(touch and 20 or 11,factor*(u.building and 6 or u.hero and 4 or 2.25))
        if d<=r*r then
            if u.hero then d*=.72 end
            if order and u.t==state.self.t then d*=1.8 end
            if not rating or d<rating then rating=d best=u end
        end
    end
    if armed then
        if best then x,y=best.x,best.y end
        send(armed,slot,x,y,best and best.uid)
        aim(nil)
        return
    end
    if best and (not order or touch and (best.t==0 or best.t==state.self.t)) then
        Hud.inspect(best.uid)
        if not touch or best.building then return end
    end
    if order and best and best.t~=state.self.t and (best.t>0 or best.code=="nenf") then
        send("attack",best.uid)
        Pieces.effect("order",best.x,best.y,nil,nil,best.t)
    elseif order or not best then
        send("move",x,y)
        Pieces.effect("order",x,y,nil,nil,state.self.t)
    end
end
local dragging=false
local function pan(dx,dy)
    follow=false
    dest+=V(dx,0,dy)
end
Users.InputBegan:Connect(function(i,busy)
    if busy or Users:GetFocusedTextBox() then return end
    local kind=i.UserInputType
    if kind==Enum.UserInputType.Keyboard then
        if Hud.key(i.KeyCode.Name) or Hud.blocked() then return end
        if i.KeyCode==Enum.KeyCode.Space then follow=true
        elseif i.KeyCode==Enum.KeyCode.S and not choosing then send("stop") aim(nil) end
    elseif kind==Enum.UserInputType.MouseButton3 then dragging=true
    elseif kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.MouseButton2 then
        click(Users:GetMouseLocation(),kind==Enum.UserInputType.MouseButton2,false)
    end
end)
Users.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton3 then dragging=false end
end)
Users.InputChanged:Connect(function(i,busy)
    if Hud.blocked() or busy then return end
    if i.UserInputType==Enum.UserInputType.MouseWheel then zoom=math.clamp(zoom-i.Position.Z*10,55,200)
    elseif dragging and i.UserInputType==Enum.UserInputType.MouseMovement then pan(-i.Delta.X*zoom/700,-i.Delta.Y*zoom/580) end
end)
Users.TouchTap:Connect(function(positions,busy)
    if not busy and #positions==1 then click(positions[1],true,true) end
end)
local pinchStart
Users.TouchPinch:Connect(function(_,scale,_,status,busy)
    if busy or Hud.blocked() then return end
    if status==Enum.UserInputState.Begin then pinchStart=zoom end
    if pinchStart then zoom=math.clamp(pinchStart/math.max(.1,scale),55,200) end
end)
local drag
Users.TouchPan:Connect(function(points,delta,_,status,busy)
    if busy or #points~=1 or Hud.blocked() then drag=nil return end
    if status==Enum.UserInputState.Begin then drag=delta end
    if drag then pan((drag.X-delta.X)*zoom/660,(drag.Y-delta.Y)*zoom/530) drag=delta end
    if status==Enum.UserInputState.End then drag=nil end
end)
local function key(k) return Users:IsKeyDown(k) and 1 or 0 end
Run:BindToRenderStep("FrostboundCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    local cam=workspace.CurrentCamera
    if not cam then return end
    if not Hud.blocked() and not Users:GetFocusedTextBox() then
        local a,b=key(Enum.KeyCode.Right)-key(Enum.KeyCode.Left),key(Enum.KeyCode.Down)-key(Enum.KeyCode.Up)
        if a~=0 or b~=0 then pan(a*dt*zoom,b*dt*zoom) end
    end
    if follow and state and state.self then dest=pos(state.self.x,state.self.y) end
    followDraft()
    dest=V(math.clamp(dest.X,-339,344),0,math.clamp(dest.Z,-320,336))
    center=center:Lerp(dest,1-math.exp(-dt*14))
    cam.CameraType=Enum.CameraType.Scriptable
    cam.FieldOfView=43
    local pitch=math.rad(choosing and 32 or math.clamp(29+(zoom-55)*.36,28,64))
    local focusPoint=center+(choosing and V(0,2,-12) or V(0,1,3))
    -- Leave room above and below the home market for the scoreboard and ability bar.
    -- The normal lane camera and zoom limits stay unchanged outside the court.
    local market=0
    if not choosing and state and state.self then
        local home=pos(-2592,state.self.t==1 and -2304 or -512)
        market=math.clamp((58-(center-home).Magnitude)/36,0,1)
    end
    local extra=math.min(40,math.max(0,(zoom-55)*1.22),math.max(0,(200-zoom)*.5))*market
    local far=(zoom+extra)*(cam.ViewportSize.X<cam.ViewportSize.Y and 1.3 or 1)
    cam.CFrame=CFrame.lookAt(focusPoint+V(0,math.sin(pitch),math.cos(pitch))*far,focusPoint)
    cam.Focus=CFrame.new(center)
    Pieces.render(os.clock())
end)
Hud.start(send,focus,aim)
World.build()
Pieces.gates()
bus.OnClientEvent:Connect(function(kind,s,blob,flashes)
    if kind=="note" then Hud.message(s) return end
    draft(s)
    if blob then
        s.units=Frame.decode(blob,C,s.heroes)
        if s.self then
            if s.duel and state and not state.duel and not s.self.inDuel then
                follow=false dest=pos(400,-1440)
            elseif not s.duel and state and state.duel then
                follow=true
            end
            local current=pos(s.self.x,s.self.y)
            if not lastPos or (current-lastPos).Magnitude>58 then follow=true center=current end
            lastPos=current
        end
    else
        lastPos=nil
        if state and state.self then armed=nil slot=nil end
    end
    state=s
    game:GetService("Lighting").ClockTime=14.2 + math.sin(s.time*math.pi/240)*1.65
    World.setDuel(s.duel)
    Hud.update(s)
    Pieces.update(s,center)
    if flashes then for _,f in flashes do Pieces.effect(table.unpack(f)) end end
end)
print("Frostbound field ready")

