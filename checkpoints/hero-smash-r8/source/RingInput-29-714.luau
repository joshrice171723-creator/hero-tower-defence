local Guide=require(game:GetService("ReplicatedStorage").Shared.CombatGuide)
-- Shared press state for keyboard, controller and multi-touch.
local UIS=game:GetService("UserInputService")
local Input={}
Input.__index=Input
local keymap={
    A="left",D="right",Left="left",Right="right",W="up",Up="up",S="down",Down="down",
    DPadLeft="left",DPadRight="right",DPadUp="up",DPadDown="down",Space="jump",ButtonA="jump",
    J="attack",ButtonX="attack",K="heavy",ButtonY="heavy",Q="special",ButtonB="special",One="Q",Two="E",Three="R",Four="T",T="T",
    ButtonL1="Q",ButtonR1="E",ButtonR2="R",ButtonL3="T",Y="extra1",ButtonR3="extra1",
    LeftShift="guard",E="guard",ButtonL2="guard",
    MouseButton1="attack",MouseButton2="heavy"
}
-- Session-only keyboard overrides; controller and mouse mappings are unchanged.
local options=script.Parent
local defaults={left="A",right="D",up="W",down="S",jump="Space",attack="J",heavy="K",
    special="Q",guard="LeftShift",Q="One",E="Two",R="Three",T="Four",extra1="Y"}
local names={Zero="0",One="1",Two="2",Three="3",Four="4",Five="5",Six="6",Seven="7",Eight="8",Nine="9",
    LeftShift="Shift",RightShift="R Shift"}
local function keyboardKey(key)
    return type(key)=="string" and (key:match("^[A-Z]$")~=nil or names[key]~=nil
        or key=="Space" or key=="Left" or key=="Right" or key=="Up" or key=="Down")
end
local function currentOverrides()
    local result={}
    for action in defaults do result[action]=options:GetAttribute("Key_"..action) end
    return result
end
function Input.bindingMap(overrides)
    if type(overrides)~="table" then return nil,"Invalid bindings." end
    local result=table.clone(keymap)
    for action,key in overrides do
        if not defaults[action] or not keyboardKey(key) then return nil,"Choose a supported keyboard key." end
        for old,mapped in result do
            if mapped==action and keyboardKey(old) then result[old]=nil end
        end
    end
    for action,key in overrides do
        if result[key] and result[key]~=action then return nil,"That key is already in use." end
        result[key]=action
    end
    return result
end
function Input.canBind(action,key)
    if not defaults[action] then return false,"Unknown action." end
    local changes=currentOverrides()
    changes[action]=key
    local map,reason=Input.bindingMap(changes)
    return map~=nil,reason
end
function Input.setBinding(action,key)
    local allowed,reason=Input.canBind(action,key)
    if not allowed then return false,reason end
    options:SetAttribute("Key_"..action,key)
    return true
end
function Input.resetBindings()
    for action in defaults do options:SetAttribute("Key_"..action,nil) end
end
function Input.keyLabel(action)
    local overrides=currentOverrides()
    local map=Input.bindingMap(overrides)
    local key=if map then overrides[action] or defaults[action] else defaults[action]
    return names[key] or key or action
end
function Input.deadzone(value)
    if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then return .14 end
    return math.clamp(value,.10,.30)
end
local function action(self,input)
    return self.bindings[input.KeyCode.Name] or self.bindings[input.UserInputType.Name]
end
function Input:refreshBindings()
    self.bindings=Input.bindingMap(currentOverrides()) or table.clone(keymap)
    self.gamepadDeadzone=Input.deadzone(options:GetAttribute("GamepadDeadzone"))
    -- Neutralize captured physical keys before accepting a changed mapping.
    if self.global then self:set(self.enabled,"all") end
end
local skills={Q=true,E=true,R=true,T=true,extra1=true}
function Input:spec(name)
    if not self.profile then return end
    if name=="attack" then return self.profile.basic end
    if name=="heavy" then return self.profile.secondary end
    if name=="extra1" then return self.profile.extraSkills[1] end
    return self.profile.skills[name]
