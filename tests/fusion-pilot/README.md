# DuelKit • offline Fusion trial

**Reject Fusion for this strip.** A plain change check delivered the same 1,077 view updates and the same geometry with less work. Fusion's scoped cleanup and declarative bindings are useful, but this small HUD has only 14 independent values. The narrow layout can be used independently of the library. No changes to the game, build inputs or native HUD are included.

[Matched comparison](matched.png) · [Recorded data](results.tsv) · [Presenter](Hud.luau) · [Optional widget](Widget.luau)

## What ran

The reference is [DuelClient at DEV 982e275](https://github.com/joshrice171723-creator/hero-tower-defence/blob/982e2757b519d6e764e13beb14e3a7f09d0985ac/live/src/StarterPlayer/StarterPlayerScripts/DuelClient.luau#L923-L945), including its 440 × 96 scrolling strip at zero scroll, bottom offset 4, and five lower touch rectangles from lines 1034–1052. The simple fixed baseline recreates these dimensions and writes every field. The two other variants share a responsive layout. All run the same formatters, synthetic inputs and table sink. These are standalone models. No game client was launched.

The trial ran the real [Fusion v0.3-beta entry point](https://github.com/dphfox/Fusion/blob/77e603534ff4013f4049611826ff0309d6000b15/src/init.luau) from commit **77e603534ff4013f4049611826ff0309d6000b15** (Wally 0.3.0, [MIT](Fusion-LICENSE.txt), Daniel P H Fox, 2024). Source review covered the entry point, provider, state and graph path, module imports and external calls. The provider uses RunService and a GUID for client scheduling. No HTTP request is needed. The runner loads the pinned Git source directly with a local script tree, inert Heartbeat, immediate synchronous callbacks and mock Roblox globals. It exercises scoped, Value, Computed, Observer, peek and doCleanup. No upstream installer ran.

## Measurements

The sequence covers 3,600 frames at a synthetic 60 Hz with two changing meters, two ticking cooldowns and ten idle slots. All 50,400 field comparisons per candidate matched. Timings are cloud Luau CLI wall time per frame using os.clock, 11 rotated runs after one warm-up. They include state propagation, formatting and sink calls. They exclude mount, geometry, drawing, actual task scheduling and Roblox property writes.

| Update path | Identical frame calls | Sink calls over 3,600 frames | Median µs/frame | Min–max µs/frame |
|---|---:|---:|---:|---:|
| Fixed, unconditional | 14 | 50,400 | 2.343 | 1.475–3.567 |
| Responsive, plain diff | 0 | 1,077 | 1.493 | 1.040–2.840 |
| Responsive, Fusion | 0 | 1,077 | 13.804 | 7.970–17.766 |

Both filtered paths removed 97.86% of sink calls. Fusion added about 12.3 µs/frame over the plain diff in this run. Cloud timings vary. These results cannot establish Roblox frame rate or end-to-end latency.

| Viewport in px | Fully visible fixed targets | Fully visible responsive targets | Responsive layout |
|---|---:|---:|---|
| Desktop 1440 × 900 | 13 | 13 | 440 × 96 |
| Tablet 1024 × 768 | 13 | 13 | 440 × 96 |
| Phone 844 × 390 | 13 | 13 | 440 × 96 |
| Phone 390 × 844 | 12 | 13 | 326 × 96 plus meters |
| Phone 360 × 800 | 10 | 13 | 326 × 96 plus meters |

The fixed strip can scroll to reach clipped targets. Below 440 px, the prototype raises both 112 × 34 meters above the slots, adding 74 px of vertical extent. At 360 px there is only 1 px clearance to each neighboring touch control. The 12 slots stay 44 × 44 and Team stays 46 × 92. Centers, four inside corners, a gap, and collisions with each other and the five lower controls were checked. The responsive sweep passed at every integer width from 360 to 450 px at height 800. Smaller widths are outside the prototype. Touch paths, platform insets, keyboard shortcuts, held abilities, actual typography, occlusion by other gameplay elements and Studio player zoom are unverified.

![Fixed and responsive tray crops](matched.png)

Each pair is a 1:1 bottom-center crop rendered from the Luau output with Pillow. Geometry and state are measured. The presentation approximates the DEV navy wells, steel edges, gold cooldowns and green/blue meters with synthetic slot IDs and a substitute font. No game art was copied. The renderer verifies equal pixels for both responsive variants and all wide pairs. These are diagrammatic comparisons, not Studio screenshots.

## Reproduce

Use Python 3.12, Pillow 13 with DejaVu Sans Bold for the chart, Git, and [Luau CLI 0.692](https://github.com/luau-lang/luau/tree/9457397af45f9d69423c5168d23fddd998a5f0fd) on PATH. This run used the release build from that commit. From this directory with a fresh sibling source directory, run

```sh
git clone --depth 1 --branch v0.3-beta https://github.com/dphfox/Fusion.git ../fusion-source
git -C ../fusion-source rev-parse HEAD
python3 run.py ../fusion-source luau
python3 evidence.py
```

The runner reads the exact commit with git archive and verifies the license. An existing checkout containing the pin works entirely offline. The two scripts regenerate results.tsv and matched.png. The files test.luau and widget_test.luau contain the fixtures and assertions. Times will vary.

Hud.mount takes the Fusion export, the initial 14-number frame, a field sink and an action callback. It returns update, resize, press and destroy. Widget.luau wraps it for a blank parent Frame using injected FrostUI and Crown helpers. The adapter was exercised with test doubles for these helpers and GUI objects, including all 13 callbacks, resource and cooldown changes, resize and teardown. It is isolated from game services. Only the synthetic fixtures were used.
