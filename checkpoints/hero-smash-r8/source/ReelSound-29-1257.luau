-- Local voice bus. Match results take precedence over the two in-fight events.
local ContentProvider=game:GetService("ContentProvider")
local Service=game:GetService("SoundService")
local Run=game:GetService("RunService")
-- PlayerScripts siblings can arrive after the LocalScript starts. Narrator
-- audio is optional; an unavailable bank must never suppress menu SFX.
local cueModule=script.Parent:WaitForChild("ReelCues",10)
local data={}
if cueModule and cueModule:IsA("ModuleScript") then
    local ok,result=pcall(require,cueModule)
    if ok and type(result)=="table" then data=result
    else warn("ReelSound: narrator cue data unavailable; menu SFX remain active.") end
else
    warn("ReelSound: ReelCues did not replicate; menu SFX remain active.")
end
local Bank={}
Bank.__index=Bank
local function mark(q,k,v)
    if q.gui then q.gui:SetAttribute(k,v) end
end
function Bank.new(muted,duck)
    local self=setmetatable({muted=muted,duck=duck,sounds={}},Bank)
    local preload={}
    for _,name in {"id","jokes","extra"} do
        local id=data[name]
        if type(id)~="string" or not id:match("^[1-9]%d*$") then continue end
        local v=Instance.new("Sound")
        v.Name=if name=="id" then "HeroWars_Raptor" else "HeroWars_Raptor_"..name
        v.SoundId="rbxassetid://"..id
        v.Volume=if name=="id" then 1.32 else 1.24
        v.PlaybackSpeed=1
        v.Looped=false
        v.Parent=Service
        self.sounds[name]=v
        table.insert(preload,v)
    end
    task.spawn(function() pcall(ContentProvider.PreloadAsync,ContentProvider,preload) end)
    return self
end
local function silence(self)
    if self.voice then
        self.voice:Stop()
        self.voice.PlaybackRegionsEnabled=false
        self.voice=nil
    end
end
function Bank:stop()
    if self.step then self.step:Disconnect() self.step=nil end
    if not self.active then return end
    self.active=nil
    silence(self)
    if self.duck then self.duck(false) end
end
local function queue(self,q,key,after)
    local c=data[key]
    if type(c)~="table" or not self.sounds[c.bank or "id"] then return false end
    q.speech,q.cueName,q.started,q.at=c,key,nil,after
    local duration=(q.untilTime and q.begin) and q.untilTime-q.begin or 10
    q.latest=math.min(after+4.8,duration-(c.stop-c.start)-.09)
    q.heard=false
    mark(q,"AudioCue",key)
    mark(q,"AudioStarted",false)
    return true
end
function Bank:cue(q,key)
    self:stop()
    if self.muted() or not queue(self,q,key,0) then return end
    self.active=q
end
local function startClip(self,q,sound,t)
    local c=q.speech
    sound.PlaybackRegionsEnabled=true
    sound.PlaybackRegion=NumberRange.new(c.start,c.stop)
    sound.TimePosition=c.start
    sound.Playing=true
    self.voice=sound
    q.started=t
    mark(q,"AudioStarted",true)
    mark(q,"Played_"..q.cueName,true)
    if self.duck then self.duck(true) end
end
local function finished(self,q,t)
    silence(self)
    local nextKey=q.encore
    q.encore=nil
    if nextKey and queue(self,q,nextKey,t+.12) then return end
    self:stop()
end
function Bank:tick(q,t)
    if self.active~=q then return 0 end
    if self.muted() then self:stop() return 0 end
    local c=q.speech
    local sound=self.sounds[c.bank or "id"]
    if not sound then self:stop() return 0 end
    if not q.started then
        if t<q.at then return 0 end
        if t>q.latest then
            mark(q,"AudioLate",true)
            finished(self,q,t)
        elseif sound.IsLoaded and sound.TimeLength>=c.stop-.09 then
            startClip(self,q,sound,t)
        end
        return 0
    end
    local elapsed=math.max(0,sound.TimePosition-c.start)
    -- TimePosition may rewind to zero before the next frame at a region end.
    -- A queued region starts once. Loading still waits above, before startClip.
    if sound.IsPlaying then q.heard=true end
    if elapsed>=c.stop-c.start-.008 or (not sound.IsPlaying and (q.heard or t-q.started>.65))
        or t-q.started>c.stop-c.start+.35 then
        finished(self,q,t)
        return 0
    end
    local i=math.floor(elapsed*20)+1
    return if i<=#c.jaw then string.byte(c.jaw,i)-48 else 0
