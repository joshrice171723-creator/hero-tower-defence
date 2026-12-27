-- Match selection only. Nothing here belongs to the avatar plaza or the combat rigs.
local Court={}
local F,R,V=CFrame.new,CFrame.Angles,Vector3.new
local M,rgb,pi=Enum.Material,Color3.fromRGB,math.pi
local obsidian,slate,pearl=rgb(21,30,50),rgb(61,80,107),rgb(219,231,237)
local bronze,gold,honey=rgb(145,85,43),rgb(234,176,75),rgb(255,224,127)
local houses={
    {stone=rgb(93,49,43),enamel=rgb(145,46,28),light=rgb(255,133,53),trim=rgb(227,154,80)},
    {stone=rgb(45,43,96),enamel=rgb(58,61,148),light=rgb(117,174,255),trim=rgb(162,150,248)},
}

local function block(root,name,frame,x,y,z,color,material)
    local b=Instance.new("Part")
    b.Anchored,b.CanCollide,b.CanTouch,b.CanQuery=true,false,false,false
    b.Name,b.Size,b.CFrame=name,V(x,y,z),frame
    b.Color,b.Material=color,material
    b.CastShadow=y>1 and material~=M.Neon
    b.Parent=root
    return b
end
local function disk(root,name,frame,diameter,thickness,color,material)
    local b=block(root,name,frame*R(0,0,pi/2),thickness,diameter,diameter,color,material)
    b.Shape=Enum.PartType.Cylinder
    b.CastShadow=thickness>1
    return b
end

-- Compute the center from the actual five pads, including rounding of map units.
function Court.center(pads)
    local x,z,n=0,0,0
    for _,pad in pads do
        if pad.legendary then
            x+=pad.x
            z-=pad.y
            n+=1
        end
    end
    return x/(16*n),z/(16*n)
end

local function lantern(root,at,c)
    block(root,"Pier",at*F(0,1,0),4.8,2,4.8,slate,M.Slate)
    block(root,"Collar",at*F(0,2,0),4.4,.36,4.4,c.trim,M.Metal)
    block(root,"Bastion",at*F(0,3.6,0),3.8,3.2,3.8,obsidian,M.Marble)
    block(root,"Cornice",at*F(0,5.3,0),4.4,.46,4.4,c.trim,M.Metal)
    local beacon=block(root,"Beacon",at*F(0,7.1,0)*R(0,pi/4,pi/4),2.2,2.2,1.8,c.light,M.Neon)
    local lamp=Instance.new("PointLight")
    lamp.Color,lamp.Brightness,lamp.Range,lamp.Shadows=c.light,1.6,15,false
    lamp.Parent=beacon
    for _,d in {-1,1} do
        block(root,"Spire",at*F(d*1.82,6.6,0)*R(0,0,-d*.26),.5,3,.55,gold,M.Metal)
    end
end

local function border(root,court,c)
    -- 112 x 112 square with a 16 stud arcade for each side bank of pads.
    for _,sign in {-1,1} do
        local edge=court*F(sign*56,0,0)
        block(root,"Arcade",edge*F(sign*8,.121,0),16,.082,110,c.stone,M.Slate)
        block(root,"Enamel course",edge*F(0,.192,0),2.5,.109,110,obsidian,M.Marble)
        for _,d in {-1,1} do
            block(root,"Square frame",edge*F(d,.25,0),.23,.09,109,c.trim,M.Metal)
            for j=1,5 do
                local diamond=edge*F(0,.297,j*d*8)*R(0,pi/4,0)
                block(root,"Keystone",diamond,1.3,.112,1.3,c.trim,M.Metal)
            end
        end
        local crest=edge*F(-sign*6.6,0,6.75)
        for _,d in {-1,1} do
            block(root,"Filigree",crest*F(0,.142,d*14),.34,.086,13,c.trim,M.Metal)
            block(root,"Lance",crest*F(0,.19,d*21)*R(0,pi/4,0),1.76,.092,1.76,c.trim,M.Metal)
        end
        disk(root,"Seal",crest*F(0,.174,0),15.9,.101,slate,M.Slate)
        disk(root,"Seal rim",crest*F(0,.234,0),14.8,.082,c.trim,M.Metal)
        disk(root,"Seal face",crest*F(0,.288,0),13.94,.086,obsidian,M.Marble)
        for j=0,7 do
            local f=crest*R(0,pi*j/4,0)*F(0,.357,-4.55)*R(0,pi/4,0)
            block(root,"Star point",f,2.27,.083,2.27,c.trim,M.Metal)
        end
        disk(root,"Seal core",crest*F(0,.397,0),7.4,.109,c.enamel,M.Marble)
        block(root,"Heart",crest*F(0,.48,0)*R(0,pi/4,0),3,.12,3,gold,M.Metal)
    end
    for _,sign in {-1,1} do
        for axis=0,1 do
            local side=court*R(0,pi/2*axis,0)*F(0,0,sign*(axis==0 and 56 or 72))
            local length=axis==0 and 144 or 112
            block(root,"Border",side*F(0,.14,0),length,.22,2.6,obsidian,M.Slate)
            block(root,"Inlay",side*F(0,.26,0),length-5,.08,1.84,c.enamel,M.Marble)
            for _,d in {-1,1} do
                block(root,"Brass rail",side*F(0,.3,d),length-5,.1,.2,c.trim,M.Metal)
            end
            for i=-3,3 do
                local gem=side*F(i*length/8,.36,0)*R(0,pi/4,0)
                block(root,"Knot",gem,1.64,.18,1.64,gold,M.Metal)
                block(root,"Inset",gem*F(0,.08,0),1.08,.12,1.08,c.stone,M.Marble)
            end
        end
        for _,d in {-1,1} do lantern(root,court*F(sign*(d>0 and 73.8 or 72),0,d*56),c) end
    end
