if name=='DuelServer':
 change('d.pace=1.22','d.pace=(C.units.efon.speed/16)*scale/math.max(1,d.speed or 300)')
if name=='DuelClient':
 change('local firstPerson=false','''local firstPerson=false
local viewChoice={}
local currentCode,boom,lastDir=nil,1,Vector3.zero''')
 after('local function battle()','\n    currentCode=nil boom=1 lastDir=Vector3.zero')
 change('    local eye=mine.pos+V(0,if firstPerson then 4.7 else 3.6,0)','''    if currentCode~=hero.code then
        currentCode=hero.code
        firstPerson=viewChoice[currentCode]==true
        boom=1
    end
    viewChoice[currentCode]=firstPerson
    local eye=mine.pos+V(0,if firstPerson then 4.7 else 3.85,0)''')
 change('look:VectorToWorldSpace(V(3.35,1.85,12.6))','look:VectorToWorldSpace(if hero.melee then V(4.25,3.2,15.4) else V(3.5,2.1,11.6))')
 change('    local from=eye+arm*zoom','''    -- Snap inward for cover. Ease back out to avoid a hard cut.
    boom=math.min(zoom,boom+(zoom-boom)*(1-math.exp(-13*dt)))
    local from=eye+arm*boom''')
 change('camera.FieldOfView=70-33*zoomBlend','camera.FieldOfView=(if firstPerson then 78 elseif hero.melee then 76 else 72)-33*zoomBlend')
 change('local free=bagOpen or UIS.TouchEnabled or','local free=bagOpen or (UIS.TouchEnabled and not UIS.MouseEnabled) or')
 change('    if now-lastMove>.09 then','    do')
 change('        send("move",dir.X,dir.Z) lastMove=now','''        if (dir-lastDir).Magnitude>.08 or now-lastMove>.085 then
            send("move",dir.X,dir.Z)
            lastDir=dir lastMove=now
        end''')
 after('UIS.WindowFocusReleased:Connect(function()','\n    if phase=="fight" then send("move",0,0) lastDir=V() end')
if name=='DuelMap':
 change('part("North star",face*CF(0,0,.24)*rot(0,0,pi/4),r*.5,r*.5,.1,trim,M.Metal)','''local lightColor=x<0 and Color3.fromRGB(255,174,61) or Color3.fromRGB(116,210,255)
                    local star=part("North star",face*CF(0,0,.24)*rot(0,0,pi/4),r*.5,r*.5,.1,lightColor,M.Neon)
                    if span>=10 and axis==0 then
                        local lamp=Instance.new("PointLight",star)
                        lamp.Brightness=.68 lamp.Range=8 lamp.Color=lightColor
                        for _,sgn in {-1,1} do
                            local mast=face*CF(sgn*(span*.5-1.3),0,.01)
                            part("Vault pilaster",mast,.62,h*.78,.34,basalt,M.Slate)
                            part("Inlaid channel",mast*CF(0,0,.19),.09,h*.66,.05,lightColor,M.Neon)
                            for _,dy in {-1,1} do
                                part("Gilt capital",mast*CF(0,dy*h*.36,.06),.92,.31,.39,trim,M.Metal)
                            end
                        end
                    end''')
if name=='DuelClient':
 change('local function clear()','local function clear(holdArena)')
 change('        scene:Destroy() scene=nil','''        if holdArena then
            local camera=workspace.CurrentCamera
            camera.CameraType=Enum.CameraType.Scriptable
            camera.CFrame=CFrame.lookAt(Map.offset+V(-58,37,54),Map.offset+V(0,4,0))
            camera.Focus=F(Map.offset+V(0,4,0))
        else
            scene:Destroy() scene=nil
        end''')
 change('        clear()\n        phase=nextPhase','        clear(nextPhase=="ended" and phase=="fight")\n        phase=nextPhase')

if name=='DuelClient':
 change('''    if mine.firstPerson~=conceal then
        mine.firstPerson=conceal
        for _,p in mine.model:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier=conceal and 1 or 0 end end
    end
''','')
 after('    local from=eye+arm*boom','''
    -- Fade only our silhouette when it crosses a clear sightline to a nearby rival.
    local fade=conceal and 1 or 0
    if not conceal then
        local chest=mine.pos+V(0,2.8,0)
        local radius=mine.selfFade==.78 and 2.35 or 2.05
        for i,h in s.fighters do
            if h.side==s.side or h.out or not actors[i] then continue end
            local point=actors[i].pos+V(0,2.8,0)
            local ray=point-from
            if (point-chest).Magnitude>14 or ray:Dot(look.LookVector)<=0 then continue end
            local t=(chest-from):Dot(ray)/ray:Dot(ray)
            if t<=0 or t>=1 or (from+ray*t-chest).Magnitude>radius then continue end
            if Map.clear(from,point,s.broken) and Map.clear(chest,point,s.broken) then
                fade=.78
                break
            end
        end
    end
    if mine.selfFade~=fade then
        mine.selfFade=fade
        for _,part in mine.model:GetDescendants() do
            if part:IsA("BasePart") then part.LocalTransparencyModifier=fade end
        end
    end''')

