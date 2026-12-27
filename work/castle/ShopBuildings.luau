-- Fixed storefronts. All geometry is local to the existing shop actor, so
-- the renderer owns visibility and the server keeps each vendor's original ID.
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local Decor=require(script.Parent:WaitForChild("ShopDecor"))
local Shops={}
local storefronts=require(script.Parent:WaitForChild("FrostUI")).storefronts
local V,F,R,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi=math.pi
local M=Enum.Material
local gold,brass,ivory=C(255,192,37),C(192,112,18),C(255,236,137)
local ink,stone,sill=C(18,32,59),C(105,119,146),C(151,166,188)
local timber,oak,umber=C(92,47,24),C(162,92,42),C(53,31,29)
local blue,purple,snow=C(22,78,202),C(110,53,178),C(237,249,255)
local flame,mint=C(255,177,45),C(31,248,185)
local shopStyles={
    nC05={V(16,11,12),blue,"hall"},
    nC15={V(30,15,14),blue,"sun"},
    nC16={V(30,15,14),purple,"moon"},
    ngme={V(26,13,14),C(8,125,124),"potion"},
    nC12={V(20,12,12),C(32,112,191),"shirt"},
    n006={V(20,12,12),C(105,64,164),"anvil"},
    n00B={V(20,12,12),C(28,139,115),"eye"},
    n00C={V(20,12,12),C(179,47,35),"fire"},
}
function Shops.isShop(code) return shopStyles[code]~=nil end
function Shops.accent(code) return shopStyles[code][2] end
function Shops.bounds(code)
    local style=shopStyles[code]
    return style and style[1]
end

-- Group the connected bays by team and X coordinate, independent of spawn order.
local hallRows={}
for _,row in Layout.placed do
    if row[1]=="nC05" then
        local xs=hallRows[row[2]] or {}
        table.insert(xs,row[3])
        hallRows[row[2]]=xs
    end
end
for _,xs in hallRows do table.sort(xs) end

-- Short descriptions of the catalog at this site. Keep the original
-- shop name on the first line and all offer details in the existing shop.
local specialties={
    nC05="Hire troops",nC15="Army upgrades",nC16="Army upgrades",
    ngme="Potions & stats",nC12="Armor & gear",n006="Orbs & relics",
    n00B="Wards & control",n00C="Spells & summons",
}
-- Only active actor plaques register. Project into screen space so a distant
-- market keeps its full name without competing for the same line of pixels.
local signs={}
local nextLayout=0
function Shops.layout(camera,now)
    if now<nextLayout then return end
    nextLayout=now+.06
    local taken={}
    local size=camera.ViewportSize
    for _,s in ipairs(signs) do
        local gui=s.gui
        local anchor=gui.Adornee
        gui.Enabled=false
        if not anchor or not anchor:IsDescendantOf(workspace) then continue end
        local p,visible=camera:WorldToViewportPoint(anchor.Position+gui.StudsOffsetWorldSpace)
        if not visible then continue end
        local compact=p.Z>135 or size.Y<540
        local w,h=compact and 102 or 134,compact and 34 or 43
        s.role.Visible=not compact
        s.padding.PaddingBottom=UDim.new(0,compact and 2 or 18)
        s.face.TextYAlignment=compact and Enum.TextYAlignment.Center or Enum.TextYAlignment.Top
        gui.Size=UDim2.fromOffset(w,h)
        for _,step in {0,1,-1,2,-2} do
            local y=p.Y-step*(h+3)
            if y<h/2 or y>size.Y-h/2 then continue end
            local x=size.X>w+2 and math.clamp(p.X,w/2+1,size.X-w/2-1) or size.X/2
            local clear=true
            for _,r in ipairs(taken) do
                if math.abs(x-r.x)<(w+r.w)/2+2 and math.abs(y-r.y)<(h+r.h)/2+2 then clear=false break end
            end
            if clear then
                gui.SizeOffset=Vector2.new((x-p.X)/w,(p.Y-y)/h)
                gui.Enabled=true
                table.insert(taken,{x=x,y=y,w=w,h=h})
                break
            end
        end
    end
