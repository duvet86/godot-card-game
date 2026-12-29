# Gauntlet

Approved 2026-12-29.

**Why:** single matches have nothing to work towards. A run gives them a goal and a deck that grows.

- Pick a deck; the run uses a copy. Face all five starter decks in a random order: Relaxed, Relaxed, Sharp, Sharp, Hard. Every match uses the normal rules at full health.
- One retry per run. A second loss ends it.
- After wins 1 to 4, choose 1 of 3 cards and the card it replaces, or keep the deck. Never offer a fourth copy, or an evolution whose earlier form isn't in the deck. Swaps that break the deck rules are disabled.
- The run is saved between matches. Closing the game during a match restarts that match. A result is saved the moment the match is decided.
- Home can start, continue or abandon a run, and counts gauntlets won. After winning, the final deck can be saved.

**How:** `scripts/rules/gauntlet.gd` holds the run without nodes, so it can be tested. `scenes/gauntlet.tscn` shows it. `main.gd` owns the current run and passes results from the battle screen to it.

**Approaches considered:** damage carrying over between matches (one bad match dooms a run) and decks growing past 30 cards (breaks the deck rules, dilutes good cards).
