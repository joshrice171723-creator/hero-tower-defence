-- Only the service surfaces touched by the generated modules are stubbed.
local function signal()
    return {Connect = function(self, handler) self.handler = handler end}
end
local wire = {OnServerEvent = signal(), OnClientEvent = signal()}
function wire:IsA(kind) return kind == "RemoteEvent" end
function wire:FireServer(bytes, refs)
    assert(next(refs) == nil)
    self.attack = bytes
end
function wire:FireClient(player, bytes, refs)
    assert(player == "A" and next(refs) == nil)
    self.state = bytes
end
local function lookup(self, key) return assert(self[key]) end
local folder = {FindFirstChild = lookup, WaitForChild = lookup, ZAP_RELIABLE = wire}
local function services(client)
    return {
        GetService = lookup,
        ReplicatedStorage = {FindFirstChild = lookup, WaitForChild = lookup, ZAP = folder},
        RunService = {
            IsClient = function() return client end,
            IsServer = function() return not client end,
            IsRunning = function() return true end,
        },
        Players = {PlayerRemoving = signal()},
    }
end
local unusedFrames = {Angles = function() return false end}
local server = makeServer(services(false), {}, unusedFrames)
local client = makeClient(services(true), {}, unusedFrames)
local rowsReceived
client.Snapshot.SetCallback(function(rows) rowsReceived = rows end)
local received = 0
server.Attack.SetCallback(function(player, target)
    assert(player == "A" and target == 42)
    received += 1
end)
local function attacks(n)
    wire.attack = nil
    for i = 1, n do client.Attack.Fire(42) end
    client.SendEvents()
    assert(buffer.len(wire.attack) == n * 5)
    return wire.attack
end
local function snapshot(rows)
    wire.state = nil
    server.Snapshot.Fire("A", rows)
    server.SendEvents()
    return wire.state
end
local onAttack = wire.OnServerEvent.handler
local onState = wire.OnClientEvent.handler
local one = attacks(1)
onAttack("A", one, {})
assert(received == 1)
print("attack bytes", buffer.len(one))

