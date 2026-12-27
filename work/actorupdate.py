from pathlib import Path
p=Path('work/DuelClient.luau')
s=p.read_text()
a=s.index('local function spawnHero')
b=s.index('local function updateDrops')
s=s[:a]+'''local Pilot=require(script.Parent.Pilot)
local FieldArt=require(script.Parent.FieldArt)
local Motion=require(script.Parent.UnitMotion)
local stands={}
local heldAt,zoomBlend,chargeCode=nil,0,nil
local function loadRoster(s)
    local units={}
    for side,t in s.teams do
        for index,h in t.heroes do
            local at=Map.offset+(h.pos or V())
            table.insert(units,{uid=side*10+index,t=side,hero=true,code=h.code,mine=index==t.active,
                x=at.X*16,y=-at.Z*16})
        end
    end
    Pilot.observe({phase="fight",units=units,training=true,self={t=s.side}},Map.offset,stands,{},{})
    Pieces.duelPreviews()
end
local function spawnHero(side,h)
    local old=actors[side]
    local m,view,rig,size,center,detail=Pieces.preview(screen,h.code,side,false,true)
    if not m then return end
    m.Parent=scene view:Destroy()
    if old then old.model:Destroy() end
    local at=F(Map.offset+h.pos)
    local motion=Motion.stand({code=h.code,t=side,modelX=side*16,modelY=0},rig,at)
    if motion then motion.m=m motion.stand=false motion.strike=h.strike end
    local a={model=m,code=h.code,pos=h.pos,rig=rig,base=size.Y*.5-center.Y,detail=detail,motion=motion,
        birth=os.clock(),yaw=side==1 and -math.pi/2 or math.pi/2}
    actors[side]=a
    if old and old.code==h.code then a.birth=old.birth a.pos=old.pos
    else shift(Map.offset+h.pos,side==1 and gold or ice) end
end
local function renderHero(side,h,dt,now)
    local a=actors[side]
    if not a then return end
    if a.sample~=h then
        a.start=a.pos a.sample=h a.since=now
        if (h.pos-a.pos).Magnitude>13 then a.start=h.pos end
    end
    a.pos=a.start:Lerp(h.pos,math.min(1,(now-a.since+dt)/.1))
    local dir=side==state.side and aim or h.facing
    if dir and dir.Magnitude>.01 then
        local turn=math.atan2(-dir.X,-dir.Z)-a.yaw
        a.yaw+=math.atan2(math.sin(turn),math.cos(turn))*(1-math.exp(-24*dt))
    end
    local intro=math.max(0,1-(now-a.birth)/.36)
    local base=F(Map.offset+a.pos+V(0,a.base+intro*1.2,0))*R(0,a.yaw+intro^2*math.pi*2,0)
    local r=a.motion
    if not r then a.model:PivotTo(base) return end
    if r.strike~=h.strike then r.strike=h.strike Motion.duelStrike(r,now) end
    r.from=r.now r.to=base r.runTarget=1 r.motionActive=true
    local body=Motion.advance(r,now) or base
    if h.charging then r.engage=1 r.wind=.3+.7*h.charging r.drive=0 r.follow=0 end
    a.model:PivotTo(body)
    Motion.pose(r,body)
end
'''+s[b:]
s=s.replace('Map.build(scene)','Map.build(scene,script.Parent)').replace('    touchDir=V()\nend','    touchDir=V() heldAt=nil zoomBlend=0\nend')
s=s.replace('    if phase=="draft" then draft(s)','    if phase=="draft" or phase=="fight" then loadRoster(s) end\n    if phase=="draft" then draft(s)')
s=s.replace('if not actors[i] or actors[i].code~=h.code then','if not actors[i] or actors[i].code~=h.code or (not actors[i].detail and Pilot.fieldReady({code=h.code,t=i,hero=true})) then')
s=s.replace('    if k==keys.B then toggle()', '''    if i.UserInputType==Enum.UserInputType.MouseButton2 and not bagOpen and held(keys.LeftAlt)==0 then
        local t=state.teams[state.side]
        heldAt=os.clock() chargeCode=t.heroes[t.active].code fire=false send("charge")
    elseif k==keys.B then toggle()''')
s=s.replace('and not bagOpen then fire=true end','and not bagOpen and not heldAt and held(keys.LeftAlt)==0 then fire=true send("attack",aim) attack=os.clock() end')
s=s.replace('UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then fire=false end end)','''UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 then fire=false end
    if i.UserInputType==Enum.UserInputType.MouseButton2 and heldAt then
        heldAt=nil
        if phase=="fight" then send(if bagOpen then "cancel" else "release",aim) end
    end
end)
UIS.WindowFocusReleased:Connect(function()
    fire=false
    if heldAt then heldAt=nil send("cancel") end
end)''')
s=s.replace('    if phase~="fight" then return end\n    local s=state','    if phase=="draft" or phase=="fight" then FieldArt.render(os.clock()) end\n    if phase~="fight" then return end\n    local s=state')
s=s.replace('local delta=UIS:GetMouseDelta()', 'local delta=UIS:GetMouseDelta()*(1-.52*zoomBlend)')
s=s.replace('    local basis=R(0,yaw,0)','''    local team=s.teams[s.side]
    local hero=team.heroes[team.active]
    if heldAt and (free or hero.code~=chargeCode or now-heldAt>5.95) then heldAt=nil send("cancel") end
    local charge=heldAt and math.min(1,(now-heldAt)/hero.chargeTime) or 0
    zoomBlend+=((heldAt and not hero.melee and 1 or 0)-zoomBlend)*(1-math.exp(-14*dt))
    local basis=R(0,yaw,0)''')
s=s.replace('camera.FieldOfView=69','camera.FieldOfView=70-33*zoomBlend')
s=s.replace('local opponent=target.heroes[target.active].pos','local opponent=(actors[3-s.side] and actors[3-s.side].pos or target.heroes[target.active].pos)')
s=s.replace('    reticle.TextColor3=Map.clear(origin,opponent) and ice or Color3.new(1,.36,.26)','''    local delta=opponent-origin
    local onTarget=delta.Magnitude<.1 or aim:Dot(delta.Unit)>=math.cos(math.rad(if hero.melee then 28 else 1.6)+math.atan2(2.35,delta.Magnitude))
    local clear=Map.clear(origin,opponent)
    reticle.TextColor3=if charge>=1 then gold elseif onTarget and clear and delta.Magnitude<=hero.range then Color3.fromRGB(255,90,65) else Color3.new(1,1,1)
    reticle.TextSize=if heldAt then 21 else 28
    buttons.power.Visible=heldAt~=nil
    if heldAt then buttons.power.Text=(hero.melee and "SWING  " or "SCOPE  ")..math.floor(charge*100).."%" end''')
s=s.replace('    reticle.AnchorPoint=', '''    buttons.power=text(screen,"",0,0,132,24,gold)
    buttons.power.Position=UDim2.new(.5,-66,.5,20) buttons.power.Visible=false
    reticle.AnchorPoint=''')
p.write_text(s)
