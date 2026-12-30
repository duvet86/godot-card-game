# Resuming an unfinished match

Approved 2026-12-29.

**Why:** closing the game lost the match, and in a gauntlet it worked as a free retry.

- The match is saved after every action. After a restart, Home offers "Continue battle", or "Continue gauntlet" if it's part of a run.
- Board, hands, traps, log and summary come back. Undo doesn't reach back past a restart.
- One ordinary match is kept, and Start battle asks for a second press before replacing it.
- Since 2026-12-30 a gauntlet match is kept separately, so neither can replace the other. Before that, starting an ordinary battle let you play a gauntlet match over. Abandoning a run also drops its match.

**How:** `MatchLog` saves the decks, seed and actions, and replays them on loading. A fingerprint of the board shows whether the replay came out the same. If cards or rules have changed too much, the match is dropped; a gauntlet run is kept and only its match starts over.

**Approaches considered:** saving the whole board, which would need its own saving code for every new rule, with quiet errors when one is forgotten.
