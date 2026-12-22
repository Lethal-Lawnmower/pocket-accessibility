# FireRed and LeafGreen

Differences from the Gen 1 and Gen 2 layer for the third generation's Kanto
games (decisions 29 and 30). LeafGreen shares FireRed's profile, maps and
screens (decision 44), so everything here holds for both. Gen 1 behaviour is
in `menus-and-text.md`, `battle.md` and `navigation.md`.

## How Gen 3 sits on upstream

Upstream v0.3.98 runs Gen 3 through `src/core/Game3.lua`, with screens in
`src/ui/game3/` and the engine in `src/core/game3/`. It keeps **no
StateStack**: boot, quest log, battle and the field each own their screens.

- **Menus** are layers on `src/ui/game3/stack.lua`, `{ id, mod, hideBelow,
  ... }`, whose `mod` is a module singleton: state lives on the module.
- **Dialogue** is the module `src/ui/game3/message.lua` (`_pages`, a new
  table per message; at most two lines per page; each page waits for A).
  **Yes/no** and multiple choice are `src/ui/game3/choice.lua`.
- **Battle** is the module `src/core/game3/battle`; its text also goes
  through the message module (frame "battle").

How the layer reads it:

- `src/access/CurrentGame.lua` holds the running game for every
  generation, through a runtime wrapper on `PlatformHooks.update` (main.lua
  looks it up every frame). Driver runs step the game without it, so
  `tests/access/drivers/isolated.lua` hands the game over; Gen 3's runtime
  record is the fallback.
- `src/access/screens/gen3/Top.lua` resolves what is on screen in the
  game's own order (help, quest log, boot sub-screen, top menu layer,
  battle, yes/no, dialogue) and returns **one proxy per opening**
  (`{ gen3 = <kind>, key, layer, mod, game }`), keyed by an object that
  exists for exactly one opening: the layer record, the message's page
  table, the choice's callback, the boot sub-state. Per-screen memory and
  the "entering" flag therefore work as in Gen 1 and 2 although the modules
  are singletons; presenters keep their memory in the memo, never on the
  module. A question under a yes/no box is reported as covered and said
  first. Passive overlays (no input) register through `Top.addAmbient` and
  are polled every frame, queued.
- Presenters live in `src/access/screens/gen3/` (`Dialogue`, `Menus`,
  `Items`, `Special`, `Battle`), match on the proxy's kind and check the
  layer still holds the builtin module, so a mod that replaces a screen
  stays quiet rather than being misread. `gen3/Common.lua` cleans Gen 3
  text: font and colour tags and `0xFC` control bytes are dropped, glyph and
  button tags are said in words.

Battle speech is in `battle.md` (section "Gen 3"); navigation in
`firered-leafgreen-navigation.md`.

## Screens

