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