end
local function plaque(model,u,x,y,z,accent)
    local text=storefronts[u.code] or u.name
    local gui=Instance.new("BillboardGui")
    gui.Name="ShopName"
    gui.Adornee=model.PrimaryPart
    gui.StudsOffsetWorldSpace=V(x,y,z)
    gui.Size=UDim2.fromOffset(134,43)
    gui.LightInfluence=0
    gui.AlwaysOnTop=true
    gui.MaxDistance=640
    local face=Instance.new("TextLabel")
    face.AnchorPoint=Vector2.new(.5,.5)
    face.Position=UDim2.fromScale(.5,.5)
    local bounds=Instance.new("UISizeConstraint")
    bounds.MaxSize=Vector2.new(130,39)
    bounds.Parent=face
    face.Size=UDim2.new(1,-4,1,-4)
    face.BorderSizePixel=0
    face.BackgroundColor3=ink:Lerp(accent,.19)
    face.TextColor3=snow
    face.TextStrokeTransparency=.85
    face.TextStrokeColor3=ink
    face.Font=Enum.Font.GothamBold
    face.Text=text
    face.TextSize=15
    face.TextScaled=true
    local titleSize=Instance.new("UITextSizeConstraint")
    face.TextWrapped=true
    titleSize.MinTextSize=10
    titleSize.MaxTextSize=15
    titleSize.Parent=face
    face.TextYAlignment=Enum.TextYAlignment.Top
    local padding=Instance.new("UIPadding")
    padding.PaddingTop=UDim.new(0,2)
    padding.PaddingBottom=UDim.new(0,18)
    padding.PaddingLeft=UDim.new(0,2)
    padding.PaddingRight=UDim.new(0,2)
    padding.Parent=face
    local role=Instance.new("TextLabel")
    role.Name="Sells"
    role.BackgroundTransparency=1
    role.Size=UDim2.new(1,-4,0,17)
    role.Position=UDim2.fromOffset(2,17)
    role.Font=face.Font
    role.TextColor3=ivory
    role.TextStrokeColor3=ink
    role.TextStrokeTransparency=.48
    role.TextScaled=true
    local limit=Instance.new("UITextSizeConstraint")
    limit.MinTextSize=9
    limit.MaxTextSize=12
    limit.Parent=role
    role.Text=specialties[u.code]
    role.Parent=face
    local round=Instance.new("UICorner")
    round.CornerRadius=UDim.new(0,6)
    round.Parent=face
    local rim=Instance.new("UIStroke")
    rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    rim.Color=accent:Lerp(ivory,.52)
    rim.Thickness=2
    rim.Parent=face
    -- Highlight the metal rim alone, keeping both text lines unshaded.
    local bevel=Instance.new("UIGradient")
    bevel.Rotation=78
    bevel.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,snow),
        ColorSequenceKeypoint.new(.32,ivory),
        ColorSequenceKeypoint.new(.58,C(154,147,186)),
        ColorSequenceKeypoint.new(1,snow),
    })
    bevel.Parent=rim
    face.Parent=gui
    local sign={gui=gui,role=role,padding=padding,face=face}
    table.insert(signs,sign)
    gui.Destroying:Connect(function()
        local i=table.find(signs,sign)
        if i then table.remove(signs,i) end
    end)
    gui.Parent=model
end

local function lamp(p,f,lit,tint)
    local glass=p(f,.73,1.03,.73,flame,M.Neon)
    for _,k in {-1,1} do p(f*F(0,.56*k,0),.94,.2,.94,brass) end
    if lit then
        local light=Instance.new("PointLight")
        light.Name="Counter lantern"
        light.Color=tint or C(255,188,110)
        light.Brightness=1.68
        light.Range=9
        light.Shadows=false
        light.Parent=glass
    end
end

local function disc(p,f,size,color,material)
    return p(f*R(pi/2,0,0),size,.24,size,color,material,"c")
end

local function pennant(p,f,color)
    p(f,2.5,4.1,.21,color)
    p(f*F(0,-1.5,0)*R(0,0,pi/4),1.76,1.76,.2,color)
    p(f*F(0,2.04,.08),3.1,.26,.32,gold)
    for _,k in {-1,1} do
        p(f*F(0,0,.15)*R(0,0,k*.76),.24,2.12,.15,gold)
    end
end

-- The roof pitches toward +Z. Its medallions lie on the slope so they can
-- be read even with the overhead camera at maximum zoom.
local function roof(p,w,h,color)
    local f=F(0,h,1.52)*R(.58,0,0)
    p(F(0,h,-2.74)*R(-.58,0,0),w,.54,5.4,color)
    p(f,w,.69,5.55,color)
    for _,i in {-1,1} do
        p(f*F(0,.32,i*.94),w,.13,.13,color:Lerp(ink,.39))
    end
    p(f*F(0,0,2.76),w,.48,.36,gold)
    p(f*F(0,.39,-2.57),w,.54,1.03,snow)
    p(f*F(0,.36,2.55),w,.42,.6,snow)
    for _,k in {-1,1} do
        p(f*F(k*w*.36,.45,2.25),w*.27,.51,1.63,snow,nil,"s")
        p(f*F(k*w*.19,.48,-2.28),w*.21,.53,1.69,snow,nil,"s")
    end
    return f*F(0,.56,0)*R(-pi/2,0,0)
