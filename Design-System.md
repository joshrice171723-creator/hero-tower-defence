# Hero Tower Defence • Interface guide

[Project rules](AGENTS.md) · [Rojo project](live/default.project.json) · [Current HUD](live/src/StarterPlayer/StarterPlayerScripts/Hud.luau)

## Current game components

The in-match Tower Defence HUD sets the style. In Roblox Studio, open Explorer → StarterPlayer → StarterPlayerScripts to inspect these modules.

| Module | What to look for |
| --- | --- |
| [Crown](live/src/StarterPlayer/StarterPlayerScripts/Crown.luau) | Team colors, portrait borders, frames, keys, meters and timers |
| [FrostUI](live/src/StarterPlayer/StarterPlayerScripts/FrostUI.luau) | Panels, buttons, labels, gradients, scrolling lists and gems |
| [PortraitData](live/src/StarterPlayer/StarterPlayerScripts/PortraitData.luau) | Encoded portrait artwork. See the two examples below. |

### Attendant portraits

Comet Archer appears above Argent Knight.

![Existing game portraits](outputs/attendants.png)

## Proposed dialogue and trio selection

Joshua likes the visual direction. The layout does not fit gameplay. Use the artwork for style only. The shared window component still needs implementation. The existing Duel draft is outside the visual standard.

[Open full-size artwork](outputs/Dialogue-concept.png)

![Proposed dialogue and trio selection](outputs/Dialogue-concept.png)

## Review a new window

Check that the speaker matches the portrait. Confirm the primary action is clear. Check that clicks cannot pass through a modal. Verify that closing restores control. Review desktop and touch screens at normal player zoom.

