-- A single writer owns an account for a bounded lease. Studio uses only the in-memory branch.
-- Scheduler and stores are injected so retry, fencing and shutdown can be exercised offline.
local Repo = {}
Repo.__index = Repo
local LEASE, REFRESH = 150, 45
local function retry(self, work)
    for attempt = 1, 3 do
        local ok, value = pcall(work)
        if ok then return true, value end
        if attempt < 3 then self.io.wait(attempt) end
    end
    return false
end

function Repo.new(io, P, copy, Cup)
    return setmetatable({io = io, P = P, copy = copy, cup = Cup, memory = {},
        accounts = {}, seasons = {}, pending = 0}, Repo)
end

local function readable(self, row)
    return type(row) == "table" and row.version == 2
        and type(row.owner) == "string" and type(row.expires) == "number"
        and row.expires >= 0 and row.expires % 1 == 0 and row.expires < 1e12
        and self.P.valid(row.data)
end

function Repo:open(id)
    if self.accounts[id] then return nil end
    local io = self.io
    local h = {id = id, key = "u_" .. id, owner = io.guid(), dirty = 0, written = 0}
    self.accounts[id] = h
    if not io.db then
        h.data = self.copy(self.memory[id]) or self.P.newProfile(nil)
    else
        -- Read the prior profile only for a new V2 record. Never mutate or copy its XP.
        local ok, prior = retry(self, function() return io.db:GetAsync(h.key) end)
        local initial
        if ok and prior == nil then
            local found, old = retry(self, function() return io.legacy:GetAsync(h.key) end)
            if found then initial = self.P.newProfile(old) end
            ok = initial ~= nil
        end
        if ok then
            local acquired, saved = retry(self, function()
                return io.db:UpdateAsync(h.key, function(old)
                    local now = io.now()
                    if old ~= nil then
                        if not readable(self, old) then return nil end
                        if old.owner ~= "" and old.owner ~= h.owner and old.expires > now then return nil end
                    elseif not initial then return nil end
                    local row = if old then table.clone(old) else {version = 2, data = initial}
                    row.owner, row.expires = h.owner, now + LEASE
                    return row
                end)
            end)
            if acquired and saved and saved.owner == h.owner then
                h.data, h.expires = self.copy(saved.data), saved.expires
            end
        end
    end
    if not h.data then
        self.accounts[id] = nil
        return nil
    end
    h.paidReceipts=self.copy(h.data.commerce and h.data.commerce.receipts or {})
    h.nextWrite = io.now() + REFRESH
    return h
end

function Repo:usable(h)
    return h ~= nil and self.accounts[h.id] == h and h.data ~= nil and not h.closing
        and (not h.expires or h.expires > self.io.now())
end

local function discard(self, h)
    if self.accounts[h.id] == h then self.accounts[h.id] = nil end
    self.io.report("Progress session ended. Stored data was left intact.")
    if not h.closing then self.io.lost(h) end
end

local function flush(self, h)
    if h.writing or not h.data or self.accounts[h.id] ~= h then return end
    h.writing = true
    self.pending += 1
    self.io.spawn(function()
        repeat
            local snapshot, rev, closing = self.copy(h.data), h.dirty, h.closing == true
            if not self.P.valid(snapshot) then
                discard(self, h)
                break
            end
            if self.io.db then
                local ok, row = retry(self, function()
                    return self.io.db:UpdateAsync(h.key, function(old)
                        -- A stale session cannot overwrite a new lease, even after retry.
                        if not readable(self, old) or old.owner ~= h.owner then return nil end
                        local nextRow = table.clone(old)
                        nextRow.data = snapshot
                        nextRow.owner = if closing then "" else h.owner
                        nextRow.expires = if closing then 0 else self.io.now() + LEASE
                        return nextRow
                    end)
                end)
                if not ok then
                    if self.io.now() >= h.expires then
                        discard(self, h)
                        break
                    end
                    self.io.report("Progress save delayed. Retrying the existing session.")
                    h.nextWrite = self.io.now() + 5
                    break
                end
                if not row then
                    discard(self, h)
                    break
                end
                h.expires = row.expires
            else
                self.memory[h.id] = snapshot
            end
            h.paidReceipts=self.copy(snapshot.commerce and snapshot.commerce.receipts or {})
            h.written = rev
            h.nextWrite = self.io.now() + REFRESH
            if closing then self.accounts[h.id] = nil end
            local ok = pcall(self.io.committed, h.id, snapshot)
            if not ok then self.io.report("Leaderboard refresh deferred.") end
        until closing or (h.written == h.dirty and not h.closing)
        h.writing = nil
        self.pending -= 1
    end)
