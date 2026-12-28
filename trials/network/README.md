# Hero combat transport trial

**Reject a transport swap for this slice.** The existing packed snapshot is already smaller. Zap adds typed callbacks, range checks and batching, but also requires matching generated endpoints and application-level input controls. No production files changed.

Tested privately against DEV `982e2757b519d6e764e13beb14e3a7f09d0985ac`. Offline Linux Luau CLI only. Synthetic fixtures, in-memory RemoteEvent callbacks, mock player IDs and simulated time. No Roblox runtime, networking, artwork, live data or game startup.

## Reproduce

From this directory in the trial checkout with [Luau 0.751](https://github.com/luau-lang/luau/releases/tag/0.751) on PATH and Python 3, run

```sh
python3 run.py > observed.txt && diff -u results.txt observed.txt
```

Set LUAU to a CLI path if needed. The runner verifies source hashes and wraps the unchanged reviewed code in temporary Luau functions. It runs the real Frame module, the number predicate and budget lines from Main, and Zap's generated Fire, SendEvents and receive handlers. Service lookup, signals, unused CFrames and transport are mocked. Target eligibility uses a single synthetic ID. Neither the game server nor full gameplay authority checks are exercised.

The checked-in outputs came from `zap --no-warnings net.zap` using [red-blox/zap v0.6.29](https://github.com/red-blox/zap/releases/tag/v0.6.29), commit [8cd17ab](https://github.com/red-blox/zap/commit/8cd17ab78192217600eec6f688ed8f8aab18d707). [MIT, © 2023 The Redblox Authors](ZAP-LICENSE). Reviewed CLI file operations and generator entry, generated handlers, Frame, Main transport and Luau runner before execution. No installation scripts. Verified the published SHA-256 digests for the Linux x86_64 Zap and Ubuntu Luau release archives respectively.

```
5142de4df0077213cff010df2854706fa99155066c769257a6898afa19cc2cb6
5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9
```

## Measurements

One reliable snapshot per flush, one recipient. Bytes measured with buffer.len before Roblox compression, framing or serialization of Zap's empty instance table. The scope is the unit buffer only. The game's separate state table, hero metadata and flashes are excluded.

| Visible units | [Frame](../../live/src/ReplicatedStorage/Shared/Frame.luau) B | Zap B |
| ---: | ---: | ---: |
| 0 | 0 | 2 |
| 1 | 18 | 20 |
| 16 | 288 | 290 |
| 32 | 576 | 578 |
| 64 | 1152 | 1154 |

All counts 0–64 passed, totaling 2,080 visible rows. After the 1-byte event ID and 1-byte count, every byte matched Frame. Each fixture also excluded a dead and a hidden unit. Direct Frame.decode on the wrapped buffer failed in all 65 cases. Frame encoded 65 rows in 1,170 B. The pilot deliberately refuses 65. This bound is a trial choice, not a game limit. At the [server's nominal 0.125 s interval](../../live/src/ServerScriptService/Main.server.luau#L888) the extra two bytes imply 16 B/s per recipient before transport overhead. The game currently caches its blob per team and uses hero metadata for exact HP and names. The trial retains the same quantization and does not replace those metadata or measure fanout.

The normal [attack command](../../live/src/StarterPlayer/StarterPlayerScripts/Field.client.luau#L545) passes a string and target number. A simple packed proxy using six ASCII bytes and one double measures 14 B. Roblox's actual tuple size is unknown. Zap measured 5 B per command and 80 B for 16 in one flush. No wire savings can be inferred from the proxy. The existing listener expects action arguments, while Zap expects a buffer and instance table on its own remote.

## Rejection and throttling

* Raw generated handlers raised errors before dispatch for five invalid single snapshots and five invalid single attacks. A valid attack followed by an unknown event ID dispatched once before error. A valid 17-command batch dispatched 17 times.
* The mock ingress guard prechecks type, references, length (1–16 five-byte commands), event IDs and target range 1–10,000,000. It refused all 10 invalid envelopes with zero callbacks. This requires knowledge of the generated layout. It is a harness wrapper around the captured listener, outside Zap. The test does not establish a Roblox pre-dispatch hook or limit malformed packet arrival rates.
* The [existing budget](../../live/src/ServerScriptService/Main.server.luau#L259) allows 16 tokens and refills 12/s. Charging each decoded command produced the same 16/20, 6/8, 12/14 and 16/20 admissions as the baseline at 0, 0.5, 1.5 and 10 seconds. A second player got 1/1 independently. An in-range but ineligible target failed the synthetic gameplay check. Actual [server eligibility checks](../../live/src/ServerScriptService/Main.server.luau#L505) remain essential.

See [results.txt](results.txt) and [trial.luau](trial.luau) for assertions and captured output.
