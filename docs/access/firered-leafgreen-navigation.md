# FireRed and LeafGreen: navigation

Gen 3 differences for navigation (decisions 29 and 30). Gen 1 behaviour is
in `navigation.md`; Gen 3 screens and open questions are in
`firered-leafgreen.md`. FireRed only: LeafGreen is deferred, and the
adapter enables FireRed alone until a LeafGreen dump is checked.

## How it works

The shared navigation runs through a coordinator subclass, `nav/gen3/`,
and a third `WorldAdapter` entry: the Gen 2 pattern.

- **No world object, no stack.** One facade over the field singletons
  (runtime, field, player, collision, map, objects). The game is found
  through `CurrentGame` or the Gen 3 runtime, only once a session exists.
  "Free on the map" follows the gates of the game's own player update
  (help, HUD, field locks, scripts, step events, ferry, fishing), adapted
  from the old project's field-input classifier (decision 20). A warp is a
  transition; during a battle the top is a fixed battle marker, so auto-walk
  pauses and resumes. The coordinator is bound to the session (FireRed
  replaces `game.save` on every save). Options come from the game's own
  block (`game.options.firered`), never the root Red shares.
- **Map views** (`gen3/World.lua`) read collision, metatile behaviour,
  elevation (0 and 15 match anything, as in Pokémon Access), water,
  directional walls and active warps, cached per cell until the layout
  changes. Warps get a kind: door (entered moving up), exit mat, arrow or
  stair (fire only while pressed in their direction, so they can be walked
  across), escalator, hole, pad.
- **Labels never come from ROM addresses** (`gen3/Scripts.lua` reads what
  a script does, never runs it): item balls by their item; signs by role
  (Card Key Door, Secret Switch, Quiz Machine, Trash Can, Floor Panel, PC,
  Braille, Fossil Display, Records, Teleporter); people by their graphics,
  the rival's sheet by the rival's name; invisible objects and hidden items
  are not listed. Map names are the id without `FR_` ("RED's House 2F").
  Exit mats, arrows and stairs read "Continue <direction> to ...".
- **Routing:** ledges, Surf ("enter water", "exit water"), Cut trees and
  Rock Smash rocks (objects with what they need: "Cuttable Tree; Needs Cut
  and Cascade Badge"), Waterfall, forced chains for ice, spinners (until a
  stop tile), currents and moving floors; connection goals only at edge
  cells the game lets the player cross. A step onto ice that cannot slide
  is a plain step.
- **Item balls** block like any object (as in Gen 1 and Gen 2) and are gone
  once taken. Walking (policy 1) goes round one; only when there is no way
  round does policy 2 go through it: "Pick up Potion facing right, then
  move right"; auto-walk faces it and presses A, the pickup message pauses
  the walk and it resumes past the ball (a full bag stops it). A gift Poké
  Ball (no item-ball script) is never walked through.
- **Card key doors:** on the map the player is on, a door is closed while
  its cells are not floor. A planned floor's layout draws every door open
  (the floor's load script closes those whose own flag is unset), so there
  the door's own flag (the first its script checks) decides.
- **Journeys** (decision 25) use FireRed's own planner
  (`journeySearch`): one search over the cells of every map of the area
  (maps sharing the area key, plus the player's map), the same movement
  graph as a walked route, warps and connections as edges between maps.
  The shared planner ran a route search per transition and ran out of time
  on FireRed's many-warp floors. Walking first, then what the party can
  (policy 2, as auto-walk); when only a missing field move or the Card Key
  would open the way, the answer says so ("Needs Card Key"), as Gen 1 does
  on one map. Area target cells are worked out on the starting floor, so
  the final leg keeps only those inside the target floor (the shared
  planner does the same now).
- **Area floors:** each other floor of the area is a target ("Pokémon Tower 7F"); arriving on it by any way in
  is the arrival.
- **Journey legs that are not a walk** (only when walking and the party's
  field moves get nowhere, so a walkable journey never stops at a menu or
  drops through a floor):
  - *Elevators.* A floor panel's script names its floors (`setdynamicwarp`
    map group, number, landing), so a car is a set of edges from the panel
    to each floor. Auto-walk
    stops at the panel: "Arrived at the floor panel. Face up and take the
    elevator to B4F" (the floor menu stays the player's, as in Gen 1 and
    Gen 2, where a panel is only an object to walk to). Pressing auto-walk
    again after choosing goes out of the car and on. A panel that first
    checks a flag is gated by it, and the item is the one whose giving script
    sets that flag: "Needs Lift Key".
  - *Falling through thin ice* (Icefall Cave 1F). A floor whose resume script
    sets step callback 4 and whose frame script has `warphole` drops the
    player at the same x and y on that map; every thin ice cell with floor
    below is an edge. Auto-walk walks onto the ice, steps off and back on
    ("Stepping off the thin ice and back on, to fall through to ..."), and
    carries on from the floor below; guided navigation says how. Cracked ice
    is simply walked onto.
  - *Seagallop ferry:* not a leg, and none is needed. Journeys stay inside
    one area and each island is its own area, so no journey ever crosses the
    water. A ferry leg would only matter for a cross-area target, which the
    object list does not offer.
