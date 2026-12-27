# Hero Tower Defence

Private game source and local design library. Keep this repository private.

## Explore

Open [Design System Studio](design/index.html) in a browser from a local checkout. No server or sign-in is required. Select a card for full artwork or source. View [interface guidance](Design-System.md) for the visual standards. The gallery is a snapshot. Run Python 3 on design/index.py after changing tier data or modules. To refresh images, run work/artcatalog.py from an isolated copy of live/src with Pillow and zstd. Replace design/art from the generated archive before reindexing.

## Build and test

Use Rojo 7.8.1. From the project root run `rojo build live -o Test.rbxlx`. Open that place in Studio. Run `rojo serve live` and connect the Studio plugin to localhost on port 34872. Stop and restart Play after changing a loaded module. Publishing is separate.

This Windows workstation also has Start-Rojo.ps1 and a local Rojo executable in work/rojo. Update-Studio.ps1 runs the legacy cloud assembly for v03.37. It needs this workstation's SSH configuration, a verified cloud host, v03.33 baseline and Blender exports. Keep edits to generated scripts in the corresponding work inputs. The standard Rojo build uses the checked-in live directory directly.

## Folders

- live contains the Rojo project and 410 game scripts.
- design contains the searchable gallery, indexer and browser checks.
- outputs contains editable Blender artwork, reference images and the game plan.
- work contains build inputs, test scripts and tools.

Compiled places, local host configuration, credentials and executables stay outside Git.
The Illustrations tab displays the original premium hero art. To refresh these 30 tiles, run python design/premium.py from the project root with Pillow and zstd, then run python design/index.py.

## Live hero browser

Run Start-Design-Studio.ps1 for the local watcher at http://127.0.0.1:49381/design/index.html. Use Node 26, Python 3.12 and the official Luau CLI at work/luau/luau.exe. Only run with trusted project code. The generator evaluates selected local game modules. Watch mode rebuilds supported Luau data after changes to live/src. Directly opening design/index.html shows the last built snapshot.

Click a hero to inspect the detailed mesh, backup, artwork, linked modules, skills and estimated geometry cost. Drag either preview, use the wheel or zoom slider, and switch clips. Poses come from procedural game code sampled at 24 fps. The detailed model uses retargeted joint transforms. This preview excludes Roblox Animator tracks, named spell effects and bespoke external FX controllers. The gallery links matching source files without simulating an entire match. New heroes need matching tier, catalog, art and rig definitions. The viewer uses Three.js under design/vendor/THREE-LICENSE.txt.