end

-- Check the last confirmed row, not a merely queued in-memory grant.
function Repo:paidReceipt(h, receipt, key)
    return h~=nil and h.paidReceipts~=nil and h.paidReceipts[receipt]==key
end

function Repo:changed(h, immediate)
    if not self:usable(h) then return end
    h.dirty += 1
    if immediate then flush(self, h) else h.nextWrite = math.min(h.nextWrite, self.io.now() + 3) end
    return h.dirty
end

-- Free reward confirmations use the same fenced durable-write boundary as
-- payment receipts. No client-visible success for a merely queued revision.
function Repo:committedRevision(h,revision)
    return type(revision)=="number" and self:usable(h) and h.written>=revision
end

function Repo:close(h)
    if h and self.accounts[h.id] == h and not h.closing then
        h.closing = true
        flush(self, h)
    end
end

local function season(self, week)
    local s = self.seasons[week]
    if not s then
        s = {week = week, key = "week_" .. week, nextRead = 0, nextWrite = 0, changes = {}}
        self.seasons[week] = s
    end
    return s
end

function Repo:board(week)
    local s = self.seasons[week]
    return s and s.board
end

local function updateWeek(self, s, requestRead)
    local io, Cup = self.io, self.cup
    local now = io.now()
    if s.working or (s.board and s.board.closed) or now < s.nextWrite then return end
    local submit = next(s.changes) ~= nil
    if not submit and not requestRead then return end
    if not submit and now < s.nextRead then return end
    local changes = s.changes
    s.changes, s.working = {}, true
    self.pending += 1
    io.spawn(function()
        -- The week ends at Monday midnight. Allow 60 seconds for writes already in flight.
        -- Finalization and the last submissions serialize on this same key.
        local function update(old)
            if old and old.closed then return old end
            local nextRow = Cup.merge(old, changes)
            if nextRow and io.now() >= Cup.endsAt(s.week) + 60 then nextRow.closed = true end
            return nextRow
        end
        local ok, raw = retry(self, function()
            if not io.seasons then return update(s.raw) end
            if submit or io.now() >= Cup.endsAt(s.week) + 60 then
                return io.seasons:UpdateAsync(s.key, update)
            end
            return io.seasons:GetAsync(s.key) or {v = 2, rows = {}}
        end)
        local board = if ok then Cup.board(raw) else nil
        if board then
            if not io.seasons then s.raw = raw end
            s.board, s.readAt = board, io.now()
            s.nextRead = io.now() + (if io.now() >= Cup.endsAt(s.week) then 10 else 90)
            s.nextWrite = 0
            if not pcall(io.standings, s.week, board) then io.report("Tournament notification deferred.") end
        else
            for id, row in changes do
                if not s.changes[id] then s.changes[id] = row end
            end
            s.nextWrite = io.now() + 6
            io.report("Tournament standings unavailable. Pending results retained.")
        end
        s.working = nil
        self.pending -= 1
    end)
end

function Repo:publish(week, changes)
    local s = season(self, week)
    if s.board and s.board.closed then return end
    for id, row in changes do
        local old = s.changes[id]
        if not old or row.n > old.n or row.forfeit then s.changes[id] = row end
    end
    updateWeek(self, s, true)
end

function Repo:refresh(week, manual)
    local s = season(self, week)
    if manual and s.readAt and self.io.now() - s.readAt >= 15 then s.nextRead = 0 end
    updateWeek(self, s, true)
end

function Repo:step()
    local now = self.io.now()
    for _, h in self.accounts do
        if not h.data or h.writing then continue end
        if h.expires and h.expires <= now then discard(self, h)
        elseif now >= h.nextWrite and (self.io.db or h.dirty > h.written or h.closing) then flush(self, h) end
    end
    for _, s in self.seasons do
        if next(s.changes) then updateWeek(self, s, false) end
    end
end

function Repo:busy()
    if self.pending > 0 or next(self.accounts) then return true end
    for _, s in self.seasons do if next(s.changes) then return true end end
    return false
end

return table.freeze(Repo)
