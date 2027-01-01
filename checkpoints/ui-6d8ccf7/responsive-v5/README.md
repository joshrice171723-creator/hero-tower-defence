# V5 focused presentation changes

Apply only presentation.patch to the V4 pair at 27936ff5f19d3540db80032c8ea4fcea4161ae0b. From their directory use `git apply --check /path/to/presentation.patch` then `git apply /path/to/presentation.patch`. Reverse with `git apply -R /path/to/presentation.patch`. Retain intervening integrated engine/timing edits. Both Luau modules compiled and both apply checks and zero-fuzz byte-exact round trips passed.

| SHA-256 | V4 | V5 |
|---|---|---|
| ArenaShell.luau | 1910d218eefa70c93f5d8cba50cc41ebc63778a00907a91d0eebb962f11ef2f3 | ef29573431bd2fb9f9d897bbfdddc5c864c91df34404b2de2ddaf10a61a2b468 |
| SeriesClient.luau | 03c63eafbec49d0e244e72fa6920f85f7bdc8b62384537b0be2fba7dd19c9540 | cb5d2067c9943f2defca9efb4a7f06e81ee9a4f7434d65334d6e25359aaf6998 |

Patch SHA-256 7e4ac56eef08aa08a63dbee4eb00fd3f71f470782dcb6e5c5b31556b6346ca69. Decode comparisons.zip.b64 once to obtain SHA-256 435b8935747d559644202003501d59cd4fc66a19967e2755bce72fd4e00424fb.

Five offline Luau fixture comparisons use V4 on left and V5 on right, except e which uses V4 above V5. No native results.

- a World. Undistorted 16:9 atlas, dark cropped scenery in margins, terrain leaders, aligned fog and Regional load fallback. Six route/device checks retained marker and label geometry. Real regional art remains unbound.
- b Shop. Color-separated pack emblems and single-line price with availability where it fits. Six fixture views preserved 243 labels and 106 actions.
- c Select. Compact portraits, stat values and meters across Home, Select and Collection. Nine views and 166 targets checked.
- d Move List. Larger detailed text, long-note wrapping, Settings values and remapping. 88 focused states preserved 9,005 labels and 1,416 actions. 714 measured targets met 48 pixels.
- e Laptop Victory. Centered unlock, grouped XP and match report, defeat hero framing and Training landscape crops. Nine route/device checks.

Integration also sizes the solo VS nameplate to the lead and allows a larger single chest and prize on portrait tablets. Checked these and the combined Shop/Collection path in seven focused states for label/action identity and button minimums. The merged phone Collection tree matched its isolated result exactly. No new assets or whole-place rebuild. Verify native fog blending, small-device font fit, VS countdown and chest motion on the combined build. No new 9+ certification.
