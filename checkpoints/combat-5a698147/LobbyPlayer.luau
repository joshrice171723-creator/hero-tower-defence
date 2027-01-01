-- Only SeriesClient attributes select assets. Settings and buttons pass track keys.
local SoundService=game:GetService("SoundService")
local Tween=game:GetService("TweenService")
local Player={}
Player.__index=Player

-- Each listener gets one bag of the approved tracks. Playback randomness is local
-- and never shares a seed with combat, loot, spawns or the server.
local known={
    LobbyMusicId=true,MoonlitStepsId=true,MidnightStringsId=true,ArenaMusicId=true,
    OrbitBreakerId=true,PowderKegId=true,IronSignalId=true,LanternRunId=true,
    SaltAndOakId=true,GlassCrownId=true,BlackRookId=true,RedGateId=true,
    PulseChaseId=true,LastBastionId=true,CrossroadsId=true,RallyId=true,
}

local catalog={}
for name in known do table.insert(catalog,name) end
table.sort(catalog)
local function routeName(mode,arena,ring)
    if mode=="lobby" or mode=="queue" or mode=="retry" or mode=="loadout" then return "Crossroads" end
    if mode=="duel" then return if arena=="Kasumi" or arena=="Orrery" then arena else "Sunfall" end
    if mode=="ring" then return if ring=="FallingSanctum" then ring else "StormRaid" end
    if mode=="slayer" then return "Slayer" end
    return nil -- Boot, film and unrecognised states must stay silent.
end

function Player.new(owner)
    local self=setmetatable({
        _ids={},_custom={},_volume=50,_muted=false,_matches=false,_rng=Random.new(),_bag={},_past={},_future={},
    },Player)
    for key in known do
        local id=tostring(owner:GetAttribute(key) or "")
        if #id<=19 and id:match("^[1-9]%d*$") then
            self._ids[key]="rbxassetid://"..id
        end
    end
    self._destroying=owner.Destroying:Connect(function() self:destroy() end)
    return self
end

local function cancel(self,field)
    local pending=self[field]
    if pending then
        self[field]=nil
        task.cancel(pending)
    end
end

-- Bound rapid skips to the current song and one fading tail.
function Player:_retire(instant)
    cancel(self,"_load")
    if self._fading then self._fading:Destroy() self._fading=nil end
    local sound=self._sound
    self._sound,self._key=nil,nil
    if not sound then return end
    if instant or self._volume==0 then sound:Destroy() return end
    self._fading=sound
    Tween:Create(sound,TweenInfo.new(.48),{Volume=0}):Play()
    task.delay(.51,function()
        if self._fading==sound then
            self._fading=nil
            sound:Destroy()
        end
    end)
end

function Player:_rotation()
    if not self._map then return nil end
    if self._map=="Crossroads" or self._matches then
        for _,key in self._custom do
            if self._ids[key] then return self._custom end
        end
    end
    return catalog
end

function Player:duck(active)
    if self._duck==active then return end
    self._duck=active
    if self._sound then self:_gain(if active then .075 else .32) end
end
function Player:_gain(seconds)
    local volume=self._volume*(if self._duck then .38 else 1)*(if self._map=="Crossroads" then .0076 else .0044)
    if self._volume==0 then seconds=0 end
    Tween:Create(self._sound,TweenInfo.new(seconds),{Volume=volume}):Play()
end

