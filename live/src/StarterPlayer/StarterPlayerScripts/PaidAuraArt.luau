-- Client-only cosmetic body atlas. No account rights or gameplay state.
local Asset=game:GetService("AssetService")
local RS=game:GetService("RunService")
local input=game:GetService("UserInputService")
local tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local designs=require(script.Parent:WaitForChild("PaidAuraManifest"))
local FX={}
local Budget=require(script.Parent:WaitForChild("VisualBudget"))
local cache,active,failures={},{},{}
local residentBytes,maxResident=0,if input.TouchEnabled then 8*1024*1024 else 12*1024*1024
local maxActive=input.TouchEnabled and 6 or 10
local nextLoad=0
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local map={}
for j=1,#alphabet do map[string.byte(alphabet,j)]=j-1 end
local function base64(s)
    local out=buffer.create(math.floor(#s*3/4))
    local n,acc,bits=0,0,0
    for j=1,#s do
        local v=map[string.byte(s,j)]
        if v~=nil then
            acc=acc*64+v
            bits+=6
            if bits>=8 then
                bits-=8
                local shift=2^bits
                local byte=math.floor(acc/shift)
                buffer.writeu8(out,n,byte)
                n+=1
                acc-=byte*shift
            end
        end
    end
    return out,n
end
local function loadAtlas(layer,images)
    local encoded=require(script.Parent:WaitForChild(layer.module))
    local width,height=layer.width,layer.height
    local b,n=base64(encoded)
    assert(n>=1024 and (n-1024)%2==0,"Invalid paid aura encoding")
    local rgba=buffer.create(width*height*4)
    local p=0
    for j=1024,n-1,2 do
        local count=buffer.readu8(b,j)
        local index=buffer.readu8(b,j+1)
        assert(count>0 and p+count<=width*height,"Invalid paid aura run")
        local color=buffer.readu32(b,index*4)
        for _=1,count do
            buffer.writeu32(rgba,p*4,color)
            p+=1
        end
    end
    assert(p==width*height,"Incomplete paid aura atlas")
    local size=Vector2.new(width,height)
    local image=assert(Asset:CreateEditableImage({Size=size}),"Editable image memory unavailable")
    table.insert(images,image)
    image:WritePixelsBuffer(Vector2.zero,size,rgba)
    return Content.fromObject(image)
end
local function evict(code)
    local entry=cache[code]
    if not entry or entry.refs>0 then return false end
    for _,image in entry.images do image:Destroy() end
    residentBytes-=entry.bytes
    cache[code]=nil
    Budget.release(entry.reservation)
    return true
end
local function makeRoom(bytes,distance)
    local used=Budget.status()
    -- No victims before load throttle, demand or pressure checks. The final
    -- reserve still rechecks real shared capacity after actual release.
    if not Budget.canReserve(bytes,used) then return false end
    if residentBytes+bytes<=maxResident and Budget.canReserve(bytes,0) then return true end
    local owners={}
    for key,slot in active do
        local row=owners[slot.code]
        if not row then row={keys={},nearest=math.huge} owners[slot.code]=row end
        table.insert(row.keys,key)
        row.nearest=math.min(row.nearest,slot.distance or 0)
    end
    local candidates={}
    for code,entry in cache do
        local row=owners[code]
        if entry.refs==0 then
            table.insert(candidates,{code=code,entry=entry,keys={},nearest=math.huge})
        elseif row and #row.keys==entry.refs and distance+12<row.nearest then
            -- The whole owner must be expendable: one nearer reference pins it.
            table.insert(candidates,{code=code,entry=entry,keys=row.keys,nearest=row.nearest})
        end
    end
    table.sort(candidates,function(a,b)
        if a.nearest~=b.nearest then return a.nearest>b.nearest end
        if a.entry.used~=b.entry.used then return a.entry.used<b.entry.used end
        return a.code<b.code
    end)
    local freed,count=0,0
    for i,row in candidates do
        freed+=row.entry.bytes
        count=i
        if residentBytes+bytes-freed<=maxResident and Budget.canReserve(bytes,freed) then break end
    end
    if count==0 or residentBytes+bytes-freed>maxResident or not Budget.canReserve(bytes,freed) then return false end
    for i=1,count do
        local victim=candidates[i]
        for _,key in victim.keys do FX.detach(key) end
        if not evict(victim.code) then return false end
    end
    return residentBytes+bytes<=maxResident and Budget.canReserve(bytes,0)
end
local function obtain(code,now,distance)
    if now<(failures[code] or 0) then return end
    local old=cache[code]
    if old then return old end
    if now<nextLoad then return end
    local design=designs[code]
    if not design then return end
    local bytes=4*(design.back.width*design.back.height+design.front.width*design.front.height)
    if not makeRoom(bytes,distance) then return end
    -- At most one new hero's pair per interval. Never load the whole roster.
    local reservation={}
    if not Budget.tryReserve(reservation,bytes,function()
        local keys={}
        for key,slot in active do if slot.code==code then table.insert(keys,key) end end
        for _,key in keys do FX.detach(key) end
        evict(code)
    end) then return end
    nextLoad=now+.18
    local images={}
    local ok,entry=pcall(function()
        local back=loadAtlas(design.back,images)
        local front=loadAtlas(design.front,images)
        return {images=images,back=back,front=front,bytes=bytes,refs=0,used=now,reservation=reservation}
    end)
    if not ok then
        for _,image in images do image:Destroy() end
        Budget.release(reservation)
        failures[code]=now+20
        warn("Baked paid aura unavailable; retaining previous cosmetic aura:",code,entry)
        return
    end
    cache[code]=entry
    residentBytes+=bytes
    return entry
end
local function card(parent,name,tex,layer)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=Vector3.new(.04,.04,.04)
    p.Transparency=1
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Parent=parent
    local board=Instance.new("BillboardGui")
    board.Name="Baked aura"
    board.Adornee=p
    board.AlwaysOnTop=false
    board.LightInfluence=0
    board.MaxDistance=220
    board.Parent=p
    local label=Instance.new("ImageLabel")
    label.BackgroundTransparency=1
    label.Size=UDim2.fromScale(1,1)
    label.ImageRectSize=Vector2.new(layer.cellWidth,layer.cellHeight)
    label.Parent=board
    label.ImageContent=tex
    return {part=p,board=board,label=label}
end
function FX.detach(key)
    local slot=active[key]
    if not slot then return end
    slot.folder:Destroy()
    slot.cache.refs-=1
    active[key]=nil
end
function FX.show(key,code,tier,parent,feet,height,now,still)
    if not RS:IsClient() or tiers.byCode[code]~=tier or not designs[code]
        or not parent or not parent.Parent then
        FX.detach(key)
        return false
    end
    local camera=workspace.CurrentCamera
    if not camera then FX.detach(key) return false end
    local design=designs[code]
    local center=feet+Vector3.new(0,height*design.centerHeight,0)
    local point,shown=camera:WorldToViewportPoint(center)
    if not shown or point.Z<=0 or point.Z>220 then FX.detach(key) return false end
    local slot=active[key]
    if slot and (slot.code~=code or slot.folder.Parent~=parent) then
        FX.detach(key)
        slot=nil
    end
    if not slot then
        local count,farthest,distance=0,nil,0
        for other,existing in active do
            count+=1
            if (existing.distance or 0)>distance then
                farthest,distance=other,existing.distance
            end
        end
        -- Visible nearer showcases can replace distant ones. The order
        -- of the catalog cannot permanently hide later heroes.
        local replacement
        if count>=maxActive then
            if not farthest or point.Z+12>=distance then return false end
            replacement=farthest
        end
        local entry=obtain(code,now,point.Z)
        if not entry then return false end
        local folder=Instance.new("Folder")
        folder.Name="PaidAura_"..code
        local ok,back,front=pcall(function()
            return card(folder,"Rear mantle",entry.back,design.back),
                card(folder,"Foreground mantle",entry.front,design.front)
        end)
        if not ok then
            folder:Destroy()
            failures[code]=now+20
            warn("Baked paid aura cards unavailable; retaining prior cosmetic aura:",code,back)
            evict(code)
            return false
        end
        folder.Parent=parent
        -- Byte-pressure evacuation may already have removed one or more groups.
        -- If it did not, only replace a count-limited slot after both cards exist.
        if replacement and active[replacement] then
            local current=0
            for _ in active do current+=1 end
            if current>=maxActive then FX.detach(replacement) end
        end
        entry.refs+=1
        slot={folder=folder,code=code,cache=entry,back=back,front=front,lastFrame=-1}
        active[key]=slot
    end
    local delta=camera.CFrame.Position-center
    local direction=if delta.Magnitude>.01 then delta.Unit else Vector3.new(0,0,-1)
    local depth=height*design.depth
    local size=height*design.frameSize
    slot.back.part.Position=center-direction*depth
    slot.front.part.Position=center+direction*depth
    if height~=slot.height then
        slot.back.board.Size=UDim2.fromScale(size,size)
        slot.front.board.Size=UDim2.fromScale(size,size)
        slot.height=height
    end
    local frame=if still then 0 else math.floor(now*design.fps)%design.frames
    if frame~=slot.lastFrame then
        for _,name in {"back","front"} do
            local layer=design[name]
            slot[name].label.ImageRectOffset=Vector2.new(
                frame%design.columns*layer.cellWidth,math.floor(frame/design.columns)*layer.cellHeight)
        end
        slot.lastFrame=frame
    end
    slot.used,slot.distance=now,point.Z
    slot.cache.used=now
    return true
end
-- Destroy abandoned gallery cards even after the stage ceases calling its entry.
local nextSweep=0
RS.RenderStepped:Connect(function()
    local now=os.clock()
    if now<nextSweep then return end
    nextSweep=now+.5
    for key,slot in active do
        if not slot.folder.Parent or not slot.folder:IsDescendantOf(workspace) or now-(slot.used or now)>1 then FX.detach(key) end
    end
    for code,entry in cache do
        if entry.refs==0 and now-entry.used>8 then evict(code) end
    end
end)
return FX
