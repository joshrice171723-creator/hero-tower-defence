-- Court-relative layout shared with the offline Blender scene. No gameplay objects.
local function design(put,compact)
    local pi,sin,cos=math.pi,math.sin,math.cos
    local function stone(name,x,z,y,w,d,h,k,yaw,roll,zone)
        if compact and (name=="Fin" or name=="Needle" or name=="Arrow" or name=="Abacus"
            or name=="Foot" or name=="Lancet" or name=="Ogee" or name=="Fillet"
            or name=="Quill" and zone==0 or name=="Snow line") then return end
        -- Clear the beveled lane-panel mesh above the simulation floor.
        if (zone or 0)<=1 and (zone or 0)>=0 then
            y+=.095
            if name=="Quill" and k=="basalt" then y-=.008 end
        end
        put(name,x,z,y,w,d,h,k,yaw or 0,roll or 0,zone or 0)
    end
    -- Recessed compass and cardinal needles. Only the crown uses destructible stone.
    local function rose(x,y,r,zone,metal)
        for i=0,7 do
            local a=i*pi/4
            local c,s=cos(a),sin(a)
            local function ray(name,at,width,length,tint,level,angle)
                stone(name,x+c*at,-s*at,y+level,length,width,.025,tint,a+angle,0,zone)
            end
            ray("Bezel",r,.93,r*.835,"basalt",.103,pi/2)
            ray("Wire",r,.19,r*.825,metal,.122,pi/2)
            local l=i%2==0 and r*.86 or r*.54
            for side=-1,1,2 do
                ray("Quill",l*.54,.26,l,side==1 and metal or "basalt",.141,side*.15)
            end
        end
        stone("Boss",x,0,y+.16,2.8,2.8,.025,"basalt",pi/4,0,zone)
        stone("Eye",x,0,y+.18,1.7,1.7,.025,metal,pi/4,0,zone)
    end
    rose(0,12,9.6,1,"gold")
    for _,s in {-1,1} do
        local metal=s<0 and "gold" or "silver"
        local glow=s<0 and "sun" or "moon"
        local silk=s<0 and "blue" or "purple"
        rose(s*92,0,12,0,metal)
        for _,t in {-1,1} do
            stone("Processional",s*52,t*4.6,.104,62,.8,.025,"basalt")
            stone("Fillet",s*52,t*4.6,.125,62,.18,.025,metal)
            for j=1,4 do
                stone("Arrow",s*(40+j*7),t*1.7,.11,3.8,.41,.025,metal,s*t*.48)
            end
            stone("Transept",s*35,t*39,.104,65,1.35,.025,"basalt")
            stone("Gilding",s*35,t*39,.126,65,.23,.025,metal)
            -- Lantern towers behind the fortified end walls
            local x,z=s*144,t*40
            for _,v in {{22,19,44,"basalt"},{43,22,3,"stone"},{45,23,1,"gold"},{51,14,12,silk},{57,18,2,metal},{59,15,2,"snow"},{66,8,14,"basalt"},{74,5,4,metal},{80,1,12,glow}} do
                stone("Campanile",x,z,v[1],v[2],v[2],v[3],v[4],pi/4,0,s*2)
            end
            for _,u in {-1,1} do
                stone("Lancet",s*134,z+4*u,36,1.1,1.25,13,glow,0,0,s*2)
                stone("Fin",s*134,z+7*u,37,3,3,20,metal,pi/4,0,s*2)
                stone("Needle",s*132,z+7*u,48,1,1,6,glow,0,0,s*2)
            end
            -- Raking cross-braces frame each entrance above existing towers.
            for j=0,1 do
                stone("Wing",s*135,t*24,34+j*4,36,4,2.1,j==0 and "basalt" or metal,-pi/2,t*.42,s*2)
            end
        end
        -- A cut-metal astrolabe above each portal. Tangent segments form open rings.
        for i=0,15 do
            local a=i*pi/8
            stone("Halo",s*128,13*cos(a),43+13*sin(a),5.26,2,1.25,metal,-pi/2,a+pi/2,2*s)
            if not compact or i%2==0 then
                stone("Corona",s*128,16*cos(a),43+16*sin(a),i%4==0 and 8 or 3,1.4,.8,glow,-pi/2,a,s*2)
            end
        end
        stone("Eclipse",s*127,0,43,13,2,13,silk,-pi/2,pi/4,s*2)
        stone("Pendant",s*125,0,43,9,1,9,metal,-pi/2,pi/4,s*2)
        stone("Heart",s*124,0,43,6,.8,6,glow,-pi/2,pi/4,s*2)
        -- Gallery colonnade outside the camera rail. Open spans preserve spectator tiers.
        local zone=s*3
        for i=-3,3 do
            local x=i*29
            stone("Buttress",x,86*s,12,4,5,24,"basalt",0,0,zone)
            stone("Rib",x,83.4*s,12,1.8,.6,22,"stone",0,0,zone)
            stone("Foot",x,86*s,2,6,6,4,"stone",0,0,zone)
            stone("Abacus",x,86*s,22,6,6,1.2,metal,0,0,zone)
            stone("Sconce",x,82.8*s,15,2,1,2,glow,0,pi/4,zone)
            if not compact then
                stone("Blade",x,82.97*s,9,.32,.4,9,metal,0,0,zone)
                stone("Cornice",x,86*s,24,7,7,1.2,"snow",0,0,zone)
            end
            if i<3 then
                for _,t in {-1,1} do
                    local mid=x+14.5+t*7.25
                    stone("Vault",mid,85*s,20,16.4,3.5,3,"basalt",0,-t*.42,zone)
                    stone("Ogee",mid,83*s,19,16.2,.6,.57,metal,0,-t*.42,zone)
                end
                stone("Keystone",x+14.5,83*s,22,3,1.4,3,metal,0,pi/4,zone)
            end
        end
        for _,j in {-1,0,1} do
            local x=j*58
            local y=j==0 and 71 or 62
            stone("High nave",x,140*s,y-11,18,14,36,"basalt",0,0,zone)
            for _,t in {-1,1} do
                stone("Truss",x+t*10,134*s,y,25,8,4,silk,0,-t*.72,zone)
                stone("Snow line",x+t*10,134*s,y+2,26,9,1,"snow",0,-t*.72,zone)
                stone("Finial",x+t*9,132*s,y-5,2,2,28,metal,0,0,zone)
            end
            stone("Beacon",x,132*s,y-4,5,1,5,glow,0,pi/4,zone)
        end
    end
