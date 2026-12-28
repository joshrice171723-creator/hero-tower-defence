# DuelKit • round 2

**Keep the plain Luau diff for this component.** Fusion provided scoped subscriptions, but wrote exactly the same fields and cost 7.13 µs more per update in this offline run. The visual improvement came from reflow, shared by both paths.

[11.5-second replay](Duel-HUD-Fusion-Round-2.mp4) · [Inputs and output generator](compare.luau) · [Both recorded streams and timing samples](stream.tsv) · [Checks](results.json)

The parent is the original private pilot c10069df760a9651d422bd2a468cdb295bcdbbb9, based on DEV 982e2757b519d6e764e13beb14e3a7f09d0985ac. This trial compares the pilot's plain Luau diff and Fusion inside the same unchanged Widget and Hud modules. Neither implementation runs the game. The loader uses the reviewed [Fusion v0.3-beta source](https://github.com/dphfox/Fusion/tree/77e603534ff4013f4049611826ff0309d6000b15/src) with the original init entry point and checks its [MIT license](../Fusion-LICENSE.txt). Both paths use table doubles for Roblox UI, Crown and FrostUI. The scheduler surrogate runs immediate callbacks synchronously.

## Recorded result

* Each path processed the same 180-frame, 60 Hz synthetic event stream on a 390 × 844 phone, 1024 × 768 tablet and 1440 × 900 desktop. Cast E, take damage, use item 5, heal, regenerate mana and clear both cooldowns. State progression comes from the fixture. Click delivery is checked independently.
* All 540 pairs matched on 14 field values, running write count and per-device geometry. Each path wrote 214 fields after initialization. Each passed 84 Luau callback checks including direct activation, center hit testing and replay inputs.
* In headless Chromium, 13 targets per side were visible at each size, with 44 × 44 px slots and a 46 × 92 px Team button. All 90 browser clicks reached the intended target. No measured meter/target overlap or label clipping. The replay uses the two independently exported streams, a common browser renderer, fixed lighting and a common 530 × 212 px bottom crop at 1:1. Every fifth source frame was captured. All 108 paired crops matched exactly before H.264 encoding. Independent compositor layers prevented one-level gradient dithering differences from panel position. The last 2.5 seconds hold the final result.
* Median Luau CLI update time was 1.046 µs for plain diff (0.881–1.344) and 8.171 µs for Fusion (6.997–9.484). Each path ran 5,400 updates per sample, alternating order for 11 samples after one warm-up. The timer includes widget writes to mocks and excludes initialization, resize, input, rendering and encoding. The plot uses a shared linear scale. No Roblox frame-time inference is warranted.

This is an offline Chromium visualization with synthetic labels, no art or camera footage. No Studio, engine input routing, platform insets or physical device checks were performed.

## Reproduce

In this directory, use the original pilot's pinned Fusion checkout and Luau CLI 0.692, Python 3.12, Pillow 13, Python Playwright, system Chromium, ffmpeg with libx264 and ffprobe. The test and capture use local sources only. Run in a fresh copy to preserve the recorded timings and movie.

```sh
python3 -B run.py /path/to/Fusion /path/to/luau
python3 -B capture.py
```
