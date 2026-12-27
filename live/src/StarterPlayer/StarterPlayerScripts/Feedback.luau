-- Keep local one-shots for Studio and for events without an authored cue.
local Music=require(script.Parent:WaitForChild("FrostMusic"))
local Audio=require(script.Parent.FrostAudio)
local sounds=game:GetService("SoundService")
local assets={
    fall={"action_jump_land.mp3",.15,.79,.25},
    fire={"impact_explosion_03.mp3",.09,1.37,.32},
    frost={"impact_water.mp3",.10,1.41,.35},
    blink={"impact_water.mp3",.08,1.72,.45},
    steel={"action_jump_land.mp3",.085,1.32,.2},
    spark={"impact_water.mp3",.07,1.93,.35},
    ward={"impact_water.mp3",.09,.83,.38},
    hex={"impact_water.mp3",.08,1.15,.4},
    level={"action_get_up.mp3",.11,1.62,.32}
}
local Debris=game:GetService("Debris")
local Feedback={}
local nextAt={}
local voices={}
local inMatch=false

local function reset()
    for _,list in voices do
        for _,shot in list do
            if shot.Parent then shot:Destroy() end
        end
    end
    table.clear(voices)
    table.clear(nextAt)
end

script.Parent:GetAttributeChangedSignal("SoundsOn"):Connect(function()
    if script.Parent:GetAttribute("SoundsOn")==false then reset() end
end)

-- Keep final battle sounds through results, then release them before the next draft.
function Feedback.sync(phase)
    local match=phase=="fight" or phase=="ended"
    if inMatch and not match then reset() end
    inMatch=match
end

-- A throttled or off-screen cue still consumes the event. Do not layer a fallback.
function Feedback.cue(key,pos)
    if not key or not Music.enabled then return false end
    if pos then
        local camera=workspace.CurrentCamera
        if not camera or (camera.CFrame.Position-pos).Magnitude>=245 then return true end
        local _,visible=camera:WorldToViewportPoint(pos)
        if not visible then return true end
    end
    if not pcall(Audio.play,key,pos,true) then Music.destroy() end
    return true
end

function Feedback.transition(old,s)
    if not old or old.phase~="fight" then return end
    if s.phase=="ended" and (s.winner==1 or s.winner==2) then
        Feedback.cue("objective")
        return
    end
    local me=s.self
    if s.phase~="fight" or not me or not old.self or old.self.uid~=me.uid then return end
    if s.waveAt and s.waveAt>(old.waveAt or 0) then Feedback.cue("wave") end
    local function emits(state)
        local sources=state.artFlags and state.artFlags.sources
        local tags=sources and sources[tostring(me.uid)]
        return state.self.alive and tags and next(tags)~=nil or false
    end
    local active=emits(s)
    if active~=emits(old) then
        Feedback.cue(active and "aura_on" or "aura_off",Vector3.new(me.x/16,2,-me.y/16))
    end
end

local castKeys={heal="ward",guard="ward",summon="ward",control="hex",poison="hex",
    beam="spark",storm="spark",burst="spark"}
function Feedback.cast(kind,pos)
    local key=castKeys[kind]
    if key then Feedback.play(key,.8,pos) end
end
function Feedback.play(key,amount,pos)
    if script.Parent:GetAttribute("SoundsOn")==false then return end
    local spec=assets[key]
    if pos and (key=="fire" or key=="fall" or key=="spark") then
        local cam=workspace.CurrentCamera
        if not cam or (cam.CFrame.Position-pos).Magnitude>=245 then return end
        local _,visible=cam:WorldToViewportPoint(pos)
        if not visible then return end
    end
    local now=os.clock()
    if not spec or (nextAt[key] or 0)>now then return end
    nextAt[key]=now+spec[4]

    -- Keep two overlapping tails per key. A steel burst cannot evict a fall.
    local list=voices[key]
    if not list then list={} voices[key]=list end
    for i=#list,1,-1 do
        if not list[i].Parent then table.remove(list,i) end
    end
    if #list>=2 then table.remove(list,1):Destroy() end
    local shot=Instance.new("Sound")
    shot.Name="Field "..key
    shot.SoundId="rbxasset://sounds/"..spec[1]
    shot.PlaybackSpeed=spec[3]
    shot.Volume=spec[2]*amount
    local owner=shot
    if pos then
        owner=Instance.new("Attachment")
        owner.Name="Field audio"
        owner.Parent=workspace.Terrain
        owner.WorldPosition=pos
        shot.RollOffMode=Enum.RollOffMode.Linear
        shot.RollOffMinDistance=55
        shot.RollOffMaxDistance=245
        shot.Parent=owner
    else
        shot.Parent=sounds
    end
    table.insert(list,owner)
    shot.Ended:Once(function()
        if owner.Parent then owner:Destroy() end
    end)
    Debris:AddItem(owner,5)
    shot:Play()
end
return Feedback
