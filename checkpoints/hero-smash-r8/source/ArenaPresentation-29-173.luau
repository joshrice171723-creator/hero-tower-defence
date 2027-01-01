-- Hero Duel | private client geometry. Combat, movement, spawns and footprints
-- remain owned by DuelMap and its per-round cover mask.
local Run=game:GetService("RunService")
local MeshBank=require(script.Parent.ArenaMeshBank)
local Art={}
local active=setmetatable({},{__mode="k"})
local flasks={health="Health",mana="Mana",focus="Focus"}
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local names={"Sunfall","Kasumi","Orrery"}
local pavers={rgb(213,199,201),rgb(227,205,208),rgb(175,171,218)}
local borders={rgb(63,44,63),rgb(48,57,63),rgb(44,41,76)}
local highlights={rgb(250,180,63),rgb(255,183,188),rgb(91,185,253)}
local pi=math.pi
local function block(parent,name,frame,size,color,mat)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored,p.Locked=true,true
    p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
    p.Size,p.CFrame=size,frame
    p.Color=color
    p.Material=mat or Enum.Material.SmoothPlastic
    p.Parent=parent
    return p
end

-- A cylindrical matte made from two strips of the same panorama. Mirror the
-- return half so the left and right horizons meet with no color discontinuity.
local function backdrop(model,origin,id,bank)
    local count,radius=8,1520
    local step=pi/(2*count)
    local width=2*radius*math.sin(step/2)
    local depth=radius*math.cos(step/2)
    local fade=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.075,0),
        NumberSequenceKeypoint.new(.935,0),NumberSequenceKeypoint.new(1,1)
    })
    local halves={bank:picture(names[id].."Left"),bank:picture(names[id].."Right")}
    for section=0,3 do
        local front=section<=1
        local content=halves[if front then section+1 else 4-section]
        for panel=0,count-1 do
            local azimuth=(section*count+panel+.5)*step
            local away=V(math.sin(azimuth),0,-math.cos(azimuth))
            local center=origin+away*depth+V(0,radius*.183,0)
            local p=block(model,"Horizon",CFrame.lookAt(center,center-away),V(width+6,radius*1.03,.1),rgb(255,255,255))
            p.Transparency=1
            local gui=Instance.new("SurfaceGui")
            gui.Face=Enum.NormalId.Front
            gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
            gui.CanvasSize=Vector2.new(158,800)
            gui.LightInfluence=0
            gui.Brightness=if id==3 then 1.09 else 1.03
            gui.MaxDistance=2850
            gui.ClipsDescendants=true
            local img=Instance.new("ImageLabel")
            img.BackgroundTransparency=1
            img.ImageContent=content
            if not front then
                img.ImageRectOffset=Vector2.new(627,0)
                img.ImageRectSize=Vector2.new(-627,412)
            end
            img.Size=UDim2.fromScale(count,1)
            img.Position=UDim2.fromScale(-panel,0)
            local grad=Instance.new("UIGradient")
            grad.Rotation=90
            grad.Transparency=fade
            grad.Parent=img
            img.Parent=gui
            gui.Parent=p
        end
    end
end

local function boundary(model,origin,id)
    local at=F(origin)
    local foundation=block(model,"Court foundation",at*F(0,-1,0),V(464,2,304),borders[id])
    foundation.CanCollide,foundation.CanQuery=true,true
    for _,s in {-1,1} do
        for dir=0,1 do
            local side=dir==1
            local along=if side then 150 else 230
            local extent=if side then 230 else 150
            local frame=at*R(0,dir*pi/2+(s<0 and pi or 0),0)*F(0,0,extent)
            block(model,"Outside",frame*F(0,-.12,4.5),V(2*along+(side and 0 or 18),.53,9),borders[id],Enum.Material.Slate)
            block(model,"Edge reveal",frame*F(0,.155,0),V(2*along+(side and -1.6 or 1.6),.04,1.6),rgb(32,45,67))
            block(model,"Court edge",frame*F(0,.15,0),V(2*along+(side and 0 or .45),.29,.45),rgb(255,148,59),Enum.Material.Neon)
            -- The inset chevrons indicate the safe direction from the fall apron.
            local n=math.floor((along-8)/24)
            for i=-n,n do
                for _,k in {-1,1} do
                    block(model,"Edge inlay",frame*F(24*i+k*.97,.18,4)*R(0,-k*.83,0),
                        V(2.92,.05,.63),rgb(238,185,116))
                end
            end
        end
    end
