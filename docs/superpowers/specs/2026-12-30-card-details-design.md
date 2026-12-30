# Card details on hover, during a battle

**Why:** decide what to play without knowing every card by heart. The old tooltips only explained effect words, and plain cards had none.

## Approaches

- **A details panel beside the card (chosen):** can be laid out for scanning, and can include advice about the match.
- **More text in the tooltips:** less work, but a long, plain block that is hard to read.

## Design

- Hovering a card in your hand shows its cost, element or kind, health, what it's strong and weak against, its evolution line, both moves and what their effects do. Charms and traps show their text and explain its special words.
- Hovering a creature in a lane, on either side, also shows its current health and every state it's in.
- Hovering your trap's tag shows its card. The rival's trap stays secret.
- A tip at the bottom is about this match: why a card can't be played, what it can evolve, who has the advantage.
- It appears after a quarter of a second, never blocks clicks, and hides while dragging, while pointing at a lane you're choosing, and over a card you have picked. Hovering a move still previews its damage in the hint bar.
- The tip is shown even when beginners' tips are off, since the player asks for it by hovering.
- It needs a mouse. A tap doesn't open it, because it would then stay open.
