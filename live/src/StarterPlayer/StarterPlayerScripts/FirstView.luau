-- A texture-free enamel miniature for the interval before the authored mesh
-- is admitted. No atlas, screen-facing sprites, camera tests or editable assets.
local Cast=require(script.Parent:WaitForChild("Cast"))
local First={}
local F,R,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local metal,glow,stone=Enum.Material.Metal,Enum.Material.Neon,Enum.Material.Slate
local ivory=C(225,242,255)
local night=C(25,33,60)
local function palette(t)
    if t==2 then return C(79,50,134),C(198,187,250),C(202,161,255) end
    if t==1 then return C(32,83,142),C(255,196,85),C(125,235,255) end
    return C(39,101,100),C(213,173,107),C(128,255,205)
end

local function marker(m,id)
    local folder=Instance.new("Folder")
    folder.Name="Awaiting mesh"
    folder:SetAttribute("Design",id)
    folder.Parent=m
    return folder
end
local function shape(parent,f,size,color,material,kind)
    local p=Instance.new(if kind=="facet" then "WedgePart" else "Part")
    p.Name="Enamel"
    p.Anchored=true
    p.CanTouch,p.CanCollide,p.CanQuery=false,false,false
    p.CastShadow=material==stone
    if kind=="oval" then p.Shape=Enum.PartType.Ball
    elseif kind=="ring" then
        p.Shape=Enum.PartType.Cylinder
        f*=R(0,0,math.pi/2)
        size=V(size.Y,size.X,size.Z)
    end
    p.Size,p.CFrame,p.Color,p.Material=size,f,color,material or Enum.Material.SmoothPlastic
    p.Parent=parent
    return p
end
function First.actor(m,id,t,scale,outfit)
    local parent=marker(m,id)
    local cloth,edge,light=palette(t)
    local kind,badge=Cast.profile(id)
    if outfit then
        kind=kind or outfit[2]
        cloth=outfit[3]:Lerp(cloth,.38)
        edge=outfit[4]:Lerp(edge,.62)
        light=outfit[5]:Lerp(ivory,.26)
    end
    local h=(badge or (if id=="n007" then 6.68 else 6))*scale
    local function piece(x,y,z,w,d,l,c,mat,form,tilt)
        local f=F(x*h,y*h,z*h)
        if tilt then f*=R(0,0,tilt) end
        return shape(parent,f,V(w,d,l)*h,c,mat,form)
    end
    if kind=="beast" or kind=="spider" or kind=="cart" then
        local cart=kind=="cart"
        piece(0,.36,0,.61,.48,1.05,cloth,stone,"oval")
        piece(0,.54,-.4,.52,.42,.49,edge,metal,"oval")
        piece(0,.55,-.62,.35,.07,.074,light,glow,"oval")
        for _,side in {-1,1} do
            for _,endZ in {-.29,.29} do
                piece(side*.26,.2,endZ,.18,.4,.23,night,metal,"oval",side*.34)
            end
            piece(side*.21,.69,-.37,.12,.27,.22,edge,metal,"facet",-side*.38)
        end
        if cart then piece(0,.63,-.44,.22,.22,.98,night,metal,"oval") end
        return h
    end
    -- A scalloped mantle, dark visor, paired pauldrons and a class crest.
    piece(0,.38,.06,.49,.71,.39,cloth,if outfit then stone else metal,"oval")
    piece(0,.68,-.025,.39,.405,.365,edge,metal,"oval")
    piece(0,.68,-.135,.33,.265,.22,night,nil,"oval")
    piece(0,.69,-.237,.235,.037,.032,light,glow,"oval")
    if outfit then
        piece(0,.478,-.15,.11,.11,.048,light,glow,nil,.785)
        for _,side in {-1,1} do
            piece(.197*side,.53,0,.235,.215,.33,edge,metal,"oval",-.34*side)
            piece(.137*side,.2,.077,.19,.372,.264,cloth,metal,"facet",.24*side)
        end
    else
        piece(0,.50,.04,.61,.194,.294,edge,metal,"oval")
    end
    if kind=="bow" or kind=="crossbow" then
        for _,side in {-1,1} do
            piece(.34,.46+.124*side,-.14,.056,.298,.058,edge,metal,"oval",.63*side)
        end
        piece(.425,.46,-.14,.016,.50,.016,light,glow)
    elseif kind=="staff" or kind=="tide" or kind=="fixed" then
        piece(.329,.432,-.112,.042,.782,.042,edge,metal,"ring")
        piece(.329,.849,-.112,.137,.137,.119,light,glow,nil,.785)
    elseif kind=="fists" then
        for _,side in {-1,1} do
            piece(.27*side,.365,-.099,.209,.248,.248,edge,metal,"oval")
        end
    elseif kind=="gun" then
        piece(.24,.41,-.222,.148,.16,.625,edge,metal,"oval")
        piece(.24,.416,-.527,.088,.089,.036,light,glow,"oval")
    else
        local broad=kind=="hammer" or kind=="axe" or kind=="wrench"
        piece(.34,.484,-.117,.082,.54,.092,if broad then edge else ivory,metal,"facet",-.29)
        piece(if broad then .414 else .308,if broad then .707 else .367,-.117,
            .23,if broad then .16 else .056,.106,edge,metal,"oval",-.29)
    end
    return h
