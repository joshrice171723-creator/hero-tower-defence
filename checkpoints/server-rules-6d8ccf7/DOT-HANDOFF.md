# Dot handoff for Hero Smash Arena

Josh requested a polish pass on the private server checkpoint. The current [integration bundle](https://github.com/joshrice171723-creator/hero-tower-defence/tree/d093393eae8f95f035e06ab5006c00c5b4304117/checkpoints/server-rules-6d8ccf7/polish) is at commit d093393eae8f95f035e06ab5006c00c5b4304117. All five files matched GitHub readback. No game publication, Studio changes, spending, or changes to engine, UI, hero kits or art.

## Choose one integration path

* From the original seven-module checkpoint 9476663, apply polish/polish.patch. It only touches PlazaParty and SeriesHost. SHA-256 is f12bc6deef833f951112e75c071bde88b30c0456d7aa953e6a3478a9870369e6.
* From clean core 6d8ccf7, apply polish/server-rules.patch. It includes the fixes above. SHA-256 is 0d3428e4cd889e637f97749d72bea4dd304143219dad77d720889655a0fee66c.
* For other revisions, compare module hashes in polish/receipt.json and use three-way integration. The decoded polish/server-release.zip.b64 has SHA-256 4838d5ec7b13a1ae3f4f6083647ca20a69f4fb712537925f7b3462dc1014bf15. Use its included after-save rollback if any new medal keys reached storage. The older 21-key validator would reject those saves.

## Offline evidence and remaining work

The same six-step room test improved from 0/6 to 6/6. Leaders can set rules before inviting, accepted invites preserve those rules, and 1v1 stops at two seats. A teammate changing readiness invalidates an old Start. A busy teammate no longer blocks Leave. A fresh Start works. A separate gate test verified a single refresh on lobby return and native-invite fallback for unsupported rooms.

The starter trial still cleared in 125 ticks and recorded 2,100 ms, Platinum, zero XP, one callback. The retained registry has 357 trials with all 21 original definitions. The original simulation checks confirmed 48 additional signatures. The 75 campaign rule definitions still need support in the runtime. Four-seat dispatch, teleport and persistence service checks used mocks. No native or complete roster acceptance claim.

Engine owner should confirm supportsRule, battleCapabilities and ruleProof as described in the bundle's HOST-CONTRACT.md. UI owner should expose an explicitly labeled public 2+2 search only when the queue action is supplied. Keep private Start separate. Leave SmashReservedBattleReady off pending native private testing. The earlier combat patch in prior-combat/ remains separate and is for its own baseline.