end

local function flask(p,f,s,color)
    p(f,1.73*s,1.71*s,1.21*s,color,M.Neon,"s")
    p(f*F(0,.93*s,0),.7*s,.65*s,.7*s,snow,nil,"c")
    p(f*F(0,1.22*s,0),.91*s,.19*s,.91*s,gold,nil,"c")
    p(f*F(0,1.44*s,0),.62*s,.33*s,.62*s,oak,nil,"c")
    if s>1 then
        p(f*F(-.32*s,.3*s,.49*s),.28*s,.29*s,.15*s,snow,M.Neon,"s")
        p(f*F(0,.34*s,.55*s),1.3*s,.11*s,.14*s,snow,nil,"s")
    end
end

local function insignia(p,f,sign,col)
    disc(p,f,5.65,gold)
    disc(p,f*F(0,0,.15),5.21,col:Lerp(ink,.69),M.Fabric)
    f*=F(0,0,.38)
    local function stamp(x,y,w,h,r,c,z)
        p(f*F(x,y,z or 0)*R(0,0,r or 0),w,h,.39,c or gold)
    end
    if sign=="sun" then
        disc(p,f,2.9,gold)
        disc(p,f*F(0,0,.14),2.39,flame,M.Neon)
        for i=1,8 do p(f*R(0,0,i*pi/4)*F(0,1.99,0),.47,.77,.35,gold) end
    elseif sign=="moon" then
        disc(p,f,4.05,snow,M.Neon)
        disc(p,f*F(.71,.56,.14),3.21,col:Lerp(ink,.76))
        stamp(1.04,.75,.83,.83,pi/4,ivory,.27)
    elseif sign=="potion" then
        flask(p,f*F(0,-.49,.07)*R(0,0,-.2),1.86,mint)
    elseif sign=="shirt" then
        for _,k in {-1,1} do stamp(k*1.39,.88,1,1.1,k*.67) end
        stamp(0,0,2.24,3.15)
        stamp(0,1.53,.86,.84,pi/4,ink,.08)
    elseif sign=="anvil" then
        stamp(0,.78,4.03,1.03)
        stamp(0,-.31,1.6,1.45)
        stamp(0,-1.23,3.31,.61)
        stamp(-1.28,.37,1.08,.88,-.68)
    elseif sign=="eye" then
        p(f,4.52,2.57,.44,gold,nil,"s")
        disc(p,f*F(0,0,.21),1.96,ink)
        stamp(0,0,.84,.84,pi/4,mint,.36)
    elseif sign=="fire" then
        stamp(-.44,.47,2.19,2.48,.57,flame)
        stamp(.92,-.03,1.42,2.12,-.48,gold)
        disc(p,f*F(0,-.42,0),3.14,gold)
        stamp(0,-.68,1.43,1.43,pi/4,ivory,.18)
    elseif sign==1 then -- hammer
        stamp(-.38,-.36,.55,3.63,-.77)
        stamp(.8,.89,2.37,1.34,-.77,ivory,.09)
    elseif sign==2 then -- kite shield
        stamp(0,.37,3.06,2.36)
        stamp(0,-.43,2.23,2.23,pi/4)
        stamp(0,.12,.25,2.97,0,ivory,.14)
    elseif sign==3 then -- cannon
        stamp(-.18,.68,3.79,1.22,.35)
        stamp(1.54,1.28,.49,1.74,.35,ivory,.06)
        disc(p,f*F(-.22,-.75,.11),2.23,gold)
        disc(p,f*F(-.22,-.75,.26),1.45,ink)
        for _,k in {-1,1} do stamp(-.22,-.75,.22,1.8,k*.78,gold,.41) end
    elseif sign==4 then -- gauntlet
        stamp(0,-.25,2.48,1.81)
        stamp(0,-1.48,2.68,.45,0,ivory)
        for i=0,3 do stamp(i*.7-.99,1,.61,1.13-.1*math.abs(i-1),0,ivory) end
        stamp(-1.36,.07,.85,1.81,.48,gold,.17)
    elseif sign==5 then -- bow
        for _,k in {-1,1} do
            stamp(k*.91,.62,2.3,.35,-k*.57)
            stamp(k*.94,-.41,2.44,.15,k*.59,ivory)
        end
        stamp(0,0,.32,3.65)
        stamp(0,1.63,.68,.68,pi/4,ivory)
    else -- masonry
        for j=-1,1 do
            for i=-1,1 do
                if j~=0 or i~=1 then stamp((i+(j==0 and .5 or 0))*1.28,j*.96,1.14,.8) end
            end
        end
    end
