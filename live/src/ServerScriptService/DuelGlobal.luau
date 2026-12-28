-- Optional private pilot. No service calls at require time.
-- One bounded atomic record keeps cancellation and both seats linearizable.
local Global={}
Global.__index=Global
local capacity=16
local function key(id)
    return tostring(id)
end

local function remove(state,id)
    local row=state.users[id]
    if not row then return end
    if row.pair then
        local pair=state.pairs[row.pair]
        state.users[pair.a],state.users[pair.b]=nil,nil
        state.pairs[row.pair]=nil
    else
        state.users[id]=nil
    end
end

local function expire(state,now)
    local expired={}
    for id,row in state.users do
        if row.untilTime<=now then table.insert(expired,id) end
    end
    for _,id in expired do remove(state,id) end
end

-- The callback may be retried. No teleports, ID generation or external writes inside.
local function change(self,fn)
    local result,reason
    local ok,saved=pcall(function()
        return self.pool:UpdateAsync("v1",function(old)
            local state=old or {users={},pairs={}}
            local now=self.clock()
            expire(state,now)
            result,reason=fn(state,now)
            return state
        end,180)
    end)
    if not ok or not saved then return nil,"unavailable" end
    return result,reason
end

function Global.new(config)
    if not config or config.enabled~=true then return nil,"disabled" end
    assert(config.pool and config.board and config.rating and config.clock and config.guid)
    assert(config.job and config.job~="" and config.place>0 and config.reserve and config.send)
    assert(config.sign and config.verify,"server-only ticket authenticator required")
    return setmetatable(table.clone(config),Global)
end

-- Profile comes from the server. Retain the returned token only on the owning job.
function Global:join(id,profile)
    if type(id)~="number" or id<=0 or id%1~=0 then return nil,"invalid" end
    local token=self.guid()
    local uid=key(id)
    return change(self,function(state,now)
        if not self.rating.eligible(profile,now) then return nil,"ineligible" end
        if state.users[uid] then return nil,"duplicate" end
        local count=0
        for _ in state.users do count+=1 end
        if count>=capacity then return nil,"full" end
        local rivals={}
        local n=0
        for rival,expiry in profile.rivals or {} do
            if expiry>now then
                n+=1
                if n>16 or #rival>20 then return nil,"history-limit" end
                rivals[rival]=expiry
            end
        end
        state.users[uid]={job=self.job,token=token,start=now,untilTime=now+20,
            rating=profile.rating,rivals=rivals}
        return token
    end)
end

local function owned(self,row,token)
    return row and row.job==self.job and row.token==token
end

function Global:cancel(id,token)
    return change(self,function(state)
        local uid=key(id)
        local row=state.users[uid]
        if not owned(self,row,token) or row.claimed then return nil,"stale" end
        remove(state,uid)
        return true
    end)
end

-- Poll only while this connection is present. A reconnect must acquire a new token.
function Global:poll(id,token)
    return change(self,function(state,now)
        local row=state.users[key(id)]
        if not owned(self,row,token) then return nil,"stale" end
        if row.claimed then return "claimed" end
        if row.pair then
            local pair=state.pairs[row.pair]
            if row.sent then return "transferring" end
            if pair.code then return "ready",row.pair end
            return "reserving"
        end
        row.untilTime=math.min(row.start+120,now+20)
        return "searching"
    end)
end

function Global:pair()
    local nonce=self.guid()
    local chosen,why=change(self,function(state,now)
        local pool,history={},{}
        for uid,row in state.users do
            if row.pair then continue end
            local id=tonumber(uid)
            local p={UserId=id}
            pool[p]={phase="queue",ranked=true,size=1,time=row.untilTime-now,
                queuedAt=row.start,teams={{p=p,userId=id}}}
            history[id]=row
        end
        local x,y,window=self.rating.pick(pool,history,now)
        if not x then return nil,"waiting" end
        local a,b=key(x.UserId),key(y.UserId)
        state.pairs[nonce]={a=a,b=b,window=window}
        for _,uid in {a,b} do
            local row=state.users[uid]
            row.pair=nonce
            row.untilTime=now+15
        end
        return true
    end)
    if not chosen then return nil,why end

    local ok,code,privateId=pcall(self.reserve,self.place)
    return change(self,function(state,now)
        local pair=state.pairs[nonce]
        if not pair then return nil,"cancelled" end
        if not ok or type(code)~="string" or code=="" or type(privateId)~="string" or privateId=="" then
            remove(state,pair.a)
            return nil,"reserve-failed"
        end
        pair.code,pair.privateId=code,privateId
        pair.deadline=now+45
        state.users[pair.a].untilTime=pair.deadline
        state.users[pair.b].untilTime=pair.deadline
        return nonce
    end)
end

local function message(self,id,nonce)
    return "duel-v1/"..self.place.."/"..id.."/"..nonce
end