| Screen | On entry | On change |
|---|---|---|
| Dialogue (`message.lua`) | The first page as it starts; ALL AT ONCE: every page | Each page as the next A press starts it; a word split across a page break is finished on the earlier page |
| Yes/no and choices (`choice.lua`) | The selection, queued behind the question; position for multiple choice | Selection |
| Boot (`intro_movie`, `title_screen`, `boot.lua`) | "Intro. Press start to skip.", "GAME FREAK presents.", queued; "POKéMON <edition> Version. Press start." (edition from the imported game); "Main menu", row, position, the CONTINUE panel (player, time, Pokédex once owned, badges) | Row; save error pages one by one |
| New game (`new_game_scene`) | Controls guide page (title, text, button hint; pages 2 and 3 name each pictured button before its text); Pikachu pages; Oak's lines page by page (ALL AT ONCE: whole) | Next page; gender, name list and yes/no: first selection queued with position |
| Naming (`naming.lua`) | Title, name or "empty", case, cell | Cell; "<letter>, <name>"; "deleted, <name>"; case; side keys "OK, confirm name", "back, delete a letter", "page, to others"; the sent-to-PC pages |
| Start menu | "Start menu", Safari steps and balls, row, position | Row; EXIT prompt with YES/NO |
| OPTION and CONTROLS (`option_menu`, `controls_menu`) | Page title, label, value, position (CANCEL counts); our ACCESSIBILITY page first | Value only on the same row; key capture; reset confirmation |
| Save (`save_menu`) | "Save", location, player, badges, Pokédex, time, the question, YES queued | Overwrite question; saved line |
| Help (`help_system`, L or R) | "HELP", controls, greeting or row with its description | Row and description; topic and question; the article whole; a scroll says the new line |
| Quest log | Controls, "Previously on your quest... N", the event | Each event, queued |
| Trainer card, Fame Checker, Teachy TV, move relearner | Card front and badges; person and panels; lesson list and pages; move with type, power, accuracy, PP, effect | Back side; panel text; next page; the Poké Dude's bag and TM case demos read by the bag and TM case presenters as they play (his messages page by page); YES/NO |
| Evolution and egg | Their messages; "Press B to stop the evolution." when it can be stopped; "Egg hatching." | Next page; nickname question |
| Script lists (elevator floors) | Floor and position, queued behind the question | Floor |
| Overlays: map name popup, forest title card, elevator "Now on", coins box | Said once per new name or value, queued | (as shown) |
| Bag, TM case, berry pouch (`bag_menu`, `tm_case`, `berry_pouch`, `sell_flow`) | "<pocket> pocket", item (TM: number, move, type, power, accuracy, PP; quantity except key items and TMs; "registered" for the SELECT item), position, description | Item and description; action menu ("ANTIDOTE is selected. USE, 1 of 4"); toss and deposit quantities; YES/NO; messages; selling with money |
| Party (`party_menu`) | The prompt as drawn, the row (nickname, species when nicknamed, level, gender, HP, or the screen's ABLE / NOT ABLE, status in words, "holding an item" or "holding mail"), position | Row; sub-menus; move picker; level-up window; messages once the HP bar stops |
| Summary (`summary_menu`) | Header, page title, "page N of 3", the page (info with nature and where met; skills with ability; moves) | Page; move detail ("N of 5" on every row when learning, the fifth said as "new move"; before 2026-11-09 only the first row had its position and the fifth was not marked); "moving <move>"; forget-a-move flow for TMs and battle |
| Pokédex (`pokedex`) | Contents with seen and owned counts; sections; list rows (number, name, caught or seen, types; "not seen" for an unseen row, which draws dashes) | Row; habitat pages; entry page 1 (category, height, weight, text) and page 2 (type, AREA places or AREA UNKNOWN) |
| PC and boxes (`pc_menu`, `box_storage_ui`, box picker, `release_seq`, `item_pc`) | Question and row with its description; box name and "N of 30"; slot with Pokémon or "empty", row and column | Slot; drawer; action and box menus; box picker ("BOX 1, 0 of 30"); release sequence; item PC rows, quantities, results |
| Shop and money (`shop_menu`, `money_box`) | Clerk line (left out when the clerk's own message has just said it), BUY/SELL/QUIT; buy list with money, price, description | Quantity with total and "IN BAG"; confirm YES/NO; result and new money; the money box when shown or changed, queued |
| Town map and Fly (`region_map`) | "Town map" or "Fly", the place under the cursor, "you are here" | Place as the cursor moves; "can fly" on the Fly map |
| Slots (`slot_machine`) | Title, credit, controls | Bet and the lines it buys; each reel as it lands, queued; the winning lines' symbols or "No win"; credit; payout chart; quit yes/no |
| Prize corner, Day-Care list, records, PIN pad, Easy Chat, Hall of Fame PC | Row and position, or the whole page | Row; digit; word slot, group, word; confirm and yes/no |
| Link, Union Room, chat, trade, Mystery Gift, minigame lobbies | Context, row, position | Rows, arrivals, counts, messages, yes/no, countdown, results |
| Cross-generation Union Room prep (`src/ui/union/prep/Gen3*Prep.lua`), mod screens (`mod_ui.lua`, layers `modui:<n>`) | Through the Gen 1 presenters: the prep page (title, lines, row, position); a mod state's own `accessibilityText` | Row; the mod's text when it changes |
| Berry Crush berry choice (`minigames/berry_crush/pouch.lua`) | The berry pouch presenter (no CLOSE row) | Berry |
| Overlays: braille, pictures, ferry, Itemfinder, VS Seeker, Berry Powder, arena | Said once, queued | Value changes |
| Credits, diploma, whiteout | Each screen's text, queued | Next screen |

Layers that keep the field visible (prize corner, Day-Care list, Union
Room, PIN pad, shop, script lists) are the screen while they take input; a
message already open when one appeared is reported as covered and said
first, and a message or yes/no opened after it wins until it closes.
Layers that draw nothing themselves are skipped: Teachy TV's Poké Dude
demo layers (the bag or TM case under them is the screen) and the
cross-generation Union battle layer (`g3u_battle`, whose text is read as
dialogue and yes/no). The
ACCESSIBILITY page wraps `OptionMenu.show`; Gen 3 keeps its values in the
game's own options block (`firered`), separate from Gen 1's.

Item, party and storage reads never call `Bag.listPocket`, `Bag.get` or
`Storage.ensure` (they rebuild pockets, and `ensure` adds a Potion); pocket
rows come from `bag.pockets` and boxes from `session.storage`. Labels the
screens keep in file-local tables are read from their draw functions'
upvalues by name, never copied. Pokémon Access behaviour adopted (no code
or text copied): item descriptions follow the cursor, status icons are
said in words, the box picker reads name and count, the box screen reads
the hovered Pokémon.

Braille says "Braille:" and the decoded text (agent default; the original
Pokémon Access spelled dot numbers). Reading never changes game state:
`MuseumPic.isActive`, `BerryPowderBox.isVisible` and
`ElevatorWindow.isVisible` change state when called and are never used;
the Mystery Gift record is never created by reading.

## Verification

| Area | Level reached |
|---|---|
| Baseline (2026-11-01) | FireRed new game, start menu, bag, field messages: nothing spoken. |
| Core (dialogue, yes/no) | FireRed run through `isolated.lua`: "RED played with the NES." then "…Okay! It's time to go!", a page per A press. |
| Menus, boot, options, overlays | `gen3_menus_test.lua` 150/150, `settings_test.lua` 52/52 (reading never creates the options block, hides the elevator window, builds Fame Checker rows or fills the relearner cache). `drivers/gen3_menus.lua` and `gen3_menus_more.lua` in FireRed (identity `pocket-access-menus-firered`): boot, new game, naming, start menu, OPTION and ACCESSIBILITY, CONTROLS, trainer card, save, help, EXIT, CONTINUE, quest log, map names, forest card, elevator, Fame Checker, Teachy TV, relearner, evolution, egg. Unit tests only: save errors, key capture, naming PC pages, help scrolling, coins box, mod screens (`modui`). Not spoken: ShaderFX menu, the never-drawn script help window, start menu descriptions (none drawn upstream). |
| Gaps closed (2026-11-01) | `drivers/gen3_screens_more.lua` in FireRed (identity `pocket-access-finish-firered`; harness: CONTINUE rows forced so MYSTERY GIFT is listed, the gift search answered "offline" by a stub so no server is contacted, party, items and flags given). Run in game: Mystery Gift from the boot menu (menu, rows, "don't have any WONDER NEWS", searching, "not connected", back); TM case and berry pouch opened from the bag's KEY ITEMS menu; TAKE ("Received the POTION from BIRDY."); Softboiled (prompt, target rows, healed row); the party level-up window from a RARE CANDY (both pages, twice); Teachy TV's TMs lesson with the Poké Dude's bag and TM case demos and all his pages; Pokédex habitat pages and an entry from them; MOVE and wallpaper in box storage; "can fly" on the Fly map; a clerk's script opening the shop (Pewter mart); the prize corner list over the clerk's message; registration after a MASTER BALL catch, the nickname question and naming; the party from a double battle's menu. |
| Items, party, summary, Pokédex, PC, shop, map | `gen3_items_test.lua` 142/142 (traps `Bag.listPocket`, `Bag.get`, `Storage.ensure`: zero calls). `drivers/gen3_items.lua` in FireRed (identity `pocket-access-items-firered`), six runs, every section reached. The items it could not reach are now run in game (row "Gaps closed"). Unit tests only: the Berry Crush berry choice. |
| Special screens | `gen3_special_test.lua` 126/126. `drivers/gen3_special.lua` in FireRed (identity `pocket-access-special-firered`): slots, braille, records, PIN pad, Easy Chat, Day-Care, Hall of Fame PC, diploma, overlays, mod manager, whiteout, credits spoken. Unit tests only: link and Union Room flows (including the cross-generation prep screens and Union battle text), minigames, Berry Powder box, VS Seeker, arena (the fossil picture ran in game on 2026-11-19, row "Rerun"). The prize corner list is run in game (row "Gaps closed"); the `Top.lua` rule it waited for (a layer that keeps the field visible is the screen over the message it opened on) was already merged. |
| Rerun (2026-11-19) | All six drivers on FireRed and on LeafGreen 1.0, silent, spoken lines read: every one ran to its end with no failure, `gen3_battle` TALLY missed=0 in all seven scenes on both. LeafGreen's speech matched FireRed's line for line apart from the edition's name, the rival's name list and random values. Found by reading and fixed: a clerk's greeting said twice (the script's message, then the shop's own line; rerun on FireRed: "Hi, there! May I help you?", then "BUY, 1 of 3" queued behind it); the unseen Pokédex row's dashes; PSYCHC and ELECTR; ".," and "?," before a position in Teachy TV, the help system and the move relearner; the Easy Chat save question split by its phrase. Seen, left as they are: the trainer card's back with no records says only the player's name; "POWER ---" in the relearner; the party's "ABLE!". Later the same day, FireRed: the Pewter Museum's fossil exhibits by the map's own sign scripts (FireRed and LeafGreen have no script label names, so `gen3_special` now starts the museum map's object and sign scripts in turn): "AERODACTYL Fossil A primitive and rare POKéMON." then the picture; this found "Picture of a AERODACTYL fossil", now "an" before a vowel (unit test; LeafGreen rerun: "Picture of an AERODACTYL fossil", "Picture of a KABUTOPS fossil"). Not run: the Berry Powder man by his script, which the driver cannot find without label names; his box stays unit tested only. |
| End to end (lead, after all merges) | `drivers/gen3_walkthrough.lua` in FireRed: intro, title, navigation greeting, start menu, bag pockets, field dialogue all spoken. |
| Third generation sweep (2026-12-21, decision 80) | Run in game by driver, silent, not heard. Played walkthrough (`drivers/frlg_walkthrough.lua`, real presses from the title screen, no teleports or gifted party): FireRed 10 of 10 stages to the Boulder Badge, 31 battles; LeafGreen 10 of 10, 22 battles, no finding (an earlier LeafGreen run with Squirtle lost to a trainer before Brock: the test player's strategy). Every Gen 3 driver rerun after the sweep's changes: equal to the baseline or better on both games. Text sweep (`gen3_text_sweep`, every eighth text): 1056 shown on each game, none lost, none raw. Shared drivers: `access_keys` and `touch_gestures` pass on FireRed; health keys and shop money are checked inside `gen3_battle` and `gen3_items` ("Player CHARMANDER, 32 of 32 HP", "Money ¥5000"). |
| Heard by the owner | 2026-11-01: the owner opened FireRed on their own profile and reported "works great" after a brief test. |

## Open questions for the owner (agent defaults)

- Braille: decoded text, or spelled dot numbers?
- Slots: symbols by the game's icon names, SEVEN said "7"; a controls line
  on entry and "Win" / "No win" are our words (the screen shows only
  animation).
- Itemfinder: arrow direction only. VS Seeker: how many trainers want a
  rematch, not where.
- Menu wording: "page, to others" on the keyboard, "unknown" for a locked
  Fame Checker panel, "Badges, N of 8"; the relearner says a move's real
  type where the screen's badge always shows NORMAL.
- Town map: say the place on every cursor step (a route repeats), silence
  on empty cells, a list of Fly destinations?
- Item wording (our words): status words, "holding an item", "Party, N
  POKéMON", "row R, column C", "<pocket> pocket", "can fly", "caught" or
  "seen", "moving". The summary speaks a whole page on entry: too long?
- Real-time minigames (Pokémon Jump, Dodrio Berry Picking, Berry Crush):
  play is silent; non-speech timing cues?
- Trainer Tower: a key for the time so far? The game shows no timer.
- Battle wording: "What will X do?" every turn or only in doubles; "owned"
  for the caught marker; level-up "stat increases" then "stats"; HP on the
  target cursor; Safari Shift+H giving the balls left.

## Known gaps

- The copyright card (an image) now says "Copyright Nintendo, Creatures inc., GAME FREAK inc.", as Gen 2's
  (2026-12-21, agent choice; unit test, not heard). The years are only in the picture and are not said.
- The cross-generation Union battle (`src/ui/g3u/Gen3Presenter.lua`):
  its messages and questions are read; its command and move menus are
  not (it keeps its own battle state, not the battle module's). Needs a
  second player to test.
- ShaderFX menu and the never-drawn script help window (above).
- Mystery Gift was traced with no save, so the CONTINUE panel said an
  empty player name; a real save always has one. Receiving a card or news
  needs upstream's gift server and was not run.

## Upstream observations (recorded, not fixed)

- The party's Softboiled / Milk Drink target mode draws "Choose a
  POKéMON."; the cartridge asks "Use on which POKéMON?" (source read).
  After the HP moves over, upstream shows no "HP was restored" message
  and returns to the list (run in game); the layer then says the healed
  row.
- The summary falls back to the name "RED" for a Pokémon with no OT name.

- Trainer Tower results board: the first row has no label and every row
  shows the same best time.
- The Berry Crush berry choice has no B to cancel.
- `MuseumPic.isActive`, `BerryPowderBox.isVisible`,
  `ElevatorWindow.isVisible` change state when called.
- SAVE always asks to overwrite in FireRed (`save_menu.lua` `confirm()`
  never checks `saveExists`; seen on a first save).
- The move relearner's type badge always shows NORMAL (the numeric type is
  passed where a name is expected; source read).
- Suspected: driver-started trainer battles end "Player defeated RIVAL
  BLUE!" where the cartridge prints the player's name (`battle_text.lua`
  special id 5 returns the link-battle string); not checked against a
  script-started battle.
- No "Use next POKéMON?" prompt in wild battles (source read).
- The online arena hides the battle from the resolver (`game.phase` is
  "arena").
