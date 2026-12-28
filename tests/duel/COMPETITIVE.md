# Private duel competition handoff

Base 982e2757b519d6e764e13beb14e3a7f09d0985ac. Only DuelRating and DuelLedger change in the game tree. They use the existing server module paths. The server owner must integrate the included hooks for connection checks, fresh mutual limits, packets and rematch votes. No changes to the shared DuelServer, DuelClient, practice Honors, Commerce, presets or TD files in this commit.

## Merge and verify

On a private integration branch, merge the two modules and tests together. From repo root with Python 3, Node and luau-web available, run:

    python3 tests/duel/competition.py
    git apply --check tests/duel/competition.patch
    git apply tests/duel/competition.patch
    python3 tests/duel/competition.py

The first run checks context and executes the hooks in memory. The second runs integrated source. If server edits conflict, port only the sessions/loadPlayer, Rank.ready and settlement, send, begin, leave, vote and pairing hunks with the server owner. Do not replace their file. Roll back hooks before reverting the modules. Existing v1 profile fields stay intact.

## Client contract for the HUD owner

- Ranked queue sends searchWindow in rating points. Both players must accept the gap by elapsed search time (50 + 5 per second up to 300). The older ticket always has an equal or wider window. Oldest eligible first, closest then stable tie order. Reject repeat rivals for 15 minutes, stale tickets at 120 seconds and duplicate handles. Claims recheck the gap after storage yields.
- Ranked queue and end packets include season (season number, endsAt Unix seconds, games, wins, draws, remaining, rating after placement, banners). Show final progress only after settlement commits. localStandings then lists up to ten placed connected players, sorted by rating, wins and user ID. This is a server view, not a global leaderboard.
- If casualRematch exists on a result, show “Play again · Casual”. Send the raw action casualRematch and its key through the existing duel input route while the result is open. Disable on voted, indicate the other player's incoming vote. No combat input envelope. Two distinct votes open a fresh casual draft. No vote on practice, forfeit or pending ranked settlement. Separate series flow unchanged.

## Policy defaults and limits

90-day UTC windows from Unix epoch. Carry matchmaking rating across seasons. Five completed ranked games unlock placement and Laurel, ten wins within one season unlock Sunburst. Banner IDs laurel and sunburst are permanent ownership flags in the same receipt as rating. No art or equip UI included. Treat these as earned-only. Future cosmetic variants should have separate ownership IDs and never enter matchmaking, combat or reward math. No currency, purchases or paid boosts.

Queue disconnect removes the ticket. Draft or fight abandonment remains a forfeit with a 120-second ranked lock, no placement or banner progress for either player. New connections must load fresh ownership. Outstanding leases trigger recovery checks every 30 seconds. No mid-fight resume, cross-server routing or production rank enablement.

Tests execute Luau server code with simulated players, time, combat and storage. Before any release verify two Studio clients, delayed reservations, real reconnect and server restart recovery, packet rendering and control bindings. Keep production disabled.