end

function Court.mount(root,side,pads)
    local c=houses[side]
    local x,z=Court.center(pads)
    border(root,F(x,0,-258),c)
    local origin=F(x,0,z)
    -- A thin walkable-looking mosaic clears the old relief. No raised physics floor.
    local function course(diameter,top,color,material)
        disk(root,"Rotunda",origin*F(0,top-.06,0),diameter,.12,color,material)
    end
    course(80.6,.37,slate,M.Slate)
    course(79.3,.395,c.trim,M.Metal)
    course(78.6,.42,obsidian,M.Marble)
    course(74,.442,c.trim,M.Metal)
    course(73.3,.464,c.stone,M.Marble)
    course(69,.486,slate,M.Slate)
    course(67.6,.51,obsidian,M.Marble)
    for i=0,39 do
        local radial=origin*R(0,i*pi/20,0)
        local facet=radial*F(0,.45,-38.13)*R(0,pi/4,0)
        block(root,"Frieze",facet,1.36,.09,1.36,i%8==0 and honey or c.trim,i%8==0 and M.Neon or M.Metal)
        if i%4==0 then
            local spoke=radial*F(0,.522,-26)
            block(root,"Processional",spoke,5,.055,18,c.enamel,M.Marble)
            for _,d in {-1,1} do
                block(root,"Gilding",spoke*F(d*2.5,.01,0),.24,.06,18,gold,M.Metal)
            end
        end
    end
    course(36.6,.574,bronze,M.Metal)
    course(35.6,.6,gold,M.Metal)
    course(34.8,.625,slate,M.Slate)
    course(33.2,.65,c.trim,M.Metal)
    course(32.55,.675,obsidian,M.Marble)
    -- The compass is deliberately flat at all five walker spawns.
    for i=0,15 do
        local radial=origin*R(0,i*pi/8,0)
        local ray=radial*F(0,i%2==0 and .715 or .688,-10.3)*R(0,pi/4,0)
        local span=i%2==0 and 6.6 or 3.25
        block(root,"Rose",ray,span,.065,span,i%2==0 and gold or c.trim,M.Metal)
        block(root,"Petal",ray*F(0,.047,0),span-.81,.055,span-.81,c.enamel,M.Marble)
    end
    course(15.6,.79,gold,M.Metal)
    course(14.7,.82,c.stone,M.Marble)
    course(11,.85,c.light,M.Neon)
    if side==2 then
        disk(root,"Eclipse",origin*F(1.65,.825,-.76),9.8,.11,c.stone,M.Marble)
    else
        course(8.9,.88,honey,M.Metal)
    end
end