end

local function counterman(p,f,color,role)
    p(f*F(0,1.53,0),1.62,1.46,.82,color)
    p(f*F(0,2.81,0),1.2,1.18,1.13,gold,nil,"c")
    Decor.uniform(p,f,color,role)
    p(f*F(0,1.17,0),1.7,.24,.9,brass)
    for _,k in {-1,1} do
        p(f*F(k*.43,.47,0),.76,.94,.83,ink)
        p(f*F(k*1.06,1.57,.14)*R(-.26,0,k*.08),.54,1.43,.7,color)
        p(f*F(k*1.06,.96,.33),.55,.47,.7,gold)
        p(f*F(k*.26,2.88,.52),.12,.19,.08,ink)
    end
end

local function bay(p,m,u,col)
    local xs=hallRows[u.t] or {u.x}
    local index=table.find(xs,u.x) or 1
    -- A single sign straddles the centre pier, without merging purchase ranges.
    if index==math.ceil(#xs/2) then
        plaque(m,u,((xs[1]+xs[#xs])/2-u.x)/16,11,-2.3,col)
    end
    p(F(0,.43,0),16,.78,11.8,stone,M.Slate)
    p(F(0,.83,3),16,.18,5.83,sill)
    p(F(0,3.64,-1.04),16,5.98,4.86,umber,M.Wood)
    p(F(0,3.49,1.49),14,5,.19,timber,M.Wood)
    p(F(0,6.02,.1),16,.45,5.36,ink)
    for _,k in {-1,1} do
        local x=k*5.54
        p(F(x,3.42,1.87),.47,5.15,1,oak,M.Wood)
        p(F(x,5.06,2.71)*R(0,0,k*.68),.8,3.93,1.78,stone)
        p(F(x,5.03,3.73)*R(0,0,k*.68),.42,3.9,.37,gold)
    end
    p(F(0,6.04,3.68),8.8,.36,.44,gold)
    local function pier(x,banner)
        p(F(x,3.62,2),1.88,5.6,5,stone,M.Slate)
        p(F(x,1.22,2.19),2.44,1.16,5.03,sill)
        p(F(x,5.64,2.19),2.26,.88,5.03,sill)
        if banner then pennant(p,F(x,4.13,4.85),col) end
    end
    pier(-8,index==1 or index==math.floor(#xs/2)+1)
    if index==#xs then pier(8,true) end
    local f=roof(p,16,7.83,col)
    insignia(p,f,index,col)
    Decor.hall(p,index,#xs,col)
    -- Leave the hall's six query volumes intact. Light the central portal and outer ends.
    lamp(p,F(0,5.11,3.72),index==1 or index==#xs or index==math.ceil(#xs/2) or index==math.floor(#xs/2)+1)
    counterman(p,F(-1.62,.93,4.36),col,index)
    local gear=F(2.25,.95,4.36)
    if index==3 then
        local barrel=gear*F(.25,1.56,0)*R(0,.78,0)*R(-.32,0,0)
        p(barrel*R(pi/2,0,0),1.35,3.9,1.35,ink,M.Metal,"c")
        disc(p,barrel*F(0,0,1.93),1.61,gold)
        disc(p,barrel*F(0,0,2.07),1.21,ink)
        for _,k in {-1,1} do
            disc(p,gear*F(k*.74,.76,.9),1.53,oak)
            disc(p,gear*F(k*.74,.76,1.05),.58,gold)
        end
    elseif index==2 then
        p(gear*F(-.94,1.37,.31),1.76,2.56,.43,gold)
        p(gear*F(-.94,1.37,.45),1.39,2.13,.4,col)
        p(gear*F(-.94,1.37,.71)*R(0,0,.785),.6,.6,.2,gold)
    elseif index==4 then
        Decor.armory(p,gear,col)
    elseif index==6 then
        for j=0,2 do
            for i=0,2-j do p(gear*F((i-1+j*.5)*1.2,.39+j*.81,0),1.14,.73,1.34,sill) end
        end
    else
        p(gear*F(.46,.84,0),2.4,1.68,1.78,oak,M.Wood)
        for _,k in {-1,1} do
            p(gear*F(.46+k*.79,.88,0),.18,1.79,1.89,brass)
        end
        if index==1 then
            p(gear*F(0,2.26,0)*R(0,0,-.49),.23,1.8,.26,timber)
            p(gear*F(.36,2.98,0)*R(0,0,-.49),1.52,.8,.73,sill)
        elseif index==5 then
            for _,k in {-1,1} do p(gear*F(-1.04,1.94+k*.93,0)*R(0,0,k*.49),.25,2.3,.35,gold) end
        end
    end
end

local function gable(p,col,h,sign)
    local apex=F(0,h,4.15)
    for _,k in {-1,1} do
        p(apex*F(k*3,-1,-1.11)*R(0,-k*pi/2,0),3.27,4.26,6,col,nil,"w")
        p(apex*F(k*3,-.88,.62)*R(0,0,-k*.61),7.74,.47,1.17,gold)
        p(apex*F(k*2.93,-.51,.55)*R(0,0,-k*.61),7.55,.38,1.28,snow)
    end
    insignia(p,apex*F(0,1.64,1.42)*R(-.67,0,0),sign,col)
end

local function tower(p,x,col,accent)
    local base=F(x,0,.11)
    p(base*F(0,4.8,0),5.32,9.2,7.6,stone,M.Slate)
    p(base*F(0,1.16,0),5.99,1.63,8.19,sill)
    p(base*F(0,1.98,0),5.73,.29,8.01,ink)
    for _,k in {-1,1} do p(base*F(2.18*k,5.33,3.89),.86,7.41,.42,sill) end
    p(base*F(0,8.98,0),6.12,.69,8.38,gold)
    p(base*F(0,9.46,0),6.53,.71,8.83,col)
    -- Overlapping tapered stages keep the spires legible from above.
    for i=1,3 do
        p(base*F(0,9.39+i*.91,0),6.3-i*1.37,1.28,8.2-i*1.79,col:Lerp(ink,.07*i))
    end
    p(base*F(0,12.68,0),2.95,.92,3.62,snow,nil,"s")
    p(base*F(0,13.66,0),.28,3.4,.28,gold)
    p(base*F(0,15.23,0)*R(0,0,.785),.64,.64,.64,accent,M.Neon)
    Decor.flag(p,base*F(0,14.16,0),col,accent)
    pennant(p,base*F(0,6.46,4.29),col)
    lamp(p,base*F(0,3.13,4.41),false)
end

local function citadel(p,m,u,col,sign)
    local accent=sign=="sun" and ivory or C(169,240,255)
    local window=sign=="sun" and flame or C(110,169,255)
    plaque(m,u,0,13.4,-1.95,col)
    p(F(0,4.28,-.33),24.12,8.44,8.91,stone,M.Slate)
    p(F(0,.83,.31),26,1.55,9.78,sill)
    p(F(0,6.03,3.9),21,.63,.9,ink)
    roof(p,24.27,9.06,col)
    for _,k in {-1,1} do
        tower(p,k*11.74,col,accent)
        local w=F(7.01*k,4.36,4.22)
        p(w,2.63,4.63,.39,ink)
        p(w*F(0,.1,.18),2.12,3.82,.36,window,M.Neon)
        for _,j in {-1,1} do
            p(w*F(0,j*.87,.41)*R(0,0,pi/4),1.59,1.59,.25,brass)
            p(w*F(0,j*.87,.46)*R(0,0,pi/4),1.12,1.12,.24,accent,M.Neon)
        end
        p(F(4.26*k,4.44,4.59),1.49,6.53,1.47,sill)
        p(F(4.26*k,2.01,4.66),1.76,1.36,1.73,ink)
        lamp(p,F(4.26*k,4.62,5.58),true,if sign=="moon" then C(164,195,255) else C(255,197,111))
        p(F(k*8.6,1.57,5.09),4.59,1.14,1.91,snow,nil,"s")
    end
    p(F(0,4.13,4.39),6.98,5.15,.63,timber,M.Wood)
    for i=-3,3 do p(F(i*.89,4.13,4.78),.81,4.87,.27,oak,M.Wood) end
    for _,k in {-1,1} do
        p(F(0,4.15+k*1.36,4.99),6.23,.32,.23,brass)
        p(F(k*3.31,4.16,4.99),.29,5.04,.23,window,M.Neon)
        p(F(k*.51,4.11,5.05),.43,.43,.38,gold,nil,"s")
    end
    for i=1,3 do
        local step=F(0,.01+i*.49,7.78-i*.85)
        p(step,9.9-i*.68,.5,1.24,sill)
        p(step*F(0,.26,0),3.78,.08,1.25,col)
        for _,k in {-1,1} do p(step*F(k*1.84,.32,0),.14,.06,1.24,gold) end
    end
    gable(p,col,9.44,sign)
    Decor.citadel(p,col,sign,accent)
end

local function market(p,m,u,col,sign,width)
    local half=width*.5
    local side=half-1.77
    plaque(m,u,0,12.37,-2.32,col)
    p(F(0,.6,0),width-.63,1.03,10.7,stone,M.Slate)
    p(F(0,4.13,-2.6),width-1.78,6.51,3.61,umber,M.Wood)
    p(F(0,6.54,1.18),width-1.39,.78,5.4,timber,M.Wood)
    p(F(0,3.63,-.38),width-2.8,.42,1.72,oak,M.Wood)
    p(F(0,3.86,.37),width-2.79,.13,.22,gold)
    p(F(0,1.83,4.23),width-6.9,1.79,1.81,oak,M.Wood)
    p(F(0,2.77,4.23),width-6.5,.32,2.3,timber,M.Wood)
    p(F(0,2.75,5.39),width-6.5,.17,.1,gold)
    for _,k in {-1,1} do
        p(F(side*k,3.91,.19),1.83,6.84,8.27,timber,M.Wood)
        p(F(side*k,1.49,.29),2.54,1.73,8.71,sill)
        p(F(side*k,6.08,.29),2.74,.6,8.71,brass)
        p(F(side*k,2.41,3.46),2.56,.83,2.84,snow,nil,"s")
        local cool=if sign=="potion" then C(106,230,225) elseif sign=="eye" then C(158,211,247) elseif sign=="anvil" then C(205,162,245) else nil
        lamp(p,F(side*k,4.91,4.95),true,if k==1 then cool else nil)
        p(F((side-2.24)*k,4.3,3.51),.66,6.61,.73,oak,M.Wood)
        Decor.stock(p,F((side-.4)*k,0,5.18),sign,k)
    end
    counterman(p,F(0,1.09,3.05),col,sign)
    if sign=="potion" then
        local colors={C(251,61,105),C(129,95,255),mint,C(58,169,255),ivory}
        for i=-2,2 do
            flask(p,F(i*2.74,4.54,.18),.72,colors[i+3])
            if i~=0 then flask(p,F(i*2.83,3.66,4.22),.86,colors[3-i]) end
        end
    elseif sign=="shirt" then
        for _,k in {-1,1} do
            p(F(k*4.1,4.1,2.94),2.26,2.52,1.58,sill)
            p(F(k*4.1,4.75,2.94),3.04,1.09,1.66,col)
            p(F(k*4.1,3.61,2.94),2.38,.24,1.61,gold)
        end
    elseif sign=="anvil" then
        for _,k in {-1,1} do
            p(F(k*4.23,3.81,4.15),1.42,1.72,1.39,ink)
            p(F(k*4.23,4.51,4.15),3.41,.72,1.52,stone)
            p(F(k*4.23,4.92,4.15),1.53,.19,.88,flame,M.Neon)
        end
    else
        for i=-2,2 do
            if i~=0 then
                p(F(2.46*i,3.22,4.18),1.39,.58,1.39,brass,nil,"c")
                p(F(2.46*i,4.24,4.18)*R(.3,0,.72),1.18,1.46,1.18,sign=="eye" and mint or flame,M.Neon)
            end
        end
    end
    roof(p,width,8.32,col)
    gable(p,col,8.72,sign)
    Decor.market(p,col,sign,side)
end

function Shops.build(m,u,part)
    local style=shopStyles[u.code]
    if not style then return end
    local function p(frame,x,y,z,color,material,shape)
        return part(m,V(x,y,z),frame,color,material,shape)
    end
    local col,sign=style[2],style[3]
    if sign=="hall" then
        bay(p,m,u,u.t==2 and purple or blue)
    elseif sign=="sun" or sign=="moon" then
        citadel(p,m,u,col,sign)
    else
        market(p,m,u,col,sign,style[1].X)
    end
end
return Shops
