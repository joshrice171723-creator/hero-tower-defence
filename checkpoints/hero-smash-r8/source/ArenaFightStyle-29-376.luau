-- Presentation only. Never computes a hit, input, cooldown, or resource cost.
local Gui=game:GetService("GuiService")
local Style={}
local O,U,S,V,C=UDim2.fromOffset,UDim2.new,UDim2.fromScale,Vector2.new,Color3.fromRGB
local ink,cream,gold=C(10,17,34),C(255,248,220),C(255,205,106)
local function block(parent,name,x,y,w,h,color,z,class)
    local o=Instance.new(class or "Frame")
    o.Name,o.Position,o.Size,o.ZIndex=name,O(x,y),O(w,h),z
    o.BackgroundColor3=color or ink
    o.BackgroundTransparency=if color then 0 else 1
    o.BorderSizePixel=0
    if o:IsA("TextButton") then o.Text="" o.AutoButtonColor=false end
    o.Parent=parent
    return o
end
local function round(o,r)
    local c=Instance.new("UICorner")
    c.CornerRadius=if r then UDim.new(0,r) else UDim.new(.5,0)
    c.Parent=o
end
local function edge(o,color,width)
    local line=Instance.new("UIStroke")
    line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    line.Color,line.Thickness=color,width or 1
    line.Parent=o
    return line
end
local function line(parent,name,x,y,w,h,size,z)
    local t=block(parent,name,x,y,w,h,nil,z,"TextLabel")
    t.Text,t.TextColor3,t.Font="",cream,Enum.Font.GothamBlack
    t.TextStrokeColor3,t.TextStrokeTransparency=ink,.12
    t.TextScaled=true
    local limit=Instance.new("UITextSizeConstraint")
    limit.MinTextSize,limit.MaxTextSize=7,size
    limit.Parent=t
    return t
end
local function face(art,pic,code)
    if pic:GetAttribute("PortraitHero")==code then return end
    pic:SetAttribute("PortraitHero",code)
    local old=pic:FindFirstChild("CelestialPortrait")
    if old then old:Destroy() pic.ImageTransparency=0 end
    if code~="Vesp" then art:face(pic,code) return end
    local preview=require(script.Parent.VesperPreview)
    local drawing=preview.draw(pic,0,0,100,100,pic.ZIndex)
    drawing.Name="CelestialPortrait"
    for _,part in drawing:GetChildren() do
        if part:IsA("GuiObject") then
            part.Size=S(part.Size.X.Offset/100,part.Size.Y.Offset/100)
            part.Position=S(part.Position.X.Offset/100,part.Position.Y.Offset/100)
        end
    end
    drawing.Size=S(1,1)
    pic.ImageTransparency=1
    pic.Visible=true
end
-- The cutouts, antialiased outline and hammered gold come from the original
-- screen atlas. Adjust only enamel and metal here, never the portrait pixels.
-- Runs once before the existing sheet is written, not as health changes.
local function byte(v)
    return math.clamp(math.floor(v+.5),0,255)
end
function Style.polishPlate(raw,width,x0,y0,east)
    for y=0,107 do
        local p=((y0+y)*width+x0)*4
        for x=0,315 do
            local a=buffer.readu8(raw,p+3)
            if a>25 then
                local r,g,b=buffer.readu8(raw,p),buffer.readu8(raw,p+1),buffer.readu8(raw,p+2)
                local u=if east then 315-x else x
                if r>125 and g>b+28 and r>g and b<190 then
                    -- A warm midtone and a near-white reflection on the gilding.
                    local t=math.max(0,(g-161)*.95)
                    r,g,b=r*1.13,g*1.05+t*.24,b*.59+t*1.56
                elseif (if east then b>115 and b>r+40 else r>115 and r>g+32) then
                    -- Keep the bevel profile, restore luminous team colors.
                    local lit=u>89 and y>=15 and y<=34
                    local s=if lit then 1.45 else 1.28
                    if east then
                        r,g,b=(r-70)*s+48,g*1.18,b*1.25
                    else
                        r,g,b=r*1.22,(g-137)*s+92,(b-127)*s+74
                    end
                elseif u>=93 and u<278 and y>30 and y<74 and b<74 and r<48 then
                    -- Soft reflected light below the colored rail.
                    local v=math.max(0,1-(y-30)/34)
                    v=v*v*.17
                    if east then g+=v*116 b+=v*228 else r+=v*198 b+=v*38 end
                end
                buffer.writeu8(raw,p,byte(r)) buffer.writeu8(raw,p+1,byte(g)) buffer.writeu8(raw,p+2,byte(b))
            end
            p+=4
        end
    end
