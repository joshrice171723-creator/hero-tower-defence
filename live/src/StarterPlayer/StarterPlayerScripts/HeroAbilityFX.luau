-- Visual-only one-shot augmentation. Existing BattleArt, ContactArt,
-- PowerArt and AuraLegend remain authoritative for the visual timing/radius.
-- A failed or denied optional atlas never suppresses an existing effect.
local Asset=game:GetService("AssetService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local Tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local Book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local Budget=require(script.Parent:WaitForChild("VisualBudget"))
local WeaponFX=require(script.Parent:WaitForChild("WeaponFX"))
local FX={}
local V=Vector3.new
local tiers={Legendary=1.0,Pass=.70,Free=.48}
local definitions={}
for tier,name in {Legendary="LegendaryAbilityFX",Pass="PassAbilityFX",Free="FreeAbilityFX"} do
    local module=script.Parent:FindFirstChild(name)
    if module then
        local ok,data=pcall(require,module)
        if ok and type(data)=="table" and type(data.profiles)=="table" then
            definitions[tier]=data.profiles
        end
    end
end
local function design(a)
    if not a or a.retired or not a.wasHero or not a.m or not a.m.Parent then return end
    local tier=a.visualTier
    local code=a.code
    if code=="E002" and tier=="Legendary" then code="EC14" end
    if Tiers.byCode[code]~=tier then return end
    local d=definitions[tier]
    return d and d[code],tier
end
local function still()
    return Gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
end
local function inView(at)
    local c=workspace.CurrentCamera
    if not c or (c.Focus.Position-at).Magnitude>125 then return false end
    local _,on=c:WorldToViewportPoint(at)
    return on
end
local cache,jobs,failures={},{},{}
local maxCache=Input.TouchEnabled and 2 or 4
local maxJobs=Input.TouchEnabled and 2 or 4
local bytes=512*512*4
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits={}
for i=1,#alphabet do digits[string.byte(alphabet,i)]=i-1 end
local pending,lastLoad=nil,-10
local root,phaseToken,lastTime,serials=nil,nil,nil,{}
local localUid
local posed=setmetatable({},{__mode="k"})
local seenMarks,seenLaunch={},{}

local function discard(index)
    local j=jobs[index]
    if j then
        j.part:Destroy()
        j.entry.refs-=1
        table.remove(jobs,index)
    end
end
local function freeJobFor(actor)
    if #jobs<maxJobs then return true end
    if actor.motionId~=localUid then return false end
    for i,j in jobs do
        if j.actor.motionId~=localUid then discard(i);return true end
    end
    return false
end
local function evict(entry)
    if not entry or entry.cancelled then return end
    entry.cancelled=true
    for i=#jobs,1,-1 do
        if jobs[i].entry==entry then discard(i) end
    end
    if entry.image then entry.image:Destroy() entry.image=nil end
    if cache[entry.name]==entry then cache[entry.name]=nil end
    if pending==entry then pending=nil end
    Budget.release(entry)
end
local function clear()
    for i=#jobs,1,-1 do discard(i) end
    local entries={}
    for _,entry in cache do table.insert(entries,entry) end
    for _,entry in entries do evict(entry) end
    table.clear(serials);table.clear(seenMarks);table.clear(seenLaunch)
    table.clear(posed)
end
local function decode(entry,encoded)
    local b=buffer.create(math.floor(#encoded*3/4))
    local n,acc,bits=0,0,0
    for i=1,#encoded do
        local v=digits[string.byte(encoded,i)]
        if v~=nil then
            acc=acc*64+v;bits+=6
            if bits>=8 then
                bits-=8
                local k=2^bits
                local byte=math.floor(acc/k)
                buffer.writeu8(b,n,byte);n+=1;acc-=byte*k
            end
        end
        if i%32768==0 then task.wait() if entry.cancelled then return end end
    end
    assert(n>=1024 and (n-1024)%2==0,"Invalid ability atlas")
    local data=buffer.create(bytes)
    local p,lastYield=0,0
    for i=1024,n-1,2 do
        local count=buffer.readu8(b,i)
        local index=buffer.readu8(b,i+1)
        assert(count>0 and p+count<=512*512,"Bad ability atlas run")
        local color=buffer.readu32(b,index*4)
        for _=1,count do buffer.writeu32(data,p*4,color);p+=1 end
        if p-lastYield>=65536 then
            lastYield=p;task.wait()
            if entry.cancelled then return end
        end
    end
    assert(p==512*512,"Incomplete ability atlas")
    return data
end
local function makeCard(j,entry,now)
    if entry.cancelled or not entry.content or not root or not root.Parent
        or now-j.birth>.34 or not design(j.actor) or not inView(j.from) then return end
    if not freeJobFor(j.actor) then return end
    local p=Instance.new("Part")
    local ok=pcall(function()
        p.Name="Hero VFX "..j.stage
        p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
        p.Transparency=1;p.Size=V(.05,.05,.05)
        local board
        if j.stage=="ground" then
            p.Size=V(j.size,.04,j.size)
            p.CFrame=CFrame.new(j.from)
            board=Instance.new("SurfaceGui")
            board.Face=Enum.NormalId.Top
            board.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
            board.CanvasSize=Vector2.new(128,128)
        else
            p.Position=j.from
            board=Instance.new("BillboardGui")
            board.Size=UDim2.fromScale(j.size,j.size)
        end
        board.Name="Baked ability frames";board.Adornee=p
        board.AlwaysOnTop=false;board.LightInfluence=0
        board.MaxDistance=220;board.Parent=p
        local label=Instance.new("ImageLabel")
        label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
        label.ImageColor3=j.color;label.ImageRectSize=Vector2.new(128,128)
        label.ImageContent=entry.content;label.Parent=board
        p.Parent=root
        j.part,j.label,j.board,j.entry=p,label,board,entry
        j.frame=-1
        entry.refs+=1;entry.used=now
        table.insert(jobs,j)
    end)
    if not ok then p:Destroy() end
end
local function load(j,name,now)
    local old=cache[name]
    if old then
        if old.content then makeCard(j,old,now) end
        return
    end
    if pending or now-lastLoad<.45 or now<(failures[name] or 0) then return end
    if #jobs>=maxJobs and j.actor.motionId~=localUid then return end
    local count,oldest=0,nil
    for _,e in cache do
        count+=1
        if e.refs==0 and (not oldest or e.used<oldest.used) then oldest=e end
    end
    if count>=maxCache then
        if not oldest then return end
        evict(oldest)
    end
    local module=script.Parent:FindFirstChild(name)
    if not module or not module:IsA("ModuleScript") then return end
    local entry={name=name,refs=0,used=now}
    if not Budget.tryReserve(entry,bytes,function() evict(entry) end) then return end
    lastLoad=now;pending=entry;cache[name]=entry
    task.defer(function()
        local ok=pcall(function()
            local encoded=require(module)
            assert(type(encoded)=="string","Bad ability image module")
            local data=decode(entry,encoded)
            if entry.cancelled or not data then return end
            local size=Vector2.new(512,512)
            local img=assert(Asset:CreateEditableImage({Size=size}),"Optional ability memory unavailable")
            entry.image=img
            img:WritePixelsBuffer(Vector2.zero,size,data)
            entry.content=Content.fromObject(img)
        end)
        if pending==entry then pending=nil end
        if entry.cancelled then return end
        if not ok or not entry.content then failures[name]=os.clock()+15;evict(entry);return end
        makeCard(j,entry,os.clock())
    end)
end
-- Provide a short, bounded 3D effect when the optional atlas isn't resident.
local tween=game:GetService("TweenService")
local debris=game:GetService("Debris")
local busy=0
local function relief(j,key)
    if busy>=maxJobs or still() or not root or not root.Parent then return end
    local lift=key=="heal" or key=="guard" or key=="radiance"
    local at=j.to or j.from
    if not inView(at) then return end
    busy+=1
    local group=Instance.new("Folder")
    group.Name="Spell relief"
    group.Parent=root
    local size=math.clamp(j.size*.22,1.35,2.8)
    local count=Input.TouchEnabled and 5 or 8
    for i=1,count do
        local a=i*math.pi*2/count
        local dir=V(math.cos(a),0,math.sin(a))
        local shard=Instance.new(lift and "Part" or "WedgePart")
        if lift then shard.Shape=Enum.PartType.Ball end
        shard.Anchored=true
        shard.CanQuery,shard.CanTouch,shard.CanCollide,shard.CastShadow=false,false,false,false
        shard.Color=j.color:Lerp(Color3.new(1,1,1),i%3*.19)
        shard.Material=i%2==0 and Enum.Material.Neon or Enum.Material.Glass
        shard.Size=V(.18,.34,.20)*size
        local f=CFrame.new(at)*CFrame.Angles(0,-a,0)
        shard.CFrame=f*CFrame.new(lift and size or .32,.25,0)
        shard.Transparency=.12
        shard.Parent=group
        local goal=at+dir*size*(lift and .52 or 1+i%2*.38)+V(0,lift and 3.2 or .4+i%3*.56,0)
        local rot=CFrame.Angles(.4*i,-a,lift and 0 or -1.4)
        tween:Create(shard,TweenInfo.new(.32+.045*(i%4),Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
            {CFrame=CFrame.new(goal)*rot,Size=V(.07,.09,.07),Transparency=1}):Play()
    end
    debris:AddItem(group,.52)
    task.delay(.53,function() busy-=1 end)
end

local function play(a,stage,at,finish,id,now,key,flight)
    local d,tier=design(a)
    if not d or not root or not root.Parent or still() or not inView(at) then return end
    if #jobs>=maxJobs and a.motionId~=localUid then return end
    local skill=d.skills and type(id)=="string" and d.skills[id] or nil
    local dynamic=stage=="ground" and "groundAtlas" or stage=="cast" and "castAtlas" or "impactAtlas"
    local name=(skill and (skill[dynamic] or skill.atlas)) or d[dynamic] or d.atlas
    -- Mixed-target heals must retain heal art, rather than a damaging-looking burst.
    if key=="heal" and tier=="Free" then name="FreeFX_heal" end
    if type(name)~="string" then return end
    local scale=math.clamp((skill and skill.scale or d.scale or 1),.65,1.30)*tiers[tier]
    local size=(stage=="ground" and 9 or stage=="flight" and 9.5 or 11)*scale
    local color=(skill and skill.color) or d.color or Color3.new(1,1,1)
    local life=stage=="ground" and (tier=="Legendary" and 1.13 or .70) or .76
    local j={actor=a,stage=stage,from=at,to=finish,birth=now,size=size,color=color,
        flight=flight or .17,life=life+math.max(0,(flight or .17)-.17)}
    load(j,name,now)
    if not j.part then
        if stage=="flight" then
            local owner=root
            task.delay(j.flight,function()
                if root==owner and not j.part and design(j.actor) then relief(j,key) end
            end)
        else
            relief(j,key)
        end
    end
end
function FX.sync(s,actors,now,parent)
    if s.phase~="fight" or not s.time then
        if root then clear();root=nil;lastTime=nil;phaseToken=nil;localUid=nil end
        return
    end
    local token=s.warmup and s.warmup.token
    if root~=parent or (lastTime and (s.time<lastTime or s.time-lastTime>.5 or token~=phaseToken)) then clear() end
    root,phaseToken=parent,token
    localUid=s.self and s.self.uid
    if lastTime==s.time then return end
    lastTime=s.time
    for _,entry in s.artCasts or {} do
        local uid,id,serial,enabled=entry[1],entry[2],entry[3],entry[4]
        local a=actors[uid]
        local d=design(a)
        local spell=Book[id]
        if not d or not spell or spell.target=="passive" or enabled==false or id=="AOwk" or id=="AHca" or id=="AHfa" then continue end
        if not (d.skills and d.skills[id]) then continue end
        if type(serial)~="number" or serials[serial] then continue end
        serials[serial]=now
        local p=if spell.target=="self" then nil else WeaponFX.position(a)
        if not p then p=a.now.Position+V(0,math.clamp((a.badgeHeight or 7)*.42,2,5),0) end
        play(a,"cast",p,nil,id,now)
        -- Actual Scribe rise locations are already server-confirmed visible.
        -- Keep the dedicated Scribe job in BattleArt rather than manufacturing rises.
    end
end
function FX.pose(a,point,kind,now)
    local d=design(a)
    if not d or not point or not kind or kind=="bow" or kind=="staff" or kind=="gun"
        or a.casting or not a.pulse or not a.swung or math.abs(a.swung-a.pulse)>.15
        or not a.motionContactAt or now<a.motionContactAt or now>a.motionContactAt+.095
        or posed[a]==a.pulse then return end
    posed[a]=a.pulse
    play(a,"release",point,nil,nil,now)
end
function FX.launch(key,start,finish,a,rig,now,flight)
    local d=design(a)
    -- A corridor/cone endpoint is not a hit. Its existing directional art
    -- and confirmed caster/ground marks own presentation.
    if rig=="rift" or rig=="fan" then return end
    if not d or not a.pulse or (finish-start).Magnitude<.40 or not inView(finish) then return end
    local signature=table.concat({tostring(a.motionId),key,math.round(finish.X*4),math.round(finish.Z*4)},":")
    if now-(seenLaunch[signature] or -100)<.16 then return end
    seenLaunch[signature]=now
    -- Existing Art.flash owns the real projectile. This layer follows its
    -- shared visual flight then opens at the same, confirmed destination.
    play(a,"flight",start,finish,a.typed,now,key,flight)
end
function FX.mark(row,a,at,now)
    local d=design(a)
    if not d then return end
    local kind=row[4]
    if kind=="cry" or kind=="guard" or kind=="heal" or kind=="radiance" or kind=="shift" then
        -- Existing real-radius field, guard and transform visuals remain.
        play(a,"cast",at+V(0,2.4,0),nil,nil,now,kind)
        return
    end
    local signature=table.concat({tostring(row[1]),kind,math.round(at.X*3),math.round(at.Z*3)},":")
    if now-(seenMarks[signature] or -100)<.22 then return end
    seenMarks[signature]=now
    -- A receipt supplies kind and confirmed location, not a skill ID.
    -- Use the hero motif, never infer a skill from a later snapshot.
    -- A localized impact decal is not the gameplay radius.
    play(a,"ground",at+V(0,.025,0),nil,nil,now,kind)
end
function FX.render(now)
    for i=#jobs,1,-1 do
        local j=jobs[i];local age=now-j.birth
        if age>=j.life or not root or not root.Parent or not design(j.actor) or still() then discard(i)
        else
            local t=math.clamp(age/j.life,0,.999)
            if j.stage=="flight" then
                local f=math.clamp(age/j.flight,0,1)
                j.part.Position=j.from:Lerp(j.to,f)+V(0,math.sin(f*math.pi)*.40,0)
                local scale=if f<1 then .28+.28*f else .65+.35*math.sin(math.min(1,(age-j.flight)/.16)*math.pi*.5)
                j.board.Size=UDim2.fromScale(j.size*scale,j.size*scale)
                t=if f<1 then f*.20 else .20+.8*math.clamp((age-j.flight)/(j.life-j.flight),0,.999)
            end
            local frame=math.min(15,math.floor(t*16))
            if frame~=j.frame then
                j.label.ImageRectOffset=Vector2.new((frame%4)*128,math.floor(frame/4)*128)
                j.frame=frame
            end
            j.label.ImageTransparency=math.clamp((t-.75)*4,0,1)
            j.entry.used=now
        end
    end
    for key,stamp in serials do if now-stamp>3 then serials[key]=nil end end
    for key,stamp in seenMarks do if now-stamp>1 then seenMarks[key]=nil end end
    for key,stamp in seenLaunch do if now-stamp>1 then seenLaunch[key]=nil end end
    local expired={}
    for _,entry in cache do
        if entry~=pending and entry.refs==0 and now-entry.used>4 then table.insert(expired,entry) end
    end
    for _,entry in expired do evict(entry) end
end
return FX
