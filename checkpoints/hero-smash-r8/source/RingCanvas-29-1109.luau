-- The same RingStage.frame drives physics, contact contours and all scene mechanisms.
-- This asset library lives in ReplicatedStorage. Only the current stage is decoded.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Static=require(script.Parent.StaticArt)
local Codec=game:GetService("EncodingService")
local Stage=require(ReplicatedStorage.RingCommon.RingStage)
local Library=ReplicatedStorage.RingCommon.RingTextures
local Textures=require(Library)
local unpackImage=require(ReplicatedStorage:WaitForChild("ArenaTextureCodec"))
local Scenes=require(script.Parent.RingScenes)
local at,xy=UDim2.fromOffset,Vector2.new
local rgb=Color3.fromRGB
local white=rgb(255,255,255)
local Canvas={}
Canvas.__index=Canvas

local function create(self,key)
    if self.pause then self.pause() end
    local rec=Textures[key]
    local folder=Library:FindFirstChild(key)
    assert(folder and rec,"Missing texture "..key)
    local blocks={}
    for _,chunk in folder:GetChildren() do blocks[tonumber(chunk.Name)]=chunk.Value end
    local zipped=Codec:Base64Decode(buffer.fromstring(table.concat(blocks)))
    local data=Codec:DecompressBuffer(zipped,Enum.CompressionAlgorithm.Zstd)
    local w,h=rec[1],rec[2]
    local scale=self.factor
    data=unpackImage(data,w,h,self.pause,scale)
    assert(buffer.len(data)==4*math.ceil(w/scale)*math.ceil(h/scale),key)
    local size=xy(math.ceil(w/scale),math.ceil(h/scale))
    local image=Static.picture(size,data,true)
    if not self.root then image:Destroy() error("Ring scene closed",0) end
    self.owned[key]=image
    self.images[key]=image.content
end

function Canvas:paint(key,z,parent)
    if not self.images[key] then create(self,key) end
    local info=Textures[key]
    local p=Instance.new("ImageLabel")
    p.Name=key
    p.BackgroundTransparency=1
    p.BorderSizePixel=0
    p.ImageContent=self.images[key]
    p.ZIndex=z
    p.Size=at(info[1],info[2])
    p.Position=at(info[3],info[4])
    p.Parent=parent or self.root
    return p
end

function Canvas:frame(name,z,parent)
    local f=Instance.new("Frame")
    f.Name=name
    f.BackgroundTransparency=1
    f.BorderSizePixel=0
    f.Size=at(1672,941)
    f.ZIndex=z
    f.Parent=parent or self.root
    return f
end

function Canvas:flare(key,z,x,y,size,color,opacity)
    local e=self:paint(key,z)
    e.AnchorPoint=xy(.5,.5)
    e.Position=at(x,y)
    e.Size=at(size,size)
    e.ImageColor3=color or white
    e.ImageTransparency=1-(opacity or 1)
    return e
end

-- Position an illustrated rigid part with its own local bearing at a simulation point.
function Canvas:hinge(key,z,cx,cy)
    local p=self:paint(key,z)
    local r=Textures[key]
    p.AnchorPoint=xy(.5,.5)
    local dx,dy=r[3]+r[1]*.5-cx,r[4]+r[2]*.5-cy
    local function move(x,y,radians)
        local c,s=math.cos(radians),math.sin(radians)
        p.Position=at(x+dx*c-dy*s,y+dy*c+dx*s)
        p.Rotation=math.deg(radians)
    end
    move(cx,cy,0)
    return move,p
end

local function dispose(self)
    if self.root then self.root:Destroy() self.root=nil end
    for _,texture in self.owned do texture:Destroy() end
    table.clear(self.owned)
    table.clear(self.images)
    self.refresh=nil
end

local function mount(self)
    local root=Instance.new("Frame")
    root.Name="Ringout · "..self.map.name
    root.BackgroundColor3=rgb(15,19,34)
    root.BorderSizePixel=0
    root.Size=UDim2.fromScale(1,1)
    root.ClipsDescendants=true
    root.Parent=self.pane
    self.root=root
end

