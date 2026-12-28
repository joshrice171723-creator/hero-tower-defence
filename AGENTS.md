# Hero Tower Defence interface rules

All new and revised modals must follow the Winged Amethyst design in outputs/WingedDesk.png. See the Screens section in Design System Studio. Use Crown.wingedSheet from work/winged.lua. Preserve the faceted silver corners, centered gold wings and purple crystals, navy field, sapphire and violet controls, and silver X. Extend straight edges to fit content. Keep the ornaments proportional. Use live labels and real controls. Verify legibility, contrast, clipping and input at desktop and touch sizes. Keep a functional fallback if the texture cannot load. Use work/gateui.lua and work/preset.py as examples. Keep the existing in-match HUD for permanent gameplay controls. The old Duel draft is not a style reference.
Read live/src/StarterPlayer/StarterPlayerScripts/Crown.luau and FrostUI.luau. Reuse Crown.team, Crown.frame, Crown.key and Crown.portrait where applicable. Maintain shared UI code in build inputs so regeneration preserves it.
Use a common shell for related windows. Keep the title, close control, focus and button behavior consistent. Use the speaker's matching PortraitData art for NPC conversations. Show available heroes first in selection windows. Keep abilities separate from equipment.
Keep the lobby visible around modal frames with subtle dimming. Provide one clear exit. Hide unrelated Leave controls in editors. Block unintended clicks behind modal windows. Restore controls on close. Inventory in battle must never pause damage. Test desktop and touch layouts. Verify at player zoom in Studio before marking complete.
Show one example for review before migrating other screens. Concept art is a proposal.
See outputs/Dialogue-concept.png for the proposed NPC dialogue and trio picker.
Joshua likes the visual direction only. Do not copy the concept layout. Preserve the actual game workflow and controls.
For stall menus, open the choices immediately. Skip greetings, dialogue prompts and attendant names. The Hero Duel panel uses the illustrated archer, a single Hero Duel heading, and live Casual, Ranked and Loadouts labels. Use outputs/ArcherDesk.png only for the archer illustration.

## Duel Presets visual standard

Use outputs/Royal.png as the approved Hero Shop reference. Compare the actual Studio view in design/presets.jpg. Maintain work/royal.lua, work/plate.lua, the left, right, sun and moon .zst texture files in work and work/extras.py. Keep other modals in the same visual family. Use gold icon navigation, understated category filters, scenic squad plaques, numbered shield badges, ivory serif text, a midnight field and painted castle footer. Use directional silver bevel highlights, contact shadows and local gold bloom on the active slot. Match that badge on the chosen hero. Keep the lobby visible around the perimeter. Show one exit. Do not add a Remove button to the roster. Bind all changing values and choices to game state.

For visual review, ask an independent grader to compare matching Studio and reference views at player zoom. Score shadows, lighting, background, typography, framing, color and interaction cues. Record discrepancies. Use painted illustrations from outputs/SunCards.png and outputs/MoonCards.png for Free heroes. Check the alpha mask at all four corners and both gems. Test empty and full squads, tier changes, swaps, faction changes, shop navigation and smaller screens. Keep the approved reference separate from captures.

## Delegation

For each new implementation request, the lead delegates a defined part to a low-effort GPT-6.3 Astra agent at standard speed. The lead stays available for conversation, coordinates scopes, integrates, tests and reports. Reuse the current owner for related adjustments. Workers do not delegate. Respect requests to pause, work alone or avoid a specific resource. If a worker cannot run, tell Joshua.

## Resource decisions and DEV builds

Read [Resource decisions](docs/workflow/RESOURCE-DECISIONS.md) before adding a package, changing an art pipeline or handing off a DEV build.
Work from a named private checkpoint in an isolated branch. Keep the existing duel gate. Run the additional Rojo check for DEV artifacts.
Keep gameplay, data and HUD migrations on hold as listed. Preserve the Roblox VFX Studio and Blender FBX/PBR workflows.
Report a decision, evidence, rollback and outstanding Studio checks. Never infer native acceptance from offline results.
