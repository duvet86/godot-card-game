# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Kithwild is a creature card game in Godot 4 (GDScript, Compatibility renderer): two 30-card decks, three lanes, evolutions, face-down traps, and a computer rival. It is a port of a browser game with the same rules, cards and rival.

## Commands

Godot is not on PATH. On this machine it is `E:\Godot\Godot_v4.8-stable_win64_console.exe` (use the `_console` build so output reaches the terminal). Run from the project root, in Bash:

```bash
GODOT=/e/Godot/Godot_v4.8-stable_win64_console.exe
"$GODOT" --path .                                              # play the game
"$GODOT" --path . --editor                                     # open the editor
"$GODOT" --headless --path . --import                          # after adding assets or a new class_name
"$GODOT" --headless --path . res://tests/run_tests.tscn        # run all tests; exit code 1 on failure
```

There is no lint step. The browser version is built with `--headless --path . --export-release Web` into `build/web` (ignored by git). A push to `main` runs the tests and publishes it to GitHub Pages through `.github/workflows/web.yml`, which pins the Godot version and its checksums. The web build has no threads, so long work in one frame freezes the page. Each kind of material (its shader features, not its colours) adds about two seconds to a first visit, so everything 3D shares two kinds. `scripts/import/share_materials.gd` converts models on import, a test checks models and scenes, and `Arena.warm_up()` draws them all while loading.

Tests are plain `test_*` methods in `tests/run_tests.gd`, found by name and run in one go; there is no filter for a single test. Use `board()` and `creature()` to set up a position and `expect(actual, wanted, what)` to check it.

- A runtime script error ends that test method early without counting as a failure, so check the output for `SCRIPT ERROR` as well as the exit code.
- If `run_tests.gd` itself doesn't parse, nothing calls `quit()` and the run hangs. Use a timeout.
- Tests need the `Cards` autoload, so run the scene, not the script with `--script`.
- Several tests assert numbers that come from `data/cards`, so rebalancing a card can break them.

## Architecture

**Rules are separate from presentation.** `scripts/rules` uses `RefCounted` objects and no nodes. `MatchState` owns the whole match, and the only way to advance it is `apply(action)`, where an action is a Dictionary such as `{type = "attack", lane = 0, move = 1}` (formats are listed at the top of `match_state.gd`). `apply()` rejects anything not exactly equal to an entry in `legal_actions()`, so a new action or restriction must go there too. The UI also uses `legal_actions()` to decide what to enable, highlight and suggest.

**Flow of one action** (`scripts/ui/battle.gd`): a click or drop in a `Zone` emits an action → `Battle.act()` → `_perform()` → `MatchLog.perform()` → `state.apply()` → `refresh()`. `refresh()` redraws everything from the state. The rival goes through the same `_perform()`, started by `RivalTimer`.

**Events drive effects.** `apply()` appends to `MatchState.events` (attack, hit, ko, health, burn, trap, charm, evolve, and one per element effect, sent only when it makes a difference). `Battle._show_events()`, `Sound.play_events()` and `Arena.sync()` read them, then `refresh()` clears them. The state is already final by the time animations play; `Arena.IMPACT` delays effects to line up with the hit. `Arena.sync()` compares the board with its existing 3D creatures by `Kith.uid` and never changes the match.

**Saved matches:** `scripts/rules/match_log.gd` wraps the match being played. Actions in a real match go through `MatchLog.perform()`, which records them. Only the decks, seed and actions are saved, and loading replays them, so the rules must stay deterministic. `MatchState.fingerprint()` checks that the replay gave the same board, and a saved match that no longer fits after a card or rules change is dropped. An unfinished gauntlet match and an unfinished ordinary one are saved separately (`Battle._slot()`), and `Battle.resume()` switches between them.

**Match summary:** `scripts/rules/match_summary.gd` adds up the result screen's totals from the events after each action. Keep such totals there and not on `MatchState`, which the Hard rival copies many times per turn. `Battle` passes every finished match to `Save.add_result()`, which ignores gauntlet matches because a run's deck has no id.

**Copies matter.** Undo and the rival both rely on `copy()`. A new field on `MatchState`, `PlayerState` or `Kith` must be added to its `copy()` and to `MatchState.fingerprint()`, and `MatchState` fields to `restore()` as well.

**The rival** (`rival.gd`) has three levels (`Rival.Level`, in the order of the home screen menu). Relaxed and Sharp look one action ahead: they apply each legal action to a copy and score the result with `_score()`. Hard (`_plan()`) searches sequences of actions for the rest of its turn, scores them with `_plan_value()`, and plans again after every action. A level only uses a new mechanic if its scoring shows a gain from it. All levels deliberately ignore the player's hand, deck and trap identities, and Hard also hides its own draws from itself; a test checks this. Another test compares Sharp's play with a recorded hash, which has to be updated after rebalancing cards.

