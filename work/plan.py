from pathlib import Path
p=Path('outputs/Hero Duel - Game Plan.md')
s=p.read_text(encoding='utf-8-sig')
s=s.replace('1v1 • Three heroes each','1v1, 2v2, 3v3 and 5v5 • Three heroes per player').replace('Win by taking all three enemy heroes down.', 'Eliminate the entire opposing roster. One living hero can still win a comeback against a larger team.')
a=s.index('## 1.')
b=s.index('## 2.')
s=s[:a]+'''## 1. From lobby to rematch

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

'''+s[b:]
a=s.index('**First-time preset')
b=s.index('## 3.')
s=s[:a]+'''**Duel Loadouts stall** — Open the editor without queuing. The first preset is free and completely player-designed. Each additional permanent preset slot costs 500 Robux. Extra slots grant convenience only. Show the price and require a Roblox purchase confirmation. Never charge for editing or loading an owned slot. Store the exact trio, order, equipment, backpack and books. Recalculate costs when loading. During preparation, replace the entire build in one transaction or keep the old one if validation fails.

'''+s[b:]
s=s.replace('Release pointer / cancel a charge','Release pointer / cancel a charge').replace('## 4. Tag combat and hero identity','''## 4. Tag combat and hero identity

**Signature moment** — Break cover with a charged shot, call a reserve for a quick follow-up, then switch to a melee hero to finish. Keep a short combo counter near the crosshair. Use a widening ring on entry, a weapon trail, sparks on contact and a short knockout banner. Avoid full-screen flashes. Give a well-timed escape just as much visual clarity.

- Call an assist with Z or X. A healthy reserve briefly contributes one attack, then returns to the bench. Give assists a shared cooldown. No invulnerability, automatic full combo or reset of health.
- Use a close shoulder camera with a first-person toggle. Zoom smoothly on a ranged charge. Give melee swings a windup and contact cue without taking control of the camera.
''')
s=s.replace('Use a roughly lobby-sized arena, initially **230 × 150 studs**.', 'Copy the actual lobby for the arena. Keep the hero gallery as spectator bleachers. Lower the arrival floor substantially into a **230 × 150 stud** fighting pit. Preserve the original social lobby.')
a=s.index('**Level measures')
b=s.index('## 9.')
s=s[:a]+'''**Everyone starts at Level 1.** Show only Level 1 through Level 100. Keep matchmaking numbers, probability and rating formulas off the player screen. Hero combat level and battle pass progress are separate.

- Ranked victories raise progress. Losses can lower it. Stop at 1 and 100. Show the previous and new Level, season best and a distinctive crest at 100.
- Use a private opponent-strength estimate to pair players and weight upsets. A win against stronger opponents earns more. Kills, money, purchases, bot games and match duration never buy Levels.
- Record each ranked result once per player and match. Treat a deliberate ranked departure during combat as a loss. Void verified server failures. Keep duplicate saves and repeated pairings from awarding extra progress.
- Use a single ladder across team sizes initially. Monitor whether larger parties have an advantage. Keep the top competitive by allowing losses to drop a player from 100. Record the peak permanently.

'''+s[b:]
s=s.replace('Simulate placements','Simulate Level 1 starts').replace('clock and overtime warning','team survivors and your Level').replace('**Current boundary**','**Scope at design review**')
p.write_text(s,encoding='utf8')