function Court.display(source,tier)
    local p=table.clone(source)
    -- The old wall-side statues were several studs behind their walk-up pads.
    -- Center the visual, plate and hit volume on the original trigger instead.
    p.modelX,p.modelY=p.x,p.y
    local centerX=p.t==1 and -3520 or 128
    p.angle=-pi/2+math.clamp((centerX-p.x)/1700,-.39,.39)
    p.standScale=p.legendary and 1.05 or .87
    p.lift=p.legendary and 3.25 or tier=="Pass" and 1.85 or 1.32
    -- Raise the far displays just enough for the near silhouettes to clear the labels.
    if p.code and not p.legendary then
        p.lift+=math.clamp((-212+p.y/16)*.059,0,5.45)
    end
    return p
end

-- A separate floor target on the aisle side of each display. Hits still
-- resolve to the authoritative stand, including during a personal repick.
local function approach(p)
    local x=p.x/16-(p.t==1 and -220 or 8)
    local z=-p.y/16
    if p.legendary then
        if x==0 then return 0,13 end
        if z>-250 then return -math.sign(x)*9,-9 end
        return -math.sign(x)*12,4
    end
    if math.abs(x)>=64 then
        local dz=z==-292 and 7 or z>=-216 and -5 or 0
        return -math.sign(x)*11,dz
    end
    if z==-304 then return x==-56 and 6 or 0,12 end
    if x==-48 then return 8,-10 end
    return -8,-8
end

local Relief=require(script.Parent:WaitForChild("Relief"))
local First=require(script.Parent:WaitForChild("FirstView"))
local function portal(root,p,base,height)
    local shade=p.t==1 and rgb(255,201,87) or rgb(217,151,255)
    if p.legendary then shade=p.t==1 and rgb(255,153,40) or rgb(176,122,255) end
    if not p.code then shade=rgb(143,255,177) end
    local art=Instance.new("Model")
    art.Name="Selection portal"
    art.WorldPivot=F()
    local rune=Relief.pad(art,p,shade)
    if not rune then First.sigil(art,F(0,.32,0),4,shade) end
    -- The carved socket floor is .306 studs above its local origin.
    art:PivotTo(base*F(0,height+.02-.306,0))
    art.Parent=root
end

local function line(gui,top,height,value,tint,minSize,maxSize)
    local l=Instance.new("TextLabel")
    l.Position,l.Size=UDim2.new(0,1,top,0),UDim2.new(1,-2,height,0)
    l.BackgroundTransparency,l.TextColor3=1,tint
    l.Font,l.Text,l.TextSize=Enum.Font.Oswald,value,maxSize
    l.TextScaled=true
    local limits=Instance.new("UITextSizeConstraint")
    limits.MinTextSize,limits.MaxTextSize=minSize,maxSize
    limits.Parent=l
    l.Parent=gui
    return l
end

local function nameplate(plate,name,premium,accent)
    -- A pixel floor keeps both lines readable at the back of the court.
    -- Stud units expand with the physical plate when the player approaches.
    local gui=Instance.new("BillboardGui")
    gui.Name,gui.Adornee,gui.Active="Draft caption",plate,false
    gui.Size=UDim2.new(premium and 13 or 11.5,premium and 42 or 13,1.1,24)
    gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=true,0,320
    gui.Parent=plate
    local panel=Instance.new("Frame")
    panel.Size=UDim2.fromScale(1,1)
    panel.BorderSizePixel,panel.BackgroundColor3=0,rgb(8,15,32)
    panel.Parent=gui
    local outline=Instance.new("UIStroke")
    outline.Color,outline.Thickness,outline.Parent=accent,1,panel
    line(panel,0,.54,name,rgb(255,255,255),10,20)
    local status=line(panel,.52,.46,"",accent,10,16)
    -- Draw a lock instead of depending on a particular emoji font.
    local lock=Instance.new("Frame")
    lock.Name,lock.Visible,lock.BackgroundTransparency="Lock",false,1
    lock.Size,lock.Position=UDim2.fromOffset(10,10),UDim2.new(0,1,.75,-5)
    lock.Parent=panel
    local arch=Instance.new("Frame")
    arch.Size,arch.Position=UDim2.fromOffset(5,6),UDim2.fromOffset(3,1)
    arch.BackgroundTransparency,arch.Parent=1,lock
    local round=Instance.new("UICorner")
    round.CornerRadius,round.Parent=UDim.new(0,3),arch
    local stroke=Instance.new("UIStroke")
    stroke.Color,stroke.Parent=honey,arch
    local latch=Instance.new("Frame")
    latch.Size,latch.Position=UDim2.fromOffset(9,6),UDim2.fromOffset(1,4)
    latch.BackgroundColor3,latch.BorderSizePixel,latch.Parent=honey,0,lock
    return status
