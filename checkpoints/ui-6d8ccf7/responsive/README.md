# HSA V3 responsive presentation

One incremental source patch against **UI V2**. The isolated fixture originated from integrated core 6d8ccf7cf307a99c33303e48fdc59d40ae25afe07adab6f4ffdc5926b429d99f. Neither file replaces any runtime module wholesale. No game build, publication, production service, image creation or asset ID changes.

## Apply and roll back

In an isolated directory containing the two V2 source files, run `git apply --check --verbose /path/to/responsive.patch` then `git apply /path/to/responsive.patch`. Verify both hashes below when applying to pristine V2. Roll back with `git apply --check -R /path/to/responsive.patch` and `git apply -R /path/to/responsive.patch`. Zero-fuzz forward and reverse checked byte-for-byte with GNU patch. If the integration branch has intervening changes, retain the engine, timing, camera and performance hunks. Check the patch in a scratch copy, reconcile only presentation conflicts, and record new hashes. SeriesClient changes are restricted to the VS composition block inside cover. No RingEngine, RingCast, host, account, prices, roster, input actions, queue or purchase edits.

| File | Before SHA-256 | After SHA-256 |
|---|---|---|
| ArenaShell.luau | 3375e6ebb16b9c2574c887786bb656f81f5e3a97e1d5e66481d87330be7682fa | dc4c08ec9a0aba914531d8fb99ae732dec3812329240d6cdced8d5a8acfef7f1 |
| SeriesClient.luau | 526c9cae80b51ab3872a69b2b3c053e11fac84a9fe3115485faa2d2635862b69 | cdbd6bdaaff63cbd1d669602114eb044b929f2cc6bfc4793df29fe7ec76e424e |

Patch SHA-256 0c638b7676edb20e8368b92c76fb60a5bb3631c7fe4739e236cd9e1c67eb7fd0. Decode offline.zip.b64 once. ZIP SHA-256 6f3e376f689a179cafa3a74878ccaac0ab32c1ece78df6e9ccb528d51fb1de39. Three AVIF sheets use the real Luau instance trees, offline account states, actual inherited imagery and approximate font/gradient rendering. No queued-asset substitutions. Each sheet shows 19 routes including the device-specific Home, plus the Shop Heroes tab. Laptop and phone Home use distinct references. There are 20 tiles per sheet. Row order is Home, Regional, World, Select, VS, Victory, Defeat, Shop Heroes, Shop Packs, Collection, Queue, Daily, Chest, Tutorial, Settings, Patch, Solo, Loading, Move List, Training.

## Visible changes

- Home gives the primary fight action and destinations different light accents, trims the selected portrait and keeps currency amounts on one line. Maps use biome-tinted fallback terrain, deeper rims and a separate touch footprint for small pins. All 15 anchors retain their authored locations and unlock conditions. Three overlapping target pairs on the original 1024×680 map cleared.
- 389×704 Select fits six heroes per page instead of three. The first visible index anchors a new page after rotation. Tablet Collection uses a three-column shelf with larger images. Shop preserves the free route, frames larger pack icons and restores controller focus on paging. Settings keeps paired panels in their intended columns and calculates focus after pagination.
- VS centers solo portraits and keeps the unrevealed rival. Results give unlocked heroes room beside the lead. Training links gamepad navigation through partial rows. Move List puts the real left/right mouse buttons before the actual remappable keyboard alternatives. Touch and gamepad controls, quick and detailed registry and Watch callbacks stay intact. Daily and receipt effects use existing cues, skip and mute checks, quieter impacts and centered reward motion.

## QA and limits

- main.json records 392 offline captures across 1509×706, 1280×720, 818×1121, 1024×680, 389×704, 320×568, 844×390, 640×300 plus 775×770 World. 3,891 button observations. No observed buttons below 48×48, no viewport-edge text/button violations outside intentional lists, and no unexpected vertical canvas growth. Counts include disabled buttons and repeated states. These tests cannot measure native glyph bounds, all ancestor clipping or physical taps.
- The final broad-screen map size correction restored 15 of 15 names at 775×770. check.json supersedes main.json for maps. Focused rerun covered 152 captures and 1,628 buttons. All 33 recorded overview states retained 15 targets with zero overlapping target pairs. Checked lock-state equality and zoom at 0, 5, 37, 75 clears. Compact layouts still need intentional zoom to see crowded captions. Fresh 389×704 shows 11 names and 320×568 shows six.
- utility.json covers settings tab actions and remap/reset across eight sizes. The original test assumed Reset was on page one. The corrected probe advances the real deck before clicking. Scripts in the archive are adapters for the existing private qa/offline workspace. Place in v3 alongside the patched sources and run node v3/check.mjs deck all pilot, then node v3/check.mjs utility from qa/offline. The included render.cjs uses the existing renderer. Save earlier reports before reruns.
- Five child lanes finished. /root/model_vfx checked 32 selection states with identical labels/actions. /root/stage checked 136 training selections. /root/hud_visual checked 56 result/faceoff cases. /root/guide checked 51 heroes, 15,714 detailed rows, 144 locked denials and 153 Watch callbacks. /root/audio checked eight device fixtures with normal, muted, skip, exit, repeated receipt and reduced-motion paths. These are focused offline lane results. Only the merged integration runs above count as combined coverage.

## Visual review and release gate

Subjective offline estimates from the sheets, in laptop / tablet / phone order. Ratings cover static presentation only. No native signoff or gameplay grades.

| Surface | Estimate | Main deduction |
|---|---|---|
| Home | 8.6 / 8.5 / 8.4 | Dense small stats and secondary navigation |
| Regional | 8.4 / 8.1 / 8.3 | Magnified world fallback |
| World | 8.6 / 8.4 / 8.0 | Phone labels require zoom, portrait atlas stretches |
| Hero Select | 8.5 / 8.4 / 8.2 | Small reserve stats and locked page density |
| VS | 8.8 / 8.6 / 8.7 | Verify real portrait framing during transition |
| Victory, defeat | 8.5 / 8.7 / 8.5 | Native multi-reward fit pending |
| Shop, collection | 8.3 / 8.5 / 8.1 | Generic pack fallback and dense compact prices |
| Move List | 8.6 / 8.5 / 8.6 | Dense descriptions, detail text and subtitle |
| Settings | 8.2 / 8.5 / 8.0 | Empty space on single-card deck pages |
| Training | 8.6 / 8.5 / 8.4 | Narrow landscape captions |
| Remaining screens | Unscored | Offline route and geometry coverage only |

No 9+ certification. Model quality, live combat VFX, collision, hazards, runtime camera, actual listening quality and replayability require separate owner evidence. Existing 105-art binding gap persists. Use the existing HSA60 private capture kit on the combined candidate once Studio is available, then validate remaps, controller page turns, rotation, high balances, locked heroes, mute, skip, and reduced motion on hardware. Do not ship QA tooling.
