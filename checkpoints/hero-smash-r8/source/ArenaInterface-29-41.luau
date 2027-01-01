-- Arena interface lifecycle. The shell owns navigation, progression snapshots
-- and input focus. A single modal redraws on safe-area size or data changes.
local S = script.Parent
local V = require(S.ArenaPanels)
local Campaign = require(S.ArenaCampaign)
local Versus = require(S.ArenaVersus)
local Awards = require(S.ArenaAwards)
local Circuit = require(S.ArenaCircuit)
local render = {
    play=Versus.play, smashPlayChoice=Versus.smashPlayChoice, map=Campaign.map, difficulty=Campaign.difficulty, battles=Campaign.battles,
    pvp=Versus.pvp, mode=Versus.mode, queue=Versus.queue, found=Versus.found,
    smashPractice=Versus.smashPractice, training=Versus.training, smashTrainingMaps=Versus.smashTrainingMaps,
    cup=Circuit.cup, level=Awards.level, result=Awards.result,
}
local Interface={}
Interface.__index=Interface

local function layer(host,name,order,insets)
    local gui=Instance.new("ScreenGui")
    gui.Name=name
    gui.Enabled=false
    gui.ResetOnSpawn=false
    gui.DisplayOrder=order
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    gui.ScreenInsets=insets
    gui.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
    gui.ClipToDeviceSafeArea=insets~=Enum.ScreenInsets.None
    gui.Parent=host
    return gui
end
local function bounds(page,sz)
    -- Text and controls stay in the safe viewport, with no outer window.
    return math.max(1,math.floor(sz.X)),math.max(1,math.floor(sz.Y))
end
function Interface:_redraw()
    if self.destroyed or not self.page then return end
    local sz=self.layer.AbsoluteSize
    if sz.X<100 or sz.Y<100 then return end
    self.generation+=1
    local id=self.generation
    local w,h=bounds(self.page,sz)
    self.clock=nil
    self.backHandler=nil
    local root=V.box(self.layer,"Page_"..self.page,(sz.X-w)/2,(sz.Y-h)/2,w,h)
    root.Visible=false
    root.ClipsDescendants=true
    local view=V.new(self,root,w,h)
    render[self.page](view)
    if id~=self.generation then root:Destroy() return end
    local old=self.current
    self.current=root
    root.Visible=true
    if old then old:Destroy() end
    if self.clock then
        task.spawn(function()
            while self.generation==id and self.clock do
                self.clock(workspace:GetServerTimeNow())
                task.wait(.25)
            end
        end)
    end
end
function Interface.new(ctx)
    local self=setmetatable({ctx=ctx,generation=0,pending=false,landscape=true},Interface)
    self.dim=layer(ctx.gui,"ArenaCurtain",76,Enum.ScreenInsets.None)
    local curtain=V.box(self.dim,"Dimmer",0,0,1,1,V.ink,nil,0)
    curtain.Size=UDim2.fromScale(1,1)
    curtain.Active=true
    self.layer=layer(ctx.gui,"ArenaInterface",77,Enum.ScreenInsets.CoreUISafeInsets)
    self.resize=self.layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if self.resizeQueued or not self.page then return end
        self.resizeQueued=true
        task.defer(function()
            self.resizeQueued=false
            self:_redraw()
        end)
    end)
    return self
end
function Interface:show(page,params)
    if self.destroyed or not render[page] then return false end
    self.page=page
    self.params=params or {}
    self.pending=false
    self.dim.Enabled=true
    self.layer.Enabled=true
    self:_redraw()
    return true
end
function Interface:hide()
    V.clearScene(self)
    self.generation+=1
    self.page=nil
    self.params=nil
    self.clock=nil
    self.backHandler=nil
    self.pending=false
    self.dim.Enabled=false
    self.layer.Enabled=false
    if self.current then self.current:Destroy() self.current=nil end
end
function Interface:back()
    if not self.page then return false end
    if self.backHandler and not self.pending then self.backHandler() end
    return true
end
function Interface:update(op,payload)
    if self.destroyed then return end
    local p=payload or {}
    if op=="queue" or op=="found" then
        local old=self.params
        local same=old and op==self.page and old.mode==p.mode and old.kind==p.kind
        if same and ((op=="queue" and old.queuedAt==p.queuedAt)
            or (op=="found" and old.id==p.id and old.accepted==p.accepted)) then
            -- Count changes do not rebuild either team's portraits.
            self.params=p
            if self.clock then self.clock(workspace:GetServerTimeNow()) end
        else
            self.ctx.go(op,p)
        end
    elseif op=="cancelled" then
        local reason=if p.reason=="Search cancelled." then nil else p.reason
        self.ctx.go(if p.kind=="cup" then "cup" else "mode",{mode=p.mode,reason=reason})
    elseif op=="result" then
        self.ctx.go("result",p)
    elseif op=="state" and self.page then
        if self.page~="queue" and self.page~="found" then self:_redraw() end
    elseif op=="error" then
        self.pending=false
    end
end
function Interface:destroy()
    if self.destroyed then return end
    self.destroyed=true
    self.resize:Disconnect()
    self:hide()
    self.layer:Destroy()
    self.dim:Destroy()
end
return Interface