**Card details:** `Battle._process()` finds what the mouse is over and shows it in the `Details` panel (`scripts/ui/details.gd`), which replaces tooltips on cards and creatures during a battle. Its text comes from static functions, and `Details.states()` also names the tags in a `Zone`. The advice at the bottom is `Tips.about_card()` and `Tips.about_creature()`, which must never use the rival's hand, deck or trap identities.

**Guard and Move** are `OrderRow` buttons in a `Zone`. `Tips.order_note()` gives their cost or the reason they're disabled, and has to agree with `legal_actions()`; a test compares the two.

**Element colours:** `CardData.ELEMENT_COLORS` is the only place they are set. Where text shows BBCode, name an element with `CardData.colored_element()`. A test checks they are readable both under dark text and as text on dark panels.

**Element effects:** each element has one move effect that only its creatures use: Stoke (Cinder), Tend (Bloom), Ram (Stone), Drift (Gale) and Ebb (Tide), on `MoveData`. Each element has three creature lines; the starter decks use only the first two, and the third is for decks the player builds. The starter decks were balanced by having the rival play all of them against each other at Sharp and Hard, so measure again after changing cards.

**Infuse** (`{type = "infuse"}`) lets a player give up any creature card, once a turn, to add damage to a creature's next attack (`Kith.boost`) and draw a card. The draw keeps hands from running empty, and it's why infusing can't be undone. It exists because late hands fill up with evolutions that have nothing to evolve from. `Rival._worth_trying()` only offers the rival its least useful card, which keeps Hard fast.

**Randomness in the rules** must go through `MatchState._random()` so that matches can be replayed from their seed.

**Sides and lanes:** side 0 is the player and 1 is the rival. `Battle` finds zones by child order (`side * 3 + lane`), and `Arena` finds pads by child order, so don't reorder those nodes in the scenes.

**Card data:** the `Cards` autoload loads every `.tres` in `data/cards` and `data/decks`; the file name is the id used by decks, `evolves_from`, and `Cards.find()`. State holds card ids in deck, hand, discard and traps, but `Kith.card` is the `CardData` itself.

**Screens:** `scenes/main.tscn` holds all screens and the 3D arena at once; `main.gd` toggles visibility rather than changing scene. Scripts find nodes by unique name (`%Name`). Styling comes from type variations in `themes/main_theme.tres`, set with `theme_type_variation`.

**Gauntlet:** `scripts/rules/gauntlet.gd` holds a run (deck copy, rivals, wins, card offer) without nodes; its `stage()` says what happens next. `main.gd` owns the current run and saves it after every change. A match belongs to the run only while `Battle.run` is set, and `Battle.finished_match` reports the result as soon as it is decided.

**Saved data** (settings, custom decks, deck records, learned tips, the gauntlet run, the unfinished match) is in `user://kithwild.cfg` through the `Save` autoload.

## Extending

- **Enums in `CardData` are stored as integers in the `.tres` files.** Add new `Effect`, `Element`, `Kind` or `Target` values at the end; inserting one in the middle silently changes existing cards.
- **New move effect:** add a field to `MoveData` with its `summary()` and `explanation()`, apply it in `MatchState._attack()` (or `attack_damage()` if it changes damage), and list it in `scenes/rules.tscn`. `explanation()` also fills the details panel and the deck builder's tooltips. An effect that needs teaching gets a tip in `Tips.effect_tip()`. Two effects have to fit on one line of a card, so keep the summary short.
- **New charm or trap effect:** add it to `Effect`, then handle it in `_use_charm` or `_spring_trap`. If a charm is only useful sometimes, add its condition to `_charm_works`.
- **New power:** a power is a charm whose effect is in `CardData.POWERS`. `_use_charm` puts it on `Kith.power`, and the creature shows a small copy of the card's model. Apply it in `MatchState` and value it in `Rival._creature_value()` if it differs from the others.
- **New card:** duplicate a file in `data/cards`. Tests require a model and picture on every card, and exactly two moves on every creature.
- **Models:** `.glb` files stand on the ground facing +Z. Parts animate by name prefix (`wing_`, `jaw_`, `flame_`…), listed in `scripts/world/model_animator.gd`. The newest creatures are built by Blender scripts in `tools/models`, from shapes in `kit.py` (`coalhound.py`, `sporefolk.py`, `deepmole.py`, `stormowl.py` and `lanternfish.py` each build a whole line, chosen by the output name; `charms.py` builds the powers and newer traps): `blender -b --factory-startup -P tools/models/ashmantle.py -- assets/models/ashmantle.glb`. Card pictures are 640x400 shots of the `Showcase` scene, turned by -0.4, with its sun at 0.5.
- **Music:** `battle.ogg` and `battle_tense.ogg` play in step and crossfade, so they must be the same length.
