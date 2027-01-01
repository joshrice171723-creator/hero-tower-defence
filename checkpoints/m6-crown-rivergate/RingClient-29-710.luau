-- Local presentation and controls for the three-stock private game.
return function(series)
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Lights=game:GetService("Lighting")
local Player=Players.LocalPlayer
local Client=script.Parent
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("RingCommon")
local Remote=Shared:WaitForChild("RingEvent")
local Stage=require(Shared:WaitForChild("RingStage"))
local Roster=require(Shared:WaitForChild("RingRoster"))
local Kits=require(Shared:WaitForChild("RingKits"))
local Engine=require(Shared:WaitForChild("RingEngine"))(Stage,Kits)
local Skills=require(Client:WaitForChild("RingSkills"))
local Firing=require(Client:WaitForChild("RingFiring"))
local SilkEffects=require(Client:WaitForChild("SilkEffects"))
local RosterEffects=require(Client:WaitForChild("RosterEffects"))
local HUD=require(Client:WaitForChild("RingHUD"))
local Input=require(Client:WaitForChild("RingInput"))
local Cast=require(Client:WaitForChild("RingCast"))
local View=require(Client:WaitForChild("RingView"))
local FX=require(Client:WaitForChild("RingFX"))
local model=Instance.new("Model")
model.Name="Ringout heroes"
model.Parent=workspace
local auras=require(Client.Parent:WaitForChild("AuraArt")).arena(model,"Ring")
Lights.Ambient=Color3.fromRGB(159,151,175)
Lights.OutdoorAmbient=Color3.fromRGB(164,155,176)
Lights.Brightness=2.3
Lights.ClockTime=14.4
Lights.GlobalShadows=false
local function find(code)
    for i,t in Roster do if t.code==code then return i end end
    error("Missing fighter "..code)
end
local choices={find("UC28"),find("EC29")}
script:SetAttribute("Choice1",Roster[choices[1]].code)
script:SetAttribute("Choice2",Roster[choices[2]].code)
local stage=series.stage
local idle=false
local silk,rosterFX,landing
local paired=false
local view,fx,nowState,prior,renderState,storedNames
local interpolated
local actors={}
-- Solo training receives a validated, temporary preview selection.
-- All ordinary matches default to the original Vesper appearance.
local wardrobePreview=series.training==true and series.vesperVariant=="smash"
local key,seat,solo
local startTime,accepted,seen,lastDraw,choosing=0,0,0,0,0
local countDuration,countIntro,countDeadline=3,true,nil
local phase="boot"
local order=0
local busy=false
local closed=false
local command,renderMenu
local toast,toastUntil="",0
local function state(name)
    phase=name
    if (name=="victory" or name=="result") and series.onResults then series.onResults() end
    script:SetAttribute("Phase",name)
    script:SetAttribute("StageId",stage)
end
local function send(u)
    if phase=="fight" and key then Remote:FireServer("input",key,u) end
end
local hud=HUD.new(function(...) command(...) end)
local lessonLabel,lessonStep,lessonDevice
local coachingDismissed=false
local showcaseLabel,showcaseStamp
if series.showcase then
    showcaseLabel=Instance.new("TextLabel")
    showcaseLabel.Name="ShowcaseMoveStatus"
    showcaseLabel.AnchorPoint=Vector2.new(.5,0)
    showcaseLabel.Position=UDim2.fromScale(.5,.19)
    showcaseLabel.Size=UDim2.new(.76,0,0,38)
    showcaseLabel.BackgroundColor3=Color3.fromRGB(15,22,37)
    showcaseLabel.BackgroundTransparency=.12
    showcaseLabel.TextColor3=Color3.fromRGB(255,231,167)
    showcaseLabel.Font=Enum.Font.GothamBold
    showcaseLabel.TextScaled=true
    showcaseLabel.TextWrapped=true
    showcaseLabel.BorderSizePixel=0
    showcaseLabel.Active=false
    showcaseLabel.ZIndex=7
    showcaseLabel.Text="WATCH MOVES · Preparing"
    local limit=Instance.new("UISizeConstraint",showcaseLabel)
    limit.MaxSize=Vector2.new(500,38)
    Instance.new("UICorner",showcaseLabel).CornerRadius=UDim.new(0,7)
    Instance.new("UITextSizeConstraint",showcaseLabel).MaxTextSize=17
    showcaseLabel.Parent=hud.gui
end
local function updateShowcase(progress)
    if not showcaseLabel or type(progress)~="table" then return end
    local stamp=tostring(progress.index)..":"..tostring(progress.status)
    if stamp==showcaseStamp then return end
    showcaseStamp=stamp
    local status=({ready="Ready",playing="Demonstrating",demonstrated="Move confirmed",unavailable="Unavailable in this situation",complete="Showcase complete"})[progress.status]
    if not status then return end
    showcaseLabel.Text=string.format("%s/%s · %s · %s",tostring(progress.index or 0),tostring(progress.total or 0),tostring(progress.label or "Watch Moves"),status)
