# HERO SMASH ARENA — Campaign World & Arena Bible V2
**Rebuilt design target · 15 geographic regions · 75 individually authored arena experiences · no concept art**

## 1. Design mandate
V2 supersedes the previous written bible's arena mechanics. Its original geography, region names, stage names, stable IDs and route are preserved. The goal is 75 distinct tactical decisions, not 75 skins of the same five templates and not 75 separate combat engines. This is a planning document; no game changes, art generation, or new tests are claimed. The current private R8 prototype uses repeated mechanic families; the entries below specify future intended behavior, never evidence of implementation.

The original approved world painting remains byte-for-byte unchanged (1672 × 941, SHA-256 18b6f0364d5857775cabdcbc4814752f923fa0f763b2033562bc7036a46619a8). Do not replace landmarks with arena-themed icons or invent detached geography. Preserve 17 legacy training maps, original 15 campaign records, existing 75 stage IDs 18–92, player data and current combat engine. No new modes, paid power, hero stats, controls, rewards or unlock rules. Stage design must not require a player to own a particular hero. No new concept art requested.

## 2. Technical vocabulary and art language
- **Visual hierarchy** is prioritizing fighters, real platforms, hazards and then background so a phone player can read the fight instantly.
- **Parallax** moves layered foreground/midground/background at different speeds to imply depth while keeping the 2.5D fight readable.
- **Collision silhouette** is the visible platform outline corresponding exactly to what a fighter can touch or stand on.
- **Telegraphing** gives clear warning before a mechanic activates, using both shape and directional motion as well as color/audio.
- **Counterplay** means either fighter has a reliable response to the hazard or interaction.
- **State machine** is the shared simulation model of states such as ready, warning, active and cooldown; the visual and collision systems must follow the same real state.
- **Blockout** is the collision-accurate graybox made before final materials and effects; it is the first place to confirm spacing and movement feasibility.

A complete arena has its own skyline, geometry outline, materials, foreground theme, ambient motion and actionable tactical decision. Distinct does not mean more busy or harder. There are intentionally hazard-free spatial arenas whose special quality is their shape and combat decisions. A repeated underlying primitive is acceptable only where player agency, trigger, response and tactical outcome differ. Reject cosmetic substitutions: a pink wind push and a red wind push are the same problem.

## 3. World and local map navigation
World map → region map → one of that region's five stage pins → existing stage selection / rival / hero selection flow. Preserve geographic landmarks and travel continuity. Use separate UI overlays at normalized anchors (x,y, top-left origin); never bake text or progress into the art. Each close-up is a genuinely local geographical view with its own entry, 5 visibly different locations, and exit toward neighboring region. Place each stage preview in the environment represented by the actual arena, not alongside a generic tile. Show actual gameplay state, locked/ready/cleared, real rival and stage metadata. Phone pan/zoom or vertical framed scroll, tablet/laptop wider geography; readable safe area and hit targets without changing the game data.

### Regional tactical spine
Each region owns a different verb, not a repeated fifth-stage climax template.

| Region | Signature gameplay | Player learns |
|---|---|---|
| 01 Crown Meadow | Spacing and route fundamentals | Read attack reach and choose how to approach |
| 02 Rivergate March | Hydraulic routing | Control current direction, flow speed and pressure |
| 03 Verdant Highlands | Living terrain | Change routes through the forest itself |
| 04 Blossom Cascades | Ceremonial rhythm | Read chimes and festival rhythms |
| 05 Glacial Lake | Ice momentum | Brake, redirect and exploit momentum |
| 06 Frostpeak Range | Alpine elevation | Manage altitude, slope and shelter |
| 07 Skyreach Pass | Mountain engineering | Reverse or balance large physical mechanisms |
| 08 Sunspire Dunes | Sun and shade | Position relative to thermal exposure and sunlight |
| 09 Sandstone Ruins | Relic mechanisms | Solve accessible ancient route-control interactions while fighting |
| 10 Sapphire Oasis | Buoyancy and docking | Read load, waves and water-height alignment |
| 11 Ignis Volcano | Natural volcanic pressure | Predict vents, eruption and flood phases |
| 12 Ashen Forge | Industrial processes | Operate linked mechanical stages |
| 13 Ember Coast | Coastal cause and effect | Read surf, wake, erosion and structural integrity |
| 14 Skywatch Isles | Aerial routing | Manage recovery paths and airborne commitments |
| 15 Violet Citadel | Arcane state changes | Read and control magical topology, time and space |

# 4. Regional art and arena specifications

## 01 — Crown Meadow (0.260, 0.770)