end

return function(scene,court,offset,compact,low)
    local palette={
        basalt={32,47,70,"Slate"},stone={151,169,191,"Limestone"},snow={228,242,250,"Snow"},
        gold={227,166,69,"Metal"},silver={165,190,232,"Metal"},blue={19,59,119,"Fabric"},
        purple={70,39,107,"Fabric"},sun={255,189,72,"Neon"},moon={178,143,255,"Neon"},
    }
    local zones,lights={},{}
    for _,id in {0,-2,2,-3,3} do
        local f=Instance.new("Folder")
        f.Name="Meridian "..id f.Parent=scene zones[id]=f
    end
    zones[1]=court:FindFirstChild("Rampart 1")
    design(function(name,x,z,y,w,d,h,k,yaw,roll,zone)
        if not zones[zone] then return end
        if math.abs(zone)==2 then x+=math.sign(zone)*115 end
        if math.abs(zone)==3 then z+=math.sign(zone)*75 end
        local p=Instance.new("Part")
        local c=palette[k]
        p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
        p.CastShadow=(not compact or h>=20) and h>=2 and zone~=1 and zone~=0 and k~="moon" and k~="sun"
        p.Size=Vector3.new(w,h,d)
        p.CFrame=CFrame.new(offset+Vector3.new(x,y,z))*CFrame.Angles(0,yaw,0)*CFrame.Angles(0,0,roll)
        p.Material=Enum.Material[c[4]] p.Color=Color3.fromRGB(c[1],c[2],c[3])
        if zone==1 then p:SetAttribute("DuelCover",1) end
        p.Parent=zones[zone]
        if name=="Heart" or (not compact and name=="Sconce" and math.abs(x)==58) then
            local l=Instance.new("PointLight")
            l.Color=p.Color l.Range=18 l.Brightness=1 l.Shadows=false l.Parent=p
            table.insert(lights,l)
        end
    end,compact)
    local elapsed,clock=0,0
    local connection=game:GetService("RunService").RenderStepped:Connect(function(dt)
        elapsed+=dt
        local cam=workspace.CurrentCamera
        if not cam then return end
        local pos=cam.CFrame.Position-offset
        for _,s in {-1,1} do
            local x,z=zones[s*2],zones[s*3]
            if (x.Parent~=nil)~=(s*pos.X<232) then x.Parent=if x.Parent then nil else scene end
            if (z.Parent~=nil)~=(s*pos.Z<153) then z.Parent=if z.Parent then nil else scene end
        end
        if elapsed<.12 then return end
        clock+=elapsed elapsed=0
        local still=low()
        for i,l in lights do l.Brightness=still and 1 or 1+.28*math.sin(clock*1.75+i*1.6) end
    end)
    scene.Destroying:Once(function()
        connection:Disconnect()
        for id,f in zones do if id~=1 and not f.Parent then f:Destroy() end end
    end)
end
