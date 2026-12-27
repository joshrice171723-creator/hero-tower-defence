# Hero Duel Studio playtest

Private Studio v03.37. Compare the arena before and after this pass at desktop player zoom. The bot positions differ between captures.

- [Original melee view](duel-before.jpg) and [wider melee view](duel-after.jpg)
- [Guard confirmation](duel-guard.jpg)
- [Original first person](mage-before.jpg) and [wider mage view](mage-after.jpg)
- [Archer after swap](duel-archer.jpg)

The test entered Casual 1v1 through the Hero Duel stall. The squad used Rift Slayer, Glass Magus and Comet Archer. The bot eliminated all three. Studio returned to the lobby.

The lobby uses 375 units per second at 16 units per stud. Duel now converts that base pace to its own scale. A 700 ms lateral input moved the camera 16.40625 studs. A 30-frame sample averaged 60.05 FPS. This short sample cannot establish sustained performance.

G raises a server-checked forward guard for 0.55 seconds. Cooldown is 3.5 seconds. C dashes. V changes the view for the current hero. F still picks up loot. Direction changes send immediately. The server still controls movement and damage.

Confirmed on desktop: the guard registered a block, the mage switched to first person and the archer returned to third person. Close combat can still obscure the target. Touch and network latency remain untested. No live ranked storage changes.
The [first result screen](result-before.jpg) lost the arena. The client now retains it through the countdown. The follow-up test returned to the lobby, but missed the countdown capture. Visual confirmation remains open.

## Close-range visibility follow-up

The Studio client joined Casual 1v1 through DuelEvent with the same three heroes. The [melee capture](duel-fade.jpg) shows Rift Slayer fading in front of Horn Warchief. The client checks sightlines from both camera and hero and changes only local transparency. The [defeat countdown](result-after.jpg) shows the arena at 12 seconds. Crossroads returned afterward.

Desktop visual review, subjective. Target visibility 7/10. The rival is visible, though overlapping armor still adds clutter. Result readability 8/10. The countdown is clear and the arena remains visible. No new ranked, touch or network tests.

## Melee feedback

[Previous close combat](duel-fade.jpg) and [new swing](duel-sweep.jpg) show different moments in Studio at the same desktop view. The blade edge is clear against dark armor. The small floor streaks compete with the HUD. Subjective swing readability 7/10.

The test used the Casual 1v1 remote with three heroes and scripted guard and attack inputs against the bot. It reached ended. The client received 42 melee cues, 66 contacts across both sides, four blocked events and at least one counter flag. Counts are events, not player damage totals. No changes to damage or cooldowns. The 1.55-second retaliation window is a feedback rule. The screen edge pulse respects Reduced Motion. The counter label, reduced-motion behavior and mobile performance still need visual checks.

## Touch controls

Studio desktop preview used a temporary 844 x 390 [phone frame](duel-phone-frame.jpg) and 1024 x 720 [tablet frame](duel-tablet-frame.jpg). The world and Leave button still use desktop bounds. These captures show the scaled interface, not a device emulator. The test override was removed.

A Casual 1v1 reached the result phase. Studio mouse clicks selected Low motion, switched to Glass Magus and Comet Archer, and changed the camera to 78 degrees. The swap countdown displayed 0.1. Subjective layout grades are 6/10 phone, 7/10 tablet. The phone console still wraps some health values and shows keyboard shortcuts. Touch-only thumbstick and sustained attack, simultaneous fingers and device safe areas require a physical device test.

Touch controls use preferred input at battle start. M toggles reduced motion on desktop. The system motion setting takes priority.
