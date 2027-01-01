# Hero Smash Arena — all 75 arenas, private integrated checkpoint
Date: Jan 1, 2027. Not published. No Robux spending.

## Place identity and preservation
- Rollback: Hero Smash Arena - M6 R8 PRIVATE.rbxl, SHA-256 a14bff9c5ea0b553962abc23893dd7cacb250660394996a786fd150426f30a42.
- Candidate: Hero Smash Arena - 75 Arenas PRIVATE.rbxl, SHA-256 8b054827bc7870da2717a803c0021405e265dde65b0e0178c6ddb3d11810b013, 100,889,496 bytes, 3,968,104 bytes under the 100 MiB place limit.
- 10 exact source slots changed. 2,465 source slots unchanged; 1,073 other place chunks byte-identical. All modified modules compile and final binary source readback matches the source receipt. Existing 51 hero registry, abilities, menu, progression, sounds, and monetization untouched by this arena pass. Persistent ability and new Live Wire work are separate, not yet merged.
- 74 authored V3 layout definitions plus the superseding V4 continuous Lava Ascent (map 71) now execute in actual game engine. Legacy modes and original 17 arenas preserved; authored scenario/mastery/lesson/onboarding paths retain old geometry. Stage 71 survival scenario now explicitly sets legacy state before the initial spawn. Four authored spawn targets per arena are validated on real platform geometry (minor slope/clearance corrections for Fern Ridge and Furnace Spill). Existing match host still supports two active fighters with reserves; four simultaneous human players are not implemented.

## Distinct gameplay
| Region | Actual mechanics |
|---|---|
| Crown Meadow | Ceremonial spacing, projectile-blocking trellises, tower route split, rampart threshold, solid destructible barricades |
| Rivergate March | Ford current, delayed floodgate redirection, fast/slow eddy, localized waterfall, decaying basin pressure valves |
| Verdant Highlands | Root tunnel, weighted leaf slopes, growing vine, temporary pollen patches, linked shifting thorn barriers |
| Blossom Cascades | Diagonal staircase, traveling bell pulse, rider-controlled raft, air-only petal curtain, alternating chime bridges |
| Glacial Lake | Material friction, slope momentum, coupled floes, reversible sphere, heavy seam fracture |
| Frostpeak Range | Downhill momentum, summit switchback, warned moving snow slide, sheltered wind, one-time falling cornice |
| Skyreach Pass | Shot-blocking rock roof, localized rising thermal, gear brake carriage, steerable sail wind, weighted central blade |
| Sunspire Dunes | Ground heat meter, moving shaded upper routes, occupancy reveals wall, sweeping sunbeam, mirror ray |
| Sandstone Ruins | Sloped protected causeway, paired glyph plates, station-called elevator, linked doors, charged directional flippers |
| Sapphire Oasis | Weight buoyancy, continuous segmented rope sag, moving wheel spokes, winch sail crossing, periodic tidal docking |
| Ignis Volcano | Contact fissures, timed optional fumarole, magma plug, continuous Lava Ascent, sequenced vents |
| Ashen Forge | Start/stop belt, warned press closure, cargo reversal, temporary drain relief, two-step crucible |
| Ember Coast | Surf removes/restores lower route, staggered basalt columns, wake-rocked bridge, delayed steam pulse, cumulative landing strain |
| Skywatch Isles | Unequal recovery returns, paired lift rings, real moving rescue hook, curved circuit wind, traveling light-path sequence |
| Violet Citadel | Fixed two-tier gate, intentional same-gravity gate transfer, alternating clock hand, narrowing ward, reroutable crystal bridge |

Sky drops: all 24 server-authoritative pickups, finite uses, warning/descent, pickup/use/throw, no paid power. Campaign/casual practice enabled, ranked disabled. Recovery: real ledge grab, hang, mantle, roll, jump, edge warning and turn-back; camera edges no longer force KO. Lava contact +8% and percent-scaled bounce in Stage 71, true blast zones still apply.

## Verified offline (not a Studio or physical phone/tablet test)
- 164,938 ascent/recovery/legacy state assertions, maximum 24 live ascent segments. Corrected time-aligned Stage 71 item checks examine seven requested time windows; six permit drops, five complete descent safely. 1,751 item assertions, includes safe placement in all 74 V3 arenas.
- 340,590 actual Luau assertions across all 74 V3 maps: surface-linked spawns, camera/blast bounds, 40-second bot smoke intervals, targeted mechanic input and contact effects. 74 footprints are unique, and 71 is independently tested.
- 52,224 turned ledge grabs on 1,024 eligible sides across 74 V3 arenas, all 51 heroes; 22,644 mirrored bot approaches/exits, three difficulties.
- 55,386 turned legacy/R8-map grabs plus 28,152 bot approaches/exits across all 92 current arena IDs; 48,000 pose samples and Vesper-specific anchor checks.
- These are source/runtime simulation checks, not a visual grade, human skill playtest, network/phone stress test, guarantee of balance or 4-player testing.

## Art and release gate
- Region and stage backgrounds accept approved Shared MenuImage_region_map_XX / MenuImage_region_stage_XX attributes. New renderer accepts one prepared MenuImage_region_material_XX tile per region; if unbound/unloaded, existing native gradient remains. Actual crop, seam behavior and loaded visuals need Studio checks.
- Artwork requires upload-directory permission and verified moderation/ownership IDs. No IDs invented and no external asset upload was performed. Do not claim the 75 maps are visually finished/10 out of 10 until the new native screenshots and video pass.
- Before release: merge the separate existing hero combat and UI visual passes by exact source, test first five fresh-player battles, unlocks/ownership and XP, keyboard/controller/touch controls, memory/loading, live remote images/audio, all stage mechanics and match completion in native Roblox. User's two local persistent tasks are using Studio separately; do not interrupt them.
