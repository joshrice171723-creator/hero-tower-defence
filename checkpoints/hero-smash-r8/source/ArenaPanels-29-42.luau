-- Shared presentation for the private Arena journey. All sizes are device pixels
-- in a Roblox CoreUISafeInsets root. The actionable area stays independent of art.
local C = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local U = require(script.Parent.SeriesUI)
local Tween = game:GetService("TweenService")
local rgb = Color3.fromRGB
local px = UDim2.fromOffset
local left, center = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center
local face = Font.fromEnum(Enum.Font.GothamBlack)
local italic = Font.new(face.Family, face.Weight, Enum.FontStyle.Italic)
local V = {}
V.__index = V
V.ink = rgb(9,16,34)
V.plate = rgb(13,25,45)
V.slate = rgb(27,48,76)
V.line = rgb(76,105,138)
V.paper = rgb(249,251,255)
V.cream = rgb(255,243,209)
V.quiet = rgb(192,215,237)
V.gold = rgb(255,203,78)
V.cyan = rgb(102,246,255)
V.mint = rgb(107,251,170)
V.red = rgb(255,151,130)
V.accents = {rgb(255,155,114),rgb(108,227,255),rgb(198,170,255),rgb(140,253,181)}
local white = Color3.new(1,1,1)
local dark = rgb(6,11,26)
local function make(kind, parent, name, x, y, w, h)
    local o = Instance.new(kind)
    o.Name = name
    o.BorderSizePixel = 0
    o.BackgroundTransparency = 1
    o.Position = px(math.round(x),math.round(y))
    o.Size = px(math.max(1,math.round(w)),math.max(1,math.round(h)))
    o.Parent = parent
    return o
end
local function round(o, n)
    if n and n > 0 then
        local r = o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
        r.CornerRadius = UDim.new(0, n)
        r.Parent = o
    end
    return o
