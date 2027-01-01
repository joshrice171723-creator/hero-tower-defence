-- HSA60 disposable Studio Edit installer. Fill both values from the test record.
local sha,device="",""
local r=game:GetService("RunService")
assert(r:IsStudio() and not r:IsRunning(),"Edit mode only")
local folder=game:GetService("ReplicatedFirst")
local old=folder:FindFirstChild("PrivateHSA60Perf")
if old then
    assert(old:GetAttribute("HSA60Temporary")==true)
    old:Destroy()
    print("Removed HSA60 performance probe")
    return
end
assert(not game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("PrivateHSA60"),"Remove the capture fixture first")
assert(#sha==64 and sha:match("^%x+$") and device:match("%S"),"Set candidate SHA-256 and device")
local s=Instance.new("LocalScript")
s.Name="PrivateHSA60Perf"
s:SetAttribute("HSA60Temporary",true)
s:SetAttribute("Candidate",sha)
s:SetAttribute("Device",device)
s.Source=[==[
local start=os.clock()
local run=game:GetService("RunService")
if not run:IsStudio() or not run:IsClient() then return end
local function ms() return math.round((os.clock()-start)*1000) end
local links={}
local function on(signal,fn) table.insert(links,signal:Connect(fn)) end
local function stop()
    for _,c in links do c:Disconnect() end
    table.clear(links)
end
on(script.Destroying,stop)
local counts={warnings=0,errors=0,mesh=0,image=0,budget=0,loadLog=0,fetch=0}
local report={sha256=script:GetAttribute("Candidate"),device=script:GetAttribute("Device"),counts=counts}
on(game:GetService("LogService").MessageOut,function(message,kind)
    if kind==Enum.MessageType.MessageWarning then counts.warnings+=1
    elseif kind==Enum.MessageType.MessageError then counts.errors+=1
    else return end
    local t=message:lower()
    if t:find("editablemesh",1,true) then counts.mesh+=1 end
    if t:find("editableimage",1,true) then counts.image+=1 end
    if t:find("memory budget",1,true) then counts.budget+=1 end
    if t:find("failed to load") or t:find("failed to fetch") or t:find("not authorized") or t:find("unable to load") then counts.loadLog+=1 end
end)
report.fetchSignal=pcall(function()
    on(game:GetService("ContentProvider").AssetFetchFailed,function() counts.fetch+=1 end)
end)
local stats=game:GetService("Stats")
local memory,cycles,hist={},{},{}
local function sample()
    local ok,value=pcall(function() return stats:GetTotalMemoryUsageMb() end)
    return {ms=ms(),totalMB=ok and math.round(value*10)/10 or nil,luaKB=math.round(gcinfo()),counts=table.clone(counts)}
end
local phase="startup"
local function frame(dt)
    local h=hist[phase]
    if not h then
        h={n=0,sum=0,max=0,over33=0,over50=0,bins={}}
        hist[phase]=h
    end
    local v=dt*1000
    h.n+=1
    h.sum+=v
    h.max=math.max(v,h.max)
    if v>100/3 then h.over33+=1 end
    if v>50 then h.over50+=1 end
    local i=math.clamp(math.ceil(v),1,501)
    h.bins[i]=(h.bins[i] or 0)+1
end
local function frames()
    local result={}
    for name,h in hist do
        local function q(p)
            local n=0
            for i=1,501 do
                n+=h.bins[i] or 0
                if n>=p*h.n then return i end
            end
        end
        result[name]={n=h.n,meanMs=h.sum/h.n,maxMs=h.max,p50=q(.5),p95=q(.95),p99=q(.99),over33=h.over33,over50=h.over50}
    end
    return result
end
report.initial=sample()
on(run.RenderStepped,frame)
local gui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local active,last,homeAt=nil,-2000,nil
local function open() return gui:GetAttribute("SmashMenuOpen")==true end
local function metrics() return gui:FindFirstChild("SmashMenuMetrics") end
local function snapshot(m)
    local a=sample()
    for _,k in {"OpenMs","ReadyMs","ReadyStatus","NetworkImages","NetworkReady","FallbackAfterTimeout","EditableImages","EditableBytes","MenuGuiMeshParts","WorkspaceMeshParts","WorkspaceRigControllers","HomeRenderCount"} do
        a[k]=m:GetAttribute(k)
    end
    a.guiChildren=#gui:GetChildren()
    return a
end
on(game:GetService("UserInputService").InputBegan,function(input)
    local kind=input.UserInputType.Name
    if not report.firstInputMs and report.homeVisibleMs and open() and
        (kind=="Touch" or kind=="MouseButton1" or kind=="Keyboard" or kind:match("^Gamepad")) then
        report.firstInputMs=ms()
        report.inputKind=kind
    end
end)
on(gui:GetAttributeChangedSignal("ArenaPage"),function()
    local page=gui:GetAttribute("ArenaPage")
    if report.firstInputMs and not report.firstPageChangeMs and page and page~="home" then
        report.firstPageChangeMs=ms()-report.firstInputMs
    end
end)
local function request()
    local t=gui:GetAttribute("SmashMenuFightRequestedAt")
    if type(t)=="number" then
        if #cycles>=20 then report.cycleCap=true active=nil return end
        active={requestMs=math.round((t-start)*1000),before=sample()}
        table.insert(cycles,active)
        phase="transition"
    elseif active then
        active.clearedMs=ms()
    end
end
on(gui:GetAttributeChangedSignal("SmashMenuFightRequestedAt"),request)
if gui:GetAttribute("SmashMenuFightRequestedAt") then request() end
local function tickProbe()
    local now=ms()
    if report.firstInputMs and not report.nextRenderDelayMs then report.nextRenderDelayMs=now-report.firstInputMs end
    if now-last>=2000 and #memory<600 then
        local a=sample()
        table.insert(memory,{now,phase,a.totalMB or -1,a.luaKB,counts.mesh,counts.image,counts.fetch})
        last=now
    end
    local m=metrics()
    if not m then return end
    local menu=gui:FindFirstChild("SmashMenu")
    local home=open() and menu and menu.Enabled and m:GetAttribute("Screen")=="home"
    local ready=home and (m:GetAttribute("ReadyMs") or -1)>=0
    if home and not report.homeVisibleMs then
        report.homeVisibleMs=now
        report.viewport=tostring(menu.AbsoluteSize)
        phase="menu"
    end
    if ready and not report.homeReady then report.homeReady=snapshot(m) end
    if active then
        if active.clearedMs and not active.fightMs then
            active.receiptMs=m:GetAttribute("RingReceiptMs")
            active.preparedMs=m:GetAttribute("RingPreparedMs")
            local fight=m:GetAttribute("RingFightMs")
            if fight and fight>=0 then active.fightMs=fight phase="fight" end
        end
        if not open() then active.closedMs=active.closedMs or now end
        if active.closedMs and open() then
            phase="return"
            active.returnMs=active.returnMs or now
        end
    end
    if ready then
        homeAt=homeAt or now
        if now-homeAt>=3000 then
            if active and active.returnMs then
                active.after=snapshot(m)
                active=nil
                phase="menu"
            elseif not active and not report.baseline then report.baseline=snapshot(m) end
        end
    else homeAt=nil end
end
on(run.RenderStepped,tickProbe)
local endpoint=Instance.new("BindableFunction")
endpoint.Name="HSA60Perf"
endpoint.OnInvoke=function(cmd,index)
    local data
    if cmd=="memory" then
        data={}
        local first=((index or 1)-1)*20+1
        for i=first,math.min(first+19,#memory) do table.insert(data,memory[i]) end
    elseif cmd=="cycle" then data=assert(cycles[index],"Unknown cycle")
    else
        if cmd=="stop" and not report.stoppedMs then report.stoppedMs=ms() stop() end
        report.frames=frames()
        report.cycles=#cycles
        report.samples=#memory
        report.elapsedMs=report.stoppedMs or ms()
        data=report
    end
    return game:GetService("HttpService"):JSONEncode(data)
end
endpoint.Parent=gui
]==]
s.Parent=folder
print("Installed private HSA60 performance probe",sha,device)
