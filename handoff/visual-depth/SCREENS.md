# Hero Smash Arena · 20-view visual receipt

**First native checks** — 03 phone route crop, 04 phone region labels, 09 tablet pack density, 16 phone copy and 19 phone move readability. UI owner retains responsive fit, fog and chest behavior. [Matched before / after](screens/pair.jpg) · [optional source patch](screens.patch)

**Offline only.** Full Luau views rendered with the UI owner's local QA fixture, approved local art and mocked accounts. Computer / tablet / phone at 1509×706 / 818×1121 / 389×704. Scores out of 10 reflect hierarchy, contrast, material, art and density after the patch. One decimal indicates judgment, not measurement. All 20 need Studio verification. The two original World Map screenshots informed 04 only. No current native captures or device timings. Mock font metrics, atlas fallbacks, alias art and fixture states can differ from production.

Each sheet reads left to right by device and top to bottom by row. Home lobby and shelf share the first frame per the agreed Vivid Plus design list. The second frame tests the More overlay. [01–04](screens/prism0.jpg) · [05–08](screens/prism1.jpg) · [09–12](screens/prism2.jpg) · [13–16](screens/prism3.jpg) · [17–20](screens/prism4.jpg)

| Design view | C / T / P | Evidence and decision |
|---|---|---|
| 01 Home lobby + More | 8.4/7.7/7.6 | Gold crest and painted actions lead. Cooler raised More panel helps against banners. Tablet tools are tiny and phone utilities squeeze the crest. |
| 02 Home hero shelf | 8.3/7.4/7.7 | Three real starter portraits and colored stat bars read well. Retain distinct blue lock silhouettes. Five tablet slots compress names and phone bars are hairline. |
| 03 Regional Map | 8.1/7.6/6.4 | Region-lit inspection panel and gold active portrait hold focus. Enlarged fallback softens terrain. Phone top node is cut by the viewport. Keep panning with owner. |
| 04 World Map | 8.1/7.6/6.8 | Restored sapphire and violet bands, region reflection and sculpted XP. Continue remains dominant. Tiny tablet detail and overlapping phone captions need native review. |
| 05 Hero Select | 8.3/7.6/7.9 | Gold Fight, real team faces and red rival strip establish order. Preserve team colors. Tablet roster shrinks under stats and phone rival labels crowd the center. |
| 06 VS overlay | 8.6/8.0/7.8 | Warm/cool team lighting and dimensional VS read clearly. Preserve unknown rivals. Tablet and phone lose scenery to the stacked countdown strip. |
| 07 Victory | 8.1/7.7/7.8 | Violet rays and gilded reveal work. Unlock and winner compete on computer. Tablet actions sit far below stats. Phone emphasizes the new hero instead. |
| 08 Defeat | 8.0/7.4/7.6 | Cool architecture and dim portrait leave Retry brightest. Keep restrained. Tablet has empty vertical space and phone advice presses against actions. |
| 09 Shop | 7.7/6.7/7.2 | Darker pack-title shade separates type from scenery. Four tall tablet columns compress price and ownership. Phone offer grid dominates. Retain existing emblems and locks. |
| 10 Collection | 8.2/7.3/7.8 | Sapphire class chips separate roles from illustrated faces. Green ownership stays distinct. Tablet stats and phone comparisons run small. Locked computer row feels heavy. |
| 11 Matchmaking | 8.3/7.7/7.6 | Metallic clock and crossed swords anchor portraits. Preserve mystery marks. Waiting slots repeat, tablet clock loses scale and phone reserve names are tight. |
| 12 Daily | 8.0/7.8/7.2 | Gilded purse and orange/violet milestone contrast work. Seven tablet cells compress quantities. Phone shows streak first and leaves quests on another page. |
| 13 Chest receipt | 8.5/8.3/8.5 | Blue-gold chest, rays and reward form a clear sequence. Wide negative space and tablet gap above Done remain. Only header finish touched. Static opened state only. |
| 14 Tutorial | 8.0/8.1/7.6 | Jump arc and bright target read against painted landscape. Retain instructional key colors. Medallions simplify posture and phone loses descriptive tabs. |
| 15 Settings | 7.5/7.8/7.0 | Mint switches and gold rails stand apart. Computer navigation feels detached. Tablet stacks controls densely. Phone has excess space around a single panel. |
| 16 Patch Notes | 8.0/7.8/7.0 | Stronger phone shade protects copy over terrain. Large empty margins persist. Computer lower cards compete and tablet key art crops tightly. |
| 17 Solo Modes | 7.9/8.0/7.4 | Mastery portrait and amber action distinguish playable content. Preserve preview labels. Duplicate scenery and oversized padlock compete on computer. Phone requirements are small. |
| 18 Loading | 8.2/8.0/7.8 | Clock tower, crest and luminous progress line already cohere. Keep calm margins. Tablet status is small and phone tip wraps tightly. |
| 19 Move List modal | 8.3/7.6/7.0 | Banner Lord portrait, illustrated families and raised keys carry hierarchy. Heavy glyph gains depth. Tablet portrait recedes. Phone shows fewer rows with tiny input labels. |
| 20 Training | 8.3/8.0/7.6 | Selected painting stays dominant. Inactive tiles now start with dark enamel. Tablet thumbnails are dense and phone captions shrink under paired scenes. |

**Integration** — UI owner applies only [screens.patch](screens.patch) from the directory containing the current ArenaShell.luau. Its inlined Depth, Finish and BookArt already cover the first pass. Skip the earlier ArenaShell hooks. Existing custom result, VS, loading, queue and portrait materials remain where they already establish distinct hierarchy. No additional modules, art IDs, listeners or render loops. Reverse with `git apply -R screens.patch` on the same source.

**Checks** — Luau compile and patch dry run passed. Across 107 paired trees including supplemental states, 27,033 visible node records retained identical names, text, geometry, image references and ordering. Only background, gradient and stroke fields changed. No runtime edits to owner files. QA uses the existing fixture's config and art mappings. Studio must confirm actual image loading, scaled type, small controls, animation, frame cost and live result data.

```
UI owner qa/offline/prism snapshot SHA-256
ArenaShell   576bdc6a1578bca3a6c16aee4678819e8aa589c09ef77dc577d032431d36ddb4
SeriesClient 526c9cae80b51ab3872a69b2b3c053e11fac84a9fe3115485faa2d2635862b69
Patched shell 039b3e5ccd5c9dda10e923376634d97a145803e6b989065460ced82fc688b892
```
