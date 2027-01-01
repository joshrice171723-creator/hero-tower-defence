# V4 presentation increment

Apply **presentation.patch** once to the exact V3 pair from b00f57fee44aa706fec5c9ceb19dd9eaac124bd8. This is the only production artifact. It changes ArenaShell menu presentation and SeriesClient faceoff composition. It does not replace engine, camera, transition timers, HUD, commerce, ownership, server progression, controls, sounds or assets.

From the directory containing the V3 files run `git apply --check /path/to/presentation.patch` followed by `git apply /path/to/presentation.patch`. Undo with `git apply --check -R /path/to/presentation.patch` then `git apply -R /path/to/presentation.patch`. Both check directions passed. Zero-fuzz forward application and reversal independently matched exact bytes. With an integrated source that differs, review just the presentation hunks against that source and retain all intervening timed/engine edits. Do not replace either integrated file wholesale.

| SHA-256 | V3 input | V4 output |
|---|---|---|
| ArenaShell.luau | dc4c08ec9a0aba914531d8fb99ae732dec3812329240d6cdced8d5a8acfef7f1 | 1910d218eefa70c93f5d8cba50cc41ebc63778a00907a91d0eebb962f11ef2f3 |
| SeriesClient.luau | cdbd6bdaaff63cbd1d669602114eb044b929f2cc6bfc4793df29fe7ec76e424e | 03c63eafbec49d0e244e72fa6920f85f7bdc8b62384537b0be2fba7dd19c9540 |

Patch SHA-256 364fa41f0e95f8075337e922ceeb4d912a1de4053b01bb48c2ed9b81ee368a0e. Decode offline.zip.b64 once. ZIP SHA-256 57d8b79653cb91e20a0760a826c301c2f72626437087163e6ffbc4e247cd3588.

## Changes and evidence

- Five returning workers delivered disjoint patches. Guide covered Home, Select, VS and Move List. Stage covered Regional, World, Training and Solo. Model_vfx covered Shop Heroes, Packs, Collection and Daily. Hud_visual covered both results, Chest and Loading. Audio covered Queue, Tutorial, Settings and Patch Notes. I merged the five, added route-specific header lighting and existing emblems on wide bands, adjusted the shared gold and blue surfaces, strengthened controller focus, shortened interactive shine and refined phone caption placement after viewing mid-progression.
- Read the sheets left to right in the table order below. The archive contains the three V4 AVIF sheets, V3-left/V4-right phone map comparison, geometry and label receipts, and scripts for the team's existing qa/offline fixture. Full matching V3 sheets are already in ../responsive/offline.zip.b64 at the V3 commit. No synthetic future uploads enabled. The screenshots are offline renders from actual Luau instance trees with fixture profiles. Font wrapping, GPU materials, animation, safe areas and live service state still need Studio/device review.
- All 60 visible trees changed. Matched V3/V4 visible button multisets were identical per tree, with zero removed labels. Four additional existing region names fit on phone. On laptop Training the existing six mechanism cues, drill and drill heading fit. 569 button instances checked across 60 views, including disabled controls. Zero observed under 48×48, viewport-edge failures or unexpected vertical canvas growth. These checks exempt deliberate bounded lists, do not prove sibling occlusion or actual click behavior, and only cover the three listed resolutions.
- At 0, 5, 37 and 75 clears, all 15 overview targets and all 15 labels fit at all three sizes. No marker pair overlaps. Phone caption pairs also checked. Real access predicates and explicit zoom verified. Smaller screens or other progression states can still use the existing collision-aware caption fallback. No arbitrary camera zoom. Regional art still uses the bound atlas fallback. The pending 105 images were not uploaded or assigned.
- Reproduce with patched sources under qa/offline/v4 next to V3 and existing prism fixtures. From qa/offline run `node v4/check.mjs all pilot`, `node v4/render.cjs` and `node v4/map-states.mjs` in that order. Keep progress-state outputs separate when regenerating the 20-tile sheets.

## Static offline estimates only

Laptop 1509×706, tablet 818×1121, phone 389×704. These scores are visual judgments from the contact sheets and focused renders. They are not native acceptance or gameplay scores.

| Screen | Laptop | Tablet | Phone | Main observation |
|---|---:|---:|---:|---|
| Home | 8.8 | 8.7 | 8.6 | Better portrait fill, small stats remain dense |
| Regional | 8.4 | 8.2 | 8.4 | Improved landing clearance, atlas crop limits identity |
| World | 8.7 | 8.5 | 8.5 | Full names, tight clustered phone labels and stretched tall atlas |
| Select | 8.7 | 8.6 | 8.5 | Rank moved off portraits, small reserve stats |
| VS | 8.9 | 8.8 | 8.9 | Stronger portrait separation, verify live countdown |
| Victory | 8.8 | 8.9 | 9.0 | More prominent earned hero, verify multiple unlocks |
| Defeat | 8.6 | 8.8 | 8.8 | Clear reward line, wide composition has open space |
| Shop Heroes | 8.3 | 8.5 | 8.4 | Clearer prices, repeated silhouettes |
| Shop Packs | 8.6 | 8.7 | 8.5 | Bigger emblem presentation, fallback art and dense price copy |
| Collection | 8.7 | 8.8 | 8.6 | Face framing improved, small stats |
| Queue | 8.7 | 8.7 | 8.6 | More readable squad cards, compact reserve names |
| Daily | 8.7 | 8.8 | 8.7 | Taller phone streak, dense secondary rewards |
| Chest | 9.0 | 8.8 | 9.0 | Single reward strongly framed, multiple rewards need live review |
| Tutorial | 8.7 | 8.8 | 8.7 | Larger illustration, detailed captions still compact |
| Settings | 8.5 | 8.7 | 8.5 | Less empty deck space, dense previews |
| Patch Notes | 8.6 | 8.6 | 8.7 | Expanded map area, wide multi-panel density |
| Solo | 8.6 | 8.7 | 8.5 | Clearer tile hierarchy, small availability details |
| Loading | 8.8 | 8.8 | 8.9 | More room for actual tip text |
| Move List | 8.8 | 8.6 | 8.7 | Strong portrait, compact tablet subtitle and phone detail |
| Training | 8.9 | 8.7 | 8.6 | Drill fits wide layout, small landscape thumbnails |

The 9+ threshold remains open. Use the existing HSA60 private capture workflow against the combined build for hardware text fit, remaps, unlock states, safe insets, controller focus, reward motion/skip and live VS timing. No Studio, local builds, publish, uploads or gameplay changes in this checkpoint.