-- Mirror Frame's selection and quantization, independently of its buffer writer.
local function pack(units, hidden)
    local rows = {}
    for _, u in units do
        if not u.alive or hidden[u.uid] then continue end
        assert(#rows < 64, "snapshot cap")
        table.insert(rows, {
            uid = u.uid, code = u.selecting and "efon" or u.formCode or u.code,
            x = math.round(u.x), y = math.round(u.y),
            fraction = math.clamp(math.ceil(65535 * (u.hp / u.maxHp)), 0, 65535),
            flags = u.t + (u.hero and 4 or 0) + (u.building and 8 or 0) + (u.frozen and 16 or 0),
            heading = math.round(u.angle * 128 / math.pi) % 256,
            strike = (u.strike or 0) % 256, level = u.level,
        })
    end
    return rows
end

local function fixture(n)
    local units, heroes = {}, {}
    for i = 1, n + 2 do
        local u = {
            uid = i, code = "H001", alive = i ~= n + 1,
            x = i == 1 and -32768 or -i - 0.5, y = i == 1 and 32767 or i + 0.25,
            hp = i * 1.5, maxHp = 100, angle = -i * 0.3, t = 1 + i % 2,
            hero = i % 3 ~= 0, building = i % 3 == 0, frozen = i % 4 == 0,
            selecting = i % 5 == 0, formCode = i % 7 == 0 and "F002" or nil,
            strike = 255 + i, level = i % 20 + 1,
        }
        units[i] = u
        if u.hero and i <= n then heroes[i] = u end
    end
    return units, {[n + 2] = true}, heroes
end

local singleState
local function compare(n)
    local units, hidden, heroes = fixture(n)
    local baseline = Frame.encode(units, hidden)
    local expected = Frame.decode(baseline, {units = {}}, heroes)
    local rows = pack(units, hidden)
    local packet = snapshot(rows)
    assert(#expected == n and #rows == n)
    assert(buffer.len(baseline) == 18 * n and buffer.len(packet) == 2 + 18 * n)
    assert(buffer.tostring(packet) == string.char(0, n) .. buffer.tostring(baseline))
    rowsReceived = nil
    onState(packet, {})
    assert(#rowsReceived == n)
    for i, row in rows do
        for field, v in row do assert(rowsReceived[i][field] == v) end
        assert(expected[i].uid == row.uid and expected[i].x == row.x)
        assert(expected[i].y == row.y and expected[i].code == row.code)
        assert(expected[i].level == row.level and expected[i].strike == row.strike)
        assert(expected[i].angle == row.heading * math.pi / 128)
        assert(expected[i].t == row.flags % 4 and expected[i].hero == (bit32.band(row.flags, 4) ~= 0))
        if expected[i].hero then assert(expected[i].hp == heroes[row.uid].hp) end
    end
    -- A raw Zap snapshot is never a legacy frame, even with zero units.
    assert(not pcall(Frame.decode, packet, {units = {}}, heroes))
    if n == 1 then singleState = packet end
    if n == 0 or n == 1 or n == 16 or n == 32 or n == 64 then
        print("units / Frame B / Zap B", n, buffer.len(baseline), buffer.len(packet))
    end
end
for n = 0, 64 do compare(n) end
local many, hidden = fixture(65)
assert(buffer.len(Frame.encode(many, hidden)) == 1170)
assert(not pcall(pack, many, hidden))
assert(not pcall(server.Snapshot.Fire, "A", table.create(65, {})))
print("PASS 65 sizes, 2080 rows, hidden/dead filtering, header mismatch; 65 units refused")

local function bytes(s) return buffer.fromstring(s) end
local function byteAt(b, i, value)
    local copy = bytes(buffer.tostring(b))
    buffer.writeu8(copy, i, value)
    return copy
end
local function concat(a, b) return bytes(buffer.tostring(a) .. buffer.tostring(b)) end
local function attackId(id)
    local b = buffer.create(5)
    buffer.writeu32(b, 1, id)
    return b
end
local badStates = {
    byteAt(singleState, 0, 9), byteAt(singleState, 1, 65),
    byteAt(singleState, 2, 0), byteAt(singleState, 16, 32),
    bytes(string.sub(buffer.tostring(singleState), 1, -2)),
}
for _, b in badStates do
    rowsReceived = nil
    assert(not pcall(onState, b, {}) and rowsReceived == nil)
end
local badAttacks = {
    "wrong type", byteAt(one, 0, 1), attackId(0), attackId(10000001),
    bytes(string.sub(buffer.tostring(one), 1, 4)),
}
received = 0
for _, b in badAttacks do assert(not pcall(onAttack, "A", b, {}) and received == 0) end
local partial = concat(one, bytes(string.char(255)))
assert(not pcall(onAttack, "A", partial, {}) and received == 1)
local burst = attacks(17)
received = 0
onAttack("A", burst, {})
assert(received == 17)
print("PASS raw Zap errors on 5 bad snapshots and 5 bad attacks; bad suffix dispatched 1; raw burst dispatched 17/17")

-- A mock ingress guard specific to this one schema. Validate the whole batch
-- before entering Zap. Limit command count per packet and charge per callback.
local function guarded(player, b, refs)
    if typeof(b) ~= "buffer" or type(refs) ~= "table" or next(refs) ~= nil then return false end
    local len = buffer.len(b)
    if len == 0 or len > 80 or len % 5 ~= 0 then return false end
    for i = 0, len - 1, 5 do
        local id = buffer.readu32(b, i + 1)
        if buffer.readu8(b, i) ~= 0 or id < 1 or id > 10000000 then return false end
    end
    onAttack(player, b, refs)
    return true
end
received = 0
for _, b in badAttacks do assert(not guarded("A", b, {})) end
for _, b in {partial, concat(one, attackId(0)), burst, buffer.create(0)} do
    assert(not guarded("A", b, {}))
end
assert(not guarded("A", one, {1}) and received == 0)
print("PASS mock guard refused 10/10 invalid envelopes, 0 callbacks")

local now = 0
local function handler()
    local limits, counts = {}, {A = 0, B = 0}
    return function(player, id)
        limits[player] = limits[player] or {time = now, budget = 16}
        -- 42 is the only synthetic target eligible for an attack.
        if spend(limits[player], now) and number(id) and id == 42 then counts[player] += 1 end
    end, counts
end
local legacy, old = handler()
local candidate, new = handler()
server.Attack.SetCallback(candidate)
local function send(player, t, n, accepted)
    now = t
    local start = old[player]
    for i = 1, n do legacy(player, 42) end
    while n > 0 do
        local batch = math.min(n, 16)
        assert(guarded(player, attacks(batch), {}))
        n -= batch
    end
    assert(old[player] - start == accepted and old[player] == new[player])
end
send("A", 0, 20, 16)
send("B", 0, 1, 1)
send("A", 0.5, 8, 6)
send("A", 1.5, 14, 12)
send("A", 10, 20, 16)
assert(guarded("B", attackId(43), {}) and new.B == 1)
print("PASS Frame bus model and guarded Zap accepted A 50/62 (16,6,12,16), B 1/1; ineligible target rejected")
print("attack payload proxy B / Zap B / 16 batched Zap B", #string.pack("<c6d", "attack", 42), buffer.len(one), buffer.len(attacks(16)))
