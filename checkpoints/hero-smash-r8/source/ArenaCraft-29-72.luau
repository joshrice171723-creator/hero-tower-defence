-- Court dressing stays inside each breakable model. Only the original slab is queryable.
local F,R,V = CFrame.new,CFrame.Angles,Vector3.new
local M,C,pi = Enum.Material,Color3.fromRGB,math.pi
local Craft = {}
local ink,ivory = C(35,40,67), C(224,220,204)
local gold,copper = C(221,164,76), C(155,88,53)
local jade,red = C(42,97,104), C(161,49,43)
local lapis,opal = C(53,56,105), C(137,210,221)
local tiles={C(151,166,187),C(170,191,180),C(141,150,181)}
function Craft.tile(id)
    return tiles[id]
end

-- Relief is compressed to the collision skin and ends below the walkable top.
function Craft.carve(part,c,id,small,neighbors)
    local w,h,d=c.w,c.h,c.d
    local origin=F(c.x,0,c.z)
    local sun=id==1
    local shrine=id==2
    local trim=if sun and c.x>0 then C(168,193,228) else gold
    local base=if sun then C(95,108,143) elseif shrine then jade else lapis
    local cap=if sun then ivory elseif shrine then C(201,214,186) else C(172,179,213)
    local accent=if shrine then red elseif sun then C(65,71,110) else opal
    local body=part("Cover",origin*F(0,h/2,0),w,h,d,base,if shrine then M.Rock else M.Slate,nil,true)
    body.CanCollide,body.CanQuery=true,true
    part("Footing",origin*F(0,.47,0),w+.36,.86,d+.36,base,M.Rock)
    part("Freeze line",origin*F(0,h-.87,0),w+.24,.52,d+.24,ink,M.Slate)
    part("Gold ribbon",origin*F(0,h-.66,0),w+.31,.13,d+.31,trim,M.Metal)
    if not small or h>=7 then part("Chamfer",origin*F(0,h-.30,0),w+.48,.44,d+.48,cap,M.Limestone) end
    part("Coping",origin*F(0,h-.047,0),w+.16,.17,d+.16,cap,M.Marble)
    local skirt=part("Contact shade",origin*F(0,.126,0),w+.96,.03,d+.96,ink)
    skirt.Transparency=.64
    local tall=h>=7
    if small and not tall then return end
    for side=0,3 do
        local span,depth=if side%2==0 then w else d,if side%2==0 then d else w
        local face=origin*R(0,side*pi/2,0)*F(0,0,depth/2)
        local function tile(name,x,y,z,sx,sy,sz,color,mat,a,shape)
            return part(name,face*F(x,y,z)*R(0,0,a or 0),sx,sy,sz,color,mat,shape)
        end
        -- A chamfered corner shared by adjacent faces.
        local post=face*F(span/2-.63,h/2,-.63)*R(0,pi/4,0)
        part("Spine",post,1.39,h-.2,1.39,base,M.Slate)
        if tall then
            -- Flared feet and inverted capitals break the ruler-straight vertical edge.
            -- The long diagonal sits inside the post. Only its nose projects past the slab.
            local axis=post
            local depth=math.min(2.4,span*.23)
            local function flare(y,height,up,col)
                local f=axis*F(0,y,(1.62-depth)/2)*R(0,pi,up and pi or 0)
                part("Cut stone",f,1.72,height,depth,col,M.Limestone,"WedgePart")
            end
            flare(-h*.29,h*.39,false,shrine and jade or cap)
            flare(h*.32,h*.22,true,trim)
        end
        if not small then
            part("Pier band",post*F(0,h/2-1.28,0),1.52,.34,1.52,trim,M.Metal)
        end
        local wide=span>9
        if not tall then
            tile("Lintel",0,1.94,.04,span-1.1,1.55,.12,base,M.Limestone)
            if wide or not small then
                for _,s in {-1,1} do
                    tile("Scarf",s*(span/2-1.52),1.91,.13,.47,1.63,.11,trim,M.Metal,s*.38)
                end
            end
            continue
        end
        -- A terrace may eventually break. Keep its concealed backdrop finished,
        -- but don't spend a full carved window on a half-buried wall.
        local buried=false
        for _,other in neighbors do
            if other==c or other.h<h*.44 then continue end
            local dx,dz=other.x-c.x,other.z-c.z
            local across=if side%2==0 then dz else dx
            local along=if side%2==0 then dx else dz
            local width=if side%2==0 then other.w else other.d
            local distance=if side%2==0 then other.d else other.w
            if across*(side<2 and 1 or -1)==(depth+distance)/2 and math.abs(along)<width/2 then
                buried=true
                break
            end
        end
        if buried then
            tile("Relieving course",0,h-.98,.08,span-1,.42,.2,cap,M.Marble)
            continue
        end
        local r=math.min(span*.225,h*.235,3)
        if small and span<depth then
            tile("Rib",0,h*.5,.07,span*.45,h-2.42,.17,base,M.Slate)
            tile("Seam",0,h*.5,.19,.27,h-2.42,.12,trim,M.Metal)
            continue
        end
        tile("Shadow niche",0,h*.5,.021,span-1.35,h-2.55,.085,ink,M.Slate)
        local dress=not small and (span>=11 or h>=13)
        local variant=(math.floor(math.abs(c.x)/17)+math.floor(math.abs(c.z)/16)+side%2)%3
        if dress then
            -- Split the long flat fascia into setback bays. Flared brackets carry
            -- a stone drip edge, a swept tile hood or a beveled brass brow.
            for _,s in {-1,1} do
                local at=s*(span*.5-1.17)
                local rib=face*F(at,h*.49,.16)
                part("Buttress",rib,.79,h-1.96,.48,base,M.Slate)
                part("Shoe",face*F(at,h*.19,.37)*R(0,pi,0),1.09,h*.36,.59,cap,M.Limestone,"WedgePart")
                part("Bracket",face*F(at,h-1.39,.32)*R(0,pi,pi),1.13,1.43,.56,trim,M.Metal,"WedgePart")
            end
            part("Hood",face*F(0,h-.41,.25)*R(shrine and .42 or .24,0,0),span-.24,.36,.8,
                shrine and jade or cap,M.Slate)
        end
        if sun then
            -- Lance windows with fan-cut voussoirs and a deep blue glazed interior.
            tile("Glaze",0,h*.45,.086,2*r,h*.48,.07,accent,M.Marble)
            tile("Keystone",0,h*.74,.15,r*.55,r*.88,.13,trim,M.Metal)
            for _,s in {-1,1} do
                tile("Flute",s*r,h*.43,.12,.46,h*.56,.19,cap,M.Limestone)
                tile("Arch",s*r*.55,h*.71,.14,r*1.34,.44,.21,cap,M.Limestone,-s*.56)
                if not small then
                    tile("Wing",s*r*.58,h*.47,.153,.29,r*1.5,.09,trim,M.Metal,-s*.48)
                end
            end
            if variant==0 or not dress then
                tile("Dawn spear",0,h*.46,.18,.32,r*1.81,.12,trim,M.Metal)
            else
                local jewel=face*F(0,h*.51,.24)*R(0,pi/2,0)
                part("Oculus",jewel,.14,r*1.24,r*1.24,trim,M.Metal).Shape=Enum.PartType.Cylinder
                part("Enamel",jewel*F(-.085,0,0),.14,r,r,accent,M.Marble).Shape=Enum.PartType.Cylinder
                for k=0,2 do
                    local a=k*pi/3
                    tile("Tracery",0,h*.51,.34,r*1.07,.11,.1,cap,M.Marble,a)
                end
            end
            if wide and not small and not dress then
                for _,s in {-1,1} do
                    tile("Reed",s*(span*.5-1.28),h*.48,.139,.38,h-2.42,.18,trim,M.Metal)
                    tile("Cusp",s*(span*.5-1.75),h*.31,.155,.45,h*.34,.17,cap,M.Limestone,-s*.29)
                end
            end
        elseif shrine then
            tile("Lacquer",0,h*.49,.079,span-1.8,h-3,.081,red,M.Wood)
            for _,s in {-1,1} do
                tile("Cedar",s*(span*.5-1.4),h*.48,.13,.48,h-2,.2,jade,M.Wood)
                tile("Eave",s*(span*.5-1.3),h-1.41,.15,2,.35,.26,base,M.Slate,s*.32)
            end
            tile("Beam",0,h-1.78,.167,span-3,.27,.16,trim,M.Metal)
            if dress then
                for _,s in {-1,1} do
                    tile("Muntin",s*span*.29,h*.45,.17,.26,h-3.38,.14,jade,M.Wood)
                end
                for j=0,2 do
                    tile("Sill",0,1.24+j*.24,.18,span-2,.14,.2,jade,M.Wood)
                end
            end
            if variant==1 and dress then
                -- Crossed shoji slats behind a broad, suspended paper lamp.
                for _,s in {-1,1} do
                    tile("Shoji",0,h*.48,.22,.34,h*.62,.18,jade,M.Wood,s*.46)
                    tile("Lamp collar",0,h*.48+s*r*.77,.37,r*.88,.26,.24,ink,M.Metal)
                end
                local lantern=tile("Paper lamp",0,h*.48,.35,r*1.16,r*1.56,.33,C(251,187,105),M.Fabric)
                Instance.new("SpecialMesh",lantern).MeshType=Enum.MeshType.Sphere
                continue
            end
            local petal=face*F(0,h*.45,.19)
            for i=0,4 do
                local f=petal*R(0,0,2*pi*i/5)*F(0,r*.5,0)
                local flower=part("Plum petal",f,r*.58,r*.89,.13,cap)
                Instance.new("SpecialMesh",flower).MeshType=Enum.MeshType.Sphere
            end
            tile("Pollen",0,h*.45,.236,r*.38,r*.38,.13,trim,M.Metal,pi/4)
        else
            if dress then
                local tilt=variant==0 and -.32 or .32
                for _,s in {-1,1} do
                    local strut=face*F(s*span*.29,h*.43,.14)*R(0,0,tilt*s)
                    part("Astrolabe fork",strut,.46,h*.64,.25,trim,M.Metal)
                end
                if variant==2 then
                    for j=-1,1 do
                        local height=(j==0 and .51 or .35)*h
                        tile("Organ pipe",j*r*.63,h*.5,.14,r*.41,height,.25,opal,M.Marble)
                        tile("Tip",j*r*.63,h*.5+height/2,.16,r*.34,r*.34,.26,trim,M.Metal,pi/4)
                    end
                    continue
                end
            end
            local disc=face*F(0,h*.49,.106)*R(0,pi/2,0)
            part("Sextant",disc,.11,r*2.1,r*2.1,trim,M.Metal).Shape=Enum.PartType.Cylinder
            part("Eclipse",disc*F(-.07,0,0),.11,r*1.85,r*1.85,lapis,M.Marble).Shape=Enum.PartType.Cylinder
            tile("Axis",0,h*.49,.24,.23,h-2.3,.115,trim,M.Metal)
            tile("Prism",0,h*.49,.29,r*.87,r*.87,.11,opal,M.Marble,.785)
            for _,s in {-1,1} do
                tile("Fin",s*(span/2-1.27),h*.5,.09,.52,h-2.42,.23,base,M.DiamondPlate)
            end
        end
    end
end
return Craft