end
if series.lesson or series.onboarding or series.scenario then
    lessonLabel=Instance.new(if series.onboarding then "TextButton" else "TextLabel")
    lessonLabel.Name="SmashLesson"
    lessonLabel.AnchorPoint=Vector2.new(.5,.5)
    lessonLabel.Position=UDim2.fromScale(.5,.22)
    lessonLabel.Size=UDim2.new(.70,0,0,32)
    lessonLabel.BackgroundColor3=Color3.fromRGB(15,22,37)
    lessonLabel.BackgroundTransparency=.12
    lessonLabel.TextColor3=Color3.fromRGB(255,231,167)
    lessonLabel.Font=Enum.Font.GothamBold
    lessonLabel.TextScaled=true
    lessonLabel.TextWrapped=true
    lessonLabel.BorderSizePixel=0
    lessonLabel.Active=series.onboarding==true
    local widthLimit=Instance.new("UISizeConstraint",lessonLabel)
    widthLimit.MaxSize=Vector2.new(440,32)
    lessonLabel.Visible=false
    lessonLabel.ZIndex=6
    Instance.new("UICorner",lessonLabel).CornerRadius=UDim.new(0,7)
    local fit=Instance.new("UITextSizeConstraint",lessonLabel)
    fit.MaxTextSize=19
    lessonLabel.Parent=hud.roundUI
    if series.onboarding then
        lessonLabel.AutoButtonColor=false
        lessonLabel.Activated:Connect(function()
            coachingDismissed=true
            lessonLabel.Visible=false
        end)
    end
end
local function showLesson(step)
    if coachingDismissed or not lessonLabel or not step then return end
    if step==0 then lessonLabel.Visible=false return end
    local device=game:GetService("UserInputService").PreferredInput
    if lessonStep==step and lessonDevice==device and lessonLabel.Visible then return end
    lessonStep,lessonDevice=step,device
    local jump=if device==Enum.PreferredInput.Touch then "Jump" elseif device==Enum.PreferredInput.Gamepad then "A" else "Space"
    local recover=if device==Enum.PreferredInput.Touch then "Rise" elseif device==Enum.PreferredInput.Gamepad then "B" else "Q"
    local cues={
        "JUMP: "..jump,
        "RECOVER: steer inward. Jump again or "..recover..".",
        "RINGOUT: build damage. Launch your rival off the edge.",
    }
    if series.onboarding then
        local attack=if device==Enum.PreferredInput.Touch then "Attack" elseif device==Enum.PreferredInput.Gamepad then "X" else "J / click"
        local heavy=if device==Enum.PreferredInput.Touch then "Heavy" elseif device==Enum.PreferredInput.Gamepad then "Y" else "K / right click"
        cues={"ATTACK: "..attack.." · Your rival starts weakened.",
            "RECOVER: jump again or "..recover..".",
            "RINGOUT: "..heavy.." to launch the rival offstage!"}
    end
    lessonLabel.Text=(cues[step] or "")..(if series.onboarding then " (tap to hide)" else "")
    lessonLabel.Visible=true
