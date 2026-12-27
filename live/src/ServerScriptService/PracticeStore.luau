-- Only immutable, server-issued results enter this module. No client save endpoint.
local Store={}
Store.__index=Store
local function validNumber(n,max)
    return type(n)=="number" and n>=0 and n<=max and n%1==0
end
local function profile(value,tag)
    if value==nil then return {version=1,xp=0,best=0,tag=tag,days={}} end
    assert(value.version==1 and validNumber(value.xp,1e12) and validNumber(value.best,125)
        and type(value.days)=="table" and type(value.tag)=="string" and #value.tag<=40,"Invalid practice profile")
    for _,field in {"soloWins","soloKills","casualWins","casualKills"} do
        assert(value[field]==nil or validNumber(value[field],1e12),"Invalid match record")
    end
    return value
end
-- A day bucket outlives midnight by one day so in-flight retries can safely arrive late.
function Store.merge(old,result,today,tag)
    local current=profile(old,tag)
    local day=tostring(result.day)
    if result.day<today-1 or result.day>today then return current end
    local row=current.days[day] or {earned=0,receipts={}}
    -- A zero-XP result still needs a receipt. A retry must not double the match totals.
    if row.receipts[result.id]~=nil then return current end
    local points=0
    if result.windows and result.category~="casual" then
        points=math.min(300-row.earned,math.min(10,result.windows)*5+(result.won and 10 or 0))
    end
    local out=table.clone(current)
    if result.category then
        local group=result.category
        assert((group=="solo" or group=="casual") and validNumber(result.kills,1e9))
        local wins,kills=group.."Wins",group.."Kills"
        out[wins]=(current[wins] or 0)+(result.won and 1 or 0)
        out[kills]=(current[kills] or 0)+result.kills
    end
    out.days={}
    for key,bucket in current.days do
        if tonumber(key)>=today-1 then out.days[key]=bucket end
    end
    local receipts=table.clone(row.receipts)
    receipts[result.id]=points
    out.days[day]={earned=row.earned+points,receipts=receipts}
    out.xp+=points
    if points>0 then out.best=math.max(out.best,math.min(20,result.events)*5+(result.won and 25 or 0)) end
    return out
end

function Store.new(enabled,universe,place)
    -- Server-only configuration. No ID defaults, no Studio API path.
    local live=enabled==true and not game:GetService("RunService"):IsStudio()
        and game.GameId>0 and game.PlaceId>0 and game.GameId==universe and game.PlaceId==place
    return setmetatable({live=live,localData={},scores={}},Store)
end
function Store:profiles()
    assert(self.live,"Online storage is disabled")
    if not self.data then self.data=game:GetService("DataStoreService"):GetDataStore("FrostboundPractice_v1") end
    return self.data
end
function Store:leaders()
    assert(self.live,"Online storage is disabled")
    if not self.board then self.board=game:GetService("DataStoreService"):GetOrderedDataStore("FrostboundPracticeBest_v1") end
    return self.board
end
function Store:read(key,tag)
    local old=self.localData[key]
    if self.live then old=self:profiles():GetAsync(key) end
    return profile(old,tag)
end
function Store:save(key,result,today,tag)
    local function apply(old) return Store.merge(old,result,today,tag) end
    if self.live then return self:profiles():UpdateAsync(key,apply) end
    self.localData[key]=apply(self.localData[key])
    return self.localData[key]
end
function Store:index(tag,best)
    if self.live then
        self:leaders():UpdateAsync(tag,function(old) return math.max(old or 0,best) end)
    else self.scores[tag]=math.max(self.scores[tag] or 0,best) end
end
function Store:top()
    local list={}
    if self.live then
        list=self:leaders():GetSortedAsync(false,5):GetCurrentPage()
    else
        for k,v in self.scores do table.insert(list,{key=k,value=v}) end
        table.sort(list,function(a,b) return a.value>b.value or a.value==b.value and a.key<b.key end)
    end
    local rows={}
    for i=1,math.min(5,#list) do
        local entry=list[i]
        if validNumber(entry.value,125) and type(entry.key)=="string" and entry.key:match("^%x+$") then
            table.insert(rows,{tag=entry.key:sub(1,8),best=entry.value})
        end
    end
    return rows
end
return Store
