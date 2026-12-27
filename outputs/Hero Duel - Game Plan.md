# Hero Tower Defence | Hero Duel

**Design proposal • First playable season • 1v1, 2v2, 3v3 and 5v5 • Three heroes per player**

Eliminate the entire opposing roster. One living hero can still win a comeback against a larger team. Use a shield to cross open ground, tag in an archer on the high wall, and shoot through the breach you made. A wounded hero stays wounded. A fallen hero leaves gear on the ground. Every swap should force a decision.

## 1. From lobby to rematch

The feel combines the rapid tags and combo timing of a team fighter with the aim, movement and power pickups of an arena shooter. Keep the original Hero Tower Defence cast, factions, spell silhouettes and gear. Aim for one continuous battle with fast decisions and clear counterplay.

| Stage | Player experience | Rule |
|---|---|---|
| Lobby | Arrive as your Roblox avatar. Walk to the Duel Loadouts stall or hop on a marked battle portal. | Keep the same heroes, Legends, unlocks, cosmetics and battle pass. |
| Portals | Choose Tower Defence, Casual Duel or Ranked Duel. Pick 1v1, 2v2, 3v3 or 5v5 on the Duel gates. | Mark the selection with a faction ring and show the selected team size. Leave cancels. Show no estimated wait. |
| Matchmaking | Fill open casual seats with bots after a delay. Label bots clearly. | Ranked uses human opponents only. Keep teams equal at the start. |
| Preparation | One 60-second clock covers the draft, equipment and tomes. Load a saved preset or choose manually. | Everyone can lock early. Keep valid purchases and complete unfinished trios with available free heroes at timeout. |
| Fight | One active hero per player. Swap, assist, flank, gather pickups and contest dropped gear. | No match timer, overtime, shrinking ring or tiebreak. Fight until one team has no surviving heroes. Resolve simultaneous final knockouts as a draw. |
| Results | Show the winning squad, knockouts, damage, assists, gear recovered, Level change and pass progress. | Offer requeue or lobby. Practice and Casual never change Level. |

**Pacing targets** — First meaningful attack within 5–8 seconds. A healthy hero should survive one normal combo. Give players a window to counter or tag out before a knockout.

## 2. Pick three and spend 5,000 gold

Use the existing Hero Shop gallery, detailed models, faction colors, portraits and tooltips. Keep the three selected portraits, clock and shared gold visible in every tab.

1. Pick a faction and three distinct unlocked heroes from that faction. Both players may choose the same faction. Use team outlines to distinguish mirrors.
2. Drag portraits to set the opener. Every hero enters at maximum hero level with all eligible abilities learned at maximum rank.
3. Select a portrait, then choose Equipment or Stat Books. Show the stat change and the exact price before purchase.
4. Pull items, skill books, effects and prices directly from the Tower Defence shop. Exclude troops, buildings and experience books that do nothing at the level cap.
5. Apply consumed stat books only to the selected hero. Show the running bonus next to each stat. Allow full undo during preparation. Replacing a hero refunds its books and moves its gear to the backpack.
6. Save presets by trio. Recheck unlocks, prices and eligibility each match. Highlight anything the player cannot afford. Never silently spend more than 5,000.

**Duel Loadouts stall** — Open the editor without queuing. The first preset is free and completely player-designed. Each additional permanent preset slot costs 500 Robux. Extra slots grant convenience only. Show the price and require a Roblox purchase confirmation. Never charge for editing or loading an owned slot. Store the exact trio, order, equipment, backpack and books. Recalculate costs when loading. During preparation, replace the entire build in one transaction or keep the old one if validation fails.

## 3. Movement, aim and attacks

| Input | Action | Feel and limits |
|---|---|---|
| WASD + mouse | Move relative to camera, strafe and turn | Responsive starts and stops. Full forward speed, 90% strafe, 80% backpedal. Keep feet planted at walking speed. |
| Space | Jump, vault a low lip or shoot from the air | One jump. Allow a 100 ms grace window at edges. Keep air steering. Clear one four-stud step per jump. |
| Shift | Quickstep in the current direction | Eight studs over 0.18 seconds. One charge, 3-second recovery. No invulnerability or passing through walls. |
| Left mouse | Standard attack | Press to attack immediately. Hold to repeat at the hero’s attack speed. Misses spend the attack. |
| Hold right mouse, ranged | Aim over the shoulder | Narrow the field of view from 70° to 37°. Reduce sensitivity and movement speed. Show the draw or spell charge. |
| Hold right mouse, melee | Wind up a heavy swing | Plant the back foot, turn the torso and pull the weapon back. Give the opponent a clear sound and visual warning. |
| Release right mouse | Fire or swing | Reach full charge in 1.05 seconds. Start with up to 1.75× ranged or 2.1× melee damage. No bonus through walls. |
| Q E R T Y U | Cast the corresponding ability | Retain each hero’s existing icons and spell identities. Passive abilities display their effects. |
| 1 2 3 | Tag a living hero | Keep the current position, facing and momentum. Never reset cooldowns or health. |
| B / F | Open the backpack / take nearby loot | Keep combat live. Show an interaction prompt only within reach and clear sight. |
| Alt / Escape | Release pointer / cancel a charge | Cancel without firing. Clear held input on focus loss, knockout and menus. |