- **Planned floors read their load scripts** (`Scripts.loadState`,
  `World.loadedView`). The transition and load scripts are read, not run:
  flags, trainer flags and variables come from the save, with the script's own
  `setflag`, `setvar` and `addvar` on the side; `setmetatile` and
  `setmaplayoutindex` are collected and read on top of the layout's base
  cells (Silph Co. doors, Pokémon Mansion gates, Rocket Hideout's doors,
  Seafoam's calmed currents, through upstream's baked alternate layout). A
  script that reaches anything else (a special, `getplayerxy`) is unreadable:
  the floor stays as planned before and the journey re-plans on arrival.
- **Auto-walk and guided navigation agree.** A target on this map with no
  route here is walked as a journey through other maps, the order guided
  navigation uses (walk, field moves, other maps), and "Needs Surf" is said
  when only that would help. FireRed only (`Navigation.autoWalkJourneys`).
- **Map names on entry** are left to the game's own popup (spoken by screen
  speech) wherever it shows; navigation announces the others; M works
  everywhere. Q says "FireRed has no clock". H and Shift+H read the battle
  (`battle.md`).
- **Strength puzzles** (`gen3/PuzzleAssistance.lua`): boulders, switches
  (behaviour 0x20) and holes (0x66) from the map; a whole-floor plan
  (weighted search over pushes, estimated by push distances). The whole
  plan is kept and followed push by push while the boulders stand where it
  has them. A search longer than one request (0.3 seconds) carries on in
  slices of each frame (6 ms) on that floor; meanwhile switches say "still
  working out a boulder plan; ask again in a few seconds" and no push is
  offered. The Tanoby Key room (seven boulders, seven switches) is planned
  in about a second of search (30 to 32 pushes); it took six with the old
  estimate and a fresh search after every push.
- **Fixes shared with Gen 1 and 2:** auto-walk counts the battle marker as
  a battle; navigation rebinds by the adapter's identity; command gating
  and the camera option read each generation's own state.

Pokémon Access behaviour adopted (no code or text copied): the elevation
rule, water entry and exit steps, Strength switches as objects, the cue
beside a jumpable ledge, warps listed only when the game fires them.

## Verification (2026-11-01)

