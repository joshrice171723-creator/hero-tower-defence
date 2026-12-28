-- Standalone Luau only. Three reviewed sources are inserted by run.py.
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in value do result[k] = copy(v) end
    return result
end

local seconds = 0
local os = {
    time = function() return 1700000000 + seconds end,
    clock = function() return seconds end,
}
local function noop() end
local task = {
    wait = function(delay)
        seconds += delay or 1
        assert(seconds < 10000, "unexpected retry loop")
    end,
    spawn = function(fn, ...)
        local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
        local ok, message = coroutine.resume(thread, ...)
        assert(ok, message)
    end,
}
local Enum = {ProductPurchaseDecision = {PurchaseGranted = "grant", NotProcessedYet = "retry"}}
local Instance = {new = function(kind)
    assert(kind == "DataStoreOptions")
    return {SetExperimentalFeatures = noop}
end}
local script = {Name = "OfflineTrial"}
local function warn(message)
    assert(message:find("injected") or message:find("Invalid profile"), message)
end

-- Each UpdateAsync works on a snapshot. A lost reply happens after commit.
local function database()
    local db = {rows = {}, calls = 0, commits = 0, fail = 0, messages = 0}
    function db:UpdateAsync(key, transform)
        self.calls += 1
        if self.fail > 0 then
            self.fail -= 1
            error("injected outage")
        end
        if self.replay then
            self.replay = false
            transform(copy(self.rows[key]))
        end
        local value = transform(copy(self.rows[key]))
        if value == nil then return nil end
        self.rows[key] = copy(value)
        self.commits += 1
        if self.loseReply then
            self.loseReply = false
            error("injected lost reply")
        end
        return copy(value), {Version = tostring(self.commits)}
    end
    return db
end

-- Isolate ProfileStore module state per server. Drop messages to model a partition.
local function server(db, job)
    local guid = 0
    local services = {
        DataStoreService = {GetDataStore = function(_, name)
            assert(name == "Synthetic")
            return db
        end},
        HttpService = {GenerateGUID = function()
            guid += 1
            return job .. "-" .. guid
        end},
        MessagingService = {
            SubscribeAsync = function() return {Disconnect = noop} end,
            PublishAsync = function() db.messages += 1 end,
        },
        RunService = {Heartbeat = {Connect = noop}, IsStudio = function() return false end},
    }
    local game = {
        PlaceId = 1, JobId = job, BindToClose = noop,
        GetService = function(_, name) return assert(services[name]) end,
    }
    -- INSERT PROFILESTORE
end

local Wallet = (function()
    -- INSERT WALLET
end)()

local function editor(store)
    local memoryOnly = false
    local function presetStore() return store end
    local Tiers = {team = {A = 1, B = 1, C = 1}}
    local vendors, Rules = {sword = true, bow = true}, {tomes = {}}
    -- INSERT PRESET
    return saveBuild, same, validBuild
end
local _, equal, validBuild = editor(nil)

-- Trial bridge, for serialized fixture calls only. Preserve the game payload
-- within Data. Never report a grant based on a pending in-memory edit.
local function bridge(profile)
    local store = {}
    function store:UpdateAsync(key, change)
        assert(profile.Key == key and profile:IsActive(), "inactive session")
        local nextRow = change(copy(profile.Data))
        if not nextRow then return nil end
        profile.Data = nextRow
        profile:Save()
        if not profile:IsActive() or not equal(profile.LastSavedData, nextRow) then
            error("unconfirmed save")
        end
        return copy(profile.LastSavedData)
    end
    return store
end

local function open(db, job, key, seed, params)
    local module = server(db, job)
    local store = module.New("Synthetic", copy(seed))
    return store:StartSessionAsync(key, params)
end