function Global:transfer(player,token)
    local id=player.UserId
    local transfer,why=change(self,function(state)
        local row=state.users[key(id)]
        if not owned(self,row,token) or row.sent then return nil,"stale" end
        local pair=state.pairs[row.pair]
        if not pair or not pair.code then return nil,"waiting" end
        row.sent=true
        return {code=pair.code,nonce=row.pair}
    end)
    if not transfer then return nil,why end
    local ok=pcall(function()
        local signature=self.sign(message(self,id,transfer.nonce))
        assert(type(signature)=="string" and #signature>0 and #signature<=256)
        self.send(self.place,player,transfer.code,{nonce=transfer.nonce,signature=signature})
    end)
    if not ok then
        self:cancel(id,token)
        return nil,"transfer-failed"
    end
    return true
end

-- Call only at the configured reserved destination with actual Player instances.
-- The join payload carries no access code, rating, rank or player-selected seat.
function Global:admit(player,data)
    local id=player.UserId
    if self.currentPlace~=self.place or not self.privateId or self.privateId==""
        or type(data)~="table" or type(data.nonce)~="string" or #data.nonce>64
        or type(data.signature)~="string" or #data.signature>256 then return nil,"invalid" end
    local ok,valid=pcall(self.verify,message(self,id,data.nonce),data.signature)
    if not ok or valid~=true then return nil,"invalid" end
    return change(self,function(state)
        local row=state.users[key(id)]
        local pair=state.pairs[data.nonce]
        if not pair or pair.privateId~=self.privateId or not row or row.pair~=data.nonce
            or not row.sent or row.claimed or (pair.job and pair.job~=self.job) then return nil,"stale" end
        pair.job=self.job
        row.arrived=true
        return data.nonce
    end)
end

-- Atomic one-time handoff. The durable ledger remains the final authority.
function Global:take(nonce,first,second)
    if not first or not second or first.UserId==second.UserId then return nil,"missing" end
    return change(self,function(state,now)
        local pair=state.pairs[nonce]
        if not pair or pair.job~=self.job or pair.privateId~=self.privateId then return nil,"stale" end
        local present={[key(first.UserId)]=true,[key(second.UserId)]=true}
        for _,uid in {pair.a,pair.b} do
            local row=state.users[uid]
            if not present[uid] or not row.arrived or row.claimed then return nil,"incomplete" end
        end
        for _,uid in {pair.a,pair.b} do
            state.users[uid].claimed=true
            state.users[uid].untilTime=now+120
        end
        pair.code=nil
        return {ids={tonumber(pair.a),tonumber(pair.b)},key=nonce,window=pair.window}
    end)
end

-- Only call while both Players are present. Recheck their presence after yielding.
function Global:claim(ledger,nonce,first,second)
    local match,why=self:take(nonce,first,second)
    if not match then return nil,why end
    local ok,profiles,expiry=pcall(ledger.claim,ledger,match.key,match.ids,match.window)
    if not ok or not profiles or expiry<=self.clock() then
        if not ok or profiles then pcall(ledger.resolve,ledger,match.key,"cancel") end
        return nil,"claim-failed"
    end
    match.profiles,match.expiry=profiles,expiry
    return match
end

function Global:depart(id,nonce)
    return change(self,function(state)
        local row=state.users[key(id)]
        if not row or row.pair~=nonce or not row.arrived or row.claimed
            or state.pairs[nonce].job~=self.job then return nil,"stale" end
        remove(state,key(id))
        return true
    end)
end

-- Rolling MemoryStore projection only. Publish after committed journal recovery too.
function Global:publish(id,profile)
    local progress=self.rating.progress(profile,self.clock())
    if profile.duelOwner or not progress.rating then return nil,"unplaced" end
    local ok=pcall(function()
        self.board(progress.season):UpdateAsync(key(id),function(old)
            if old and old.version>profile.played then return nil end
            if old and old.version==profile.played then return old,old.rating end
            return {id=id,rating=progress.rating,wins=progress.wins,games=progress.games,
                version=profile.played},progress.rating
        end,30*86400)
    end)
    if not ok then return nil,"unavailable" end
    return true
end

function Global:standings()
    local season=self.rating.progress({},self.clock()).season
    local ok,entries=pcall(function()
        return self.board(season):GetRangeAsync(self.descending,10)
    end)
    if not ok then return nil,"unavailable" end
    local rows={}
    for _,entry in entries do
        local v=entry.value
        table.insert(rows,{id=v.id,rating=v.rating,wins=v.wins,games=v.games})
    end
    return rows
end

-- No defaults for routing or signing. Require a private deployment namespace.
function Global.roblox(options,rating)
    if not options or options.enabled~=true then return nil,"disabled" end
    local prefix=options.namespace
    assert(type(prefix)=="string" and #prefix<=48 and prefix:match("^[%w_%-]+$"))
    local memory=game:GetService("MemoryStoreService")
    local teleport=game:GetService("TeleportService")
    local http=game:GetService("HttpService")
    return Global.new({
        enabled=true,job=game.JobId,currentPlace=game.PlaceId,privateId=game.PrivateServerId,
        place=options.destination,sign=options.sign,verify=options.verify,
        rating=rating,clock=os.time,guid=function() return http:GenerateGUID(false) end,
        pool=memory:GetHashMap(prefix.."_queue_v1"),
        board=function(season) return memory:GetSortedMap(prefix.."_season_"..season) end,
        descending=Enum.SortDirection.Descending,
        reserve=function(place) return teleport:ReserveServerAsync(place) end,
        send=function(place,player,code,data)
            local settings=Instance.new("TeleportOptions")
            settings.ReservedServerAccessCode=code
            settings:SetTeleportData(data)
            teleport:TeleportAsync(place,{player},settings)
        end,
    })
end

return Global