end

local function cover(model,origin,id,boxes,bank)
    for index,c in boxes do
        local base=origin+V(c.x,0,c.z)
        local group=Instance.new("Model")
        group.Name="Rampart "..index
        group:SetAttribute("DuelCover",index)
        local collider=block(group,"Cover",F(base+V(0,c.h*.5,0)),V(c.w,c.h,c.d),borders[id])
        collider.Transparency=1
        collider.CanCollide,collider.CanQuery=true,true
        -- Keep the same exact rectangular footprint for trace and crack tests.
        -- The relief is always inside it. Breaking the parent removes every piece.
        local tall=c.h>=7
        local scale=V((c.w-.018)/10,c.h/(if tall then 12 else 4),(c.d-.018)/10)
        bank:place(names[id]..(if tall then "Tall" else "Low"),group,base,scale,true)
        if tall then
            -- Stretch the stonework only. Fit each opposing medallion pair
            -- to the shorter side of its own face, including tall columns.
            for flip=0,1 do
                local wide=(if flip==0 then c.w else c.d)-.018
                local deep=(if flip==0 then c.d else c.w)-.018
                local fit=math.min(wide/10,c.h/12)
                local at=base+V(0,c.h*.5-6*fit,0)
                bank:place(names[id].."Crest",group,at,V(fit,fit,deep/10),true,nil,R(0,flip*pi*.5,0))
            end
        end
        local shade=block(group,"Contact shade",F(base+V(0,.05,0)),V(c.w+.58,.012,c.d+.58),rgb(30,25,48))
        shade.Transparency=.64
        for _,item in group:GetChildren() do
            item:SetAttribute("DuelCover",index)
            if item:IsA("MeshPart") then
                -- Reuse DuelImpactCourt's existing color change on a confirmed hit.
                item.Name=if item.Material==Enum.Material.Neon then "Glyph" else "Gold ribbon"
            end
        end
        group.Parent=model
    end
end

local function motes(vista,origin,id)
    local points={}
    local count=28
    for i=1,count do
        local phase=i*2.39996
        local side=if i%2==0 then 1 else -1
        local x=(if i%4<2 then 1 else -1)*(63+162*math.abs(math.cos(phase)))
        local z=side*(104+47*math.abs(math.sin(phase)))
        local p=block(vista,"Drift",F(origin+V(x,20,z)),
            if id==2 then V(1.27,.26,.71) else V(.28,.81,.28),
            highlights[id],if id==2 then Enum.Material.SmoothPlastic else Enum.Material.Neon)
        if id==2 then p.Shape=Enum.PartType.Ball end
        table.insert(points,{p=p,phase=phase,origin=origin+V(x,0,z)})
    end
    return points
end

