-- Two local reliefs, shared by the mountain tablets and flush court inlays.
-- Stroke coordinates run left to right and north to south. The width comes
-- first, followed by continuous chisel paths in a ten-unit cap height.
local M={}
local V,C=Vector3.new,Color3.fromRGB
local title="Hero Tower Defence"
local studio="Trashy Panda Studios"
local cut={
    H={6,{0,0,0,10},{6,0,6,10},{0,5,6,5}},
    D={7,{0,0,4,0,6,1,7,3,7,7,6,9,4,10,0,10,0,0}},
    e={5.5,{0,6.4,5.5,6.4,5.5,4.5,4,3,1.5,3,0,4.5,0,8.5,1.5,10,4,10,5.3,9.1}},
    w={8,{0,3,1.8,10,4,6,6.2,10,8,3}},
    f={4.5,{1.4,10,1.4,1.5,2.9,0,4.5,0},{0,3.8,4.3,3.8}},
    c={5,{5,4.1,3.8,3,1.4,3,0,4.4,0,8.6,1.4,10,3.8,10,5,8.9}},
    E={6,{6,0,0,0,0,10,6,10},{0,4.8,4.8,4.8}},
    R={6,{0,10,0,0,4.6,0,6,1.4,6,4,4.6,5.4,0,5.4},{2.4,5.4,6.3,10}},
    O={7,{1.6,0,5.4,0,7,1.7,7,8.3,5.4,10,1.6,10,0,8.3,0,1.7,1.6,0}},
    W={9,{0,0,1.8,10,4.5,4.4,7.2,10,9,0}},
    A={7,{0,10,2.36,0,4.64,0,7,10},{1,6.7,6,6.7}},
    S={6,{6,1.2,4.7,0,1.4,0,0,1.4,0,3.5,1.2,4.7,4.9,5.3,6,6.6,6,8.5,4.5,10,1.3,10,0,8.7}},
    T={7,{0,0,7,0},{3.5,0,3.5,10}},
    P={6,{0,10,0,0,4.5,0,6,1.5,6,4.2,4.6,5.6,0,5.6}},
    r={4,{0,3,0,10},{0,5.2,2.2,3,4,3}},
    a={5,{0,4,1.2,3,4,3,5,4,5,10},{5,6.1,1,6.1,0,7.2,0,9,1,10,3.4,10,5,8.7}},
    s={5,{5,3.8,4,3,1,3,0,4,0,5.4,1,6.2,4,6.8,5,7.6,5,9,4,10,1,10,0,9.1}},
    h={5,{0,0,0,10},{0,4.5,1.6,3,3.8,3,5,4.2,5,10}},
    y={5,{0,3,2.6,10},{5,3,1.8,12,.6,13,-.3,13}},
    n={5,{0,3,0,10},{0,4.5,1.6,3,3.8,3,5,4.2,5,10}},
    d={5,{5,0,5,10},{5,4.2,3.8,3,1.3,3,0,4.3,0,8.7,1.3,10,3.8,10,5,8.8}},
    t={4,{1.6,.5,1.6,8.8,2.8,10,4,10},{0,3,4,3}},
    u={5,{0,3,0,8.8,1.2,10,3.4,10,5,8.5},{5,3,5,10}},
    i={1,{.5,0,.5,1.3},{.5,3,.5,10}},
    o={5,{1.3,3,3.7,3,5,4.3,5,8.7,3.7,10,1.3,10,0,8.7,0,4.3,1.3,3}},
}
local function advance(ch)
    return if ch==" " then 4.1 else cut[ch][1]+3.35
end