# Duel combat cues. The server classifies feedback without modifying damage.
if name=='DuelServer':
 change('b.guardFlash=true','''b.guardFlash=true
                    b.returnTarget,b.returnUntil=a,E.time+1.55''')
 change('if #m.fx<40 then table.insert(m.fx,{kind="contact",source=a.duelSlot,','''local counter=a.returnTarget==b and E.time<=a.returnUntil and a.inDuel and n>0
        if counter then a.returnTarget=nil end
        if #m.fx<40 then table.insert(m.fx,{kind="contact",counter=counter,source=a.duelSlot,''')
if name=='DuelClient':
 change('local function effect(e)', '''local function bladeArc(start,finish,color)
    local d=finish-start
    local dir=V(d.X,0,d.Z)
    if dir.Magnitude<.05 then return end
    local pivot=CFrame.lookAt(start,start+dir)*R(0,0,.34)
    local radius=math.clamp(dir.Magnitude,2.6,6)
    local tween=game:GetService("TweenService")
    -- A curved, tapered edge with a wider translucent wake.
    for layer=1,2 do
        local function point(i)
            return (pivot*R(0,1.08-i*.18,0)*F(0,0,-radius+(layer-1)*.26)).Position
        end
        for i=1,12 do
            local a,b=point(i-1),point(i)
            local width=.04+math.sin((i-.5)*math.pi/12)*.15
            local p=gem(scene,V(width*layer,width*layer,(a-b).Magnitude+.045),
                layer==1 and color:Lerp(Color3.new(1,1,1),.64) or color,
                CFrame.lookAt((a+b)/2,b),Enum.PartType.Block)
            p.Name="BladeSweep"
            p.Transparency=1
            local delay=i*.007
            tween:Create(p,TweenInfo.new(.025,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,delay),
                {Transparency=layer==1 and .08 or .48}):Play()
            task.delay(delay+.03,function()
                if p.Parent then tween:Create(p,TweenInfo.new(.19),{Transparency=1,Size=V(.02,.02,p.Size.Z)}):Play() end
            end)
            game.Debris:AddItem(p,.34)
        end
    end
end
local function contactDust(target,c)
    local ground=Map.ground(target,state.broken)
    if math.abs(target.Y-ground.Y)>1.7 then return end
    local center=F(Map.offset+ground+V(0,.12,0))
    for i=1,9 do
        local axis=center*R(0,i*math.pi*2/9,0)
        local p=gem(scene,V(.16,.09,.9),c,axis*F(0,0,-.85),Enum.PartType.Block)
        p.Transparency=.25
        game:GetService("TweenService"):Create(p,TweenInfo.new(.26),{
            CFrame=axis*F(0,.03,-2.8-i%3*.29),Size=V(.04,.04,.24),Transparency=1}):Play()
        game.Debris:AddItem(p,.3)
    end
end
-- Brief lens-edge response. Never rotate the camera or move the crosshair.
local function lensCue(c)
    if game:GetService("GuiService").ReducedMotionEnabled then return end
    for i=0,1 do
        local edge=Instance.new("Frame")
        edge.BorderSizePixel=0 edge.BackgroundColor3=c edge.BackgroundTransparency=.78
        edge.Size=UDim2.fromScale(.05,1) edge.Position=UDim2.fromScale(.95*i,0)
        local gradient=Instance.new("UIGradient",edge)
        gradient.Rotation=i*180 gradient.Transparency=NumberSequence.new(0,1)
        edge.Parent=screen
        game:GetService("TweenService"):Create(edge,TweenInfo.new(.18),{BackgroundTransparency=1}):Play()
        game.Debris:AddItem(edge,.2)
    end
end
local function effect(e)''')
 change('buttons.combo.Text="BLOCKED"','lensCue(ice)\n            buttons.combo.Text="BLOCKED  /  STRIKE BACK"')
 change('local hit=e.kind=="blocked"', 'local hit=e.kind=="blocked"\n        if e.source==state.slot then heldAt=nil chargeCode=nil end')
 change('local c=e.critical and gold or Color3.fromRGB(255,232,182)','''local c=(e.critical or e.counter) and gold or Color3.fromRGB(255,232,182)
        contactDust(e.target,c)
        if e.source==state.slot then lensCue(c) end''')
 change('or e.chain.." HIT"', 'or e.counter and "COUNTER HIT" or e.chain.." HIT"')
 change('    local start=Map.offset+e.pos+V(0,3,0)','''    if e.kind=="melee" then
        -- Preserve distinct horizontal positions even when both heroes are within four studs.
        local function raised(point)
            local height,best=0,4
            for _,actor in actors do
                local distance=(V(actor.pos.X,0,actor.pos.Z)-point).Magnitude
                if distance<best then height,best=actor.pos.Y,distance end
            end
            return Map.offset+point+V(0,height+2.7,0)
        end
        bladeArc(raised(e.pos),raised(e.target),e.side==1 and gold or ice)
        return
    end
    local start=Map.offset+e.pos+V(0,3,0)''')
