# Hero Smash Arena server polish

This revision supersedes the first server checkpoint. It changes only PlazaParty and SeriesHost from commit 947666397ce3da4680fde3081f36e4cc705bc2ce. Both patches below lead to the same seven-module result. Choose one based on the installed hashes.

| Starting point | Patch to apply once |
| --- | --- |
| Exact 6d8ccf7 integrated core | server-rules.patch |
| First server checkpoint at 9476663 | polish.patch |

The receipt includes module class, index, original, prior and final hashes. The bundle includes the exact Luau sources, fixtures, outputs and after-save recovery patch in diff/. The parent directory contains the previous artifacts for reproducibility.

Decoded ZIP SHA-256 is `4838d5ec7b13a1ae3f4f6083647ca20a69f4fb712537925f7b3462dc1014bf15`. The updated host contract and regression fixtures are included in the ZIP.

## What changed

A leader can save the room rules before issuing the first invitation. The rules survive joining or leaving while the same leader stays. Changing leaders clears them. A 1v1 room stops at two seats, including on engines offering only 1v1. A teammate changing readiness invalidates pending Start or Queue commands. A busy teammate cannot prevent another eligible member from leaving. A single deferred refresh restores the controls for returning members. Servers without support for human matches keep the existing platform invitation fallback.

The same six-step sequence recorded 0/6 checks on the previous checkpoint and 6/6 here. One stale Start also consumed the valid retry in the previous run. These checks describe a single sequence. They do not represent six independent defects. See evidence/room-before.txt and evidence/polish.txt. The gate fixture exercises the relevant SeriesHost setup and the actual party module using engine capability stubs. The party, teammate ping, transfer, starter and host checks passed. Unchanged registry and persistence evidence is retained from the first checkpoint.

## Open integration work

The engine capability handshake is still absent on the supplied core. The UI copy inspected in the cloud supports private room Start, Ready and Cancel. It has no separate button for the explicit 2+2 Queue action. Do not repurpose private Start for public matchmaking. Leave SmashReservedBattleReady off pending UI, engine and Roblox service acceptance. No game was published.

## Merge and recovery

Apply server-rules.patch once to exact originals extracted flat by module name. Skip this step if using the two-file upgrade path above. The prior-combat directory in the parent folder on this branch is a separate earlier-base handoff for the engine owner. Never apply it blindly to the integrated core.

Before any new records have been persisted, reversing the patch restores the exact baseline. After writes, the original validator would reject new medal keys. Apply diff/after-save-rollback.patch to this server checkpoint instead. That restores the earlier host, progression, queue and party behavior with a compatible medal reader, keeps all 357 keys readable and exposes only the original 21 trials. The rollback test checks forged keys as well. Drain servers with incompatible readers before enabling new trial writes. Do not delete records to roll back. No changes were made to account lease, save implementation, prices, payment handling, XP rates or ordered store names.

## Coverage and limits

