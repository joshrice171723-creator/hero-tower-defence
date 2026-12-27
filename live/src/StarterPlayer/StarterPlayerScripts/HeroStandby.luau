-- Fully articulated, editable-free armored miniature while the authored
-- texture/mesh is queued. Never a three-oval token; no editable assets or IDs.
local Hero={}
local F,R,V,Color=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local Metal,Cloth,Glow=Enum.Material.Metal,Enum.Material.Fabric,Enum.Material.Neon
local dark=Color(24,30,42)
local pale=Color(232,224,206)
local function group(parent,name,x,y,z,h)
    local model=Instance.new("Model")
    model.Name=name
    model.Parent=parent
    return {group=model,at=F(x*h,y*h,z*h)}
end
local function piece(parent,h,x,y,z,w,d,l,color,material,wedge,yaw,roll)
    local p=Instance.new(if wedge then "WedgePart" else "Part")
    p.Name="Armor"
    p.Anchored=true
    p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.CastShadow=false
    p.Size=V(w,d,l)*h
    p.CFrame=F(x*h,y*h,z*h)*R(0,yaw or 0,roll or 0)
    p.Color=color p.Material=material or Metal
    p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end
function Hero.build(m,id,t,scale,outfit,kind,badge,left,shield)
    local marker=Instance.new("Folder")
    marker.Name="Awaiting mesh"
    marker:SetAttribute("Design",id)
    marker:SetAttribute("ArtView","ArticulatedStandby")
    marker.Parent=m
    local h=(badge or 7.5)*scale
    local hat,weapon,main,trim,glint=table.unpack(outfit)
    local contrast=if t==2 then Color(173,158,221) else Color(249,210,135)
    main=main:Lerp(dark,.052)
    trim=trim:Lerp(contrast,.09)
    glint=glint:Lerp(pale,.15)
    kind=kind or weapon
    local hand=if left then -1 else 1
    -- Staff and bow sockets are on the left in UnitMotion.anchor.
    if kind=="staff" or kind=="bow" then hand=-1 end
    local rig={kind=kind,arms={},leftHanded=hand==-1,shield=shield}
    local function put(g,x,y,z,w,d,l,c,mat,wedge,yaw,roll)
        return piece(g.group,h,x,y,z,w,d,l,c,mat,wedge,yaw,roll)
    end
    local body=group(marker,"Body",0,0,0,h)
    rig.torso=body
    local heavy=kind=="hammer" or kind=="axe" or kind=="fists"
    local robe=kind=="staff"
    local scout=kind=="bow" or kind=="gun"
    -- Recover two shin plates for facial features without adding parts.
    local wood=Enum.Material.Wood
    local bark=id=="H00R" or id=="EC02" or id=="efon"
    local wing=id=="Udre" or id=="E00C" or id=="UC28" or id=="OC32" or id=="E00D"
    local steel=trim:Lerp(dark,.33)
    local coat=main:Lerp(dark,.36)
    local function disc(g,x,y,z,width,height,depth,c,mat)
        local p=put(g,x,y,z,depth,height,width,c,mat,false,math.pi/2,0)
        p.Shape=Enum.PartType.Cylinder
    end
    local function round(g,x,y,z,width,height,depth,c,mat)
        local p=put(g,x,y,z,height,width,depth,c,mat,false,0,math.pi/2)
        p.Shape=Enum.PartType.Cylinder
    end
    round(body,0,.467,0,heavy and .415 or .365,.38,.283,main,bark and wood or Cloth)
    if scout then
        put(body,0,.485,-.134,.057,.375,.037,trim,Metal,false,0,hand*.77)
    elseif robe then
        put(body,0,.297,-.144,.128,.427,.043,trim,Cloth,true,math.pi,0)
    else
        put(body,0,.527,-.115,heavy and .366 or .319,.164,.091,steel,Metal,true,math.pi,0)
    end
    put(body,0,.52,-.17,heavy and .104 or .079,.091,.042,glint,Glow,false,0,math.pi/4)
    round(body,0,.331,0,.358,.066,.295,trim,Metal)
    put(body,0,robe and .328 or .39,.142,wing and .565 or (scout and .327 or .413),robe and .576 or .467,.161,coat,Cloth,true,0,scout and hand*.21 or 0)
    if not (scout or robe or heavy) then
        put(body,0,.256,-.133,.165,.175,.042,main,Cloth,true,math.pi,0)
    end
    local head=group(marker,"Head",0,.67,0,h)
    rig.head=head
    local masked=hat=="hood" or hat=="ice" or id=="EC29" or id=="Udre" or id=="UC13" or id=="UC31" or id=="UC09" or id=="OC03" or id=="OC25" or id=="Ulic" or bark
    local face=if bark then Color(121,67,35) elseif masked then dark elseif id=="HC22" then pale else Color(255,197,66)
    local shell=if bark then Color(85,46,31) elseif hat=="hood" or hat=="hat" or hat=="pilot" then main else trim
    local eye=if bark then Color(207,255,53) elseif masked then glint else dark
    round(head,0,.741,0,.303,.219,.272,shell,if bark then wood elseif hat=="hood" then Cloth else Metal)
    put(head,0,.715,-.106,.214,.155,.105,face,bark and wood or Enum.Material.SmoothPlastic)
    for _,s in {-1,1} do
        if hat=="pilot" then
            disc(head,s*.056,.733,-.17,.091,.091,.04,glint,Glow)
        elseif masked then
            put(head,s*.053,.734,-.163,.065,.023,.017,eye,Glow,false,0,s*.35)
        else
            disc(head,s*.043,.725,-.163,.023,.045,.016,eye,Enum.Material.SmoothPlastic)
        end
    end
    if hat=="horn" or hat=="antler" or hat=="tree" or hat=="ice" then
        local tall=hat=="antler" or hat=="tree"
        for _,s in {-1,1} do
            local tint=hat=="tree" and main or (hat=="ice" and glint or pale)
            put(head,s*.166,tall and .865 or .844,0,tall and .065 or .089,tall and .253 or .192,.113,tint,bark and wood or Metal,true,s*math.pi/2,-s*(tall and .53 or .69))
        end
        put(head,0,.82,-.136,.089,.08,.054,main,bark and wood or Metal,false,0,math.pi/4)
    elseif hat=="hat" then
        round(head,0,.807,0,.452,.038,.445,main,Cloth)
        put(head,.028,.902,0,.206,.186,.228,main,Cloth,true,math.pi,-.32)
        put(head,0,.832,-.141,.078,.078,.041,glint,Glow,false,0,math.pi/4)
    elseif hat=="hood" then
        for _,s in {-1,1} do
            put(head,s*.066,.815,-.133,.165,.032,.083,trim,Metal,false,0,-s*.47)
        end
        put(head,0,.867,-.054,.184,.115,.175,main,Cloth,true,math.pi,.21)
    elseif hat=="halo" then
        round(head,0,.921,.032,.345,.021,.345,glint,Glow)
        for _,s in {-1,1} do put(head,s*.123,.72,-.092,.063,.217,.14,trim,Metal,true,math.pi,s*.12) end
    elseif hat=="crown" then
        round(head,0,.839,0,.329,.071,.302,trim,Metal)
        for _,s in {-1,1} do put(head,s*.101,.894,-.07,.081,.115,.108,glint,Metal,true,s*math.pi/2,-s*.29) end
    elseif hat=="crest" then
        put(head,0,.871,.024,.093,.192,.243,main,Cloth,true,math.pi,0)
        for _,s in {-1,1} do put(head,s*.125,.733,-.088,.06,.151,.127,steel,Metal,true,math.pi,s*.15) end
    elseif hat=="pilot" then
        round(head,0,.813,-.026,.331,.055,.353,coat,Cloth)
        put(head,0,.669,-.163,.093,.024,.024,dark,Metal)
    else
        put(head,0,.84,.01,.261,.151,.259,main,Cloth,true,math.pi,.22)
        put(head,.052,.809,-.124,.165,.066,.096,trim,Metal,true,math.pi,-.37)
    end
    for _,s in {-1,1} do
        local leg=group(marker,if s<0 then "Leg.L" else "Leg.R",s*.092,.32,0,h)
        rig[s]=leg
        put(leg,s*.092,.212,.005,.137,.229,.158,coat,Cloth)
        put(leg,s*.092,.075,-.045,.156,.143,.246,steel,Metal)
        local arm=group(marker,if s<0 then "Arm.L" else "Arm.R",s*.21,.61,0,h)
        rig.arms[s]=arm
        local ranged=s==hand and scout
        local px=s*.244
        if wing then
            put(arm,s*.269,.583,.041,.272,.184,.229,id=="Udre" and Color(122,31,58) or trim,Metal,true,s*math.pi/2,s*.27)
        else
            round(arm,px,.577,0,heavy and .233 or .195,heavy and .16 or .121,.258,scout and main or trim,Metal)
        end
        put(arm,s*.246,ranged and .502 or .448,-.024,.116,.198,.143,main,Cloth)
        round(arm,s*.262,ranged and (kind=="bow" and .49 or .421) or .351,ranged and -.11 or -.059,.145,.126,ranged and .19 or .161,steel,Metal)
    end
    local arm=rig.arms[hand]
    local x=hand*.27
    local function socket(tag,px,py,pz)
        rig[tag]=F(V(px*h,py*h,pz*h)-arm.at.Position)
    end
    if kind=="staff" or weapon=="staff" then
        round(arm,x,.508,-.125,.048,.769,.048,trim,bark and wood or Metal)
        round(arm,x,.837,-.119,.164,.047,.146,trim,Metal)
        put(arm,x,.91,-.11,.108,.125,.107,glint,Glow,false,0,math.pi/4)
        socket("staffTip",x,.91,-.11)
    elseif kind=="bow" then
        -- Both nocks meet the string. The grip is centered on the hand.
        for _,s in {-1,1} do
            put(arm,x+hand*.05,.49+s*.143,-.18,.042,.312,.054,trim,Metal,false,0,-s*hand*.34)
        end
        put(arm,x+hand*.101,.49,-.18,.011,.586,.018,glint,Glow)
        put(arm,x,.49,-.173,.067,.104,.094,main,Cloth)
        socket("bowRest",x,.49,-.18)
    elseif kind=="gun" or kind=="crossbow" then
        disc(arm,x,.42,-.225,.129,.129,.474,steel,Metal)
        disc(arm,x,.42,-.466,.159,.159,.079,trim,Metal)
        put(arm,x,.499,-.254,.056,.059,.172,glint,Glow)
    elseif kind=="fists" then
        for _,s in {-1,1} do put(rig.arms[s],s*.265,.324,-.105,.217,.178,.23,glint,Metal,true,math.pi,0) end
        socket(if hand<0 then "edgeL" else "edgeR",x,.324,-.16)
    else
        round(arm,x,.485,-.131,.046,.524,.046,dark,wood)
        if heavy then
            put(arm,x,.747,-.13,.247,.158,.162,trim,Metal,kind=="axe",math.pi,hand*.18)
            put(arm,x+hand*.112,.765,-.13,.056,kind=="axe" and .254 or .177,.174,glint,Metal,kind=="axe",hand*math.pi/2,hand*.18)
        else
            put(arm,x,.652,-.132,kind=="sunblade" and .129 or .091,.42,.067,kind=="sunblade" and glint or trim,Metal,true,math.pi,0)
            put(arm,x,.447,-.132,.208,.043,.092,glint)
        end
        socket(if hand<0 then "edgeL" else "edgeR",x,.84,-.12)
    end
    if shield then
        disc(rig.arms[-hand],-x,.443,-.158,.267,.307,.081,trim,Metal)
    end
    -- Establish rest pivots after descendants exist. UnitMotion poses these
    -- same groups; there is no per-frame Instance creation.
    body.group.WorldPivot=body.at
    head.group.WorldPivot=head.at
    for _,s in {-1,1} do
        rig[s].group.WorldPivot=rig[s].at
        rig.arms[s].group.WorldPivot=rig.arms[s].at
    end
    return h,true,rig,nil,scale
end
return Hero