local function animate(scene,steps,points,id,record,quiet)
    local elapsed,acc,rotation=0,0,0
    local function tick(t)
        if record.horizon then record.horizon(t) end
        for _,s in steps do
            local a=(if s.motion=="bob" then t else rotation)*s.speed
            local turn
            if s.motion=="spinX" then turn=R(a,0,0)
            elseif s.motion=="spinY" then turn=R(0,a,0)
            elseif s.motion=="spinZ" then turn=R(0,0,a)
            else turn=F(0,s.amp*math.sin(a),0) end
            s.object.CFrame=s.pivot*turn*s.offset
        end
        for _,m in points do
            local a=m.phase
            local cycle=(a+t*(.052+.01*math.sin(a)))%1
            local y=5+cycle*42
            if id==2 then y=54-y end
            m.p.Transparency=.08+.92*math.max(0,1-math.min(cycle,1-cycle)*7)
            m.p.CFrame=F(m.origin+V(9*math.sin(t*.43+a),y,7*math.cos(t*.31+2*a)))*R(t*.92,a+t,a+math.sin(t))
        end
    end
    tick(0)
    local link=Run.Heartbeat:Connect(function(dt)
        if quiet() then return end
        acc+=dt
        if acc<1/30 then return end
        record.burst=math.max(0,record.burst-acc)
        rotation+=acc*(1+record.burst*record.burst*1.46)
        elapsed+=acc
        acc=0
        tick(elapsed)
    end)
    scene.Destroying:Once(function() link:Disconnect() end)
end

local function build(scene,origin,id,boxes,quiet)
    local started=os.clock()
    local bank=MeshBank.new()
    local model=Instance.new("Model")
    model.Name="Frostbound Court"
    model:SetAttribute("CourtHalfExtent",V(230,0,150))
    model:SetAttribute("ArenaEdition",5)
    local steps={}
    local ok,err=pcall(function()
        local name=names[id]
        bank:read(name.."Props")
        bank:read("Potions")
        bank:read(name.."Stage")
        boundary(model,origin,id)
        bank:pave(model,origin,pavers[id])
        bank:place(name.."Floor",model,origin,Vector3.one,false)
        cover(model,origin,id,boxes,bank)
        local vista=Instance.new("Model")
        vista.Name="Far court"
        vista.Parent=model
        bank:place("stage",vista,origin,Vector3.one,false,steps)
        backdrop(vista,origin,id,bank)
        local points=motes(vista,origin,id)
        local horizon=require(script.Parent.ArenaHorizon).mount(vista,origin,id,bank)
        if not scene.Parent then error("Arena scene was closed") end
        model:SetAttribute("ArenaUniqueTriangles",bank.triangles)
        model:SetAttribute("ArenaInstanceTriangles",bank.placed)
        model:SetAttribute("ArenaBuildMs",math.round((os.clock()-started)*1000))
        model:SetAttribute("ArenaMotionParts",#steps+#points)
        model:SetAttribute("ArenaFullDetail",true)
        bank:releaseTemplates()
        local record={bank=bank,burst=0,horizon=horizon}
        active[scene]=record
        animate(scene,steps,points,id,record,quiet)
        model.Destroying:Once(function()
            if active[scene]==record then active[scene]=nil end
            bank:clear()
        end)
        model.Parent=scene
    end)
    if not ok then
        model:Destroy()
        bank:clear()
        error(err)
    end
    return model
end
-- An arena either mounts at the authored quality or exits without an arena.
-- Retry only after every partial part, image and mesh has been released.
function Art.mount(scene,origin,id,boxes,quiet)
    local ok,result=pcall(build,scene,origin,id,boxes,quiet)
    if ok then return result end
    warn("Hero Duel | retrying full arena",result)
    task.wait(.36)
    assert(scene.Parent,"The arena was closed")
    return build(scene,origin,id,boxes,quiet)
end

function Art.flask(group,frame,kind,color)
    local record=active[group.Parent]
    local name=flasks[kind]
    if not record or not name then return false end
    local bank=record.bank
    bank:place(name,group,frame.Position,Vector3.one,false)
    local holder=group:FindFirstChild(name)
    if holder then
        local rim=Instance.new("PointLight")
        rim.Color=color
        rim.Range=6
        rim.Brightness=.66
        rim.Parent=holder
    end
    return true
end

function Art.resonate(scene,origin,id,color)
    local record=active[scene]
    if not record then return end
    record.burst=1.85
    require(script.Parent.ArenaChoreography).pickup(scene,origin,id,color)
end
return Art
