# Private cloud pilot • build and test checks

Tested the [DEV snapshot](https://github.com/joshrice171723-creator/hero-tower-defence/commit/982e2757b519d6e764e13beb14e3a7f09d0985ac) in a fresh Linux checkout. Only this trial directory changes. No generated place, third-party code or binary is committed.

## Repeat

Use a fresh, full Git checkout of this branch with Linux x86-64, Python 3.12, Git, curl and unzip. Keep the base commit available. Run from the repository root. The downloads are pinned. No installer runs.

```bash
set -eu
mkdir -p .git/trial/bin
(
  cd .git/trial
  git clone --quiet --depth=1 --branch v0.4.2 https://github.com/Roblox/testez.git testez
  curl -fsSL https://github.com/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-linux-x86_64.zip -o rojo.zip
  curl -fsSL https://github.com/luau-lang/luau/releases/download/0.690/luau-ubuntu.zip -o luau.zip
  echo '4d451aa970f3c5f2bd28382fab7998c4e4e15c2090ba5dbd59b807d6eeacd863  rojo.zip' | sha256sum -c -
  echo 'a4504ae9569e5030b387a7146a023b3670d505db9a09ebc645532fe65e8479c8  luau.zip' | sha256sum -c -
  unzip -q rojo.zip rojo -d bin
  unzip -q luau.zip luau -d bin
)
export PATH="$PWD/.git/trial/bin:$PATH"
python3 tests/resource-pilot/run.py
```

Repeat the last command offline. It exits nonzero for unexpected outcomes. See `.git/trial/results.json` for samples in milliseconds, the clean suite transcript and the build receipt. [Recorded run](results.json).

## Reviewed upstream sources

- [TestEZ v0.4.2, Apache-2.0](https://github.com/Roblox/testez/blob/6c424186fde426c53541c0c848aa76f2da2bc22c/LICENSE). The adapter wraps the Git blobs in temporary factories. Real TestBootstrap:run discovers one synthetic ModuleScript. Script lookup, TestService, tick and writable _G are simulated.
- [Rojo v7.8.1, MPL-2.0](https://github.com/rojo-rbx/rojo/blob/f486090545b4d6168d1ee7b91d474e5a6e9616fd/LICENSE.txt). Used the repo's build command and sourcemap. No server, plugin or upload.
- [Luau 0.690, MIT](https://github.com/luau-lang/luau/blob/fb63edcceadafc7144d3de7a6ccb0fee83978cf0/LICENSE.txt). The CLI loads CombatMath and DuelRating directly with synthetic tables. No other game script executes.

## Findings

Adopt the Rojo mapping, embedded-source and receipt checks for offline validation. Keep TestEZ optional for pure module specs. The two behavior failures show that these assertions help. This comparison cannot establish a TestEZ advantage over plain Luau assertions. Its Roblox adapter adds maintenance.

| Controlled case | Simple baseline | Checked |
|---|---|---|
| Clean build, valid rebuild after comment, unchanged reuse | Passed all 3 | Passed all 3 |
| Reduce attack interval floor to 0.01 s, allow receipt at 3600 s | Missed both | Each broke its intended spec |
| Omit CombatMath, swap its mapping with Circles | Missed both | Both rejected by sourcemap |
| Reuse after source edit, equal-size XML edit, incorrect base SHA | Missed all 3 | All rejected by receipt |

Fresh baseline runs `rojo build live -o Test.rbxlx` and checks nonzero size. Reuse baseline checks nonzero size alone. The checked build also runs `rojo sourcemap live -o map.json`, compares all script names, classes, paths and XML source text against the files, runs `luau runner.luau` and records hashes after a stable input check. Reuse recomputes the receipt. An unsigned receipt detects accidental drift. Anyone able to replace both files can forge one.

Median wall time across five paired clean runs was 315.893 ms baseline and 1181.914 ms checked (+866.021 ms). Unchanged reuse took 0.059 ms and 190.043 ms respectively. Order alternated. Timings exclude snapshot setup, fault injection, tool pin checks, adapter generation and independent digest sampling. Each injected case ran once per method. All ten clean places shared one SHA-256 and measured 81,479,187 bytes. All 420 scripts matched. Eight specs passed with no skips.

Scope is the current mirrored file layout. Intentional aliases or init modules need a revised mapping rule. A simultaneous deletion from source and project escapes the mapping comparison. XML parsing adds memory cost. These results cover offline packaging and two pure modules only. They do not validate Studio, gameplay, data services, replication or generated inputs outside live.