end
function V.stroke(o, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Thickness = thickness or 1
    s.Color = color
    s.Transparency = transparency or 0
    s.Parent = o
    return s
end
function V.grad(o, top, bottom, angle)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(top, bottom)
    g.Rotation = angle or 90
    g.Parent = o
    return g
end
function V.box(p, name, x, y, w, h, color, radius, transparency)
    local o = make("Frame",p,name,x,y,w,h)
    if color then
        o.BackgroundColor3 = color
        o.BackgroundTransparency = transparency or 0
    end
    return round(o,radius)
end
function V.text(p, name, value, x, y, w, h, size, color, align, emphasis, wrap)
    local t = make("TextLabel",p,name,x,y,w,h)
    t.Text = value
    if emphasis == "display" then
        t.FontFace = italic
    else
        t.Font = if emphasis then Enum.Font.GothamBlack else Enum.Font.GothamBold
    end
    t.TextColor3 = color or V.paper
    t.TextXAlignment = align or left
    t.TextYAlignment = Enum.TextYAlignment.Center
    t.TextSize = size
    t.TextScaled = true
    t.TextWrapped = wrap == true
    local fit = Instance.new("UITextSizeConstraint")
    fit.MinTextSize = math.min(10,math.floor(h))
    fit.MaxTextSize = math.max(10,math.round(size))
    fit.Parent = t
    return t
end
function V.title(p, name, value, x,y,w,h,size,color,align)
    local drop = math.clamp(math.floor(size/16),1,4)
    local shadow = V.text(p,name.."Relief",value,x+1,y+drop,w,h,size,rgb(112,39,13),align,"display")
    shadow.TextStrokeTransparency = .12
    shadow.TextStrokeColor3 = dark
    local t = V.text(p,name,value,x,y,w,h,size,color or V.cream,align,"display")
    t.TextStrokeTransparency = .5
    t.TextStrokeColor3 = dark
    return t
end
function V.card(p,name,x,y,w,h)
    local panel = V.box(p,name,x,y,w,h,white,12,.045)
    V.grad(panel,rgb(21,40,69),V.ink,68)
    V.stroke(panel,V.line,1,.16)
    return panel
end
function V.meter(p,x,y,w,h,n,total,color)
    local rail = V.box(p,"Track",x,y,w,h,dark,h)
    if n>0 then
        local fill = V.box(rail,"Credit",0,0,math.max(h,w*math.clamp(n/total,0,1)),h,white,h)
        V.grad(fill,(color or V.cyan):Lerp(V.ink,.42),color or V.cyan,0)
    end
    return rail
end
function V.scroll(p,name,x,y,w,h,total)
    local list = make("ScrollingFrame",p,name,x,y,w,h)
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.CanvasSize = px(0,math.ceil(total))
    list.ScrollBarThickness = 4
    list.ScrollBarImageColor3 = V.cyan
    list.BorderSizePixel = 0
    list.ClipsDescendants = true
    return list
end
function V.new(owner, root, w, h)
    local portrait = (w < 510 and (h > w*.95 or not owner.landscape)) or h > w*1.22
    local tap = math.clamp(math.floor(h*.083),44,56)
    local pad = math.clamp(math.floor(math.min(w,h)*.036),8,27)
    local gap = math.clamp(math.floor(h*.017),5,13)
    local head = if portrait then tap+pad+64 else math.max(tap+2*pad, math.floor(h*.178))
    return setmetatable({
        owner=owner,root=root,ctx=owner.ctx,s=owner.ctx.state,page=owner.page,p=owner.params,
        w=w,h=h,tap=tap,pad=pad,gap=gap,headH=head,portrait=portrait,short=h<365,
        body=math.clamp(math.floor(h*.032),13,19),small=math.clamp(math.floor(h*.026),11,15),
        display=math.clamp(math.floor(h*.062),22,46),
    }, V)
end
function V:link(page,params)
    return function() self.ctx.go(page,params) end
end
function V:action(op,data)
    return function()
        if self.owner.pending then return end
        self.owner.pending = true
        self.ctx.send(op,data or {})
    end
end
function V:hit(p,name,x,y,w,h,fn,cue)
    local b = make("TextButton",p,name,x,y,w,h)
    b.Text = ""
    b.AutoButtonColor = false
    b.Selectable = fn ~= nil
    b.Active = fn ~= nil
    if fn then
        -- The hero picker/editor knows whether a particular action was accepted.
        -- It owns those cues, so a locked hero never sounds like confirmation.
        local explicit=name:sub(1,5)=="Pick_" or (name=="Submit" and self.owner.submit~=nil)
        local sound=if explicit then false elseif cue==nil then U.buttonCue(name,false) else cue
        local function usable()
            return b.Active and b.Interactable and self.owner.current==self.root and not self.owner.pending
        end
        b.Activated:Connect(function()
            if usable() then
                if sound then U.playUI(sound) end
                fn()
            end
        end)
        local function hover()
            if usable() then U.playUI("ui-hover.wav",.4) end
        end
        b.MouseEnter:Connect(hover)
        b.SelectionGained:Connect(hover)
    end
    return b
end
function V.hover(b,outline,hot)
    local c,t = outline.Color,outline.Transparency
    local function set(on)
        outline.Color = if on then hot or V.cream else c
        outline.Transparency = if on then 0 else t
    end
    b.MouseEnter:Connect(function() set(true) end)
    b.SelectionGained:Connect(function() set(true) end)
    b.MouseLeave:Connect(function() set(false) end)
    b.SelectionLost:Connect(function() set(false) end)
end
function V:button(p,name,label,x,y,w,h,fn,style)
    local main = style=="gold" or style=="fight"
    local b = self:hit(p,name,x,y,w,h,fn,U.buttonCue(name.." "..tostring(label or ""),main))
    local primary = style=="fight"
    local top = V.box(b,"Surface",0,0,w,h,white,math.min(10,h*.22))
    local edge = V.stroke(top,main and V.cream or (style=="teal" and V.cyan or V.line),main and 1.6 or 1,.08)
    if main then
        local g = V.grad(top,white,white)
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0,rgb(255,251,192)),
            ColorSequenceKeypoint.new(.44,rgb(255,215,99)),
            ColorSequenceKeypoint.new(.48,rgb(255,183,49)),
            ColorSequenceKeypoint.new(.95,rgb(255,161,27)),
            ColorSequenceKeypoint.new(1,rgb(255,206,80)),
        })
        V.box(top,"Shine",w*.08,2,w*.84,1,white,1,.32)
    else
        V.grad(top,style=="teal" and rgb(13,92,118) or V.slate, V.ink)
    end
    local fg = if main then rgb(44,26,28) elseif style=="teal" then V.cyan else V.paper
    V.text(top,"Label",label,6,3,w-12,h-6,primary and self.body+7 or self.body,fg,center,if primary then "display" else main)
    if fn then
        V.hover(b,edge,main and white or V.cyan)
        b.MouseButton1Down:Connect(function() top.Position=px(0,2) end)
        local function release() top.Position=px(0,0) end
        b.MouseButton1Up:Connect(release)
        b.MouseLeave:Connect(release)
    end
    return b
