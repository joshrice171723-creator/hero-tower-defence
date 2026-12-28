local wingedSheet=require(script.Parent.Crown).wingedSheet
local U=require(script.Parent.FrostUI)
local Art=require(script.Parent.ShopIllustration)
local Icons=require(script.Parent.Icons)
local W={}
local rgb = Color3.fromRGB
local night, panel, slate = rgb(5,5,24), rgb(14,21,58), rgb(23,36,82)
local edge, lit, teal = rgb(80,102,158), rgb(148,231,255), rgb(119,45,190)
local gold, ink, dim = rgb(255,211,118), rgb(235,242,251), rgb(161,184,207)
local function place(o,x,y,w,h)
	o.Position = UDim2.fromOffset(x,y)
	o.Size = UDim2.fromOffset(math.max(1,w),math.max(1,h))
	return o
end
local function box(parent,name,color,outline,click)
	local b = Instance.new(click and "TextButton" or "Frame")
	b.Name = name
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	if click then
		b.Text = ""
		b.Activated:Connect(click)
	end
	if outline then
		Instance.new("UICorner",b).CornerRadius = UDim.new(0,6)
		local line = Instance.new("UIStroke",b)
		line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		line.Color = outline
        if name~="Portrait" and name~="Art" then
            line.Thickness=1.4
            local rim=Instance.new("UIGradient",line)
            rim.Rotation=90
            rim.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.52,rgb(147,157,201)),
                ColorSequenceKeypoint.new(1,rgb(250,227,200))})
            local enamel=Instance.new("UIGradient",b)
            enamel.Rotation=90
            enamel.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,rgb(171,188,254)),
                ColorSequenceKeypoint.new(.07,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.49,rgb(202,213,255)),
                ColorSequenceKeypoint.new(.51,rgb(166,182,238)),
                ColorSequenceKeypoint.new(.93,rgb(100,117,192)),
                ColorSequenceKeypoint.new(1,rgb(59,65,133))})
        end
	end
	b.Parent = parent
	return b
end
local function label(parent,str,color,size,align)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = str
	t.TextScaled = true
	t.TextColor3 = color
	t.Font = Enum.Font.GothamBold
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	Instance.new("UITextSizeConstraint",t).MaxTextSize = size
	t.Parent = parent
	return t
end
-- Stretch the two plain rails and the middle row only.
local function wingedBorder(host)
    local sheet=wingedSheet(host)
    if not sheet then return end
    local xs,ys={0,132,254,706,828,960},{0,130,235,346}
    local parts={}
    for j=1,3 do
        for i=1,5 do
            local p=Instance.new("ImageLabel")
            p.BackgroundTransparency=1
            p.ImageContent=sheet
            p.ImageRectOffset=Vector2.new(xs[i],ys[j])
            p.ImageRectSize=Vector2.new(xs[i+1]-xs[i],ys[j+1]-ys[j])
            p.Parent=host
            table.insert(parts,p)
        end
    end
    return function(w,h,k)
        local corner,half=math.round(132*k),math.round(226*k)
        local x={0,corner,math.floor(w/2)-half,math.floor(w/2)+half,w-corner,w}
        local y={0,math.round(130*k),h-math.round(111*k),h}
        for j=1,3 do
            for i=1,5 do
                place(parts[(j-1)*5+i],x[i],y[j],x[i+1]-x[i],y[j+1]-y[j])
            end
        end
    end
end

W.border=wingedBorder
W.box=box
W.label=label
function W.icon(host,code,x,y,d)
    local holder=place(box(host,"Art",panel,gold),x,y,d,d)
    if code and code~="" then
        if not Art.item(holder,code) then Icons.draw(holder,"item",code,0,0,d,d) end
    else
        U.sigil(holder,d*.5,d*.5,d*.58,edge)
    end
end

function W.open(screen,team,hero,close,send)
    local veil=box(screen,"InventoryShield",night,nil,close)
    veil.ZIndex=30 veil.BackgroundTransparency=.38 veil.AutoButtonColor=false
    veil.Size=UDim2.fromScale(1,1)
    local shell=box(veil,"Satchel",panel,gold)
    shell.Active=true shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    shell.Size=UDim2.new(1,-16,1,-16)
    Instance.new("UISizeConstraint",shell).MaxSize=Vector2.new(608,492)
    local trim=wingedBorder(shell)
    local function words(parent,value,x,y,w,h,color)
        local l=place(label(parent,value,color,22,Enum.TextXAlignment.Center),x,y,w,h)
        l.Font=Enum.Font.Garamond l.TextStrokeTransparency=.6
        return l
    end
    local exit=box(shell,"Close",night,gold,close)
    words(exit,"×",0,0,44,44,gold)
    local title=words(shell,"BACKPACK   ·   "..hero.name,18,16,280,30,gold)
    local tip=words(shell,"Combat stays live",18,44,280,18,dim)
    local list=Instance.new("ScrollingFrame",shell)
    list.BackgroundTransparency=1 list.BorderSizePixel=0 list.ScrollBarThickness=4
    list.ScrollBarImageColor3=gold list.ScrollingDirection=Enum.ScrollingDirection.Y
    local function layout()
        local w,h=shell.AbsoluteSize.X,shell.AbsoluteSize.Y
        if w<180 or h<130 then return end
        if trim then trim(w,h,math.min(.21,w/990,h/420)) end
        place(exit,w-64,16,44,44)
        title.Size=UDim2.fromOffset(w-92,28) tip.Size=UDim2.fromOffset(w-92,18)
        place(list,18,68,w-36,h-92)
        list:ClearAllChildren()
        local y=0
        local function group(name,items,codes,action)
            words(list,name,0,y,w-44,28,gold)
            y+=32
            local cols=w>=490 and 2 or 1
            local cell=math.floor((w-44)/cols)
            for i,value in items do
                local occupied=value~=""
                local callback=occupied and function() send(action,team.active,i) end or nil
                local tile=place(box(list,"Gear"..i,occupied and slate or night,occupied and gold or edge,callback),
                    ((i-1)%cols)*cell,y+math.floor((i-1)/cols)*62,cell-6,56)
                W.icon(tile,codes[i],5,6,44)
                local compact=w<490
                local title=words(tile,occupied and value or "Open slot",54,compact and 7 or 5,cell-(compact and 153 or 67),compact and 42 or 26,occupied and ink or dim)
                if compact then title.TextXAlignment=Enum.TextXAlignment.Left end
                local verb=occupied and (action=="stash" and "Stow" or "Equip") or tostring(i)
                if compact then
                    words(tile,verb,cell-94,6,80,44,gold)
                else
                    words(tile,verb,54,32,cell-67,18,gold)
                end
            end
            y+=math.ceil(#items/cols)*62
        end
        group("Equipped",hero.items,hero.itemCodes,"stash")
        group("Shared gear",team.bag,team.bagCodes,"equip")
        if #team.bag==0 then words(list,"Stow an item to share it",0,y,w-44,24,dim) y+=28 end
        list.CanvasSize=UDim2.fromOffset(0,y+6)
    end
    shell:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
    return veil
end
return W
