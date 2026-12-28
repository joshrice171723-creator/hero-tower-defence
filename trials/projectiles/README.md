# Hero Tower Defence · FastCast2 projectile pilot

**Reject a drop-in replacement for normal tower hits.** DEV schedules damage on a selected enemy. A straight world cast changes who gets hit, whether scenery blocks damage and when the hit arrives. Higher sampling cost did not consistently resolve moving targets. This isolated experiment changes no game files.

## Measured results

The counts below compare outcomes with the ideal first plane crossed along a synthetic lane. Each row contains 120 launches. A match is a target, wall or miss as indicated. This is a geometric criterion. DEV intentionally follows a different rule.

| Fixture | Expected | DEV | Point at 30 Hz | Cast at 30 Hz | Cast at 120 Hz | 120 Hz with 30 Hz poses |
|---|---|---:|---:|---:|---:|---:|
| Thin stationary enemy | Target | 120 | 2 | 120 | 120 | 120 |
| Crossing on time | Target | 120 | 2 | 12 | 48 | 12 |
| Crossing too late | Miss | 0 | 120 | 96 | 36 | 96 |
| Moving away laterally | Miss | 0 | 120 | 120 | 120 | 120 |
| Wall in front | Wall | 0 | 0 | 120 | 120 | 120 |
| Wall behind | Target | 120 | 2 | 120 | 120 | 120 |

* The naive point control tunnels. Both swept rates catch all static planes. DEV has no corresponding static miss problem in these fixtures. It uses a timer and does no trajectory queries here. All three invalidations (death, removal, phase change) suppressed damage.
* The casts made 3,444, 10,934 and 12,633 mock ray queries over 720 launches per arm, respectively. Fresh 120 Hz poses cost 3.17× the 30 Hz queries and produced **84/120 false hits** on late crossings versus **24/120** at 30 Hz. The snapshot tests a whole segment against the end pose, so a late arrival can overlap a segment already traversed. Holding poses across four substeps reproduced every 30 Hz outcome at 3.67× the queries. These are workload counts, not CPU or frame timings.
* With a 24-stud horizontal path and no snapshot delay, DEV fired a 160 ms visual and applied damage at 300 ms. The 120 Hz visual cast reached contact at 166.67 ms. A target moving sideways at 20 studs/s was 6 studs from the launch aim at damage time. Actual network timing is unknown.
* Against DEV's sampled spell positions, the stock segment midpoint had maximum gaps of **2.4751 studs for fire** (`hctw`) and **0.6930 studs for ice** (`owtw`). Driving the cosmetic from the LengthChanged endpoint plus each profile's sine lift reduced both to <0.00000001 studs at those sample times. This reproduces the authored mathematical path only. It does not make a straight collision segment follow that arc. DEV effect folders were present at +1.39 s after landing and retired at +1.41 s.
* All 2,420 mock cosmetics were destroyed after normal termination, including 256 simultaneous expiries. At 480 studs/s a 25-stud distance limit ended at 28 studs and accepted a plane at 27 studs. Immediate Destroy during one active flight disconnected the clock but left one mock cosmetic, one simulation ID and no termination callback. Explicit TerminateCast followed by one tick before Destroy left zero of each resource. The test cleans its orphan. No claim about Roblox memory use.

## What ran

[DEV 982e2757](https://github.com/joshrice171723-creator/hero-tower-defence/commit/982e2757b519d6e764e13beb14e3a7f09d0985ac) supplied the actual Engine.swing body, timer insertion and dispatch, TowerSpellFX.play, flight math, draw and retirement loop, and TowerSpellProfiles. See [server](../../live/src/ServerScriptService/Engine.luau#L342-L396), [client handoff](../../live/src/StarterPlayer/StarterPlayerScripts/Pieces.luau#L1271-L1302) and [draw](../../live/src/StarterPlayer/StarterPlayerScripts/TowerSpellFX.luau#L387-L452). Synthetic stats isolate hit selection. Damage calculation, secondary effects, landing particles, atlas, camera admission, transforms beyond position and Roblox services are mock or omitted. No duel path, live world, game boot, assets or Studio.

[FastCast2 ba6c2302](https://github.com/weenachuangkud/FastCast2/tree/ba6c23024e0541cc3523b40bd99d44c607f2595c) is the tested main commit. Its Wally manifest says 0.1.4. GitHub release v0.1.0 resolves to 011707b8d6e0ea064ae624d4c12e4ff0719c9aad and was not tested. [LICENSE-MIT](https://github.com/weenachuangkud/FastCast2/blob/ba6c23024e0541cc3523b40bd99d44c607f2595c/LICENSE-MIT) credits Mawin Chuangkud (2025). [init.luau line 42](https://github.com/weenachuangkud/FastCast2/blob/ba6c23024e0541cc3523b40bd99d44c607f2595c/src/init.luau#L42) also flags MPL 2.0 for files originally from FastCastParallel. Clarify file-level terms before redistribution. [Art](https://github.com/weenachuangkud/FastCast2/blob/ba6c23024e0541cc3523b40bd99d44c607f2595c/LICENSE-ART) is CC BY-NC-ND 4.0 and excluded. No upstream code is vendored.

The unmodified serial modules ran through new → Init → RaycastFire → mocked Heartbeat → actual callbacks and Destroy. The harness supplies fixed deltas. Upstream normally consumes RunService deltas. The test uses default fidelity, no cache or parallel workers. The mock WorldRoot uses thin X planes, ignores height and samples lateral half-width 0.2 studs. A separate endpoint control allows ±0.1 studs along X. Each fixture sweeps 40 evenly spaced phases within the third 30 Hz interval at 120, 300 and 480 studs/s. At exact arrival the crossing target is centered or 0.35 studs short, moving at 60 studs/s. Front walls sit at 55% of distance and rear walls one stud beyond. These are synthetic stress cases, not match frequencies.

## Reproduce

Use Python 3.10+, Git and [Luau CLI 0.751](https://github.com/luau-lang/luau/releases/tag/0.751) in a checkout containing the DEV parent. The tested Ubuntu archive SHA-256 was `5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9`. From this folder run

```sh
python3 run.py --luau luau > observed.txt && diff -u results.txt observed.txt
```

The default runner reads DEV via local git show and retrieves only seven public raw Luau modules without credentials. For fully offline use pass `--offline /path/to/inputs` containing the same `live/` and `src/` paths listed in run.py. The recorded runs used this mode. The runner checks every Git blob ID before assembling a temporary Luau file that is removed on exit. [Raw output](results.txt) includes regression assertions for the observed limitations. A passing run means they reproduced.