end

local white=C(255,255,255)
local point,nk=ColorSequenceKeypoint.new,NumberSequenceKeypoint.new
local fade=NumberSequence.new({nk(0,.02),nk(.19,.26),nk(.47,.77),nk(.78,.96),nk(1,1)})
local function reflection(parent,name,x,y,w,h,color,z,alpha)
    local o=block(parent,name,0,0,1,1,color,z)
    o.AnchorPoint,o.Position,o.Size=V(.5,.5),S(x,y),S(w,h)
    o.BackgroundTransparency=alpha or 0
    local grad=Instance.new("UIGradient")
    grad.Type=Enum.GradientType.Elliptical
    grad.Transparency=fade
    grad.Parent=o
    return o,grad
end
local function glint(parent,x,y,span,z,tint)
    local spot=reflection(parent,"Glimmer",x,y,span,span,tint,z,.08)
    reflection(spot,"Ray",.5,.5,1.75,.105,white,z)
    reflection(spot,"Spark",.5,.5,.105,1.1,white,z)
    return spot
end
local function gild(pic,width)
    local metal=Instance.new("UIGradient",edge(pic,white,width))
    metal.Rotation=63
    metal.Color=ColorSequence.new({point(0,C(255,160,29)),point(.16,white),point(.33,C(255,197,60)),point(.5,C(167,72,16)),point(.69,C(255,213,70)),point(.78,white),point(1,C(250,149,21))})
end
local function halo(parent,east,cx,y,size)
    local tone=if east then C(29,181,255) else C(255,69,22)
    local aura,grad=reflection(parent,"CrestLight",.5,.5,1,1,tone,0)
    aura.Position,aura.Size=O(cx,y),O(size,size)
    grad.Transparency=NumberSequence.new({nk(0,1),nk(.49,1),nk(.63,.31),nk(.76,.63),nk(.9,.94),nk(1,1)})
end
-- Restore highlights on the frame without washing out the face.
function Style.portraitFinish(parent,pic,east)
    halo(parent,east,if east then 263 else 53,53,138)
    gild(pic,2.2)
    glint(pic,if east then .85 else .15,.15,.42,3,if east then C(145,245,255) else C(255,195,69))
end
-- Reflect the team color inside the existing press target. The inset light
-- leaves the center dark for the icon and the live charge measurement.
function Style.action(button,tone)
    local tint=if tone=="Coral" then C(255,49,13) elseif tone=="Violet" then C(167,47,255)
        elseif tone=="Azure" then C(5,180,255) elseif tone=="Jade" then C(32,255,173) else C(255,149,15)
    local _,g=reflection(button,"InnerRim",.5,.5,.91,.91,tint,1)
    g.Transparency=NumberSequence.new({nk(0,1),nk(.48,.94),nk(.8,.68),nk(.93,.26),nk(1,.66)})
    glint(button,.22,.145,.32,2,tint)
end

-- Pin a reflection to the bezel. Leave the artwork undimmed at rest.
function Style.trimGlow(button)
    local spot=glint(button,.092,.69,.23,5,C(255,182,40))
    spot.Size=S(.19,.31)
    return spot
end

