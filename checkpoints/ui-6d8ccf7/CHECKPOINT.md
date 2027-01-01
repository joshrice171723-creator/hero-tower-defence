# Focused client follow-up

Use **client-v2.zip.b64** from this directory for a clean application to the integrated UI pack. Base place SHA `6d8ccf7cf307a99c33303e48fdc59d40ae25afe07adab6f4ffdc5926b429d99f`. Decode it once. The archive contains `client.patch` against the two original Luau sources, `from-b95ba97.patch` for a workspace already on the first private UI patch, a manifest and focused receipts. Use only the matching patch. Run `patch --fuzz=0 -p1` in the extracted ui/src directory with the patch as standard input. Reverse the same patch with `-R`. Both variants round-trip byte for byte. Never apply both. No backend, engine, host, SFX, binding, roster, HUD, purchase or live-place edits.

The complete source and rollback ZIP also includes the first checkpoint notes, reusable 95-slot art manifest and prior QA. This follow-up supersedes the earlier source and layout notes. The earlier gallery remains useful for unchanged screens. Use the five matching left-before / right-after comparisons and square map in the follow-up evidence for changed layouts. The proofs use the Luau instance tree and real inherited graphics with mock account states. No native Studio, Player or live service observations are included.

## Changes since b95ba975

* Applied only the art lead's incremental screens.patch at 21b1ff3d50ea15fcdfdca32f1b58d7b19446e667 over the already integrated Depth, Finish and BookArt. No duplicate helper. Preserved real content and controls.
* Portrait Regional Map places all five landings with side labels and room for the crown and current action. The very short landscape route retains intentional map panning.
* World Map uses clearance around labels, 48-pixel minimum hit regions in the tested views and the same visual anchors and lock rules. 775×770 now shows all 15 names. Phones prioritize uncrowded names and use zoom for the rest. Enlarged targets are offset independently of painted anchors. Verify shared boundaries on hardware, especially landscape tablet. Some bounding boxes on the 1024×680 map share corners.
* Tablet packs are two by two with the free path and shop preview preserved. Extras reuse the existing pager. A compact landscape footer keeps the free path visible on Heroes and Extras.
* The phone guide uses wider notes, 18-pixel maximum key text and tighter spacing. The 389×704 view fits five complete quick rows with controls pinned. The complete quick and detailed book remains available in its bounded list. Phone Patch Notes enlarges the painting and gives the copy a contrast panel.
* Public unranked 2v2 uses only the explicit party queue action, a ready leading pair and the 2v2 snapshot. Private Start remains separate. A pending transfer with cancel exposes Cancel Search. Use the server specialist's d093393eae8f95f035e06ab5006c00c5b4304117 handoff. Keep deployment flags disabled until native service verification.

## Evidence and release gate

The companion QA files distinguish prior broad checks from the focused follow-up. The 474-view geometry receipt and 108 interaction surfaces belong to the first patch. Follow-up checks cover 107 selected trees including 495 map markers. There were no visible records outside the clipped containers examined, oversized page canvases or button sizes below 48 pixels in that sample. This does not certify actual glyph bounds, interpolation, occlusion or device touch behavior. The 192-state move-book copy/action comparison passed again. The host-contract run passed on eight sizes using the earlier hash-checked ArenaConfig and ArenaProgress, which the follow-up backend did not change. Three additional mocked runs exercised search absent, explicitly offered and cancelled. Engine match start, cross-server queueing, live invites, receipt playback and native font rendering remain unverified.

The release rubric at 84b97224eabfd9a91167470a42ba26f9f4248a12 requires **at least 9 for each individual page and device** and independent native evidence. **0/60 native acceptances have been established in this cloud workspace.** Do not infer a passing grade from the automated checks. Keep the first checkpoint's 20×3 offline review for untouched combinations. These five targeted visual estimates supersede the earlier scores only on their named device.

| Area | Prior independent offline | Revised offline | Remaining deduction |
|---|---|---|---|
| Regional phone | 6.4 | 8.0 | Magnified world crop still substitutes for the region painting. |
| World phone | 6.8 | 7.8 | Tight clusters still need zoom to read all names. |
| Shop tablet | 6.7 | 8.0 | Approved pack paintings remain unbound. |
| Move List phone | 7.0 | 7.8 | Seven families and detailed text still need the bounded list. |
| Patch Notes phone | 7.0 | 7.6 | Long copy and unused space around the one-card layout still need native review. |

Check actual screenshots for these five first, then the existing full acceptance list. Recheck the 775×770 header and inspector, accessibility controls, offline-to-live host gating, the chest and the complete guide on the actual merged place before release.

## Verified private artifacts

* client-v2.zip.b64 at b9bab283b62c36d457216844c074ac87b396420d. Read back equal. Decoded 118152 bytes with SHA-256 b171723c54275516dbf6d173e43a4e043a6f9d6898699f7d80dd459220a63331.
* ArenaShell 3375e6ebb16b9c2574c887786bb656f81f5e3a97e1d5e66481d87330be7682fa. SeriesClient 526c9cae80b51ab3872a69b2b3c053e11fac84a9fe3115485faa2d2635862b69.
* Full source with rollback and prior receipts, SHA-256 5decdd25631223a19ae7207f75d497f8c463c0f7c9ba132d329a4809b4af3ad1. Five comparisons and final square map, SHA-256 850c80e166f29d766248ebec739b4d41f1da68437f301ea6efaf5cd9adb5154f.
