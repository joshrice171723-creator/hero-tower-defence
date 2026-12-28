# Argent Rift · impact candidate

**8/10 offline self-review, up from 7/10. Hold the 9/10 gate.** The blue core stays visible between staff and ground, the event has a definite contact frame, and the gold seal gives the strike a location after the bright shapes clear. The sphere still reads like a small flat bead in the software preview. On this floor the remaining scorch is faint by 1.60 s. No independent grader or real gameplay capture.

![Original on left, candidate on right](compare.gif)

![Full left, reduced right](reduced.gif)

[Five matched frames at native preview resolution](review.png) · [Wake](wake.png) · [Seal](seal.png) · [Module](ArgentRift.luau)

## What the comparison measures

Normal speed, 20 fps, 2.30 s. Each panel is a fixed 448×252 gameplay-scale crop at approximately 19 pixels per stud with a 95 px tall target. Original Oath used a contact-only sprite and three fissures, so its pre-contact panel is empty. The baseline uses the original atlas, with approximate fissures. The new ground layers use the candidate runtime atlas cells. Same caster, target, trajectory endpoint, framing and exposure. This is a software composition with projected sphere, wisps, glow and simplified actor stand-ins. It cannot demonstrate Roblox lighting, depth occlusion, actual FOV or native beam/trail quality. The trajectory is a demo input only.

| Cue | Full | Reduced |
|---|---|---|
| 0–0.25 s | Growing nested cyan spheres, two bent wisps | Smaller core only |
| 0.25–0.70 | Forward projectile, tapered trail, animated wisp pair | No trail or wisps |
| 0.70 | 100 ms compact strike at ground | Soft 180 ms blue remnant, no white flash |
| 0.70–1.50 | Three uneven swept ground ribbons, seven delayed embers | Smaller dimmer sweep, no embers |
| 0.80–2.15 | Broken gold and ice inlay dissolves into soot | Lower opacity |

## Private integration gate

No game files, asset registrations or automatic listeners. Before testing, the owner must approve two transparent 512×512 image imports. Both sheets are row-major 4×4 with 128 px cells. No active IDs included. Use one pool per client outside the damage path. The API assumes validated presentation events.

1. Construct with Rift.new(workspace, wakeUri, sealUri). Pass approved rbxassetid URIs. Preload privately before measuring. Call pool:cast(staffTip.WorldCFrame, reducedMotion) and retain its numeric handle. A full pool returns nil. Ignore that cosmetic entirely.
2. On existing cast and flight updates call pool:sample(handle, pose, flying). Track the socket before release, then use actual projectile world CFrames with local −Z forward. Call pool:step(dt) once per client render tick after sampling. No extra camera, damage, target or raycast logic.
3. On confirmed ground strike call pool:impact(handle, surfaceFrame) once. Set local Y to the actual normal. Cancel misses, invalid surfaces, swaps and interrupts via pool:cancel(handle). Only use intact floors with sufficient clearance. SurfaceGui planes can bridge gaps or intersect sloping terrain. Never infer a hit from a timer. On teardown disconnect the caller's tick and call pool:destroy().

**Budget** — Four reusable slots, 92 instances total including 44 noncolliding parts. At most eight beams, four trails, eight sprite surfaces and 28 embers. Ground and flight are mutually exclusive per slot. The 3 s abandoned-cast timeout and 1.45 s impact release use the same caller clock. No per-cast Instance.new, tasks or subscriptions. This does not bound GPU cost or prove phone frame time. Check transparent sorting, seam bleed, top-face orientation, bright gate contrast, ledges, four overlapping hits and cancellation on real devices.

## Reproduce

From this directory run **python3 bake.py** with Blender 4.3.2 on PATH, Python 3, Pillow, NumPy, SciPy and DejaVu Sans Bold. The generator reads the preserved ../atlas.png. The cloud read-only run reconstructed that input using the original Oath generator and streamed outputs in memory. **wake.py** creates editable animated Blender ribbon meshes, 16 frames at 20 fps. The Python rasterizer projects their evaluated coordinates, adds glow, generates the eroded seal, and packs the RGBA sheets. It also generates a 1024 px wake master locally on regeneration. No binary .blend required. This is a geometry bake, not a Cycles render.

Run **node verify.mjs** with luau-web available. The mock replaces Roblox objects and vector operations. The executed logic checked 400 impacts, 1,000 overflow requests, 100 cancellations with stale handles, reduced mode, repeated impact suppression, timed expiry and shutdown. It checks lifecycle and allocations only. Atlas checks cover transparent row and column boundaries and empty last cells.

All art is original. [KanzeroG's MIT marker binding](https://github.com/KanzeroG/roblox-vfx-animation/blob/main/templates/vfx/bind.lua) informed the separation of cast and impact events. No third-party pack textures, code or plugin installation. Earlier Oath assets and the competitive branch are separate.
