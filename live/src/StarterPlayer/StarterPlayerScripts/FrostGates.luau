-- Client-only architecture. All dimensions in studs, relative to Map.offset.
local function design(side,put)
    local pi=math.pi
    local function slab(name,u,y,inset,w,h,d,kind,angle,disc)
        put(name,u,y,125-inset,w,h,d,kind,angle or 0,disc or false)
    end
    slab("Vault",0,10.7,0,25,21,1.15,"basalt")
    slab("Fanlight",0,21,.1,21,21,1.15,"basalt",0,true)
    for i=-5,4 do
        local x=(i+.5)*1.92
        local h=16+math.sqrt(100-x*x)
        slab("Door",x,h/2,.69,1.87,h,.32,if i%2==0 then "oak" else "shade")
    end
    slab("Seam",0,11,1,.13,21,.12,"glow")
    for _,s in {-1,1} do
        for _,v in {{1.3,5.7,2.6,"stone"},{3,5,.65,"trim"},{12.2,4.4,17.9,"basalt"},{21.3,5.3,1.1,"trim"},{22.2,5.8,.88,"stone"},{22.8,5.95,.36,"snow"}} do
            slab("Pier",12*s,v[1],.7,v[2],v[3],3.4,v[4])
        end
        slab("Flute",12*s,12,2.47,2.6,16,.25,"stone")
        slab("Lumen",12*s,12,2.65,.23,14,.16,"glow")
        slab("Pinnacle",12*s,26,.8,4.8,4.8,2.3,"trim",pi/4)
        slab("Enamel",12*s,26,2.05,3.9,3.9,.28,"silk",pi/4)
        slab("Prism",12*s,26,2.27,1.5,1.5,.28,"glow",pi/4)
        for _,y in {4,13} do
            slab("Hinge",5.3*s,y,1,8.5,.35,.23,"trim")
            slab("Lock",1.3*s,y,1.17,.84,.84,.22,"trim",pi/4)
        end
        slab("Leaf",5*s,8.5,1,2.6,2.6,.21,"trim",pi/4)
        slab("Leaf",5*s,8.5,1.19,2,2,.18,"silk",pi/4)
        for i=0,3 do
            slab("Fin",s*(8.3-i*1.58),25.5+i*1.6,1.2,1.24,7+i*.9,1.15,"trim",-s*.24)
        end
    end
    for i=0,12 do
        local a=(i+.5)*pi/13
        local function arch(r,w,h,z,kind)
            slab("Archivolt",r*math.cos(a),20+r*math.sin(a),z,w,h,1,kind,a-pi/2)
        end
        arch(11.8,2.8,3.5,1.98,if i%2==0 then "stone" else "basalt")
        arch(10,2.46,.39,2.47,"trim")
        arch(13.45,3.26,.4,2.4,"snow")
    end
    slab("Medallion",0,20,2.9,13,13,.68,"trim",0,true)
    slab("Enamel",0,20,3.36,12,12,.38,"silk",0,true)
    for i=0,11 do
        local a=i*pi/6
        slab("Hour",math.cos(a)*5.35,20+math.sin(a)*5.35,3.65,.58,.58,.17,"trim",a+pi/4)
    end
    if side==-1 then
        for i=0,7 do
            local a=i*pi/4
            slab("Ray",3.43*math.cos(a),20+3.43*math.sin(a),3.8,1.4,1.4,.28,"trim",a+pi/4)
        end
        slab("Sun",0,20,3.9,4.9,4.9,.35,"glow",0,true)
    else
        slab("Moon",0,20,3.87,8,8,.24,"glow",0,true)
        slab("Eclipse",1.14,20.82,4.1,6.7,6.7,.28,"silk",0,true)
        slab("Star",1.5,20.8,4.37,2,2,.21,"glow",pi/4)
    end
end

return function(scene,offset)
    local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
    local gates={}
    for _,s in {-1,1} do
        local group=Instance.new("Folder")
        group.Name=if s<0 then "Heliodor" else "Moonstone"
        local colors={basalt=0x283754,stone=0x8193AD,snow=0xECF7FF,oak=0x253047,shade=0x192439,
            trim=if s<0 then 0xD99937 else 0x9DAADA,silk=if s<0 then 0x123B79 else 0x44216A,
            glow=if s<0 then 0xFFCE6A else 0xCBA0FF}
        local materials={stone="Limestone",basalt="Slate",oak="WoodPlanks",shade="WoodPlanks",snow="Snow",trim="Metal",glow="Neon",silk="SmoothPlastic"}
        design(s,function(name,u,y,x,w,h,d,kind,a,disc)
            local p=Instance.new("Part")
            p.Name=name
            p.Anchored,p.Locked=true,true
            p.CanCollide,p.CanTouch,p.CastShadow=false,false,false
            p.CanQuery=false
            p.Material=Enum.Material[materials[kind]]
            local c=colors[kind]
            p.Color=Color3.fromRGB(math.floor(c/65536),math.floor(c/256)%256,c%256)
            p.CFrame=F(offset+V(s*x,y,s*u))*R(0,-s*math.pi/2,0)*R(0,0,a)
            p.Size=V(w,h,d)
            if disc then
                p.Shape=Enum.PartType.Cylinder
                p.Size=V(d,h,w)
                p.CFrame=p.CFrame*R(0,math.pi/2,0)
            end
            if name=="Sun" or name=="Moon" then
                local lamp=Instance.new("PointLight")
                lamp.Color=p.Color
                lamp.Range=10
                lamp.Brightness=.85
                lamp.Shadows=false
                lamp.Parent=p
            end
            p.Parent=group
        end)
        gates[s]=group
        group.Parent=scene
    end
    local connection
    local function clear()
        if not connection then return end
        connection:Disconnect()
        connection=nil
        for _,group in gates do group:Destroy() end
    end
    connection=game:GetService("RunService").RenderStepped:Connect(function()
        local cam=workspace.CurrentCamera
        if not cam then return end
        for s,group in gates do
            local visible=(cam.CFrame.Position.X-offset.X)*s<117
            if visible~=(group.Parent~=nil) then group.Parent=if visible then scene else nil end
        end
    end)
    scene.Destroying:Once(clear)
    return clear
end