end
function Bank:aside(key)
    local start=os.clock()
    if self.muted() or self.active or start-(self.lastAside or -100)<25 then return false end
    local q={begin=start,untilTime=start+6}
    self:cue(q,key)
    if self.active~=q then return false end
    self.lastAside=start
    self.step=Run.Heartbeat:Connect(function()
        if self.active==q then self:tick(q,os.clock()-start) end
    end)
    return true
end
function Bank:destroy()
    self:stop()
    for _,v in self.sounds do v:Destroy() end
    table.clear(self.sounds)
end

-- Local, optional Smash SFX bus. The existing voice bank above stays exact.
-- Only approved decimal Roblox IDs configured on ReplicatedStorage.Shared
-- may be loaded. Missing, denied and not-yet-loaded clips never claim success.
local SFX={}
local cueSpec=table.freeze({
    ["air-dodge.wav"]={attribute="SmashSFX_air_dodge",gain=0.34},
    ["air-jump.wav"]={attribute="SmashSFX_air_jump",gain=0.42},
    ["go-accent.wav"]={attribute="SmashSFX_go_accent",gain=0.48},
    ["hero-lock.wav"]={attribute="SmashSFX_hero_lock",gain=0.36},
    ["hero-unlock.wav"]={attribute="SmashSFX_hero_unlock",gain=0.52},
    ["high-percent-impact.wav"]={attribute="SmashSFX_high_percent_impact",gain=0.47},
    ["hit-heavy-punchy-alt.wav"]={attribute="SmashSFX_hit_heavy_punchy_alt",gain=0.58},
    ["hit-heavy.wav"]={attribute="SmashSFX_hit_heavy",gain=0.52},
    ["hit-light.wav"]={attribute="SmashSFX_hit_light",gain=0.43},
    ["jump.wav"]={attribute="SmashSFX_jump",gain=0.38},
    ["ko-boom-punchy-alt.wav"]={attribute="SmashSFX_ko_boom_punchy_alt",gain=0.64},
    ["ko-boom.wav"]={attribute="SmashSFX_ko_boom",gain=0.62},
    ["ko-cheer-accent.wav"]={attribute="SmashSFX_ko_cheer_accent",gain=0.28},
    ["launch-whoosh.wav"]={attribute="SmashSFX_launch_whoosh",gain=0.34},
    ["ledge-grab.wav"]={attribute="SmashSFX_ledge_grab",gain=0.36},
    ["level-up.wav"]={attribute="SmashSFX_level_up",gain=0.48},
    ["lose-sting.wav"]={attribute="SmashSFX_lose_sting",gain=0.46},
    ["parry-perfect.wav"]={attribute="SmashSFX_parry_perfect",gain=0.48},
    ["reserve-entry.wav"]={attribute="SmashSFX_reserve_entry",gain=0.48},
    ["shield-break.wav"]={attribute="SmashSFX_shield_break",gain=0.52},
    ["shield-hum.wav"]={attribute="SmashSFX_shield_hum",gain=0.24,loop=true},
    ["shield-start.wav"]={attribute="SmashSFX_shield_start",gain=0.37},
    ["ui-back.wav"]={attribute="SmashSFX_ui_back",gain=0.29},
    ["ui-click.wav"]={attribute="SmashSFX_ui_click",gain=0.28},
    ["ui-confirm.wav"]={attribute="SmashSFX_ui_confirm",gain=0.34},
    ["ui-hover.wav"]={attribute="SmashSFX_ui_hover",gain=0.17},
    ["vesper-crownfall.wav"]={attribute="SmashSFX_vesper_crownfall",gain=0.48},
    ["vesper-fault-spark.wav"]={attribute="SmashSFX_vesper_fault_spark",gain=0.48},
    ["vesper-halo-reaver.wav"]={attribute="SmashSFX_vesper_halo_reaver",gain=0.48},
    ["vesper-horizon-shear.wav"]={attribute="SmashSFX_vesper_horizon_shear",gain=0.48},
    ["vesper-ruinspike-charge.wav"]={attribute="SmashSFX_vesper_ruinspike_charge",gain=0.48},
    ["vesper-ruinspike-release.wav"]={attribute="SmashSFX_vesper_ruinspike_release",gain=0.48},
    ["vesper-sunder-spires.wav"]={attribute="SmashSFX_vesper_sunder_spires",gain=0.48},
    ["vesper-totality-charge.wav"]={attribute="SmashSFX_vesper_totality_charge",gain=0.48},
    ["vesper-totality-release.wav"]={attribute="SmashSFX_vesper_totality_release",gain=0.48},
    ["vesper-twin-verdict.wav"]={attribute="SmashSFX_vesper_twin_verdict",gain=0.48},
    ["vs-riser.wav"]={attribute="SmashSFX_vs_riser",gain=0.42},
    ["win-sting.wav"]={attribute="SmashSFX_win_sting",gain=0.50},
})
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MAX_SHOTS,MAX_LOOPS=8,2
local templates,shots,loops,contactMarks={},{},{},{}
local initialized,masterMuted=false,false
local effectsVolume=1
local function finite(n,default)
    return if type(n)=="number" and n==n and math.abs(n)<math.huge then n else default
