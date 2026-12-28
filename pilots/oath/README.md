# Oath · private technical art pilot

**Decision** — Keep Blender's native FBX workflow for a private rig import trial. Try the cyan impact and slate on one isolated prop first. Hold the bronze and the test knight out of production. The images below are offline previews. None is a Studio screenshot.

| Trial | Visual | Readability | Implementation fit | Limiting observation |
|---|---:|---:|---:|---|
| OathSlash | 5/10 | 7/10 | 6/10 | Direction is clear but feet and hips are frozen. At draw the blade crosses the visor. This tests export, not finished hero acting. |
| Argent Rift | 7/10 | 7/10 | 6/10 | Three swept blades remain distinct after the flash. Fine gold fragments will disappear on small screens. |
| Slate | 6/10 | 7/10 | 7/10 | Recesses survive softened grain. The repeated diamond is too regular for a landmark wall. |
| Bronze | 5/10 | 6/10 | 6/10 | Rivets catch light but the surface reads closer to orange corrosion than polished trim. Reduce oxide coverage before wider use. |

## 1 · Original test rig

![Rest, draw, contact, follow-through](poses.png)

[Native FBX](Oath.fbx) · [Editable Blender scene generator](rig.py) · [Normal speed GIF](slash.gif)

![30 fps cycle](slash.gif)

No individual editable hero mesh was found in the inspected branch. The two Blender sources were the sign and stalls. This original rigid-weight knight uses the project's BladeTip convention. Compare frame 1 rest, 8 draw, 14 contact and 17 follow-through, returning to rest at 31. The 30-frame loop omits the duplicate final pose. Camera and scale are locked. The cyan arc is an offline tip trace, not FBX geometry. The preview projects Blender-evaluated skinned vertices with a software face painter, so intersections and shadows are approximate.

Blender faces −Y with +Z up. FBX exports −Z forward, Y up. Root stays at the origin. Grip follows RWrist, BladeTip follows Grip. The 2.45-unit grip-to-tip length held within 0.001 for 31 evaluated frames. Blender's binary reader parsed FBX 7400, one geometry, ten deformers, one stack and 90 animation curves. This checks structure only. In an isolated importer check forward, scale, hand alignment and root motion. Match the animation skeleton by name and hierarchy. Do not assign this custom clip directly to R15 or a different hero. Recreate the Contact marker at 13/30 seconds, since timeline markers may not survive FBX. Never drive damage from this cue.

## 2 · Argent Rift

![Gather, flash, sweep, decay](stages.png)

[512² RGBA atlas](atlas.png) · [Client module](ArgentRift.luau) · [Mock spec](burst.lua)

![One shot](impact.gif)

Baseline is a blank navy field without a cue. Original procedural Python bake at seed 238. Six gathering slivers converge on a white star at 0.15 s. Three asymmetric arcs and amber fragments decay by 0.8 s. Preview shows the master cells at 20 fps with a pause between plays. It excludes Roblox particles, trail and ground geometry. Runtime uses a row-major 4×4 grid with 128 px cells. No third-party texture. The atlas requires a separately approved private import before Studio can display it.

On a local visual test call Rift.trail(baseAttachment,tipAttachment) once, enable briefly during release and disable after follow-through. Destroy on unequip. Skip the trail for reduced motion. Call Rift.play(approvedTextureUri,hitPosition,surfaceNormal,reducedMotion) once per confirmed surface hit. The initial flash gathers after contact, so avoid using it as the only instant hit indicator. The particle faces the camera. Three short slivers sit on the surface. Six bursts maximum, up to 24 non-queryable parts, cleanup by scheduled 0.95 s callback. Keep off ledges until clipping is checked. The mock verifies cap, scheduled release, reduced mode and default trail state, not rendering or real frame cost.

## 3 · Carved slate and worn bronze

![Flat controls left, mapped candidates right](swatches.jpg)

Same orthographic plane and fixed light in each pair. Left uses the mean pigment with constant roughness, right uses all four generated maps. This is a CPU lighting approximation using a half-vector specular term, not a Roblox renderer. 256² periodic source, original numerical height bake with wrapped differences. The first test looked grainy. The candidate reduces high-frequency height and color noise so the grooves stand out.

| SurfaceAppearance | ColorMap | NormalMap | RoughnessMap | MetalnessMap |
|---|---|---|---|---|
| Slate | [Color](slateColor.png) | [Normal](slateNormal.png) | [Roughness](slateRoughness.png) | [Metalness](slateMetalness.png) |
| Bronze | [Color](bronzeColor.png) | [Normal](bronzeNormal.png) | [Roughness](bronzeRoughness.png) | [Metalness](bronzeMetalness.png) |

Use UV-mapped MeshParts. Treat color as sRGB, other maps as linear data and normals as tangent-space +Y. Compare at both lobby and inspection distance under the same light. Check seams and recessed versus raised detail before replacing any material. A normal map changes apparent lighting, never silhouette or collision.

## Reproduce

Use Blender 4.3.2 on PATH, Python 3 with NumPy, SciPy and Pillow. In this folder run **python3 build.py** in an isolated writable copy. This regenerates the binary, previews, maps and 1024² master. The cloud run used memory streams for all outputs in a read-only workspace. The scene is reconstructed by rig.py instead of storing a .blend. To edit, run rig.py in a fresh empty Blender process only. It clears the scene. FBX timestamps and numerical output may vary. For the Luau spec replace the single -- BODY marker in burst.lua with ArgentRift.luau and execute via luau-web. No game entry points are connected.

## Provenance and next checks

All example assets and scripts are original private work. No referenced plugin was installed, imported or executed. Repository license metadata was checked. No external code, textures or licenses are bundled. Inspected trees:

- [Cautioned/Blender-Animations-Plugin](https://github.com/Cautioned/Blender-Animations-Plugin) · GPL-3.0, reviewed animation/import_export.py for rig and action handling. Keep separate from game code. Tree 48a1ea03e3d737068c6a53abb83bb8dd638f3ac7
- [Roblox/roblox-blender-plugin](https://github.com/Roblox/roblox-blender-plugin) · MIT, entry point registers an uploader, excluded from offline workflow. Tree 37a7306c7fe6395d5589000560aee46b380544b4
- [KanzeroG/roblox-vfx-animation](https://github.com/KanzeroG/roblox-vfx-animation) · MIT, inspected templates/vfx/bind.lua for marker-driven dispatch. No pack assets used. Tree 7a9ef2484e2cbb4d08e8dcc174165cf5513858df
- [RodZill4/material-maker](https://github.com/RodZill4/material-maker) · MIT, repository metadata only. Used original NumPy maps instead. Tree bc8ed144edba4229d50913ad485664b7bc40b6af

Optional integration notes from source signatures only. [TestEZ](https://github.com/Roblox/testez/blob/master/src/TestBootstrap.lua) exposes TestBootstrap:run(roots, reporter, otherOptions). A private fixture can run socket and cleanup checks separately from gameplay. [CameraShaker](https://github.com/Sleitnick/RbxCameraShaker) exposes ShakeOnce and Stop. Leave it out of this cue to avoid competing camera writers. [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) exposes StartSessionAsync and EndSession. Never introduce a second profile owner beside the existing ledger. No network, camera or data library migration recommended here.
