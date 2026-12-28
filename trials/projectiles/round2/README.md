# Round 2 · Matched fire and ice orbs

**Do not adopt FastCast2 for these paths.** Native relative motion recovered all moving contacts. The existing DEV visual matched the adapted cast with zero collision queries. This is an offline Luau trial. No live frame cost, physics or rendering claims.

| Matched task | Native | FastCast2 |
|---|---:|---:|
| Moving shield, correct first surface | 48/48 | 32/48 |
| Mean absolute time error on detected shield hits | <0.0001 ms | 5.8454 ms |
| Tall blocker, correct first surface | 48/48 | 48/48 |
| Low wall cleared and ground reached | 48/48 | 48/48 |
| Visual only, fire + ice world queries | 0 | 48 |

[Terminal measurements](contacts.csv) cover every run. [Summary](results.txt) includes the maxima. Time means exclude misses. A native end-pose control matched **every** FastCast2 collision sample within 0.0000001 studs. The difference comes from whether target motion is available to the query. The native sweep needs both poses and assumes linear movement. A native snapshot alone gave no advantage.

## Inputs and interpretation

Both sides use 30 Hz, 24 studs horizontally, a 4-stud release height, 800 ms duration and the same fire or ice profile lift.

* **Collision** uses parabolic center paths and first contact with a moving vertical face, a fixed face or the floor. The native implementation is a new relative segment sweep. The serial FastCast2 entry point uses a mock WorldRoot raycast on the tick's final pose. There are 24 starting offsets per element per case. The collider is a thin plane at the shield's lit edge. These are stress fixtures. An independent continuous reference solves horizontal arrival at the moving face or wall and checks analytic height, with the floor at 800 ms. Times are interpolated from contact X divided by 30 studs/s. Callback latency is excluded. In the first fire case the true crossing was at 371.739 ms. The cast missed and reached ground at 800 ms.
* **Visual only** uses DEV TowerSpellFX.play and its draw loop against FastCast2 RaycastFire with no collidable geometry and the same sine lift applied to the LengthChanged endpoint. Both ignore obstacles. The maximum center separation across 48 paired samples was below 0.0000001 studs. No damage or target locking is invoked in either mode.

The private MP4 replays logged positions at 3× slow motion with interpolation between ticks. Both sides use identical orthographic view, lighting and scale. Gold rings mark true contacts or scheduled visual endpoints. All graphics are original. Services, world intersections, visual objects and clock are mocked. No Studio, live data or production changes.

## Reproduce

Based on [private trial 237289ab](https://github.com/joshrice171723-creator/hero-tower-defence/commit/237289abbc6de008ae7d900e37cab4bb29938ca9) with direct DEV parent `982e2757b519d6e764e13beb14e3a7f09d0985ac`. The [parent harness](../README.md) records source review and license details for FastCast2 `ba6c23024e0541cc3523b40bd99d44c607f2595c`, including the additional MPL notice. No upstream code or artwork is bundled. The same locked files and checksum-verified Luau CLI 0.751 were used offline.

Run here with the parent prerequisites, Linux Liberation fonts, Pillow and FFmpeg.

```sh
python3 measure.py --luau luau > observed.txt
diff -u results.txt observed.txt
sha256sum -c trace.sha256
python3 render.py
```

The parent's `--offline /path/to/inputs` option works for local-only sources. Repeated traces were byte-identical. Delivered H.264 video SHA-256 is `3f795671a2524dc2ea5034297414ec0473b66f87b8ee8db8dd6daee9b7a62a72` (1440 × 810, 630 frames, 30 fps, 21 seconds).