end
local function soundID(value)
    -- Keep decimal IDs as strings: Roblox asset IDs can exceed exact float
    -- precision. Accept numeric attributes only while exactly representable.
    if type(value)=="number" and value>0 and value%1==0 and value<2^53 then
        value=string.format("%.0f",value)
    end
    if type(value)~="string" then return nil end
    local id=value:match("^([1-9]%d*)$") or value:match("^rbxassetid://([1-9]%d*)$")
    if not id or #id>19 then return nil end
    return "rbxassetid://"..id
end
function SFX.isMuted()
    return masterMuted or effectsVolume<=0 or script.Parent:GetAttribute("SoundsOn")==false
end
local function volumeFor(spec,options)
    local level=math.clamp(finite(options.volume,1),0,1)
    local d=math.max(0,finite(options.distance,0))
    -- Side-view game coordinates are real studs. Never reposition the audio
    -- listener or game camera. Soft 2D distance attenuation keeps both seats audible.
    local attenuation=math.max(.24,1/(1+(d/44)^2))
    return spec.gain*level*attenuation
end
local function stopShot(sound)
    local v=shots[sound]
    if not v then return end
    shots[sound]=nil
    if v.ended then v.ended:Disconnect() end
    sound:Stop()
    if v.clone then sound:Destroy() end
end
function SFX.stopLoop(owner)
    local v=loops[owner]
    if not v then return end
    loops[owner]=nil
    v.sound:Stop()
    if v.clone then v.sound:Destroy() end
end
function SFX.stopAllLoops()
    for owner in pairs(loops) do SFX.stopLoop(owner) end
end
function SFX.stopCombat()
    SFX.stopAllLoops()
    for sound,v in pairs(shots) do
        if v.scope=="combat" then stopShot(sound) end
    end
    table.clear(contactMarks)
end
local function adjust()
    if SFX.isMuted() then
        SFX.stopAllLoops()
        for sound in pairs(shots) do stopShot(sound) end
        return
    end
    for sound,v in pairs(shots) do sound.Volume=v.gain*effectsVolume end
    for _,v in pairs(loops) do v.sound.Volume=v.gain*effectsVolume end
end
function SFX.setMuted(value)
    if type(value)~="boolean" then return end
    masterMuted=value
    adjust()
end
function SFX.setVolume(value)
    if type(value)~="number" or value~=value then return end
    effectsVolume=math.clamp(value,0,1)
    adjust()
end
function SFX.getVolume() return effectsVolume end
local function refresh(key)
    local spec=cueSpec[key]
    local id=soundID(Shared:GetAttribute(spec.attribute))
    local previous=templates[key]
    if previous and previous.SoundId==id then return end
    if previous then
        for sound,v in pairs(shots) do if v.key==key then stopShot(sound) end end
        for owner,v in pairs(loops) do if v.key==key then SFX.stopLoop(owner) end end
        previous:Destroy()
        templates[key]=nil
    end
    if not id then return end
    local sound=Instance.new("Sound")
    sound.Name="SmashSFX "..key
    sound.SoundId=id
    sound.Volume=0
    sound.Looped=spec.loop==true
    sound.Parent=Service
    templates[key]=sound
    return sound
