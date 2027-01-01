# Hero Smash Arena — Crown Meadow and Rivergate March private implementation

This is the second private gameplay checkpoint, building on the integrated mechanics candidate. Use R8 as rollback.
Scope: 10 actual V3 arena footprints (18–27) and continuous Lava Ascent (71), plus 24 sky-drop items and actual recovery/ledge mechanics.
- Shared authored geometry and per-arena perspective projection. Actual layout varies 160–192 studs wide in this first set, with unique horizontal/vertical routes. All 40 authored spawn targets resolve to real surfaces; four targets are data only (existing runtime two active fighters).
- Crown Meadow 18–22: spacing bridge; destructible shot-only trellises; fixed high/low tower route; rampart slopes and threshold; solid destructible barricades. Trellises stop native and sky projectile movement; melee breaks them; barricades also stop bodies, and remain broken until reserve transition.
- Rivergate March 23–27: grounded shallow ford drift; switchable delayed two-branch current; outer/inner flow speeds; localized downward waterfall; dual valves with proportional pressure decay and lockout. Forces and marked zones share source data.
- Legacy geometries preserved for scenario, mastery, onboarding and lesson routes and callers that do not request V3.
- Art: original fallback canvas remains until approved standalone stage and terrain artwork has valid Roblox asset IDs. New mechanics have native UI cue/zone renderer, but neither new art nor native quality is verified.
- Remaining V3 layouts: 65 non-pilot stages, including Stage 71 already receiving the independent continuous-ascent implementation. No public publish or spend.
- All new source code integrated into one private candidate. See assembly-receipt.json for source-slot hashes and exact packed file.

Verification (actual Luau execution / not a native Studio or phone playtest):
- 164,936 ascent/legacy recovery checks, 1,831 sky-item checks.
- 44,229 targeted pilot assertions, including 40 spawn points, ten 40-second bot smoke runs, real projectile block, melee trellis and barricade breach, body collision/open passage, current movement and valve behavior.
- 3,162 Crown and 3,417 Rivergate reverse-facing grabs across all 51 heroes; 1,530 bot mirrored approaches/exits per region, all three bot tiers. Crown 62 and Rivergate 67 valid ledge sides.
- Existing legacy 92-map recovery regression passed at Crown checkpoint (55,386 turns, 28,152 bot recoveries).
- Native Studio, live image permissions, 3-device grading and four-active-fighter runtime remain unverified/unimplemented.