* The registry now has seven trials per hero. All 21 original definitions keep keys and thresholds. The 336 additional rows use 48 hero profiles, real attack keys and skill IDs, existing routes, role and weapon variations, seven existing proof families and actual jump limits. Appendix B ideas were adapted to the proof types already implemented. Exact bespoke objectives such as blocking a particular sequence are not certified by this engine. The 17 triple jump configurations matched the kits. No one played every new trial through Platinum. Threshold tuning and full route playability need native acceptance.
* A starter account parsed hsa:v1:HERO_MASTERY:HERO_MASTERY_A and ran Argent Knight on map 19 at 60 Hz through ArenaMatches, ArenaCombat, RingSessions, RingEngine and ArenaProgress. The signature landed at 125 ticks. The existing tenth-second result precision returned 2,100 ms, Platinum, zero XP and one saved-record callback. A repeated callback did nothing. All 48 additional signature skills were confirmed with real simulation inputs. The earlier pilot includes a rejected Pearl Mystic cast. The final row uses Tidal Guard, confirmed at tick 124. No fabricated passive casts. The sixth ad route uses the existing launch gate and telemetry. The separate Studio-only capture path declines this sixth scenario until supported by the capture owner.
* Completion uses actual regional clears, registered medals and owned roster with 40/40/20 weighting. Platinum count remains separate. The fresh first regional win in the store fixture gave Glass Magus and the existing 40 XP. The original repository with a simulated store retained both legacy and new medals, the historical paid receipt key and two result receipts across a lost write response and reacquisition. Duplicate results and expired writers were rejected. Native DataStore, global ordered rankings and receipt delivery remain unverified.
* There are 75 validated campaign definitions for stages 18–92, with 27 stock, 14 timed ringout, 8 continuous survival, 8 high damage, 3 relay and 15 boss requests. These cover the new rules requested for Appendix A within the existing map mechanics. Fifteen legacy opponent arrays matched. The engine still controls objective execution and encounter geometry. The provided engine exposes no agreed handshake. It keeps its working regional fights and declines custom Battle until support exists. No active giant bosses, simultaneous 1v3 or live 2v2 are claimed. The existing ONE_VS_THREE ad remains a sequential scenario.
* Menu-first parties reuse PlazaParty. Tests covered stale epochs, nonce expiry, friendship rejection, leader departure, ready withdrawal, character ownership, membership cap, team order, and one-shot starts. SocialService, platform party membership, native voice and text eligibility, and physical device controls are native/UI dependencies. The server sends only fixed cues to a current teammate. There is no custom text or voice bypass.
* Explicit unranked 2+2 queue uses short-lived MemoryStore room records keyed by exact Battle rules. It keeps the access code server-side, accepts exact user IDs in one reserved instance, rechecks ownership and consumes the room before starting. The fixture simulates two origin servers, partial arrival, pre-start reconnect to the same job, duplicate arrival, wrong private server, wrong job, cancelled rooms and failure. In-progress reconnect and transferring a disconnected fighter mid-game are unsupported. A partial failure or timeout records no result. Native teleport, geographic server split behavior, service quotas and throughput under load require a private published test. The rated one-on-one queue and disclosed practice offer are unchanged.

## Integration contract

Read HOST-CONTRACT.md. Engine support must cover the full immutable rule before returning true, including the supplied number of simultaneous actors, arena, team mapping, match duration, gear pool, initial damage, survival, boss scale, phases and any reserves. No arbitrary scaling or client success messages. The host requires a server-only pair.ruleProof with matching id, version, winner, complete=true and integer ticks in 1..timerTicks. The offline four-seat and new regional handoff cases use a simulated capability response to test admission and settlement only. Replace the proposed handshake only in coordination with the engine owner.

Party actions are delivered in state.party.actions. A ready four-person 2v2 or two-person 1v1 private room uses start. An explicitly consenting pair seeking another team sends the separate party action queue with the current epoch. That action is offered only on a supported public live deployment with Shared.SmashReservedBattleReady set true, never in Studio. Keep the flag off pending private service tests. Pending transfers set state.party.queued and expires and permit cancel. Teammate cues use v2 ping with a single kind value from left, right, recover, ready or niceKO. The recipient sees kind and allied seat. Client controls and Roblox platform invitations are owned by the UI specialist. No undocumented client launch payload is required.

## Reproduce offline checks

Decode server-release.zip.b64 and extract it to an isolated directory. Run the following commands from its root. Supply the original release-integrated-core directory containing the three zip.b64 files, or a directory with their decoded ZIPs. The packed source omitted RingTerrains. Runtime tests used only the pinned base/RingTerrains.luau inside the earlier Library archive libfile_347e5818242881918d16ed9b3b999975. Pass that ZIP as the second argument for runtime fixtures. The verification script checks the fixture hash and never imports it into source/. Confirm the target build's dependency independently before native acceptance.

```sh
python3 verify.py /path/to/release-integrated-core "/path/to/Hero Smash Arena - Combat Patch and QA.zip"
npm ci --ignore-scripts
node qa/run.mjs rules registry room gate party ping transfer host store rollback
```

The earlier signature proof is retained in evidence/signatures.txt. Optional targeted reproduction uses node qa/run.mjs signatures. The test runner compiles all seven modified Luau modules. It substitutes service boundaries, account schedulers, remote clients, a deterministic seed and a catalog row adapter. The complete SeriesHost lifecycle was not executed inside Roblox. In evidence/integration.txt, interruption notices are the deliberate negative and teardown cases. The starter signature is real simulation. The new engine capabilities, MemoryStore, TeleportService, and DataStore are mocked. No universal completion grade is warranted.
