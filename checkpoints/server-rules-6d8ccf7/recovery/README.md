# Server recovery and progression • private delta

Parent 9cace6f974f38ba2dc83b428a015a2974bfa5349. Apply after matchmaking/server.patch from that exact checkpoint. The earlier patch remains intact. No engine, UI, product, ad or launch flag edits.

| Cloud worker | Criteria and provisional offline scores | Result |
|---|---|---|
| /root/onboarding | 18 and 27 both 9 | Five real starting-team wins awarded 200 XP. Hamg at 1, Otch, E00A and U008 at 5. PvP unlocked on the fifth win. Skips rejected. |
| /root/campaign | 19 and 22 remain 8 | Existing host rejected 8 bad proofs and accepted a final-tick result. Settlement is single use. Engine writer unavailable on this baseline. No host edit justified. |
| /root/challenge | 20 at 9.2, 25 at 8 | 26 new ringouts plus the lead's Sky Marshal clear. All 357 have offline scenario clear evidence cumulatively. No tuning. |
| /root/queue | 23 and 24 both 9 for tested state transitions | Split-party cancel, timeout, retry failure, fresh consent and room isolation passed. |
| /root/persistence | 28 at 9, 29 at 8 | Rejected a forced account mismatch and preserved confirmation after a snapshot failure. No production exploit or scheduler performance claim. |

## Behavior and limits

- Defeats on previously cleared regional nodes consumed three daily defeat slots, unlike replay wins that granted nothing. This delta treats all cleared regional nodes as replay-only for defeat XP, including on later days. Losses at 1, 2, 3, 6, 6 after the first five wins changed from 30/30/30/0/0 XP to 0/0/0/30/0. Existing earned values stay untouched. The daily key for legitimate uncleared defeats still groups nodes by tier and stage, so nodes 1 and 6 can share a slot. No data migration, legacy loss change, boost or level change.
- Split pairs now clear stale ready state, room, settings and ticket holds. A sent origin with one departed teammate monitors cancellation at six-second intervals until the existing expiry. No extra travel request from this check. If stranded, the server returns to the existing menu with party.regroupUserId for the original partner only. Use the existing Create Room or Invite on Roblox controls. The optional hint clears on room creation, invite acceptance or restored pair. A new room cannot inherit private retry authority. No automatic invitation or reunion. Reserved capability stays gated. Actual native cross-server travel, user cancellation, connectivity and invite delivery remain pending.
- Commerce now verifies the profile handle owner before receipt lookup or grant. A failed snapshot after a committed payment is logged and cannot reverse confirmation. Three lost write acknowledgments, mismatched products, another account saving, plus a duplicate with no extra write passed. The fixture uses synthetic IDs for the original Commerce handlers and product definitions. No purchases or live saves.
- On this reference engine, the objective writer is absent. The guard test covers proof identity, version, completion, winner and integer tick bounds, plus legacy fallback and disabled unsupported formats. It cannot verify actual in-game success or reject a fabricated early success matching those fields. Verify objective execution and no-op protection on the engine owner's combined build before enabling.
- The 27 new 60 Hz replays earned 21 Platinum, 4 Gold, 1 Silver and 1 Bronze by configured thresholds. This makes 324 cumulative at Platinum pace. Sky Marshal cleared at tick 2285 using 16-stud spacing, Q, E and alternating attacks. On initial approach, the worker observed rival moves or charges in 22/27 with median 249.5 ticks. Five samples without a marker need native observation. A scenario clear can include an environmental elimination after sufficient participation. It does not establish direct final-hit attribution, durable medal storage or player difficulty. No native grades.

## Integration and reversal

In a flat export check all before hashes. Apply with `git apply --check recovery.patch` then `git apply recovery.patch`. For changed engine-owner files reconcile only the four named modules by hunk. Keep ArenaQueue, PlazaParty and SeriesHost together. ArenaProgress is separable. Source hashes were checked and forward and reverse diffs replayed in memory.

