# Server and player systems • private candidate
Incremental from the release server-rules branch after mastery/mastery.patch, prior branch tip 091ae5ef84d5ce7c1e7bbeddb760b31310af8cc3. Apply only to files matching the before column. For a diverged integration use three-way merge by module, retaining the engine team's newer hunks. No flags enabled, new datastores, schema changes or engine/UI edits.

| Cloud task | Criteria | Provisional offline scores | Narrow evidence |
|---|---|---|---|
| /root/onboarding | 18, 27 | 9, 9 | Two win paths at five campaign XP boundaries. Retains boost if it adds zero XP. Earlier first-win grant logic unchanged. |
| /root/campaign | 19, 22 | 8, 8 | Rejected 5 invalid service calls previously admitted. Three valid admissions with stub combat support. No claim of new encounter execution. |
| /root/challenge | 20, 25 | 8.8, 7.5 | Nine new reproducible clears at Platinum pace. 330 of 357 cumulative, 303 Platinum pace. Targets and combos complete. 27 ringouts remain unproven. One live-simulation tier-one rival sample. Tips only, no balance changes. |
| /root/queue and lead | 23, 24 | 9, 8 | 10 queue cases, party consent, reserved-party recovery and isolated failure using service mocks. Social score is lead estimate. |
| /root/persistence | 28, 29 | 9, 8 | Rejected three writes after expiry. Preserved legitimate retry and takeover. No Roblox load measurement. |

## Apply and rollback
In a flat export of the exact seven modules, use `git apply --check server.patch` then `git apply server.patch`. For QA, keep the repository module in source alongside the other six so the existing runner chooses the patched version. Put the three new fixtures alongside the existing qa/run.mjs and run `node qa/run.mjs gate party transfer recovery server challenge`. Lead tests used that harness in memory with module substitutions. The challenge uses the reference RingSessions and RingEngine at 60 Hz. Other tests stub Roblox services and combat admission. SeriesHost was compiled and its room gate exercised in isolation.

After draining active reservations, undo just this delta with `git apply -R --check server.patch` and `git apply -R server.patch` against the after hashes. Keep prior mastery save readers. If also reverting the earlier mastery expansion, use that checkpoint's post-save compatible rollback once new records exist. Never restore old player data or regrant spent items.

SHA-256 of server.patch is `481834e1ba01505220bfddb923403037bd07d39f0f5e6cab72ebe2fcd3de6044`.

| Module | Before SHA-256 | After SHA-256 |
|---|---|---|
| ArenaConfig.luau | `31f262baf2912e78fc54c528896011c7d34f4b668c807205605b5e8155f29364` | `fa6586be012e3f47f88ede701f22237d8c69b2f5f5ee88680ecad14d1776715f` |
| ArenaMatches.luau | `c4d832286b11f8f18cc0a383de4ddda8de541ac1c9f0e0edcadb9f10ea5d0e02` | `928231e008dbae89d2d96e7452d9ed8b0d744baed5a5034874b8cca5052e1d12` |
| ArenaProgress.luau | `bfdf913bcd67656f2f7deb74ac088d06db297f24572145ea8e88d8208f8c67d7` | `9fc4edaf43654917dd74969e1178b309822e3f376f18313e7e6f8f25a1da8de7` |
| ArenaQueue.luau | `78977425d5feae34ce20946ba91b15598ab6146524a090531e841c2663effe73` | `0a072f8ad980c5b6b99ab3f7843f1cc5397a4fee577d653396bca9d5249a1390` |
| ArenaRepository.luau | `d64a6cbf3d92b8c4e7c31bcb8ef725e68f65c13d1109f18c88c3d5789977d24c` | `60ce8017c52fc51d5c845821518b1821465e6e98e196deb76b5c325300f78ab2` |
| PlazaParty.luau | `26f2bd13d71140be195693db812b431d0bfb21788775af6dcef0bf52a293ecfb` | `5e0e01b068e720172f51bd5eac529799134f23b141cf9789fe3a2b06ef5aa4a0` |
| SeriesHost.luau | `bdb68aa4febc44d61a552846865dc2c7e576b99d339758b0a03f4bbebcd3d566` | `facb49cac225a2194a63f07364ac7e47f53cd6c26196825dd2da41a2909b89e3` |

## Integration limits
The 30-second offer remains explicit, solo Smash only, unranked practice. Rated play remains human-only. Transfer requires the existing live/menu, 2v2 capability and SmashReservedBattleReady gates. Leave disabled pending real transport, menu and four-client acceptance. Retry is bounded to one failed passenger attempt per player, matching pool, job and attempt with fresh eligibility and reservation checks. Flooded waits 15 seconds. Other permanent failures or a missed safety window release locally. Whole pairs at destination can reform in their own seat order, then both must ready before leader requeues. A permanent split where one passenger never arrives cannot be reunited automatically. Pending cancellation still needs verification against the final UI. No native TeleportInitFailed, MemoryStore, cross-server arrival, DataStore, commerce or wall-clock performance claim.

## Combined offline log
The final four columns for each trial give its key, ticks to finish, medal and first observed rival attack or charge tick.
```text
GATE PASS no unsupported rooms, invite-only fallback, 1v1 seat limit, coalesced lobby refresh, disconnect retains leader rules, leave clears rules
PARTY PASS expiry, friendship, epoch, nonce, leader, capacity 4, team order, ready, cancel, ownership, stale start, departure, disband 1 73
RESERVATION MOCK PASS explicit 2+2, cancel, TTL, store and travel failure, private and job identity, revoked ownership, partial arrival, rejoin, single use, unrelated room isolation 1
RECOVERY PASS late write, duplicate identity, one passenger, stale retry, permanent failure, cancelled reconnect, restored pair, fresh consent, leader retry
XP PASS 10/10 capped regional and legacy rewards
LEASE PASS 5/5 expiry, stalled transform, retry, valid close, takeover
ADMISSION PASS 5 refusals, 3 legal starts using a supported stub adapter
SEARCH PASS 10/10 session, identity, offer, opt-in, timeout, duplicates and late response
ec14_chain 232 4 null
uc09_focus 400 4 null
edem_chain 217 4 null
hc06_focus 230 4 null
ec29_chain 301 4 null
hamg_rival 881 4 273
e00a_focus 277 4 null
ec14_focus 336 4 null
ec11_focus 165 4 null
```
