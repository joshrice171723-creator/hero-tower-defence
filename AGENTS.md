# Hero Tower Defence interface rules

Use the in-match Tower Defence HUD as the visual reference for all new or revised game windows. The old Duel draft is not a style reference.
Read live/src/StarterPlayer/StarterPlayerScripts/Crown.luau and FrostUI.luau. Reuse Crown.team, Crown.frame, Crown.key and Crown.portrait where applicable. Maintain shared UI code in build inputs so regeneration preserves it.
Use a common shell for related windows. Keep the title, close control, focus and button behavior consistent. Use the speaker's matching PortraitData art for NPC conversations. Show available heroes first in selection windows. Keep abilities separate from equipment.
Block unintended clicks behind modal windows. Restore controls on close. Inventory in battle must never pause damage. Test desktop and touch layouts. Verify at player zoom in Studio before marking complete.
Show one example for review before migrating other screens. Concept art is a proposal.
See outputs/Dialogue-concept.png for the proposed NPC dialogue and trio picker.
Joshua likes the visual direction only. Do not copy the concept layout. Preserve the actual game workflow and controls.
