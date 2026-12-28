# Cross-server private pilot — disabled

Base 7c5449c. DuelGlobal is standalone. No bootstrap, project mapping, UI, destination ID or live storage changes. Keep local competition and its handoff unchanged. Run from repository root with Node, luau-web and Python 3:

    python3 tests/duel/global.py
    python3 tests/duel/competition.py

## Before wiring

- The integration owner must map DuelGlobal beside DuelRating on both server builds if using explicit Rojo paths. Require only on the server. Global.roblox({}) returns disabled without touching services.
- A private published same-experience destination, allowlisted source places, isolated namespace and a server-only authenticated signing provider shared across jobs are prerequisites. Pass enabled=true, namespace, destination, sign(message) and verify(message,signature) to Global.roblox(options, Rating). Use a vetted MAC implementation, a dedicated key per environment and compact textual signatures. No secrets in clients, TeleportData, source or logs. The tests use a fake signature registry to test binding, not actual cryptography. Missing dependencies must keep the pilot off.
- Both source and destination need the same durable Ledger and ranked rules. No independent rating pools and no concurrent local and global tickets. Leave production disabled. Do not start a local match while a global claim is uncertain.

## Server owner sequence

1. Validate connection ownership and ranked eligibility as in Rank.ready. Call join(player.UserId, freshServerProfile) once, keep token server-side against the exact Player. Poll every 5 seconds. Schedule pair() with jitter on a bounded worker while searching. It reuses Rating.pick across jobs. No worker needs access to other players' tokens. One record supports 16 concurrent seats including transfers, up to 16 live rival exclusions per player. Full or excessive history fails closed. This deliberately trades throughput for atomic cancellation and reservation. Measure MemoryStore budgets before scaling.
2. Cancel on explicit cancellation or a departure before transfer. A stale connection cannot cancel a newer token. On ready capture the second poll return value (attempt nonce) with the token, then call transfer(player,token) once. Suppress ordinary leave cleanup during successful transit. Bind TeleportInitFailed to the matching Player and attempt nonce from TeleportOptions, call cancel with the original captured token, then offer retry. Never trust client-reported failure. A queue heartbeat expires after 20 seconds, search stops at 120, reservation at 15 and transfer at 45. A new job waits for cancellation or expiry before fresh join. Recovery after uncertain service failures is by expiry, never by guessing success.
3. At the reserved destination verify source place and universe via Player:GetJoinData(), reject VIP and public instances, and call admit(player,join.TeleportData). Validate each actual Player. Both must arrive on the same job. Call depart(id,nonce) on departure before claim. Return stranded players to the private lobby on timeout or invalidation. Teleport is not atomic. One arrival never starts a fight.
4. Call claim(ledger,nonce,first,second) once with both connected Players. This consumes take internally. Use the returned key, ordered ids, profiles and expiry directly in the existing ranked draft path. Do not claim twice. Check both connections again after the yield. If either left before draft, cancel the ledger journal and return the survivor without scoring. Keep Rank.heartbeat and existing settlement after draft. The queue fence expires after 120 seconds, durable ownership remains authoritative. No mid-fight reconnect or forfeit rule changes.
5. On committed settlement and verified profile load, publish(userId,profile). Retry read-model failures with backoff independently of settlement. standings() returns at most ten placed players by descending rating across servers. Ties follow sorted-map key order. Cache reads and rate-limit requests. This is a rolling 30-day projection within each 90-day season. Equal-version refresh extends retention, older writes cannot replace newer records. Inactive entries can expire and repopulate on login. Never issue rewards from this view.

## Remaining gate

Use two private source jobs and a reserved destination in Roblox clients. Test partial arrivals, platform splits, delayed acknowledgements, cancelled transfers, player removal during ledger calls, lease recovery, throttling and seasonal refresh. No live teleport or persistence evidence from the simulated suite.

[MemoryStoreHashMap](https://create.roblox.com/docs/reference/engine/classes/MemoryStoreHashMap) · [MemoryStoreSortedMap](https://create.roblox.com/docs/reference/engine/classes/MemoryStoreSortedMap) · [TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService) · [Player.GetJoinData](https://create.roblox.com/docs/reference/engine/classes/Player#GetJoinData)
