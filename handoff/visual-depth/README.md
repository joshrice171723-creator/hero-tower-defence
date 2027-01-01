# Hero Smash Arena · Visual depth handoff

Private opt-in helpers for release/hsa-candidate-6d8ccf7. No runtime file changed. Read [the original acceptance handoff](../../checkpoints/release-integrated-core/RELEASE-ACCEPTANCE-V2.md) before integration.

![Matched offline study](comparison.svg)

**Offline grades** reflect the 390 px material comparison only. [Proof.html](Proof.html) reproduces the study locally with approved campaign-world-final.png and silhouette-01-argent-knight.png. Same crop, copy and poses on each side. Simplified component samples omit surrounding layout, portrait, buttons and some ornament. The atlas crop and portrait masks approximate the wash and outlines. No live stage plates, 3D rigs, motion, or Roblox captures are represented.

| File and owner | Change and offline grade | Added cost |
|---|---|---|
| UI.lua · menu | **B+**. Sapphire header and stage frame, violet progress, corner diamonds, warm gold rims, inset XP, pearl stats, active and locked pin separation. Shared Ornament.frame keeps rarity edges and locked states. Stronger visual hierarchy, small type still needs phone review. | 79 objects in a stressed 15-pin fixture, zero on repeat, no per-frame callbacks. Existing MetalSurface reused. |
| Arena.lua · engine | **B**. More legible skyline and darker bottom edge. Stone, forge and crystal texture relief. Distant art moves up to 1.8% with camera, centered for reduced motion. Stage 71 keeps its own scrolling. Subtle against a busy painting. | One gradient per bound texture, 5–8 authored segments per stage, up to 48 extra pooled ascent tiles if allocated. One position write at most per camera update. |
| Combat.lua · engine | **B+**. HUD coral and cyan edges separate silhouettes, ivory marks stunned hitstop. A tapered 0.10 s dash trail extends at most 3.2 studs. Thin rim needs bright-scene testing. | One occluded Highlight, two attachments and one Trail maximum per actor. Up to 16 objects for four actors. No added render loop. Reduced motion suppresses impact flash and trail. |

**Install** the three ModuleScripts first. Put UI.lua as VisualUI beside ArenaShell, Arena.lua as Arena under RingView and Combat.lua as Combat beside RingClient. [hooks.patch](hooks.patch) contains only twelve inserted lines. UI owner takes the ArenaShell section and engine owner takes RingView and RingClient. Paths assume sibling ui/src and shared/src extracted packs. On changed branches port each insertion at its shown context. Remove those insertions before removing helpers to roll back. No new IDs, network fetches, server changes, geometry, game state writes, input changes, route changes or text edits. Fog of war, responsive fit and chest work remain with the menu owner.

**Checks** passed for git apply --check and luau-web compilation of helpers and all three patched modules in isolation. Mock checks covered 15 pins, 75 stage inputs and 600 dash frames with visibility transitions. Sample flat-stop contrast was 10.1:1 for level gold on violet and 13.7:1 for pearl on midnight before compositing. Native Roblox was unavailable. Verify actual contrast, memory and frame time on phone first, then tablet and laptop, across the 20 requested screens, loaded materials, reduced motion, cloak, four actors and overlapping effects. UI coverage follows shared constructors only. No device budget pass claimed. Engine owner should separately check baseline RingView lines 352 and 566 where ascent pool construction supplies no segment a/b to dress.

**Source integrity** · Decoded ZIP bytes matched cloud copies. All 42 source SHA-256 values matched inner manifests. The three manifests agree on the place digest. The binary itself was unavailable for independent hashing. Preserve original ZIPs and manifests in checkpoints/release-integrated-core.

```
place    6d8ccf7cf307a99c33303e48fdc59d40ae25afe07adab6f4ffdc5926b429d99f
backend  9b032ba1c1c1fc29f5046c30f24c91ec0e2fdd8422de7007c6162c885d737131
ui       c310766250d8336afdc7ed5db5fd3465fb84ffc5ab39cddbcbaf044a9fa9caa9
shared   b44a454152eea969f36f1e65d1be0544c014c4dcb003555fca84706907382cb0
ArenaShell d6d6a455314019d6abef5b3864cead4166c72a1233c1cb5b8dcba062c334f49c
RingView   1c42d5ba4023b35ac8854ceec57b54ffab8b2e372909f2a2705626be00d333cf
RingClient 81f27c4c280f6a7bc72200005a2f16761f8f40a598e035d287fdb69b969585cc
```