end
-- A reserve may need real native art work. Keep the arena visible with a
-- small noninteractive status cue; never open a second full-screen timer.
local reserveCue=Instance.new("TextLabel")
reserveCue.Name="ReserveLoading"
reserveCue.AnchorPoint=Vector2.new(.5,.5)
reserveCue.Position=UDim2.fromScale(.5,.19)
reserveCue.Size=UDim2.new(.66,0,0,34)
reserveCue.BackgroundColor3=Color3.fromRGB(15,22,37)
reserveCue.BackgroundTransparency=.14
reserveCue.BorderSizePixel=0
reserveCue.Text="PREPARING NEXT FIGHTER"
reserveCue.TextColor3=Color3.fromRGB(255,231,167)
reserveCue.Font=Enum.Font.GothamBold
reserveCue.TextScaled=true
reserveCue.Active=false
reserveCue.Visible=false
reserveCue.ZIndex=7
Instance.new("UICorner",reserveCue).CornerRadius=UDim.new(0,7)
local reserveFit=Instance.new("UITextSizeConstraint",reserveCue)
reserveFit.MaxTextSize=17
local reserveWidth=Instance.new("UISizeConstraint",reserveCue)
reserveWidth.MaxSize=Vector2.new(310,34)
reserveCue.Parent=hud.gui
local gear
local input=Input.new(send,function(k)
    if (series.leavePrompt and series.leavePrompt.panel) or (gear and gear:focused()) then return end
    local n=k.Name
    -- Private local test toggle. It is not a purchase or persisted entitlement.
    -- Default remains original and no combat-time wardrobe changes are allowed.
    if n=="F8" and (phase=="menu" or phase=="result") then
        wardrobePreview=not wardrobePreview
        script:SetAttribute("VesperSmashEditionPreview",wardrobePreview)
        local a=seat and actors[seat]
        if a and a.eclipse then a:setSmashEdition(wardrobePreview) end
        toast=if wardrobePreview then "VESPER: SMASH EDITION PREVIEW" else "VESPER: ORIGINAL"
        toastUntil=os.clock()+2
        return
    end
    if n=="Backspace" or n=="ButtonB" then command("back") end
    if phase=="menu" then
        if n=="KeypadEnter" then command("start")
        elseif n=="Left" or n=="Right" then
            command("stage",if n=="Left" then -1 else 1)
        elseif n=="One" or n=="Two" or n=="Three" or n=="Four" or n=="Five" or n=="Six" or n=="Seven" then
            local i=table.find({"One","Two","Three","Four","Five","Six","Seven"},n)
            if i~=stage then command("stage",i-stage) end
        elseif n=="H" then command("pick",1)
        elseif n=="C" then command("pick",2) end
    elseif phase=="result" and n=="KeypadEnter" then command("again") end
end)
hud:bind(input)
local skills=Skills.new(hud,input)
local settings=Firing.new(hud,input,Engine,Stage)
settings.skills=skills
local ride=require(Client.RescueRide).new(model,Stage)
local function clearFight()
    auras:clear()
    if lessonLabel then lessonLabel.Visible=false end
    reserveCue.Visible=false
    for _,a in actors do if a.eclipse then a:reset() end end
    ride:clear()
    if view then
        view.followState=nil
        view.signal,view.signalUntil=nil,nil
    end
    if gear then gear:clear() end
    input:set(false)
    settings:hide()
    if silk then silk:close() silk=nil end
    if rosterFX then rosterFX:close() rosterFX=nil end
    landing=nil
    if fx then fx:close() fx=nil end
    prior,nowState,renderState,interpolated=nil,nil,nil,nil
    toast,toastUntil="",0
end
local function resetActors()
    for i,a in actors do
        a:destroy()
        actors[i]=nil
    end
end
local function scene(ids,token)
    if closed or order~=token then return end
    local begin=os.clock()
    local warmCodes={Roster[ids[1]].code,Roster[ids[2]].code}
    task.defer(function()
        Cast.warmData(warmCodes,function() return closed or order~=token end)
    end)
    if not view or view.id~=stage then
        if view then view:close() view=nil end
        local pending=(series.obtainRing and series.obtainRing(stage)) or View.new(stage)
        -- Texture and mesh allocation may yield across an exit or remount.
        if closed or order~=token then pending:close() return end
        view=pending
    end
    script:SetAttribute("StagePrepMs",math.round(1000*(os.clock()-begin)))
    local actorStart=os.clock()
    view:bindHUD(hud)
    View.camera(1,0,0,view)
    -- Drop all obsolete costumes before reserving either replacement.
    for i=1,2 do
        if actors[i] and actors[i].code~=Roster[ids[i]].code then
            actors[i]:destroy()
            actors[i]=nil
        end
    end
    for i=1,2 do
        if not actors[i] then
            local pending=Cast.new(model,Roster[ids[i]].code,i,i==seat,i==seat and wardrobePreview)
            if closed or order~=token then pending:destroy() return end
            if pending.simple and not pending.eclipse then
                pending:destroy()
                error("Full fighter mesh unavailable: "..Roster[ids[i]].code)
            end
            actors[i]=pending
        end
        if actors[i].eclipse then
            actors[i].world.priority=i==seat
            actors[i]:setSmashEdition(i==seat and wardrobePreview)
        end
    end
    script:SetAttribute("HeroPrepMs",math.round(1000*(os.clock()-actorStart)))
    view.model:SetAttribute("LastPrepMs",math.round(1000*(os.clock()-begin)))
end
local function stand(id,ids)
    local s=Engine.new(id,{Roster[ids[1]].code,Roster[ids[2]].code})
    for _,p in s.players do
        local best=math.huge
        local at
        for _,r in Stage.sample(id,0,s.ringMap) do
            if r.b>r.a and (not r.gravity or r.gravity==(p.gravity or 1)) and p.x>=r.a and p.x<=r.b then
                local y=r.c+(r.d-r.c)*(p.x-r.a)/(r.b-r.a)
                if math.abs(p.y-y)<best then
                    best=math.abs(p.y-y)
                    at={id=r.id,y=y}
                end
            end
        end
        if at then p.y,p.ground=at.y,at.id end
        p.action="idle"
    end
    return s
