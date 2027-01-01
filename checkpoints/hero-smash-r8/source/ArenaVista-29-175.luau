-- All coordinates below are court-relative. Leave the full knockback apron and
-- padded camera rail unobstructed, even for the closest branch or hanging bell.
local F,R,V=CFrame.new,CFrame.Angles,Vector3.new
local C,M,S=Color3.fromRGB,Enum.Material,Enum.PartType
local pi,sin,cos=math.pi,math.sin,math.cos
local ink,slate,pearl=C(30,35,62),C(68,82,122),C(240,223,193)
local brass,honey,amber=C(190,126,58),C(255,204,109),C(254,154,73)
local cinnabar,wood,pine=C(186,55,39),C(85,43,53),C(27,77,82)
local bloom,blush,wine=C(229,103,144),C(255,185,182),C(130,53,96)
local deep,iris,ice=C(32,41,79),C(97,81,164),C(136,227,247)
local Vista={}

function Vista.build(parent,id,compact)
    local root=Instance.new("Model")
    root.Name="Far court"
    root.Parent=parent
    local motion={}
    local function piece(name,frame,x,y,z,tint,mat,shape)
        local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
        p.Name=name
        p.Anchored=true
        p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
        if shape==S.Ball then
            Instance.new("SpecialMesh",p).MeshType=Enum.MeshType.Sphere
        elseif shape and shape~="wedge" then p.Shape=shape end
        p.Size=V(x,y,z)
        p.CFrame=frame
        p.Material=mat or M.SmoothPlastic
        p.Color=tint
        p.Parent=root
        return p
    end
    local function ball(f,w,h,d,col)
        return piece("Canopy",f,w,h,d,col,M.SmoothPlastic,S.Ball)
    end
    local function bar(f,a,b,width,depth,col,mat)
        local d=b-a
        return piece("Strut",f*F((a+b)*.5)*R(0,0,math.atan2(d.Y,d.X)),d.Magnitude+.25,width,depth,col,mat)
    end
    local function arc(f,r,w,d,col,n,start,finish)
        local step=(finish-start)/n
        for i=1,n do
            local a=start+(i-.5)*step
            piece("Archivolt",f*R(0,0,a)*F(r*cos(step/2),0,0),w,2*r*sin(step/2)+.22,d,col,M.Metal)
        end
    end
    local function animate(p,mode,speed,phase,amplitude)
        table.insert(motion,{p=p,mode=mode,speed=speed,phase=phase,amp=amplitude})
    end
    local function lantern(f,r)
        piece("Silk light",f,1.65*r,2.7*r,1.65*r,honey,M.Neon,S.Ball)
        for _,s in {-1,1} do
            piece("Ferrule",f*F(0,s*r*1.28,0),1.5*r,.32*r,1.5*r,brass,M.Metal)
        end
        piece("Tassel",f*F(0,-2*r,0),.37*r,1.36*r,.37*r,cinnabar,M.Fabric)
    end

    -- Sunfall. Stepped cathedral buttresses frame the existing house gates.
    local function spire(f,h,r,tint)
        piece("Campanile",f*F(0,h/2,0),r,h,r,slate,M.Limestone)
        piece("Cornice",f*F(0,h,0),r*1.27,2,r*1.27,pearl,M.Limestone)
        for _,s in {-1,1} do
            piece("Lancet",f*F(s*r*.22,h*.63,r*.51),r*.26,h*.53,.5,ink,M.Slate)
            piece("Finial",f*F(s*r*.51,h+2,0),1,8,1,honey,M.Metal)
            piece("Steeple",f*F(s*r*.26,h+r*.98,0)*R(0,-s*pi/2,0),r,2*r,r*.52,tint,M.Slate,"wedge")
        end
        piece("Pinnacle",f*F(0,h+2*r,0),1.2,12,1.2,brass,M.Metal)
        ball(f*F(0,h+2*r+6,0),2.6,3.8,2.6,honey)
    end
    local function sunGate(f,side)
        local enamel=side<0 and C(69,76,140) or C(99,68,138)
        local disc=f*F(0,70,-35)
        arc(disc,30,2.5,2,brass,24,0,2*pi)
        arc(disc,26,.8,1,honey,24,0,2*pi)
        piece("Aureole",disc*R(0,pi/2,0),2,33,33,amber,M.Neon,S.Cylinder)
        for i=1,12 do
            local spoke=disc*R(0,0,i*pi/6)
            local ray=piece("Sun blade",spoke*F(35,0,0)*R(0,0,.785),8,8,2,honey,M.Metal)
            animate(ray,"ray",.61,i*pi/6,2.1)
        end
        for _,s in {-1,1} do
            spire(f*F(s*44,0,-19),59,13,enamel)
            spire(f*F(s*117,0,-9),43,10,enamel)
            bar(f,V(s*47,48,-12),V(s*81,21,-12),5,7,pearl,M.Limestone)
            for i=0,2 do
                local bay=f*F(s*(59+i*22),0,0)
                piece("Arcade",bay*F(0,14,0),20,28,2,ink,M.Slate)
                piece("Azure glass",bay*F(0,14,1.2),14,19,.48,enamel,M.Marble)
                arc(bay*F(0,18,2),9,1.8,2,pearl,7,0,pi)
                for _,k in {-1,1} do
                    piece("Fluted pier",bay*F(k*9,9,2),2.2,18,3,pearl,M.Limestone)
                end
                piece("Gnomon",bay*F(0,15,2),1,20,1,brass,M.Metal)
                piece("Rose",bay*F(0,17,2.5)*R(0,0,.785),5,5,1,honey,M.Metal)
            end
        end
    end
    -- Kasumi. A swept roof is built from a broad ridgeline and two rising tips.
    local function eave(f,width,depth)
        for _,s in {-1,1} do
            local plane=f*F(0,0,s*depth*.25)*R(s*.36,0,0)
            piece("Glazed tiles",plane,width,2.1,depth*.55,pine,M.Slate)
            piece("Eave gold",plane*F(0,-.68,s*depth*.269),width,.64,.76,brass,M.Metal)
            for _,k in {-1,1} do
                local tip=plane*F(k*width*.57,width*.027,0)*R(0,0,k*.38)
                piece("Swallowtail",tip,width*.18,2.14,depth*.55,pine,M.Slate)
                piece("Ridge",tip*F(0,-.68,s*depth*.269),width*.18,.64,.76,honey,M.Metal)
            end
        end
        piece("Ridgepole",f*F(0,depth*.1,0),width,2.6,2.6,ink,M.Slate)
    end
    local function pagoda(f,n)
        piece("Plinth",f*F(0,3,0),36,10,32,slate,M.Rock)
        for i=1,n do
            local w=35-i*3
            local tier=f*F(0,15*i,0)
            piece("Teahouse",tier,w,15,w,wood,M.Wood)
            piece("Paper light",tier*F(0,0,w/2),w-.4,8,.5,pearl,M.Fabric)
            for k=-2,2 do
                piece("Lattice",tier*F(k*w*.23,0,w/2+.55),1.35,14,1.6,cinnabar,M.Wood)
            end
            eave(tier*F(0,8,0),w+10,w+8)
        end
        piece("Sorin",f*F(0,15*n+15,0),1.8,27,1.8,brass,M.Metal)
        for k=1,3 do ball(f*F(0,15*n+12+k*4,0),9-k*2,3,9-k*2,honey) end
    end
    local function shrine(f)
        for _,s in {-1,1} do
            local leg=f*F(32*s,0,0)*R(0,0,s*.058)
            piece("Torii",leg*F(0,26,0),6,54,6,cinnabar,M.Wood)
            for _,h in {5,38,48} do
                piece("Binding",leg*F(0,h,0),7,h==5 and 10 or 2,7,ink,M.Metal)
            end
            lantern(f*F(41*s,35,0),3.6)
        end
        piece("Kasagi",f*F(0,49,0),94,5,8,cinnabar,M.Wood)
        piece("Nuki",f*F(0,41,0),87,3.5,5,cinnabar,M.Wood)
        eave(f*F(0,53,0),93,14)
        piece("Votive",f*F(0,44,4),8,13,2,brass,M.Metal)
        piece("Seal",f*F(0,44,5.2),6.5,11,.6,pine,M.Marble)
        for i=-4,3 do
            local function knot(k) return V(k*7,30+k*k*.54,2) end
            bar(f,knot(i),knot(i+1),1.4,1.4,honey,M.Fabric)
            if i%2==0 then
                local paper=piece("Prayer",f*F(knot(i)+V(3,-3,0))*R(0,0,.21),1.8,6,.28,pearl,M.Fabric)
                animate(paper,"sway",1.6,i,.19)
            end
        end
    end
    local function tree(f,seed)
        local elbow=V(6,16,0)
        bar(f,V(0,-3,0),elbow,5,5,wood,M.Wood)
        for k=-2,2 do
            local tip=V(k*11,27+sin(seed+k*2)*7,0)
            local bend=elbow*.6+tip*.4+V(k*3,0,0)
            bar(f,elbow,bend,3.3,3.3,wood,M.Wood)
            bar(f,bend,tip,2.1,2.1,wood,M.Wood)
            local tuft=f*F(tip)*R(0,0,k*.12)
            ball(tuft,23,10,15,wine)
            ball(tuft*F(-2,3,1),22,11,14,bloom)
            ball(tuft*F(3,6,2),15,7,11,blush)
            for j=1,(compact and 2 or 6) do
                local a=j*2.4+seed+k
                local petal=tuft*F(9*cos(a),4+4*sin(a),6+2*sin(2*a))*R(0,a,.28*sin(a))
                ball(petal,6,4,6,if j%2==0 then bloom else blush)
            end
            if not compact then
                ball(tuft*F(9,1,4),9,7,10,bloom)
                ball(tuft*F(-6,6,3),11,6,8,blush)
            end
        end
    end

    -- Orrery. Tilted brass meridians encircle a moon with a moving satellite train.
    local function clock(f)
        local axis=f*F(0,72,0)
        ball(axis,51,51,51,C(150,189,245)).Material=M.Marble
        local veil=ball(axis,52.2,52.2,52.2,C(64,108,189))
        veil.Material=M.Neon
        veil.Transparency=.78
        arc(axis*R(0,0,.28),27,.92,1.6,ice,32,0,pi*2)
        arc(axis*R(.23,0,-.34),44,3,3,brass,32,0,pi*2)
        arc(axis*R(1.22,0,0)*R(0,0,.3),57,1.7,2,ice,32,0,pi*2)
        arc(axis*R(0,1.11,.5),38,1.5,2,honey,28,0,pi*2)
        for i=1,12 do
            local frame=axis*R(.23,0,-.34)*R(0,0,i*pi/6)
            piece("Zodiac",frame*F(44,0,2)*R(0,0,.785),5,5,2,deep,M.Marble)
            piece("Index",frame*F(44,0,3.3)*R(0,0,.785),2.6,2.6,1,honey,M.Metal)
        end
        for i=1,5 do
            local p=ball(axis*R(.46,.12,.31),5+i,5+i,5+i,i%2==0 and iris or brass)
            animate(p,"orbit",.19,i*1.257,35)
        end
    end
    local function obelisk(f,h)
        piece("Bastion",f*F(0,h*.36,0),14,h*.72,14,deep,M.Marble)
        for _,s in {-1,1} do
            local fin=f*F(s*6,h*.63,0)*R(0,-s*pi/2,0)
            piece("Cutwater",fin,16,h*.7,8,iris,M.Slate,"wedge")
            piece("Edge",f*F(s*6,h*.35,8),1,h*.7,1,brass,M.Metal)
            bar(f,V(s*7,h*.56,0),V(s*19,0,0),4,9,slate,M.Slate)
        end
        piece("Halo",f*F(0,h*.72,0),18,2,18,brass,M.Metal)
        local gem=piece("Suspended star",f*F(0,h*.87,0)*R(0,0,pi/4),8,8,8,ice,M.Marble)
        animate(gem,"float",.77,h,2)
    end

    for _,s in {-1,1} do
        -- Local +Z faces the court.
        local endFrame=F(257*s,0,0)*R(0,-s*pi/2,0)
        local flank=F(0,0,194*s)*R(0,s==1 and pi or 0,0)
        if id==1 then
            sunGate(endFrame*F(0,0,15),s)
            -- Frame the existing grandstand without covering its spectators.
            local gallery=flank*F(0,0,-30)
            for j=-3,3 do
                local bay=gallery*F(j*22,0,0)
                local h=if j==0 then 111 elseif math.abs(j)==2 then 101 else 93
                piece("Clerestory",bay*F(0,(h+57)/2,-3),21,h-57,6,slate,M.Limestone)
                piece("Sapphire",bay*F(0,73,1),15,26,1,ink,M.Marble)
                for _,k in {-1,1} do
                    local pitch=bay*F(k*5.5,h,0)*R(0,-k*pi/2,0)
                    piece("Gable",pitch,9,12,11,deep,M.Slate,"wedge")
                    piece("Mullion",bay*F(k*4,73,2),1,26,1,brass,M.Metal)
                    bar(bay,V(0,h+6,5),V(k*11,h-4,5),1.4,1.5,pearl,M.Limestone)
                end
                if not compact then arc(bay*F(0,81,2),8,1.45,1.2,honey,6,0,pi) end
            end
            for _,k in {-1,1} do
                spire(flank*F(k*135,0,-22),69,14,slate)
                -- Snow-clad ridges climb behind the preserved spectator boxes.
                spire(endFrame*F(k*184,0,-86),91,16,slate)
            end
        elseif id==2 then
            shrine(endFrame*F(0,0,-14))
            pagoda(endFrame*F(102,0,-77),5)
            pagoda(flank*F(-53,0,-61),4)
            for _,k in {-1,1} do
                tree(endFrame*F(76*k,-3,-19),s+k)
                tree(flank*F(143*k,-2,0),s*7+k)
                tree(flank*F(23*k,-4,4),s*4+k)
                piece("Breakwater",flank*F(k*111,-4,0),218,8,23,slate,M.Rock)
                piece("Quay",endFrame*F(84*k,-4,-14),168,9,26,pine,M.Rock)
            end
            for i=-4,4 do
                local post=flank*F(i*48,0,20)
                piece("Beacon",post*F(0,4,0),2,12,2,wood,M.Wood)
                lantern(post*F(0,11,0),1.7)
                if i<4 then piece("Bridge rail",post*F(24,4,0),48,1.2,1.4,cinnabar,M.Wood) end
            end
            for i=1,(compact and 6 or 15) do
                local f=endFrame*F(99*sin(i*2.1),18+11*cos(i),0)
                animate(piece("Petals",f,1.9,.83,.19,blush,M.Fabric),"drift",.46,i*1.4,10)
            end
        else
            clock(endFrame*F(0,0,-96))
            for _,k in {-1,1} do
                obelisk(endFrame*F(k*76,0,-14),73)
                obelisk(flank*F(k*129,0,-19),92)
                obelisk(flank*F(k*42,0,-7),51)
                arc(flank*F(k*85,2,-16),43,7,11,slate,14,0,pi)
                arc(flank*F(k*85,2,-10),43,1.4,1,brass,14,0,pi)
            end
            for i=-3,3 do
                local start=endFrame*F(i*51,22+28*sin(i+1),-161)
                local rock=piece("Sky island",start*R(.24,.46,.72),28,28,29,iris,M.Rock)
                animate(rock,"float",.32,i,6)
            end
        end
    end
    if id==2 then
        piece("Jade sea",F(0,-6,0),1300,2,1300,C(67,137,153),M.Glass)
        for i=1,(compact and 22 or 60) do
            local f=R(0,i*2.4,0)*F(0,-4.9,294+i*3)
            piece("Wake",f,20+16*sin(i),.12,2,C(147,197,199),M.Marble)
        end
    end
    -- Long, overlapping cloud banks leave narrow strips of lit sky between peaks.
    -- A foreground procession gives the skyline parallax without crossing the lane.
    for _,s in {-1,1} do
        local front=F(415*s,0,0)*R(0,-s*pi/2,0)
        if id==1 then
            for k=1,(compact and 2 or 4) do
                local sail=front*F((k%2==0 and 1 or -1)*(41+29*k),99+9*k,-18*k)
                local function fleet(p) animate(p,"voyage",.17,k,39) end
                fleet(ball(sail,40,13,14,pearl))
                fleet(ball(sail*F(0,-10,0),24,6,9,wood))
                fleet(piece("Keel",sail*F(0,-7,0),15,6,3,brass,M.Metal))
                for _,sign in {-1,1} do
                    fleet(ball(sail*F(sign*9,0,0),3,13.8,14.3,brass))
                end
                fleet(piece("Rudder",sail*F(-18,2,0)*R(0,0,.29),6,11,3,cinnabar,M.Fabric,"wedge"))
            end
        else
            for k=1,(compact and 5 or 10) do
                local bank=front*F(290*sin(k*3.8),53+13*k,-240)
                local mist=id==2 and C(255,219,193) or C(108,99,179)
                for j=0,2 do
                    local p=ball(bank*F(j*43,j*3,0),180-38*j,6+j*4,18,mist)
                    p.Transparency=.23
                end
            end
            if id==2 then
                -- The cranes bank together over the torii. Rotation around a shared
                -- wing root keeps the long wingtips attached through the stroke.
                for k=1,(compact and 2 or 5) do
                    local body=front*F(-72+k*27,93+8*sin(k),37+k*3)
                    local function fly(p,wing)
                        animate(p,"flight",.24,k*.32,97)
                        motion[#motion].wing=wing
                    end
                    fly(ball(body,16,3,3,pearl))
                    fly(ball(body*F(10,1,0),9,1.6,1.5,ink))
                    for _,side in {-1,1} do
                        fly(piece("Crane wing",body,5,1.2,14,pearl,M.Fabric),side)
                    end
                end
            else
                for k=1,(compact and 3 or 6) do
                    local f=front*F(234*sin(1.8*k),115+14*k,4*k)*R(0,0,-.45)
                    for j=1,3 do
                        local p=piece("Meteor",f*F(-j*18,0,0),18,2.8-j*.65,1,ice,M.SmoothPlastic)
                        p.Transparency=j*.19
                        animate(p,"comet",.12,k*.76,182)
                    end
                end
            end
        end
    end
    -- Atmospheric perspective in two depth bands. Keep the sky visible between peaks.
    for layer=1,2 do
        local n=if compact then 16 else 27
        for i=1,n do
            local a=2*pi*(i+.37*layer)/n
            local base=R(0,a,0)*F(0,-45,-(330+185*layer+42*sin(i)))
            local h=88+64*sin(7*a+id)+layer*29
            local color=({C(79,90,140),C(78,135,149),C(56,57,115)})[id]:Lerp(
                ({C(184,152,194),C(246,192,193),C(165,130,208)})[id],layer*.24)
            if id==2 then
                ball(base*F(0,0,0),115,h*2,102,color)
                ball(base*F(36,-8,20),67,h*1.45,73,color)
            elseif id==3 then
                local shard=base*R(.12,a*.24,.21*sin(i))
                for _,k in {-1,1} do
                    piece("Amethyst",shard*F(k*16,h*.53,0)*R(0,-k*pi/2,0),67,h*1.12,32,
                        k>0 and color or color:Lerp(iris,.32),M.Slate,"wedge")
                end
                if not compact then
                    piece("Shard",shard*F(40,h*.24,5)*R(.2,a,.4),22,h*.83,27,color,M.Marble,"wedge")
                end
            else
                for _,k in {-1,1} do
                    piece("Massif",base*F(k*45,h*.5,0)*R(0,-k*pi/2,0),112,h,90,color,M.Rock,"wedge")
                    piece("Alpenglow",base*F(k*11.25,h*.875,0)*R(0,-k*pi/2,0),114,h*.25,22.5,C(220,206,229),M.Snow,"wedge")
                end
            end
        end
    end
    return motion
end

function Vista.run(scene,motion,compact,quiet)
    for _,item in motion do item.base=item.p.CFrame item.fade=item.p.Transparency end
    local elapsed,acc=0,0
    local function draw()
        for _,item in motion do
            local t=item.phase+elapsed*item.speed
            local v=item.amp*sin(t)
            local f=item.base
            if item.mode=="orbit" then f*=F(item.amp*cos(t),v,0)
            elseif item.mode=="ray" then f*=F(v*.707,-v*.707,0)
            elseif item.mode=="voyage" then f*=F(v,5*cos(t),0)
            elseif item.mode=="flight" then
                f*=F(v,5*cos(t),0)
                if item.wing then
                    f*=R(item.wing*(.25+.61*sin(t*12)),0,0)*F(0,0,7*item.wing)
                end
            elseif item.mode=="comet" then
                local phase=t%2
                f*=F((phase-1)*item.amp,0,0)
                item.p.Transparency=math.max(item.fade,math.clamp(math.abs(phase-1)*5-4,0,1))
            elseif item.mode=="sway" then f*=R(0,0,v)
            elseif item.mode=="drift" then f*=F(v,5*cos(t),0)*R(0,t,2*t)
            else f*=F(0,v,0) end
            item.p.CFrame=f
        end
    end
    draw()
    local connection=game:GetService("RunService").Heartbeat:Connect(function(dt)
        acc+=dt
        if acc<(compact and 1/15 or 1/30) then return end
        if not quiet() then elapsed+=math.min(acc,.12) draw() end
        acc=0
    end)
    scene.Destroying:Once(function() connection:Disconnect() end)
end
return Vista

