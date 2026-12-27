def patch(data):
    def edit(a,b):
        nonlocal data
        assert data.count(a.encode())==1,a
        data=data.replace(a.encode(),b.encode())
    edit('local function gallery(b,base,i,c)','local function gallery(b,base,i,c,court)')
    edit('    local room=front*F(s*40.5,0,0)','    if not court then\n    local room=front*F(s*40.5,0,0)')
    edit('    local side=front*F(s*75.25,0,-3)','    end\n    local side=front*F(s*75.25,0,-3)')
    edit('    -- Light each tier from the aisle.', '    if court then return end\n    -- Light each tier from the aisle.')
    edit('function A.hall(parent,hits)', '''-- Reuse the lobby arches, lanterns and heraldry above the court seating.
function A.grandstand(parent,frame,i)
    local s=i==1 and -1 or 1
    local axis=F(s*layout.originX,0,-layout.originN)*R(0,-s*layout.yaw,0)*F(s*40.5,0,0)
    local c=table.clone(wings[i])
    if i==1 then c.cloth=rgb(175,108,34) end
    gallery(dressHall(buildPart(parent,nil)),frame*axis:Inverse(),i,c,true)
end
function A.hall(parent,hits)''')
    edit('local start=p.side and layout.floor(p.y,p.x) or 0','local start=p.courtFloor or (p.side and layout.floor(p.y,p.x) or 0)')
    edit('local function draftStand(source,locked,previous)', '''-- Detached, static copies. The lobby keeps its own interactive stands.
function P.spectator(root,station,x,z,yaw,floor,lift)
    local legend=station.kind=="Legendary"
    local pad={modelX=x*16,modelY=-z*16,yaw=yaw,angle=yaw-math.pi/2,
        side=station.side,t=station.side,code=station.code,gallery=station.kind,
        standScale=legend and 1.12 or .9,courtFloor=floor,lift=lift,legendary=legend}
    local status=Hall.plinth(root,pad,station.kind,C.units[station.code].name,nil)
    status.Text=string.upper(station.kind)
    local statue=initialStand(pad,false)
    statue.Parent=root
end
local function draftStand(source,locked,previous)''')
    a=data.index(b'    for _,s in signs do',data.index(b'solid(part("Court foundation"'))
    b=data.index(b'    local arena=target',a)
    return data[:a]+b'''    local Hall=require(client.PlazaArt)
    local Pieces=require(client.Pieces)
    local layout=require(script.Parent.HubLayout)
    for team,s in signs do
        local yaw=team==1 and 0 or pi
        local face=rot(0,yaw,0)
        local trim=team==1 and gold or azure
        local marble=team==1 and rgb(194,167,138) or rgb(139,139,172)
        local cloth=team==1 and sapphire or violet
        -- Keep the camera arm clear behind the low boundary kerb.
        part("Court edge",CF(0,.18,77*s),234,.36,1,trim,M.Neon)
        part("Court edge",CF(117*s,.18,0),1,.36,154,trim,M.Neon)
        wall(130*s,0,-s*pi/2,184,25)
        for _,t in signs do
            turret(133*s,92*t,40,9)
            turret(133*s,21*t,35,6)
            banner(CF(126*s,16,54*t)*rot(0,-s*pi/2,0),9,s<0)
        end
        banner(CF(126*s,16,0)*rot(0,-s*pi/2,0),10,s<0)
        local front=CF(0,0,89*s)*face
        Hall.grandstand(target,front*CF(0,43,-44),team)
        part("Gallery backing",front*CF(0,45,-63),165,90,4,basalt,M.Brick)
        part("Upper terrace",front*CF(0,21.5,-51.5),164,43,19,marble,M.Brick)
        for _,t in signs do
            part("Gallery return",front*CF(104*t,15,-22),44,30,44,stone,M.Brick)
            part("Snow cornice",front*CF(104*t,30,-22),45,1,45,snow,M.Snow)
            banner(front*CF(104*t,20,.45),10,team==1)
        end
        local rows={Free={0,24,14},Pass={14,35,15},Legendary={28,46,19}}
        for _,r in rows do
            local height=r[2]
            part("Gallery tier",front*CF(0,height/2,-r[1]-7),164,height,14,marble,M.Brick)
            part("Balcony lip",front*CF(0,height-.5,-r[1]),164,1,.8,ink,M.Slate)
            part("Gilt rail",front*CF(0,height-.16,-r[1]+.45),164,.24,.18,trim,M.Metal)
        end
        for k=-5,5 do
            local bay=front*CF(k*14.5,0,0)
            part("Recess",bay*CF(0,12,.12),12,19,.3,basalt,M.Slate)
            part("Velvet",bay*CF(0,14,.32),8,15,.2,cloth,M.Fabric)
            part("Pendant",bay*CF(0,6.5,.32)*rot(0,0,pi/4),5.65,5.65,.2,cloth,M.Fabric)
            part("Facet",bay*CF(0,9,.5)*rot(0,0,pi/4),2,2,.25,trim,M.Metal)
            part("Pilaster",bay*CF(7.25,12,.5),1.7,24,1.4,marble,M.Limestone)
        end
        local counts={}
        for _,p in layout.stations do
            if p.side~=team or not p.code then continue end
            local r=rows[p.kind]
            local n=(counts[p.kind] or 0)+1
            counts[p.kind]=n
            local legend=p.kind=="Legendary"
            local x=(n-(legend and 3 or 5.5))*r[3]
            local rise=legend and (p.lift-21) or (p.kind=="Pass" and 3 or 2.5)
            Pieces.spectator(target,p,-s*x,s*(96+r[1]),yaw,r[2],r[2]+rise)
        end
    end
''' +data[b:]