end
local function warm(list)
    if #list==0 then return end
    -- A failed asset does not block match preparation, input, or legacy audio.
    task.spawn(function()
        for i=1,#list,6 do
            local batch={}
            for j=i,math.min(i+5,#list) do
                if list[j].Parent then table.insert(batch,list[j]) end
            end
            if #batch>0 then pcall(ContentProvider.PreloadAsync,ContentProvider,batch) end
            if i+6<=#list then task.wait() end
        end
    end)
end
function SFX.preload()
    if initialized then return end
    initialized=true
    local list={}
    for key,spec in pairs(cueSpec) do
        local sound=refresh(key)
        if sound then table.insert(list,sound) end
        Shared:GetAttributeChangedSignal(spec.attribute):Connect(function()
            local changed=refresh(key)
            if changed then warm({changed}) end
        end)
    end
    script.Parent:GetAttributeChangedSignal("SoundsOn"):Connect(adjust)
    warm(list)
end
local function acquire(key)
    local base=templates[key]
    if not base or not base.IsLoaded or not base.Parent then return nil,nil,"unavailable" end
    if not base.IsPlaying and not shots[base] then
        local used=false
        for _,v in pairs(loops) do if v.sound==base then used=true break end end
        if not used then return base,false end
    end
    local sound=base:Clone()
    sound.Parent=Service
    if not sound.IsLoaded then
        sound:Destroy()
        return nil,nil,"budget" -- already audible; never add a legacy duplicate
    end
    return sound,true
end
local function begin(sound,key,options,gain)
    sound.Looped=cueSpec[key].loop==true
    sound.PlaybackSpeed=math.clamp(finite(options.speed,1),.5,2)
    sound.Volume=gain*effectsVolume
    sound.TimePosition=0
    return pcall(function() sound:Play() end)
end
function SFX.play(key,options)
    local spec=cueSpec[key]
    if not spec or spec.loop then return false,"invalid" end
    SFX.preload()
    if SFX.isMuted() then return false,"muted" end
    options=if type(options)=="table" then options else {}
    local gain=volumeFor(spec,options)
    if gain<=0 then return false,"muted" end
    local base=templates[key]
    if not base or not base.IsLoaded then return false,"unavailable" end
    local priority=math.clamp(finite(options.priority,1),0,3)
    local count,worst=0,nil
    for sound,v in pairs(shots) do
        if not sound.IsPlaying then
            stopShot(sound)
        else
            count+=1
            if not worst or v.priority<shots[worst].priority
                or v.priority==shots[worst].priority and v.started<shots[worst].started then
                worst=sound
            end
        end
    end
    if count>=MAX_SHOTS then
        if not worst or priority<=shots[worst].priority then return false,"budget" end
        stopShot(worst)
    end
    local sound,clone,reason=acquire(key)
    if not sound then return false,reason end
    local scope=if options.scope=="ui" or options.scope=="result" then options.scope else "combat"
    if not begin(sound,key,options,gain) then
        if clone then sound:Destroy() end
        return false,"unavailable"
    end
    local v={key=key,clone=clone,gain=gain,priority=priority,scope=scope,started=os.clock()}
    shots[sound]=v
    v.ended=sound.Ended:Connect(function()
        if shots[sound]==v then stopShot(sound) end
    end)
    return true
end
function SFX.loop(key,owner,options)
    local spec=cueSpec[key]
    if not spec or not spec.loop or type(owner)~="string" or #owner==0 or #owner>80 then return false,"invalid" end
    SFX.preload()
    if SFX.isMuted() then SFX.stopLoop(owner) return false,"muted" end
    options=if type(options)=="table" then options else {}
    local gain=volumeFor(spec,options)
    if gain<=0 then SFX.stopLoop(owner) return false,"muted" end
    local v=loops[owner]
    if v and v.key==key and v.sound.IsLoaded and v.sound.IsPlaying then
        v.gain=gain
        v.sound.Volume=gain*effectsVolume
        return true
    end
    SFX.stopLoop(owner)
    local count=0
    for _ in pairs(loops) do count+=1 end
    if count>=MAX_LOOPS then return false,"budget" end
    local sound,clone,reason=acquire(key)
    if not sound then return false,reason end
    if not begin(sound,key,options,gain) then
        if clone then sound:Destroy() end
        return false,"unavailable"
    end
    loops[owner]={key=key,sound=sound,clone=clone,gain=gain}
    return true
end
local function contactKey(tick,slot,target)
    if type(tick)~="number" or type(slot)~="number" or type(target)~="number" then return nil end
    return tostring(tick)..":"..tostring(slot)..":"..tostring(target)
end
function SFX.markCombatHit(tick,slot,target)
    local key=contactKey(tick,slot,target)
    if not key then return end
    local now=os.clock()
    for mark,t in pairs(contactMarks) do if now-t>.25 then contactMarks[mark]=nil end end
    contactMarks[key]=now
end
function SFX.recentCombatHit(tick,slot,target)
    local key=contactKey(tick,slot,target)
    local at=key and contactMarks[key]
    return at~=nil and os.clock()-at<.25
end
Bank.SFX=table.freeze(SFX)

return Bank
