# Mastery finish timing | Criterion 20

Apply mastery.patch to ArenaProgress.luau in d093393e. Before SHA-256 is 5ada0fd2d9120697c704eaa4d92477016cf1a8f5c750954bf33a2ff971e3c4ad. After is bfdf913bcd67656f2f7deb74ac088d06db297f24572145ea8e88d8208f8c67d7. Patch digest is abee20669c4c64b986ef24d25ee7be79a861d1f1cb4ec07e0bae937ea3f9c2f6. Reverse this one diff to restore prior behavior. The optional registry-test.patch updates two expected millisecond values in qa/registry.luau. Copy boundary.luau into qa/ and run node qa/run.mjs boundary with the earlier harness.

Vesper on map 89 completed the actual three jumps with the third at ticks 89, 90, 91, 92 and 93. The first four incorrectly shared a 1500 ms Platinum result. At 91 and 92 the corrected result is Gold at 1517 and 1533 ms. Tick 90 remains Platinum. The 125-tick Argent starter completion now reports a 2083 ms best, Platinum, zero XP and one save callback. Display seconds stay rounded. The server compares the verified finish tick against the original cutoffs and writes the nearest millisecond only for a new best. Saved medals and faster historical times stand. Older quantized records may retain up to 33 ms of rounding advantage. No retrospective edits.

The 4,896 synthetic settlement checks cover five ticks around each timed medal boundary and six damage inputs per survival goal. Wrong medals fell from 1,836 to 0 and wrong millisecond values from 3,672 to 0. These are deliberate edge cases, not a production error rate. Simulated persistence, duplicate callback and old receipt checks passed.

| Actual engine inputs at 60 Hz | Cleared | Platinum pace or damage |
| --- | ---: | ---: |
| Traversal | 34/34 | 34 |
| Targets | 46/51 | 46 |
| Combo | 48/51 | 46 |
| Survival | 51/51 | 35 |
| Ringout including nemesis | 74/102 | 65 |
| Triple jump | 17/17 | 17 |
| Signature including 48 retained confirmations | 51/51 | 51 |
| Total | 321/357 | 294 |

Used the private checkpoint's production RingSessions and RingEngine with ordinary inputs and the earlier pinned terrain fixture. Trials used a 600-tick first attempt for combat and navigation, a 1000-tick alternate input attempt on misses, full survival limits and 140 ticks for triple jumps. Argent Crossing cleared at tick 101 after two distinct down presses on the upper deck. No trial settings or engine objectives changed. Platinum pace is computed from simulated finish ticks or damage. This was not 321 native profile saves.

The 36 unconfirmed keys below need stronger player routes or native attempts. No blocked goal was established. Verify native input timing, UI rounding and ordered store values on a private build.

vesper_ringout, h00p_rival, hamg_rival, e00a_focus, u008_rival, h00s_rival, uc07_rival, ec29_chain, hc08_rival, hc06_focus, hc06_rival, uc13_rival, uc09_focus, o009_rival, edem_chain, h00u_rival, oc26_rival, ec01_rival, e00c_rival, ec11_focus, ec11_rival, u005_rival, oc35_rival, hc23_rival, e00b_rival, uc31_rival, ec36_rival, ec14_focus, ec14_chain, hc22_rival, ec02_rival, hc33_rival, ulic_launch, ulic_rival, uc28_rival, oc32_rival
