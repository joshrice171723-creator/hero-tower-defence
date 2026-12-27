-- Game-local texture data. Each offer loads only while its card or inspector is on screen.
local assets=game:GetService("AssetService")
local codec=game:GetService("EncodingService")
local folder=script.Parent:WaitForChild("ShopArt")
local variants=script.Parent:WaitForChild("UnitArt")
local U=require(script.Parent:WaitForChild("FrostUI"))
local function seal(parent,t)
    local frame=Instance.new("Frame")
    frame.Name="Offer seal"
    frame.AnchorPoint=Vector2.new(.5,.5)
    frame.Position=UDim2.fromScale(.5,.5)
    local d=math.max(14,math.min(64,parent.Size.X.Offset*.68,parent.Size.Y.Offset*.68))
    frame.Size=UDim2.fromOffset(d,d)
    frame.BackgroundTransparency=1
    if t==2 then U.crescent(frame,d/2,d/2,d*.81) else U.sigil(frame,d/2,d/2,d*.77,U.sun) end
    frame.Parent=parent
    return frame
end
local live={}
local warned=false
local Illustration={}
local function acquire(id,source)
    if live[id] then return live[id] end
    local spec=require(source)
    -- Another card may have finished while the module was loading.
    if live[id] then return live[id] end
    local size=Vector2.new(spec[1],spec[2])
    local data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(spec[3])),Enum.CompressionAlgorithm.Zstd)
    assert(buffer.len(data)==size.X*size.Y*4,"Unexpected shop texture size")
    local texture=assert(assets:CreateEditableImage({Size=size}),"Image memory limit")
    local uploaded,reason=pcall(function()
        texture:WritePixelsBuffer(Vector2.zero,size,data)
    end)
    if not uploaded then
        texture:Destroy()
        error(reason,0)
    end
    local entry={texture=texture,users=0}
    live[id]=entry
    return entry
end
local function image(parent,id,source,t)
    local ok,entry=pcall(acquire,source,source)
    if not ok then
        if not warned then warn("Shop illustration unavailable",entry); warned=true end
        return
    end
    local label
    local released=false
    entry.users+=1
    local function release()
        if released then return end
        released=true
        entry.users-=1
        if entry.users==0 then
            if live[source]==entry then live[source]=nil end
            entry.texture:Destroy()
        end
    end
    local bound,reason=pcall(function()
        label=Instance.new("ImageLabel")
        label.Destroying:Connect(release)
        label.Name="Portrait_"..id
        label.BackgroundTransparency=1
        label.Size=UDim2.fromScale(1,1)
        label.ScaleType=Enum.ScaleType.Fit
        label.ImageContent=Content.fromObject(entry.texture)
        U.round(label,9)
        label.Parent=parent
    end)
    if not bound then
        release()
        if label then label:Destroy() end
        if not warned then warn("Shop illustration unavailable",reason); warned=true end
        return
    end
    if source.Parent==variants then
        -- Fit a full figure inside its frame, with a faction seal over the atlas index.
        local ratio=288/248
        local w,h=parent.Size.X.Offset,parent.Size.Y.Offset
        local height=math.min(h,w/ratio)
        local width=height*ratio
        label.Size=UDim2.fromOffset(width,height)
        label.Position=UDim2.fromOffset((w-width)/2,(h-height)/2)
        local edge=Instance.new("UIGradient")
        edge.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.82),NumberSequenceKeypoint.new(.10,0),
            NumberSequenceKeypoint.new(.9,0),NumberSequenceKeypoint.new(1,.82)})
        edge.Parent=label
        local size=width*.215
        local seal=U.round(U.rect(label,"Crest",0,0,size,size,U.ink),size/2)
        U.stroke(seal,U.sun,1)
        if t==2 then U.crescent(seal,size/2,size/2,size*.71)
        else U.sigil(seal,size/2,size/2,size*.64,U.sun) end
    end
    return label
end

function Illustration.item(parent,id)
    local source=folder:FindFirstChild(id)
    if not source then return end
    local label=image(parent,id,source,1)
    if label then label.ScaleType=Enum.ScaleType.Crop end
    return label
end

function Illustration.draw(parent,id,t,info)
    local source=info and info.artId and variants:FindFirstChild(info.artId)
    if source then
        local base=t==2 and Color3.fromRGB(81,80,154) or Color3.fromRGB(37,100,168)
        parent.UIGradient.Color=ColorSequence.new(base,Color3.fromRGB(164,211,252))
        if info.squad and parent.Size.X.Offset>270 then
            local w=parent.Size.X.Offset/#info.squad
            local holders={}
            for i,uid in info.squad do
                local holder=U.rect(parent,"Caster",(i-1)*w,0,w,parent.Size.Y.Offset)
                table.insert(holders,holder)
                local variant=variants:FindFirstChild(uid)
                if not variant or not image(holder,id,variant,t) then
                    -- Keep the card styling and try the normal single-unit,
                    -- offer, viewport and seal paths below.
                    for _,child in holders do child:Destroy() end
                    break
                end
                if i==#info.squad then return end
            end
        end
        local result=image(parent,id,source,t)
        if result then return result end
    end
    local file=folder:FindFirstChild(id)
    if file then
        local result=image(parent,id,file,t)
        if result then return result end
    end
    if info and info.artId then
        local rotate=require(script.Parent.Pieces).preview(parent,info.artId,t)
        if rotate then return parent.ModelPreview end
    end
    return seal(parent,t)
end
return Illustration
