-- Only track keys cross the network. The revision stays in the server profile.
local MusicPrefs={}
local tracks=table.freeze({
    LobbyMusicId=true,
    MoonlitStepsId=true,
    MidnightStringsId=true,
    ArenaMusicId=true,
    OrbitBreakerId=true,
    PowderKegId=true,
    IronSignalId=true,
    LanternRunId=true,
    SaltAndOakId=true,
    GlassCrownId=true,
    BlackRookId=true,
    RedGateId=true,
    PulseChaseId=true,
    LastBastionId=true,
    CrossroadsId=true,
    RallyId=true,
})
local fields=table.freeze({muted=true,volume=true,playlist=true,inMatches=true})
local defaults=table.freeze({muted=false,volume=50,playlist=table.freeze({}),inMatches=false})

function MusicPrefs.validate(value)
    if type(value)~="table" or type(value.muted)~="boolean" or type(value.inMatches)~="boolean"
        or type(value.playlist)~="table" or type(value.volume)~="number"
        or value.volume%1~=0 or value.volume<0 or value.volume>100 then return nil end
    for field in value do if not fields[field] then return nil end end
    local playlist,seen={},{}
    local count=0
    for index,key in value.playlist do
        if type(index)~="number" or index%1~=0 or index<1 or index>16
            or type(key)~="string" or not tracks[key] or seen[key] then return nil end
        count+=1
        playlist[index]=key
        seen[key]=true
    end
    for i=1,count do if not playlist[i] then return nil end end
    return table.freeze({muted=value.muted,volume=value.volume,
        playlist=table.freeze(playlist),inMatches=value.inMatches})
end

local function same(a,b)
    if a==b then return true end
    if not a or not b or a.muted~=b.muted or a.volume~=b.volume or a.inMatches~=b.inMatches
        or #a.playlist~=#b.playlist then return false end
    for i,key in a.playlist do if key~=b.playlist[i] then return false end end
    return true
end

local function revision(row)
    local rev=row.musicRevision
    if rev==nil then return 0 end
    if type(rev)=="number" and rev>=0 and rev<2^53-1 and rev%1==0 then return rev end
    return nil
end

function MusicPrefs.open(row)
    local value=MusicPrefs.validate(row.music) or defaults
    return {value=value,saved=value,revision=revision(row)}
end

function MusicPrefs.snapshot(state)
    if not state or not state.revision or same(state.value,state.saved) then return nil end
    return {revision=state.revision,value=state.value}
end

-- UpdateAsync can replay this callback against a more recent account row.
-- Neither a conflict nor a retry changes the in-memory session inside that callback.
function MusicPrefs.merge(row,request)
    if revision(row)~=request.revision then return false end
    row.music=request.value
    row.musicRevision=request.revision+1
    return true
end

function MusicPrefs.confirm(state,request,row)
    if type(row)=="table" and revision(row)==request.revision+1
        and same(MusicPrefs.validate(row.music),request.value) then
        state.saved=request.value
        state.revision=request.revision+1
        return true
    end
    -- Another server saved a newer edit. Keep this player's local choice for the session.
    state.revision=nil
    return false
end

return table.freeze(MusicPrefs)
