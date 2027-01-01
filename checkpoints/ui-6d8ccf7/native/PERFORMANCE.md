# HSA60 performance pass • release criterion 29

Private Studio QA only. No native results yet. No changes to shipping scripts. No engine inspection. Use the same clean disposable candidate copy as HSA60 with its capture installer removed. The capture clone and test bus invalidate performance numbers.

1. Hash the untouched combined candidate (SHA-256). In Performance.luau fill sha and device with that digest and an explicit device/run label including hardware, graphics level, client count and real versus emulated. These are operator-supplied. Paste the entire file once in Studio Edit command bar. It installs a temporary ReplicatedFirst LocalScript. Use isolated test data with production API access disabled. Never save or publish this copy.
2. Fresh Play. Wait at Home for five seconds. Make the first input a direct click or tap to open another page. Leave unrelated keyboard input until later. Start a normal fight through the real menu, play for at least 30 seconds, leave via normal actions, return Home and wait five seconds. Repeat five times with the same setup. Run a separate four-client endurance pass where supported. Preserve each client receipt. Missing request markers on passive clients mean timing unavailable. Do not infer hardware performance on a phone from a Studio emulator.
3. In each Play **client** command bar before stopping Play, run the following. Save Output JSON locally with the matching candidate record. Use "read" in place of "stop" for a live summary. Stop disconnects listeners and freezes the samples. Read again by index if Output truncates.

```lua
local f=game.Players.LocalPlayer.PlayerGui:WaitForChild("HSA60Perf",5)
assert(f)
local summary=f:Invoke("stop")
print(summary)
local a=game:GetService("HttpService"):JSONDecode(summary)
for i=1,a.cycles do print("cycle",i,f:Invoke("cycle",i)) end
for i=1,math.ceil(a.samples/20) do print("samples",i,f:Invoke("memory",i)) end
```

4. Stop Play, run the same Edit installer again and confirm PrivateHSA60Perf is absent in ReplicatedFirst. Discard copy.

## Reading a receipt

- Require Home ready under 3000 ms from client probe start and every genuine RingFightMs under 10000 ms from request. Record external join time separately since ReplicatedFirst excludes initial connection. homeVisibleMs is the first render callback with enabled Home. homeReady.ms includes the wait for the menu image check. Require assigned/loaded and verify actual portraits, stage and sound online separately. firstInputMs includes human delay. nextRenderDelayMs is a scheduling proxy. firstPageChangeMs measures the subsequent change of ArenaPage from that first input, valid only with the direct navigation step. Neither proves pixel latency.
- Target sustained 60 FPS on each device or demonstrate the measured scalable fallback. Review menu and fight mean near 16.67 ms, p95/p99 and >33.33 / >50 ms spikes separately. Histograms use whole-ms upper bounds, 501 means over 500 ms. Transition includes waiting for a match. Fight phase may include result screens before menu reopens. No averages across devices.
- Require zero EditableMesh or EditableImage warnings/errors, memory budget errors and unresolved asset failures. Log categories overlap. Fetch event counts include retries and are unavailable if fetchSignal is false. Compare with Studio Output for early or suppressed messages. Missing metrics, unsupported APIs, -1 pending times, absent fightMs or missing after are incomplete evidence. No grades from this tool.
- Compare baseline and each cycle.after after three continuous seconds of ready Home. Check editable bytes, instances, mesh parts, rigs and total MB for steady-state recovery after warmup. Investigate persistent increases across cycles before acceptance. MeshPart counts cannot measure EditableMesh allocations. Total memory includes Studio/client overhead. Memory rows are elapsed ms, phase, MB (-1 unavailable), Lua KB, cumulative mesh, image and fetch counts. Sampling caps at 600 two-second rows and 20 requests. Restart before exceeding caps. Each new request starts a record even if the previous request failed.
- For real hardware beyond Studio, retain the production client and use authorized native profiler and Output evidence separately. This probe deliberately refuses non-Studio execution.

## Narrow source finding

Reviewed menu V2 on core 6d8ccf7cf307a99c33303e48fdc59d40ae25afe07adab6f4ffdc5926b429d99f. ArenaShell 3375e6ebb16b9c2574c887786bb656f81f5e3a97e1d5e66481d87330be7682fa lines 1569–76 and 3181 handle the move atlas EditableImage destruction and menu art close. Lines 9470–9516 already measure image readiness and scan descendants each render of a page. SeriesClient 526c9cae80b51ab3872a69b2b3c053e11fac84a9fe3115485faa2d2635862b69 lines 901–928 provide request receipt, preparation and fight stamps. Verify these hooks survive integration. No confirmed source of historical EditableMesh warnings in this inspected path. Integrated ArenaArt internals unavailable in this snapshot.

Optional owner-only muted.patch against ui/src/ReelSound.luau SHA-256 2963d5b20839e7bcbf0c86134315cb156f6cdd7c52d4c42fe1e38cbd544ac65d. Lines 289–303, 330 and 371 show a valid first muted play or loop can initialize all cue templates and schedule warmup even though the call immediately returns muted. The patch defers that automatic first preload until an audible call. Explicit preload remains intact. This is one-shot work, unrelated to mesh diagnosis. Check first audible cue latency after unmute, zero volume and SoundsOn transitions before adoption. No benefit if already preloaded. Apply from extracted root with git apply --check then git apply, reverse with git apply -R. No patch applied to candidate.

Offline evidence only • installer, embedded client and patched sound compiled with luau-web. Zero-fuzz forward and reverse patch restored exact original bytes. SHA-256 Performance.luau 107d8917a0f4ef1196c6433d9b44f2ba3d23aa7f34c421763c54ee8ebdffcd9e • muted.patch a2354e46a022692bb0c8c4fa11eb6be1c0b5e049ed65b78e1cf230cf247a41fe • patched sound 6ee436affda5146ab6a70ec3828661f799db81018bf6050c4e7e85ca8777b1c0.