local Badge={}
Badge.__index=Badge
function Style.badge(parent,art,east,hasReserves)
    local root=block(parent,if east then "RivalBadge" else "HeroBadge",0,0,316,if hasReserves then 134 else 108,nil,1)
    root.AnchorPoint=V(if east then 1 else 0,0)
    local self=setmetatable({root=root,scale=Instance.new("UIScale",root),art=art,east=east,
        hasReserves=hasReserves,reserves={},parts={}},Badge)
    local border=art:ornament(root,if east then "PlateAzure" else "PlateCoral",1)
    border.Size=O(316,108)
    if not border.Visible then
        local bg=block(root,"FallbackPlate",if east then 34 else 6,17,276,74,ink,1)
        round(bg,18) edge(bg,gold)
    end
    local pic=art:picture(root,"Portrait",2,true)
    pic.Position,pic.Size=O(if east then 222 else 12,12),O(82,82)
    self.pic=pic
    Style.portraitFinish(root,pic,east)
    local accent=if east then C(9,183,255) else C(255,42,31)
    local light=if east then C(180,253,255) else C(255,217,130)
    local deep=if east then C(10,73,182) else C(171,7,30)
    local seat=line(root,"Seat",if east then 233 else 23,84,60,18,12,5)
    seat.Text,seat.TextStrokeTransparency,seat.TextColor3=if east then "RIVAL" else "YOU",.17,white
    seat.BackgroundColor3,seat.BackgroundTransparency=white,0
    round(seat,5) edge(seat,gold,1.2)
    local tab=block(seat,"Enamel",0,0,60,18,white,4)
    -- Both sibling and global ZIndex modes show the lettering above the paint.
    seat.BackgroundTransparency=1
    tab.Parent=root
    tab.Position=seat.Position
    round(tab,5)
    local enamel=Instance.new("UIGradient",tab)
    enamel.Rotation=90
    enamel.Color=ColorSequence.new({point(0,light),point(.18,accent),point(.55,deep),point(1,C(32,21,55))})
    local align=if east then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
    self.name=line(root,"HeroName",if east then 48 else 105,29,163,22,18,4)
    self.name.TextXAlignment=align
    self.name.TextColor3=white
    local goldFace=Instance.new("UIGradient",self.name)
    goldFace.Rotation=90
    goldFace.Color=ColorSequence.new({point(0,white),point(.4,C(255,251,204)),point(.59,C(255,214,100)),point(1,C(255,144,38))})
    self.hp=line(root,"Health",if east then 52 else 105,48,159,30,23,5)
    self.hp.TextXAlignment=align
    self.hp.TextColor3=white
    -- The two 316×108 plate sprites mirror one another. Clip the loss mask
    -- to their original angled crest instead of drawing a second health bar.
    if border.Visible then
        local strip=block(root,"Life",if east then 21 else 96,16,199,19,nil,2)
        local spent=block(strip,"Spent",0,0,0,19,nil,2)
        spent.ClipsDescendants=true
        local dim=border:Clone()
        dim.Name="EmptyLine"
        dim.ImageColor3=C(45,53,79)
        dim.ZIndex=2
        if east then
            dim.Position=O(-21,-16)
        else
            spent.AnchorPoint=V(1,0) spent.Position=S(1,0)
            dim.AnchorPoint=V(1,0) dim.Position=U(1,21,0,-16)
        end
        dim.Parent=spent
        self.spent=spent
        local front=block(strip,"Edge",0,1,2,10,white,3)
        front.AnchorPoint=V(.5,0) round(front)
        self.front=front
        local hot=glint(strip,.5,.42,.1,3,light)
        hot.Size=O(25,18)
        self.hot=hot
    else
        local bg=block(root,"Life",if east then 45 else 101,18,170,9,ink,2)
        round(bg) edge(bg,gold)
        self.fill=block(bg,"Remaining",0,0,170,9,accent,3)
        round(self.fill)
        if east then self.fill.AnchorPoint=V(1,0) self.fill.Position=S(1,0) end
    end
    if hasReserves then
        for i=1,2 do
            local button=block(root,"Reserve"..i,0,0,56,56,nil,5,"TextButton")
            button.AnchorPoint=V(.5,.5)
            local portrait=art:picture(button,"Portrait",6,true)
            portrait.Position,portrait.Size=U(.5,-19,.5,-21),O(38,38)
            local rim=edge(portrait,white,1.8)
            local bezel=Instance.new("UIGradient",rim)
            bezel.Rotation=67
            bezel.Color=ColorSequence.new({point(0,light),point(.32,white),point(.62,accent),point(1,gold)})
            local meter=block(button,"Health",0,0,33,4,ink,7)
            meter.Position=U(.5,-16,.5,17)
            round(meter) edge(meter,ink)
            local f=block(meter,"Remaining",0,0,33,4,if east then C(78,215,255) else C(255,72,67),8)
            round(f)
            local status=line(button,"Status",0,0,39,18,14,9)
            status.Position=U(.5,-19,.5,-10)
            self.parts[i]={pic=portrait,fill=f,status=status,rim=rim}
            self.reserves[i]=button
        end
    end
    return self
