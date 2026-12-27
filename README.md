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