To reverse, drain transfers, use `git apply -R --check recovery.patch` then `git apply -R recovery.patch` on the after hashes. Preserve existing receipts, rewards and records. Keep the previous mastery readers and use their post-save-compatible rollback if later backing out that earlier registry. No datastore rollback.

Patch SHA-256 `6b5cdad1c2f1d41c076b64fe1e5293d1bb421b5c59d8e405dcaf568b734d3091`

| Module | Before SHA-256 | After SHA-256 |
|---|---|---|
| ArenaProgress.luau | `9fc4edaf43654917dd74969e1178b309822e3f376f18313e7e6f8f25a1da8de7` | `a886d4a71d00f765bcc3c416a60aa852065181133e3d7347d5e173c64d7a8b44` |
| ArenaQueue.luau | `0a072f8ad980c5b6b99ab3f7843f1cc5397a4fee577d653396bca9d5249a1390` | `48e2d9bafbe2c757577c4c07259da3fdd90a704ed5a0d497b0ccecf1b8d4c566` |
| PlazaParty.luau | `5e0e01b068e720172f51bd5eac529799134f23b141cf9789fe3a2b06ef5aa4a0` | `49b8ade4cfc1b4baf75c7aba40fa15a6b1b6a16357a576587c699a8e62925aeb` |
| SeriesHost.luau | `facb49cac225a2194a63f07364ac7e47f53cd6c26196825dd2da41a2909b89e3` | `1032605571a8ea6984730f012532e08e2f1ad84a7f221fb171c10b893d5265e0` |

## Reproduction

Place proof.mjs and the four Luau fixtures under qa/ alongside the prior runner with the patched modules under source/. Use `node qa/proof.mjs` and `node qa/run.mjs gates split receipts ringouts`. The proof script checks the embedded receipt handler against the actual host. The lead used those inputs via stdin. Store, telemetry, platform and party services were simulated. The 27 replays used the actual reference RingEngine and RingSessions without changing the prior 330 trials.

Ringout columns give trial key, script, ticks, medal and where collected, first rival move or charge tick and first player damage tick. Zero indicates no observed marker.

```text
RESERVATION MOCK PASS explicit 2+2, cancel, TTL, store and travel failure, private and job identity, revoked ownership, partial arrival, rejoin, single use, unrelated room isolation 1
RECOVERY PASS late write, duplicate identity, one passenger, stale retry, permanent failure, cancelled reconnect, restored pair, fresh consent, leader retry
SPLIT PASS cancellation, transient read fault, failed retry, lost seat expiry, original partners only, zero starts
REGROUP PASS source and destination drop, fresh invites and rooms, stale epoch, private retry denied
GATES PASS 5 wins +200, 5 replay wins +0, 5 skips rejected, 3 cleared defeats +0, 2 stage 6 defeats +30 total
RECEIPTS PASS durable grant, 3 lost acknowledgments, duplicate, wrong product, session mismatch, view fault, independent second account
invalid rejected 8 valid at bound, duplicate, legacy, absent hooks passed
h00p_rival 1 681 4 0 0
u008_rival 1 1208 4 241 253
hc06_rival 1 595 4 406 0
uc13_rival 1 905 4 574 0
h00u_rival 1 648 4 336 0
ec01_rival 1 1658 3 380 746
e00c_rival 1 136 4 0 0
ec11_rival 1 932 4 254 0
u005_rival 1 1330 4 0 0
oc35_rival 1 1403 4 245 1151
e00b_rival 1 807 4 642 0
uc31_rival 1 1022 4 300 311
ec36_rival 1 314 4 0 0
hc22_rival 1 1050 4 282 0
ec02_rival 1 1410 4 187 371
oc32_rival 1 532 4 157 0
uc07_rival 2 1109 4 210 227
oc26_rival 2 1740 3 274 529
uc28_rival 2 1446 4 200 352
hc08_rival 3 522 4 157 305
ulic_launch 3 361 4 217 0
vesper_ringout 4 1453 1 207 1180
o009_rival 4 1973 3 187 199
hc23_rival 4 1472 4 187 525
hc33_rival 4 1874 3 427 456
ulic_rival 4 1100 4 270 189
h00s_rival 5 2285 2
```
