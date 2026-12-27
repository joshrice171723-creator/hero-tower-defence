-- Local, session-scoped only. Rigid animation moves parts, never their vertices.
local asset=game:GetService("AssetService")
local Static={}
local reported,paused={},{}
local function report(kind,mode,reason)
    local key=kind..mode
    if reported[key] then return end
    reported[key]=true
    if reason then
        warn("Frostbound 03D",kind,mode,tostring(reason))
    else
        print("Frostbound 03D",kind,mode)
    end
end
local function freeze(kind,object)
    if (paused[kind] or 0)>os.clock() then return nil end
    local ok,content,reason=pcall(function()
        local result,value=asset:CreateDataModelContentAsync(Content.fromObject(object))
        if result==Enum.CreateContentResult.Success and value and value.SourceType==Enum.ContentSourceType.Opaque then
            return value
        end
        return nil,result
    end)
    if ok and content then return content end
    -- Avoid a per-component stream of denied or unsupported API calls.
    paused[kind]=os.clock()+30
    report(kind,"editable fallback",if ok then reason or "invalid content" else content)
    return nil
end

-- The part owns its content. Keep the editable only if conversion was unavailable.
-- The caller owns pending and cleans it on any error or incomplete transaction.
-- Do not quietly retry with Automatic. Every rigid part, including props,
-- must be admitted at Precise. Roblox still controls GPU texture residency.
local exact={CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise}
local function makePart(content)
    local p=assert(asset:CreateMeshPartAsync(content,exact),"mesh part unavailable")
    if p.RenderFidelity~=Enum.RenderFidelity.Precise then
        p:Destroy()
        error("Precise unavailable")
    end
    return p
end
function Static.part(pending,precise)
    local original=pending.mesh
    local content=freeze("mesh",original)
    if content then
        local ok,p=pcall(makePart,content)
        if ok and p then
            pending.part=p
            original:Destroy()
            pending.mesh=nil
            p:SetAttribute("ArtStorage","Opaque")
            report("mesh","opaque")
            return p
        end
        paused.mesh=os.clock()+30
        report("mesh","part fallback",p or "no part")
    end
    local ok,fixed=pcall(function()
        return asset:CreateEditableMeshAsync(Content.fromObject(original),{FixedSize=true})
    end)
    if ok and fixed and fixed~=original then
        original:Destroy()
        pending.mesh=fixed
    end
    local p=assert(makePart(Content.fromObject(pending.mesh)),"mesh part unavailable")
    pending.part=p
    p:SetAttribute("ArtStorage",if pending.mesh==original then "Mutable" else "Fixed")
    return p
end

local function release(self)
    self.content=nil
    if self.editable then
        self.editable:Destroy()
        self.editable=nil
    end
end
function Static.image(image)
    local content=freeze("image",image)
    if content then
        image:Destroy()
        report("image","opaque")
        return {content=content,Destroy=release}
    end
    return {content=Content.fromObject(image),editable=image,Destroy=release}
end
function Static.clear(pending)
    if pending.part then pending.part:Destroy() pending.part=nil end
    if pending.mesh then pending.mesh:Destroy() pending.mesh=nil end
end
return Static