end
function V:art(p,key,radius)
    local image = self.ctx.art(p,key)
    if image then
        image.ScaleType = if key=="map" then Enum.ScaleType.Stretch else Enum.ScaleType.Crop
        round(image,radius)
    end
    return image
end
function V.backdrop(p,w,h,startAlpha,endAlpha,radius)
    local f = V.box(p,"Shade",0,0,w,h,dark,radius)
    local g = V.grad(f,white,white)
    g.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,startAlpha),
        NumberSequenceKeypoint.new(.31,math.min(1,startAlpha+.16)),
        NumberSequenceKeypoint.new(1,endAlpha),
    })
    return f
end
-- The image owns the whole display. The sibling input layer still obeys
-- CoreUISafeInsets so the system bar and the home gesture never cover taps.
function V.clearScene(owner)
    if owner.background then owner.background:Destroy() owner.background=nil end
    owner.artKey=nil
end
function V:scene(key)
    local owner=self.owner
    local layer=owner.dim
    if not layer then self:art(self.root,key,0) return end
    local frame=owner.background
    if frame and owner.artKey==key and frame:FindFirstChild("Illustration") then
        return frame.Illustration
    end
    local canvas=V.box(layer,"ArenaBackdrop",0,0,1,1,V.ink)
    canvas.Size=UDim2.fromScale(1,1)
    canvas.Active=true
    canvas.ZIndex=2
    local art=self:art(canvas,key,0)
    if key=="map" and art then
        -- Register the painted nodes to the inset layer. Keep the art full width.
        local offset=math.max(0,math.floor(-layer.AbsolutePosition.Y+.5))
        art.Position=px(0,offset)
        art.Size=UDim2.new(1,0,1,-offset)
        if offset>=36 then
            local sky=V.box(canvas,"Sky",0,0,1,offset,white)
            sky.Size=UDim2.new(1,0,0,offset)
            V.grad(sky,rgb(15,40,68),V.ink,86)
            local crest=V.text(sky,"MapTitle","CAMPAIGN",0,0,1,offset,self.body+4,V.cream,center,"display")
            crest.Size=UDim2.fromScale(1,1)
            V.box(sky,"Gold",0,offset-2,1,2,V.gold,0,.3).Size=UDim2.new(1,0,0,2)
        end
    else
        local shade=V.backdrop(canvas,1,1,.61,.022,0)
        shade.Size=UDim2.fromScale(1,1)
        if not art then V.grad(canvas,rgb(29,53,96),V.ink,55) end
    end
    V.clearScene(owner)
    owner.artKey,owner.background=key,canvas
    return art
end
function V.mapBounds(view,art,y,h,top,bottom)
    if not art then return end
    local layer=view.owner.dim
    local inset=math.max(0,math.floor(-layer.AbsolutePosition.Y+.5))
    art.Position=px(0,inset+y)
    art.Size=UDim2.new(1,0,0,h)
    local bg=art.Parent
    local function rail(name,offset,height)
        local box=bg:FindFirstChild(name) or V.box(bg,name,0,offset,1,1,V.ink)
        box.Position=px(0,offset)
        box.Size=UDim2.new(1,0,0,height)
        return box
    end
    rail("Controls",inset,top)
    rail("Footer",inset+bottom,math.max(1,layer.AbsoluteSize.Y-inset-bottom)+1)
