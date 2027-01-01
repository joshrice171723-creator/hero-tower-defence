# Muse private native takes

This is a disposable Studio recording patch only. Never merge it into a release. It changes only SeriesHost on the server checkpoint d093393e after the mastery timing fix. Check the actual integrated host before applying. Expected input SHA-256 bdb68aa4febc44d61a552846865dc2c7e576b99d339758b0a03f4bbebcd3d566. Patched SHA-256 0d06736fb8ceea79efb67e6b3d91dc615a066f4811bde06af2f5e1e000c0800b. The 60 Hz test used the supplied baseline engine, offline service stubs and the existing scenario and mastery paths.

1. Duplicate the forthcoming combined private build for an unpublished PlaceId 0 Studio test. Apply studio-only.patch once to the flat SeriesHost.luau source with patch --fuzz=0 -p1. If the host changed, merge only those hunks in the recording copy. Leave production RingSessions, RingEngine, UI, assets and deployment settings unchanged. Keep MarketingMoveBatch off.
2. In Edit mode set Workspace string attribute MuseLaunch to an exact launch from routes.json. For example, use workspace:SetAttribute("MuseLaunch","hsa:v1:HERO_MASTERY:HERO_MASTERY_A") in the Studio command bar. Start a fresh Play Solo session for each take. The existing five AUTO routes use the server demo. The sixth uses normal argent_quake with directional movement and Q from the private driver. The ordinary capture=true guard for mastery stays closed. No direct hit, HP, position, timer, result or award edits.
3. Record only the clean 16:9 or 9:16 native viewport, starting before Play. Note UTC Unix milliseconds of the recording's first frame. Keep recording until at least 10 seconds after SETTLED. Give no gameplay input during the take. Collect the matching Studio server log. Confirm the result and the real first unlock on a fresh HERO_UNLOCK session. Stop Play and discard this recording copy afterward.
4. With Python 3, ffmpeg and ffprobe, from this directory run the dry run below. Supply --take GUID from the HSA_TAKE markers if the log contains multiple attempts. Use a new output folder and append --write only after checking the displayed times. Do not use optimized Python because assertions enforce the input checks.

    python export.py studio.log viewport.mp4 RECORD_START_UNIX_MS clean-take

The exporter uses the original clock-marker workflow and filenames, strips audio, preserves normal speed, emits two native frame PNGs, one MP4 and a take receipt per run. Short takes include genuine lead-in and result screens. Long takes show the final portion and may omit earlier rivals. Review both images and the clip manually for loading screens, correct orientation, layout and visual quality. Do not ship any clip with a misleading native headline. ONE_VS_THREE is three successive rivals, not simultaneous multiplayer. No 2v2 or simultaneous 1v3 claim. No new paid asset IDs.

| Route | Stage | Actual fight seconds | Planned cut seconds |
| --- | --- | ---: | ---: |
| RINGOUT | 2 Falling Sanctum | 3.40 | 15.25 |
| HERO_UNLOCK | 2 Falling Sanctum | 9.37 | 16.68 |
| LAVA_SURVIVAL | 71 Lava Ascent | 30.00 | 29.70 |
| ONE_VS_THREE | 18 Royal Causeway | 33.93 | 29.70 |
| TIME_TRIAL | 62 Scarab Tribunal | 2.62 | 15.25 |
| HERO_MASTERY | 19 Crown Gardens | 2.08 | 15.25 |

All six produced objective success at zero XP. The unlock fixture awarded Glass Magus in a fresh in-memory profile. The relay consumed three stocks and Quake Step earned Platinum. The exporter plan accepted six actual offline event sequences and rejected 12 missing-settlement or rejected variants. No native media was created. The rehearsal used a 6-second pre-roll assumption for planning, not a recording clock. Native duration and shot quality are unverified.

Sources recovered from Library include Muse scenario manifest libfile_6c9e5d8102e08191b8aaa21897385eaa, Watch Moves clip_batch.py and cue workflow libfile_008a897adf6c8191a5e0da1e1620976c and marketing source libfile_ee89a6c83f048191aa6db03b2f838411. The retrieved files contained no finished scenario video. The separate verified Watch Moves batch remains available for hero cutaways. Do not mix its test scripts into this session.