local function carving(text,large)
    local width=-3.35
    for ch in text:gmatch(".") do width+=advance(ch) end
    local half=if large then 1.02 else .968
    local function draw(_,vertex,face)
        local slate=if large then C(60,78,104) else C(87,111,132)
        local base=C(32,45,67)
        local rim=if large then C(145,174,192) else C(152,178,199)
        local function stroke(path,x,layer)
            local points={}
            for i=1,#path,2 do table.insert(points,V(x+path[i],0,path[i+1]-5)) end
            local n=#points
            local loop=(points[1]-points[n]).Magnitude<.001
            local last
            for i,p in points do
                local prev=points[i-1] or (if loop then points[n-1] else nil)
                local nextPoint=points[i+1] or (if loop then points[2] else nil)
                local incoming=if prev then (p-prev).Unit else (nextPoint-p).Unit
                local outgoing=if nextPoint then (nextPoint-p).Unit else incoming
                local tangent=(incoming+outgoing).Unit
                local side=V(tangent.Z,0,-tangent.X)*(half/math.max(.62,tangent:Dot(incoming)))
                local offset=if not prev then -.24 elseif not nextPoint then .24 else 0
                local center=p+tangent*offset
                local row={}
                for k,d in {-1,-.69,.69,1} do
                    local inner=k==2 or k==3
                    local rise=if inner then .96+layer*.013 else .008
                    local tint=if inner then slate else base
                    if (side.X+side.Z)*d<0 then tint=if inner then slate:Lerp(rim,.18) else rim end
                    row[k]=vertex(center+side*d+V(0,rise,0),tint)
                    if last and k>1 then
                        face(last[k-1],row[k-1],row[k],true)
                        face(last[k-1],row[k],last[k],true)
                    end
                end
                if not prev then
                    face(row[1],row[2],row[3],true)
                    face(row[1],row[3],row[4],true)
                elseif not nextPoint then
                    face(row[1],row[3],row[2],true)
                    face(row[1],row[4],row[3],true)
                end
                last=row
            end
        end
        local cursor=-width*.5
        for ch in text:gmatch(".") do
            local glyph=cut[ch]
            if glyph then
                for j=2,#glyph do stroke(glyph[j],cursor,j-2) end
            end
            cursor+=advance(ch)
        end
        if large then
            for sign=-1,1,2 do
                local x=sign*(width*.5+6.4)
                local tip=vertex(V(x,1.1,0),C(215,171,94))
                local ring={}
                for i=1,4 do
                    local a=i*math.pi*.5
                    ring[i]=vertex(V(x+2.04*math.cos(a),0,3.12*math.sin(a)),base)
                end
                for i=1,4 do face(tip,ring[i%4+1],ring[i],true) end
            end
        end
    end
    return draw,width+(if large then 17 else 2)
end

-- A low broken outcrop under each mountain inscription makes the closed
-- strip visible. Its flat frosted face stays below the chisel work.
local function shelf(_,vertex,face)
    local last
    local n=28
    for j,row in {{1,-.19,C(64,76,104)},{.993,.25,C(115,126,154)},
        {.983,.34,C(175,197,220)},{.968,.475,C(225,237,249)}} do
        local ring={}
        for i=1,n do
            local a=2*math.pi*(i+.5)/n
            local dx,dz=math.cos(a),math.sin(a)
            local r=row[1]/(dx^8+dz^8)^.125
            local wear=math.sin(i*4.17)+.56*math.cos(i*1.37)
            local z=r*dz*(1+.044*wear)
            local h=row[2]+(if j==4 then 0 else .071*wear)
            ring[i]=vertex(V(r*dx*(1+.016*wear),h,z),row[3])
        end
        if last then
            for i=1,n do
                local k=i%n+1
                face(last[i],ring[i],ring[k],true)
                face(last[i],ring[k],last[k],true)
            end
        end
        last=ring
    end
    local top=vertex(V(0,.475,0),C(239,246,253))
    for i=1,n do face(top,last[i%n+1],last[i],true) end
end

-- Each row gives center X, title Z, credit Z, title span, credit span,
-- title depth, credit depth. Court stones stay below the feet.
local ridges={
    {-164,-26,-15.8,104,82,10.3,5.5},
    {-160,198,208.3,104,82,10.3,5.5},
    {34,-14,-3.9,84,70,9.6,5.2},
    {34,181,191.4,84,70,9.6,5.2},
    {-48,-182,-171.9,122,90,10.1,5.6},
}
local floors={
    {130,-263,-249,57,49,9.1,5.5},
}

function M.place(art,root,surface)
    local heading,titleWidth=carving(title,true)
    local credit,studioWidth=carving(studio,false)
    art.relief("Summit carving",heading,true)
    art.relief("Studio carving",credit,true)
    art.relief("Frosted tablet",shelf)
    local function line(key,x,z,w,d,units,flat)
        -- Limit vertical stretching on narrow stones without widening the inscription.
        local factor=if key=="Summit carving" then math.max(13.5,d*units/(1.55*w)) else 13.5
        local tint=if flat then C(255,255,255) elseif z<0 then C(216,214,255) else C(255,233,210)
        local floor=if flat or not art.has("Frosted tablet") then .077 else .475
        local p=art.put(root,key,CFrame.new(x,floor,z),V(w/units,if flat then .055 else .68,d/factor),tint)
        if p then
            p.CastShadow=not flat
            surface.block(x,z,w,d+.68)
        end
    end
    for _,group in {ridges,floors} do
        for _,q in group do
            if group==ridges and art.has("Frosted tablet") then
                local z=(q[2]+q[3])*.5-.9
                local tint=if z<0 then C(225,230,255) else C(255,248,240)
                local radius=if q[1]==-48 then 92 else q[4]*.588
                art.put(root,"Frosted tablet",CFrame.new(q[1],0,z),V(radius,1,11.65),tint)
                surface.block(q[1],z,2*radius,23.3)
            end
            line("Summit carving",q[1],q[2],q[4],q[6],titleWidth,group==floors)
            line("Studio carving",q[1],q[3],q[5],q[7],studioWidth,group==floors)
        end
    end
end

return M