end
function V:head(tag,title,backLabel,back,rightLabel,right)
    local w,d,t = self.w,self.pad,self.tap
    local bw = math.clamp(math.floor(w*.17),88,162)
    local y = if self.portrait then d else math.round((self.headH-t)/2)
    self:button(self.root,"Back",backLabel,d,y,bw,t,back)
    if right==false then
        local tagPlate=V.box(self.root,"RankPlate",w-bw-d,y,bw,t,V.ink,t/2,.08)
        V.stroke(tagPlate,V.gold,1,.17)
        V.text(tagPlate,"Rank",rightLabel,5,0,bw-10,t,self.body,V.gold,center,true)
    else
        self:button(self.root,"Utility",rightLabel or "Help",w-bw-d,y,bw,t,right or function() self.ctx.help(self.page) end)
    end
    self.owner.backHandler = back
    local x = self.portrait and d or d+bw+self.gap
    local top = self.portrait and y+t+4 or 0
    local area = w-2*x
    local h = self.headH-top
    local titleH = math.min(h*.59,self.display+10)
    local labelH = math.min(self.small+3,h*.33)
    local oy = top+(h-titleH-labelH)*.5
    local tagLabel = V.text(self.root,"Eyebrow",tag,x,oy,area,labelH,self.small,V.cyan,center,true)
    tagLabel.TextStrokeTransparency = .14
    tagLabel.TextStrokeColor3 = dark
    V.title(self.root,"Heading",title,x,oy+labelH,area,titleH,self.display,nil,center)
end
function V:portraitAt(parent,code,x,y,size,accent)
    local slot = V.box(parent,"Portrait_"..code,x,y,size,size,V.ink,math.ceil(size/2))
    local faceFrame = self.ctx.portrait(slot,code,math.floor(size))
    if faceFrame then
        round(faceFrame,math.ceil(size/2))
        local image = faceFrame:FindFirstChild("Portrait")
        if image then round(image,math.ceil(size/2)) end
    else
        V.text(slot,"Initial",string.sub(C.names[code] or "?",1,1),2,0,size-4,size,size*.5,V.cream,center,true)
    end
    local ring = V.box(slot,"Rim",0,0,size,size,nil,math.ceil(size/2))
    V.stroke(ring,accent or V.gold,math.clamp(size/40,1.25,2.6))
    return slot
end
function V:tile(p,name,key,x,y,w,h,title,sub,detail,fn)
    local b = self:hit(p,name,x,y,w,h,fn)
    b.BackgroundTransparency = 0
    b.BackgroundColor3 = V.plate
    round(b,10)
    self:art(b,key,10)
    V.backdrop(b,w,h,.93,.006,10)
    local line = V.stroke(b,V.line,1.3,.08)
    if fn then V.hover(b,line,V.gold) end
    local d = math.clamp(h*.07,7,16)
    local info = math.min(h*.2,self.small+4)
    local body = math.min(h*.205,self.body+5)
    local headline = math.min(h*.29,math.floor(self.display*.77)+4)
    local top = h-headline-body-d-(if detail then info else 0)
    V.title(b,"Title",title,d,top,w-2*d-22,headline,math.floor(self.display*.75))
    V.text(b,"Subtitle",sub,d,top+headline,w-2*d-20,body,self.body,V.paper)
    if detail then
        V.text(b,"Progress",detail,d,h-d-info,w-2*d-20,info,self.small,V.cyan)
    end
    V.text(b,"Forward","›",w-d-20,h-d-36,20,36,31,V.gold,center,true)
    return b
end
-- Gold pulse is limited to the one-off award view. Destroying the GUI also
-- tears down its tweens; there are no per-frame listeners on menu cards.
function V.burst(p,w,h)
    local radius = math.min(w,h)*.32
    for i=1,18 do
        local a = i*math.pi/9
        local dx,dy = math.cos(a),math.sin(a)
        local size = i%3==0 and 9 or 5
        local stars = V.box(p,"Spark",w*.5+dx*radius*.51,h*.4+dy*radius*.3,size,size,i%2==0 and V.cyan or V.gold,1)
        stars.Rotation = 45
        Tween:Create(stars,TweenInfo.new(.82+i*.018,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
            Position=px(w*.5+dx*radius*1.86,h*.4+dy*radius*1.15),BackgroundTransparency=1,Rotation=180,
        }):Play()
    end
end
return V