end
function Input:read()
    local a={manual=true}
    for _,name in self.held do a[name]=true end
    if self.upJumpEvent and self.held[self.upJumpEvent] then a.jump=true end
    local x=(a.right and 1 or 0)-(a.left and 1 or 0)
    local y=(a.up and 1 or 0)-(a.down and 1 or 0)
    local function axis(k,v) return if math.abs(k)>self.gamepadDeadzone then k elseif math.abs(v)>.14 then v else 0 end
    a.x=x~=0 and x or axis(self.pad.X,self.stick.X)
    -- Keep the last movement source on neutral packets. A digital release
    -- must not clear the server's double-tap window on a gamepad or tablet.
    if a.left or a.right then self.axisAnalog=false
    elseif a.x~=0 then self.axisAnalog=true end
    a.analog=if self.axisAnalog~=nil then self.axisAnalog else (self.thumb~=nil or self.controller or self.mobile or false)
    a.y=y~=0 and y or axis(self.pad.Y,self.stick.Y)
    -- Movement input chooses the direction. Neutral keeps the server-owned facing.
    a.aimX,a.aimY=a.x,a.y
    return a
end
function Input:publish(gesture,cancelledButton)
    if self.enabled then
        local packet=self:read()
        packet.gesture,packet.cancelledButton=gesture,cancelledButton
        self.emit(packet)
    end
end
function Input:set(on,cancelledButton)
    self.enabled=on
    self.drag,self.padName,self.padDevice=nil,nil,nil
    for _,link in self.links do link:Disconnect() end
    table.clear(self.links)
    self.cursorX,self.cursorY,self.lastPointer=nil,nil,nil
    self.axisAnalog,self.flickSent=nil,nil
    self.lastUpTap,self.upJumpEvent=nil,nil
    self.aim=Vector2.zero
    table.clear(self.held)
    table.clear(self.began)
    self.thumb=nil
    self.pad=Vector2.zero
    self.stick=Vector2.zero
    if self.nub then self.nub.Position=UDim2.fromScale(.5,.5) end
    self:publish(nil,cancelledButton)
end
function Input:press(event,name,ui)
    -- Translate once, before the drag and press state capture the move.
    if self.profile and skills[name] then name=Guide.key(self.profile.code,name) end
    if self.held[event] or (self.drag and self.drag.event==event) then return end
    if skills[name] and self.profile then
        local m=self:spec(name)
        if not m or m.passive or m.mode=="passive" or m.disabled then return end
    end
    self.held[event]=name
    -- Double-tap W or Up to jump without losing the held upward attack direction.
    if not ui and name=="up" and event.UserInputType==Enum.UserInputType.Keyboard then
        local now=os.clock()
        if self.lastUpTap and now-self.lastUpTap<=.30 then
            self.upJumpEvent=event
            self.lastUpTap=nil
        else
            self.lastUpTap=now
        end
    end
    self:watch(event)
    self.began[event]=os.clock()
    if skills[name] or name=="attack" or name=="heavy" then self.padName=name end
    self:publish()
end
-- A touch can finish outside the button or be cancelled by the system.
-- Observe its own state as well as the global up event. Finish it exactly once.
function Input:watch(i)
    if not i.GetPropertyChangedSignal or self.links[i] then return end
    if i.UserInputType~=Enum.UserInputType.Touch then return end
    self.links[i]=i:GetPropertyChangedSignal("UserInputState"):Connect(function()
        local s=i.UserInputState
        if s==Enum.UserInputState.End or s==Enum.UserInputState.Cancel then
            self:finish(i,s==Enum.UserInputState.Cancel)
        end
    end)
end
function Input:bind(button,name)
    button.InputBegan:Connect(function(event)
        if self.enabled and (event.UserInputType==Enum.UserInputType.Touch or event.UserInputType==Enum.UserInputType.MouseButton1) then
            self:press(event,name,true)
        end
    end)
end
-- Publish analog threshold crossings immediately just like keyboard taps.
-- The 30 Hz ordinary packet stream still carries the held axis.
function Input:axisCrossing(before,after,initial)
    -- Mirror RingEngine.strideEdge. Send only one flick until re-armed.
    local neutral=math.abs(after.X)<.32 and math.abs(before.X)>=.32
    local flick=math.abs(after.X)>=.8 and not self.flickSent
    if neutral then self.flickSent=nil elseif flick then self.flickSent=true end
    local down=(before.Y>-.72 and after.Y<=-.72) or (before.Y<-.28 and after.Y>=-.28)
    if not initial and (down or neutral or flick) then self:publish() end
end
function Input:joystick(base,nub)
    self.base,self.nub=base,nub
    local function move(input,initial)
        local center=base.AbsolutePosition+base.AbsoluteSize*.5
        local diff=Vector2.new(input.Position.X,input.Position.Y)-center
        local r=math.max(1,base.AbsoluteSize.X*.33)
        local pct=diff/r
        if pct.Magnitude>1 then pct=pct.Unit end
        local prev=self.stick
        self.stick=Vector2.new(pct.X,-pct.Y)
        self:axisCrossing(prev,self.stick,initial)
        nub.Position=UDim2.new(.5,pct.X*r,.5,pct.Y*r)
    end
    base.InputBegan:Connect(function(event)
        if self.enabled and not self.thumb and (event.UserInputType==Enum.UserInputType.Touch or event.UserInputType==Enum.UserInputType.MouseButton1) then
            self.thumb=event
            self:watch(event)
            move(event,true)
            self:publish()
        end
    end)
    self.motion=move
