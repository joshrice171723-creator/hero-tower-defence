# Hero Tower Defence resource decisions

**Private DEV checkpoint** · [982e2757b519d6e764e13beb14e3a7f09d0985ac](https://github.com/joshrice171723-creator/hero-tower-defence/commit/982e2757b519d6e764e13beb14e3a7f09d0985ac) · `studio-sync/verified-menu-20261227`

Make the engineering call. Lead with what to adopt, what failed and the next acceptance test. Keep the supporting evidence for reviewers. Do not ask Josh to interpret clips or timings.

**Approved change** — Add the offline Rojo build check to DEV handoffs. Preserve [the existing gate](../../tests/duel/build_tree.py) and [regression suite](../../tests/duel/verify.py). Keep native gameplay, data, HUD and camera ownership. No dependency installation, asset upload, runtime migration or release follows from this decision.

## Decision register

Links pin the reviewed upstream sources. **R2** identifies the private second-round evidence in the ledger below. Treat its figures as offline trial observations. Recheck the exact source and notices before using any third-party code. A library license does not establish rights to bundled media or dependencies.

| Resource and license | Decision | Evidence and condition for reconsideration |
|---|---|---|
| [rojo-rbx/rojo](https://github.com/rojo-rbx/rojo/tree/f486090545b4d6168d1ee7b91d474e5a6e9616fd) 7.8.1, MPL-2.0 | **Approved for DEV** | R2 recorded 42 attempts. Enhanced checks caught 5/5 fault types versus 1/5 for a simple build. The project already checks siblings and XML. Keep both. Revisit path rules if the layout changes. |
| [Roblox/testez](https://github.com/Roblox/testez/tree/6c424186fde426c53541c0c848aa76f2da2bc22c) 0.4.2, Apache-2.0 | **Optional only** | R2 found 8/9 faults with each assertion approach and no clear speed win. Retain native tests. Reconsider for shared Studio spec discovery if it catches additional regressions. |
| [TeamSwordphin/ShapecastHitbox](https://github.com/TeamSwordphin/ShapecastHitbox/tree/ac5c0e0a9fe74682b79c93b2e54417181d2ac436) MIT | **No damage authority** | R2 found 7/9 contacts versus 4/9 sampled, with one false contact. Duel selects the rival and rechecks cone, range, cover and interruption. Only revisit cosmetic feedback with real attachments, guards and two-client latency tests. |
| [weenachuangkud/FastCast2](https://github.com/weenachuangkud/FastCast2/tree/ba6c23024e0541cc3523b40bd99d44c607f2595c) MIT file, MPL-2.0 header, art CC BY-NC-ND | **No replacement** | Native moving-shield control scored 48/48 versus 32/48, with blockers and ground tied. Scheduled unit damage and physical contact differ. Resolve file terms and retest range overshoot, stale poses and teardown only for an intentionally dodgeable design. Exclude upstream art. |
| [Sleitnick/RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker/tree/15412099389d746af13a2a661ec1196f980d726b) MIT | **No raw stack** | R2 matched single movement at 1.23 px. Raw stacking reached 2.08 px. DEV and the gated candidate stayed at zero while aiming or using reduced motion. Keep DEV opt-in, priority, view and motion gates. Only prototype bounded impulses at matched intensity. Verify comfort, aim and handoff in Studio. |
| [dphfox/Fusion](https://github.com/dphfox/Fusion/tree/77e603534ff4013f4049611826ff0309d6000b15) MIT | **No migration. Native diff on hold** | Both made 214 writes in R2. Native and Fusion measured 1.05 and 8.17 µs in a synthetic model. The compact layout overlaps loot at 80/80 widths from 360 to 439 px, height 800. Native team should fix this separately. Test the full mounted HUD, scroll, text, taps, loot, charge and safe areas before adopting it. |
| [red-blox/zap](https://github.com/red-blox/zap/tree/8cd17ab78192217600eec6f688ed8f8aab18d707) MIT | **No migration** | Eight 64-row buffers measured 9,216 B native and 9,232 B Zap. Compact attacks tied at 5 B. A separate guard rejected 14/14 invalid inputs. Measure real full-message traffic, latency, fanout, callback order and server authorization before reconsidering. |
| [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore/tree/45c9847cbcf1fc260369c50eb335aba7c35aecdd) Apache-2.0 | **No migration or raw-key reuse** | Both R2 arms granted once. Simulated recovery took 45 s versus 0 s native. First-round raw sessions overwrote two synthetic rows. Save can still be pending. Require separate keys, one writer, durable receipt confirmation, conflict tests, reconciliation and rollback on synthetic data. |
| [azavier-a/Shatterbox](https://github.com/azavier-a/Shatterbox/tree/180b9cc40c8ded21ee72e171b70c787d9fa2a5f7) license unverified | **Do not copy or integrate** | Original concept only. Upstream never ran. Revisit only after explicit rights and a separate technical trial. |
| [qrisquinn/Vex-2.0](https://github.com/qrisquinn/Vex-2.0/tree/7d3d25d7b1502ce0e843b64fcb06fc6265eea3d4) MIT | **No adoption as tested** | 14 parts versus 12 native. Shifted geometry, cleanup failure case and capped cell loss. Keep fixed debris. Revisit only if geometry, caps and repeated cleanup pass on devices. |
| [Bartokens/VoxBreaker](https://github.com/Bartokens/VoxBreaker/tree/271839f1b9356536be471347390a7f82a133a55c) MIT, review bundled cache terms | **Reject walkable-floor integration** | Actual MIT code ran in mocked Luau. Two impacts used 65 cached parts versus 32 native cosmetic parts, opened two holes and failed to restore CanQuery. Revisit only for deliberately breakable surfaces with server collision tests. |
| [KanzeroG/roblox-vfx-animation](https://github.com/KanzeroG/roblox-vfx-animation/tree/7a9ef2484e2cbb4d08e8dcc174165cf5513858df) MIT | **Helper reference only** | R2 matched 48 cells and 96 frames. Helper took 6.70 s versus 5.71 s, FPS metadata differed and the original packer was unavailable. Keep the existing VFX skill. Recheck actual packing, alpha and playback timing before borrowing a helper. |
| [Cautioned/Blender-Animations-Plugin (RBXMonkey)](https://github.com/Cautioned/Blender-Animations-Plugin/tree/48a1ea03e3d737068c6a53abb83bb8dd638f3ac7) GPL-3.0 | **Optional isolated authoring only** | R2 compared 2,320 bone poses per flow. Visually equal, slightly lower numerical error, no time benefit. Keep native FBX. Verify exact add-on revision, rig, scale, marker and root motion round trip before production consideration. |
| [RodZill4/material-maker](https://github.com/RodZill4/material-maker/tree/bc8ed144edba4229d50913ad485664b7bc40b6af) MIT | **Keep Blender. Hold Material Maker** | Both produced 8/8 valid 512² maps. Material Maker showed smoother stone seams and stronger relief. The official binary crashed and patched source crashed after export. Revisit after reliable clean exports and Studio material checks. |
| [Roblox/roblox-blender-plugin](https://github.com/Roblox/roblox-blender-plugin/tree/37a7306c7fe6395d5589000560aee46b380544b4) MIT | **Keep manual FBX. Optional future private automation** | FBX files matched at 513,068 bytes. All 24 renders were pixel-identical. Package metadata passed in a mock. No actual uploads. Revisit if repeated packaging earns a measurable benefit under authorized private controls. |

**Sunfall** is an original pre-fractured cosmetic pool. Keep it outside `live/`. The handoff reports 54 offline checks, intact collision and desktop limits of three simultaneous impacts with 24 total rocks. Mobile limits are two impacts with ten total rocks. Next step is an isolated private Studio trial of walkability, repeated overlap, cancellation, cleanup, readability and frame time. Native appearance and performance remain unverified. Source ZIP in private Library, `libfile_40f9dc6330fc81918933fc437137c59f`.

## Start from source

1. Read [AGENTS](../../AGENTS.md), [the build notes](../../README.md), [interface guide](../../Design-System.md) and [duel tests](../../tests/duel/README.md). Trace runtime callers to the matching `work/` generators and editable artwork. Preserve those inputs when regenerating `live/`. Keep a known-good fallback.
2. Use the latest explicitly verified private checkpoint. The example reproduces this handoff's base. Use a fresh cloud worktree. Never reset, force-push or repurpose an active native branch.
3. Record owner/repo, full source SHA, original author, license and notices, exact tool versions, inputs and output paths. Inspect untrusted modules before running them. Use synthetic fixtures without credentials, live data or purchases.

```sh
set -eu
original=$(pwd)
base=982e2757b519d6e764e13beb14e3a7f09d0985ac
git fetch --no-tags origin "$base"
scratch=$(mktemp -d /workspace/htd.XXXXXXXX)
branch="cloud/dev-${scratch##*.}"
git worktree add -b "$branch" "$scratch/source" "$base"
cd "$scratch/source"
test "$(git rev-parse HEAD)" = "$base"
test -z "$(git status --porcelain)"
```

Apply the workflow commit only if the checkpoint lacks these files. At a clean native checkpoint, use an isolated branch based on that checkpoint. Review the handoff diff, then cherry-pick only the workflow commit. Preserve newer instructions. Abort the cherry-pick if the merge needs coordination. Verify no runtime paths changed.

```sh
git fetch --no-tags origin refs/heads/cloud/resource-workflow-982e2757-4427e8
handoff=$(git rev-parse FETCH_HEAD)
git diff --stat "$handoff^" "$handoff"
git cherry-pick "$handoff"
applied=$(git rev-parse HEAD)
git diff --exit-code HEAD^ HEAD -- live work outputs
```

## Cloud DEV checks

Use Git, Python 3.10+, Rojo 7.8.1, Node 24 and the existing luau-web 1.5.1 fixture dependency. Keep tools outside the project. In a disposable cloud checkout from the recipe above, provision only the existing test dependency if missing. Skip the npm line when already available. Run serially from the repository root. Commit the reviewed inputs first.

```sh
set -eu
npm install --prefix "$scratch" --cache "$scratch/npm-cache" --ignore-scripts --no-save --package-lock=false --no-audit --no-fund luau-web@1.5.1
test -z "$(git status --porcelain)"
git rev-parse HEAD
rojo --version
python3 -X utf8 tests/duel/build_tree.py
python3 -X utf8 tests/duel/test_dev_build.py -v
out=$(mktemp -d /workspace/htd-build.XXXXXXXX)
python3 -X utf8 tests/duel/dev_build.py build "$out/dev"
python3 -X utf8 tests/duel/dev_build.py verify "$out/dev"
python3 -X utf8 tests/duel/verify.py
```

[dev_build.py](../../tests/duel/dev_build.py) calls the original source and XML checks and adds a mirrored path/class comparison using `rojo sourcemap`. It requires committed build inputs and a fresh output directory. Keep `Test.rbxlx`, `map.json` and `receipt.json` together outside Git. Re-run `verify` before reuse. Rebuild into a new folder on any mismatch. The receipt binds Git HEAD, actual live file hashes, both checker scripts, the asset list, Rojo version and binary digest, and both outputs. Unsigned hashes detect accidental drift. They cannot establish who built a file or prove generated inputs are current.

| Failure | Protection |
|---|---|
| Omitted file mapping, unresolved direct sibling require, wrong embedded XML source | Existing build_tree checks retained |
| Swapped paths that still match the project file | Additional canonical sourcemap check |
| Missing source, version drift, new unlisted literal ID | Build rejection before receipt |
| Edited source, wrong revision, changed map or same-size artifact edit | Receipt verification rejects reuse |

The mirror rule assumes one script per file and standard `.client.luau` and `.server.luau` suffixes. Review aliases and init modules explicitly. Neither check catches every dynamic import or a file and mapping deleted together. Keep gameplay regression tests and targeted specs.

**Baseline issue** — On this DEV revision the full suite passed the build, compilation and 15 fixture scripts. Its final [check.mjs](../../tests/duel/check.mjs) buy test failed. The mock box returns an empty table. [DuelDraft](../../live/src/StarterPlayer/StarterPlayerScripts/DuelDraft.luau#L737) ignores a detached button. Giving the box a parent in a disposable probe made both layouts pass. Preserve the runtime guard. Have the native test owner model attached and detached buttons, then rerun the unchanged acceptance criteria. A green packaging check cannot waive this failure.

## Inputs, assets and visual review

Maintain an asset ledger with the source change. Include source file or approved asset ID, owner, rights, generator command and version, settings or seed, file digest, destination and fallback. For new literal `rbxassetid://` values in Luau, review and list the decimal ID under the exact source path in [dev_assets.json](../../tests/duel/dev_assets.json). The initial entry records a pre-existing animation. Check the listed paths and remove obsolete entries during review. This scan cannot validate rights, resolve concatenated IDs, inspect arbitrary numeric tables or test availability. Manually reconcile HubScene clips, FrostAudio configuration, generated textures and imports. Record missing or denied assets.

For a private handoff, use the same `out` directory as above. Capture the reviewed input set before and after generation. Replace the example paths with the actual inputs and outputs for the change.

```sh
git rev-parse HEAD > "$out/revision.txt"
git ls-tree -r HEAD -- live work outputs > "$out/tracked-inputs.txt"
sha256sum work/winged.lua live/src/StarterPlayer/StarterPlayerScripts/Crown.luau > "$out/asset-inputs.sha256"
sha256sum -c "$out/asset-inputs.sha256"
git diff --check
git status --short
```

- **Art and VFX.** Keep the Roblox VFX Studio skill. Inspect approved assets and sockets first. Build original anticipation, release, impact and decay in a separate scene. Preserve editable Blender source, generation scripts and numbered RGBA frames. Pack chronological 4×4 or 8×8 sheets with transparent gutters. Check alpha, cell order, duration, FPS, loop boundaries and master/runtime resolution. Use scoped, bounded client effects with reduced motion. Keep targeting and damage on the existing server path.
- **FBX and PBR.** Keep native Blender export. Check skeleton names and hierarchy, scale, axes, root, grip and contact markers. Retain UVs, normals and tangents. Export sRGB color and linear normal, roughness and metalness maps. Compare equal-resolution maps on identical geometry. Check SurfaceAppearance seams, reflections, distance detail and low graphics in private Studio.
- **Polish.** Record the current state at gameplay zoom. Match framing, lighting, exposure, device, input, actor, phase and timing. Review normal-speed motion and key frames. Identify the largest visible defect, revise it, and capture the same scene again. Label offline stand-ins, Blender renders and Studio captures separately. Follow AGENTS for independent visual review.
- **Score separately.** Give a technical score /10 for correctness, authority, cleanup, performance and reproducibility. Give a visual score /10 for silhouette, timing, contrast, readability and consistency. Give each dimension 0–2 and explain deductions. Mark missing evidence unverified. Never average away a broken interaction or claim a Studio score from an offline render.
- **Studio acceptance.** Use an authorized private copy and the verified build. Do not interrupt an active native session. Restart Play after module changes. Follow the [duel checklist](../../tests/duel/README.md). Check desktop and touch at normal player zoom, two-client attribution and latency, real device frame time, memory, asset fallback, aim, reduced motion, repeated use, cancellation, death, swap and teardown. Keep the native HUD, reticle and arrow work with its owner. No public publish, live data or purchases.

## Rollback and cleanup

Keep the last verified revision, matching artifact receipt and fallback assets together. If a check fails, stop promotion. Reproduce in the isolated branch, restore the previous verified artifact in a private test copy and repeat acceptance. Disconnect listeners, cancel jobs and release pooled visuals on teardown. Preserve the original store and ownership. Never roll back purchases by replacing data with an older snapshot.

For a completed handoff, preserve private evidence first. Run the following only in the disposable checkout. Use a single reviewed commit for rollback. Skip the revert command when no rollback is needed.

```sh
git status --short
# Optional rollback on the isolated branch only
git revert --no-edit "$applied"
```

To remove the worktree, return to the original checkout in the same shell. Git refuses a dirty worktree by default. Keep the branch and retained receipts for review. Remove only task-owned scratch outputs after retention is confirmed.

```sh
cd "$original"
git worktree remove "$scratch/source"
```

## Evidence ledger

The first round used the DEV base above. Private trial commits and their runnable folders are linked below. The [independent audit](https://chatgpt.com/library?file_id=libfile_48795c91637c819185c36a7cbbba759b&account_id=personal) records reproducibility checks and counterexamples. Its raw-key overwrite, compact HUD collision and missing sibling findings still apply.

- [Melee · 8ff2a58fd0](https://github.com/joshrice171723-creator/hero-tower-defence/tree/8ff2a58fd0213bd0089ea2885d69727540c71002/tests/resource-pilot-hitbox)
- [Projectiles · 237289abbc](https://github.com/joshrice171723-creator/hero-tower-defence/tree/237289abbc6de008ae7d900e37cab4bb29938ca9/trials/projectiles)
- [Camera · 7c670d4051](https://github.com/joshrice171723-creator/hero-tower-defence/tree/7c670d4051c832dd1d47582eb8753e3c7456b19d/tests/camera-pilot)
- [UI · c10069df76](https://github.com/joshrice171723-creator/hero-tower-defence/tree/c10069df760a9651d422bd2a468cdb295bcdbbb9/tests/fusion-pilot)
- [Networking · 5da082cd4a](https://github.com/joshrice171723-creator/hero-tower-defence/tree/5da082cd4a8c84c11854aa340e26819ebeef67a6/trials/network)
- [Persistence · 279c450ec0](https://github.com/joshrice171723-creator/hero-tower-defence/tree/279c450ec0e57d9dcf47f137c22ea8c5ef10e746/tests/persistence-pilot)
- [Build and tests · cd6b4e7c11](https://github.com/joshrice171723-creator/hero-tower-defence/tree/cd6b4e7c11c511b73a31302456f345f01247a42e/tests/resource-pilot)
- [Oath original FBX · 9342c88ea1](https://github.com/joshrice171723-creator/hero-tower-defence/tree/9342c88ea178c2251de0d4cc2a5b27bebb08c8e0/pilots/oath)
- [Argent Rift · 73ad251357](https://github.com/joshrice171723-creator/hero-tower-defence/tree/73ad2513579b603b2c63b4245bf68bc5e85cfec9/pilots/oath/rift)
- [Aegis and Lintel · 5fcf0b95ab](https://github.com/joshrice171723-creator/hero-tower-defence/tree/5fcf0b95ab8eb03f76e54c7dc989ff34a2ffb9e4/pilots/oath/forge)

**Round 2 · 15 completed decisions.** These private Library records are evidence pointers. Some contain only visual summaries. Use source packages and reports to reconstruct a run. Do not assume a clip identifies an upstream revision or authorizes an import. The table above pins reviewed references, including the first-round art references.

- [Zap](https://chatgpt.com/library?file_id=libfile_66ffb66d7a7881919167362329c29eda&account_id=personal)
- [Rojo](https://chatgpt.com/library?file_id=libfile_ed87a34fa2448191a1bfd3d5d32e816a&account_id=personal)
- [ProfileStore](https://chatgpt.com/library?file_id=libfile_0af2c7938e6c81918a69f179ac8c153f&account_id=personal)
- [Fusion](https://chatgpt.com/library?file_id=libfile_e77dc5b0450c81919cb95ca7a95d6bdc&account_id=personal)
- [RbxCameraShaker](https://chatgpt.com/library?file_id=libfile_069d8a77a9f88191a213e4f1eb68d014&account_id=personal)
- [ShapecastHitbox](https://chatgpt.com/library?file_id=libfile_7445105db6148191a24e9ba19ff91bc0&account_id=personal)
- [FastCast2](https://chatgpt.com/library?file_id=libfile_3cef9b0803788191b4d2cbe9d8a8e7bb&account_id=personal)
- [TestEZ](https://chatgpt.com/library?file_id=libfile_8cbc35000d2881919e795af49976bf2b&account_id=personal)
- [Shatterbox](https://chatgpt.com/library?file_id=libfile_a4cc026fb0d88191a1b27752709a7f7a&account_id=personal)
- [Vex 2.0](https://chatgpt.com/library?file_id=libfile_ce93a92d2f108191bfca5d5dfdcda379&account_id=personal)
- [Roblox VFX Animation](https://chatgpt.com/library?file_id=libfile_fd702250cd188191bebceda2d21cf845&account_id=personal)
- [RBXMonkey](https://chatgpt.com/library?file_id=libfile_5bdcc1bb764c8191b7018154467e11ee&account_id=personal)
- [Material Maker](https://chatgpt.com/library?file_id=libfile_5818f6983b5481918f462d483a08ba67&account_id=personal)
- [Roblox Blender Plugin](https://chatgpt.com/library?file_id=libfile_8c639ba4c9b881918e8b0b3f1320e4c3&account_id=personal)
- [VoxBreaker](https://chatgpt.com/library?file_id=libfile_b98d90aa51d08191a130fddac1ef3e3f&account_id=personal)
