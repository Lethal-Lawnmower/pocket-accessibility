# Decisions

Append-only log of owner decisions. Never rewrite an entry. When a decision
changes, add a new entry and mark the old one `Superseded by #N`. Agent
recommendations are labelled as such and are not decisions.

Entry format: `## N. Title (YYYY-MM-DD)`, then the decision, the reason, and
its boundaries, in a few lines.

---

## 1. Restart the project (2026-10-31)

Start over in this repository. The old project (parent folder) stays untouched
as a reference archive. Reason: the old project grew far past its scope, with
version intake folders, a large visual launcher and over 1.6 MB of documentation.

## 2. Thin accessibility layer on our own fork (2026-10-31)

Build on our own copy of upstream (the Pokémon Gen 1 Recompilation Project).
Accessibility lives in its own folders. Upstream files get only small, listed
hooks. Reason: upstream updates stay cheap, unlike the old hard fork.
Rejected options: the old hard fork (merge cost), and a pure upstream mod (the
mod sandbox refuses `require("ffi")`, which Prism needs).

## 3. No speech bridge or helper program (2026-10-31)

Never use a separate helper program that speaks on the game's behalf over a
network or local socket. Speech runs in-process through Prism.

## 4. Our own launcher: a small native Windows app (2026-10-31)

Upstream's launcher is proprietary (License Term 2) and cannot be used in a fork.
Ours is a plain Windows application with standard, screen-reader-labelled
controls, also used for setup: game list, Play, Import ROM, Edit save,
Settings, Credits. Agent recommendation: C# Windows Forms on .NET 10. It shows
upstream's required credit (Term 1).
Out of scope unless the owner decides otherwise: cover art, labels, mascots,
themes, animations, online panel, update checker, per-generation rooms. The mod browser was
on this list until decision 42.

## 5. Save editor carries over from upstream (2026-10-31)

Upstream's save editor (`tools/save-editor/`) is GPL, not part of the
proprietary launcher, so we use it with credit. Our launcher opens it
(upstream's launcher Edit button is proprietary).

## 6. Distribution channel (2026-10-31, replaced 2026-11-04)

Releases are published as this repository's GitHub releases (decision 49). The earlier wording of this entry was withdrawn on 2026-11-08.

## 7. Pokémon Access redone our own way (2026-10-31)

Recreate the Pokémon Access experience with our own design and improvements,
not a one-to-one port. Pokémon Access declares no license, so its code and
authored data (names, translations, messages) are never copied.

## 8. Bring-your-own Pokémon Access sound pack (2026-10-31)

Players may point the launcher to a Pokémon Access sound folder they already
have, like ROMs. We never ship, host or repackage those sounds. Our own
default sound set must work fully without them.

## 9. First-release defaults (2026-10-31)

Red, Blue and Yellow first; later generations afterwards. Start from a fresh
upstream release tag, not the old fork's history. License: GPLv3 with
upstream's Section 7 terms (required by upstream). Git from day one. Small,
capped documentation (see `README.md`). Old key bindings reviewed, not copied
blindly. Upstream updates taken deliberately (roughly monthly or for a needed
fix), never per release. Prism build and license confirmed before bundling.

## 10. No old game fixes (2026-10-31)

None of the old project's map, battle, save or engine fixes carry over; upstream
is now stable. Accessibility-only behaviour (such as routing to the reachable side
of a Cut tree) is accessibility and is allowed. If an upstream bug blocks
accessibility, record it and ask the owner. No silent local fix.

## 11. Fresh code (2026-10-31)

All accessibility code is written new. Old code is reference only: read it for
behaviour and edge cases, never copy it. Reason: full control, and knowing
exactly what works and what breaks. Reusing an old module needs its own owner
decision. Details: `old-project-inventory.md`.

## 12. Old behaviour is the starting point (2026-10-31)

Rebuild toward the old accessibility behaviour, then adjust from playtesting.
The owner's last full playthrough was in early August 2026, so later old
behaviour is unvalidated. Planned: a new owner playthrough of Red on the new
build. Yellow coverage is not decided; agent recommendation is a targeted pass
over Yellow's differences (Pikachu follower and happiness, the surfing minigame,
gift starters, different trainers and scripts, the intro).

## 13. Repository identity and AI references (2026-10-31)

Commits use the owner's GitHub username with the GitHub noreply address. The
local commits made before this entry use the old project pseudonym and will be
re-authored before the first push (safe, because nothing has been pushed).
AI references stay: AI co-author lines and mentions of agent work are acceptable
in the public repository. This replaces the old project's rule against them.

## 14. Working name: Pocket Accessibility (2026-10-31)

Not final. No GitHub project with that name was found (not a trademark
search). It must not use upstream's names or marks (License Term 3).

## 15. GitHub: leaning toward a public fork (2026-10-31)

Not decided and not authorized. Private development would also be allowed,
since GPL obligations apply when builds are shared. A GitHub fork is public and
listed under upstream. A separately created repository is never listed, even when
public. Before any push: owner go-ahead, re-authored commits, reviewed docs.

## 16. Documentation layout (2026-10-31)

A fixed, capped set of files, described in `README.md`. Status is split by
workstream, and each session edits only its own section. Decisions are
append-only. Parallel sessions work on separate git branches so collisions
show up as merge conflicts, not silent overwrites. New sessions start from the
root `CLAUDE.md` or `AGENTS.md`.

## 17. Modular speech that works for mods (2026-10-31)

Keep the layer as modular as possible: menus and text-based mechanics added
by mods should speak without changes to this layer. Implemented by reading
upstream's shared UI classes (which mods receive through `mod.ui`) and an
opt-in `accessibilityText` method any screen can provide. Details:
`menus-and-text.md`.

## 18. Autonomy for Gen 1 screen coverage (2026-10-31)

The owner asked for every Gen 1 screen and all game UI to be covered,
battle included, without checking back after each screen that works.
Agents continue through the screens, verify, document and commit locally.
Still requires the owner: publishing, contacting anyone, product decisions,
and listening tests.

## 19. Publish as a public GitHub fork (2026-10-31)