end

function Court.caption(label,caption)
    -- Keep the actual quoted price, tier, open and taken states from PlazaArt.
    if label:GetAttribute("Caption")==caption then return end
    label:SetAttribute("Caption",caption)
    local compact,locked=caption:gsub("%s*·%s*LOCKED$","")
    local left=locked>0 and 12 or 1
    label.Parent.Lock.Visible=locked>0
    label.Position,label.Size=UDim2.new(0,left,.52,0),UDim2.new(1,-left-1,.46,0)
    label.Text=compact:gsub(" +"," ")
end

function Court.plinth(root,p,tier,name,hits)
    local c=houses[p.t]
    local premium=tier=="Legendary"
    local accent=not p.code and rgb(117,255,208) or premium and honey or tier=="Pass" and c.light or pearl
    local f=F(p.x/16,0,-p.y/16)
    local h,w=p.lift,premium and 13.4 or 10.5
    local function pick(b)
        b.CanQuery=true
        hits[b]=p
        return b
    end
    pick(disk(root,"Step",f*F(0,.54,0),w,.9,slate,M.Slate))
    disk(root,"Band",f*F(0,1,0),w-.55,.22,premium and gold or c.trim,M.Metal)
    if h>1.4 then
        disk(root,"Drum",f*F(0,(h+1)/2,0),w-1.15,h-1,c.stone,M.Marble)
    end
    if premium then
        for i=0,9 do
            local rib=f*R(0,i*pi/5,0)*F(0,2,-w/2+.6)
            block(root,"Flute",rib,.68,2,.5,gold,M.Metal)
        end
        disk(root,"Capital",f*F(0,h-.23,0),w-.25,.46,bronze,M.Metal)
    end
    local diameter=p.code and w-.2 or 12.8
    local edge=p.t==1 and rgb(255,201,87) or rgb(217,151,255)
    if premium then edge=p.t==1 and rgb(255,153,40) or rgb(176,122,255) end
    if not p.code then edge=accent end
    disk(root,"Socket",f*F(0,h-.075,0),diameter+.45,.24,obsidian,M.Slate)
    local lip=pick(disk(root,"Lip",f*F(0,h+.174,0),diameter,.24,edge,M.Neon))
    pick(disk(root,"Crown",f*F(0,h+.245,0),w-.92,.2,obsidian,M.Slate))
    local span=premium and 15.2 or 12.5
    local tile=f*F(0,h+.56,w*.5+.16)*R(-.94,0,0)
    block(root,"Bezel",tile,span,3.78,.24,premium and gold or c.trim,M.Metal)
    local plate=pick(block(root,p.code or "Chance",tile*F(0,0,.15),span-.36,3.46,.15,obsidian,M.SmoothPlastic))
    if p.code then
        local dx,dz=approach(p)
        local floor=f*F(dx,0,dz)
        local top=premium and .99 or .70
        lip=pick(disk(root,"Approach",floor*F(0,top-.10,0),8,.2,edge,M.Neon))
        portal(root,p,floor,top)
    else
        portal(root,p,f,h+.35)
    end
    -- The original carved rim or the fallback glyphs must route like the
    -- outer neon ring, including clicks which miss the figure proxy.
    for _,piece in root["Selection portal"]:GetChildren() do
        if piece:IsA("BasePart") then pick(piece) end
    end
    local status=nameplate(plate,name,premium,accent)
    if p.code then
        -- Keep the outer proxy shallow. A full-depth box catches rays intended
        -- for the next nameplate on the side walkways.
        local height=premium and 13 or 8
        local volume=pick(block(root,"Figure",f*F(0,h+height/2,0),w-.7,height,premium and 7 or 3.5,obsidian,M.Slate))
        volume.Transparency,volume.CastShadow=1,false
    else
        local die=f*F(0,h+3.6,0)*R(-.58,.18,.42)
        pick(block(root,"Die",die,4.1,4.1,4.1,obsidian,M.Marble))
        for _,u in {-1,1} do
            for _,v in {-1,1} do
                block(root,"Pip",die*F(1.04*u,1.04*v,2.06),.68,.68,.12,accent,M.Neon)
            end
            block(root,"Pip",die*F(u,2.06,u),.68,.12,.68,accent,M.Neon)
        end
        block(root,"Pip",die*F(0,0,2.06),.68,.68,.12,accent,M.Neon)
    end
    return status,lip
end
return Court
