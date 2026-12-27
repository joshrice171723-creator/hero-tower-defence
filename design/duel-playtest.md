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
