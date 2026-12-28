
local function squad(item)
    local heroes = {}
    for _, code in {"A", "B", "C"} do
        table.insert(heroes, {code = code, books = {}, gear = {"", "", "", "", "", ""}})
    end
    local build = {side = 1, heroes = heroes, bag = {item}}
    assert(validBuild(build))
    return build
end

local sword, bow = squad("sword"), squad("bow")
local presets = {schemaVersion = 1, slots = {["2"] = bow}, count = 2,
    receipts = {oldSlot = true}, extension = {keep = 42}}
local wallet = {version = 1, rev = 7, left = 2, holds = {reserved = 1700000120},
    receipts = {old = 77}, extension = {keep = 43}}
local receipt = {PlayerId = 1, ProductId = 77, PurchaseId = "new"}
local function buy(store)
    return Wallet.new(store, 77).receipt(receipt)
end

local passed = 0
local function check(name, scenario)
    seconds = 0
    local db = database()
    scenario(db)
    passed += 1
    print(string.format("%-31s %4d %4d %4d %4d", name, db.calls, db.commits, seconds, db.messages))
end
print("scenario                        calls writes sim_s pubs")

-- Negative control. Only these throwaway rows ever expose raw keys to ProfileStore.
for _, key in {"1", "u1"} do
    local row = if key == "1" then presets else wallet
    check("raw overwrite " .. key, function(db)
        db.rows[key] = copy(row)
        local profile = assert(open(db, "a", key, {}))
        assert(db.rows[key].WasOverwritten and next(profile.Data) == nil)
        assert(not equal(db.rows[key], row))
    end)
end

-- A and B see the same backing store. Keep original raw copies outside
-- the candidate's namespace, even on retries and simulated crashes.
local function session(db, candidate, job, key, row, params)
    if candidate then
        local profile = open(db, job, key, row, params)
        if profile then return bridge(profile), profile end
        return nil
    end
    if db.rows[key] == nil then db.rows[key] = copy(row) end
    return db
end
local function saved(db, candidate, key)
    local row = db.rows[key]
    if candidate then return row.Data end
    return row
end
local function close(profile)
    if profile then profile:EndSession() end
end

for _, candidate in {false, true} do
    local function compare(name, scenario)
        check((if candidate then "PS  " else "DEV ") .. name, scenario)
    end

    compare("presets + stale edit", function(db)
        local store, profile = session(db, candidate, "a", "1", presets)
        local save = editor(store)
        db.replay = true
        assert(select(2, save(1, 1, nil, sword)))
        assert(select(2, save(1, 1, nil, sword)))
        local conflict, ok = save(1, 1, nil, bow)
        assert(not ok and equal(conflict.slots["1"], sword))
        close(profile)
        local wanted = copy(presets)
        wanted.slots["1"] = sword
        assert(equal(saved(db, candidate, "1"), wanted))
    end)

    compare("invalid schema", function(db)
        local future = copy(presets)
        future.schemaVersion = 2
        local store, profile = session(db, candidate, "a", "1", future)
        local save = editor(store)
        assert(not select(2, save(1, 1, nil, sword)))
        close(profile)
        assert(equal(saved(db, candidate, "1"), future))
    end)

    compare("100 receipt deliveries", function(db)
        local store, profile = session(db, candidate, "a", "u1", wallet)
        local process = Wallet.new(store, 77).receipt
        db.replay = true
        for i = 1, 100 do assert(process(receipt) == "grant") end
        close(profile)
        local wanted = copy(wallet)
        wanted.receipts.new, wanted.left, wanted.rev = 77, 12, 107
        assert(equal(saved(db, candidate, "u1"), wanted))
        assert(db.calls == (if candidate then 102 else 100))
    end)

    for _, lost in {false, true} do
        compare(if lost then "crash after commit" else "crash before commit", function(db)
            local a = session(db, candidate, "a", "u1", wallet)
            if lost then db.loseReply = true else db.fail = 1 end
            assert(buy(a) == "retry")
            assert(saved(db, candidate, "u1").left == (if lost then 12 else 2))
            -- Abandon A without releasing the lock. B replays the receipt.
            local b = session(db, candidate, "b", "u1", wallet)
            assert(buy(b) == "grant")
            local row = saved(db, candidate, "u1")
            assert(row.left == 12 and row.receipts.new == 77)
            assert(row.rev == (if lost then 9 else 8))
            assert(seconds == (if candidate then 45 else 0))
        end)
    end

    compare("two preset failures", function(db)
        local store, profile = session(db, candidate, "a", "1", presets)
        db.fail = 2
        local save = editor(store)
        assert(select(2, save(1, 1, nil, sword)))
        assert(seconds == 3 and equal(saved(db, candidate, "1").slots["1"], sword))
        close(profile)
    end)

    compare("two editors, distinct slots", function(db)
        local a, owner = session(db, candidate, "a", "1", presets)
        local saveA = editor(a)
        assert(select(2, saveA(1, 1, nil, sword)))
        local b = session(db, candidate, "b", "1", presets, {Cancel = function() return seconds >= 2 end})
        if candidate then
            assert(b == nil and owner:IsActive() and seconds == 5)
            assert(db.rows["1"].MetaData.ForceLoadSession[2] == "b")
            assert(equal(saved(db, true, "1").slots["2"], bow))
            close(owner)
            b = session(db, true, "b", "1", presets)
        end
        local saveB = editor(b)
        assert(select(2, saveB(1, 2, bow, sword)))
        local wanted = copy(presets)
        wanted.slots["1"], wanted.slots["2"] = sword, sword
        assert(equal(saved(db, candidate, "1"), wanted))
    end)

    compare("expired hold on restart", function(db)
        session(db, candidate, "a", "u1", wallet)
        seconds = 121
        local b = session(db, candidate, "b", "u1", wallet)
        assert(buy(b) == "grant" and buy(b) == "grant")
        local row = saved(db, candidate, "u1")
        assert(row.left == 13 and next(row.holds) == nil)
    end)
end

check("PS  acquire retry", function(db)
    db.fail = 2
    assert(open(db, "a", "1", presets))
    assert(db.calls == 3 and seconds == 3)
end)
check("PS  acquire cancellation", function(db)
    db.fail = 10
    assert(open(db, "a", "1", presets, {Cancel = function() return seconds >= 2 end}) == nil)
    assert(seconds == 3 and db.calls == 2 and not db.rows["1"])
end)
check("PS  cancelled rival effect", function(db)
    local a = open(db, "a", "1", presets)
    local b = open(db, "b", "1", presets, {Cancel = function() return seconds >= 2 end})
    assert(b == nil and a:IsActive())
    a.Data.slots["1"] = sword
    a:Save()
    assert(not a:IsActive() and db.rows["1"].MetaData.ActiveSession == nil)
    assert(equal(db.rows["1"].Data.slots["1"], sword))
end)
check("PS  stale owner fenced", function(db)
    local a = open(db, "a", "1", presets)
    local b = open(db, "b", "1", presets)
    local saveB = editor(bridge(b))
    assert(seconds == 45 and select(2, saveB(1, 1, nil, sword)))
    a.Data.slots["1"] = bow
    a:Save()
    assert(not a:IsActive() and b:IsActive() and equal(db.rows["1"].Data.slots["1"], sword))
end)
check("PS  unsaved edit lost", function(db)
    local a = open(db, "a", "1", presets)
    a.Data.slots["1"] = sword
    local b = open(db, "b", "1", presets)
    assert(equal(b.Data, presets))
end)
print(string.format("PASS %d scenarios (including expected incompatibilities)", passed))
