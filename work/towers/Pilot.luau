local Facade=require(script.Parent:WaitForChild("Facade"))
-- Display sets are loaded atomically. Live opaque instances can supply the next wave.
local asset=game:GetService("AssetService")
local codec=game:GetService("EncodingService")
local catalog=require(script.Parent:WaitForChild("PilotData"))
local V,F=Vector3.new,CFrame.new
local Cast=require(script.Parent:WaitForChild("Cast"))
local bolts=require(script.Parent:WaitForChild("BoltDisplay"))
local P={}
local Budget=require(script.Parent:WaitForChild("VisualBudget"))
local heroDesigns=require(game:GetService("ReplicatedStorage").Shared.HeroTiers).byCode
local function heroDesign(id) return heroDesigns[id]~=nil or id=="E002" or id=="efon" end
local Field=require(script.Parent:WaitForChild("FieldArt"))
local bank,images={},{}
local function decode(row)
    local buf=codec:Base64Decode(buffer.fromstring(table.concat(row.chunks)))
    return codec:DecompressBuffer(buf,Enum.CompressionAlgorithm.Zstd)
end
local Static=require(script.Parent:WaitForChild("StaticArt"))
local weld=require(script.Parent:WaitForChild("VertexCounts"))
local function loadImage(lib,key)
    if images[key] then return end
    local atlas=lib[key]
    local sz=Vector2.new(atlas.width,atlas.width)
    local img=assert(asset:CreateEditableImage({Size=sz}),"image budget")
    local ok,reason=pcall(function() img:WritePixelsBuffer(Vector2.zero,sz,decode(atlas)) end)
    if not ok then img:Destroy() error(reason,0) end
    images[key]=Static.image(img)
    if P.inField then Field.ready(images[key]) end