The owner authorized uploading the project to GitHub as a fork ("I think
this is a good foundation to upload to GitHub under a fork"), after the
first listening session. Done with GitHub's Fork button route (supersedes
the open choice in decision 15), named `pocket-accessibility`, pushing our
`main`. Before pushing: commits re-authored to the owner's GitHub username
and noreply address (decision 13), docs scanned for personal details and
private file names, README given the project section and the credit
required by upstream License Term 1. Still requires the owner: packaged
releases, contacting upstream or anyone else, and any visibility change.

## 20. Reuse the old navigation code (2026-10-31)

Exception to decision 11, granted by the owner: the old project's
navigation code (pathfinding, map and object awareness, terrain and
traversal, puzzle help, earcons, command keys) may be reused rather than
rewritten, "unless I encounter a game breaking bug". Boundaries: decision 10
still applies (no old game fixes come along; anything that patched game
behaviour is dropped), each reused file is reviewed and adapted to v0.3.98,
and its origin is recorded. Menu and battle speech stay the new code.

## 21. Keep Chaos Cut as an optional mod (2026-10-31)

The owner wants the old project's Chaos Cut easter egg kept, as an
optional mod (off unless the player turns it on). It recreates the old
terrain bug that let Cut target people, without the unsafe block mutation.
It is a game-behaviour change, so it lives outside the accessibility layer
as an opt-in mod rather than as a core change (decision 10 still holds for
everything else).

## 22. Camera off by default (2026-10-31)

The owner has never found a use for the Pokémon Access camera ("sonar"),
so it is omitted unless a player wants it. The camera code stays; its keys
(D, G, R, V, F, C, Shift+Y, Shift+F and the through-walls variants) are not
commands and pass through to the game, and F8 help leaves them out, unless
the save option `accessibilityCamera` is true. No menu exposes that option
yet.

## 23. Controller navigation and auto-walk (2026-10-31)