-- Refresh only when the selection changes or the bag is empty. The last and
-- first songs on opposite sides of a shuffle must differ when possible.
function Player:_shuffle(keep)
    local bag=self._bag
    table.clear(bag)
    for _,key in self._list do
        if self._ids[key] and key~=keep then table.insert(bag,key) end
    end
    for i=#bag,2,-1 do
        local j=self._rng:NextInteger(1,i)
        bag[i],bag[j]=bag[j],bag[i]
    end
    if #bag>1 and bag[#bag]==self._last then
        local j=self._rng:NextInteger(1,#bag-1)
        bag[#bag],bag[j]=bag[j],bag[#bag]
    end
end

local function remember(stack,key)
    if not key or stack[#stack]==key then return end
    if #stack>=48 then table.remove(stack,1) end
    table.insert(stack,key)
end

function Player:_select(list)
    if list==self._list then return false end
    self._list=list
    table.clear(self._past)
    table.clear(self._future)
    if list then self:_shuffle(self._key) else table.clear(self._bag) end
    return true
end

function Player:_start(key)
    self:_retire(false)
    local sound=Instance.new("Sound")
    sound.Name=key
    sound.SoundId=self._ids[key]
    sound.Volume=0
    sound.Looped=false
    sound.Parent=SoundService
    self._sound,self._key=sound,key
    sound.Ended:Connect(function()
        if self._sound==sound then self:_move(1) end
    end)
    self:_gain(.48)
    self._last=key
    self._load=task.delay(12,function()
        if self._sound~=sound then return end
        self._load=nil
        if not sound.IsLoaded then
            -- Skip this asset for the session, including other rotations that share it.
            warn("Score unavailable",key)
            self._ids[key]=nil
            self:_move(1)
        end
    end)
    sound:Play()
end

local function take(stack,ids)
    while #stack>0 do
        local key=table.remove(stack)
        if ids[key] then return key end
    end
end

function Player:_move(direction)
    if self._dead or self._muted or not self._map then return end
    -- A failed upload is skipped everywhere. If the custom list is now empty,
    -- resume the approved catalog rather than silently trying it forever.
    self:_select(self:_rotation())
    local key
    if direction<0 then
        key=take(self._past,self._ids)
        if key then remember(self._future,self._key)
        elseif self._key and self._ids[self._key] then key=self._key end
    elseif direction>0 then
        key=take(self._future,self._ids)
        if self._key and self._ids[self._key] then remember(self._past,self._key) end
    end
    if not key then
        key=take(self._bag,self._ids)
        if not key then self:_shuffle() key=table.remove(self._bag) end
    end
    if key then self:_start(key) else self:_retire(true) end
end

function Player:_sync(playKey,direction)
    local list=self:_rotation()
    local changed=self:_select(list)
    if self._muted or not list then
        self:_retire(true)
    elseif direction then
        -- Unmuting and skipping is one move, including when mute retired the Sound.
        self:_move(direction)
    elseif type(playKey)=="string" and self._ids[playKey] then
        -- Explicit choices override shuffle. They also count as played.
        if self._key~=playKey then remember(self._past,self._key) end
        table.clear(self._future)
        local pos=table.find(self._bag,playKey)
        if pos then table.remove(self._bag,pos) end
        self:_start(playKey)
    elseif self._sound and (not changed or table.find(list,self._key)) then
        self:_gain(.12)
    else
        self:_move(0)
    end
end

function Player:route(mode,arenaName,ringName)
    if self._dead then return end
    local previous=self._map
    self._map=routeName(mode,arenaName,ringName)
    if previous and self._map and self._map~=previous and self._sound
        and self:_rotation()==catalog and self._list==catalog then
        self:_move(1)
    else
        self:_sync()
    end
end

function Player:configure(settings,playKey,direction)
    if self._dead then return end
    if type(settings)=="table" then
        if type(settings.muted)=="boolean" then self._muted=settings.muted end
        if type(settings.inMatches)=="boolean" then self._matches=settings.inMatches end
        local v=settings.volume
        if type(v)=="number" and v==v then self._volume=math.round(math.clamp(v,0,100)) end
        -- A zero slider must also silence a retiring track during a crossfade.
        -- Keep the current track alive so raising the slider resumes in place.
        if self._volume==0 and self._fading then
            self._fading:Destroy()
            self._fading=nil
        end
        if type(settings.playlist)=="table" then
            local custom={}
            for _,key in ipairs(settings.playlist) do
                if known[key] and not table.find(custom,key) then table.insert(custom,key) end
            end
            local same=#custom==#self._custom
            for i,key in custom do
                if key~=self._custom[i] then same=false break end
            end
            if not same then self._custom=custom end
        end
    end
    self:_sync(playKey,direction)
end

function Player:next() self:_move(1) end
function Player:previous() self:_move(-1) end
function Player:now() return self._key,self._sound end

function Player:destroy()
    if self._dead then return end
    self._dead=true
    if self._destroying then self._destroying:Disconnect() self._destroying=nil end
    self:_retire(true)
end

return Player