Use separate controller bindings and touch controls. Give touch players a right thumb aim area, hold-to-charge button and three portrait buttons. Keep the desktop layout on touchscreen computers. Offer sensitivity, shoulder swap, reduced motion and separate aim sensitivity.

**Fix the jank first.** Predict local movement immediately and smoothly correct small differences from the server. Interpolate the opponent between updates. Drive running from actual distance traveled. Blend strafing, backing up, jumping, landing and weapon recoil. Let the camera slide inward near a wall. Keep the crosshair on the same world point when zooming.

**Make hits honest.** Cast from the camera through the crosshair. Check a second path from the weapon to the aim point. If the weapon is behind stone, strike the stone. A projectile travels until impact, can miss a moving hero, and deals damage on that frame. A melee swing sweeps an arc during the visible contact frames. Apply damage once per target. Use brief, bounded latency compensation for melee and instant shots.

**Readable feedback.** White means neutral. Red means a valid enemy target. A broken shield means cover blocks the weapon. Show a small charge ring, a hit tick on confirmed contact and a distinct armor sound. Give the victim a directional damage indicator. Keep the crosshair and enemy silhouette visible through effects.

## 4. Tag combat and hero identity

**Signature moment** — Break cover with a charged shot, call a reserve for a quick follow-up, then switch to a melee hero to finish. Keep a short combo counter near the crosshair. Use a widening ring on entry, a weapon trail, sparks on contact and a short knockout banner. Avoid full-screen flashes. Give a well-timed escape just as much visual clarity.

- Call an assist with Z or X. A healthy reserve briefly contributes one attack, then returns to the bench. Give assists a shared cooldown. No invulnerability, automatic full combo or reset of health.
- Use a close shoulder camera with a first-person toggle. Zoom smoothly on a ranged charge. Give melee swings a windup and contact cue without taking control of the camera.


- Give each hero a separate Duel copy of its combat settings. Reuse the original mesh, texture, rig, weapon, portrait, sounds and signature effects. A Duel balance change must leave Tower Defence unchanged.
- Preserve health, mana, books, equipment, charges and cooldowns per hero. Cooldowns count down on the bench. Benched heroes do not regenerate. Swapping cannot cleanse poison or reset a shield.
- Start with a 0.35-second tag animation and a 0.6-second shared tag cooldown. The outgoing hero remains vulnerable until the handoff. The incoming hero becomes vulnerable immediately. Stuns and hard roots prevent a tag.
- The outgoing hero dissolves into the faction crest. The next hero steps through on the same footprint. Use one camera and keep aim steady. Show the opponent who arrived.
- On a knockout, drop equipped gear at the death location. Give the player up to two seconds to choose a survivor, then auto-select the next living hero. Spawn at the safer of two side gates. End brief spawn protection on attack.
- Use the existing duel victory artwork for a short knockout banner. Show the defeated portrait and remaining stocks. Reserve the full celebration for the final kill.
- Review all 50 heroes individually. Convert lane-only commands to aimed or self-cast abilities. Cap chained crowd control and limit summons. Keep each hero’s defining counterplay. Balance free, pass and Legendary heroes for the same competitive ceiling.

## 5. Backpack, equipment and death loot

Each trio has **one shared backpack**. Each hero has **six personal equipment slots**. Only equipped items grant stats. Combat transfers require the active hero.

**Example** — An archer has boots in slot 2. Open B and stash them. Swap to the tank and equip the boots. The archer loses the speed bonus immediately. The tank inherits the boots’ remaining cooldown. If the tank dies, either player can recover them.

- Keep the backpack to one side. Preserve movement and incoming damage. Release the cursor while open. Allow a quick click to stash or equip, drag to reorder and a hotkey for each active item.
- Gear left on a benched hero stays there. A killed hero drops all six occupied slots, including stolen gear. The backpack and consumed books never drop.
- Show a loot pile with icons and a short pickup prompt. Require six studs, unobstructed reach and a 0.3-second interaction. Taking a hit interrupts pickup. Let either player choose individual items.
- Transfer each item exactly once. Keep charges and cooldowns with the item. Clamp health when maximum health falls. Re-equipping must never heal, refresh actives or duplicate gear.
- Do not award bonus kill gold. Taking gear costs time and exposes the player. Track how often the first knockout decides the match. If it exceeds 70% in evenly rated matches, test longer recovery windows and shorter loot lifetimes.
- All match purchases, loot and temporary boosts expire at results. Save ownership, cosmetics, presets, pass progress and ranked results separately.

## 6. Frostbound Court