Owner's controller scheme: hold the left trigger as the navigation
modifier; with it held, D-pad up and down cycle object categories and left
and right cycle items within the category. Left stick click starts
auto-walk to the selected object; right stick click starts guided
navigation. Auto-walk is new (the old project had none): it walks the
same route guided navigation describes by holding directions the way a
player would. On the map the left trigger no longer lowers game speed
(upstream's default); the left shoulder still does.

## 24. Wall bumps: keep the game's own sound only (2026-10-31)

The original game already plays its bump sound effect when the player walks
into something, and the owner chose to leave it at that. The old project's
spoken bump descriptions ("Wall ahead.", "Water ahead.", "Map edge.") are
not restored; they depended on a `world.bumped` event the old fork added to
upstream. The reused bump code stays dormant and can be revived later if
wanted.

## 25. Cross-map navigation to Area targets (2026-10-31)

Approved plan: reach targets on other maps without a new system. A new
"Area" category lists item balls still in place on the other maps of the
building or zone the player is in (maps sharing the first two words of
their id). Guided navigation uses the old cross-map planner for them, and
auto-walk follows that planner leg by leg across maps.

## 26. Accessibility page in OPTIONS (2026-10-31)

The owner asked for accessibility settings inside the game's own OPTIONS
menu. First two rows, as requested:

- **AUTO-WALK SPEED:** GAME SPEED (default: the game's own speed setting),
  or any level of the game's speed ladder (NORMAL up to 200X). The chosen
  speed applies only while auto-walk is walking; battles and other screens
  use the player's normal speeds.
- **DIALOGUE SPEECH:** PAGE BY PAGE (default, the chunk-by-chunk pacing the
  owner asked for earlier) or ALL AT ONCE (the whole dialogue box when it
  opens).

More rows can be added to the same page later.

## 27. Gold, Silver and Crystal next, same treatment as Gen 1 (2026-11-01)

The owner moved the project on to Gen 2 ("Let's move on to gold, silver,
crystal. Could you do the same thing with red, blue, and yellow and do a
complete overhaul?"), with the surfing minigame still theirs to pick up.
Scope, as for Gen 1 (decisions 18, 20, 23, 26): every Gen 2 screen and
battle spoken, the navigation, object list and auto-walk working on the
Gen 2 world, the ACCESSIBILITY page available, then an audit of the
differences between Gold, Silver and Crystal. Agents continue without
checking back after each working screen, verify, document and commit
locally. The owner also authorized subagents to split the work ("use sub
agents to spread out if you need to"). Still requires the owner: pushing,
publishing, contacting anyone, product decisions and listening tests.

## 28. Publish Gen 2 as initial groundwork (2026-11-01)

The owner approved pushing the Gold, Silver and Crystal work to the public
fork, labelled as initial groundwork: "push it for now with the label of
this is just initial groundwork. Live user testing will be done
eventually." The README says so. This approval covers that push only;
later pushes still need the owner's go-ahead, and it is not acceptance of
the Gen 2 speech, which nobody has heard yet.

## 29. Third generation next, starting with FireRed and LeafGreen (2026-11-01)

The owner considers Gen 1 and Gen 2 built ("I think first and second gen
are done. I got it."): the remaining work there is the owner's own
playtesting during the week, which will feed fixes back. Next is the
third generation, starting with FireRed and LeafGreen ("Let's start with
fire red / leaf green"); Ruby, Sapphire and Emerald come later. The owner
did no FireRed or LeafGreen work in the old project, so this starts fresh.
Same treatment and the same autonomy as decisions 18 and 27, subagents
allowed. Still requires the owner: pushing, publishing, contacting anyone,
product decisions and listening tests.

## 30. FireRed first; LeafGreen deferred; Pokémon Access as reference (2026-11-01)

The owner deferred LeafGreen ("Leaf green can wait for now") and asked for
FireRed's entire UI now, using the Pokémon Access scripts where useful
("Use the Pokemon access scripts if needed, like you did with Gen 1 and
Gen 2"). Boundaries unchanged: those scripts are a behaviour reference only
(decision 7: no license, so no code or authored text is copied); decision 20
covers only the old project's navigation code. LeafGreen needs a clean dump
from the owner before any game run.

## 31. Publish FireRed as initial groundwork (2026-11-01)

The owner approved pushing the FireRed work, labelled like Gen 2 as
initial groundwork ("Yeah, push it and then open it for me so I can
test"). The README says so. Covers that push only; not acceptance.

## 32. FireRed finishing work stays local; navigation quirks next (2026-11-01)

After the FireRed gap work was merged locally, the owner declined a push
("I don't think it's really worth a GitHub push yet") and asked for the
remaining navigation quirks to be worked out where possible ("Can you
figure out the rest of the navigation quirks? If it's possible?"). The
merged work stays on the local main branch until the owner asks for a push.

## 33. Thin ice stays automatic; push the FireRed finishing work (2026-11-01)

Auto-walk keeps stepping off thin ice and back on to fall through when no
other way exists ("Automatic should be good"). The owner then offered a push
of the FireRed gap and quirk work ("You want to push these to GitHub?"), and
the agent recommended and did it. Covers that push only; decision 32's hold
is over for this work. Not acceptance: the owner plays from 2026-11-02.

## 34. Hide FireRed's scenery from the object list (2026-11-01; now listed under Misc, decision 36)

The owner asked to hide windows, lights and cups ("probably hide them.
Unless they're needed or the original access scripts used them"). Neither
applies: in the game they are flavor lines only, and Pokémon Access's FireRed
tile objects are just switches, thin and cracked ice, and the PC. Pressing A
on them still reads them. A map's own sign event standing on one stays listed.

Extended the same day ("probably hide them as well"): every flavor-only
furniture kind is hidden too (bookshelves, shelves, paintings, kitchens,
computers, cabinets, telephones, tools, food and the like). The PC, wall Town
Map, Battle Records and Questionnaire stay because they do something. Signs
the map itself places stay, including the Vermilion Gym trash cans.

## 35. NPCs get their own category, in every game (2026-11-01)

The owner asked to move NPCs out of the object list into their own section,
for every game ("Should probably move NPCs out of the object list and make a
specific NPCs section", "This goes for every single game"). The order is now
All, Warps, Connections, Signposts, NPCs, Objects, Area. Agent choices, open to
the owner: Pokémon that stand on the map count as NPCs; All still lists
everyone; unknown and mod actors default to NPCs. Items, boulders, trees,
rocks, fossils, gift balls and decorations stay under Objects.

## 36. FireRed's hidden scenery goes under Misc (2026-11-02)

The owner asked for the furniture hidden by decision 34 to go "under a tab
called miscellaneous, or misc for short". This partly replaces decision 34:
flavor furniture is listed again, in its own category, and can be walked to.
The FireRed order is All, Warps, Connections, Signposts, NPCs, Objects, Misc,
Area. Agent choices, open to the owner: All leaves Misc out, because keeping
the noise out of All was the point of decision 34; Gen 1 and 2 get no Misc
stop, because they have no hidden furniture to put there.

## 37. Dark maps need Flash, for navigation too (2026-11-02)

The owner proposed that "Auto, walk, and manual navigation should not work
until the user has applied flash like a sighted person would", across all
games, and chose the option that also limits the object list. On a map still
dark for lack of Flash, auto-walk and guided navigation say "Too dark. Use
Flash."; a journey stops on reaching such a floor; the object list keeps only
what is in sight. Walking by hand still works.

Agent choices, open to the owner, from what each game draws: Gen 1 darkens the
whole screen with silhouettes still in view, so the list keeps the screen; Gen
2 is near black with only the cave entrance blinking, so it keeps warps on
screen; Gen 3 has a circle of light, so it keeps that circle. The camera stays
inside the same limit (in Gen 2 it cannot move). Reading the tiles around the
player and wall sounds stay, as the stand-in for bumping around.

## 38. The save editor comes next (2026-11-02)

Agent choices below superseded by #39; the owner's request stands.

The owner does not plan a full vanilla playthrough and will use the save editor
instead, and asked to work on it next. Agent choices, open to the owner: speech and
keyboard sit over upstream's editor through Kit rather than a separate editor;
Tab moves between controls and the arrows also stop on text; Shift+arrows walk a
cell cursor on the map. Pages work as upstream wrote them, with no extra legality
limits. Does not authorize a push.

## 39. A native save editor; speech over upstream's is scrapped (2026-11-02)

The owner did not want "a whole new vocabulary" to use a save editor, asked whether
the interface was the cause and whether it could be redone like the launcher, then
said: "Yeah, use subagents and handle it. I trust you. I'll test the final result.
Scrap the current method we have." So: a standard Windows Forms window in the launcher
over upstream's save logic, which runs windowless and unedited. Authorizes subagents
for this work. Does not authorize a push. The owner tests the finished result.
Refines #5: the logic carries over, upstream's interface does not face the player.

## 40. Auto-walk chases what runs off, from live state only (2026-11-02)

The owner asked for auto-walk to handle the Ilex Forest Farfetch'd "without any hard-coded
assumptions". `src/access/nav/Chase.lua` knows no map, object or script. After a walk to an
object, if the player stayed put and the object is now at least two cells away, the next
auto-walk tries each side, watches where it goes, remembers each result and stops when no
untried side is left. Game text stays the player's to advance. An object that changes id
(Gold and Silver show one bird per place) is followed by name when exactly one has it.

## 41. Auto-walk pushes boulders, optionally (2026-11-03)

The owner asked for an automatic gym puzzle solver in auto-walk and, after hearing the plan,
said "Yes, build it." When a target has no route, Gen 2 auto-walk searches the floor for pushes
that open one (`Puzzle.planOpening`), walks to each pushing cell, answers the game's Strength
question and pushes (`nav/BoulderWalk.lua`). Nothing names a map. Manual play is unchanged, and
AUTO-WALK PUZZLES in the Accessibility page (default on) turns it off. FireRed has its own
Strength code and is not covered.

Stone-table floors, same day: "auto-pushing, honestly. For those who don't want it, they can turn it
off ... manuals should be able to do it as well, if they have the proper guidance." With the setting
on, auto-walk to a boulder or a hole fills the whole floor (`BoulderWalk.tryStone`); with it off, the
hints work as before.

FireRed, same day ("do a complete kind of search of FireRed"): auto-walk to a boulder, pressure switch or
hole does the floor there too, using its own plan (`Navigation:boulderOpening`), and Secret Switches are
tried like Goldenrod's. Non-adjacent warps to one map stay apart in Gen 2 and 3. Signs with no other name
are "Sign: " and the start of their own text, in Gen 2 and 3.

FireRed, same day ("the same thing, kind of what we did for the far-fetched thing with Lieutenant Surge
puzzle"): a target with no route on a floor of trash cans searches them (`SwitchWalk`, hidden switches). It
learns by trying, like the Farfetch'd, and does not read the game's hidden answer. Reading it would take two
presses instead of about ten to forty; say so if that is preferred.

Same day, the owner on Goldenrod Underground: "I don't mind having the Pathfinder auto do it." So a
target with no route also tries switches (`nav/SwitchWalk.lua`): signs whose text asks to turn them on
or off are flipped, and each result is watched from the map itself, with no switch table. Same
setting, renamed AUTO-WALK PUZZLES.

## 42. A Mods window in the launcher, with a warning (2026-11-03)

The owner: "mods. I know we can't use their launcher, but can we use their existing mod index/mod
tools?", then "Start it, please. We should be fine. Just have an initial Windows pop-up. Something
along the lines of mods are not endorsed or tested. Accessibility may break, so use at your own
risk." This reverses "mod browser" being out of scope in decision 4.

The index, its cache, compatibility warnings, manifest checks and enable-state are upstream's code
(`src/mods/ModIndex`, `Manifest`, `ModTargets`, `src/core/SaveData`), which License Term 2 does not
list. The installer is new (`ModInstaller.cs`); `src/mods/LauncherMods.lua` is on that list and was
not read or used. No mod is bundled. Installing a mod does not make us its distributor; each mod
keeps its author's license. Details in `launcher.md`.

Same day, the owner: "I remember seeing some Generation 3 mods way more than what's on this index",
asking to try other indexes and zip files. Both added. Only the official index is built in. Others are
added by the player, with a warning, because the official index scans releases and keeps a blocklist and
others may not. We do not ship or recommend a list of third-party indexes.

## 43. Crystal's navigation work in every game (2026-11-03)

The owner, after playing Crystal: "basically everything that I did in Crystal, basically see if you can catch that in the
rest of the games. So we don't have people, actually, it doesn't work in XYZ." And: "I didn't mean actual upstream bugs."
Upstream bugs stay unpatched (hard rule). Extends decision 41 to Red, Blue, Yellow and FireRed. Packaging and the release were
set aside by the owner the same day ("keep that all to the side"): that branch is not merged. Agents' results are by script, not owner acceptance.

## 44. LeafGreen, Ruby, Sapphire and Emerald (2026-11-04)

The owner: "Okay, I've got Leaf Green and the rest of the Generation 3 games in my downloads. Let's add support for Ruby,
Sapphire, Emerald / Leaf Green." Ends decision 30's deferral of LeafGreen and starts the later games of decision 29. Subagents are
allowed by decision 29. Same boundaries: Pokémon Access is a behaviour reference only, Prism only, no upstream game fixes, no push without approval.

Asked to work on the README later ("We can do that after"): making it read more human, in chunks. Not started.

Push, 2026-11-04: the owner approved publishing this work ("push it"), which also carries the navigation parity work of decision 43.
Covers that push only: it is not acceptance, and not a release. Nobody has played or heard the four new games.

## 45. No F6 repeat key (2026-11-04)

The owner: "take out the F6 keybind from the project altogether. The repeat keybind." Source read: nothing was wired to F6. `CommandRouter` never
handled it and `repeatLast` had no caller, yet the start-up line and F8's help offered it. Both lines and `repeatLast` are removed. F6 now does nothing here.

## 46. K walks, and commands the port does not need go (2026-11-04)

The owner: "K can pathfind you there, like controller does with right stick click. Shift K auto walks." Keyboard had no auto-walk at all. Then, offered P for
reading the current item and Shift P for renaming: "If our PC port doesn't need them, let's take them out. So, like, the renaming, that kind of shit."
So: K is guided navigation (from P), Shift K auto-walks, J and L still move through the list. Removed: the key that read the current item (K), renaming items and maps
(Shift K, Shift M) with its saved names, and Shift 0 (a message that ROM profiles are not needed). P is free. Saved `accessibilityNames` stay in options files but are not read.
Taken as "them" meaning both P and Shift P; reading the current item is easy to put back if the owner meant only renaming. The `current_map_item` command stays for tests.
Other old commands not touched, for the owner to judge: E and Shift E, Y and Shift Y, and the sonar keys.

Same day: "might as well remove any other keybinds we don't use, like T, to read the entire screen. You get the idea. I think all we genuinely need is what we have on
controller. If they want them added, they can request them." So the keyboard's accessibility keys are now F7, F8, J, L, Shift J, Shift L, K and Shift K, and WASD moves in command mode.
Removed from the keyboard: T, M, Q, Y, Shift Y, H, Shift H, E, Shift E, and the sonar keys D, G, R, V, F, C and their Shift forms. The code behind them stays for now (tests use it); no key reaches it.
Consequences: no on-demand battle health (the battle menu's lines still say it), no key for the time in Gen 2 and Hoenn (the Pokégear and wall clock screens remain), no Shift E for the held Unown piece.

Same day: "health can stay. The health commands can stay. And ... make sure that the navigation keys are not activated in a menu slash and or battle, because in battles, they can be
context dependent for battle stuff." H and Shift H are back, and work anywhere F7 is on. J, L, K and their Shift forms pass through to the game off the map (`access_keys` checks it).

## 47. The README is the owner's, and upstream's README moves out (2026-11-04)

The owner asked for the README in chunks, "something that seems cohesive like all the other accessibility mods", opening with what Pokémon Access couldn't do rather than what it is built on.
Upstream's README text below ours is replaced by a link ("Everything else I trust you on"). LICENSE.MD's attribution term requires the "Based on the Pokemon Gen 1 Recompilation Project..."
line in the README: it stays in Credit, word for word. Our reading of that license, not legal advice.

Push, 2026-11-04: the owner approved publishing the README rewrite with their own introduction and decisions 45 to 47's key changes ("push it"). Covers that push only; not acceptance, not a release. The owner may add one more line to their introduction later.

## 48. A separate updater (2026-11-04)

The owner, on updating: "for it to update the actual games and stuff like that", then, offered a single-program design that copies itself: "We could make a separate updater app then." So `launcher/PocketUpdater` replaces the whole program folder from this repository's releases, asked for by a button. The release waits for it, and for the owner's feedback Discord server's invite link.

## 49. Release 0.0.1 (2026-11-04)

The owner approved publishing ("Yeah, let's do it. Publish."): tag `v0.0.1` and the packaged zip on GitHub, with `main` pushed. Self-contained .NET; upstream's Discord presence left on. Covers this release only; not acceptance. By script only: nobody has played or heard it from the package. Feedback goes to the project's Discord server.

## 50. Pokémon Access sounds from the launcher (2026-11-05)

The owner: "Remember the Pokemon Access sound effects? Can we have an installer for them? Not an actual installer, but something within the actual launcher." In an Alt menu with Check for updates. Decision 8 holds: the player brings the sounds; we never ship or host them.

## 51. One-click download of the Pokémon Access sounds (2026-11-05)

The owner, on telling players to download source code: "9 out of 10 people don't. Can barely navigate to the releases tab." Then: "One click download." So the launcher can fetch the sounds from that project's public repository when a player asks. Decision 8 still holds in that we never ship, host or repackage them, and the package holds none. That repository has no license, so this was the owner's call, made knowing it; not legal advice.

## 52. Android: controller only, tested on the AYN Thor (2026-11-05)

The owner: "this would be controller only"; touch controls are left to whoever wants to try them. The launcher is likely our own standard Android app, which the owner left for the agents to think about. Test device: the AYN Thor, with a Pixel Tablet also available. Android work is not part of a release until the owner says so. Details: `android.md`.

## 53. Android launcher: a generic touch app, like melonDS (2026-11-05)

The owner: "we can have the launcher be a generic Android touch interface one. If anything, I'd like to use something very similar to how Melon DS does its stuff." So the launcher is a standard Android app with touch; decision 52's controller-only applies to the game. Its flow follows melonDS on Android: choose a ROM folder, then a list of the games found. Written fresh; no melonDS code is used.

## 54. Android release identity, handled by the agents (2026-11-05)

Asked to choose the app id and keep the signing key, the owner: "Should I trust you with it? If so, then I'll let you handle it." Chosen: app id `com.pocketaccessibility.app`; a release key made once and kept outside the repository, which the owner is asked to back up somewhere they control (a lost key means players must uninstall, losing saves, to update). Details: `android.md`, "Release builds". Publishing an Android build still needs the owner's go-ahead.

## 55. Release 0.0.2 with the first Android build (2026-11-05)

The owner, after the Android release build ran on the Thor: "go ahead and start building", then, offered an update test on the Thor first: "Publish now." Published as `v0.0.2` with the Windows zip and the signed APK; notes and checks in `status.md`.

## 56. A PC Clock mod for Gold, Silver and Crystal (2026-11-08)

The owner asked for "an actual mod" that uses the system clock, with daylight saving and the day of the week, and, told the port already reads the clock through the player's answer: "we can just have the mod answer it with the actual correct stuff ... That way it's not an option." Details: `gold-silver-crystal.md`, "PC Clock mod".

Then, the same day: "actually make that a default for everyone." It was built into the layer (`src/access/PcClock.lua`). That was a misreading, corrected the same day: "make the clock a mod. That's what I was saying." It is a mod again (`launcher/mods/pc_clock`), and the built-in version is gone.

## 57. A Crystal randomizer mod, set up at New Game (2026-11-08)

The owner: a randomizer mod "able to be customized from day one ... you don't need to patch the ROM every time." Offered a first version of wild, trainers and starters, the owner chose "everything on the list. We can wait. Use subagents. 4 of them." Details: `gold-silver-crystal.md`, "Crystal Randomizer mod".

## 58. Randomizer version 2: everything from the research (2026-11-08)

After seed 876506 felt "kind of normal", the owner asked for research on how other randomizers work, then: "use up to 10 sub-agents to build all of that." Oak now offers RECOMMENDED, EVERYTHING or CHOOSE EACH; the HM shuffle is offered only in CHOOSE EACH. Details: `gold-silver-crystal.md`, "Randomizer version 2".

## 59. A door randomizer in the Crystal randomizer (2026-11-08)

Asked "Do we have the map randomizer?", told no and what it would take, the owner: "Yup, use the same 10 subagents." It is offered only in CHOOSE EACH until played. Details: `launcher/mods/crystal_randomizer/MAPS.md`.

## 60. A Mods screen on Android, untested on a device (2026-11-08)

Asked "Does Android have the mod launcher? Or the mod browser?", told no, the owner: "Yes, please. Don't have a device to test, so it's probably something worth noting." Built to match the Windows Mods window; tested on the emulator only. Pushed at the owner's request the same day ("Yes"), with the PC Clock and randomizer work: 47 commits, `87c029eb..f77de973`, after a scan for private material, paths, credentials and binaries. Details: `android.md`, "Mods".

## 61. The PC Clock and Crystal Randomizer come with the package (2026-11-08)

The owner: "maybe for now we can make an exception for the two mods, since they are requested ones, and just have them bundled, since they are my mods, my code. We can figure out how to distribute future mods, though, and these ones." Told that bundled mods would be on for everyone, the owner chose: "Clock on, randomizer off." An exception to decision 42's "no mod is bundled" for these two only; how to distribute other mods, and these later, is open. They are copied into the save folder as ordinary mods. Details: `launcher.md`, "Packaged release".

## 62. Computers start the games borderless (2026-11-08)

The owner: "performance and all that can be selectable. But can we have the games on PC start in borderless windowed mode, please? ... something that's visually nice for streams to look at." Only the default changes; the VIDEO MODE option stays. Details: `launcher.md`, "Packaged release".

## 63. Computers start with the owner's display settings (2026-11-08)

The owner: "Can you do the rest of the nice settings I have enabled? You know, the UI stuff and the battle taking up the entire screen, stuff like that?" Copied from the owner's options as defaults on a computer: battles filling the screen with the map behind them, the dynamic layout, the extended Gen 2 battle HUD, the map's own border fill and the ADVANCED Gen 1 colours. Zoom, frame rate, performance, volumes, text speed and accessibility settings were left out. Every one stays in the options menu. Details: `launcher.md`, "Packaged release".

## 64. Release 0.0.3 (2026-11-08)

The owner: "Let's just publish a release. Users who are testing it will let me know if it's weird." Published as `v0.0.3` with the Windows zip and the signed APK: the bundled mods (decision 61), the PC display defaults (decisions 62 and 63) and the Android Mods screen (decision 60). Notes and checks in `status.md`.

## 65. Hoenn polish: blocked routes, Trick House 7, a Berry Blender tone (2026-11-09)

Asked which Hoenn gaps to take next ("Person" labels, story-blocked routes, Trick House 7 in Ruby and Sapphire, the silent Berry Blender), the owner: "all of the above. See if you can catch anything else like that, or, you know, just polish it up." This answers the open question in `ruby-sapphire-emerald.md` on a cue for the blender's timing game: a short tone before the arrow reaches the player's BEST range (a sound, not speech). Details in `ruby-sapphire-emerald.md` and `ruby-sapphire-emerald-navigation.md`.

## 66. Touch on Android: TalkBack stays on (2026-11-09)

The owner proposed touch controls for Android, tested on the Pixel Tablet: the screen split in half in any orientation and size, the bottom half taking swipes for the D-pad and walking, the top half for navigation, with two-finger clockwise and counterclockwise turns cycling navigation points like VoiceOver's rotor. Confirm and back are not decided. TalkBack should hand the game screen's touches to the game, like iOS's direct interaction, and keep working for everything else. Suspending TalkBack while playing is ruled out: "if somebody has a notification, a call, an Android pop-up, a low battery pop-up... Having them just blindly be like, oh, okay, I tapped on this is not a good idea." Later the same day the owner set the gestures: top half, swipe left and right through the points in a category, up and down through the categories (in place of the rotor turn); bottom half, double tap to confirm and two-finger double tap for back. Auto-walk, tentatively ("still thinking of the controls"): a two-finger clockwise or counterclockwise turn on the bottom half turns auto-walk on or off. Walking modes, proposed the same day: manual (each swipe is one step), auto (auto-walk), and a hybrid where the game says the next straight leg of the route ("18 up") and one swipe that way walks the whole leg, then the next leg is said. In the hybrid, a swipe the wrong way takes one step that way and plans again from there (the owner: "your recommended one I like"). START is a three-finger double tap and SELECT a three-finger single tap (for registered items such as the Bicycle). The three-finger taps work on the bottom half only (the owner: "bottom screen"). Still open: holding a direction. The owner then approved testing on their Pixel Tablet ("you can start testing on my Pixel tablet"), starting with a probe of whether TalkBack passes the game screen's touches through. Not yet built.

Same day, after NVGT Bridge (MIT, a separate app) was found: the owner wants the touch service built into our app instead, so blind players do not have to find and install something else ("I don't want blind people going off the path and installing something that... might not be the right thing. Just be transparent on what it is."). The app must say plainly what the service is and why it asks for accessibility access. The bridge's MIT license allows reuse in this GPLv3 project if its copyright and license text are kept; the plan is fresh Java code limited to the game screen, crediting NVGT Bridge for the approach.

## 67. iPhone plans and a local export / import (2026-11-09)

The owner asked what stops an iPhone version (Prism supports iOS; upstream already builds an iOS app and publishes an IPA for sideloading). Because a free Apple developer account is strict (7-day signing, few apps), the owner wants it done as completely as possible in one go: one app with launcher, game, touch and sounds, builds checked in the iOS simulator before each install. Not started; GitHub Actions and any publishing need the owner's approval when the time comes. Delta (AGPLv3) was looked at: an emulator, not a launcher for other apps, and not copied (same thinking as GPL code). Cloud sync through Dropbox or Google Drive was considered and dropped by the owner ("drop the cloud-based provider stuff"). Instead: a local export and import with a list to choose from ("games, saves, and then mods, and obviously your settings and configurations"), one file the player keeps wherever they like (the Files app on iOS, the file picker on Android, a folder on PC). Details to settle later ("We'll figure it out"). An export that includes games holds the player's own ROMs, so it is for their own devices only.

Addendum to decision 66 (2026-11-10): leaving a game for the launcher on a touchscreen is a two-finger triple tap, only on a title screen ("Only on the title screen? I think two finger triple tap."), where nothing unsaved can be lost. Gen 2 and 3 boot main menus count as title screens.

Second addendum to decision 66 (2026-11-10): no screen halves. After playing Crystal standing up on the iPhone, the owner: "maybe dividing the screen into two pieces wasn't a good idea" (reaching the other half and mixing them up). Offered a finger-count scheme, the owner: "Let's leave start and select alone. That's fine, but I do like the idea of two finger swipes for the navigation stuff." So every gesture works anywhere on the screen: a one-finger swipe moves (or presses the D-pad off the map), a two-finger swipe navigates on the map (left and right through points, up and down through categories). Taps, turns, START, SELECT and the triple-tap exit are unchanged. Details: `android.md`, "Touch gestures (game side)".

Third addendum to decision 66 (2026-11-10): no gesture for auto-walk. The owner: "I'm also thinking of not having auto walk slash the walking modes be hot selectable like we have them now, like the two finger rotate to activate auto walk. I think they can stay in the options so we can clear up stuff and figure out what to do." The two-finger turns are gone; TOUCH WALKING in the options is the only way to choose how swipes walk. Asked how AUTO should then start, the owner agreed to the suggestion ("Yeah, that works"): in AUTO a swipe, any way, walks to the selected point, and any gesture stops a walk. So MANUAL steps, HYBRID walks the next straight leg, AUTO walks the whole way.

Fourth addendum to decision 66 (2026-11-10): a one-finger tap on the map gives spoken directions to the selected point, as the keyboard's K and the right stick click do, and a second tap stops them. Raised by the owner for MANUAL walking ("We can't just have it selected and then just read off it, I guess, directions"); offered the tap, the owner: "Sure, that works then." The owner also asked that the gestures be written down for players ("just having people figure it out isn't the way to go"): README "Controls" and both launchers' Touch controls pages.

Fifth addendum to decision 66 (2026-11-10): in AUTO walking a one-finger tap on the map starts auto-walk to the selected point and a second tap stops it, and swipes take single steps. The owner, after playing on the iPhone: "auto walk will get you to the thing, but you still need to engage with it, and it locks up the controls ... maybe tap once for auto walk engage, tap once to disengage, and then swipes and all that." In MANUAL and HYBRID the tap still gives directions (the assistant's reading; the owner spoke about auto walk only). The same message: "the two-finger swipes shouldn't matter where they are on the screen. It shouldn't matter if the two fingers are vertical or horizontal." Pushed to `ios-build` for an iPhone build, approved by the owner the same day ("Yes, build a new version, I don't mind."); `main` not pushed. Details: `android.md`, "Touch gestures".

## 68. Haptics for steps and bumps (2026-11-10)

Asked for a more elegant touch scheme ("I think there needs to be a more elegant way of handling this, but I don't know of it yet"), the assistant offered a floating joystick, corner buttons, VoiceOver-style gestures and haptics. The owner chose haptics: "Option 4 actually seems great, especially if we can try and use haptic vibrations so they're subtle and feel good." So: a light tick on every step and a firmer click when the player walks into something, on Android and iOS, using each system's short built-in effects rather than a buzz, with a HAPTICS option (on by default where the device can vibrate). The other three ideas were not chosen or ruled out; the gestures stay as they are. Details: `android.md` and `ios.md`, "Haptics".

## 69. Save editor and mods on the iPhone (2026-11-10)

The owner: "Let's add a few more things to iOS and then we can try the save editor if possible, and a way potentially to import mods, but if not, then the save editor at the very least." The save editor comes first, then mods if they can be done. Same backends as Windows and Android; on iOS they run in the game program with the launcher's screen on top (no socket), and the program starts again when the screen closes. Details: `ios.md`, "Save editor and mods".

Pushing to `ios-build` for the iOS CI builds of this work, approved by the owner the same day ("Sure."), after being told the push also carries the day's haptics and touch changes and leaves `main` alone. `main` is not pushed.

## 70. The PC Clock for Ruby, Sapphire and Emerald (2026-11-10)

The owner: "can you make a mod for Ruby, Sapphire, and Emerald that auto-adjusts the clock to your current system time as well?" Built as version 1.1.0 of the existing PC Clock mod rather than a second mod; that was the assistant's choice, not the owner's, so the one mod covers every game with a clock. Because the package brings the PC Clock on (decision 61) and a newer bundled version replaces an older copy, players who have it get the Hoenn part too; asked whether to keep it combined or split it out, the owner kept it combined the same day ("Yeah, that works."). Details: `ruby-sapphire-emerald.md`, "PC Clock mod".

## 71. How the README describes installing on iPhone (2026-11-10)

The owner: "For sideloading, just say we used sideloadly ... Say it is up to the user on how they load the IPA on their device. Games not included. They can either drag the games from their computer, or if they have the compatible games on their iPhone." README "iPhone" follows this: no step-by-step for any one tool, Sideloadly named as what was used, ROMs by file sharing from a computer or Import ROMs from Files.

## 72. Release 0.0.4, a mobile release (2026-11-10)

The owner framed it as "primarily an iOS specific and focused release. iOS/mobile", with "Android has not been tested" said in the notes; the README explains the iPhone install (decision 71) and the Android touch service, its warning and its open code (the owner: "None of this was malicious. If you don't trust the app, the code is open source."). Asked to publish: "Sure. That means the release will be released. Then, yeah." Published as `v0.0.4`, tagged at the commit the three files were built from (`569d0436`); the README changes after it are on `main` only. The owner tests from the release.

## 73. The Android touch service moves to its own app (2026-11-10)

A tester could not install the 0.0.4 APK at all: Google Play Protect blocked it with no install-anyway, most likely because 0.0.4 was the first APK to declare an accessibility service (the touch service, decision 66). Offered a hotfix without touch or a companion app, the owner first chose to wait (a warning went on the 0.0.4 release page), then: "Let's split it into its own separate APK." The service and its setup screen are now Pocket Accessibility Touch (`launcher/android-touch`, app id `com.pocketaccessibility.touch`, Android 11 and later, no permissions of its own, signed with the same release key), built with the SDK tools by `build_touch_apk.py`. The game app has no accessibility service; its Touch controls page says whether the companion is installed and on and links to it. Details: `android.md`, "Touch service".

## 74. Two Android downloads: with touch and without (2026-11-10)

Told that a phone which blocks the game because of the touch service would block a companion app for the same reason, the owner chose two downloads in one release instead ("Let's have two releases if possible, one with it and one without it"): the standard APK with the touch service built in (as 0.0.4), and a no-touch APK without any accessibility service, for phones where Play Protect blocks the standard one. Same app id and signing key, so either installs over the other with saves kept. The companion app of decision 73 is kept in `launcher/android-touch` (its build script works) but not released; its service source is what the standard APK builds in. The release notes must say: "a release that I have not tested, but please reach out to me if you're still affected within supported countries or devices" (the owner, same day). Details: `android.md`, "Touch service".


Addendum (2026-11-11): the owner confirmed, "Yeah, no companion app. Let's just do the touch and no touch version." Research the same day (`android.md`, "What Play Protect's rule is") showed a companion would be blocked exactly as the standard APK is. TalkBack's own pass-through gesture was looked at and judged unrealistic for the game's rapid gestures (owner). The top of the 0.0.5 release page says who the no-touch download is for and lists the regions Google has named.

## 75. Gen 3 work by five agents while the owner cannot test (2026-11-19)

The owner cannot test until Wednesday 2026-11-25. Asked what Gen 3 still needs, he was given a list and answered: "yes, do as much as you can using 5 subagents autonomously." Authorized: five agents working in parallel on Gen 3 (FireRed, LeafGreen, Ruby, Sapphire, Emerald), each on its own branch and worktree, with the lead reviewing and merging to `main` locally: a real-walk Emerald playthrough test, the test harness's battle stall and full reruns, a rerun and repair of the screens drivers, the navigation refusals left after the day's three passes, and Ruby, Sapphire and LeafGreen parity. Not authorized by this: pushing, building or publishing a release, contacting anyone, or work outside Gen 3. The 0.0.5 release stays on hold ("no not yet", 2026-11-11). An agent's report or the lead's review is not the owner's acceptance: everything stays "run in game by driver, not heard" until he tests.

## 76. Health keys in battle on controller and touch (2026-11-20)

The owner: "we need keybinds ... for ally and enemy health. In combat, I think left trigger plus D-pad up can be your HP. D-pad down can be enemy HP. Can work across all games, including double battles. On mobile, when you're in battle, two-finger swipe up, your HP, two-finger swipe down, enemy HP." Built as asked, reusing the keyboard's H (enemy) and Shift+H (yours) commands, so the words are the same: "Player CHARMANDER, 20 of 22 HP, poisoned", "Enemy health: 52.17 percent"; a double battle names both Pokémon of that side. In battle the left trigger is now kept from upstream's speed control, as on the map (the left shoulder still lowers the speed); left and right with the trigger, and two-finger left and right swipes, do nothing in battle. Touch help on both launchers and the README describe it. Code: `src/access/nav/init.lua` (`BATTLE_DPAD_ACTIONS`, `Nav.inBattle`), `src/access/touch/TouchInput.lua` (`BATTLE_SWIPES`).

## 77. Money in shops: left stick click, and a tap on touch (2026-11-20)

The owner: "L3 in shops checks money. Trying to figure out a gesture on mobile." Built: while a shop is open (any generation, buying and selling included), the left stick click says "Money ¥3000"; off the map it did nothing before. On touch, the lead's proposal, built pending the owner's choice: a one-finger tap in a shop says the money (a tap off the map did nothing; on the map it stays directions or auto-walk), reported after the double-tap window, so a double tap is still A. Shop detection reads each generation's own shop code (`src/access/ShopMoney.lua`): Gen 1 `src/ui/ShopMenu.lua`, Gen 2 `MartMenu`, Gen 3 `shop_menu`. If the owner prefers another gesture, only `TouchInput.lua`, the touch help texts and this entry change.

Addendum (2026-11-20): the owner accepted the tap: "Sounds good, as long as they're only activated in that menu" (the tap says the money only while a shop is open, and the battle swipes and trigger keys of decision 76 act only in battle). The same message asked for a test iPhone build: "build a test IPA so I can test this stuff out. Not a release, just a test IPA." Authorized: a fast-forward push of `main` to `ios-build` to run the iOS workflow (as on 2026-11-10), a dev build named by commit. Not authorized: a release or a release version.

## 78. Upstream update to v0.4.8 (2026-11-20)

Asked "How far behind are we upstream?", the owner was told: 50 commits, releases v0.4.1 to v0.4.8, last merged v0.4.0 on 2026-11-02, next update due early December under decision 9, and that the update would go on a separate branch with the drivers rerun. The owner: "Yeah, let's do it." Authorized: merge upstream tag `v0.4.8` on branch `upstream-v0.4.8`, adapt the layer to it and test. Not covered: merging the branch into `main`, pushing, or a release; those are asked separately. Decision 9's monthly rhythm is unchanged; this update came early at the owner's word.

Addendum (2026-11-20): after the driver results the owner said "to main." The branch was fast-forwarded into `main` locally. Pushing is still asked separately.

## 79. Upstream update to v0.4.20, and a Linux version (2026-12-21)

The owner moved to Linux and asked for a Linux version of Pocket Accessibility before anything else: "First, we need a Linux version of Pocket Accessibility ... check what's been changed upstream first. Let me know what's changed, and then we'll see about merging it. Then we'll build a Linux version of the, launcher". Told what v0.4.8 to v0.4.20 changed, the owner: "Yes, run the speech tests. On the launcher, let's make it exactly like Windows, no differences. And then, yeah, we should be good, right? Not to publish or anything". Authorized: merge upstream tag `v0.4.20` on branch `upstream-v0.4.20`, run the speech tests, and build a Linux launcher that matches the Windows one. Not covered: merging the branch into `main`, pushing, or a release; those are asked separately, and 0.0.5 stays on hold.

How "exactly like Windows, no differences" is met: the Linux programs are built from the same source files as the Windows ones, not a second launcher (`launcher.md`, "Linux", which lists the places where the system itself forces a difference).

Addendum (2026-12-21): offered a copy of the Windows saves, settings, mods and sounds from the backup drive into the Linux save folder, the owner said "Yes, please." Copied into `~/.local/share/love/pokemon-love2d` (the folder did not exist); the backup was only read.

## 80. A clean sweep of the third generation, to the level of the first two (2026-12-21)

With the Linux build ready, the owner asked: "now that we have parity with Windows, can we go back to doing a huge sweep across 3rd generation?", then: "do a clean sweep on 3rd generation fire red leaf green ruby [sapphire] emerald and make it on par with 1st and 2nd generation with polish and features." Authorized: testing, fixing and adding accessibility features in FireRed, LeafGreen, Ruby, Sapphire and Emerald until they match what Red, Blue, Yellow, Gold, Silver and Crystal have, on branch `upstream-v0.4.20`, committed locally. Not covered: merging into `main`, pushing, a release, or more agents (the five agents of decision 75 were for that night; this sweep is one session's work unless the owner says otherwise).


## 81. Every puzzle by auto-walk, by hand and by ear, in all eleven games (2026-12-21)

The owner asked: "Can you do a manual nav sweep for all 11 games to make sure that puzzles and everything can be completed by nav, manual, and by ear, please?" Read by the agent as: on every puzzle floor of Red, Blue, Yellow, Gold, Silver, Crystal, FireRed, LeafGreen, Ruby, Sapphire and Emerald, check that the puzzle can be finished three ways, by auto-walk, by walking by hand on spoken directions (K) and the list's hints, and by the sounds and spoken feedback of plain walking; and fix what cannot (decision 41: "manuals should be able to do it as well, if they have the proper guidance"). Authorized: testing, fixing and adding accessibility code in all eleven games on branch `upstream-v0.4.20`, committed locally. Not covered: merging into `main`, pushing, a release, more agents, or the owner's own hearing test, which stays theirs.


## 82. Merge the upstream v0.4.20 branch into local `main` (2026-12-27)

Told that the upstream update and both sweeps were still on the branch `upstream-v0.4.20`, the owner asked: "what's the harm in merging to main? Why don't we just do it?" Read by the agent as approval to merge that branch into the local `main`.

- **Authorized:** the merge into local `main` (a fast-forward; `main` had no commits of its own).
- **Not covered:** a push to GitHub, a release of any kind (the owner the same day: "I'm not ready for a release just yet"; a gated Windows release was mentioned, its form not yet decided), device builds.
- **Evidence level of what was merged:** tests passed and run in game by script; nothing heard. The owner said they will test "in a bit".

Addendum (2026-12-27, the push): shown what would go up (109 commits, 33 of them ours; no chat links in the messages; no private material found; no release, tag or build), the owner said: "Yeah, that's fine. It's not a release, so most people aren't going to be trying it anyways." Authorized: pushing `main` to the public repository. Still not covered: a release of any kind. Checked before pushing (source read): upstream's `release.yml` runs on a push to `main`, but its `release` job only runs in upstream's own repository, so on ours it builds and publishes nothing.
