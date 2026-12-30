# Clearer Guard and Move

**Why:** the two buttons were small, looked like status tags, didn't say what they cost, and vanished without a reason. No rule changes.

## Approaches

- **Their own row under the attacks (chosen):** the cost is always visible. The panel gets taller.
- **Symbols and hover hints on the old buttons:** smaller, but the cost stays hidden until you hover.

## Design

- Each button has a symbol, a name and a note: "Uses its attack" for Guard, "Free, once a turn" for Move.
- When it can't be used it stays, greyed out, and the note says why.
- Pointing at one explains it in the hint bar for that creature. Move also lights up the lanes it could go to.
- The details panel doesn't open over them.
- A guarding creature, on either side, has a shield on its panel and the tag "Guarding: half damage". "Guard" or "Moved" floats up when it happens.
