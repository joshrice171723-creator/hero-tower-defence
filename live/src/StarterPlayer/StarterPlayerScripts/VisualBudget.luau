-- One optional EditableImage admission budget shared by the client.
-- This is a raw RGBA byte limit, not reported GPU usage or a platform memory guarantee.
local Input=game:GetService("UserInputService")
local Budget={}
local cap=if Input.TouchEnabled then 8*1024*1024 else 12*1024*1024
local reservations={}
local used=0
local actorBusy=0
local demandUntil=0
local pressureUntil=0
local denied,refusals,reclaims=0,0,0

function Budget.setActorDemand(urgent)
    demandUntil=if urgent then os.clock()+1 else 0
end
function Budget.beginActor()
    actorBusy+=1
end
function Budget.endActor()
    actorBusy=math.max(0,actorBusy-1)
end
-- Read-only preflight for owner-group eviction. Forecast bytes must
-- still be released by their real owner before tryReserve can succeed.
function Budget.canReserve(bytes,releasing)
    local now=os.clock()
    releasing=releasing or 0
    return type(bytes)=="number" and bytes>0 and bytes==bytes
        and type(releasing)=="number" and releasing>=0 and releasing<=used
        and actorBusy==0 and now>=demandUntil and now>=pressureUntil
        and used-releasing+bytes<=cap
end
function Budget.tryReserve(key,bytes,reclaim)
    if reservations[key] then return true end
    if type(reclaim)~="function" or not Budget.canReserve(bytes,0) then
        denied+=1
        return false
    end
    reservations[key]={bytes=bytes,reclaim=reclaim}
    used+=bytes
    return true
end
function Budget.release(key)
    local entry=reservations[key]
    if not entry then return end
    reservations[key]=nil
    used-=entry.bytes
end
-- Only a failed real actor admission triggers reclaim, never speculative
-- demand. Each callback must destroy its own visuals before releasing bytes.
function Budget.reclaimForActor()
    refusals+=1
    pressureUntil=os.clock()+4
    local before=used
    local keys={}
    for key in reservations do table.insert(keys,key) end
    for _,key in keys do
        local entry=reservations[key]
        if entry then
            local ok,err=pcall(entry.reclaim)
            if not ok then warn("Optional art reclaim failed",err) end
            -- Do not claim bytes from an owner which failed to release.
        end
    end
    if used<before then reclaims+=1 end
    return before-used
end
function Budget.status()
    return used,cap,actorBusy>0 or os.clock()<demandUntil,denied,refusals,reclaims
end
return Budget