-- Keep the fighting plane legible even if the experience's image API is unavailable.
-- These contours come from the same live frame; no invisible gaps or stationary hazards.
local function contours(self)
    local accent=Color3.fromHex(self.map.tone)
    local fill=Instance.new("UIGradient")
    fill.Rotation=90
    fill.Color=ColorSequence.new(rgb(73,85,112),rgb(17,23,41))
    self.root.BackgroundColor3=white
    fill.Parent=self.root
    local parts={}
    local used=0
    local function line(x,y,w,h,rot,color,alpha,round)
        used+=1
        local bar=parts[used]
        if not bar then
            bar=self:frame("Route",4)
            bar.AnchorPoint=xy(.5,.5)
            local c=Instance.new("UICorner")
            c.Parent=bar
            parts[used]=bar
        end
        bar.Visible=true
        bar.Size=at(w,h)
        bar.Position=at(x,y)
        bar.Rotation=rot
        bar.BackgroundColor3=color
        bar.BackgroundTransparency=alpha or 0
        bar.UICorner.CornerRadius=if round then UDim.new(1,0) else UDim.new(0,2)
    end
    return function(f)
        used=0
        for _,pts in f.pixels do
            for i=1,#pts-1 do
                local a,b=pts[i],pts[i+1]
                local dx,dy=b[1]-a[1],b[2]-a[2]
                local x,y=(a[1]+b[1])*.5,(a[2]+b[2])*.5
                local l,rot=math.sqrt(dx*dx+dy*dy)+2,math.deg(math.atan2(dy,dx))
                line(x,y+12,l,24,rot,rgb(42,53,78),0)
                line(x,y,l,5,rot,accent,0)
            end
        end
        local function target(point)
            if not point then return end
            local s=math.max(26,2*point.pr)
            line(point.px,point.py,s,s,0,accent,.25,true)
            line(point.px,point.py,s*.65,s*.65,0,rgb(43,60,83),.08,true)
        end
        target(f.hook or f.ball or f.star or f.wheel)
        if f.lavaPx then line(836,f.lavaPx+470,1672,940,0,rgb(244,75,33),.12) end
        for _,set in {f.pivots or {},f.bumpers or {},f.valves or {},f.gates or {},f.rings or {}} do
            for _,p in set do target(p) end
        end
        for i=used+1,#parts do parts[i].Visible=false end
    end
end

local function build(self)
    local prefix="S"..self.id
    self:paint(prefix.."West",1)
    self:paint(prefix.."East",1)
    self.refresh=Scenes[self.map.id](self)
end

-- Keep the live collision contours on screen while each painting loads.
-- Build a hidden, complete scene before swapping. The preview and detail
-- passes use the same design, frame and simulation clock.
local function loadScene(self)
    local endAt=os.clock()+.004
    local function pause()
        if os.clock()>=endAt then
            task.wait()
            endAt=os.clock()+.004
        end
        assert(not self.closed,"Ring scene closed")
    end
    local function assemble(candidate)
        mount(candidate)
        candidate.root.Visible=false
        build(candidate)
        candidate:draw(self.time,self.state,self.sample)
    end
    for _,scale in {4,1,2} do
        if self.closed then return end
        local view=setmetatable({id=self.id,pane=self.pane,map=self.map,owned={},images={},factor=scale,pause=pause},Canvas)
        self.pending=view
        local ok,why=pcall(assemble,view)
        self.pending=nil
        if self.closed then dispose(view) return end
        if ok then
            dispose(self)
            self.root,self.owned,self.images=view.root,view.owned,view.images
            self.factor,self.refresh=view.factor,view.refresh
            view.pause=nil
            self.root:SetAttribute("ImageScale",scale)
            self.root.Visible=true
            self.ready=true
            if scale~=4 then self.finished=true return end
        else
            dispose(view)
            if scale==2 then warn("[Ringout] Artwork unavailable, retaining fallback",self.id,why) end
        end
    end
    self.finished=true
end

function Canvas.new(pane,id)
    local self=setmetatable({id=id,pane=pane,map=Stage.design(id),owned={},images={},factor=1},Canvas)
    local ui=pane:FindFirstAncestorWhichIsA("SurfaceGui")
    if ui then ui.ZIndexBehavior=Enum.ZIndexBehavior.Global end
    mount(self)
    -- A line-only collision diagram must never enter a live match.
    self:draw(0,{})
    task.defer(loadScene,self)
    local deadline=os.clock()+50
    while not self.ready and not self.finished and not self.closed and os.clock()<deadline do
        task.wait()
    end
    if not self.ready then
        self:close()
        error("Ringout stage art could not load",0)
    end
    return self
end
function Canvas:draw(t,state,frame)
    self.time,self.state,self.sample=t,state,frame
    if self.refresh then self.refresh(frame or Stage.frame(self.id,t,state),t,state or {}) end
end
function Canvas:close()
    self.closed=true
    if self.pending then dispose(self.pending) self.pending=nil end
    self.state,self.sample=nil,nil
    dispose(self)
end
return Canvas