end
function Badge:place(w,h,touch,phone,topY)
    local pad=if touch and phone then 5 elseif touch then 12 else 18
    local k=math.min((w*.5-pad-3)/316,if phone then math.clamp(h/506,.54,.745) elseif touch then math.clamp(w/1080,.78,1.06) else math.clamp(w/1280,.76,1.17))
    self.scale.Scale=k
    self.root.Position=O(if self.east then w-pad else pad,topY or 5)
    local extent=108
    if self.hasReserves then
        local target=if touch then math.max(50,math.ceil(44/k)) else 48
        local dir=if self.east then -1 else 1
        local center=if self.east then 187 else 129
        for i,b in self.reserves do
            b.Size=O(target,target)
            b.Position=O(center+dir*(i-1)*(target+2),104)
        end
        extent=math.ceil(104+target*.5)
        self.root.Size=O(316,extent)
    end
    return math.ceil(316*k),math.ceil(extent*k)
end
function Badge:update(code,name,hp,maxHp)
    face(self.art,self.pic,code)
    hp,maxHp=math.max(0,math.round(hp or 0)),math.max(1,math.round(maxHp or 1))
    self.name.Text=name or code or ""
    self.hp.Text=hp.." / "..maxHp
    local fraction=math.clamp(hp/maxHp,0,1)
    if self.spent then
        self.spent.Visible=fraction<1
        self.spent.Size=S(1-fraction,1)
        self.front.Visible=fraction>0 and fraction<1
        local pos=if self.east then 1-fraction else fraction
        local y=if fraction<.27 then 3 else 8
        self.front.Position=U(pos,0,0,if fraction<.27 then -2 else 3)
        self.hot.Visible=fraction>0
        self.hot.Position=U(pos,if fraction==1 then (if self.east then 9 else -9) else 0,0,y)
    else
        self.fill.Size=S(fraction,1)
    end
    self.hp.TextColor3=if fraction<.25 then C(255,130,91) else C(255,255,255)
end
function Badge:reserve(i,code,hp,maxHp,caption,active)
    local b,part=self.reserves[i],self.parts[i]
    b.Visible=code~=nil
    if not code then return end
    b.Active=active==true and not self.east
    b.Selectable=b.Active
    face(self.art,part.pic,code)
    local alive=(hp or 0)>0
    part.fill.Size=S(math.clamp((hp or 0)/math.max(maxHp or 1,1),0,1),1)
    part.rim.Color=if alive then white else C(115,116,137)
    part.pic.ImageColor3=if alive then C(255,255,255) else C(98,96,118)
    part.status.Text=caption or ""
end

