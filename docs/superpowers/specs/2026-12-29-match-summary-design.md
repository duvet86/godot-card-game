# Match summary and deck records

Approved 2026-12-29.

**Why:** a finished match left nothing behind. A summary shows what happened, and records show which decks do well.

- The result box shows damage, knockouts and traps sprung for both sides, your best creature, and the turning point.
- Damage is what gets past shields, to creatures or straight to health. Losing health to a knockout or an empty deck isn't damage.
- The best creature dealt the most damage, including its splash and burn, and keeps its total when it evolves. Trap and charm damage belongs to no creature.
- The turning point is the action that put the winner ahead on health for good.
- Home shows "Won 7 of 10" on each deck, split by rival level in the tooltip. Only finished matches count. Deleting a deck deletes its record.
- Gauntlet matches show the summary but aren't recorded, because the deck changes during a run.

**How:** `MatchSummary` reads the events after each action. `Save` keeps the records.

**Approaches considered:** totals on `MatchState` (the Hard rival would copy them all the time) and working them out from the log text (fragile).
