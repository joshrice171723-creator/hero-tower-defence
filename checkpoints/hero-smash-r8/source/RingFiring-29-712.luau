-- Eclipse Ring VFX
-- Private match settings. Use a local choice per input device, retained through rematches.
-- Movement is independent of aim. The server owns facing, range and ray contacts.
local UIS=game:GetService("UserInputService")
-- Preferences stay local to the device type. Tap assist is opt-in on touch only.
local Firing={}
Firing.__index=Firing
local C,V,U,O=Color3.fromRGB,Vector2.new,UDim2.new,UDim2.fromOffset
local gold,ink,ivory,steel=C(255,205,104),C(14,18,34),C(255,249,237),C(44,53,76)
local function shape(parent,key,x,y,w,h,txt)
    local o=Instance.new(if txt then "TextButton" else "Frame")
    o.Name=key
    o.BorderSizePixel=0
    o.BackgroundColor3=ink
    o.Size=O(w,h)
    o.Position=O(x,y)
    o.ZIndex=if key=="Firing" then 8 else 9
    o.Parent=parent
    if txt then
        o.Text=txt
        o.TextSize=14
        o.Font=Enum.Font.GothamBold
        o.TextColor3=ivory
    end
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,8)
    corner.Parent=o
    return o
end
local function edge(o,color,thickness)
    local stroke=Instance.new("UIStroke")
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    stroke.Thickness=thickness
    stroke.Color=color
    stroke.Parent=o
end
function Firing.new(hud,input,engine,stage)
    local self=setmetatable({hud=hud,input=input,engine=engine},Firing)
    self.scheme=UIS.PreferredInput
    local screen=hud.roundUI
    local button=shape(screen,"Settings",0,0,118,44,"Settings")
    button.BackgroundTransparency=.1
    button.Position=U(.5,-27,0,7)
    edge(button,gold,1)
    button.Visible=false
    self.button=button
    local panel=shape(screen,"Firing",0,0,282,100)
    self.panel=panel
    panel.Position=U(.5,-141,0,58)
    panel.Visible=false
    panel.Active=true
    edge(panel,gold,1.5)
    local title=Instance.new("TextLabel")
    title.Name="Title"
    title.Font=Enum.Font.GothamBold
    title.Text="DIRECTIONAL ATTACKS"
    title.BackgroundTransparency=1
    title.TextColor3=ivory
    title.TextSize=14
    title.ZIndex=9
    title.Size=U(1,0,0,38)
    title.Parent=panel
    self.title=title
    self.straight=shape(panel,"Straight",9,39,128,48,"Straight")
    self.free=shape(panel,"Aim",145,39,128,48,"Directional")
    self.auto=shape(panel,"Auto",194,39,79,48,"Auto")
    button.Text="Directional"
    button.AutoButtonColor=false
    button.Active=false
    button.Selectable=false
    button:SetAttribute("FiringMode","Directional")
    hud.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:refresh() end)
    self:refresh()
    return self
end
function Firing:refresh()
    self.hud.leave.AnchorPoint=V(.5,0)
    self.hud.leave.Position=U(.5,-71,0,7)
    self.panel.Visible=false
end
function Firing:bind(seat,profile)
    self.seat,self.profile=seat,profile
    self:refresh()
end
function Firing:hide()
    self.panel.Visible=false
    self.button.Visible=false
end
function Firing:enable()
    self:refresh()
    self.button.Visible=true
end
function Firing:draw(state)
    local input=self.input
    local current=UIS.PreferredInput
    if current~=self.scheme and not input.thumb and not next(input.held) then
        self.scheme=current
        input.controller=current==Enum.PreferredInput.Gamepad
        input.mobile=current==Enum.PreferredInput.Touch
        self.hud.controller=input.controller
        self.hud.mobile=input.mobile
        self.hud:layout()
        if self.skills then self.skills:layout() end
        self:refresh()
    end
    input.player=state.players[self.seat]
end
return Firing