end
-- All pose libraries author their characters upright and solve the boots
-- at the sole. Rotate the finished rig about that same point on a ceiling.
-- Restore the authored pose before the next draw, including hit-stop frames.
local function drawActor(a,p,dt,clock,matchTime)
    a.auraTurn=0
    if a.unflipped then
        a.model:PivotTo(a.unflipped)
        a.unflipped=nil
    end
    if stage~=15 or p.concealed or p.action=="out" then
        a:draw(p,dt,clock,view)
        return
    end
    local inv=p.gravity==-1
    local turn=if inv then 1 else 0
    if p.gateAt and not Gui.ReducedMotionEnabled then
        local age=matchTime-p.gateAt
        if age>.31 and age<.69 then
            local u=(age-.31)/.38
            local blend=u*u*(3-2*u)
            local toCeiling=if age<.5 then not inv else inv
            turn=if toCeiling then blend else 1-blend
        end
    end
    local posed=p
    if inv then
        posed=table.clone(p)
        posed.face=-(p.face or 1)
        posed.vx,posed.vy=-(p.vx or 0),-(p.vy or 0)
        if p.aimX then posed.aimX=-p.aimX end
        if p.aimY then posed.aimY=-p.aimY end
        if p.targetX then posed.targetX=2*p.x-p.targetX end
        if p.targetY then posed.targetY=2*p.y-p.targetY end
        if p.ledgeX then posed.ledgeX=2*p.x-p.ledgeX end
        if p.ledgeY then posed.ledgeY=2*p.y-p.ledgeY end
        if p.edgeLean then posed.edgeLean=-p.edgeLean end
    end
    a:draw(posed,dt,clock,view)
    a.auraTurn=turn
    if turn>0 and a.model.Parent then
        local sole=CFrame.new(p.x,p.y,0)
        a.unflipped=a.model:GetPivot()
        a.model:PivotTo(sole*CFrame.Angles(0,0,math.pi*turn)*sole:Inverse()*a.unflipped)
    end
end

-- Keep local interaction feedback inside the existing clock footprint.
-- The timer wins whenever the rules supply one. Rivals get world feedback only.
local actionLabels={brake="Braked",["return"]="Return",hook="Hooked",release="Release",
    drain="Drained",magma="Lava",ink="Inked",reverse="Reverse",cross="Transit",
    arrive="Landed",flick="Flick",pivot="Pivot",flip="Flip",bumper="Bounce",shove="Shove"}
local function mapAction(e,t)
    if e.x and e.y then
        local color=if e.action=="magma" then Color3.fromRGB(255,98,48) else Color3.fromRGB(255,220,117)
        fx:flash(e.x,e.y,color,6,3.5,Vector3.new(0,2,0),0)
    end
    if e.slot==seat and actionLabels[e.action] then
        view.signal,view.signalUntil=actionLabels[e.action],t+.78
    end
end
local function failure(reason)
    if key then Remote:FireServer("loadFailed",key) key=nil end
    state("error")
    clearFight()
    busy=false
    warn("Ringout | full stage could not load",reason)
    hud:lock("The stage could not load. Return to retry.",true)
end
local function prepare(ids,success,ready,reserve)
    if closed or busy then return end
    busy=true
    order+=1
    local token=order
    clearFight()
    state("loading")
    hud:lock("Preparing "..Stage.names[stage])
    reserveCue.Visible=reserve==true
    task.spawn(function()
        local start=os.clock()
        local ok,err=pcall(scene,ids,token)
        if not ok and order==token then
            warn("Ringout | retrying full quality",err)
            resetActors()
            if view then view:close() view=nil end
            task.wait(.25)
            ok,err=pcall(scene,ids,token)
        end
        if order~=token then busy=false return end
        if not ok then failure(err) return end
        local worked,bad=pcall(function()
            nowState=stand(stage,ids)
            renderState=nowState
            view:draw(0,nowState.ringMap)
            for i,a in actors do drawActor(a,nowState.players[i],1/60,os.clock(),0) end
            -- Vesper's asynchronous native solver can return a compact actor
            -- before its real body and cast layers finish. Never ack that preview.
            local deadline=math.min(start+85,os.clock()+60)
            while not closed and order==token do
                local all=true
                for i,a in actors do
                    if a.eclipse then
                        local loaded,reason=a.api.ringReady(a)
                        if reason then error(reason) end
                        if not loaded then
                            all=false
                            drawActor(a,nowState.players[i],1/60,os.clock(),0)
                        end
                    end
                end
                if all then break end
                if os.clock()>=deadline then error("Native fighter loading timed out") end
                Run.RenderStepped:Wait()
            end
            if closed or order~=token then return end
            success()
            -- Render one complete assembled scene/HUD before the ready receipt.
            Run.RenderStepped:Wait()
            if closed or order~=token then return end
            Run.RenderStepped:Wait()
            if closed or order~=token then return end
            script:SetAttribute("LoadMs",math.round((os.clock()-start)*1000))
            script:SetAttribute("Hero1",Roster[ids[1]].code)
            script:SetAttribute("Hero2",Roster[ids[2]].code)
            busy=false
            if ready then ready() end
        end)
        busy=false
        if not worked and token==order then failure(bad) end
    end)
end
renderMenu=function(message)
    if busy then return end
    key=nil
    prepare(choices,function()
        startTime=os.clock()
        state("menu")
        hud:menu(stage,choices,paired,message,idle)
    end)