end

function First.structure(m,u,height,width,energy)
    local folder=marker(m,u.code)
    local enamel,edge,light=palette(u.t)
    light=energy or light
    local function tier(y,h,w,c,mat)
        return shape(folder,F(0,height*y,0),V(width*w,height*h,width*w),c,mat,"ring")
    end
    tier(.049,.098,1,night,stone)
    tier(.11,.043,.92,edge,metal)
    shape(folder,F(0,height*.399,0)*R(0,.785,0),V(width*.505,height*.57,width*.505),enamel,stone)
    tier(.666,.068,.805,edge,metal)
    tier(.709,.051,.748,night,stone)
    for i=0,3 do
        local f=R(0,math.pi*.5*i,0)
        shape(folder,f*F(0,.38*height,-.354*width),V(width*.139,height*.535,width*.19),edge,metal,"facet")
        shape(folder,f*F(0,.747*height,-.316*width),V(width*.205,height*.19,width*.139),enamel,metal,"facet")
    end
    shape(folder,F(0,height*.83,0),V(.39*width,.237*height,.39*width),light,glow,"oval")
    return height
end

-- Keep separate vendor plaques and query parts even when all six bays share
-- an opaque facade. These small kiosks never participate in raycasts.
function First.shop(m,u,bounds,accent)
    local folder=marker(m,u.code)
    local cloth,edge,light=palette(u.t)
    if u.t==0 and accent then cloth=accent end
    local w,h,d=bounds.X,bounds.Y,bounds.Z
    local function piece(f,x,y,z,c,material,kind)
        return shape(folder,f,V(x*w,y*h,z*d),c,material,kind)
    end
    piece(F(0,h*.083,0),.94,.166,.83,night,stone,"ring")
    piece(F(0,h*.329,0),.85,.354,.72,cloth,stone,"ring")
    piece(F(0,h*.504,0),.89,.04,.76,edge,metal,"ring")
    for _,s in {-1,1} do
        piece(F(s*.344*w,.43*h,0),.069,.713,.085,edge,metal,"ring")
        piece(F(0,h*.826,s*d*.185)*R(0,if s==1 then math.pi else 0,0),
            .953,.24,.37,cloth,stone,"facet")
        piece(F(0,h*.716,s*d*.363),.965,.046,.054,edge,metal,"oval")
        piece(F(0,h*.607,s*d*.379)*R(0,0,.785),.088,.117,.053,light,glow)
    end
    piece(F(0,h*.953,0),.96,.054,.069,ivory,metal,"oval")
end

function First.sigil(m,f,r,edge)
    shape(m,f,V(r*2,.21,r*2),night,stone,"ring")
    shape(m,f*F(0,.13,0),V(r*1.897,.087,r*1.897),edge,metal,"ring")
    shape(m,f*F(0,.18,0),V(r*1.77,.069,r*1.77),night,metal,"ring")
    local lights={}
    for i=1,8 do
        local frame=f*R(0,i*math.pi*.25,0)*F(0,.23,r*.698)*R(0,.785,0)
        table.insert(lights,shape(m,frame,V(.224*r,.05,.224*r),edge,glow))
    end
    return lights
end
function First.pylon(m,f,edge)
    shape(m,f*F(0,.472,0),V(1.23,.95,1.23),night,stone,"ring")
    shape(m,f*F(0,.956,0),V(1.268,.11,1.268),edge,metal,"ring")
    shape(m,f*F(0,1.214,0)*R(.52,.785,.52),V(.576,.576,.576),ivory,metal)
end
return First
