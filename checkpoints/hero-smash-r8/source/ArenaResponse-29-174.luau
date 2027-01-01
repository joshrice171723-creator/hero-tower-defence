-- Cosmetic arena reactions. No touch events or changes to the simulation.
local FX={}
local Map=require(game.ReplicatedStorage.Shared.DuelMap)
local Tween=game:GetService("TweenService")
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local C,M,S=Color3.fromRGB,Enum.Material,Enum.PartType
local gold,pale=C(223,156,54),C(255,237,177)
local theme={C(255,190,61),C(255,145,184),C(109,226,255)}
local function part(parent,name,f,size,col,mat,shape,alpha)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
    p.Shape=shape or S.Block
    p.Size=size
    p.CFrame=f
    p.Color=col
    p.Material=mat or M.SmoothPlastic
    p.Transparency=alpha or 0
    p.Parent=parent
    return p
end

function FX.flask(group,f,kind,col)
    group.Name="Elixir_"..kind
    require(script.Parent.ArenaPresentation).flask(group,f,kind,col)
end

local function burst(scene,id,at,n,rise,col)
    if not scene or not scene.Parent then return end
    if Input.TouchEnabled then n=math.ceil(n*.55) end
    for i=1,n do
        local a=i*2.4
        local f=F(at)*R(0,a,0)*F(0,.24,-1.5)
        local sz=if id==2 then V(.42,.12,.67) elseif id==3 then V(.27,.42,.27) else V(.13,.7,.13)
        local p=part(scene,"Court spark",f,sz,col or theme[id] or gold,id==2 and M.SmoothPlastic or M.Neon,id==2 and S.Ball or S.Block)
        local t=.48+rise*.04+.07*(i%4)
        local endPose=f*F(0,rise*(.52+.15*(i%4)),-1.9-rise*.21)*R(1,a,2)
        Tween:Create(p,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=endPose,Transparency=1}):Play()
        game:GetService("Debris"):AddItem(p,t+.05)
    end
end

function FX.signal(scene,state,e,colors,quiet)
    if quiet or not scene or not e.pos or not state then return end
    local id=state.arenaId or 1
    if e.kind=="dash" and e.first then
        burst(scene,id,Map.offset+e.pos,8,2.3)
    elseif e.cover and e.target and state.broken and state.broken[e.cover] then
        burst(scene,id,Map.offset+e.target,9,3.6)
    elseif colors[e.kind] then
        local pos=Map.offset+e.pos
        burst(scene,id,pos,15,4,colors[e.kind])
        require(script.Parent.ArenaPresentation).resonate(scene,Map.offset,id,colors[e.kind])
    end
end
-- Drive practice presentation from the existing staging handshake. Never delay a versus clock.
function FX.start(host,quiet)
    local shot={start=os.clock(),skip=quiet}
    if quiet then return shot end
    local button=Instance.new("TextButton")
    button.Name="SkipShot"
    button.AnchorPoint=Vector2.new(.5,1)
    button.Position=UDim2.fromScale(.5,.8)
    button.Size=UDim2.fromOffset(112,44)
    button.BackgroundColor3=C(18,23,47)
    button.BackgroundTransparency=.16
    button.Font=Enum.Font.GothamBold
    button.TextSize=14
    button.TextColor3=pale
    button.Text="Skip  ›"
    button.ZIndex=220
    Instance.new("UICorner",button)
    button.Parent=host
    local function skip()
        shot.skip=true
        button:Destroy()
    end
    button.Activated:Connect(skip)
    local conn=Input.InputBegan:Connect(function(i)
        if i.KeyCode==Enum.KeyCode.ButtonA and not Input:GetFocusedTextBox() then skip() end
    end)
    button.Destroying:Connect(function() conn:Disconnect() end)
    shot.control=button
    return shot
end

function FX.ready(shot)
    return not shot or shot.skip or os.clock()-shot.start>=2.8
end

function FX.open(camera,shot,s)
    local h=s.fighters[s.slot]
    if not h then return end
    local t=if shot.skip then 1 else math.clamp((os.clock()-shot.start)/2.8,0,1)
    t=t*t*(3-2*t)
    local sign=s.side==1 and 1 or -1
    local pivot=h.pos+V(0,3,0)
    local angle=1.48*(1-t)
    local radius=14.5+9*(1-t)
    local arm=V(-sign*math.cos(angle)*radius,4.2+8*(1-t),sign*(math.sin(angle)*radius-2.5))
    local eye=pivot+arm*Map.cameraFraction(pivot,arm,s.broken)
    local point=pivot+V(sign*(5+7*(1-t)),.45,0)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(Map.offset+eye,Map.offset+point)
    camera.Focus=F(Map.offset+point)
end

function FX.finale(host,scene,win)
    if not win or not scene or not win.model:IsDescendantOf(scene) then return end
    local camera=workspace.CurrentCamera
    local saved,focus=camera.CFrame,camera.Focus
    local control=FX.start(host.Parent,false)
    if win.circuit then control.control.Visible=false control.circuit=true end
    host.Visible=false
    local center=win.pos+V(0,2.65,0)
    local stop=require(script.Parent.ArenaChoreography).victory(scene,Map.offset,win.id,win)
    local conn
    conn=Run.RenderStepped:Connect(function()
        local t=(os.clock()-control.start)/2.65
        if win.circuit then t=math.min(1,t*.265) end
        if t>=1 or (control.skip and not win.circuit) or not host.Parent or not scene.Parent then
            conn:Disconnect()
            if stop then stop() end
            control.control:Destroy()
            if host.Parent then
                host.Visible=true
                camera.CFrame,camera.Focus=saved,focus
            end
            return
        end
        local angle=win.yaw+.62-.98*t
        local dir=R(0,angle,0).LookVector
        local arm=dir*(13-3*t)+V(3*dir.Z,2.3-2*t,-3*dir.X)
        local distance=Map.cameraFraction(center,arm,win.broken)
        if distance<.55 then
            arm=V(0,9,0)+dir*6
            distance=Map.cameraFraction(center,arm,win.broken)
        end
        local at=Map.offset+center
        camera.CFrame=CFrame.lookAt(at+arm*distance,at)
        camera.Focus=F(at)
    end)
end
return FX