end
local function build(name,source,pending,precise)
    local lib=source or catalog
    assert(name:sub(1,5)~="lite_","retired design")
    local row=lib[name]
    loadImage(lib,row.texture)
    local src=decode(row)
    local m=assert(asset:CreateEditableMesh(),"mesh budget")
    pending.mesh=m
    local unique=weld[name] and {} or nil
    local ids={}
    local off=0
    for i=1,row.vertices do
        local pos=V(buffer.readf32(src,off),buffer.readf32(src,off+4),buffer.readf32(src,off+8))
        local id=unique and unique[pos]
        if not id then
            id=m:AddVertex(pos)
            if unique then unique[pos]=id end
        end
        ids[i]=id
        off+=12
    end
    -- Face UVs stay independent at seams even when positions are shared.
    if unique then
        assert(#m:GetVertices()==weld[name],"unexpected vertex count: "..name)
        table.clear(unique)
    end
    local uvIndex={}
    for i=1,row.triangles do
        local face,uv={},{}
        for j=1,3 do
            face[j]=ids[buffer.readu16(src,off)]
            local u,v=buffer.readu16(src,off+2),buffer.readu16(src,off+4)
            local key=u+v*65536
            if not uvIndex[key] then uvIndex[key]=m:AddUV(Vector2.new(u/65535,v/65535)) end
            uv[j]=uvIndex[key]
            off+=6
        end
        local t=m:AddTriangle(face[1],face[2],face[3])
        m:SetFaceUVs(t,uv)
        if i%640==0 then task.wait() end
    end
    m:RemoveUnused()
    local p=Static.part(pending,precise)
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanQuery=false
    if name=="RoseLane" then p.CastShadow=false end
    p.CanTouch=false
    pcall(function() p.DoubleSided=true end)
    p.Size=V(unpack(row.size))
    p.Color=Color3.new(1,1,1)
    p.Material=Enum.Material.SmoothPlastic
    p.TextureContent=images[row.texture].content
    p:SetAttribute("ArtAtlas",row.texture)
    p:SetAttribute("PilotTriangles",row.triangles)
    local entry={part=p,mesh=pending.mesh,offset=V(unpack(row.origin)),pivot=V(unpack(row.pivot))}
    if not source then bank[name]=entry end
    return entry
end
local function template(name,source,precise)
    local pending={}
    local ok,result=pcall(build,name,source,pending,precise)
    if not ok then
        Static.clear(pending)
        error(result,0)
    end
    return result
end
-- Keep landmark terrain resident. Stream complete display sets as the camera moves.
-- Limits apply to unique dynamic templates, never to instance counts or gameplay.
local ceiling,slotLimit=56000,42
local capacity,blockedUntil,readyAt,misses=ceiling,0,0,0
local recoverAt=0
local paintRefs,pinned={}, {ArmyColor=true}
local groups,source,loaded,denied={},{},{},{}
local requested,priority={},{}
local homeTeam
local started,busy=false,false
local inFlight,lastStands
local buildId=0
local failures={}
local lastRefusal
local refusedHero,repeatRefusal,alternateHero,alternateUnit
local nextScan=0
local function index(lib,actors)
    for name,r in lib do
        if not r.triangles or name:sub(1,5)=="lite_" then continue end
        source[name]=lib
        if actors then
            local id=name:sub(1,4)
            groups[id]=groups[id] or {keys={},actor=true}
            table.insert(groups[id].keys,name)
        end
    end
end
local function dispose(parts)
    for _,entry in parts do
        Static.clear(entry)
    end
end
-- Hold shared paint while any resident or in-flight group needs it.
local function retainPaint(group)
    for key in group.paint do paintRefs[key]=(paintRefs[key] or 0)+1 end
end
local function releasePaint(group)
    for key in group.paint do
        local refs=paintRefs[key]-1
        if refs>0 then
            paintRefs[key]=refs
        else
            paintRefs[key]=nil
            if images[key] and not pinned[key] then
                local image=images[key]
                Field.release(image)
                images[key]=nil
                task.defer(function() image:Destroy() end)
            end
        end
    end
end
local function unload(id,reserved)
    local group=loaded[id]
    local parts={}
    if group.actor then
        parts=Cast.release(id)
    else
        for _,key in group.keys do
            parts[key]=bank[key]
            bank[key]=nil
        end
    end
    loaded[id]=nil
    -- The caller refreshes the affected displays before the next deferred load.
    task.defer(dispose,parts)
    releasePaint(group)
    -- A parked, fully opaque rig has already released both editable
    -- allocations. Disposal is deferred before the next queue pass. Keep
    -- the existing cooldown for every other eviction and all backoff.
    if not (reserved and group.actor and group.independent) then readyAt=os.clock()+.12 end
end
local function load(id)
    local group=requested[id]
    buildId+=1
    local parts={}
    -- Only opaque mesh AND texture clones survive destruction of their templates.
    local independent=true
    local function materialize(k)
        local lib=assert(source[k],"Missing display component "..k)
        local entry=template(k,lib,true)
        entry.part:SetAttribute("ArtBuild",buildId)
        if entry.mesh then independent=false end
        return entry
    end
    retainPaint(group)
    local ok,reason=pcall(function()
        if group.actor then
            local failure
            Cast.prepare(materialize,function(_,partial,cause)
                failure=cause
                dispose(partial)
            end,id)
            assert(Cast.loaded(id),failure or "actor declined")
        else
            if id=="UnifiedHall" then loadImage(catalog,"HallMoon") end
            if id=="h00H" or id=="n008" then loadImage(source[group.keys[1]],"LandmarkMoon") end
            if group.moon then loadImage(group.moon,bolts[id].moon) end
            for _,k in group.keys do parts[k]=materialize(k) end
            for k,v in parts do bank[k]=v end
        end
    end)
    if ok then
        for key in group.paint do
            if not images[key] or images[key].editable then independent=false end
        end
        group.independent=independent
        loaded[id]=group
        failures[id]=nil
        if requested[id]~=group then unload(id) end
        return true
    end
    dispose(parts)
    releasePaint(group)
    -- The camera or scene may have moved during a yielding build.
    -- A superseded request has no retry to fund. Let process yield
    -- for deferred cleanup, then pick from the current priority list.
    if requested[id]~=group then return true end
    local now=os.clock()
    local message=tostring(reason)
    failures[id]=message:sub(1,160)
    if message:find("mesh budget",1,true) or message:find("image budget",1,true) then
        -- A real refusal may be caused by optional atlas residency. Reclaim
        -- those owners first, without lowering geometry quality on that retry.
        lastRefusal=id.." "..failures[id]
        local reclaimed=if heroDesign(id) then Budget.reclaimForActor() else 0
        -- Only repeated, unreclaimed budget refusals qualify. The original
        -- first retry and any reclaimed-atlas retry keep normal priority.
        if reclaimed==0 and heroDesign(id) then
            repeatRefusal=refusedHero==id
            refusedHero=id
        else
            refusedHero,repeatRefusal=nil,false
        end
        if reclaimed>0 then
            blockedUntil=now+.35
            readyAt=blockedUntil
        else
            misses=math.min(misses+1,4)
            blockedUntil=now+2^misses
            recoverAt=blockedUntil+30
            capacity=math.max(22000,math.floor(capacity*.75))
        end
        nextScan=0
        warn("HeroArtAdmission",id,lastRefusal,"optionalBytesReclaimed",reclaimed,"nextRetry",blockedUntil-now)
    else
        denied[id]=now+20
    end
    warn("Display pending",id,reason,"weight limit",capacity)
    return false
end
local function process()
    while os.clock()>=blockedUntil do
        local delay=readyAt-os.clock()
        if delay>0 then
            task.delay(delay,process)
            return
        end
        local pick
        for _,id in priority do
            if requested[id] and not loaded[id] and (denied[id] or 0)<=os.clock() then pick=id break end
        end
        if not pick then break end
        -- One turn within the current admitted set, after the normal
        -- cooldown. A new queue leader always keeps its priority.
        if repeatRefusal and pick==refusedHero and alternateHero
            and P.inView(alternateUnit) and requested[alternateHero] and not loaded[alternateHero]
            and (denied[alternateHero] or 0)<=os.clock() then
            pick=alternateHero
        end
        alternateHero,alternateUnit,repeatRefusal=nil,nil,false
        if pick~=refusedHero then refusedHero=nil end
        inFlight=pick
        local hero=heroDesign(pick)
        if hero then Budget.beginActor() end
        local ok,result=pcall(load,pick)
        if hero then Budget.endActor() end
        inFlight=nil
        if not ok then warn("Art loader failed",pick,result) blockedUntil=os.clock()+2 nextScan=0 end
        if not ok or result or denied[pick] and denied[pick]>os.clock() then
            refusedHero,repeatRefusal=nil,false
        end
        ok=ok and result
        if not ok then break end
        task.wait()
    end
    busy=false
end
-- Neutral vendors can share a visual without sharing an interaction.
local Layout=require(game:GetService("ReplicatedStorage").Shared.Layout)
local sites={
    nC15="SunCitadel", nC16="MoonCitadel", ngme="SunElixir",
    nC12="Outfitter", n006="RelicForge", n00B="WardMarket", n00C="CinderMarket",
}
local function fixed(u)
    local column=Layout.sites[u.x]
    local row=column and column[u.y]
    return row and row[1]==u.code and row[2]==u.t
end
local landmarks={hhou="SunHeart",uzig="MoonHeart",n001="SunWell",n002="MoonWell",h00H="JailSentinel",n008="Vault"}
local function siteKey(u)
    if fixed(u) then return sites[u.code] end
end
function P.prepare()
    if started then return end
    started=true
    for _,name in {"Fir_01","RimeRock_01"} do
        local ok,err=pcall(template,name)
        if not ok then warn("Whitepine fallback",name,err) end
    end
    -- Resolve the two fixed prop surfaces once. A failed probe always uses
    -- the vertex-coloured Alpine design, including after a chunk is rebuilt.
    local deadline=os.clock()+.32
    while os.clock()<deadline do
        Field.render(os.clock())
        local ready=true
        for _,image in images do if not Field.ready(image) then ready=false end end
        if ready then break end
        task.wait()
    end
    for name,entry in bank do
        local key=catalog[name].texture
        if images[key].signal=="loaded" then
            pinned[key]=true
        else
            Static.clear(entry)
            bank[name]=nil
        end
    end
    for key,image in images do
        if not pinned[key] then Field.release(image) image:Destroy() images[key]=nil end
    end
    local extras=require(script.Parent:WaitForChild("Structures02"))
    local fresh=require(script.Parent:WaitForChild("Structures03"))
    index(catalog,false)
    index(extras,false)
    index(fresh,false)
    local district=require(script.Parent:WaitForChild("Buildings03C"))
    local moreTowers=require(script.Parent:WaitForChild("Towers03C"))
    index(district,false)
    index(moreTowers,false)
    for _,name in {"CastData","CastData02","CastData03","CastData04","CastData05","ArmyData"} do index(require(script.Parent:WaitForChild(name)),true) end
    -- The seven retired variants are absent from FieldData. Reject future reimports.
    local field=require(script.Parent:WaitForChild("FieldData"))
    for key,r in field do
        if r.triangles and key:sub(1,5)~="lite_" then
            local id=key:sub(1,4)
            source[key]=field
            groups[id]=groups[id] or {actor=true,keys={}}
            table.insert(groups[id].keys,key)
        end
    end
    for code,spec in bolts do
        groups[code]={keys={spec.base,spec.weapon},moon=if extras[spec.moon] then extras elseif fresh[spec.moon] then fresh else moreTowers}
    end
    groups.UnifiedHall={keys={"UnifiedHall"}}
    for _,key in sites do groups[key]={keys={key}} end
    for code,key in landmarks do groups[code]={keys={key}} end
    groups.n007={keys={"n007_Body","n007_LeftLeg","n007_RightLeg","n007_LeftArm","n007_RightArm"}}
    for id,group in groups do
        local weight=0
        group.paint={}
        if id=="UnifiedHall" then group.paint.HallMoon=true end
        if id=="h00H" or id=="n008" then group.paint.LandmarkMoon=true end
        if group.moon then group.paint[bolts[id].moon]=true end
        for _,k in group.keys do
            local r=source[k] and source[k][k]
            if not r then
                denied[id]=math.huge
                warn("Missing display component",id,k)
                break
            end
            group.paint[r.texture]=true
            weight+=r.triangles+.4*(weld[k] or r.vertices)
        end
        group.weight=weight
    end
end
local function hallBay(u)
    return u.code=="nC05" and fixed(u)
end
P.isHallBay=hallBay
local function identity(u)
    if hallBay(u) then return "UnifiedHall" end
    return siteKey(u) or u.code
end
-- Only the five fixed designs at the player's own destination. Neither a
-- player-built shop nor a training enemy with a matching code qualifies.
function P.home(u)
    if not u.building or (homeTeam~=1 and homeTeam~=2) then return false end
    return Layout.zone(u.x,u.y)==homeTeam and fixed(u)
end
function P.warm(u)
    if not P.home(u) then return false end
    local g=loaded[identity(u)]
    return g and g.independent and P.fieldReady(u)
end
-- Borrow only parts already owned by a complete live opaque model. No
-- second template bank. Never copy a position, tint, attachment or pose.
local live={}
local function design(id,team)
    return if bolts[id] then id..":"..team else id
end
local function sample(id,team)
    local ref=live[design(id,team)]
    if ref and (ref.reserve or ref.parked or ref.model.Parent) then return ref.parts end
end
function P.record(a,u)
    local id=u.code
    local g=groups[id]
    if not g or not (g.actor or id=="n007" or bolts[id]) then
        if a.opaque==nil then
            local mounted=loaded[identity(u)]
            a.opaque=mounted~=nil and mounted.independent==true
        end
        return
    end
    if a.opaque==nil then a.opaque=g.independent==true end
    if not a.opaque then return end
    local key=design(id,u.t)
    if not a.reference and not sample(id,u.t) then
        if not g.independent then return end
        local map={}
        for _,part in a.m:GetDescendants() do
            if part:IsA("MeshPart") and part:GetAttribute("PilotTriangles") then map[part.Name]=part end
        end
        local parts={}
        for _,name in g.keys do
            local part=map[name]
            if not part or part:GetAttribute("ArtStorage")~="Opaque" then return end
            local row=source[name][name]
            local socket=if g.actor then name:sub(6) else name
            parts[socket]={part=part,size=V(unpack(row.size)),offset=V(unpack(row.origin)),pivot=V(unpack(row.pivot))}
        end
        a.reference={model=a.m,parts=parts}
    end
    if a.reference then live[key]=a.reference end
end
function P.rig(id)
    if not loaded[id] and groups[id] and groups[id].actor then return sample(id) end
end
function P.detailed(u)
    local id=identity(u)
    return loaded[id]~=nil or (id~=nil and sample(id,u.t)~=nil)
end
-- Gate by the actual paint owner, including the alternate Moon atlas.
-- Opaque live donors already passed their original admission check.
local function alternate(id,team)
    if team~=2 then return end
    if bolts[id] then return bolts[id].moon end
    if id=="UnifiedHall" then return "HallMoon" end
    if id=="h00H" or id=="n008" then return "LandmarkMoon" end
end
function P.fieldReady(u)
    local id=identity(u)
    local g=loaded[id]
    if not g then
        local donor=id and sample(id,u.t)
        if not donor then return false end
        local ref=live[design(id,u.t)]
        if not ref.reserve then return true end
        -- The countdown parks a CPU-complete rig before any world mount.
        if not donor.Body then return false end
        ref.paint=ref.paint or {content=donor.Body.part.TextureContent}
        return Field.ready(ref.paint)
    end
    local alt=alternate(id,u.t)
    if alt then return Field.ready(images[alt]) end
    for _,name in g.keys do
        if not Field.ready(images[source[name][name].texture]) then return false end
    end
    return true
end

-- Validate the clone itself. A completed opaque clone may outlive its bank slot.
function P.standParts(id,model)
    local parts,found={},{}
    local generation
    for _,p in model:GetDescendants() do
        if not p:IsA("MeshPart") then continue end
        local name=p.Name
        assert(p.RenderFidelity==Enum.RenderFidelity.Precise,"unapproved stand fidelity")
        local mode=p.TextureContent.SourceType.Name
        assert(mode=="Opaque" or mode=="Object","missing stand texture")
        assert(p:GetAttribute("ArtAtlas")==id.."Color","unexpected stand atlas")
        generation=generation or p:GetAttribute("ArtBuild")
        assert(generation and generation==p:GetAttribute("ArtBuild"),"mixed stand builds")
        assert(not found[name],"duplicate stand part")
        found[name]=true
        table.insert(parts,p)
    end
    local keys=groups[id].keys
    assert(#parts==#keys and #parts>0,"incomplete stand")
    for _,name in keys do assert(found[name],"missing "..name) end
    return parts
end

-- Remember only the exact owner that passed the stand probe. A newer
-- generation with the same code must pass its own check.
function P.standLoaded(id,parts)
    local group=loaded[id]
    if not group or not group.actor then return end
    local owner=images[id.."Color"]
    if not owner then return end
    if owner.content~=parts[1].TextureContent then return end
    Field.release(owner)
    owner.signal="loaded"
end

function P.heroFallbackReason(u)
    local id=identity(u)
    if failures[id] then return "admission: "..failures[id] end
    if loaded[id] then
        local owner=images[id.."Color"]
        return "texture: "..tostring(owner and owner.signal or "probe not ready")
    end
    if inFlight==id then return "constructing exact mesh" end
    if requested[id] then return "in admission queue" end
    if sample(id,u.t) then return "donor texture probe" end
    return "waiting for geometry capacity"
end
function P.standStatus(id)
    local state=if loaded[id] then "cached" elseif inFlight==id then "building"
        elseif sample(id) then "donor" elseif requested[id] then "queued" else "outside"
    local owner=images[id.."Color"]
    return state,"paintSignal",owner and owner.signal,"inFlight",inFlight,"cap",capacity,"blocked",os.clock()<blockedUntil,
        "failure",failures[id] or (os.clock()<blockedUntil and lastRefusal) or "-"
end

-- The warm-up world contains no Layout.placed units. Queue only public
-- destination templates here, never an actor, hit target, or second cache.
local courts={
    {"SunCitadel","SunElixir","UnifiedHall","n001","n002"},
    {"MoonCitadel","SunElixir","UnifiedHall","n001","n002"},
}
-- The selected pawn, sparring hero and match hero have different UIDs.
-- Only use codes the client already received. Never retain a former actor
-- after fog/removal. A parked neutral rig has no parent or unit metadata.
local public,publicReady,publicTotal={},0,0
local preparing
-- Only the committed list can trigger an acknowledgement. A lobby pick
-- can still change at lock and a requested/partial template is not a rig.
local function commitment(s)
    local p=s.preparation
    if s.phase~="countdown" or s.training or s.warmup or type(p)~="table" then return end
    if type(p.token)~="string" or p.token=="" or type(p.designs)~="table" then return end
    if #p.designs~=10 or type(p.secondsLeft)~="number" or not (p.secondsLeft>0 and p.secondsLeft<=4) then return end
    local ids={}
    for i=1,#p.designs do
        local id=p.designs[i]
        if type(id)~="string" or ids[id] or not groups[id] or not groups[id].actor then return end
        ids[id]=true
    end
    return ids
end
function P.prepared(s,edge)
    local p=s.preparation
    if not preparing or not p or p.token~=preparing then return 0,0 end
    local ready=0
    for id in public do
        local a=edge["pick/"..id]
        if not a or not a.reference or a.m.Parent or not a.reference.reserve then continue end
        local parts=a.reference.parts
        if not Cast.ready({hero=true,code=id},parts) then continue end
        local complete=true
        for _,name in groups[id].keys do
            local d=parts[name:sub(6)]
            if not d or not d.part:IsDescendantOf(a.m) or d.part:GetAttribute("ArtStorage")~="Opaque" then
                complete=false
                break
            end
        end
        if complete and parts.Body then
            local ref=a.reference
            ref.paint=ref.paint or {content=parts.Body.part.TextureContent}
            if Field.ready(ref.paint) then ready+=1 end
        end
    end
    return ready,publicTotal
end
local lastCenter
local function prepareRoster(s,actors,edge,seen)
    local committed=commitment(s)
    local token=committed and s.preparation.token
    if token~=preparing then nextScan=0 end
    preparing=token
    local wanted=committed or {}
    publicReady,publicTotal=0,0
    local selecting=s.warmup or s.phase=="lobby" or s.phase=="countdown"
    if committed then
        publicTotal=#s.preparation.designs
    elseif not s.training and (selecting or s.phase=="fight") then
        for _,row in (if selecting then s.players else s.heroes) or {} do
            local id=row.code
            if id and not wanted[id] and groups[id] and groups[id].actor then
                wanted[id]=true
                publicTotal+=1
                if publicTotal==10 then break end
            end
        end
    end
    -- A changed public roster should not wait for the periodic re-rank.
    for id in public do if not wanted[id] then nextScan=0 end end
    for id in wanted do if not public[id] then nextScan=0 end end
    public=wanted
    if not edge then return end
    local saved,total=0,0
    for key,a in edge do
        if a.reserve then
            if not wanted[a.reserve] or (not preparing and sample(a.reserve)) then
                if a.reference.paint then Field.release(a.reference.paint) end
                a.m:Destroy()
                edge[key]=nil
                continue
            end
            live[a.reserve]=a.reference
        end
        total+=1
        if not a.home then saved+=1 end
    end
    if not next(wanted) then return false end
    -- A previous UID can lend opaque geometry during this update only.
    for uid,a in actors do
        if wanted[a.code] and not seen[uid] and a.detail and a.opaque and not sample(a.code) then
            P.record(a,{code=a.code})
        end
    end
    -- Keep a neutral rig even for current warm-up actors. Their UIDs and
    -- models may disappear before the first real match snapshot.
    local budget=if preparing then 2 else 1
    for id in wanted do
        if loaded[id] or sample(id) then publicReady+=1 end
        if (seen[id] and not preparing) or edge["pick/"..id] or not groups[id].independent
            or total>=24 or saved>=14 or budget==0 or capacity<ceiling or os.clock()<blockedUntil then continue end
        -- Share the 24 parked-display limit, leaving ten home slots.
        -- Only the existing serial loader can create new mesh/image Content.
        local donor=sample(id)
        if not loaded[id] and not donor then continue end
        budget-=1
        local a={m=Instance.new("Model"),reserve=id}
        local old=live[id]
        live[id]=nil
        local ok=pcall(function()
            Cast.figure(a.m,id,1,false,donor)
            P.record(a,{code=id})
        end)
        if ok and a.reference then
            total+=1
            saved+=1
            a.reference.reserve=true
            edge["pick/"..id]=a
            nextScan=0
        else
            live[id]=old
            a.m:Destroy()
        end
    end
    return saved<14 and total<24
end
-- Culling remains a visibility decision only. A non-hero past the
-- nominal radius still needs its actual display if visible at wide zoom.
function P.inView(u)
    local camera=workspace.CurrentCamera
    if not camera then return false end
    local _,shown=camera:WorldToViewportPoint(V(u.x/16,if u.building then 6 else 3,-u.y/16))
    if shown or not u.building then return shown end
    local _,high=camera:WorldToViewportPoint(V(u.x/16,24,-u.y/16))
    return high
end
-- Editable-only clients can otherwise pin a whole template budget behind the
-- camera. Opaque clones always stay mounted. Never reclaim a visible statue.
local nextGalleryCheck,reserveUntil=0,0
local lastGalleryRelief=0
function P.galleryRelease(stands)
    if not stands[1] or not stands[1].pad.gallery then return end
    local now=os.clock()
    local camera=workspace.CurrentCamera
    if not camera or now<nextGalleryCheck then return end
    nextGalleryCheck=now+.25
    local used,slots=0,0
    for _,entry in stands do
        local group=loaded[entry.pad.code]
        if entry.detail and group and not group.independent then
            used+=group.weight
            slots+=#group.keys
        end
    end
    if slots==0 then return end
    local viewport=camera.ViewportSize
    local focal=viewport.Y*.5/math.tan(math.rad(camera.FieldOfView*.5))
    local blocked=false
    local allocationBlocked=false
    local oldest
    for _,entry in stands do
        local p=entry.pad
        local id=p.code
        local g=groups[id]
        if not g then continue end
        local center=V(p.modelX/16,p.lift+5,-p.modelY/16)
        local pixel,shown=camera:WorldToViewportPoint(center)
        if not entry.detail and not entry.staging and not loaded[id] and shown
            and (denied[id] or 0)<=now and g.weight<=capacity then
            if used+g.weight>capacity or slots+#g.keys>slotLimit then blocked=true end
            -- A real allocation can fail below both software limits. Use
            -- only the current shown request after two unreclaimed refusals.
            if stands==lastStands and repeatRefusal and refusedHero==id
                and requested[id]==g and now<blockedUntil and lastGalleryRelief~=blockedUntil then
                allocationBlocked=true
            end
        end
        if not entry.detail or entry.staging or not loaded[id] or g.independent then continue end
        -- Include the weapon, breathing motion, edge of frame and a pan buffer.
        local margin=20*focal/math.max(1,pixel.Z-20)+viewport.X*.12
        local clear=pixel.Z < -20 or (pixel.Z>20 and
            (pixel.X < -margin or pixel.X>viewport.X+margin or pixel.Y < -margin or pixel.Y>viewport.Y+margin))
        if not clear or shown then
            entry.outSince=nil
        else
            entry.outSince=entry.outSince or now
            if now-entry.outSince>=1.25 and (not oldest or entry.outSince<oldest.outSince) then oldest=entry end
        end
    end
    if blocked then reserveUntil=math.max(reserveUntil,now+.9) end
    if (blocked or allocationBlocked) and oldest then
        -- One extra release per backoff window. Keep normal cap-driven
        -- releases independent and leave all visible/opaque owners alone.
        if allocationBlocked then
            lastGalleryRelief=blockedUntil
            reserveUntil=math.max(reserveUntil,blockedUntil+.9)
        end
        nextScan=0
        return oldest
    end
end

-- Bound the wait for a large site competing with a stream of cheap templates.
-- Only four keys persist. Budget checks remain in the normal admission pass.
local largeSites={UnifiedHall=true,SunElixir=true,SunCitadel=true,Outfitter=true}
local waitingSince={}
local turn,turnUntil=nil,0
local function prioritizeSite(needed,now,ranks)
    for id in largeSites do
        if needed[id] and ranks[id] then
            waitingSince[id]=waitingSince[id] or now
        else
            waitingSince[id]=nil
        end
    end
    if turn and (not waitingSince[turn] or now>=turnUntil) then
        if waitingSince[turn] then waitingSince[turn]=now end
        turn=nil
    end
    if now<blockedUntil then return end
    if not turn then
        for id,since in waitingSince do
            if now-since>=1 and (not turn or since<waitingSince[turn]
                or (since==waitingSince[turn] and id<turn)) then
                turn=id
            end
        end
        if turn then turnUntil=now+4 end
    end
    if turn then
        -- Own and visible missing heroes score at most -1320. Keep them
        -- and the in-flight load ahead of this turn. No admission bypass.
        ranks[turn]=math.min(ranks[turn],-960)
    end
end

function P.observe(s,center,stands,actors,previews,edge)
    P.inField=s.phase=="fight"
    homeTeam=(s.self and s.self.t) or (s.preparation and homeTeam)
    table.clear(live)
    local seen={}
    for _,u in s.units do
        if u.hero then seen[u.code],seen[u.uid]=true,true end
        if not homeTeam and u.mine then homeTeam=if s.mode=="Enemy" then 3-u.t else u.t end
        local a=actors[u.uid]
        if a and a.detail and a.code==u.code and a.artTeam==u.t and a.mine==u.mine then
            if a.reference then a.reference.parked=nil end
            P.record(a,u)
        elseif edge and edge[u.uid] then
            -- Across-portal donors are detached, not dead. Reauthorize against
            -- this snapshot only. No copy or pool beyond the existing 24 slots.
            local prior=edge[u.uid]
            if prior.across and prior.opaque and prior.reference and prior.code==u.code
                and prior.artTeam==u.t and prior.mine==u.mine then
                local key=design(u.code,u.t)
                prior.reference.parked=true
                live[key]=live[key] or prior.reference
            end
        end
    end
    local canPark=prepareRoster(s,actors,edge,seen)
    local now=os.clock()
    if lastStands~=stands then
        lastStands=stands
        nextScan=0
    end
    if now<nextScan and lastCenter and vector.magnitude(center-lastCenter)<40 then return end
    lastCenter=center
    nextScan=now+(if #stands>0 then .15 else .24)
    -- Recover gradually after a quiet interval or a change of scene.
    if capacity<ceiling and now>=recoverAt then
        capacity=math.min(ceiling,capacity+4000)
        misses=math.max(0,misses-1)
        recoverAt=now+30
    end
    -- Live opaque clones own their Content. Rank missing displays ahead of
    -- spare templates. Editable-backed clones still need the original owner.
    local ranks,order,pinnedLive={},{},{}
    local missingHeroes={}
    local neededSites={}
    local open=24
    for _ in edge or {} do open-=1 end
    local function consider(id,x,y,bonus,mounted,home)
        if not id or not groups[id] or (denied[id] or 0)>now then return end
        local resident=loaded[id]
        local dist=(V(x/16,0,-y/16)-center).Magnitude
        if mounted and resident and not resident.independent then pinnedLive[id]=true end
        if mounted and not resident then return end
        -- Use the normal serial queue and its existing caps. Prioritize the
        -- owner first. Stop speculative loading on backoff or editable storage.
        if home and open>0 and not mounted and capacity==ceiling and groups[id].independent~=false then
            if dist>225 then dist=45 bonus=0 end
        end
        if not pinnedLive[id] and dist>280 and bonus<200 then return end
        if dist>225 and mounted and not pinnedLive[id] then return end
        if bonus>=200 then dist=math.min(dist,180) end
        local rank=if mounted then 500+dist else dist-bonus-(resident and 24 or 0)
        if dist>225 and bonus<200 then rank+=720 end
        -- Do not discard a still-needed in-flight set on the last yield.
        if not mounted and id==inFlight then rank=math.min(rank,-1000) end
        -- Give a finished set one chance to mount before the first fight
        -- re-rank can evict it in favor of ten arriving heroes.
        if home and resident and not mounted and dist<=225 then
            rank=-300
            -- Reclaim these slots on the next snapshot after the live clones mount.
            if resident.independent then nextScan=0 end
        end
        if not ranks[id] then table.insert(order,id) end
        ranks[id]=math.min(ranks[id] or math.huge,rank)
    end
    for _,entry in stands do
        local pad=entry.pad
        local mounted=entry.detail or entry.staging
        if not pad.code or (entry.taken and not mounted) then continue end
        local bonus=0
        local camera=workspace.CurrentCamera
        if camera and not mounted then
            local point=V(pad.modelX/16,(pad.lift or 0)+4,-pad.modelY/16)
            local pixel,shown=camera:WorldToViewportPoint(point)
            if shown then
                local width=math.max(1,camera.ViewportSize.X)
                bonus=325-100*math.abs(pixel.X/width-.5)
            end
        end
        -- Do not let a smaller offscreen template take the just-freed slot
        -- before the complete visible set can fit.
        if pad.gallery and not mounted and bonus==0 and now<reserveUntil then continue end
        if entry.deferred then
            if bonus==0 then continue end
            entry.deferred=nil
        end
        consider(pad.code,pad.modelX,pad.modelY,bonus,mounted)
    end
    for _,u in s.units do
        local id=identity(u)
        local own=u.mine or (s.self and s.self.uid==u.uid)
        local a=actors[u.uid] or (edge and edge[u.uid])
        local mountedActor=a and a.detail and a.code==u.code and a.mine==u.mine and a.artTeam==u.t
        local donor=sample(id,u.t)
        local mounted=mountedActor or donor~=nil
        local bonus=if own then 650 elseif u.building and not bolts[id] then 40 elseif u.building then 18 else 0
        -- Missing own/visible heroes outrank speculative countdown donors,
        -- towers and waves; current opaque rigs are never downgraded.
        local visible=(not mountedActor and groups[id] and P.inView(u))
        if u.hero and not mountedActor and groups[id] and (own or visible) then
            bonus=if own then 2200 else 1500
            missingHeroes[id]={unit=u,donor=donor~=nil}
        elseif not own and visible then
            bonus=if u.building then 245 else 220
        end
        if P.inField and largeSites[id] and not mounted and
            (P.inView(u) or (V(u.x/16,0,-u.y/16)-center).Magnitude<=225) then
            neededSites[id]=true
        end
        consider(id,u.x,u.y,bonus,mounted,P.home(u))
    end
    -- Visible heroes, troops and towers first. Offscreen designs only
    -- come from confirmed seats / public scoreboard, never guessed bot IDs.
    if preparing and canPark and capacity==ceiling and now>=blockedUntil then
        for id in public do
            if not edge["pick/"..id] and not sample(id) and groups[id].independent~=false then
                consider(id,center.X*16,-center.Z*16,if seen[id] then 950 else 850,false)
            end
        end
    elseif canPark and capacity==ceiling and now>=blockedUntil then
        for id in public do
            if not seen[id] and not sample(id) and groups[id].independent~=false then
                consider(id,center.X*16,-center.Z*16,-38,false)
            end
        end
    end
    local court=courts[homeTeam]
    if court and (preparing or s.warmup or s.phase=="lobby" or s.phase=="countdown") and capacity==ceiling and now>=blockedUntil then
        -- Behind active subjects and draft statues. No wait on Ready or warp.
        for _,id in court do
            if preparing and capacity==ceiling and groups[id].independent~=false then
                -- Keep a warm courtyard. Prepare the six shared bays only
                -- with six heroes ready and more than two seconds left.
                local room=id=="UnifiedHall" and publicReady>=6 and s.preparation.secondsLeft>=3
                consider(id,center.X*16,-center.Z*16,if loaded[id] or room then 900 else 700,false)
            elseif not ranks[id] and groups[id] and groups[id].independent~=false then
                consider(id,center.X*16,-center.Z*16,-80,false,false)
            end
        end
    end
    for _,view in previews or {} do
        local u=view.unit
        if view.mounted then
            consider(u.code,center.X*16,-center.Z*16,0,true)
        else
            consider(u.code,center.X*16,-center.Z*16,65,false)
        end
    end
    prioritizeSite(neededSites,now,ranks)
    table.sort(order,function(a,b) if ranks[a]==ranks[b] then return a<b end return ranks[a]<ranks[b] end)
    local keep={}
    local remaining,slots=capacity,slotLimit
    -- Reserve enough software admission capacity for at least one full hero
    -- even if the existing non-hero templates cannot be frozen into opaque content.
    -- Actual API memory may still be tighter; never raise the device cap.
    local nonHeroWeight,nonHeroSlots=0,0
    local spareWeight,spareSlots=12000,8
    for id in pinnedLive do
        local g=loaded[id]
        keep[id]=g
        remaining-=g.weight
        slots-=#g.keys
        if not heroDesign(id) then nonHeroWeight+=g.weight nonHeroSlots+=#g.keys end
    end
    for _,id in order do
        if keep[id] then continue end
        local chosen=groups[id]
        local priorityHero=heroDesign(id)
        local fitsNonHero=nonHeroWeight+chosen.weight<=math.max(0,capacity-spareWeight)
            and nonHeroSlots+#chosen.keys<=slotLimit-spareSlots
        if chosen.weight<=remaining and #chosen.keys<=slots and (priorityHero or fitsNonHero) then
            keep[id]=chosen
            remaining-=chosen.weight
            slots-=#chosen.keys
            if not priorityHero then nonHeroWeight+=chosen.weight nonHeroSlots+=#chosen.keys end
        end
    end
    requested,priority=keep,order
    alternateHero,alternateUnit=nil,nil
    if repeatRefusal and keep[refusedHero] then
        for _,id in order do
            local row=missingHeroes[id]
            if row and id~=refusedHero and keep[id] and not loaded[id]
                and not row.donor and heroDesign(id) and P.inView(row.unit) then
                alternateHero,alternateUnit=id,row.unit
                break
            end
        end
    end
    local urgent=false
    for id,row in missingHeroes do
        if (keep[id] or row.donor) and not P.fieldReady(row.unit) and (denied[id] or 0)<=now then urgent=true break end
    end
    Budget.setActorDemand(urgent)
    for id in loaded do
        if keep[id]~=loaded[id] then
            unload(id,preparing and edge and edge["pick/"..id])
        end
    end
    if not busy and now>=blockedUntil then
        busy=true
        task.defer(process)
    end
end


local studio=game:GetService("RunService"):IsStudio()
local observed={}
local function note(part)
    if not studio then return end
    local mode=part:GetAttribute("ArtStorage") or "unknown"
    if observed[part.Name]==mode then return end
    observed[part.Name]=mode
    print("Frostbound mounted",part.Name,mode,part.RenderFidelity.Name)
end
local nextProp=0
local function mount(name,container,cf,sz)
    local d=bank[name]
    if not d and name:sub(1,5)=="n007_" then
        local donor=sample("n007")
        d=donor and donor[name]
    end
    if not d then return false end
    local part=d.part:Clone()
    if d.size then part:ClearAllChildren() part.Size=d.size end
    part.Size*=sz
    part.CFrame=cf*F(d.offset*sz)
    part.Parent=container
    note(part)
    if studio and os.clock()>=nextProp and workspace:GetAttribute("FrostboundFieldTrace")==name then
        nextProp=os.clock()+.25
        print("Prop319",name,os.clock(),part.Position,part:GetAttribute("ArtAtlas"),
            part.TextureContent.SourceType.Name,part:GetAttribute("ArtStorage"),part.RenderFidelity.Name)
    end
    return true
end
-- Two views of one baked display. Put the original outer faces at the
-- exact old Z limits and turn the rear half about the *mesh* center, not
-- the actor pivot. Both faces inherit the same texture, including HallMoon.
local function shopBody(item,key,team,pivot,parent,paint)
    local front=item.part:Clone()
    if paint then front.TextureContent=paint front:SetAttribute("ArtAtlas","HallMoon") end
    -- Stretch only the authored home storefront, never its query parts.
    local scale=V(1,1,1)
    if key=="UnifiedHall" then
        scale=V(1.06,1,1.38)
    elseif key=="SunElixir" or key=="SunCitadel" or key=="MoonCitadel" then
        scale=V(1.18,1,1.24)
    end
    front.Size*=scale
    local offset=item.offset*scale
    -- Seat both faces and their trim on one level, non-interactive sill.
    -- Snow crests are below .059; court stone tops are below .29.
    local field=key=="Outfitter" or key=="WardMarket" or key=="CinderMarket" or key=="RelicForge"
    local top=if field then .22 else .34
    local sill=Instance.new("Part")
    sill.Name="Shop footing"
    sill.Anchored=true
    sill.CanTouch,sill.CanCollide,sill.CanQuery=false,false,false
    sill.Material=Enum.Material.Slate
    sill.Color=Color3.fromRGB(83,89,102)
    sill.Size=V(front.Size.X+.42,top+.34,front.Size.Z+.42)
    sill.CFrame=pivot*F(offset.X,(top-.34)/2,offset.Z)
    pivot*=F(0,top-(offset.Y-front.Size.Y/2),0)
    local d=front.Size.Z*.25
    front.Size*=V(1,1,.5)
    local rear=front:Clone()
    local center=pivot*F(offset)
    front.CFrame=center*F(0,0,d)
    rear.CFrame=center*CFrame.Angles(0,math.pi,0)*F(0,0,d)
    rear.Name=key.." rear"
    -- A hall is parked or destroyed as a unit. Never clone its children,
    -- query parts, signs or vendor metadata.
    local host=parent or front
    sill.Parent=host
    rear.Parent=host
    front.Parent=parent
    note(front)
    -- The same half-depth mapping for each ornament keeps the fascia,
    -- roof props and glint tips registered to the corresponding body.
    local shift=F(-offset*V(1,1,.5))
    Facade.dress(host,key,team,front.CFrame*shift,true,scale)
    Facade.dress(host,key,team,rear.CFrame*shift,true,scale)
    return front
end
-- The six source vendors on each side share one visible, non-queryable facade.
local facades={}
local function fieldRoot(u,m)
    return (hallBay(u) and facades[u.t]) or m
end

-- UnifiedHall uses a MeshPart root. Outfitter and Vault are Models
-- whose catalog names also match their detailed child meshes.
local function fieldPart(root,name)
    if root.Name==name and root:IsA("MeshPart") then return root end
    return root:FindFirstChild(name,true)
end

function P.validateField(u,m)
    local id=identity(u)
    local g=groups[id]
    if not g or not m.Parent or m:FindFirstChild("Awaiting mesh",true) then return false end
    if (hallBay(u) or siteKey(u)) and not m:GetAttribute("PilotShopSurface") then return false end
    local root=fieldRoot(u,m)
    local generation
    for _,name in g.keys do
        local part=fieldPart(root,name)
        if not part or not part:IsA("MeshPart") then return false end
        if part.RenderFidelity~=Enum.RenderFidelity.Precise then return false end
        local kind=part.TextureContent.SourceType.Name
        if kind~="Object" and kind~="Opaque" then return false end
        local atlas=alternate(id,u.t) or source[name][name].texture
        if part:GetAttribute("ArtAtlas")~=atlas then return false end
        generation=generation or part:GetAttribute("ArtBuild")
        if not generation or generation~=part:GetAttribute("ArtBuild") then return false end
    end
    return true
end

function P.describeField(u,m)
    local id=identity(u)
    local g=groups[id]
    if not g then return "procedural" end
    local name=g.keys[1]
    local root=fieldRoot(u,m)
    local part=fieldPart(root,name)
    local key=alternate(id,u.t) or source[name][name].texture
    local ref=live[design(id,u.t)]
    local image=images[key] or (ref and ref.paint)
    if part and not part:IsA("MeshPart") then part=nil end
    return "design",id,"build",part and part:GetAttribute("ArtBuild"),
        "atlas",key,"binding",part and part.TextureContent.SourceType.Name,
        "storage",part and part:GetAttribute("ArtStorage"),
        "fidelity",part and part.RenderFidelity.Name,
        "ownerSignal",image and image.signal or "unobserved",P.standStatus(id)
end
local function hall(u,root)
    local team=u.t
    local item=bank.UnifiedHall
    if not item or not root or (team==2 and not images.HallMoon) then return false end
    if facades[team] then return true end
    local site=Layout.halls[team]
    local pivot=F(site.x/16,0,-site.y/16)
    local part=shopBody(item,"UnifiedHall",team,pivot,nil,team==2 and images.HallMoon.content)
    part.Parent=root
    facades[team]=part
    return true
end
function P.shopHighlight(model)
    return facades[model:GetAttribute("HallTeam")] or model
end
function P.trimHalls(visible,parked,root)
    for team,part in facades do
        if visible[team] then
            if not part.Parent then part.Parent=root end
        elseif parked[team] then
            part.Parent=nil
        else
            facades[team]=nil
            part:Destroy()
        end
    end
end
function P.shopSurface(m,u,foundation,root)
    local bay=hallBay(u)
    local key=if bay then "UnifiedHall" else siteKey(u)
    -- This model is still detached. Retain exact vendor target dimensions
    -- but remove all visual contribution, including old shop effects.
    local query={}
    for _,b in m:GetDescendants() do
        if b:IsA("Light") or b:IsA("ParticleEmitter") or b:IsA("Smoke") then
            b:Destroy()
        elseif b:IsA("BasePart") and b~=foundation and b~=m.PrimaryPart then
            b.Transparency=1
            b.CastShadow=false
            if b.CanQuery and b:GetAttribute("Vendor")==u.uid then table.insert(query,b) end
        end
    end
    if #query==0 or m:GetAttribute("FieldPending") or not key or not bank[key] then return false end
    if bay then
        if not hall(u,root) then return false end
        m:SetAttribute("HallTeam",u.t)
        local sign=m:FindFirstChild("ShopName",true)
        if sign then sign.StudsOffsetWorldSpace=V(8,25.36,-2.3) end
    else
        shopBody(bank[key],key,u.t,F(),m)
        local sign=m:FindFirstChild("ShopName",true)
        if sign then
            local fort=key=="SunCitadel" or key=="MoonCitadel"
            sign.StudsOffsetWorldSpace=if fort then V(0,24.42,-1.95) else V(0,21.77,-2.32)
        end
    end
    m:SetAttribute("PilotShopSurface",true)
    return true
end


function P.landmark(m,u)
    if m:GetAttribute("FieldPending") then return false end
    local name=landmarks[u.code]
    local item=name and bank[name]
    if not item then return false end
    local repaint=u.t==2 and (u.code=="h00H" or u.code=="n008")
    if repaint and not images.LandmarkMoon then return false end
    local part=item.part:Clone()
    if repaint then
        part.TextureContent=images.LandmarkMoon.content
        part:SetAttribute("ArtAtlas","LandmarkMoon")
    end
    part.CFrame=F(item.offset)
    part.Parent=m
    note(part)
    Facade.dress(m,name,u.t,F())
    return true
end
-- Fixed map placement, independent of viewer position or graphics setting.
function P.whitepineZone(x,z)
    return (math.abs(z-264)<42 and x>-246 and x<229) or Layout.zone(x*16,-z*16)==1
end
function P.fir(target,cf,size) return mount("Fir_01",target,cf,size) end
function P.rock(target,cf,size) return mount("RimeRock_01",target,cf,size) end
function P.bolt(model,code,team)
    if model:GetAttribute("FieldPending") then return nil end
    local spec=bolts[code]
    if not spec or (team~=1 and team~=2) then return nil end
    local base,head=bank[spec.base],bank[spec.weapon]
    local borrowed
    if not (base and head) then
        borrowed=sample(code,team)
        if not borrowed then return nil end
        base,head=borrowed[spec.base],borrowed[spec.weapon]
    end
    local moon=team==2 and not borrowed
    if moon and not images[spec.moon] then return nil end
    local foot=base.part:Clone()
    local weapon=head.part:Clone()
    if borrowed then
        foot:ClearAllChildren()
        weapon:ClearAllChildren()
        foot.LocalTransparencyModifier,weapon.LocalTransparencyModifier=0,0
        foot.Size,weapon.Size=base.size,head.size
    end
    if moon then
        local paint=images[spec.moon].content
        foot.TextureContent=paint
        weapon.TextureContent=paint
        foot:SetAttribute("ArtAtlas",spec.moon)
        weapon:SetAttribute("ArtAtlas",spec.moon)
    end
    local scale=spec.scale
    local baseSize=V(spec.width,1,spec.width)*scale
    foot.Size*=baseSize
    foot.CFrame=F(base.offset*baseSize)
    foot.Parent=model
    local turret=Instance.new("Model")
    -- Only a rotating mount should receive Towers.fire yaw and forward reach.
    turret.Name=if spec.fixed then "Brazier" else "Weapon"
    local pivot=F(head.pivot*scale)
    local k=scale*spec.head
    weapon.Size*=k
    weapon.CFrame=pivot*F((head.offset-head.pivot)*k)
    weapon.Parent=turret
    note(foot)
    note(weapon)
    turret.WorldPivot=pivot
    turret:PivotTo(pivot*CFrame.Angles(0,if team==2 then spec.moonYaw else spec.sunYaw,0))
    turret.Parent=model
    return spec.top
end

function P.hasSentinel()
    return sample("n007") or (bank.n007_Body and bank.n007_LeftLeg and bank.n007_RightLeg and bank.n007_LeftArm and bank.n007_RightArm)
end
function P.sentinel(m,s)
    local rig={kind="fists",arms={}}
    mount("n007_Body",m,F(),s)
    for _,name in {"LeftLeg","RightLeg","LeftArm","RightArm"} do
        local id="n007_"..name
        local piece=Instance.new("Model")
        piece.Name=name
        piece.Parent=m
        mount(id,piece,F(),s)
        local pivot=F((bank[id] or sample("n007")[id]).pivot*s)
        piece.WorldPivot=pivot
        local limbs=if name:find("Arm") then rig.arms else rig
        limbs[if name:find("Left") then -1 else 1]={group=piece,at=pivot}
    end
    return 6.68*s,false,rig,nil,s
end
-- Read only, sampled on record-long frames during D01 capture.
function P.pendingDetail(now)
    local count=0
    for id,group in requested do
        if loaded[id]~=group then count+=1 end
    end
    return count,busy,now<blockedUntil
end
-- Opt-in Studio observation. Sample actual local displays after mounting.
-- One 15-second window per activation of the existing D01 switch.
local trace
function P.trace(s,actors,center,now)
    if not studio then return end
    if workspace:GetAttribute("FrostboundD01")~=true then trace=nil return end
    trace=trace or {start=now,next=0}
    if now-trace.start>15 then return end
    local phase=if s.warmup then "warm" elseif s.training then "training" else s.phase
    local jump=trace.center and (center-trace.center).Magnitude>58
    trace.center=center
    if now<trace.next and phase==trace.phase and not jump then return end
    local previous=trace.phase==phase and trace.last or {}
    local last,up,down={},0,0
    trace.next,trace.phase,trace.last=now+.5,phase,last
    local ready,home,total,hero,troop,tower,shop=0,0,0,0,0,0,0
    for _,id in courts[homeTeam] or {} do if loaded[id] then ready+=1 end end
    for _,u in s.units do
        local a=actors[u.uid]
        if not a or not a.m.Parent then continue end
        local waiting=a.m:FindFirstChild("Awaiting mesh",true)
        local detail=a.detail and not waiting
        if P.home(u) then
            total+=1
            if landmarks[u.code] then
                detail=a.m:FindFirstChild(landmarks[u.code])~=nil
            else
                detail=a.m:GetAttribute("PilotShopSurface")==true
            end
            if detail then home+=1 end
        end
        local old=previous[u.uid]
        if old and old.code==u.code and old.team==u.t and old.detail~=detail then
            if detail then up+=1 else down+=1 end
        end
        last[u.uid]={code=u.code,team=u.t,detail=detail}
        if waiting then
            if u.hero then hero+=1 elseif bolts[u.code] then tower+=1
            elseif u.building then shop+=1 else troop+=1 end
        elseif u.building and not a.detail and (siteKey(u) or hallBay(u) or landmarks[u.code]) then
            shop+=1
        end
    end
    local pending,_,blocked=P.pendingDetail(now)
    print(string.format("D01 art t=%.2f phase=%s jump=%s courtTemplates=%d/5 courtMounted=%d/%d standbyHero=%d troop=%d tower=%d standbyStructure=%d up=%d down=%d pending=%d loading=%s weightLimit=%d blocked=%s knownReady=%d/%d",
        now-trace.start,tostring(phase),tostring(jump==true),ready,home,total,hero,troop,tower,shop,up,down,pending,tostring(inFlight),capacity,tostring(blocked),publicReady,publicTotal))
end
return P
