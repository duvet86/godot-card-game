# Kithwild for Godot

An original creature card game: evolve fierce spirits, build a 30-card deck, set face-down traps and defend three lanes. This is the Godot 4 version of the browser game, with the same rules, cards and computer rival.

## Open it

1. Start Godot 4.4 or newer.
2. In the Project Manager, choose **Import** and pick `project.godot` in this folder.
3. Wait for the first import to finish, then press **F5** to play.

Newer versions of Godot may offer to update the project. That is fine; keep a copy first if you have made changes.

## Play it in a browser

Every push to `main` is tested, built and published to <https://duvet86.github.io/godot-card-game/> by `.github/workflows/web.yml`. If a test fails, the published game stays as it was.

To build it yourself, install Godot's export templates (**Editor > Manage Export Templates**) and use the **Web** preset under **Project > Export**. Browsers won't run it straight from the folder; it needs a web server, such as `python -m http.server` in `build/web`.

## Where things are

| Folder | What's in it |
| --- | --- |
| `data/cards` | One file per card. Click one to edit it in the Inspector |
| `data/decks` | The starter decks |
| `scenes` | `main` (start here), `battle`, `home`, `deck_builder`, `rules`, `arena`, `creature`, `showcase` |
| `scenes/ui` | Smaller pieces: cards, lane panels, buttons |
| `scripts/rules` | The rules and the computer rival, with no nodes, so they can be tested alone |
| `scripts/world` | The 3D arena and creatures |
| `scripts/ui` | The screens |
| `scripts/autoload` | `Cards`, `Save` and `Sound`, available from every script |
| `assets` | 3D models (.glb), card pictures, music, sounds and fonts |
| `themes/main_theme.tres` | Colours, fonts and button styles for the whole interface |

## Common changes

**Rebalance a card:** open its file in `data/cards` and change the cost, health or moves.

**Change the match settings:** starting health, spark and hand size are constants at the top of `scripts/rules/match_state.gd`.

**Add a creature:** duplicate a file in `data/cards`. The file name becomes the card's id. Set its name, element, form, model, picture and moves, and put the previous form's id in *Evolves From*. It appears in the deck builder straight away.

**Use your own models:** any `.glb` standing on the ground and facing +Z works. Name parts so they move by themselves: a part called `wing_left` flaps and one called `jaw_top` opens. The full list is at the top of `scripts/world/model_animator.gd`.

**Swap a sound:** replace a file in `assets/sounds` or `assets/music`, keeping its name. The `effect_` sounds are made by `tools/sounds/make_effects.py`. `battle` and `battle_tense` should be the same length, because the game fades between them.

**Add a charm or trap effect:** add it to `Effect` in `scripts/data/card_data.gd`, then handle it in `_use_charm` or `_spring_trap` in `match_state.gd`.

## Tests

Open `tests/run_tests.tscn` and press **F6**, or run:

    godot --headless --path . res://tests/run_tests.tscn

## Graphics

The project uses the Compatibility renderer, which runs on most computers. You can switch to Forward+ at the top right of the editor; the lights may need adjusting afterwards.

Fonts are Bitter and Figtree, under the SIL Open Font License. Their licences are in `assets/fonts`.