**World:** Green foreground meadow and fortified blue-roof castle, fences and gentle stream. Bright royal gold and grass green (#DDB151, #78B54B); cream limestone, blue slate, warm morning sun. The castle is reassuring and grand, not an ominous fortress.
**Regional map:** Enter from low pasture at south; path crosses a ceremonial causeway, loops through terraced gardens, rises to the bell tower, follows the outer wall and ends in the keep's tournament courtyard. Include distant western wooden bridge as the exit to Rivergate.
**Arena language:** Carved sandstone arches, heraldic cloth, clean golden rim light, decorative crowds or pennants far behind the fight. The region teaches attack timing and elementary positioning, not punishing hazards.

**V2 gameplay identity:** Spacing and route fundamentals. The player learns to read attack reach and choose how to approach. Warm castle countryside teaches fighting first. Avoid compulsory hazards in the starter region; space, cover, height, choke, siege opening are distinct lessons.

### 18 · Royal Causeway — Measure the gap
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Royal blue-roof keep distant, ivory ceremonial bridge, two unequal-height stone piers and broad gold-lined central deck.
- **Signature interaction and decision:** Pure combat spacing: central straightaway favors ground exchanges, staggered flanks favor short aerial approach. Low stone returns on both sides. No hazard; first lesson is reading reach rather than learning a gimmick.

### 19 · Crown Gardens — Screen an approach
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Flower court with clipped hedges, red roses, fountain roundels and carved trellises. A broad main lane is divided by two recessed vertical screens.
- **Signature interaction and decision:** The light wooden trellises stop legal projectiles but not ordinary movement through their marked side openings; melee hits open a screen after visible cracks. Decide whether to approach behind cover or flank. Wide entrance route stays open. No launch pad.

### 20 · Bell Tower Crossing — Select a height
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Two bell towers with three fixed platforms offset across the vertical courtyard; gold bell hangs as enormous background landmark.
- **Signature interaction and decision:** No periodical lifts: opposing fixed stair flights create a high shortcut and a central low tunnel. Predict whether the rival will chase upward or intercept at the tunnel's exit. Each route has reachable landing shelves; bell itself has no collision.

### 21 · Gilded Ramparts — Hold a threshold
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Bright parapets and a drawgate, gold crenellations on both sides; two shallow alcoves face a narrow central doorway.
- **Signature interaction and decision:** The open doorway is the only short grounded route between the flanks, but both sides may jump across its low arch. Guard or bait a crossing without any forced wind. The alcoves give a retreat route, so guarding the choke never locks the opponent out.

### 22 · Knight's Trial — Breach or preserve
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Tournament keep with heraldic lion gates and red-white-gold banners. Two visibly hinged timber barricades sit outside the stable center.
- **Signature interaction and decision:** Hits break a local barricade once per stock, permanently opening a shortcut until reserve entry. Choose when to breach; the rival benefits from the same new route. Crack stages, break sound and exposed clean passage reflect actual collision. This is map topology, not crumbling footing.

## 02 — Rivergate March (0.160, 0.680)

**World:** The western bridge spans a blue river gorge below forested cliffs. Wet blue slate, turquoise water (#328CA5), green banks; silver foam.
**Regional map:** Follow the river from bridge mouth to floodgate, cross the ferry landing, climb beneath a cataract, and end at the upstream sluice keep. Trail ascends into woodland on the north bank toward Verdant.
**Arena language:** Timber wet with reflected water light, mossy slate, visible waterlines and directional foam. Currents and water machinery dictate paths.

**V2 gameplay identity:** Hydraulic routing. The player learns to control current direction, flow speed and pressure. Only water force acts in clearly marked channels. Player decisions are route steering and water control, not repeatedly hopping onto moving decks.

### 23 · Rivergate Steps — Drift through a ford
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Wet-blue slate shore, translucent turquoise shallows, smooth stepping stones and grassy river banks.
- **Signature interaction and decision:** Low shallow-water lane advects a grounded fighter horizontally; dry banks and arched bridge stay unaffected. Follow the current to accelerate a flank or step onto a dry rock to stop. Visible ripples encode force direction; swim-like visuals are purely cosmetic.

### 24 · Floodgate Terrace — Redirect a channel
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Floodgate terrace, two diverging spillways beneath broad stone lock walls, copper wheel at central fork.
- **Signature interaction and decision:** Attack the marked gate once ready to redirect current from one lower branch to the other; water visibly turns after warning. Predict the resulting approach route rather than ride a platform. Both stone upper banks are dry and reachable. Gate status is shared by both players.

### 25 · Ferry Crossing — Commit to the bend
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** River ferry moored against a curved U-shaped bay with one stone peninsula. Looming waterfall far behind.
- **Signature interaction and decision:** The ferry is a fixed floating island (not a cyclic elevator); its outer current lane is faster than inner eddy. Choose an early landing across fixed stepping rocks or circle behind through current; the inside eddy arrests drift. Continuous foam and static rescue piers.

### 26 · Cascade Gust — Cross the fall
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Two cliff balconies framed by a giant waterfall, visible recessed grotto below, water pouring through one narrow marked shaft.
- **Signature interaction and decision:** The waterfall acts as a vertical downward current only inside the water curtain. Use it deliberately to descend faster to the lower grotto and dodge a high rival, or bypass on rock stair. Dense white foam stays behind the silhouette; fall never spans the only recovery route.

### 27 · Sluice Bastion — Equalize pressure
- **Current prototype:** crumbling ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sluice bastion at a bifurcating dam, two stone basins with contrasting marked water levels, bridges above.
- **Signature interaction and decision:** Two accessible valves alter flow distribution: opening one raises current in that branch and lowers the other; shared pressure returns gradually to equilibrium. Opponents contest the useful channel while stationary spillway is neutral. Visual gauges and lockout prevent rapid toggling. Unlike 24, proportional flow, not binary redirection.

## 03 — Verdant Highlands (0.120, 0.560)

**World:** Broadleaf woods, emerald terraces and green cliffs above the river. Moss granite, fern green (#59A04D), chartreuse canopy shafts and earthy wood. 
**Regional map:** Climb fern ridge, enter canopy stair, cross interlocked roots, skirt flowering clearing, finish beneath ancestral briar-tree crown; north exit leads to pink waterfall terraces.
**Arena language:** Organic asymmetry with paired fair spawn distances, bark and roots create obvious walkable silhouettes. Living vegetation changes routes, not generic platforms in green.

**V2 gameplay identity:** Living terrain. The player learns to change routes through the forest itself. Terrain grows, bends, retracts and seeds sticky paths. Treat vegetation as organic topology, not decorative green springs.

### 28 · Fern Ridge — Thread the root gap
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Ancient oak ridge, mossed arch roots and a narrow under-root passage beneath a broad rock ledge.
- **Signature interaction and decision:** Choose a below-root grounded shortcut or exposed raised root bridge. The curved surface supports ordinary jumps; expect opponent to intercept either entrance. Fixed no-hazard geometry tests terrain reading, not the gate-holding duel from 21 because two paths overlap vertically.

### 29 · Canopy Stair — Ride a folding leaf
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Giant emerald leaves overlap along vertical trunk; each leaf visibly bends at a distinct attachment.
- **Signature interaction and decision:** Landing on one leaf tilts it toward the weighted end; jump before the tip reaches the low orientation, or use the lowered leaf to reach a side branch. Leaves do not bounce automatically. Fixed bark stair takes heavy heroes up.

### 30 · Rootway Bridge — Grow a bridge
- **Current prototype:** timed platforms; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Root-laced ravine with a golden sap node and visible dormant vine curled against trunk.
- **Signature interaction and decision:** Ordinary hit on sap node starts a vine growing along one of two branching rails chosen by approach side. Visible growth tip becomes solid behind it; the new connection holds until the stock changes. Rival can use it too. Two fixed climbing routes remain. Not a timed fading bridge.

### 31 · Pollen Gale — Plant a pollen patch
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sunlit pollen glade with luminous seed pods above a dark forest-floor clearing and broad dry log deck.
- **Signature interaction and decision:** A legal normal attack on one rooted pod scatters a clearly marked short-lived sticky pollen patch below it. Patch slows grounded traversal only within its edge; no damage, concealment or forced movement. Choose to seed a pursuit route or leave it clear for your own chase. Fixed elevated logs bypass each patch; pods recharge visibly.

### 32 · Briar Crown — Prune a route
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Briar crown at enormous tree, articulated hooked vines wrap around permanent wooden branch decks.
- **Signature interaction and decision:** Each vine knot hit retracts that specific thorn barrier while extending a sister barrier off the alternate flank. Shifting route topology is reversible during stock, not an irreversible break. Mark target/linked vine, 1.5s movement warning, broad trunk bypass always remains.

## 04 — Blossom Cascades (0.210, 0.420)

**World:** Pink trees over waterfall terraces, vivid rose (#D87BAA), ivory shrine stone, turquoise streams. Soft coral sunlight and distant mist.
**Regional map:** Petal path climbs along stacked falls to sakura arches, through blossom-carried gorge crossing and wind courtyard, then lantern shrine at top. Upper trail follows water source toward Glacial Lake.
**Arena language:** Graceful curves, paper lanterns, polished shrine decks, petals well behind fighter silhouette. Vertical water movement and ceremonial structures define the fight.

**V2 gameplay identity:** Ceremonial rhythm. The player learns to read chimes and festival rhythms. Shrine timing uses visible ritual signals; don't repeat the same global wind or crumbling ledges. Calm intentional movement punctuates bright pink scenery.

### 33 · Petal Steps — Read the staircase
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Five rose-stone terraces under pink cascading waterfalls, lantern-lined paths and cherry tree canopies.
- **Signature interaction and decision:** Alternating shallow and steep fixed platforms produce one downward combo route and one upward pursuit route. Choose to keep a rival on upper step or drop to intercept. No moving hazard; staircase has clear nearest safe recovery.

### 34 · Sakura Arches — Echo the bell
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Red lacquer shrine arches around a huge hanging bell, mirrored balconies and rope ties.
- **Signature interaction and decision:** Hitting the central bell sends a clearly traveling short sonic pulse along the main floor in both directions, with a brief harmless lift/spacing push, not damage. Anticipate ring or hop from permanent balconies. Bell strikes have cooldown; visible rings precede contact.

### 35 · Blossom Drift — Leap with the blossom
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Pink petal rafts float in a still shrine pool; one permanent arch crosses above.
- **Signature interaction and decision:** Rafts travel only when a fighter steps on the marked forward end; stepping off stops the raft gradually. Choose deliberate transport versus fixed arch. Not periodic tide or conveyor; loading a control spot drives travel. Petals trail direction, stone docks remain.

### 36 · Petal Downburst — Shelter under the canopy
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Flowering shrine courtyard below stacked falls, huge canopy petals drift from one visible tree.
- **Signature interaction and decision:** At visible intervals a petal curtain leaves one broad ground route and one elevated route sheltered. The falling petals lightly slow movement only while airborne inside the marked band, rather than launching down. Choose ground dash versus wait/jump through following calm. Covered stone walkway safe.

### 37 · Lantern Crown — Read the paired chimes
- **Current prototype:** crumbling ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Twin lantern shrines and a large central gate, two tall chime towers visible against the falls.
- **Signature interaction and decision:** A pair of chimes telegraphs which bridge leaf opens next; timing alternates by a readable pattern. Be on the fixed opposite terrace or time a leap before open. Gates are scheduled, no attacks can reverse them; safe lower shrine porch never changes.

## 05 — Glacial Lake (0.160, 0.290)

**World:** Bright ice-blue basin beneath northern peaks, sapphire ice (#57B5E6), crystal reflections, snowy banks and cave openings.
**Regional map:** Frozen shore quay linked to ice cliff stair, floe crossing, wind-scoured basin and fractured lake center. North path reaches mountain snowline.
**Arena language:** Transparent-looking ice must remain opaque enough to distinguish solid platforms. Snow grip zones use rough pale texture; slick ice is polished blue. Avoid white-on-white fighter silhouettes.

**V2 gameplay identity:** Ice momentum. The player learns to brake, redirect and exploit momentum. Lake's distinctive polished and rough ice surfaces make momentum part of outplaying the rival. Rolling sphere and fracture use direct impact, not generic hazard timers.

### 38 · Frozen Quay — Slide and brake
- **Current prototype:** slippery footing; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Ice-blue frozen quay with broad shiny strip alongside bright textured snow patches.
- **Signature interaction and decision:** Surface friction varies exactly with visible material: long sliding acceleration lane then short snow braking patch. Players choose slide-through or plant a stop for attacks; fixed deck wide enough to learn. No falling ice.

### 39 · Ice Shelf Ladder — Cling to rough ice
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Layered blue ice cave, icy polished rounded ledges interleaved with white rough snow shelves.
- **Signature interaction and decision:** A polished sloped ledge redirects landing momentum sideways; rough ledges retain normal braking. Route alternates between grippy and slick. The choice is landing angle and momentum cancellation, not automatic upward spring. Wide rough lower platform always available.

### 40 · Drift Floes — Couple the floes
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Two large separated icy slabs outlined in pale frost, buoy ropes showing the safe docking limits.
- **Signature interaction and decision:** A clear landing impulse nudges one lightweight horizontally floating floe toward or away from a neighboring slab, aligning or separating the walkable seam. Decide which side to land from to couple the crossing; contact alignment is visibly exact and bounded. Fixed rock shore both sides remain accessible. No tilt, automatic tide or scheduled ferry.

### 41 · Glasswind Basin — Bank the ice sphere
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Glass-blue basin with an enormous translucent rolling sphere and exposed luminous core, snow shelves at two sides.
- **Signature interaction and decision:** Strike the sphere's marked core while valid to reverse its path; bank it off the marked stone bumper to create predictable lane pressure. Visible projected route updates after each hit, bounded impulse and cooldown. Upper ledges safe; no generic crosswind.

### 42 · Lake Shatter — Score the fracture
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Star-shaped frozen lake with pale stone center and a drawn network of crack seams outside it.
- **Signature interaction and decision:** Legal heavy impact on a marked seam splits a nonessential ice edge once per stock, opening an alternate lower return rather than collapsing random tiles. Choose which seam to open; do not force fragile ice below player feet. Fracture spreads with warning, fixed rock core safe.

## 06 — Frostpeak Range (0.200, 0.170)

**World:** High white summit with dramatic blue-gray shadows and jagged rock. Slate (#697B99), snowy white, cold mint, copper mountaineer hardware.
**Regional map:** Snowline fort to zigzag cliff stair, traverse avalanche chute, cross exposed high pass, summit at frozen crown. Ridge east transitions to Skyreach.
**Arena language:** Steep terrain, exposed high altitude, angular ridges and wind direction. Prioritize silhouettes, not constant snowfall.

**V2 gameplay identity:** Alpine elevation. The player learns to manage altitude, slope and shelter. Summit geometry rewards vertical path planning and exposure decisions. Snow-slide and cornice are local threats, not icy copies of lake arenas.

### 43 · Snowline Fort — Control the descent
- **Current prototype:** slippery footing; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Snowline lodge with steep rough-snow and smooth iced ramps, mountains and copper roof beyond.
- **Signature interaction and decision:** Choose between steep downhill speed and deliberate short level landing. Steep slope accelerates downhill only, rough uphill stair brakes; use downhill momentum for chase but risk overshooting. Different from 38's flat friction runway: slope gravity creates directional choice.

### 44 · Summit Stair — Switchback pursuit
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Hewn alpine shelf staircase, staggered switchbacks under huge rock wall with distant peak.
- **Signature interaction and decision:** Fixed high/low intersecting stair routes have different travel lengths; anticipate rival's summit path and intercept where both switchbacks converge. Short jumps for slow heroes. No hazard, no timed objects, focus on choosing pursuit path under elevation.

### 45 · Avalanche Traverse — Shelter from a slide
- **Current prototype:** crumbling ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Narrow avalanche chute between rock pillars and snowy refuge caves.
- **Signature interaction and decision:** A visible downhill snow slide advances in one exterior lane with rumble and snow fractures 2s ahead. It displaces fighters along the chute, bounded; choose refuge behind a rock pillar or jump across front. Does not lower platform integrity or change friction.

### 46 · Whiteout Pass — Navigate lee pockets
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** High mountain saddle with large alternating stone windbreaks, white snow outside and warm sheltered hollows.
- **Signature interaction and decision:** One sustained predictable wind vector applies above the exposed pass, not periodic gusts; each windbreak creates a permanent refuge with shape-coded boundary. Fight in wind to extend recovery travel or remain sheltered. Visibility maintained; no whiteout overlay.

### 47 · Peak Breaker — Drop a cornice
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Summit shrine framed by colossal overhanging ice cornice and permanent stepped stone galleries.
- **Signature interaction and decision:** Hitting marked cornice support causes one hanging snow lump to detach after cracks and fall onto a nonessential ramp, creating a new temporary low obstacle. Foreshadow landing with shadow and sound; both galleries stay. This changes cover, not terrain fracture under feet.

## 07 — Skyreach Pass (0.300, 0.240)

**World:** Rocky saddle between snowy peaks and golden desert, wind-worn pale stone (#9B9990), slate, warm ochre; visible cloud gaps.
**Regional map:** Ascending stone stair, eagle lookout, cliff-side cable ferry, fortified wind gate, suspended shrine over descent into dunes.
**Arena language:** Exposed mountain engineering: cable paths, rescue hooks, counterweights and visible mechanisms. Distinct from icy mountain friction.

**V2 gameplay identity:** Mountain engineering. The player learns to reverse or balance large physical mechanisms. Cable, sail and pivot systems make players contest control of crossing, unlike automatic mountain hazards. At least one fixed safe route exists.

### 48 · Cloud Stair — Take the saddle shortcut
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Dry high saddle between snow and desert, wind-worn stone and warm horizon; natural rock arch above route.
- **Signature interaction and decision:** Fixed cliff saddle routes diverge: wide sheltered tunnel below, steep exposed diagonal shortcut above. Decide whether to race ahead along short route or approach protected from projectiles through tunnel. Gentle steps, two low returns.

### 49 · Eagle Eyrie — Catch a rising draft
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Rocky eagle outlook with feathers drifting in a single vertical thermal funnel, anchored stone ledges.
- **Signature interaction and decision:** Once airborne, enter a visually marked thermal column for gradual upward acceleration only while in it. Leave by steering laterally; fixed zigzag cliff stairs for grounded fighters. Not a landing bounce, and no global movement buff. Turns recovery into directional navigation.

### 50 · Sky Ferries — Stop a carriage
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Cliff railway/cable shuttle over canyon, mechanical brake, visible teeth and pulleys at two solid tower platforms.
- **Signature interaction and decision:** Strike the brake when ready to halt the moving middle carriage briefly at its actual position. Choose whether to preserve a crossing or strand it off-center; signal braking and return to motion. Both towers have static return paths; not a linear route you directly control by standing.

### 51 · Crosswind Gate — Trim a sail
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Fortified wind gate with huge canvas sails hinged above two lanes and permanent stone corridor below.
- **Signature interaction and decision:** One accessible latch changes sail angle, visibly redirecting one local wind vector to favor either high approach or low approach. Don't amplify hero stats; counter direction by taking enclosed corridor. Wind flags show exact orientation. Different from fixed lee-pocket map 46.

### 52 · Suspended Sanctum — Balance the blade
- **Current prototype:** timed platforms; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Monumental sword walkway suspended around crimson pivot between two pale mountain towers.
- **Signature interaction and decision:** Standing and shifting position on opposite sides torques the blade; angle changes slowly and symmetrically, letting a fighter raise their own escape edge or lower rival's approach. Fixed tower ledges always reachable. Distinct from floe 40: shared beam spanning the central combat gap with opposed leverage, not one small platform rotation.

## 08 — Sunspire Dunes (0.390, 0.235)

**World:** Northern golden pyramids and desert ridges, sunlit amber (#D6A24F), sandstone, bronze, bright sky. Hard shadows and heat shimmer only in background.
**Regional map:** Caravan approach, dune towers, moving sand corridors, wind gate, pyramid crown. Path continues south into old columns and archaeological ruins.
**Arena language:** Sculpted dunes, sun disks, monumental geometric stone shade, light and shadow as meaningful surfaces. Not merely orange terrain.

**V2 gameplay identity:** Sun and shade. The player learns to position relative to thermal exposure and sunlight. Visible real shadows and marked rays define safe and exposed paths. Use heat sparingly; not ordinary wind with orange particles.

### 53 · Sunlit Terrace — Choose sun or shade
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Bright golden terrace under sandstone awning with dark carved reliefs and amber sand outside.
- **Signature interaction and decision:** A sunlit ground band builds a visible heat exposure meter only while occupied; shade immediately stops/reduces exposure. On reaching threshold, bounded local spacing impulse (no mandatory damage), with advance warning. Choose quick crossing or shaded fight. Vast shaded platform remains.

### 54 · Dune Towers — Shadow climb
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Tall obelisks and pyramidal stair towers cast clearly shaped safe shadows onto ledges.
- **Signature interaction and decision:** Fixed tiered platforms form two complementary ways to stay in shade as solar exposure shifts gradually by time. Jump from tower shadow to tower shadow, or use low sheltered passage; shade path marked independently of graphics quality. Focus on planning an above-ground route, not flat heat endurance.

### 55 · Sandstone Shift — Unearth a wall
- **Current prototype:** timed platforms; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Buried courtyard with distinct sand ripples surrounding a half-exposed golden slab and stable surrounding stone walkway.
- **Signature interaction and decision:** The marked sand patch slowly sinks when occupied continuously, exposing a stone vertical wall usable as cover, not changing footing. Choose to stay and unveil cover or abandon position. Sand texture visibly settles; broad fixed alternate lane remains.

### 56 · Sirocco Gate — Trace the shelter
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sirocco colonnade with modular arch awnings and wind-blown sand, bright sun beyond.
- **Signature interaction and decision:** Predictable moving beam of sunlight sweeps along a marked lower corridor as a distant arch shadow shifts. Travel just behind it or climb to permanently shaded upper shelf. Unlike 53 meter, sweep itself offers short announced pressure on contact; no cumulative exposure or moving platforms.

### 57 · Sunspire Crown — Reflect the ray
- **Current prototype:** crumbling ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Pyramid crown and massive stone sun disk, two bronze reflective panels on a large stable royal terrace.
- **Signature interaction and decision:** Attack a reachable mirror to choose among preset beam paths; narrow ray appears after amber preview and affects only marked exposed lane. Redirect toward rival's route or create safe path for yourself. Shadows are solid architectural shelters; beam never blankets exit.

## 09 — Sandstone Ruins (0.440, 0.405)

**World:** Weathered columns and collapsed temples among lower dunes, ochre (#B78950), turquoise inlays, bronze patina, dark buried chambers.
**Regional map:** Relic causeway, obelisk approach, buried lift, sealed dust chamber, scarab tribunal. Descend to lagoon through ruined aqueduct.
**Arena language:** Ancient mechanisms responding to normal hits, clear glyph and moving stone. Unlike Sunspire's solar theme, gameplay is archaeological machinery and access.

**V2 gameplay identity:** Relic mechanisms. The player learns to solve accessible ancient route-control interactions while fighting. Physical glyphs, doors, counterweights and pivots obey readable states. No puzzle UI, new input, or required hidden combination.

### 58 · Relic Causeway — Navigate fallen relics
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Weathered sandstone columns, toppled obelisk over central ramp and ancient turquoise inlays.
- **Signature interaction and decision:** Fixed relic geometry forms a low sloping crossing beneath an overhead arch. Decide whether to use the protected short route or exposed high ledge to gain angle. No control props; establish the archaeology region through deliberate composition.

### 59 · Obelisk Steps — Align the glyphs
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sunken obelisk chamber with two large glyph plates and a segmented stone stair, white dust and golden relief.
- **Signature interaction and decision:** Stepping on plate sets local glyph state; reaching matching plate activates a separate short gate latch shared by both fighters. Visible glyph pair and countdown. Choose to complete circuit or intercept rival, never need a new button. Permanent side steps.

### 60 · Ancient Lift — Call the counterweight
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Deep shafts with huge counterweighted stone elevator and stone approach landings.
- **Signature interaction and decision:** Strike elevator request crystal from a station to call elevator to that specific level when free, rather than halt it mid-route. Indicator shows pending destination and lock. Choose to request then intercept or use carved emergency stairs. Deck keeps actual speed/docking.

### 61 · Dust Chamber — Open the wrong door
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Ancient sealed dust chamber, two marked stone doors sharing a mechanical linkage, ornate scarab lock.
- **Signature interaction and decision:** Striking one door's glyph opens it while closing the other after visible hinge warning. Rivals can choose/use either opened shortcut; permanent route bypasses both. Not foliage cover: doors alter passage connectivity; no sudden crush.

### 62 · Scarab Tribunal — Aim the flipper
- **Current prototype:** destructible crystals; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Giant golden scarab walled chamber, two turquoise pivot gems, carved ramps and a central stable altar.
- **Signature interaction and decision:** Legal hit activates one directional stone flipper, with clear launch arc and short charge; choose angle via which pivot you strike before jumping onto it, or pressure rival to mis-time. Cooldown and maximum impulse, fixed ramps, no hazard randomness.

## 10 — Sapphire Oasis (0.500, 0.640)

**World:** Bright circular lagoon, turquoise shoreline, palms, warm sandstone and sailing ship. Teal (#169EAE), sapphire blue, jade greenery, bronze dock fixtures.
**Regional map:** Lagoon terrace, palm canopy, waterwheel crossing, open oasis shore, fountain vault below a stone temple. Exit around east desert edge heads toward active volcano.
**Arena language:** Sunlit palm reflections and blue-green water. Floatation, tide, waterwheel routing distinguish it from upstream river current.

**V2 gameplay identity:** Buoyancy and docking. The player learns to read load, waves and water-height alignment. Floating platforms and rope structures respond differently to weight and tide. Water flow is not the main tactical mechanic as in Rivergate.

### 63 · Lagoon Terrace — Read buoyancy
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Turquoise lagoon promenade with stone piers, lotus clusters and a single lightweight floating pontoon.
- **Signature interaction and decision:** Pontoon settles slowly under sustained occupancy then returns when unloaded; ride lower to reach a low pier or leave to restore high access. It remains horizontal; different from beam/floe rotation. High stone promenade always stable.

### 64 · Palm Canopy — Cross a rope span
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Palm island canopies, taut rope nets over a serene reflecting pool and natural branch decks.
- **Signature interaction and decision:** A suspended rope span sags visibly under one or both bodies, changing reachable under-span ledges. Jump from rigid palm trunk or descend by sagging rope; predictable limits. No rebound or flipper launch.

### 65 · Waterwheel Crossing — Catch the waterwheel
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Great wooden wheel turning at lagoon aqueduct, radial walkable spokes and two fixed jetties.
- **Signature interaction and decision:** Wheel rotation carries occupied spoke through a short vertical arc. Choose entry spoke and release moment; don't control wheel direction. Discs and radial spokes clearly identify rideable surfaces; static stone ladder. Unlike forge conveyor's lateral belt and machine switch.

### 66 · Oasis Wind — Unfurl a crossing
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sunlit moored ship with sails and ropes alongside an oasis stone canopy.
- **Signature interaction and decision:** A reachable rope winch toggles sail between furled and taut positions; taut sail forms a clearly inclined traversable surface at its actual slope. Choose to unfold shortcut or retract to deny approach; fixed stairs. Does not push air or create a gust.

### 67 · Fountain Vault — Dock at the tide
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Turquoise shrine with serene central fountain and steps above marked waterlines.
- **Signature interaction and decision:** Deck remains floating with periodic tide and docks with distinct fixed shelves at high versus low levels. No player valve; choose current waterline route and predict next docking. Both outer stone balconies remain. Unlike 63 load-driven buoyancy, external shared height cycle.

## 11 — Ignis Volcano (0.565, 0.247)

**World:** Central erupting volcano, smokestack plume, fissures, obsidian slopes. Charcoal (#302D35), incandescent orange (#FF792D), scarlet lava channels; dramatic orange rim illumination.
**Regional map:** Follow outer basalt rim, climb rock shelves, cross magma lift, trace active lava channel, end at crater's glowing heart. Southeast ridge leads to forge. Keep actual lava below walkable platforms.
**Arena language:** Natural volcanic pressure and lava heat, black stone cooled surfaces. Use orange for live danger and pale cooled edges for safe footing.

**V2 gameplay identity:** Natural volcanic pressure. The player learns to predict vents, eruption and flood phases. Visible pressure builds toward local eruptions or changing lava level. Players don't operate industrial machinery here.

### 68 · Basalt Rim — Choose cooled stone
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Vast orange crater, cooled basalt rim, narrow glowing cracks far below solid dark center.
- **Signature interaction and decision:** Static exposed basalt pockets offer shorter approaches, broad higher cool ledges favor safe recovery. Clear safe gray rim versus live orange fissure only applies bounded contact hazard on marked isolated flank tiles. No rising lava or changing floor.

### 69 · Cinder Ladders — Ride the fumarole
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Showers of cinders behind tall cooled columns with a visible vent plume under one ledge.
- **Signature interaction and decision:** Only a short announced natural fumarole blast produces an optional upward impulse when standing near its opening; wait for steam pressure to max then jump into rise. Fixed stepped rock route. Unlike continuous thermal 49, discrete timed vertical impulse.

### 70 · Magma Lift — Watch a magma plug
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** A red pressure channel below massive basalt plug platform wedged between caldera walls.
- **Signature interaction and decision:** Plug rises only when magma pressure reaches threshold, then drops after pressure releases, gently tilting once docked. Predict upcoming low-to-high transition, use fixed outcrops if not ready. It follows natural periodic pressure, not hero activation or tide.

### 71 · Lava Ascent — Climb before the surge
- **Current prototype:** rising magma; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Deep lava ascent inside volcano with tall dark platforms and a bright horizontal danger-waterline.
- **Signature interaction and decision:** Natural lava surface rises and falls in scheduled pulses, removing the usefulness of lower paths until recede. Warning gauge and hot glow show rise ahead; normal jump routes for smallest jump profile. It is an advancing environmental deadline, not a valve.

### 72 · Crater Crown — Read the fissure sequence
- **Current prototype:** breakable ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Crater crown broad stable ring, five visible vent cracks along peripheral slopes.
- **Signature interaction and decision:** Natural hot fissures activate in ordered sequence with 1.5s warnings, producing small localized area pressure and leaving safe cool gaps. Choose next refuge in sequence; neither player controls vent timing. Different from 69 one optional lift and 71 flood level.

## 12 — Ashen Forge (0.680, 0.460)

**World:** Lower dark volcanic cone and industrial mountain mining spine. Black forged metal (#41414B), furnace copper (#E08344), purple-red ore glow.
**Regional map:** Foundry entrance, anvil terraces, suspended chain works, furnace spill channel, great crucible. Path exits down east ridge to volcanic coast.
**Arena language:** Engineered machines, chains, belts, ore and hot metal; mechanics player-controllable where possible. No copy of Ignis natural volcano.

**V2 gameplay identity:** Industrial processes. The player learns to operate linked mechanical stages. Machine direction, press windows, drain and crucible sequences give deliberate control choices. Do not duplicate Ignis's naturally timed eruption.

### 73 · Foundry Gate — Ride the belt
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Forged iron floor, furnace mouth distant, toothed conveyor lane and visible idle maintenance deck.
- **Signature interaction and decision:** A surface belt moves grounded fighters only while on it; choose direction with or against current for chase or braking, step off to stop. Belt is a deliberate machine distinct from water current 23: physical moving footing with discrete start/stop light; no flow elsewhere.

### 74 · Anvil Stair — Time the press
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Anvil stair flanked by enormous descending forge press with a guarded low corridor.
- **Signature interaction and decision:** Press lowers into a clearly marked nonessential passage and then retracts; route alternates open/blocked. Choose to take low shortcut during open window or climb fixed iron steps. Never crush fighters; warning and clear exit. Not lift or spring.

### 75 · Chain Conveyor — Reverse production
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Long chain conveyor above molten foundry, chain-driven ore crates move horizontally past service landings.
- **Signature interaction and decision:** Central legal switch reverses cargo belt direction after visible deceleration/re-acceleration. Choose to bring crate cover or moving foothold to your side; horizontal cargo routing, not holding one single carriage or circular wheel. Fixed catwalk remains.

### 76 · Furnace Spill — Operate the drain
- **Current prototype:** rising magma; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Furnace spill basin below high iron catwalk, copper valve and lava relief pipe visible.
- **Signature interaction and decision:** Strike the accessible valve to lower furnace spill level for a bounded relief window; choose to keep lower path accessible or move high. Gauge, visibly flowing drainage and cooldown. Distinct from automatic 71 environmental flood deadline.

### 77 · Forgemaster's Crucible — Sequence the crucible
- **Current prototype:** destructible crystals; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Huge industrial crucible with two independent marked controls: tilt handle and latch, fixed black-iron deck.
- **Signature interaction and decision:** First legal hit primes tilt, second releases a visible pouring arc into isolated lane after warning; control order is shared and rival can contest second action. Contrast with one-step flipper or mirror; a two-part process with timed cancel and lockout. Stable platform never changes.

## 13 — Ember Coast (0.650, 0.650)

**World:** Sea-facing dark basalt coast where lava meets surf, glowing fissures and steam. Black rock (#383B45), warm copper cracks, teal sea foam.
**Regional map:** Enter quay from forge road, climb cliffs, ferry across rocky bay, skirt ash-blown shore, finish at obsidian dock. Sea route to distant tower island.
**Arena language:** Wave timing, load-sensitive cooled lava, spray silhouettes and collapsing coastal material. Avoid rendering opaque steam in play space.

**V2 gameplay identity:** Coastal cause and effect. The player learns to read surf, wake, erosion and structural integrity. Waves trigger delayed effects or open routes; brittle rock responds to actual use. Lava is background contrast, not a second volcano.

### 78 · Ember Quay — Race the retreating surf
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sea-facing black basalt quay, iron mooring and foamy shore outlined against orange sunset.
- **Signature interaction and decision:** Surf advances along only one low strip then withdraws, providing a short dry crossing window. Choose late dash after retreat or jump from permanent deck. No lava flow or conveyor: waves alternate access, not fighter speed.

### 79 · Cliff Steps — Climb the basalt columns
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Hexagonal stacked coastal basalt pillars, blue-green sea foam and far steam plumes.
- **Signature interaction and decision:** Fixed column heights create multiple tiny landings with a wide neutral shelf; choose a chain of small stepping jumps versus one long elevated jump. Recovery routes accessible to heavy heroes with short hop. No wind or grip-changing ice.

### 80 · Cinder Ferry — Meet the ferry wake
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Two sea cliffs and small ferry leaving wake, sturdy pier rings and permanent rescue rock shelves.
- **Signature interaction and decision:** Ferry's wake rocks one nearby floating bridge section for a bounded interval after passage; choose to wait for wake to settle or leap from stable pier. Unlike 50 controlling ferry, vessel is scenery driving a delayed physical aftereffect; stable path remains.

### 81 · Ashgust Shore — Cross behind the wave
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Wave-carved basalt arch, wide dry platform and sea geyser rising on impact with incoming foam.
- **Signature interaction and decision:** Predictable wave strikes arch then triggers short one-sided steam pulse after visibly approaching foam. Anticipate delayed cause and effect, shelter behind arch; no continuously applied wind. Use existing jump to cross behind wave. Audio and visual cues persist at low VFX.

### 82 · Obsidian Dock — Spread the load
- **Current prototype:** crumbling ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Obsidian shipyard and cooled glossy crust, each nonessential tile has visible integrity cracks.
- **Signature interaction and decision:** Repeated landings on a tile build cumulative strain; occupancy and timing, not attack seams, determine brittle collapse. Choose to distribute landings, bait rival into fragile route or use bolted gangway. Fixed dock and rescue ledges always safe. Different from one-hit seam fracture 42.

## 14 — Skywatch Isles (0.930, 0.530)

**World:** Detached eastern tower island, waterfall into cloud/sea and ships; smaller floating islands above. Pale aether stone (#CED9E4), emerald grass, deep blue/violet sky.
**Regional map:** Ferry landing, ascent into floating island stairs, skywatch shuttle route, ring of gale towers, vanishing high causeway beside final tower. Aerial crossing continues toward upper-right fortress.
**Arena language:** Floating stone and airborne transport, dramatic negative space with safe side landings. Long vertical backgrounds cannot alter camera stability.

**V2 gameplay identity:** Aerial routing. The player learns to manage recovery paths and airborne commitments. Sky routes make release timing and trajectory the central decision. Island compositions include stable refuge for every fighter.

### 83 · Isle Landing — Land on the island
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Pale stone tower island, bright green lawn, waterfall into clouds and blue skyline. Fixed deck tapers to two rescue shelves.
- **Signature interaction and decision:** Pure recovery geography: stable broad deck with recessed lower ledge on one side and high return ramp on the other, equal distance spawn. Choose different return path based on launch angle. No vehicle or spring, practice air positioning.

### 84 · Aether Stair — Link the lift rings
- **Current prototype:** spring decks; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Small floating ivory islands connected visually by two arcane wind rings, violet sky beyond.
- **Signature interaction and decision:** Entering one ring carries fighter toward its marked paired elevation only while inside current column; exit early for midpoint island or ride fully. Not a short floor impulse; route commits through connected airborne lanes. Fixed staircase of islands provides slower fallback.

### 85 · Skywatch Shuttle — Swing with the cargo
- **Current prototype:** moving ledges; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Sky convoy anchored between island piers, suspended cargo hook swinging on a long curved arc, visible trajectory.
- **Signature interaction and decision:** Use normal jump while within genuine rescue hook range to grab and jump to release along arc; one occupant, visible status. Decide to take moving rescue or fixed lower landing. Unlike ferry rides, no walkable moving deck: temporary controlled aerial rescue only.

### 86 · Gale Circuit — Choose a wind circuit exit
- **Current prototype:** crosswinds; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Circular network of three cloud towers connected by airy directional channels, rotating vane signaling active outlet.
- **Signature interaction and decision:** An airborne player entering circuit is carried slowly around a visible curved route; jump/steer out at one of two marked exits. Decide when to exit for safety or intercept; permanent lower rock route. Distinct from straight thermal and simple gust pressure.

### 87 · Vanishing Causeway — Read the light path
- **Current prototype:** timed platforms; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Lantern pylons between two vast floating island ledges, translucent aether walkway fragments below star-lit sky.
- **Signature interaction and decision:** Walkway lights travel across alternating segment sequence; visible upcoming solid segments create a moving sequence of safe footholds. Players time several short jumps to match route, not one broad fade. Fixed lower island chain provides bypass.

## 15 — Violet Citadel (0.850, 0.220)

**World:** Upper-right immense gothic fortress above luminous purple storm and detached rocks. Midnight violet (#2C204E), electric lilac (#AE66FF), black obsidian and antique gold. Strongest drama in final region.
**Regional map:** Enter via fortress gate from Skywatch air bridge, climb arcane spires, approach astronomical eclipse hall, cross enchanted closing ward, reach throne beyond final crown pin. Region's final silhouette echoes the original world fortress.
**Arena language:** Magical geometry and time/state distortions, readable violet/white/gold forms; players and damage effects must be brighter than dark architecture. No false controls or random lethal magic.

**V2 gameplay identity:** Arcane state changes. The player learns to read and control magical topology, time and space. Precise visible magical states create the final test. Gates, solid phases, and ward links differ in agency and destination; do not add arbitrary stun or pay advantages.

### 88 · Citadel Gate — Approach the ward
- **Current prototype:** balanced lanes; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Black obsidian gothic entrance framed by violet portals, crown banners and gold edges.
- **Signature interaction and decision:** Mirror-image static gate layout has two elevated attack lanes and a short central ground lane, with lower arch recovery. Learn enemy range and approach angle; choose direct duel or side-lane ambush, no stage hazard. Portal decorative only.

### 89 · Arcane Spires — Transpose between spires
- **Current prototype:** vertical route; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Twin violet towers and paired rune gate with luminous destination mark on opposite balcony.
- **Signature interaction and decision:** Jump intentionally next to active gate to transfer across the marked short route; visible exit preview and cooldown. Choose to take quick teleport or wait/continue stairs; never teleport on accidental contact. Both routes and exit are accessible.

### 90 · Eclipse Steps — Time the eclipse hand
- **Current prototype:** timed platforms; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Huge astronomical clock, rotating gold hand and obsidian balconies; violet eclipse far behind.
- **Signature interaction and decision:** One rotating clock hand alternates solid/intangible on readable fixed clock phase. It turns ghost-dotted before fade, fixed lower and upper platforms safe. Decide whether to stay for a favorable launch angle or jump off before the phase changes. Different from 87 multi-segment route timing.

### 91 · Closing Ward — Play the narrowing ring
- **Current prototype:** closing boundaries; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Royal corridor with purple-and-gold ward fields and broad permanent citadel floor.
- **Signature interaction and decision:** Ward boundaries contract a marked band slowly over time; move away from edges early or contest central space. Predict exact future limit; never instantly delete fighters or remove the only return path. Pause/reset on reserve entry. No new hazard damage layer; use visible existing zone semantics only if proven safe.

### 92 · Throne of Twilight — Choose the final bridge
- **Current prototype:** destructible crystals; proposed V2 design below replaces or refines this—not implemented.
- **Visual composition:** Grand violet throne, double eclipse halo and two giant ward crystals on symmetric platforms.
- **Signature interaction and decision:** Hitting one crystal charges a bridge link to a specific opposite deck; hitting the other cancels/reroutes it before materialization after a visible countdown. Once solid, route stays for that stock. Rival can contest the route choice, not pay for advantage. Fixed royal deck and rescue platforms. Finale is shared spell-network control, not a random hazard stack.


# 5. Anti-repetition design review

These are the most likely look-alike mechanics; do not ship them if they converge during testing.

| Similar primitive | Deliberately different play |
|---|---|
| Route blockers | 19 projectile screening; 22 irreversible stock-level breach; 32 mutually linked organic barriers; 61 two reversible linked glyph doors; 74 scheduled press window. Different trigger, lifetime and consequence. |
| Controlled crossings | 30 construct a vine by approach; 35 move a raft by standing on control spot; 40 couple floes via landing impulse; 50 brake at current position; 60 call elevator to destination; 66 unfurl a sail surface; 92 contest an unbuilt connection. |
| Rotating/tilting structures | 29 load-induced leaf tip; 52 opposed torque on the main beam; 65 choose release angle from continuous wheel; 90 rotating clock hand additionally loses solidity. |
| Momentum and airflow | 23 water flow in low channel; 38 flat slippery footing; 43 slope descent; 46 persistent wind lee; 49 gradual vertical thermal; 51 directional sail choice; 69 intermittent vent impulse; 86 curved air route with exits. All must feel different to control. |
| Changing water and heat levels | 24 binary current diversion; 27 hydraulic balance; 63 load-dependent settling; 67 shared external tide; 71 automatic lava rise; 76 player-drained molten gutter. Distinct state owner and tactical timing. |
| Threatening breakage | 42 attack seam deliberately opens a route; 47 hit support to drop temporary cover onto a separate ramp; 82 cumulative landing strain removes a brittle tile. No identical timed platform crumble. |
| Timed access | 37 chimes alternate specific gate leaf, 56 sweep shade along corridor, 78 surf reveals lower strip, 87 sequential solid sections, 90 one moving hand changes phase, 91 predictable closing boundary. Each has different geometry, pacing and response. |
| Static arenas | 18 spacing lane; 20 vertical staircase/tunnel; 21 choke bypass; 28 root underpass; 33 waterfall stair pursuit; 44 intercept switchbacks; 48 protected vs exposed shortcut; 58 slope/arch angle; 68 cool-corridor spacing; 79 short-jump column chain; 83 launch-angle return; 88 mirrored lanes. No forced gimmick, distinct layouts and skills. Static can be an excellent fight, not filler. |

The signatures are 75 distinct documented decisions, **not** a claim of 75 proven unique runtime experiences. Distinction must survive playtesting. If two stages are indistinguishable when their textures are stripped away, revise geometry, interaction or win-relevant decisions. If an experienced fighter and a beginner both reduce two stages to the same tactic, revise the weaker one. Never add a gimmick just to satisfy a count.

## 6. Engineering interface, not 75 engines
Reuse the current RingStage/RingMotion/RingEngine and actual shared combat data. Do not reset the stage registry/legacy route. Add only audited configuration and necessary reusable environmental behaviors, resolving feasibility first. Suggested primitive groups: geometry/static routes; material friction/slope; bounded force volumes; rigid moving or hinged platform; attack/contact-triggered state; break/construct connectivity; environmental pressure/level; time/solidity; bounded rescue/transfer; readable zone exposure. Each stage composes at most one dominant interaction plus passive terrain. The same simulation state drives collision, AI planning, and art; no invisible hitboxes. Preserve actual existing movement profiles, mages' triple jump and hero overrides, no new input buttons. If the engine lacks reliable support, prototype that primitive separately before adding art or data.

Initial timing targets at 60 Hz: 90–120 frames (1.5–2s) for major warnings; use safe bounded impulses, test cooldowns and deterministic transitions in source and actual Studio. Exact magnitudes and map gaps must be derived from measured slow/heavy and agile/ranged/mage abilities, not invented from art. Keep at least one fixed accessible refuge, two viable returns, fair simultaneous access, no untelegraphed instant KO, no infinite aerial abuse, no physics change during stock swap without valid state reset. Easy bot decision quality should not use secret route/phase knowledge denied to players. Never stack five hazards merely because this is a region finale.

## 7. Render and asset briefs
- Region map: panorama/page is the same landscape as world crop, showing the exact five destinations in travel order. No generic backdrop, no fake stage card or reward metadata.
- Arena: separate background plate, midground architecture, true foreground surface material plus prop/environment effects. Real platforms match the engine geometry and stage's final layout; avoid painting fake traversable ledges. Use readable contrast, depth, lighting, shape and selective accents; unique landmark composition, not same stage tinted 75 colors.
- Stage image: crop actual authored environment or a clearly labeled preproduction layout for asset review. Do not market a concept screenshot as gameplay.
- Existing approved art assets may be reused when correspondence is exact. Preserve version history; no asset generation or uploads performed for this document.
- At phone size, players and real travel edges are the brightest readable elements; no opaque haze over action, constant full-screen flashes, decorative damage-looking effects, or tiny mechanic text. Laptop/tablet should retain identical gameplay with more room for detail.

## 8. Production gates and QA
Pilot one region (Crown Meadow) first for spatial variety and accessibility, then validate a mechanic-rich sample (Rivergate 24, Glacial Lake 41, Sunspire 57, Violet Citadel 90). This reduces the risk of implementing five repeated stage archetypes before proving differentiated play. Continue 15 geographical batches only once the pilot meets its acceptance gates.

For every stage, capture: source stage ID, true geometry, dominant decision, trigger, visible cue, state transition, counterplay, fixed recovery, bot behavior, native performance, paired comparison versus similar stages. Verify reach for actual 7 movement archetypes and all 51 configurations; preserve controls and source stats. Test both players including least favorable movement and recovery routes. Compare in native laptop, tablet and phone, and log device grades separately with proof. Unverified device = NT, not 10/10. Investigate low-end memory, load time, physics synchronization, and clear collision/texture agreement.

10/10 threshold: original-world continuity; distinctly recognizable thumbnail at phone scale; purposeful not distracting mechanic; fair repeatable tactical choice; accurate and immediate response; no repeated decision compared to its closest stage; stable recovery; actual native gameplay evidence. Operationally allow no batch to pass purely from written plans, offline renders or configuration checks. Reuse engine primitives where sensible but require visual review and real play.

## 9. Source and status
- Original geographic anchors and route: Hero Smash Arena – ORIGINAL World Geography 15 Region Blueprint.md.
- Current stage keys and original authored definitions: Hero Smash Arena – 75 Regional Arena Blueprints.html.
- V1 World and 75 Arena Art Direction Bible retained as a prior record.
- R8 private source-checkpoint SHA-256 a14bff9c5ea0b553962abc23893dd7cacb250660394996a786fd150426f30a42. V2 is proposed design direction only. All 15 region and 75 stage identifiers retained.