Copy the actual lobby for the arena. Keep the hero gallery as spectator bleachers. Lower the arrival floor substantially into a **230 × 150 stud** fighting pit. Preserve the original social lobby. Build it from the existing castle walls, attack towers, large road stones, firs, rocks, banners and faction crests. Keep the towers decorative. Their silhouettes should read as part of a continuous castle wall.

    NORTH     Steps ── High gallery ── Steps
                 ╲     Mana well     ╱
    West gate ─ Cover ─ Crown ─ Cover ─ East gate
                 ╱    Health well    ╲
    SOUTH     Ruins ── Low flank ── Ruins

- Center is the shortest and most exposed route. Four-stud ledges lead to an elevated crest. Give the top at least two approaches and an escape drop.
- North offers a long shot across the court. South has shorter sight lines and breakable corners. Permanent cover prevents a spawn-to-spawn opening shot.
- Rotate Winter and Wildfire skins between matches. Winter uses snow, blue ice and warm castle light. Wildfire mixes lush green growth with charred earth and bright green light deep inside cracked stone. Both skins use identical collision and pickup positions.
- Break low barricades and selected ramparts. A full heavy hit or three ordinary hits opens a breach. Telegraph damage with chips, then cracks, then a burst of rubble and dust. Keep outer walls, spawn protection and primary traversal routes permanent.
- Remove collision and sight blocking together for both players. Drop supported loot and players to the new floor. Debris is cosmetic and fades quickly. Reset the arena for every match.
- Rotate health, mana and focus pickups across marked sites. Start with 22% health, 30% mana or three seconds off current skill cooldowns. Up to five can be active. Preview each next spawn for three seconds. Use mirrored opportunities in Ranked. Reserve random equipment drops for Casual.

## 7. What players see

Use the Tower Defence HUD as the base. Keep the portrait, health and mana bars, ability art, cooldown masks, item borders and six equipment slots. Remove lane, troop and construction controls.

| Screen area | Information |
|---|---|
| Top center | Opposing trio, active hero health, team survivors and your Level |
| Top right | Half-transparent scorecard with hero knockouts, damage and match points. Collapse on small screens. |
| Center | Crosshair, charge progress, pickup prompts and brief hit confirmation |
| Bottom | Original hero panel, three tag portraits with health, skill keys, six items and backpack |
| Results | Victory art, each hero’s kills, match points, ranked Level before and after, battle pass progress |

Match points describe the fight. They never directly change ranked Level. Start at 100 points per knockout plus one per 100 damage to enemy heroes. Exclude summons, self-damage and cover.

## 8. Ranked Level 1–100

**Everyone starts at Level 1.** Show only Level 1 through Level 100. Keep matchmaking numbers, probability and rating formulas off the player screen. Hero combat level and battle pass progress are separate.

- Ranked victories raise progress. Losses can lower it. Stop at 1 and 100. Show the previous and new Level, season best and a distinctive crest at 100.
- Use a private opponent-strength estimate to pair players and weight upsets. A win against stronger opponents earns more. Kills, money, purchases, bot games and match duration never buy Levels.
- Record each ranked result once per player and match. Treat a deliberate ranked departure during combat as a loss. Void verified server failures. Keep duplicate saves and repeated pairings from awarding extra progress.
- Use a single ladder across team sizes initially. Monitor whether larger parties have an advantage. Keep the top competitive by allowing losses to drop a player from 100. Record the peak permanently.

## 9. Release order and acceptance checks

| Order | Deliverable | Test before moving on |
|---|---|---|
| 1 | Visual and movement parity | Compare the same hero side by side in both modes. Check all 50 rigs, weapons and portraits. Record walking, strafing, jumping and attacks at player zoom. |
| 2 | Combat feel | Test melee versus ranged with two human clients at low and high latency. Verify wall shots, misses, airborne shots, held input, damage timing and camera clipping. |
| 3 | Draft, swaps and items | Complete a 60-second draft with 5,000 gold. Test each item price, book, full bag, lethal hit during transfer, simultaneous pickup and reconnect. |
| 4 | Arena and feedback | Break the same wall from both sides. Check movement, projectiles, pickups, falling, spectator view and fresh-match reset in both skins. |
| 5 | Casual playtest | Measure first contact, time to kill, first-kill advantage, hero win rates, frame time and disconnects. Tune before scoring players. |
| 6 | Ranked trial | Simulate Level 1 starts, upsets, Level 99–100 transitions, server crashes and duplicate results. Test matchmaking across separate lobby servers. |
| 7 | Publish | Verify the private build on Roblox with two players. Retest Tower Defence and lobby saves. Preserve a rollback build before enabling Ranked. |

**Scope at design review** — The local prototype has a draft, combat, inventory and arena. The revised build compiled. It still needs Studio and multiplayer verification. Prediction, full projectile collision, ranked play, cross-server matchmaking, competitive progression and the complete release checklist remain planned work.