-- Keyboard gestures live in Controls. Show only the controller binding in battle.
function Style.dashHint(parent,art)
    local frame=block(parent,"DashHint",0,0,156,52,ink,2)
    frame.Visible=false
    round(frame,8) edge(frame,C(229,185,99),1.35)
    local icon=art:ornament(frame,"dash",3)
    if not icon.Visible then art:glyph(icon,"Dash") end
    icon.Position,icon.Size=O(5,10),O(32,32)
    local label=line(frame,"Binding",38,0,114,52,13,4)
    label.Size=U(1,-42,1,0)
    label.Text="B  Dash"
    local hint={button=frame}
    function hint:update(visible,allowed)
        frame.Visible=visible
        if not visible then return end
        label.TextColor3=if allowed then gold else C(150,174,204)
        icon.ImageTransparency=if allowed then 0 else .5
    end
    return hint
end

-- Slide the waterline inside the rounded layer. The mask and color ramp are
-- allocated once per orb. Holding never starts an independent timer.
local function surface(parent,red,z,rect,radius)
    local fluid=block(parent,"Charge",0,0,1,1,C(255,255,255),z)
    fluid.AnchorPoint,fluid.Position=V(.5,.5),S(.5,.5)
    fluid.Size=if rect then S(1,1) else S(.845,.845)
    fluid.BackgroundTransparency=.12
    round(fluid,if rect then radius or 6 else nil)
    fluid.Visible=false
    local water=Instance.new("UIGradient")
    water.Rotation=90
    local point,alpha=ColorSequenceKeypoint.new,NumberSequenceKeypoint.new
    water.Color=ColorSequence.new({point(0,cream),point(.495,cream),
        point(.548,if red then C(255,191,55) else C(237,139,255)),
        point(.74,if red then C(250,80,48) else C(158,62,255)),
        point(1,if red then C(212,37,63) else C(81,48,210))})
    water.Transparency=NumberSequence.new({alpha(0,1),alpha(.48,1),alpha(.497,0),alpha(1,0)})
    water.Parent=fluid
    return function(f)
        if f==nil then fluid.Visible=false return end
        f=math.clamp(f,0,1)
        fluid.Visible=true
        local angle=if Gui.ReducedMotionEnabled or f>=1 then 0 else 3.5*math.sin(os.clock()*6.6)
        water.Rotation=90+angle
        water.Offset=V(0,.51-f*1.04)
    end
end
function Style.liquid(button,caption,tone)
    local inkLayer=surface(button,tone=="Coral",2,false)
    local icon=button:FindFirstChild("ActionIcon")
    if icon then icon.ZIndex=3 end
    caption.ZIndex=4
    local tank={idle=caption.Text}
    function tank:set(f)
        if f==nil and not self.last then return end
        inkLayer(f)
        if caption.Text~=self.last then self.idle=caption.Text end
        if f==nil then
            caption.Text=self.idle
            self.last=nil
        else
            self.last=if f>=1 then "FULL" else tostring(math.clamp(math.floor(f*100),0,99)).."%"
            caption.Text=self.last
        end
    end
    return tank
end
-- A single desktop mouse legend. Two flat masks split one identical shell.
-- Each half mirrors its real button, from an empty well to a full liquid fill.
-- Read the move locked by the server at press time. A cooldown may end mid-draw.
function Style.scribeHold(hero)
    -- Keep this shared HUD API. Cinder Vow already has the right center
    -- title, so only replace the mouse button caption after server confirmation.
    if hero.code=="HC10" and hero.charging then
        if hero.holdKind=="spell" then
            local skill=hero.secondarySlot and hero.skills and hero.skills[hero.secondarySlot]
            if skill and skill.code=="AOsh" then return nil,"Leap" end
        elseif hero.holdKind=="burst" then
            return nil,"Burst"
        elseif hero.holdKind=="power" then
            return nil,"Power"
        end
        return
    end
    if hero.code~="Ulic" or not hero.charging then return end
    local title,button
    if hero.holdKind=="spell" then
        local skill=hero.secondarySlot and hero.skills and hero.skills[hero.secondarySlot]
        if not skill or skill.code~="AUfn" then return end
        title,button=skill.name or "Grave Maw","Maw"
    elseif hero.holdKind=="burst" then
        title,button="Weapon burst","Burst"
    elseif hero.holdKind=="power" then
        title,button="Power shot","Power"
    else
        return
    end
    if hero.charging>=1 then title=title.." · FULL" end
    return title,button