end
local function setMessage(msg,duration)
    if type(msg)=="string" and string.upper(msg):match("%f[%a]MISS%f[%A]") then return end
    toast=msg
    toastUntil=os.clock()+duration
end
local gearFocus=false
local function canUseGear()
    local h=nowState and nowState.players[seat]
    return phase=="fight" and key~=nil and not busy and not settings.panel.Visible
        and not (series.leavePrompt and series.leavePrompt.panel)
        and h and h.stocks>0 and h.respawn==0 and not nowState.winner
end
gear=require(Client.Parent.EquipmentTray).new("ring",hud,skills,settings,canUseGear,
    function(slot,seq,code)
        Remote:FireServer("input",key,input:read())
        Remote:FireServer("use",key,slot,seq,code)
    end,
    function(reason)
        if os.clock()>=toastUntil then setMessage(#reason<=14 and reason or "Locked",.42) end
    end,
    function(focused)
        -- Selection owns D-pad and A. Leave both sticks live for aiming.
        if focused then
            gearFocus=input.enabled
            if gearFocus then input.enabled=false end
        elseif gearFocus then
            gearFocus=false
            if phase=="fight" and not (series.leavePrompt and series.leavePrompt.panel) then input.enabled=true end
        end
    end)
hud.settings=settings
hud.items=gear.root
-- Gear use already pauses while the Aim chooser is open. Keep its inactive
-- buttons out of the way, including when a reserve kit arrives mid-choice.
settings.panel:GetPropertyChangedSignal("Visible"):Connect(function()
    if settings.panel.Visible then gear.root.Visible=false else gear:layout() end
end)
gear.root:GetPropertyChangedSignal("Visible"):Connect(function()
    if settings.panel.Visible and gear.root.Visible then gear.root.Visible=false end
end)
local matchResize,matchOrigin
if series.leavePrompt then
    series.leavePrompt.movesCode=function() return skills.profile and skills.profile.code end
    input.leaveButton=series.leavePrompt.button
    local exit=input.leaveButton
    if exit and exit.Parent then
        hud.seriesLeave=exit
        hud.exitOriginal={position=exit.Position,size=exit.Size}
        local function fit() hud:layout() skills:layout() end
        matchResize=exit.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
        matchOrigin=exit.Parent:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
        fit()
    end
    series.leavePrompt.pause=function(open)
        if open then
            gear:blur()
            -- Clear held, queued and drag-release attacks on both sides of the wire.
            input:set(false)
            settings:hide()
            if phase=="fight" then send({manual=true,x=0,y=0,cancelledButton="all"}) end
        elseif phase=="fight" then
            settings:enable()
            input:set(true)
        end
    end
    if series.leavePrompt.panel then series.leavePrompt.pause(true) end
end
local function begin()
    local t=os.clock()
    if busy or t-accepted<.46 then return end
    accepted=t
    clearFight()
    state("request")
    hud:lock(if paired then "Finding a rival" else "Setting the ring",false,true)
    Remote:FireServer("start",stage,choices[1],choices[2],paired or (idle and "idle" or false))
    task.delay(3,function()
        if phase=="request" and t==accepted then
            Remote:FireServer("leave",key)
            renderMenu("No reply from the match. Try again.")
        end
    end)
end
command=function(op,arg)
    if op=="leave" and series.leavePrompt then series.leavePrompt.ask() return end
    if phase=="error" then state("request") series.retry() return end
    if op=="back" or op=="leave" or op=="again" or op=="start" then return end
    if busy then return end
    if op=="stage" and phase=="menu" then
        stage=(stage-1+arg)%(Stage.trainingCount or #Stage.names)+1
        renderMenu()
    elseif op=="mode" and phase=="menu" then
        if idle then idle=false elseif paired then paired=false idle=true else paired=true end
        hud:menu(stage,choices,paired,nil,idle)
    elseif op=="help" and phase=="menu" then
        state("controls")
        hud:showHelp()
    elseif op=="pick" and phase=="menu" and (arg==1 or not paired) then
        state("picker")
        choosing=arg
        hud:selectHero(choosing,choices[choosing])
    elseif op=="select" and phase=="picker" then
        if not Roster[arg] then return end
        choices[choosing]=arg
        script:SetAttribute("Choice"..choosing,Roster[arg].code)
        renderMenu()
    elseif (op=="start" and phase=="menu") or (op=="again" and phase=="result") then
        begin()
    elseif op=="back" and (phase=="controls" or phase=="picker") then
        state("menu")
        hud:menu(stage,choices,paired,nil,idle)
    elseif (op=="leave" or op=="back") and (phase=="count" or phase=="fight" or phase=="waiting" or phase=="result" or phase=="error" or phase=="prepared") then
        Remote:FireServer("leave",key)
        renderMenu()
    end
end
local incoming=Remote.OnClientEvent:Connect(function(op,k,arg,b,c,d,stationary,cursor)
    if op=="waiting" and phase=="request" then
        state("waiting")
        hud:lock("Finding a rival on "..Stage.names[k],true,true)
        return
    end
    if op=="prep" then
        if phase~="request" and phase~="waiting" and phase~="fight" and phase~="count" then return end
        local reserve=phase=="fight" or phase=="count"
        key,stage,storedNames,seat,solo=k,arg,b,c,d
        idle=stationary==true
        prepare(b,function()
            fx=FX.new(model,stage,seat,solo)
            if actors[1].code=="UC28" or actors[2].code=="UC28" then silk=SilkEffects.new(model,actors) end
            if actors[1].code~="UC28" or actors[2].code~="UC28" then
                rosterFX=RosterEffects.new(model,actors)
            end
            hud:round(actors,b,seat,false,false)
            hud:reserves(series.codes,cursor)
            hud.leave.Visible=false
            skills:bind(b,seat,solo,idle)
            skills:draw(nowState)
            settings:bind(seat,skills.profile)
            hud:draw(nowState)
            reserveCue.Visible=false
            hud.pulse.Text="Ready"
        end,function()
            state("prepared")
            Remote:FireServer("ready",key)
            -- Warm the two possible next reserve banks without allocating
            -- either costume. The retained arena and survivor need no reload.
            local upcoming={}
            for i,row in series.codes or {} do
                local nextCode=cursor and cursor[i] and row[cursor[i]+1]
                if nextCode then table.insert(upcoming,nextCode) end
            end
            local token=order
            task.defer(function()
                Cast.warmData(upcoming,function() return closed or order~=token end)
            end)
        end,reserve)
        return
    end
    if key~=k then return end
    if op=="count" then
        if phase~="prepared" or type(arg)~="number" or arg<=0 then return end
        countDuration,countIntro,countDeadline=arg,b==true,if type(c)=="number" then c else nil
        startTime=os.clock()
        state("count")
    elseif op=="frame" then
        local t=os.clock()
        if phase=="count" then
            state("fight")
            hud:input(true)
            if not (series.leavePrompt and series.leavePrompt.panel) then
                settings:enable()
                input:set(true)
            end
            setMessage("GO",.5)
        end
        if phase~="fight" then return end
        prior,nowState,interpolated=nowState,arg,nil
        seen=t
        hud:draw(arg)
        showLesson(arg.coaching or arg.lesson)
        if series.scenario and lessonLabel and arg.objective then
            local o=arg.objective
            local detail=if o.kind=="targets" then "Crystals "..o.targets.."/3" elseif o.kind=="survive" then "Stay on the stage" elseif o.kind=="combo" then "Hits "..o.current.."/"..o.goal elseif o.kind=="traverse" then "Checkpoints "..o.current.."/"..o.goal elseif o.kind=="triplejump" then "Jumps "..o.current.."/3" elseif o.kind=="signature" then o.tip or "Land the required ability" else "Rivals remaining: "..o.rivals
            lessonLabel.Text=o.headline.." · "..detail.." · "..o.remaining.."s"
            lessonLabel.Visible=true
        end
        updateShowcase(arg.showcase)
        skills:draw(arg)
        if arg.winner==nil then
            gear:frame(key,arg.players[seat],arg.items,arg.itemNotice,arg.itemSeq)
            if gear.first and input.leaveButton and gear.first.NextSelectionUp~=input.leaveButton then
                gear.first.NextSelectionUp=input.leaveButton
            end
        else gear:clear() end
        for _,e in arg.events do
            if e.kind=="skyPickup" or e.kind=="skyUse" then
                fx:flash(e.x,e.y+3,Color3.fromRGB(255,216,97),6,4,Vector3.new(0,3,0),0)
                if e.slot==seat and e.kind=="skyPickup" and Engine.skyCatalog[e.item] then
                    setMessage(Engine.skyCatalog[e.item][1].." • HIT use / HEAVY toss",1.5)
                end
                continue
            end
            fx:feedback(e,arg,t)
            hud:combatFeedback(e,arg,t)
            if e.kind=="ringAction" and view.canvas then
                mapAction(e,t)
                continue
            end
            if e.kind=="signature" or e.signature then fx:signature(e) end
            if e.kind=="signature" or e.airCurve then continue end
            local owner=actors[e.slot]
            local eclipse=e.kind=="vesper" or e.code=="Vesp" or (e.code==nil and owner and owner.eclipse)
            if eclipse and owner and owner.eclipse then owner:cast(e,arg.players[e.slot],arg.tick) end
            local handled=if eclipse then false
                elseif silk and e.code=="UC28" then silk:event(e,arg,t)
                elseif rosterFX then rosterFX:event(e,arg,t) else false
            if not handled then fx:event(e) end
            if e.kind=="denied" and e.slot==seat then setMessage(e.reason or "Unavailable",.45) end
            if e.kind=="cast" and owner and not eclipse then owner:cast(e) end
            if e.kind=="revive" then setMessage("Second Dawn",.9) end
            if e.kind=="ko" and e.stocks>0 then
                setMessage(if e.slot==seat then "Ring out" else "Knockout",.75)
            end
        end
        if view.canvas and hud.clock and not arg.remaining then
            if view.signal and t<view.signalUntil then
                hud.clock.Text=view.signal
            elseif stage==15 and not arg.players[seat].concealed then
                hud.clock.Text=if arg.players[seat].gravity==-1 then "Ceiling" else "Street"
            end
        end
        if arg.winner~=nil then
            auras:clear()
            state("victory")
            startTime=t
            prior=nil
            settings:hide()
            input:set(false)
            hud:hideAll()
            if lessonLabel then lessonLabel.Visible=false end
            script:SetAttribute("Outcome",arg.winner)
        end
    elseif op=="closed" then
        key=nil
        if phase=="victory" or phase=="result" then return end
        order+=1
        task.spawn(function()
            while busy and not closed do task.wait(.05) end
            if closed then return end
            renderMenu(arg or "The ring closed.")
        end)
    end
end)
local function blend(t)
    if not prior or phase~="fight" then return nowState end
    local dest=nowState
    local mix=math.clamp((t-seen)/math.clamp(dest.time-prior.time,.016,.065),0,1)
    -- One writable frame per packet. Never change either server snapshot
    -- or carry fields such as visibility and respawn across packet boundaries.
    local s=interpolated
    if not s then
        s=table.clone(dest)
        s.players=table.create(#dest.players)
        for i,p in dest.players do s.players[i]=table.clone(p) end
        interpolated=s
    end
    s.time=prior.time+(dest.time-prior.time)*mix
    for i,p in dest.players do
        local a=prior.players[i]
        local u=s.players[i]
        if not (a.concealed or p.concealed) and a.stocks==p.stocks and a.respawn==0 and p.respawn==0 and math.abs(a.x-p.x)<16 and math.abs(a.y-p.y)<16 then
            u.x=a.x+(p.x-a.x)*mix
            u.y=a.y+(p.y-a.y)*mix
            -- Follow the sampled lip with the same interpolation as the body.
            if p.ledgeX and a.ledgeX and p.face==a.face and p.gravity==a.gravity then
                u.ledgeX=a.ledgeX+(p.ledgeX-a.ledgeX)*mix
                u.ledgeY=a.ledgeY+(p.ledgeY-a.ledgeY)*mix
                if p.mantle then u.mantle=(a.mantle or 0)+(p.mantle-(a.mantle or 0))*mix end
                if p.action=="ledge" and a.action=="ledge" then u.frame=a.frame+(p.frame-a.frame)*mix end
            end
            if (p.edgeLean or a.edgeLean) and p.ground and a.ground and (p.action=="idle" or p.action=="run") then
                u.edgeLean=(a.edgeLean or 0)*(1-mix)+(p.edgeLean or 0)*mix
            end
        end
        if stage==15 and p.gateAt and a.gravity and p.gravity~=a.gravity then
            -- The packet can cross the gravity switch before its interpolated pose.
            u.gravity=if s.time-p.gateAt<.5 then a.gravity else p.gravity
        end
    end
    return s
end
local function ease(q)
    q=math.clamp(q,0,1)
    return q*q*(3-2*q)
end
local function finish(p,t,reduced)
    if not landing then
        local best=math.huge
        for _,r in Stage.sample(nowState.id,nowState.time,nowState.ringMap) do
            if r.b-r.a<.3 or (r.gravity and r.gravity~=(p.gravity or 1)) then continue end
            local x=math.clamp(p.x,r.a+.15,r.b-.15)
            local y=r.c+(r.d-r.c)*(x-r.a)/(r.b-r.a)
            local distance=(x-p.x)^2+(y-p.y)^2
            if distance<best then
                best=distance
                landing={x0=p.x,y0=p.y,x=x,y=y,id=r.id,arc=math.min(5,math.sqrt(distance)*.28)}
            end
        end
    end
    if not landing then return end
    local a=if reduced then 1 else ease(t/.64)
    p.x=landing.x0+(landing.x-landing.x0)*a
    p.y=landing.y0+(landing.y-landing.y0)*a+4*a*(1-a)*landing.arc*(p.gravity or 1)
    if a==1 then p.ground=landing.id end
end
local function update(dt)
    local t=os.clock()
    local zoom,x,y=1,0,0
    if not nowState or not view or busy then View.camera(1,0,0,view) return end
    local elapsed=t-startTime
    local reduced=Gui.ReducedMotionEnabled
    renderState=blend(t)
    if phase=="menu" or phase=="picker" or phase=="controls" then
        renderState.time=elapsed
    elseif phase=="count" then
        local remaining=if countDeadline then math.max(0,countDeadline-workspace:GetServerTimeNow()) else math.max(0,countDuration-elapsed)
        hud.pulse.Text=if countIntro then (if remaining<=0 then "READY" else tostring(math.ceil(remaining))) else "READY"
        if view.canvas then
            zoom,x,y=view:wide(renderState,hud,skills,settings,gear and gear.root)
        elseif not reduced then
            zoom=1+.16*(1-ease(elapsed/math.max(.1,countDuration)))
        end
    elseif phase=="fight" then
        input.player=renderState.players[seat]
        hud.pulse.Text=if t<toastUntil then toast else ""
        zoom,x,y=View.follow(view,renderState,seat,dt,reduced,hud,skills,settings,gear and gear.root)
    elseif phase=="victory" or phase=="result" then
        local j=nowState.winner
        if j and j>0 then
            local p=renderState.players[j]
            finish(p,elapsed,reduced)
            local b=if reduced then 0 else ease(elapsed/1.35)
            zoom=1+.68*b
            x,y=p.x*b,(p.y+4*(p.gravity or 1))*b
            local previous=view.followState
            if previous and not reduced then
                zoom+=(1/previous.u-1)*(1-b)
                x+=previous.x*(1-b)
                y+=previous.y*(1-b)
            end
            p.action="idle"
            p.moveKey,p.moveId,p.wind=nil,nil,nil
            p.frame=1
            p.vx,p.vy=0,0
            if elapsed<1.8 and not reduced and (math.floor(elapsed*7)~=math.floor((elapsed-dt)*7)) then
                fx:flash(p.x+7*math.sin(elapsed*12),p.y+7*(p.gravity or 1)+3*math.cos(elapsed*9),Color3.fromRGB(255,197,82),5,4,Vector3.new(0,6,0),t)
            end
        end
        if phase=="victory" and elapsed>=1.38 then
            state("result")
            -- ComicBridge owns the full three-hero outcome, including double knockouts.
            hud:hideAll()
        end
    end
    View.camera(zoom,x,y,view)
    -- Input uses the unshaken camera. Presentation-only shake is applied afterward.
    if phase=="fight" then
        if t-lastDraw>=1/30 and not (series.leavePrompt and series.leavePrompt.panel) then
            lastDraw=t
            send(input:read())
        end
    end
    if phase=="fight" and fx then fx:cameraShake(t,workspace.CurrentCamera) end
    if hud.roundUI.Visible then hud:stepPresentation(renderState,t,reduced) end
    view:draw(renderState.time,renderState.ringMap)
    view:drawSky(renderState,seat,t,phase=="fight",reduced)
    for i,a in actors do
        local p=renderState.players[i]
        p=ride:project(i,p,nowState,seen,t,reduced,phase=="fight")
        if p.respawn and p.respawn>0 then p=table.clone(p) p.action="out" end
        if phase=="fight" and fx and fx:poseHold(i,p,t) then
            -- Copy only the presentation pose. The input and physics views use
            -- the untouched snapshot and position.
            p=table.clone(p)
            p.visualHitstop=true
        end
        drawActor(a,p,dt,t,renderState.time)
        local owner = if not p.hidden and p.action~="out" then p.chatOwner else nil
        if a.model:GetAttribute("ChatOwner") ~= owner then
            a.model:SetAttribute("ChatOwner",owner)
            if owner then a.model:AddTag("ArenaChatSpeaker") end
        end
        if phase=="fight" or phase=="count" then
            -- Use the post-rescue, post-hitstop pose. The stage uses world z=0.
            auras:draw(i,a,p,t,false,reduced)
        end
    end
    if silk then silk:draw(renderState,t,dt) end
    if rosterFX then rosterFX:draw(renderState,t,dt) end
    if fx then fx:draw(renderState,t,dt,view.canvas and view.contours,actors) end
    if phase=="fight" then
        skills:markers(renderState)
        if not (series.leavePrompt and series.leavePrompt.panel) then settings:draw(renderState) end
    end
end
local warned=false
Run:BindToRenderStep("HeroRingout",Enum.RenderPriority.Camera.Value+1,function(dt)
    local ok,err=pcall(update,dt)
    if not ok and not warned then
        warned=true
        task.defer(failure,err)
    elseif ok then warned=false end
end)
while not workspace.CurrentCamera do task.wait() end
state("request")
hud:lock("Preparing "..Stage.names[stage])
Remote:FireServer("awake")
return function()
    if closed then return end
    closed=true
    order+=1
    Run:UnbindFromRenderStep("HeroRingout")
    incoming:Disconnect()
    clearFight()
    resetActors()
    if view then view:close() view=nil end
    if model then model:Destroy() end
    if matchResize then matchResize:Disconnect() end
    if matchOrigin then matchOrigin:Disconnect() end
    hud:restoreMatch()
    gear:destroy()
    input:destroy()
    -- Release synchronously even when Roblox defers Destroying callbacks.
    if skills.deck then skills.deck.release() end
    hud.gui:Destroy()
    key=nil
end
end