end
-- A disconnected controller can miss its final button-up or neutral stick.
-- Clear only its physical inputs. A second source may still hold the action.
function Input:disconnectPad(device)
    local dropped={}
    local ownedStick=self.padDevice==device
    if ownedStick then
        self.pad,self.padDevice=Vector2.zero,nil
        self.flickSent=nil
    end
    for event,name in self.held do
        if event.UserInputType==device then
            self.held[event],self.began[event]=nil,nil
            dropped[name]=true
        end
    end
    if not ownedStick and not next(dropped) then return end
    if not next(self.held) and not self.thumb and not self.padDevice then
        self:set(self.enabled,"all")
        return
    end
    for _,name in self.held do dropped[name]=nil end
    if dropped[self.padName] then self.padName=nil end
    local cancel
    for name in dropped do
        if name=="attack" or name=="heavy" or skills[name] then
            cancel=if cancel then "all" else name
        end
    end
    self:publish(nil,cancel)
end
function Input.new(emit,command)
    local self=setmetatable({held={},began={},links={},emit=emit},Input)
    self:refreshBindings()
    self:set(false)
    self.global={}
    self.global[1]=UIS.InputBegan:Connect(function(i,used)
        if used or UIS:GetFocusedTextBox() then return end
        if self.leaveButton and i.UserInputType==Enum.UserInputType.Gamepad1
            and game:GetService("GuiService").SelectedObject==self.leaveButton then return end
        local a=action(self,i)
        if self.enabled and a then self:press(i,a,false)
        else command(i.KeyCode) end
    end)
    self.global[2]=UIS.InputChanged:Connect(function(i)
        if i.KeyCode==Enum.KeyCode.Thumbstick1 then
            local prev=self.pad
            self.pad=Vector2.new(i.Position.X,i.Position.Y)
            self.padDevice=if self.pad.Magnitude>0 then i.UserInputType else nil
            self:axisCrossing(prev,self.pad)
        elseif self.thumb and self.motion and (self.thumb==i or (self.thumb.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then self.motion(i) end
    end)
    self.global[3]=UIS.InputEnded:Connect(function(i) self:finish(i,i.UserInputState~=nil and i.UserInputState==Enum.UserInputState.Cancel) end)
    self.global[4]=UIS.WindowFocusReleased:Connect(function() self:set(self.enabled,"all") end)
    table.insert(self.global,UIS.GamepadDisconnected:Connect(function(device) self:disconnectPad(device) end))
    for action in defaults do
        table.insert(self.global,options:GetAttributeChangedSignal("Key_"..action):Connect(function() self:refreshBindings() end))
    end
    table.insert(self.global,options:GetAttributeChangedSignal("GamepadDeadzone"):Connect(function() self:refreshBindings() end))
    return self
end
function Input:finish(i,cancelled)
        if self.upJumpEvent==i then self.upJumpEvent=nil end
        local link=self.links[i]
        if link then link:Disconnect() self.links[i]=nil end
        if cancelled and self.thumb~=i then
            local button=self.held[i]
            if self.drag and self.drag.event==i then
                button=button or self.drag.name
                self.drag=nil
            end
            if not button then return end
            self.held[i],self.began[i]=nil,nil
            if self.padName==button then self.padName=nil end
            self:publish(nil,button)
            return
        end
        if self.thumb==i then
            self.thumb=nil
            self.nub.Position=UDim2.fromScale(.5,.5)
            self.stick=Vector2.zero
            self.flickSent=nil
            self:publish()
        elseif self.drag and self.drag.event==i and self.drag.onRelease then
            local d=self.drag
            self.held[i]=d.name
            self:publish()
            self.held[i]=nil
            self:publish()
            self.drag=nil
        elseif self.held[i] then
            local a=self.held[i]
            local dt=os.clock()-(self.began[i] or os.clock())
            self.held[i]=nil
            self.began[i]=nil
            self:publish(if a=="attack" or a=="heavy" or skills[a] then (dt<.24 and "tap" or "release") else nil)
            if self.drag and self.drag.event==i then self.drag=nil end
            if self.padName==a then self.padName=nil end
        end
end
function Input:destroy()
    self:set(false)
    for _,c in self.global do c:Disconnect() end
    table.clear(self.global)
end
return Input
