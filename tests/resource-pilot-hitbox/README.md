# Hero Duel melee trial

**Reject ShapecastHitbox as a damage replacement for Hero Duel.** A one-point sweep caught a fast pass that the endpoint test missed. The game already hit it. The sweep changed seven decisions and introduced dependence on sampling frequency.

## Reproduce

Use the official [Luau CLI 0.751](https://github.com/luau-lang/luau/releases/tag/0.751). Run from this folder. All inputs are local. No game, network or credentials are required.

```sh
luau Replay.luau > rerun.csv && diff -u results.csv rerun.csv
```

The tested Linux release archive matched SHA-256 `5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9`. Two cloud runs produced identical CSV. The script asserts each row including callback counts and impact time. A value of -1 means no attack started.

## Results

All 26 deterministic fixtures passed. The fixtures deliberately probe boundaries and repeat some paths. Counts describe this set only.

| Measure | Observed |
|---|---|
| Existing duel damage | 12 hits of 10 HP each |
| Sampled weapon tip overlap | 12 positive cases, no cover or combat checks |
| Upstream sphere sweep | 108 mock spherecasts, 14 target callbacks, 13 unique target cases, 3 wall callbacks |
| Game versus unique contact | 9 shared hits, 10 shared misses, 3 game-only and 4 sweep-only |
| Shadow gate | 8 hits after requiring game damage, contact and retained ownership |

* A 9.25 stud thrust over 100 ms crossed the stationary target. One endpoint query missed. One sweep hit. The game hit regardless.
* A lateral crossing from -8 to +8 studs over 100 ms registered at 20 ms samples and vanished at 100 ms. The final pose missed the game cone. This stress path is synthetic.
* At X = 6 studs, lateral offset 2.75 grazed the sweep. At 2.76 and 4.5 studs only the game hit. At X = 12 both hit. At 12.01 both missed. The mock omits initial overlaps, so a target at X = 2 was missed by the sweep.
* Two coincident attachments doubled queries from 5 to 10. Two callbacks collapsed to one target per intent. The optional part filter reduced callbacks to one for this same part. It provides no character-level identity.
* At X = 3 a wall blocked one long cast. Five short casts reported the wall and then a target beyond it. The mock advances the tip through the wall. The game's visibility check refused damage. Stun and hidden status also prevented damage despite contacts.
* A 0, 50 or 150 ms one-way delay applied to input at time zero yielded 300, 400 or 500 ms resolution. Input rounds up to a 100 ms boundary. The target flees from X = 6 to 14 between 300 and 350 ms. Only zero delay hit. No rewind, prediction, jitter or real network was measured.

## Method and limits

[Pinned private DEV](https://github.com/joshrice171723-creator/hero-tower-defence/tree/982e2757b519d6e764e13beb14e3a7f09d0985ac) supplies the actual DuelServer targetFor, act, prepare and resolveBasic functions, Engine.new, E.step, E.duelSwing, E.hit and CombatMath. See DuelServer lines 17–18, 309–393, 404–490 and 640, and Engine lines 342–396 and 580–595. This is Hero Duel contestant melee only. Standard lane attacks have separate range and movement checks.

Pinned.luau wraps reviewed source excerpts with local dependency injection. Headers record blob IDs and lines. The harness invokes the real basic attack followed by the engine's 100 ms steps. It substitutes the duel tick with resolveBasic on one attacker and reads actual target HP changes. It stubs unrelated services, equipment, spells and map queries. A synthetic uncharged attack starts against a visible target 6 studs ahead. Range 120 plus 24 at 12 units per stud gives 12 studs. The 300 ms windup ends with a 36 degree half-cone plus angular allowance. Synthetic targets change position during windup. The last 100 ms use the fixture's poses.

[TeamSwordphin/ShapecastHitbox ac5c0e0a9fe74682b79c93b2e54417181d2ac436](https://github.com/TeamSwordphin/ShapecastHitbox/tree/ac5c0e0a9fe74682b79c93b2e54417181d2ac436) declares [Wally 0.2.9](https://github.com/TeamSwordphin/ShapecastHitbox/blob/ac5c0e0a9fe74682b79c93b2e54417181d2ac436/wally.toml) and [MIT, © 2024 Team Swordphin](https://github.com/TeamSwordphin/ShapecastHitbox/blob/ac5c0e0a9fe74682b79c93b2e54417181d2ac436/LICENSE.md). The notice is included. Reviewed and ran new, HitStart, PostSimulation callback, Attachment and Spherecast solvers, OnHit, HitStop and Destroy. Unused solvers, visualization and type-only modules are omitted. Radius 0.4 plus a synthetic 2.35 stud spherical target reaches 12 studs at full extension. The same tip poses feed the simple discrete overlap comparison. The mock uses analytic first contact against the current target pose and an optional wall. It drains deferred calls each sample. No interpolation of target motion inside a query.

The trial adapter maps sender to contestant, checks round, rejects direct hit claims and tracks one target UID per intent. The real act rejects zero aim and repeat commitment. The ownership-loss case removes the adapter's owner after commitment. The isolated resolver still damages, but the shadow gate refuses credit. This does not test the production disconnect handler. The gate is a comparison against the existing HP receipt and never applies extra damage. No client part, reported hit or client-controlled transform should authorize damage. The library provides neither player validation nor network ownership policy.

No Roblox Studio, native physics, RemoteEvents, production match loop, replication, CPU timing or network ownership transfer was tested. Query counts are work estimates only. No changes to live code.