end

function Style.mouse(parent)
    local root=block(parent,"MouseCharge",0,0,128,108,nil,3)
    local scale=Instance.new("UIScale",root)
    local mouse={root=root,halves={}}
    local body=block(root,"Housing",19,1,90,104,ink,4)
    round(body,39) edge(body,C(35,18,37),3)
    local rim=block(body,"Brass",1,1,88,102,C(255,255,255),5)
    round(rim,38)
    local gilding=Instance.new("UIGradient",rim)
    local point=ColorSequenceKeypoint.new
    gilding.Rotation=78
    gilding.Color=ColorSequence.new({point(0,C(255,249,211)),point(.18,C(255,192,87)),point(.43,C(152,83,32)),point(.70,cream),point(1,C(230,152,57))})
    local inner=block(body,"Shell",4,4,82,96,ink,6)
    round(inner,35)
    for i=1,2 do
        local left=i==1
        local color=if left then C(255,160,84) else C(212,165,255)
        local mask=block(inner,if left then "Left" else "Right",if left then 0 else 42,0,40,96,nil,7)
        mask.ClipsDescendants=true
        local side=block(mask,"Glass",if left then 0 else -42,0,82,96,C(255,255,255),7)
        round(side,35)
        local lens=Instance.new("UIGradient",side)
        lens.Rotation=90
        lens.Color=ColorSequence.new({point(0,if left then C(255,109,34) else C(185,86,255)),
            point(.22,if left then C(177,32,28) else C(97,37,185)),point(.69,C(27,28,55)),point(1,ink)})
        local fill=surface(side,left,8,true,35)
        local x=if left then 2 else 45
        local title=line(inner,"Click",x,21,35,18,12,11)
        title.TextColor3=color
        title.Text=if left then "LMB" else "RMB"
        local action=line(inner,"Action",if left then 0 else 43,40,39,18,11,11)
        mouse.halves[i]={water=fill,title=title,action=action,accent=color}
    end
    glint(rim,.12,.13,.39,9,gold)
    local seam=block(inner,"Seam",1,59,80,2,ink,9)
    round(seam)
    local slot=block(inner,"WheelWell",35,9,12,28,ink,10)
    round(slot)
    local wheel=block(slot,"Scroll",3,3,6,22,gold,11)
    round(wheel)
    for j=1,3 do block(wheel,"Tread",1,4*j+2,4,1,C(151,80,36),12) end
    local jewel=block(inner,"Ready",37,73,8,8,gold,10)
    jewel.Rotation=45
    edge(jewel,cream,1)
    local value=line(inner,"ChargeLevel",10,63,62,25,17,11)
    function mouse:place(x,y,w)
        scale.Scale=w/128
        root.Position=O(math.round(x),math.round(y))
    end
    function mouse:set(a,b,light,heavy)
        for i,part in self.halves do
            local f=if i==1 then a else b
            part.water(f)
            part.title.TextColor3=if f~=nil then cream else part.accent
            part.action.Text=if i==1 then light or "Hit" else heavy or "Sweep"
        end
        local f=a or b
        jewel.Visible=f==nil
        value.Visible=f~=nil
        if f~=nil then
            value.Text=if f>=1 then "FULL" else math.clamp(math.floor(f*100),0,99).."%"
            value.TextColor3=if f>=1 then gold else cream
        end
    end
    mouse:set()
    return mouse
end
return Style
