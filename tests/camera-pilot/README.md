# Frostgate camera trial

**Reject raw RbxCameraShaker for these two receipts.** Keep the current effect in DEV. The original Impulse module is an isolated alternative for a softer first movement. The cost is 20 ms more tail on damage, 35 ms on Eclipse, and a weaker damage peak. At 104 studs and 43° vertical FOV, its damage peak moves a target at focus depth about 0.88 px on a 1080 px high display. Judge readability in-engine before considering any change.

![Measured horizontal camera offsets with an illustrative crystal target](preview.png)

## Reproduce

From this private branch at repo root, use Node 24.

```sh
cd tests/camera-pilot
npm ci --ignore-scripts --no-audit --no-fund
npm test
```

Open the generated Frostgate-camera.html locally. Choose damage, Eclipse, overlap or a 32-hit burst. Scrub or play samples at real time or ⅙ speed. The crystal scene illustrates projected movement at one depth, with 100× magnification on by default. The graph always shows actual studs. All artwork is original.

## What ran

* The [DEV base](https://github.com/joshrice171723-creator/hero-tower-defence/commit/982e2757b519d6e764e13beb14e3a7f09d0985ac) uses CombatPulse.sync, eclipse and offset. Field.client lines 1008–1011 apply the translation when following, outside choice and targeting. The trial compiles Field, executes this extracted gate and loads the actual CombatPulse module with synthetic 10% HP loss and a camera-right dot of −1. DEV prioritizes Eclipse over concurrent damage. DuelClient keeps the reticle fixed.
* Reviewed [Sleitnick/RbxCameraShaker at 15412099389d746af13a2a661ec1196f980d726b](https://github.com/Sleitnick/RbxCameraShaker/tree/15412099389d746af13a2a661ec1196f980d726b/src/CameraShaker) and retained the [MIT license, © 2019 Stephen Leitnick](upstream/LICENSE) with the three unmodified files in upstream. The upstream README reports permission to port EZ Camera Shake. No Unity asset is included. The test invokes new, ShakeOnce and Update with magnitude 1, roughness 12, zero attack, 140/125 ms fades, X influence .15, no rotation. These are trial settings. The raw API accepts every event. The other two methods coalesce same-kind events. This deliberately tests overload, not typical gameplay. A wrapper could enforce the same cooldowns and clamp.
* Luau Web 1.5.1 runs real Luau math.noise. Doubles cover vector math, X-only CFrames, settings, direction and deterministic Random phases. No Roblox client, Studio, live service, camera render binding, device input or frame-cost measurement. No changes to the game. The test reruns and checks both output streams for exact equality.

## Results

Sampled at 120 Hz from 0 through 250 ms, including a zero-dt initial update. Maximum step includes the transition from rest. Values in studs, rounded. See [metrics](metrics.csv), [frame traces](traces.csv) and [seed sweep](phases.csv).

| Scenario | DEV peak / step | ShakeOnce peak / step | Impulse peak / step |
|---|---:|---:|---:|
| Damage | .09287 / .07219 | .00960 / .00960 | .06682 / .02817 |
| Eclipse | .09130 / .05315 | .00960 / .00960 | .07920 / .03547 |
| Both | .09130 / .05315 | .00608 / .00608 | .09100 / .04963 |
| 32 simultaneous alternating | .09130 / .05315 | .09501 / .09501 | .09100 / .04963 |

The table uses phase seed 12345. Across 128 synthetic phase sequences, raw single-shot median peak was .01256 studs. Raw 32-shot median was .07875, maximum .19326, with 38/128 above the trial's .10 stud ceiling. Noise can reinforce or cancel. This says nothing about the rate of such bursts in play. The library offers varied sustained motion and presets but creates a shake instance per request and sums active instances. The original uses two timestamps, one direction and a smooth bounded response. Its damage step fell 61% versus DEV. Nominal rest is 160 ms after the last accepted hit.

## Prototype contract

Use one Impulse.new() per controlled perspective. Pass the same monotonic clock in seconds to hit and apply. Only submit confirmed damage after the existing 8% max-HP check and Eclipse after direction validation. Always supply a fresh base pose. Call reset on owner or camera handoff. No listeners are installed.

```lua
local fx = require(script.Parent.Impulse).new()
local view = {enabled=true, follow=true, touch=false, reduced=false, systemReduced=false}
fx:hit(0, "damage", view)
fx:hit(0, "eclipse", view, -1)
local pose, edgeAlpha = fx:apply(CFrame.new(), .032, view)
```

Map enabled to opt-in CameraShake. Set reduced and systemReduced from the local and system preferences. Either disables both channels and clears pending impulses. Aiming, choosing and unsupported views also suppress feedback. Touch halves displacement and tint. POV or duel returns the exact base pose and optional edge opacity up to .16. No overlay is created. Tests cover cooldowns, cancellation, direction, 960 desktop and 960 touch frames at 30/60/120/240 Hz, and fixed POV/duel transforms.
