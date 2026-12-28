# ProfileStore trial for Hero Tower Defence

**Reject in-place adoption for presets and repick purchases.** Starting a session on each of two disposable raw rows replaced its contents with the empty template on the first update. ProfileStore set `WasOverwritten` in both cases. Existing keys must remain outside ProfileStore. No game files or real data were changed.

## What ran

[ProfileStore](https://github.com/MadStudioRoblox/ProfileStore/tree/45c9847cbcf1fc260369c50eb335aba7c35aecdd) at commit `45c9847cbcf1fc260369c50eb335aba7c35aecdd` declares 1.0.3 in wally.toml. Its [license](https://github.com/MadStudioRoblox/ProfileStore/blob/45c9847cbcf1fc260369c50eb335aba7c35aecdd/LICENSE) matches Apache-2.0 after skipping the system copy's leading blank line. The runner verifies all three source digests before execution. No upstream source is bundled.

DEV `982e2757b519d6e764e13beb14e3a7f09d0985ac` supplies [RepickWallet.new().receipt](../../live/src/ServerScriptService/RepickWallet.luau) and the [DuelServer saveBuild function with its validators](../../live/src/ServerScriptService/DuelServer.luau#L1108-L1187). Commerce routes to the wallet with slot purchases disabled. The trial exercises the real receipt handler and isolated preset save logic with synthetic heroes, products and player IDs. It skips the editor UI and marketplace.

The baseline runs DEV's atomic transforms directly. The prototype runs the same transforms against a session's Data, calls Save and checks active ownership and LastSavedData before acknowledging. Each fixture seeds a separate fake profile from a copy of a game row. Its payload retains the schema, string slot keys, extra fields, receipts and holds. The stored envelope differs from DEV. This is a serial test adapter, with no migration or dual writes.

## Results

[All 23 checks](results.txt) passed twice with identical output, including the expected failure modes. Calls count UpdateAsync attempts, including failures and cancelled transforms. Writes count commits, including unchanged values and lock metadata. The clock measures simulated waits in seconds. Pubs count dropped message publications.

| Scenario | DEV | ProfileStore |
| --- | --- | --- |
| 100 deliveries of one purchase | +10 tokens, 100 calls | +10 tokens, 102 calls including open and release |
| Crash before commit or after lost reply, followed by redelivery | +10 once, 2 calls, 0 s wait | +10 once, 9 calls, 45 s wait, 5 dropped messages |
| Same preset twice then stale replacement | Stale edit rejected, 3 calls | Stale edit rejected, 4 calls including open and release |
| Two writers on distinct slots | Both persist in 2 calls | Second cancels at 5 s and succeeds after release, 6 calls total |
| Two failed preset writes | Confirmed at 3 s, 3 calls | Confirmed at 3 s, 5 calls including open and release |

Both paths recovered a 120 s expired hold once. Duplicate receipts still increment wallet rev. ProfileStore fenced a stale server after takeover and lost an edit left solely in memory. Its session lock also outlived the rival's cancellation request. A 2 s deadline returned at 5 s and the original owner released on its next save. During acquisition errors the same deadline returned at 3 s. The lock adds recovery costs here without replacing the game's receipt ledger or slot comparisons.

These are deterministic cloud Luau CLI results. The fixture uses independent server modules, snapshot copies, synchronous task spawning, virtual waits, dropped messaging and no heartbeat. The two editors interleave serialized calls. Save completion timing, Roblox scheduling, service budgets, delivery, autosave and shutdown remain unvalidated. A real asynchronous save can still be pending when this bridge checks LastSavedData. The bridge can leave an unconfirmed change in memory. No Studio, platform API or live purchase ran.

## Reproduce

Use a checkout with the DEV commit available and [Luau CLI 0.751](https://github.com/luau-lang/luau/releases/tag/0.751) on PATH. The official Ubuntu archive used here matched the release SHA-256 `5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9`. From this directory, obtain the exact public source once. The test itself runs offline.

```sh
curl -fsSL https://raw.githubusercontent.com/MadStudioRoblox/ProfileStore/45c9847cbcf1fc260369c50eb335aba7c35aecdd/ProfileStore.luau -o ProfileStore.luau
python3 run.py ProfileStore.luau > observed.txt && diff -u results.txt observed.txt
```
