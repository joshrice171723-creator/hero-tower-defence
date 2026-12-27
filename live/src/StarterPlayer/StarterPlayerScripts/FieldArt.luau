-- Per-image probes live only as long as their Pilot owner. Poll on the existing
-- render clock. No callback can publish an evicted image into its replacement.
local Field={}
local pending={}
local count=0
-- Keep at least one of the four slots available to first attempts.
local recovering=0
local waiting=setmetatable({},{__mode="k"})
local sequence=0
local function retryTurn(image,now)
    local ticket=waiting[image]
    if not ticket then
        sequence+=1
        ticket={order=sequence}
        waiting[image]=ticket
    end
    ticket.seen=now
    if recovering>=3 or count>=4 then return false end
    -- A departed or hidden actor cannot block a requested owner indefinitely.
    for other,row in waiting do
        if now-row.seen>.6 then
            waiting[other]=nil
        elseif row.order<ticket.order then
            return false
        end
    end
    waiting[image]=nil
    return true
end
local studio=game:GetService("RunService"):IsStudio()

function Field.release(image)
    waiting[image]=nil
    local job=pending[image]
    if not job then return end
    pending[image]=nil
    count-=1
    if job.recovery then recovering-=1 end
    job.gui:Destroy()
end

function Field.ready(image)
    if not image or not image.content then return false end
    if image.signal=="loaded" then return true end
    if pending[image] then return false end
    local now=os.clock()
    if now<(image.retry or 0) then return false end
    local misses=image.probeMisses or 0
    if misses>0 then
        if not retryTurn(image,now) then return false end
    elseif count>=4 then return false end
    local player=game:GetService("Players").LocalPlayer
    local host=player and player:FindFirstChildOfClass("PlayerGui")
    if not host then return false end
    local gui=Instance.new("ScreenGui")
    gui.Name="Field texture check"
    gui.ResetOnSpawn=false
    local ok,label=pcall(function()
        local pixel=Instance.new("ImageLabel")
        pixel.Size=UDim2.fromOffset(1,1)
        pixel.BackgroundTransparency=1
        pixel.ImageTransparency=.99
        pixel.Active=false
        pixel.Parent=gui
        pixel.ImageContent=image.content
        gui.Parent=host
        return pixel
    end)
    if not ok then
        gui:Destroy()
        image.signal="probe-error"
        image.retry=os.clock()+2
        return false
    end
    -- Extend only the affected owner. Never infer readiness from elapsed time.
    local window=if misses==0 then .8 elseif misses==1 then 1.6 else 3.2
    pending[image]={gui=gui,label=label,start=os.clock(),frames=0,window=window,recovery=misses>0}
    if misses>0 then recovering+=1 end
    count+=1
    image.signal="pending"
    return false
end

function Field.render(now)
    for image,job in pending do
        job.frames+=1
        if job.label.IsLoaded and job.gui.Parent then
            job.since=job.since or now
        else
            job.since=nil
        end
        if job.frames>=5 and job.since and now-job.since>=.05 and now-job.start>=.12 then
            image.signal="loaded"
            image.retry,image.probeMisses=nil,nil
            Field.release(image)
        elseif now-job.start>=job.window+.4 or (now-job.start>=job.window and not job.since) then
            image.signal="timeout-held"
            image.probeMisses=math.min((image.probeMisses or 0)+1,3)
            image.retry=now+2^image.probeMisses
            Field.release(image)
        end
    end
end

-- Replace only after a non-yielding constructor returns a complete local model.
-- Never preserve an actor across a visibility, team, code or ownership change.
function Field.upgrade(old,build,validate,unit,own,target,tier,now)
    if old and now<(old.retryMount or 0) then return old end
    local transaction={}
    local ok,value=pcall(function()
        local candidate=build(unit,own,target,tier,transaction)
        assert(validate(unit,candidate.m),"incomplete field mount")
        return candidate
    end)
    if not ok then
        if transaction.model then transaction.model:Destroy() end
        if not old then
            old=build(unit,own,target,tier,{fallback=true})
            old.detail=false
        end
        if not old.retryMount then warn("Field retained prior or standby",unit.code,value) end
        old.retryMount=now+2
        return old
    end
    if old then old.m:Destroy() end
    value.detail=true
    return value
end

local serial,nextTrace=0,0
function Field.trace(s,actors,now,describe)
    if not studio or now<nextTrace then return end
    nextTrace=now+.4
    local id=workspace:GetAttribute("FrostboundFieldTrace")
    if type(id)~="string" or id=="" then return end
    local camera=workspace.CurrentCamera
    if not camera then return end
    local samples={}
    for _,u in s.units do
        local a=actors[u.uid]
        if not a or not a.m.Parent or u.code~=id then continue end
        local pos=a.now.Position
        local pixel,shown=camera:WorldToViewportPoint(pos)
        table.insert(samples,{a=a,u=u,on=shown,depth=pixel.Z})
    end
    table.sort(samples,function(a,b)
        if a.on~=b.on then return a.on end
        return a.depth<b.depth
    end)
    for i=1,math.min(3,#samples) do
        local row=samples[i]
        local a,u=row.a,row.u
        if not a.traceMount then serial+=1 a.traceMount=serial end
        local prior=a.m:FindFirstChild("Awaiting mesh",true)
        print("Field319",now,u.uid,u.code,"mount",a.traceMount,"inFrame",row.on,
            "view",if prior then "standby" elseif a.detail then "detail" else "basic",
            "retained",a.retryMount~=nil,describe(u,a.m))
    end
end
return Field