| Area | Level reached |
|---|---|
| Unit tests | `gen3_nav_test.lua` 142/142 (adds item balls, planned card key doors, journeys, the Tanoby room's plan across slices and followed to the end, renaming, load scripts, elevators, thin ice); `auto_walk_test.lua` 63/63 (stop legs, the thin ice steps, journeys to a target on this map); every access suite passes; old navigation suites unchanged (known gaps 12/13 and 71/92); Gen 2 cartridge test 35/35 on the Crystal cache. |
| Gaps run (`drivers/gen3_nav_gaps.lua`) | Journeys walked: Silph Co. 1F to the Card Key on 5F (planned in 0.04 s), 4F to 5F's Protein through a card key door (without the key: "Needs Card Key"), Rocket Hideout B2F to TM 49 on B4F; B4F's elevator-side Calcium: "No route". Mt. Moon 1F's Potion ball in the only way picked up and walked past. Shift+K and Shift+M through the naming screen, names kept and cleared. Icefall Cave B1F slide of 9 cells, 1F over thin ice; Seafoam B3F and B4F carried by currents (hide flags set by the harness); Pokémon Mansion 1F secret switch reached, pressed, gates changed, routes replanned. Two Island's Cape Brink waterfall climbed by auto-walk (Surf, then Waterfall). |
| Strength in the game (`drivers/gen3_nav_puzzle.lua`) | Tanoby Key room solved by walking and pushing as the hints said: "still working out" twice, then 32 pushes, all seven switches. Victory Road 1F and Seafoam 1F as before. |
| FireRed runs (identity `pocket-access-nav-firered`) | Bedroom to Pallet Town by auto-walk; guided navigation to Route 1 and Viridian with wild battles pausing and resuming the walk; Route 1 at 200X over four ledges (speed handed back after); Nugget Bridge, five trainers, "Resuming walk" after each; Surf from Pallet Town to Route 21 through the game's prompt; Rocket Hideout B2F by spinner chains; Silph Co. 5F card key door (the harness set the key's flag); Victory Road 1F switch from the hints alone, 19 pushes. |
| Label sweep (rerun after these changes) | 418 maps, 3787 labels, none bad; 1015 active warps; 18 dynamic warps (elevators, link rooms) read "Exit". Following only the hints, with plans searched in slices and kept: Victory Road 1F (19 pushes), 2F (25), 3F (33), the Tanoby Key room (32, all seven switches), Seafoam 1F (8, both boulders dropped), B1F to B3F. |
| Gen 1 and Gen 2 after the merge (lead) | Red auto-walk battle and elevators, Yellow follower (identical to baseline), Crystal `gen2_nav.lua`: all clean. |
| Gen 1 and Gen 2 after these changes | Rerun isolated: Red auto-walk battle (walk, wild battle, "Resuming walk"; the driver now uses the navigation module's controller handlers, since isolation makes the love callbacks no-ops and the walk never started), Red elevators (Celadon, Silph, Rocket Hideout), Yellow follower (Pallet and Viridian walks arrive, Pikachu listed and talked to; Cerulean's walk says "No route to Signpost 1", not compared with an earlier log; no Gen 1 routing code changed), Crystal `gen2_nav.lua`: clean. Shared code changed: one line exporting `requirementPhrase`. |
| FireRed drivers after these changes | `gen3_nav` 15/15 (rerun on merged main), `gen3_nav_more` 13/13 (door walk now starts from 5F's stairs, since the Card Key journey really arrives in the pad-only section), `gen3_nav_puzzle` 5/5 (level 100 party: a level-up prompt had stranded the harness in a battle; Victory Road 2F added, 25 pushes through its barrier), `gen3_nav_gaps` 38/38, `gen3_nav_sweep` 7/7 (on the floors as drawn, gates open, since it runs no switch scripts). |
| Quirks run in FireRed (`gen3_nav_gaps` H to K) | Rocket Hideout B2F to Calcium: "Needs Lift Key" without it; with the flag, a walk to the car's panel, "Face up and take the elevator to B4F", the menu by the harness, auto-walk again out of the car and to the item. Icefall Cave 1F from the entrance to a ladder reached only from below: onto the thin ice, off and back on, fell, carried on through B1F, arrived. Planned floors against loaded ones, cell by cell, 0 differing: Seafoam B3F and B4F (calm), Mansion 1F and 2F (switch on), 1F (off), Silph 5F (doors shut). Load scripts on the cartridge: 117 readable (19 change the floor in this state), 35 not: 2 `getplayerxy`, the rest specials (18 `ValidateSavedWonderCard`, 8 Trainer Tower, E-Reader, Vermilion's trash cans, Icefall's remembered cracks, others). Seafoam B3F: guided navigation and auto-walk agree on all 7 warps. |
| Heard by the owner | Not yet. |

Rock Tunnel 1F before Flash (`drivers/dark_maps.lua`, decision 37): 1 of 16
items listed, guided navigation and auto-walk refuse, the camera stops after
one cell. With the flash level set to 0 by the harness: all 16, routes work.
Not heard.

Flavor furniture is under Misc, not Objects or All (decision 36; Viridian's
Pokémon Center and Mart listed it, a Bookshelf and a Poster walked to, 0 in
All). Before that (decision 34), the sweep after hiding it
lists 3033 labels on 418 maps (754 fewer than the first sweep), none bad. The
PC, Town Map, Battle Records and Questionnaire stay, as do signs the map
places (16 Trash Cans, 6 Bookshelves, 2 Computers, 1 Painting, 1 TV). A still
reads this furniture. Not heard.

Auto-walk falling through thin ice when no other way exists is the
owner's choice (decision 33).

## Audit, 2026-11-03 (by script; not heard)

Whole-map audit (`gen3_nav_sweep`, 418 maps, 0 bad labels) plus new runs:

| Check | Result |
|---|---|
| Plain signs | 307 "Signpost N" down to 42, named "Sign: " and their first page, lines joined and cut at a word at 64 characters (first line only, 48 bytes, until 2026-11-19: most read mid-sentence; `Scripts.signLine`). Left: Game Corner machines, Cinnabar Gym, Ruby Path B4F, Dotted Hole and a few others, whose scripts load no text first |
| Merged exits | 49 pairs of warps to one map that are not side by side are now separate ("entrance 1 of 2"), as Tohjo Falls needed: Rock Tunnel, Power Plant, Mansion, Seafoam. 3 remain merged |
| Boulder floors (`gen3_boulders`) | Finished: Seafoam 1F (8 pushes), B1F (1), B2F (3), Victory Road 1F (19). Stopped by the harness in a battle menu, not by the walk: Seafoam B3F, Victory Road 2F. Not started: Victory Road 3F, no boulder within reach of the start cell. Tanoby Key: no boulder listed |
| Secret Switches (`gen3_switches`) | Mansion 3F Iron (1 flip), B1F TM 22 (2), TM 14 (1), Secret Key (3). 1F, from beside the door: "No switch opens a way", 3 flips, which can leave a switch flipped |
| Owner's save (Cerulean) | Routes and refusals read as expected on a copy |

Not run: anything by ear. The boulder and switch rows above are superseded by the next section.

## Story pass against Crystal, 2026-11-03 (by script, run in game; not heard)

The owner asked that nothing Crystal got be missing in FireRed. Teleports, party, flags, a Repel and the
Silph Scope come from the harness; every walk is one auto-walk from the list. Drivers: `gen3_story`
(parts A to E, N, M), `gen3_reach_sweep`, `gen3_dump`, plus the reruns named below.

| Crystal feature | FireRed | Evidence |
|---|---|---|
| Boulder auto-push | Passed | `gen3_boulders`: Seafoam 1F 8, B1F 1, B2F 3, B3F 1; Victory Road 1F 19, 2F 25, 3F 34; Tanoby Key 32 (all seven, the rumble line in the trace). Harness fix only: both earlier stops were its battle handling and its start cell |
| Hole filling | Passed | Seafoam floors above: boulders dropped, "all in place" |
| Secret switches | Fixed | Mansion 1F no longer ends at "No switch": goes to 3F's switch, flips it, drops, reaches B1F. Floor put back when nothing opens. `gen3_switches`: Carbos 5 flips, Protein 1, B1F warp 4, east exit 4, Iron 1, TM 22 2, TM 14 1, Secret Key 3 |
| Target blocked only by boulders (`planOpening`) | Fixed | Ported. Warden's House Rare Candy, Ruby Path B2F to B3F, Mt. Ember to Summit Path 1F, Ruin Valley Sun Stone, Full Restore, HP Up, Sevault Canyon King's Rock |
| Warps kept separate | Passed | Audit above; lists read again here (Silph 3F "entrance 1 of 2"). 3 pairs stay merged, not revisited |
| Signs named | Fixed | Plain "Signpost N": 42 to 0. Slot Machine, Braille, Vending Machine, Hidden Switch (Game Corner poster), Quiz Machine |
| Door and panel names in hideouts | Passed, one fixed | Card Key Door and Floor Panel listed; the Game Corner's poster was "Sign: Hey!"; Celadon's panel was listed twice, once on a wall no one can stand below |
| Routes across floors, Area floor entries | Fixed | Area had items only. Now 271 floor entries in 65 areas; being on the floor is the arrival. 241 of 278 planned from each area's first floor; the 37 refused are the Mt. Ember and League rooms behind story doors, buildings closed by people in a new game, unconnected tunnels, harness failures on Tanoby's water |
| Journeys through puzzle floors | Fixed; see below for 2F | Victory Road 2F to 3F by Area from the west side: floor solved, then walked on (this row's claim failed in `gen3_story` part C until 2026-11-04). Seafoam 1F to B4F, calm and with strong currents. Victory Road 2F to its Route 23 exit; Indigo Plateau not walked. A journey stopped by boulders opens them and plans again |
| Text boxes read | Passed in trace | `gen3_walkthrough` speech, plus trainers' lines and Pokémon Tower's text in `gen3_story`. Silent runs cannot show refused speech |

Story places, one walk each, all arrived: Game Corner Rocket, poster (Hidden Switch), stairs to the Hideout;
Hideout B1F to B4F by spinners; Silph 1F to 5F and 3F to 11F by pads with the Card Key; Pokémon Tower 1F to 7F
(Silph Scope, rival, Marowak); Mansion 1F to B1F; Saffron Gym to Sabrina (fixed), Viridian to Giovanni, Fuchsia
to Koga, Celadon to Erika, Cerulean to Misty, Pewter to Brock, Vermilion to Lt. Surge. Cinnabar: "No route to
Blaine" until the quiz gates open, which is the player's to do; walking to a Quiz Machine works. Sevii: every
listed target checked from the entrance on Mt. Ember, Icefall Cave, Rocket Warehouse, Lost Cave, Dotted Hole,
Pattern Bush, Altering Cave, Tanoby Key, Trainer Tower, Berry Forest. No full playthrough was run, and the
harness skips every scene between these places.

Bugs fixed and their causes:

- **Boulders with no switch or hole:** Gen 3's `boulderOpening` ignored its goals. `Puzzle.planOpening` searches
  pushes over the route graph with the boulders taken out, so ledges, Rock Smash and Surf count.
- **Puzzle end stopped the walk:** a target with no route ended at "all in place". It now walks on.
- **Saffron Gym:** "Cannot reach Sabrina". A pad lands on the same map, so the old leg's cell was asked for from
  the new room. The journey now plans again (`replanJourneyOffRoute`, set by FireRed only).
- **Mansion:** one flag, one switch a floor, and the way to the basement only from 3F. `remoteSwitch` supposes
  the flag flipped and plans from each switch, so a walk goes to the right floor first. Without it the Secret
  Key, which the story needs, was unreachable by one walk.
- **Quiet walks with an Area target selected** said "No route" and could leave the floor: fixed in `AutoWalk.start`.
- **Standing on the warp a walk wants** said "is here". It now presses or steps off and back (FireRed only).
- **Listed but unreachable (1936 listed, 151 with no cell any route enters, to 1876 and 78):** objects placed past
  the map's edge, connections no cell can cross, connections to a map with nothing on it, cable club doors behind
  the counter. The 78 left are behind boulders, gates or the Mansion's flag (walks above), two Dojo signs behind
  the gift balls, Saffron's empty map.
- **Island buildings:** a journey between two buildings of one island could not cross the town.

Vermilion Gym with the first lock already open (`gen3_surge`, `GEN3_SURGE_RESTART=1`): stopped after the lock
opened and asked again, 20 presses, arrived at Lt. Surge.

Regressions on the final code unless noted: `gen3_nav` 15/15, `gen3_nav_more` 13/13, `gen3_nav_gaps` 38/38,
`gen3_nav_puzzle` 5/5, `gen3_nav_sweep` 7/7, `npc_category`, `dark_maps` clean; unit suites pass (`gen3_nav_test`
167, `auto_walk_test` 63) except `gen2_menus_test` 121/122, whose fix is uncommitted on main. The last two small
fixes (target memory on another floor) came after the first of those runs; `gen3_switches` and `gen3_story` N ran on them.
The running sweep has no FireRed lane: its ROM folder holds no FireRed dump. These runs used the imported cache of
an earlier disposable profile. Gen 1 and Gen 2 drivers were not rerun here; shared code changes are listed in the branch.

## Vermilion Gym's trash cans (2026-11-03, by script; not heard)

Auto-walk to Lt. Surge, or anything else behind the door, with AUTO-WALK PUZZLES on, says "Searching for
switches to reach Lt. Surge" and presses cans until a route opens, then walks on. Any key stops it. The game
picks a first can, then a second next to it, and picks again after a wrong second can.

- **How it knows a press did something:** the tiles scripts have drawn on the floor changed
  (`Navigation:floorMarks`). The first lock and a reset change no collision, so `SwitchWalk`'s usual state won't do.
- **Order:** nearest to the last can that changed the floor, which puts the second can's neighbours first.
  Everything tried is forgotten at each change, because a reset re-rolls.
- **Facing:** the cans' script ends at once when the player faces up, so the cell below a can is never used.

`gen3_surge`, three runs on a fresh profile with a level 90 party: 26, 11 and 41 presses, about 2.4, 1.6 and 3.5
minutes of game time counting gym battles; each arrived at Lt. Surge. Every game line came through, such as "The
first electric lock opened!". Red, Blue, Yellow, Gold, Silver and Crystal do not have this.

## Victory Road 2F journey (2026-11-04, by script; not heard)

The owner: "Fix FireRed's Victory Road." Area to Victory Road 3F from 2F said "No route", on the merged code and on the FireRed branch
alone. The journey's plan sets boulders aside, so it found a leg to the warp at 3,3, but no walk to that warp existed yet, and
`AutoWalk.start` tried a floor's puzzle only when no leg was found at all. It now tries the puzzle in both cases.

`gen3_story` part C: 2F to 3F (the floor, then on), back to 2F, then to Route 23, all arrived; Seafoam 1F to B4F as before. No failures or
crashes afterwards in FireRed's `gen3_nav`, `gen3_nav_more`, `gen3_nav_gaps`, `gen3_nav_puzzle`, `gen3_boulders`, `gen3_switches`, `gen3_surge`;
Red's `gen1_puzzles`, `journeys`, `navigation`; Crystal's `gen2_nav`, `gen2_boulders`, `gen2_switches`, `gen2_editions`. Indigo Plateau not walked.

## Second Gen 3 polish pass (2026-11-19)

Shared with Hoenn; the account is in `ruby-sapphire-emerald-navigation.md`, "Second pass". What it means here:

- **The list broke routes from water.** Opening the object list on a water cell cached that cell as "not water", and
  the next route began "Use Surf". Fixed in `WorldSnapshot.mapProxy`; FireRed and LeafGreen were affected the same way.
- **Ways round.** Route 10's north half to Lavender's edge goes through Rock Tunnel as one auto-walk
  (`gen3_story` E: arrived; each dark floor stops it with "Too dark. Use Flash." and auto-walk pressed again carries
  on, five times in the run). Route 4's west half to Cerulean's edge through Mt. Moon: from a new game's flags the
  answer is "The way is through Mt. Moon 1F, blocked by someone further on" (B2F's Super Nerd stands in the corridor);
  not walked with him out of the way. The first version searched any map and led from Route 4 through Pewter,
  Diglett's Cave, Vermilion and the Underground Path to Cerulean: a way round now stays within the places this map's
  doors lead to.
- **A journey keeps its target** across floors whose list does not have it, as in Hoenn's Victory Road.
- **Guided navigation** says "Boulders in the way: use auto walk" and "Floor switches change this floor: use auto
  walk" where it said "Cannot reach yet".
- **Third pass (2026-11-19)**, shared with Hoenn (`ruby-sapphire-emerald-navigation.md`, "Third pass"):
  - the guided sweep's party call failed on FireRed (the Kanto harness takes its party spelt out), so every water
    edge was refused; with a party, and the changes below, 996 targets leave 8 bare refusals (43, then 29, before);
  - an edge crossed only by water said "No path" to a player without Surf: Pallet's south edge now says "Needs Surf
    and Soul Badge" (probed with a party that has neither);
  - who is in the way is named: Route 16 to Route 17 "Blocked by Snorlax"; Route 4 east "The way is through Mt. Moon
    1F, blocked by Fossil in Mt. Moon B2F";
  - Pokémon Mansion's refusals say "Switches change this floor: use auto walk";
  - trainers drawn with a plain sheet take their trainer class (Viridian Gym's two "Man").
  - regression after it: FireRed `gen3_nav` 16 checks, `gen3_nav_more` 13, `gen3_nav_gaps` 33, `gen3_nav_puzzle` 6,
    `gen3_boulders` and `gen3_switches` with no failure; LeafGreen `gen3_nav` 16, `gen3_nav_more`, `npc_category`.
    `gen3_story` on FireRed: parts A and B passed, then the harness stalled in a trainer battle at a level-up screen
    on Victory Road 2F and every walk after it failed for that reason (it did the same at Fuchsia Gym before this
    pass: the harness's battle presses do not get past that screen; not fixed). Run on their own, parts C, N, M
    and D have no failure: Seafoam to B4F, Victory Road 1F to 3F and out to Route 23, the Mansion to B1F, Mt. Ember's
    Fire Stone, the Sevii walks. Part E, run alone: Route 4 east is refused with "The way is through Mt. Moon 1F, blocked by Fossil in
    Mt. Moon B2F", and Route 10's north half reaches Lavender's edge through Rock Tunnel (five relights). In one
    run with C, N, M and D before it, E did not finish in 50 minutes and its output was lost (most likely the same
    level-up stall; not confirmed).
- **Left bare (8)** after the third pass; what became of them is in the fourth, below.
- **Fourth pass (2026-11-19)**, shared with Hoenn (`ruby-sapphire-emerald-navigation.md`, "Fourth pass"). Run in game
  by driver, silent, unless a line says otherwise:
  - **Route 5's Day Care from the south gate.** Route 5 is two strips that join only along Cerulean City's south
    edge. A target on the player's own map is now also searched for through the maps next door, over an edge and
    back (`Navigation:wayRoundNextDoor`: this map's neighbours only, no doors of theirs). From the Underground Path's
    door and from the south gate, one auto-walk each: "CERULEAN CITY | ROUTE 5 | Arrived at Route 5 Pokémon Day Care".
  - **Three Island Port to Dunsparce Tunnel's far door.** That door's side of the port is reached only through the
    tunnel, and the tunnel's own far door is not active in a new game's flags (the map is a short dead end until
    the story digs it through). It says "Not from here: this part is reached from Three Island Dunsparce Tunnel",
    which is true and does not say the tunnel is unfinished.
  - **Seafoam Islands and Route 20.** Route 20's halves and the cave's east and west sides join only across B3F and
    B4F. On a fresh profile with the hide flags a new game sets (66 to 71, 76, 77: the boulders' copies on the
    floors below), the planner finds no way through, with or without the boulders set aside, so nothing is walked.
    Guided navigation and auto-walk both say "The way is through Seafoam Islands, past its currents: push the
    boulders down the holes on each floor first" on Route 20 and "The way is past the currents below: push the
    boulders down the holes on each floor first" inside, while a boulder copy on B3F is still hidden; after that
    the plain "Not from here: this part is reached from ..." stands. With every hide flag clear (all boulders
    down, the harness's own state before this pass) the planner still joins neither half: whether the game does
    then was not established. Agent's wording, open to the owner.
  - An item ball chosen from the Area list says which way to face on arrival ("Face left and interact").
  - **Victory Road 2F's exit** (`gen3_story` C, "No route to Route 23 from here" at 3F 32,18, as agent harness
    reported). Probe `batch_fr7`, fresh profile: walked 1F to 2F, 2F to 3F, 3F back to 2F (arriving at 36,17), then
    2F to Route 23: arrived. Then 2F loaded afresh at 34,9 (the cell `gen3_story`'s walk back arrives at) and the same
    target: the journey is planned "past boulders" (boulders set aside) into 3F, the walk pushes 3F's boulders round
    the floor and stops at 32,18 with "No route to Route 23 from here". So it is the journey planning, not boulder
    state left by the walks before: with boulders set aside the planner sends the player through a 3F that the
    pushes cannot open from that side. Not fixed.
  - **Guided sweep, FireRed**: the after-run stalled in the Champion's room's battle (the harness), and 43 maps after it were not captured; rerun from there on: 611 asked, 0 refused, 0 bare. All 8 bare refusals of the third pass are in that part; the maps before it had none in the stalled run either.
  - **Regression after it** (each on a fresh profile): `gen3_nav` 15/15, `gen3_nav_more` 13/13, `gen3_nav_gaps` 32/32, `gen3_nav_puzzle` 5/5, no failure (two copies of the chain ran, one on a fresh profile; each log holds one run).

- **Harness pass (2026-11-19, run in game by driver, silent).** The harness's battle presses used upstream's
  auto-fight, which leaves the level-up window, the learn-a-move question and the forget list without input, so a
  trainer battle never ended after a level-up; `battleStep` now presses through them, declining a new move. Healing
  now restores HP, PP and status, also on the battle's copy of the party, and a stalled walk ends its battle before
  the next test. `gen3_story` all parts: FireRed and LeafGreen each 37 arrived, 2 failed, 37 battles ended. The two
  failures: Cinnabar Gym (quiz doors shut on a new game, a story block) and the Victory Road 2F exit to Route 23
  (from a fresh 2F at 34,9 the journey is planned past the boulders into 3F, the boulders are pushed, then "No route
  to Route 23" at 3F 32,18: a journey-planning fault, not fixed). Part A: 65 areas, 278 floor entries, 248 journeys
  planned, 30 refused by story blockers or no regional path. `gen3_nav` 15/15, `gen3_nav_more` 13/13,
  `gen3_nav_gaps` 32/32, `gen3_nav_sweep` 7/7, `gen3_nav_puzzle` 5/5 (one FireRed run 4/5: a wild battle on the
  arrival step took the Strength presses), `gen3_boulders`, `gen3_switches`, `dark_maps`, `npc_category` without a
  failure, in both games.

## LeafGreen against FireRed (2026-11-19)

The three polish passes were measured on FireRed. LeafGreen 1.0 (the only revision the test runner holds) has
the same maps, warps and connections; its imported events, scripts and trainers differ from FireRed's only in
script addresses (compared file by file). Run in game by driver, silent; nobody has heard it.

- **One Island (both games).** Its eight maps (the town, Kindle Road, Treasure Beach, the Center's two floors,
  the harbor, two houses) carry `SEVII_` where every other map carries `FR_`. The Area list asked for the
  engine's prefix, so it was empty on all eight: One Island's Center listed nothing where Two Island's lists its
  2F, and Kindle Road and its Ember Spa did not list each other (probed on LeafGreen). The eight maps were also
  one area of their own, "SEVII_ONE". `GameData.bareMapId` now takes `SEVII_` off and `GameData.ownsMap` reads
  the profile's own prefix list; `Navigation:areaFloors` asks it. The Center is "One Island Pokémon Center 1F",
  as every other town's (was "One Island Pokecenter"). The two FireRed sweeps (`gen3_nav_sweep`,
  `gen3_reach_sweep`) and the guided sweep listed `FR_` maps only and had never looked at One Island; the first
  two now do.
- **The sheet named MAN.** The third pass names a trainer drawn with a plain sheet by the class the battle shows.
  These games' plainest sheet is called just MAN, which has a label of its own in the table, and that answered
  before the class was asked: Fuchsia Gym's six Tamers and the man of each Young Couple (3) stayed "Man". Fixed
  (`WorldSnapshot.objectLabel`). The label code run over each game's map data: "Man" 29 to 20, "Tamer" 0 to 6,
  "Young Couple" 0 to 3, the same on both games.
- **Twins.** Each of the eight twins was "Twins"; now "Twin", as Emerald's own sheet says.
- **Trainer classes a plain sheet takes here:** Aroma Lady, Engineer, Gamer, Lady, Pokémon Breeder, Psychic,
  Tamer, Twin, Young Couple. Not changed (a sheet that names a class keeps its name, as on Hoenn): the 18 Bird
  Keepers and 9 Jugglers are "Rocker", their sheet; Burglars "Poké Maniac", Super Nerds "Scientist", Cue Balls
  "Biker", Painters "Lass", four Psychics "Cooltrainer". Open to the owner.
- **Guided sweep.** The Champion's room starts its battle as the harness arrives. FireRed's run lost two rooms
  to it; LeafGreen's first run never got out of the battle and every map after it was skipped. The sweep should
  skip that room as it skips Hoenn's League rooms.
- **Measured on LeafGreen:** guided sweep (a copy skipping the Champion's room) 996 targets, 8 bare refusals,
  FireRed's count and FireRed's eight places; with One Island's eight maps 1011 and 8 (its 15 targets all have
  routes). `gen3_nav_sweep` 7 of 7: 426 maps, 3150 labels, 0 bad (418 and 3074 without One Island).
  `npc_category` and `dark_maps` no failure. One Island's Area lists probed after the fix: the Center lists its
  2F, Kindle Road and the Ember Spa list each other, and every warp and edge of the town, Kindle Road and
  Treasure Beach has a route.

## Third generation sweep (2026-12-21, decision 80)

Run in game by driver, silent; not heard.

- **Played walkthrough** (`drivers/frlg_walkthrough.lua`): FireRed from the title screen by real presses, the object
  list through the controller's commands and battles through the battle menu, with no teleports, flag writes or
  gifted party. The player is `rse_walkthrough.lua` (Emerald's, now shared); FireRed and LeafGreen's stages are in
  `frlg_walkthrough_stages.lua`: boot (controls guide, Oak's speech, BOY, a name typed by ear, the rival's picked
  from the list), bedroom, oak, starter, rival_battle, viridian, parcel, pokedex, pewter, brock. Results are in
  `firered-leafgreen.md`, Verification.
- **Route 2 to Pewter City said "Needs Cut and Cascade Badge"** from the route's south end (found by the walkthrough).
  The far half is reached with Cut along the east side, and by anyone through Viridian Forest. Two causes in
  `gen3/Navigation.lua`: `regionalNextLeg` returned what a way with everything needs before trying the way round,
  and `wayRoundMaps` took only the doors of the player's own map, while the forest is behind a gatehouse that is a
  map of the route's. Now the way round is tried first with what the party can do, and the doors of every map of
  the area count. `drivers/gen3_way_round.lua`, FireRed, a party with no field moves or badges: one auto-walk from
  10,78 through the gatehouses and the forest to the north edge, 3 of 3.
- **Cinnabar Gym** said "No route to Blaine from here" while its quiz doors are shut. It now says "Behind doors the
  quiz machines open", Red's sentence (`closedReason`: a map with a Quiz Machine sign). `drivers/gen3_quiz_doors.lua`,
  FireRed, 4 of 4: the sentence for Blaine, and a walk to the first Quiz Machine arrives. Answering the machines
  stays the player's, as in Red.
- **People are named by their own words** where the sheet is shared: see `ruby-sapphire-emerald-navigation.md`,
  "Named by their own words" (FireRed and LeafGreen: Warden, President, Secretary, Lostelle, Selphy, Erik, Sara).
- **Arriving at a person**, the edge hint and the list's colon: `navigation.md`, `ruby-sapphire-emerald.md`.
- **Victory Road 2F to Route 23** from the middle stairs (34,9) ended on 3F with "No route to Route 23 from here"
  (the known gap below, `gen3_story` C). The exit is behind 2F's second barrier; its switch takes the boulder that
  drops through 3F's hole, and the journey planner knew neither. It also planned through 3F's boulder at 35,13, which
  can only be pushed from the east. Now, in `gen3/Navigation.lua`:
  - `pressedSwitchVars`: the variables of the area's floors with every boulder switch pressed (a coord event on a
    pressure plate whose script sets its own variable; `Scripts.reach` now collects `varsSet`). `World.supposedVars`
    lets a planned floor load as it would then, barriers open.
  - `regionalNextLeg` tries, after the ways that can be walked: boulders set aside and switches pressed; then the
    older tries; then this floor as it stands with the switches pressed ahead (the way down the hole).
  - `legOpenable`: a way planned with this floor's boulders set aside is kept only while its first leg can be walked
    or the floor's puzzle still has a push. This is what stops the plan through the boulder at 35,13.
  - `journeyOpeningGoals` plans with the switches pressed when the plain plan finds nothing, so the floor's puzzle is
    started for a warp behind a barrier.

  `drivers/gen3_victory_road_exit.lua`, FireRed, floors as a new game has them: one auto-walk from 2F 34,9. Up to 3F,
  "Pushing boulders to reach Route 23" (3F's switch and the drop, 34 pushes), "Walking to Route 23" down the hole,
  "Pushing boulders into place" on 2F, then 3F's east side, 2F and "Arrived at Route 23". 3 of 3. Limits: the rule
  applies wherever a pressure plate has such a coord event, and which other maps have one has not been scanned; the
  walk does 3F's whole floor, more pushes than a player who knows the cave needs.

- **A journey after a lost battle** (all generations, `AutoWalk.lua`): when the map changes while a journey is
  paused and a battle was seen in that pause, the walk ends with "Auto walk stopped" instead of planning on from
  the Pokémon Center the player woke in. Source read only: the walkthrough's "still walking after a whiteout" turned
  out to be the test player not pressing A, so the old behaviour was never seen to go wrong in a game.

## By hand, by auto-walk and by ear (2026-12-21, decision 81)

How spoken directions lead through puzzles is in `navigation.md`. Run in game by script, silent, off-screen; nothing heard, no owner test.
`drivers/manual_gen3.lua` on 150 puzzle maps, up to four ways out and one person per map, first by hand
(the test player presses only what K says) and, where that fails, by auto-walk from the same start:
FireRed 310 of 339 by hand, LeafGreen 310 of 339.

- By auto-walk only, 1: Victory Road 2F's Cooltrainer in the whole run (the old boulder detour led up a
  ladder); the map run alone is 5 of 5 by hand. Not explained.
- Neither, 28, each with its words: Rock Tunnel 9 ("Too dark. Use Flash": the test does not set FireRed's
  Flash), Silph Co. 9 ("Needs Card Key", none in the test), Seafoam 4 ("push the boulders down the holes on
  each floor first") and B4F's Articuno, Icefall Cave 2 ("Needs Waterfall"), Rocket Hideout B4F ("Needs Lift
  Key"), Mt. Moon B2F ("Blocked by Rocket"), Cinnabar Gym ("Behind doors the quiz machines open").
- Fixed in this pass: Pokémon Mansion by hand through a switch on another floor, Mt. Ember's boulders,
  Saffron Gym's pads, a trainer who walks up (S.S. Anne), Cerulean Cave 1F's shore with an item ball on it.
- Icefall Cave's entrance by hand says "Use Waterfall facing up" on the way although the party cannot; auto
  says "Needs Waterfall" at once. Left as it is.

## Known gaps

- (Solved 2026-12-21, see "Third generation sweep" above.) Victory Road 2F to Route 23 from 2F's 34,9: the journey past boulders went into 3F and ended there with "No route" (fourth pass; from 36,17 it arrived).
- Mt. Ember's Fire Stone: "No route" from the entrance (superseded: `gen3_story` walks to it since the boulder work; seen 2026-11-19). Its room looks to need a boulder moved through a space
  a rock fills until smashed, and the search counts rocks as fixed for boulders. Optional item; not solved.
- `remoteSwitch` looks one flip ahead, and the walk can win battles on the way before it knows the next flip.
- A journey past boulders walks on hopefully; a floor with no solution ends with "No route" there, not at the start.
- 3 merged exits from the audit were not looked at again.
- Load scripts not read: see the verification table for the count. The
  specials among them cannot be read without running them (Vermilion's trash
  cans, Trainer Tower, Icefall's remembered cracks); those floors are right
  once the player is on them, and the journey re-plans there.
- Objects on planned floors are at their template positions: a script that
  moves one on load (`setobjectxyperm`) is not followed.
- Cross-area targets are not journeys, so no ferry leg (above).
- Yellow's follower run says "No route to Signpost 1" in Cerulean: the same
  output at the commit before FireRed navigation (541f2cfd), so not new; not
  looked into further.
- In the drivers' new game (started by upstream's boot action) Seafoam
  B3F and B4F load with calm currents, because the boulders' hide flags
  (70 to 77) are unset; the driver sets them to test the strong currents.
  Not checked whether a new game from the title menu sets them (game data,
  not this layer).
